class_name Sala
extends Node2D

signal artefacto_recogido()
signal finalizada(victoria: bool, resumen: Dictionary)
## V2-5: se superó la oleada `numero` de la sala (sin enemigos vivos ni por aparecer).
signal oleada_superada(numero: int)

const ESCENA_JUGADOR: PackedScene = preload("res://src/jugador/jugador.tscn")

var datos: DatosSala
var tipo: StringName = &"combate"
var mundo: RandomNumberGenerator
var oleadas: Array[Array]
var recompensas: Array[StringName] = []
var previsiones: Array[Array] = []
## Nodo del mapa del sector (GDD §14.1) y, por puerta, el nodo de destino y su tipo.
var nodo_mapa: Dictionary = {}
var destinos: Array[int] = []
var tipos_destino: Array[StringName] = []
## Objetos de exploración de la sala (cofres, terminales, grietas...).
var interactuables: Array[Interactuable] = []
var adornos: Array[Node2D] = []
var desafio: Desafio
var puertas: Array[Puerta] = []
var despejada: bool = false
var inmortal: bool = false
var reanudada: bool = false
## Sala ya despejada antes de cerrar el juego (continuar tras decidir): no vuelve a haber combate.
var sin_combate: bool = false
var clase: StringName
var control: ControlFuente
var jugador: Jugador
var jefe: Jefe
var _jefe_id: int = 0
var navegacion: NavegacionSala = NavegacionSala.new()
var oleada: int = 0
var tiempo: float = 0.0
var eliminados: int = 0
var dano_recibido: float = 0.0

var _camara: Camera2D
var _espera: float = DatosZonas.PAUSA_OLEADA
var _en_vista: int = 0
var _elite_presentado: bool = false
# Enemigos vivos de la sala; se comparte con cada enemigo para no recorrer el grupo cada fotograma.
var _enemigos: Array[Enemigo] = []
var _vivos: int = 0
var _xp_pendiente: int = 0
var _limpia: bool = false
var _termino: bool = false
var _murio: bool = false
## Ya se aplicó la regeneración del primer despeje (B-021).
var _regenerada: bool = false
# Enemigos que aparecerán como élite en las oleadas extra (eventos, trampas).
var _forzar_elites: int = 0
## Cuántas de esas élites vienen de una pelea opcional (cofre trampa, eventos): su artefacto pasa por el tope
## de artefactos opcionales del sector (B-014). Ids de las que ya aparecieron.
var _elites_opcionales: int = 0
var _opcionales: Dictionary[int, bool] = {}
## Pide permiso para soltar el artefacto de una élite opcional (Partida lo conecta al tope del sector).
var permiso_artefacto: Callable
var _mapa_sala: MapaSala
## Casillas alcanzables desde la entrada (DatosSala.inundar); se rehace al romper la grieta. Lo usa `punto_libre`.
var _alcanzables: PackedByteArray = PackedByteArray()
## Oscuridad de la zona (CanvasModulate) y reparto de luces (solo con pantalla).
var ambiente: CanvasModulate
var luces: Luces
## V2.1: una cinemática lleva la cámara (la sala no la sigue al jugador).
var camara_libre: bool = false
## V2-5: reglas del modo (historia por defecto; el Arcade cambia oleadas, escalas, topes y respiro).
var modo: Modo = Modo.historia()
## V2-5: enemigos de la oleada que esperan sitio (tope de vivos del modo): entran como refuerzos.
var _cola: Array[StringName] = []
var _superadas: int = 0


func _ready() -> void:
	# Orden de dibujo por Y (fase 4B): personajes, objetos y decoración alta se tapan según su posición.
	y_sort_enabled = true
	var zona: int = Juego.partida["zona"]
	var indice: int = Juego.partida["sala"]
	mundo = Juego.rng_mundo(zona, int(Juego.partida.get("nodo", indice)))
	if datos == null:
		datos = GeneradorSala.generar(tipo, zona, indice, mundo, recompensas.size() > 2)
	if recompensas == [&"portal"]:
		datos.puertas.resize(1)
	navegacion.configurar(datos, global_position)
	_alcanzables = datos.inundar()
	oleadas = modo.oleadas(self, zona, indice, mundo)
	_espera = modo.pausa_oleada()
	Proyectil.tope_enemigas = modo.tope_balas()
	# Una sala ya despejada no gasta el comando rm recién ganado: es para la siguiente sala con combate (B-020).
	if sin_combate:
		oleadas.clear()
	else:
		Modificadores.filtrar_oleadas(self)
	_mapa_sala = MapaSala.new()
	add_child(_mapa_sala)
	# Variantes de suelo y decoración: azar derivado de rng_mundo sin gastar el de la sala (no cambia la generación).
	var azar_tiles: RandomNumberGenerator = Juego.rng_mundo(zona, int(Juego.partida.get("nodo", indice)))
	azar_tiles.seed = hash(azar_tiles.seed + DatosArte.SEMILLA_TILES)
	_mapa_sala.construir(datos, zona, tipo == &"hub", azar_tiles)
	_configurar_puertas()
	_decorar()
	jugador = ESCENA_JUGADOR.instantiate() as Jugador
	jugador.clase = clase
	jugador.control = control
	jugador.position = datos.centro(datos.entrada)
	add_child(jugador)
	var vida_guardada: float = Juego.partida["vida"]
	DatosMeta.aplicar(jugador.estadisticas)
	jugador._aplicar_nivel(Juego.partida["nivel"])
	jugador.gestor.restaurar()
	for id: StringName in Juego.partida["artefactos"]:
		jugador.aplicar_artefacto(id)
	DatosDialogos.aplicar(jugador.estadisticas)
	Modificadores.aplicar(jugador)
	Contratos.aplicar(jugador)
	if tipo == &"elite":
		_forzar_elites += Contratos.elites_extra()
	jugador.dash_disponibles = jugador.dash_maximo()
	jugador.mejoras.activar()
	_crear_peligros(zona)
	# El hub y la primera sala del Arcade (sin hub; Modo.preparar marca `vida_llena`) empiezan con la vida llena.
	var llena: bool = tipo == &"hub" or bool(Juego.partida.get("vida_llena", false))
	Juego.partida.erase("vida_llena")
	jugador.salud.vida = jugador.salud.maxima() if llena else minf(vida_guardada, jugador.salud.maxima())
	if not reanudada and tipo != &"hub" and DatosArtefactos.tiene(&"copia_seguridad"):
		jugador.salud.curar(jugador.salud.maxima() * DatosArtefactos.COPIA_CURA)
	Juego.partida["vida"] = jugador.salud.vida
	if inmortal:
		jugador.salud.inmortal = true
	jugador.salud.tope_golpe = modo.tope_golpe()
	# Partículas y números de daño cuelgan de la sala activa y se van con ella (B-026).
	Efectos.contenedor = self
	if DisplayServer.get_name() != "headless":
		_crear_camara()
		_crear_ambiente(zona)
	Eventos.enemigo_muerto.connect(_al_morir_enemigo)
	Eventos.jugador_danado.connect(_al_danar_jugador)
	Eventos.jugador_muerto.connect(_al_morir_jugador)
	Eventos.puerta_elegida.connect(_al_elegir_puerta)
	Eventos.publicar_sala_iniciada(self)


func _configurar_puertas() -> void:
	var antena: bool = DatosArtefactos.tiene(&"antena")
	var cantidad: int = recompensas.size()
	# La tercera puerta solo se abre en la casilla reservada y si el generador la validó conectada.
	if cantidad > datos.puertas.size() and datos.reserva != Vector2i(-1, -1) and datos.alcanzable(datos.reserva):
		datos.puertas.append(datos.reserva)
	for i: int in range(puertas.size(), mini(datos.puertas.size(), cantidad)):
		var puerta: Puerta = Puerta.new()
		puerta.premio = recompensas[i]
		puerta.tipo = tipos_destino[i] if i < tipos_destino.size() else &""
		puerta.position = datos.centro(datos.puertas[i])
		puerta.rotulo_abajo = Puerta.rotulo_debajo(datos.puertas[i])
		add_child(puerta)
		if despejada:
			puerta.abrir()
		puertas.append(puerta)
	if antena:
		for i: int in range(mini(puertas.size(), previsiones.size())):
			puertas[i].mostrar_prevision(previsiones[i])
	var limites: Rect2 = RotulosMundo.limites_interiores(datos)
	if limites.size != Vector2.ZERO:
		limites = Rect2(global_position + limites.position, limites.size)
	for puerta: Puerta in puertas:
		puerta.ajustar_limites(limites)

## Objetos solo visuales: el puesto de la tienda y los pedestales de la Archivista (casillas MUEBLE: sólidas).
func _decorar() -> void:
	var sitios: Array[Array] = []
	if tipo == &"tienda":
		sitios.append([&"tienda", datos.centro(datos.tamano / 2)])
	for punto: Vector2i in datos.pedestales:
		sitios.append([&"pedestal", datos.centro(punto)])
	for sitio: Array in sitios:
		var adorno: Node2D = Node2D.new()
		adorno.position = sitio[1]
		OrdenDibujo.preparar(adorno)
		add_child(adorno)
		if Figura.crear(adorno, sitio[0], DatosSala.TILE * 0.5) == null:
			adorno.queue_free()
		else:
			adornos.append(adorno)
			if sitio[0] == &"tienda":
				Luces.crear(adorno, &"recompensa")


## Rompe la grieta: la casilla pasa a suelo para la física, el dibujo y la navegación.
func abrir_grieta(celda: Vector2i) -> void:
	if not datos.tiene_oculta() or celda != datos.grieta:
		return
	datos.poner(celda, DatosSala.Tile.SUELO)
	if is_instance_valid(_mapa_sala):
		_mapa_sala.abrir(celda)
	navegacion.abrir(celda)
	_alcanzables = datos.inundar()


## V2-1: posición (global) libre más cercana a `pos` (global) para un cuerpo de radio `radio`: casilla transitable,
## alcanzable desde la entrada y sin solaparse con casillas sólidas. Si `pos` ya cumple, la devuelve tal cual.
## TODA aparición dinámica (enemigos, invocados, crías, torretas, señuelos, recogibles) pasa por aquí.
func punto_libre(pos: Vector2, radio: float = DatosEnemigos.RADIO) -> Vector2:
	if datos == null:
		return pos
	if _alcanzables.is_empty():
		_alcanzables = datos.inundar()
	var origen_sala: Vector2 = global_position if is_inside_tree() else position
	var local: Vector2 = pos - origen_sala
	if _cabe(local, radio):
		return pos
	var origen: Vector2i = Vector2i((local / DatosSala.TILE).floor())
	var mejor: Vector2 = Vector2.INF
	var distancia: float = INF
	var limite: int = maxi(datos.tamano.x, datos.tamano.y)
	for anillo: int in range(limite):
		# Las casillas del anillo siguiente están al menos a (anillo - 1) casillas: si ya hay una más cerca, se para.
		if mejor != Vector2.INF and (anillo - 1) * DatosSala.TILE > sqrt(distancia):
			break
		for y: int in range(origen.y - anillo, origen.y + anillo + 1):
			for x: int in range(origen.x - anillo, origen.x + anillo + 1):
				if maxi(absi(x - origen.x), absi(y - origen.y)) != anillo:
					continue
				var centro: Vector2 = datos.centro(Vector2i(x, y))
				var actual: float = centro.distance_squared_to(local)
				if actual < distancia and _cabe(centro, radio):
					distancia = actual
					mejor = centro
	return mejor + origen_sala if mejor != Vector2.INF else pos


## Versión para quien no conoce la sala: busca la sala que contiene a `nodo` (si no hay, devuelve `pos`).
static func libre_para(nodo: Node, pos: Vector2, radio: float = DatosEnemigos.RADIO) -> Vector2:
	var actual: Node = nodo
	while actual != null and not actual is Sala:
		actual = actual.get_parent()
	return (actual as Sala).punto_libre(pos, radio) if actual != null else pos


## ¿Un cuerpo de radio `radio` con centro en `local` está en casilla alcanzable y sin tocar casillas sólidas?
func _cabe(local: Vector2, radio: float) -> bool:
	var celda: Vector2i = Vector2i((local / DatosSala.TILE).floor())
	var limites: Rect2i = Rect2i(Vector2i.ZERO, datos.tamano)
	if not limites.has_point(celda) or _alcanzables.is_empty() or _alcanzables[celda.y * datos.tamano.x + celda.x] == 0:
		return false
	var desde: Vector2i = Vector2i(((local - Vector2.ONE * radio) / DatosSala.TILE).floor())
	var hasta: Vector2i = Vector2i(((local + Vector2.ONE * radio) / DatosSala.TILE).floor())
	for y: int in range(desde.y, hasta.y + 1):
		for x: int in range(desde.x, hasta.x + 1):
			var punto: Vector2i = Vector2i(x, y)
			if limites.has_point(punto) and datos.transitable(y * datos.tamano.x + x):
				continue
			var caja: Rect2 = Rect2(Vector2(punto) * DatosSala.TILE, Vector2.ONE * DatosSala.TILE)
			var cerca: Vector2 = local.clamp(caja.position, caja.end)
			if cerca.distance_to(local) < radio - 0.01:
				return false
	return true


## Radio del cuerpo de un tipo de enemigo (el jefe es más grande).
static func radio_de(id: StringName) -> float:
	return DatosJefes.RADIO if id == &"jefe" else DatosEnemigos.RADIO


func agregar_interactuable(objeto: Interactuable) -> void:
	interactuables.append(objeto)
	if objeto.tipo == &"grieta":
		objeto.roto.connect(func(grieta: Interactuable) -> void: abrir_grieta(grieta.celda))
	add_child(objeto)


## Vuelve a cerrar la sala con oleadas extra (hackeo de terminal, cofre trampa, eventos de pelea).
func reabrir(extra: Array[Array], elites: int = 0) -> void:
	if _murio or extra.is_empty():
		return
	oleadas.append_array(extra)
	_forzar_elites += elites
	_elites_opcionales += elites
	despejada = false
	_termino = false
	_limpia = false
	_espera = DatosZonas.PAUSA_OLEADA
	for puerta: Puerta in puertas:
		puerta.cerrar()


func _crear_camara() -> void:
	_camara = Camera2D.new()
	_camara.zoom = Vector2.ONE * DatosZonas.CAMARA_ZOOM
	_camara.position = jugador.position
	_camara.limit_left = 0
	_camara.limit_top = 0
	_camara.limit_right = datos.tamano.x * DatosSala.TILE
	_camara.limit_bottom = datos.tamano.y * DatosSala.TILE
	add_child(_camara)
	_camara.make_current()


## Luz y ambiente (fase 4): oscuridad con el acento de la zona, luces del jugador y la decoración, y bits flotando.
func _crear_ambiente(zona: int) -> void:
	ambiente = CanvasModulate.new()
	ambiente.color = color_ambiente(zona, tipo == &"hub")
	add_child(ambiente)
	luces = Luces.new()
	luces.foco = jugador
	add_child(luces)
	# V2-4: la luz del jugador toma el color de su skin (la de serie, el de siempre).
	Luces.crear(jugador, &"jugador", Vector2.ZERO, DatosSkins.color_luz(Guardado.historia, jugador.clase, Juego.meta))
	Luces.crear(jugador, &"jugador_calida")
	for centro: Vector2 in _mapa_sala.luminosas:
		Luces.crear(self, &"decoracion", centro + Vector2(0, -DatosSala.TILE * 0.5), DatosZonas.ACENTOS[zona - 1] if tipo != &"hub" else Color(0, 0, 0, 0))
	Efectos.preparar_pantalla()
	if Efectos.activados():
		add_child(FondoZona.crear(zona, tipo == &"hub", datos))
		var acento: Color = DatosZonas.ACENTOS[zona - 1] if tipo != &"hub" else Paleta.TINTA
		add_child(Particulas.ambiente(Rect2(Vector2.ZERO, Vector2(datos.tamano) * DatosSala.TILE), acento))
	# Contra los tirones (fase 4B): recursos cargados una vez y pipelines compilados mientras la sala sale del fundido.
	Precalentar.recursos()
	var muestra: Precalentar = Precalentar.crear()
	if muestra != null:
		jugador.add_child(muestra)


static func color_ambiente(zona: int, hub: bool) -> Color:
	if hub:
		return DatosArte.AMBIENTE_HUB
	return DatosArte.AMBIENTE_ZONAS[clampi(zona, 1, DatosArte.AMBIENTE_ZONAS.size()) - 1]


## Cambia la oscuridad de la sala (el desafío "a oscuras"). Sin pantalla no hace nada.
func oscurecer(color: Color) -> void:
	if is_instance_valid(ambiente):
		ambiente.color = color


## V2.1: la cámara de la sala (las cinemáticas de jefe la mueven) y el punto al que apunta cuando sigue al jugador.
func camara() -> Camera2D:
	return _camara


func objetivo_camara() -> Vector2:
	return jugador.position + jugador.frente * DatosZonas.CAMARA_ADELANTO


func _process(delta: float) -> void:
	if _camara == null:
		return
	# Con `camara_libre` una cinemática (CineJefe) lleva la cámara; la sala solo le pone la sacudida.
	if not camara_libre:
		_camara.position = _camara.position.lerp(objetivo_camara(), 1.0 - exp(-DatosZonas.CAMARA_SUAVIZADO * delta))
	_camara.offset = Efectos.desplazamiento(delta / Engine.time_scale)


func _physics_process(delta: float) -> void:
	tiempo += delta
	if _termino:
		return
	if not _cola.is_empty():
		_soltar_cola()
	if _vivos > 0 or _en_vista > 0 or not _cola.is_empty():
		return
	if oleada > _superadas:
		_superadas = oleada
		oleada_superada.emit(oleada)
	if oleada == oleadas.size():
		if not _limpia:
			for amenaza: Node in get_tree().get_nodes_in_group(&"peligros"):
				if amenaza.get_parent() == self and not (amenaza as Peligro).repetir:
					return
			_limpiar()
		if _xp_pendiente == 0 and get_tree().get_node_count_in_group(&"xp_sala") == 0:
			Eventos.publicar_sala_despejada(self)
			_finalizar(true)
		return
	_espera -= delta
	if _espera <= 0.0:
		_preparar_oleada()


func _preparar_oleada() -> void:
	var mezcla: Array = oleadas[oleada]
	oleada += 1
	_forzar_elites += modo.elites_oleada(self)
	# V2-5: con tope de vivos (Arcade) lo que no cabe espera en la cola y entra como refuerzo.
	var tope: int = modo.tope_vivos()
	var cabe: int = mezcla.size() if tope <= 0 else clampi(tope - _vivos - _en_vista, 0, mezcla.size())
	for indice: int in range(cabe, mezcla.size()):
		_cola.append(mezcla[indice])
	_avisar(mezcla.slice(0, cabe))


## Avisos de aparición de una tanda de enemigos en los puntos de aparición de la sala.
func _avisar(mezcla: Array) -> void:
	_en_vista += mezcla.size()
	var puntos: Array[Vector2i] = []
	for id: StringName in mezcla:
		if puntos.is_empty():
			puntos = datos.apariciones.duplicate()
		var reserva: Vector2i = puntos.pop_at(mundo.randi_range(0, puntos.size() - 1))
		var aviso: AvisoAparicion = AvisoAparicion.new()
		aviso.tipo = id
		aviso.position = to_local(punto_libre(to_global(datos.centro(reserva)), radio_de(id)))
		aviso.terminado.connect(_aparecer)
		add_child(aviso)


## V2-5: hace entrar a la cola de la oleada lo que quepa bajo el tope de vivos.
func _soltar_cola() -> void:
	var libre: int = modo.tope_vivos() - _vivos - _en_vista if modo.tope_vivos() > 0 else _cola.size()
	if libre <= 0:
		return
	var tanda: Array = _cola.slice(0, libre)
	_cola = _cola.slice(libre)
	_avisar(tanda)


func _refuerzo(id: StringName, pos: Vector2, invocador: Enemigo) -> void:
	_en_vista += 1
	var aviso: AvisoAparicion = AvisoAparicion.new()
	aviso.tipo = id
	aviso.position = to_local(punto_libre(pos, radio_de(id)))
	var origen: int = invocador.raiz if invocador.raiz != 0 else invocador.get_instance_id()
	if origen != invocador.get_instance_id() and is_instance_id_valid(origen):
		(instance_from_id(origen) as Enemigo).refuerzos_pendientes += 1
	aviso.terminado.connect(_aparecer.bind(invocador.get_instance_id(), origen))
	add_child.call_deferred(aviso)

func _aparecer(id: StringName, pos: Vector2, dueno: int = 0, origen: int = 0) -> void:
	if _termino:
		return
	if origen == 0:
		origen = dueno
	# Muerto el jefe, los refuerzos que estaban avisando ya no aparecen (también en Infinito `arena`).
	if dueno != 0 and (tipo == &"jefe" or (_jefe_id != 0 and origen == _jefe_id)) and (not is_instance_valid(jefe) or jefe.salud.vida <= 0.0):
		_en_vista -= 1
		return
	var zona: int = Juego.partida["zona"]
	var guion: String = DatosJefes.GUIONES[DatosZonas.JEFES[zona - 1]] if id == &"jefe" else DatosEnemigos.GUIONES[id]
	var enemigo: Enemigo = load(guion).new()
	var visto: String = String(DatosZonas.JEFES[zona - 1]) if id == &"jefe" else String(id)
	var vistos: Array = Juego.partida.get_or_add("vistos", [])
	if not visto in vistos:
		vistos.append(visto)
	var escala: float = modo.escala_vida(self, zona)
	var escala_dano: float = modo.escala_dano(self, zona)
	enemigo.elite = tipo == &"elite" and not _elite_presentado and dueno == 0 and id == tipo_elite()
	if _forzar_elites > 0 and dueno == 0 and not enemigo.elite and id != &"jefe":
		enemigo.elite = true
		if _forzar_elites <= _elites_opcionales:
			_elites_opcionales -= 1
			_opcionales[enemigo.get_instance_id()] = true
		_forzar_elites -= 1
	enemigo.invocado = dueno != 0
	_elite_presentado = _elite_presentado or enemigo.elite
	if Juego.partida.get("sobrecarga", false):
		escala *= DatosMeta.SOBRECARGA_COMBATE
		escala_dano *= DatosMeta.SOBRECARGA_COMBATE
	# «Enemigos duros» los hace más resistentes, no más letales (B-029: tope de daño por golpe).
	escala *= Modificadores.escala_enemigos()
	enemigo.escala_vida = escala * (DatosZonas.VIDA_ELITE if enemigo.elite else 1.0) * (DatosEnemigos.INVOCADO_VIDA if enemigo.invocado else 1.0)
	enemigo.escala_dano = escala_dano * (DatosZonas.DANO_ELITE if enemigo.elite else 1.0)
	enemigo.position = to_local(punto_libre(pos, radio_de(id)))
	enemigo.navegacion = navegacion
	enemigo.objetivo = jugador
	_en_vista -= 1
	_vivos += 1
	enemigo.refuerzo.connect(_refuerzo)
	enemigo.companeros = _enemigos
	_enemigos.append(enemigo)
	if dueno != 0:
		# Los invocados de invocados (gusanitos de gusanos) cuentan también para el tope del invocador original.
		enemigo.raiz = origen
		var invocador: Enemigo = instance_from_id(dueno) as Enemigo if is_instance_id_valid(dueno) else null
		if invocador != null:
			invocador.refuerzos_pendientes -= 1
			invocador.invocados.append(enemigo.get_instance_id())
		var raiz: Enemigo = instance_from_id(origen) as Enemigo if is_instance_id_valid(origen) else null
		if raiz != null:
			if origen != dueno:
				raiz.refuerzos_pendientes -= 1
				raiz.invocados.append(enemigo.get_instance_id())
			if raiz is Jefe:
				enemigo.escala_dano = DatosJefes.ESCALA_INVOCADOS * (DatosMeta.SOBRECARGA_COMBATE if Juego.partida.get("sobrecarga", false) else 1.0)
				# Fase 8R: los invocados de jefe mueren de 1–2 golpes del arma de base (no tapan al jefe).
				enemigo.escala_vida = DatosJefes.INVOCADO_GOLPES * DatosArmas.dano_referencia(jugador.clase) / float(DatosEnemigos.TIPOS[id]["vida"])
	if enemigo is Jefe:
		modo.preparar_jefe(enemigo as Jefe, self)
	add_child(enemigo)
	if enemigo is Jefe:
		jefe = enemigo as Jefe
		_jefe_id = enemigo.get_instance_id()
	Sonido.sfx(&"enemigo_aparece", pos)


func _al_morir_enemigo(nodo: Node2D, pos: Vector2) -> void:
	var enemigo: Enemigo = nodo as Enemigo
	_enemigos.erase(enemigo)
	if _termino or nodo.get_parent() != self:
		return
	_vivos -= 1
	if enemigo.desvanecido:
		if _vivos == 0 and _en_vista == 0:
			_espera = modo.pausa_oleada()
		return
	eliminados += 1
	# Un proyectil también puede matar desde la notificación de física.
	_xp_pendiente += 1
	var xp: int = DatosEnemigos.TIPOS[enemigo.tipo]["xp"]
	if enemigo.invocado:
		xp = maxi(1, roundi(xp * DatosEnemigos.INVOCADO_XP))
	var artefacto: bool = enemigo.elite
	if artefacto and _opcionales.has(enemigo.get_instance_id()) and permiso_artefacto.is_valid():
		artefacto = permiso_artefacto.call()
	_agregar_xp.call_deferred(pos, xp, artefacto, enemigo.invocado)
	if _vivos == 0 and _en_vista == 0:
		_espera = modo.pausa_oleada()


## Sin enemigos vivos ni por aparecer y sin botín en el aire: lo ganado ya está en la partida (punto de control).
func en_calma() -> bool:
	if _vivos > 0 or _en_vista > 0 or _xp_pendiente > 0 or oleada < oleadas.size() or not _cola.is_empty():
		return false
	for hijo: Node in get_children():
		if hijo is Recogible:
			return false
	return true


## Tipo más caro de las oleadas de la sala: el que se convierte en élite.
func tipo_elite() -> StringName:
	var mejor: StringName = &""
	var coste: int = -1
	for mezcla: Array in oleadas:
		for id: StringName in mezcla:
			if int(DatosZonas.COSTES.get(id, 0)) > coste:
				coste = int(DatosZonas.COSTES.get(id, 0))
				mejor = id
	return mejor


func _agregar_xp(pos: Vector2, cantidad: int, artefacto: bool = false, invocado: bool = false) -> void:
	_xp_pendiente -= 1
	if _termino:
		return
	if artefacto:
		_agregar_recogible(pos, &"artefacto", 1)
	_agregar_recogible(pos, &"xp", cantidad)
	if invocado:
		return
	_agregar_recogible(pos + Vector2.RIGHT * 2, &"bits", DatosZonas.BITS_BAJA)
	_agregar_recogible(pos + Vector2.LEFT * 2, &"datos", DatosZonas.DATOS_BAJA)


func _agregar_recogible(pos: Vector2, moneda: StringName, cantidad: int) -> void:
	var memoria: Recogible = Recogible.new()
	memoria.tipo = moneda
	if moneda == &"artefacto":
		memoria.artefacto.connect(artefacto_recogido.emit)
	memoria.cantidad = cantidad
	memoria.objetivo = jugador
	memoria.position = to_local(punto_libre(pos, DatosArte.RECOGIBLE_RADIO))
	memoria.atraido = _limpia
	add_child(memoria)


func _al_danar_jugador(cantidad: float, vida: float) -> void:
	dano_recibido += cantidad
	Juego.partida["vida"] = vida


func _al_morir_jugador() -> void:
	_finalizar(false)


func _limpiar() -> void:
	_limpia = true
	for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		var bala: Proyectil = nodo as Proyectil
		bala.retirar()
	for nodo: Node in get_tree().get_nodes_in_group(&"xp_sala"):
		var memoria: Recogible = nodo as Recogible
		memoria.atraido = true


func _finalizar(victoria: bool) -> void:
	if _murio or (_termino and victoria):
		return
	_murio = not victoria
	_termino = true
	despejada = victoria
	if victoria:
		# Regenerar al despejar: solo el primer despeje real; ni al continuar la sala ya despejada ni tras reabrirla (B-021).
		if tipo not in DatosMapa.TRANQUILAS and not sin_combate and not _regenerada:
			_regenerada = true
			jugador.salud.curar(jugador.salud.maxima() * DatosMeta.bono(&"defensa_regenerar_sala"))
			if is_inside_tree() and is_instance_valid(jugador):
				Efectos.disparar(&"sala_despejada", self, jugador.global_position, Vector2.UP, jugador.figura)
		for puerta: Puerta in puertas:
			puerta.abrir()
	finalizada.emit(victoria, {"eliminados": eliminados, "dano_recibido": dano_recibido, "tiempo": tiempo})


func _al_elegir_puerta(_indice: int) -> void:
	if is_inside_tree() and is_instance_valid(jugador):
		Efectos.disparar(&"puerta_entrar", self, jugador.global_position, Vector2.UP, jugador.figura)

func _crear_peligros(zona: int) -> void:
	var ajuste: Dictionary = DatosZonas.PELIGROS[zona - 1]
	for y: int in range(datos.tamano.y):
		for x: int in range(datos.tamano.x):
			if datos.rejilla[y * datos.tamano.x + x] != DatosSala.Tile.PELIGRO:
				continue
			var peligro: Peligro = Peligro.new()
			peligro.position = datos.centro(Vector2i(x, y))
			peligro.objetivo = jugador
			peligro.repetir = true
			peligro.aviso = DatosZonas.PELIGRO_AVISO
			peligro.duracion = DatosZonas.PELIGRO_ACTIVO
			peligro.forma = Peligro.Forma.BALDOSA
			peligro.radio = DatosSala.TILE * 0.5
			peligro.golpe = Golpe.new(ajuste["dano"])
			peligro.golpe.etiquetas.append(&"peligro")
			if ajuste["estado"] != &"":
				peligro.golpe.agregar_estado(ajuste["estado"])
			if ajuste["forma"] == &"laser":
				peligro.forma = Peligro.Forma.LASER
				peligro.radio = DatosEnemigos.LASER_ANCHO
				var fin: int = x + 1
				while fin < datos.tamano.x and fin - x <= DatosZonas.LASER_TILES and datos.transitable(y * datos.tamano.x + fin):
					fin += 1
				peligro.position.x -= DatosSala.TILE * 0.5
				peligro.segmento = Vector2.RIGHT * (fin - x) * DatosSala.TILE
			add_child(peligro)
