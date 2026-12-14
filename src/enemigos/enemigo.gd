class_name Enemigo
extends CharacterBody2D

enum Estado {APARECER, POSICIONARSE, AVISO, ATACAR, RECUPERARSE}
signal refuerzo(id: StringName, pos: Vector2, invocador: Enemigo)

var estado: Estado = Estado.APARECER
var modificador: StringName
var invocados: Array[int] = []
var refuerzos_pendientes: int = 0
var escala_vida: float = 1.0
var escala_dano: float = 1.0
var elite: bool = false
var invocado: bool = false
# Id del invocador original (el jefe o el Daemon): los hijos de invocados cuentan en su tope.
var raiz: int = 0
# Retirado por la muerte de su jefe: sin botín, sin explosión ni división.
var desvanecido: bool = false
# Lista de enemigos vivos que comparte la Sala; vacía si el enemigo vive fuera de una sala.
var companeros: Array[Enemigo] = []
var _detectado: bool = false
var tipo: StringName
var objetivo: Jugador
var navegacion: NavegacionSala
var salud: Salud
var frente: Vector2 = Vector2.LEFT
var aviso_restante: float = 0.0

## Sprite del enemigo (null si no carga: se dibuja el marcador).
var figura: Figura
var _reloj: float = 0.0
var _datos: Dictionary
var _proximo_ataque: float = 0.0
var _rumbo_ataque: Vector2 = Vector2.LEFT
var _fin_aviso: Vector2
var _empuje: Vector2 = Vector2.ZERO
var _fuga_fx: float = -1.0
## Vida justo antes del golpe en curso (el robo de vida no cuenta el daño que sobra al matar).
var _vida_antes_golpe: float = 0.0
## V2.2 (variedad de ataques): variante de la zona (DatosZonas.VARIANTES) y si el ataque que avisa ahora lleva su estado.
var variante: Dictionary = {}
var cargado: bool = false
var _ataques_variante: int = 0
var _arco_reloj: float = 0.0
var _refuerzos_marca: int = 0
var _dibujo_activo: bool = false
static var _rayo_aviso: PhysicsRayQueryParameters2D


func _ready() -> void:
	_datos = DatosEnemigos.TIPOS[tipo]
	var estadisticas: Estadisticas = Estadisticas.new({&"vida_max": _datos["vida"] * escala_vida})
	if elite:
		if modificador == &"":
			modificador = DatosEnemigos.MODIFICADORES[Juego.rng.randi_range(0, DatosEnemigos.MODIFICADORES.size() - 1)]
		if modificador == &"blindado":
			estadisticas.modificar(&"elite", &"armadura", DatosEnemigos.ELITE_ARMADURA)
	salud = Salud.new(estadisticas)
	# Revisión 8Q: el Quemado que le aplica NULL es relativo al arma de base de su clase.
	salud.estados.quemado_dano = DatosArmas.dano_relativo(DatosCombate.QUEMADO_MULTIPLO)
	salud.preparando.connect(_preparar_impacto)
	salud.confirmado.connect(_confirmar_impacto)
	salud.muerto.connect(_notificar_baja)
	salud.danado.connect(_al_recibir)
	salud.muerto.connect(_al_morir)
	salud.bloqueado.connect(_al_bloquear)
	salud.curado.connect(_al_curar)
	salud.estados.aplicado.connect(_al_aplicar_estado)
	salud.estados.congelado_nuevo.connect(_al_congelar)
	salud.estados.acabado.connect(_al_acabar_estado)
	_preparar_variante()
	var circulo: CircleShape2D = CircleShape2D.new()
	circulo.radius = DatosEnemigos.RADIO
	var forma: CollisionShape2D = CollisionShape2D.new()
	forma.shape = circulo
	add_child(forma)
	collision_layer = DatosCombate.ENEMIGOS
	collision_mask = DatosCombate.MUNDO
	add_to_group(DatosCombate.GRUPO_ENEMIGOS)
	# V2-1: se ordena por los pies de su Figura (OrdenDibujo).
	OrdenDibujo.preparar(self)
	crear_figura()
	if figura != null:
		figura.aparecer()
	if elite:
		Efectos.disparar(&"elite_aparece", get_parent(), global_position, Vector2.UP, figura)
		if Efectos.activados():
			add_child(Particulas.aura(DatosArte.CONTORNO_ELITE, DatosArte.AURA_ELITE_RADIO))
	# Sus avisos de ataque (dibujados en _draw) brillan en HDR; el sprite es hijo y no se ve afectado.
	self_modulate = DatosArte.hdr(DatosArte.AVISO_HDR)


## Sprite desde los manifiestos con sus acentos emisivos y contorno (rojo tenue; dorado si es élite).
func crear_figura() -> void:
	figura = Figura.crear(self, id_sprite(), pie_sprite())
	if figura == null:
		return
	var zona: int = clampi(int(Juego.partida.get("zona", 1)), 1, DatosZonas.ACENTOS.size())
	figura.modulate = Color.WHITE.lerp(DatosZonas.ACENTOS[zona - 1], DatosArte.TINTE_ZONA)
	figura.emitir(DatosArte.EMISION_ENEMIGO)
	if elite:
		figura.contorno(DatosArte.CONTORNO_ELITE)
	else:
		figura.contorno(DatosArte.CONTORNO_ENEMIGO, DatosArte.CONTORNO_ENEMIGO_ALFA)


## Id del sprite en los manifiestos (los jefes y la sombra lo cambian).
func id_sprite() -> StringName:
	return tipo


func pie_sprite() -> float:
	return DatosArte.PIE_ENEMIGO


## Animación según la máquina de estados (aviso, ataque o movimiento), volteo y tinte de estado.
func actualizar_figura() -> void:
	figura.mirar(frente)
	figura.tenir(Figura.estado_visible(salud.estados))
	match estado:
		Estado.AVISO:
			figura.animar(&"aviso")
		Estado.ATACAR:
			figura.animar(&"atacar")
		_:
			figura.animar(&"mover")


func _physics_process(delta: float) -> void:
	if salud.vida <= 0.0 or objetivo.salud.vida <= 0.0:
		return
	_reloj += delta
	salud.avanzar(delta)
	if salud.vida <= 0.0:
		return
	_proximo_ataque = maxf(0.0, _proximo_ataque - delta)
	_empuje = _empuje.move_toward(Vector2.ZERO, DatosCombate.EMPUJE_FRENADO * delta)
	_avanzar_arco(delta)
	var factor: float = salud.estados.factor_velocidad()
	var direccion: Vector2 = Vector2.ZERO
	if factor <= 0.0:
		aviso_restante = 0.0
		estado = Estado.RECUPERARSE
	elif estado == Estado.ATACAR and ataque_en_curso(delta, factor):
		_refrescar_visual()
		return
	elif aviso_restante > 0.0:
		aviso_restante = maxf(0.0, aviso_restante - delta)
		if aviso_restante <= 0.0:
			estado = Estado.ATACAR
			atacar(_rumbo_ataque)
	elif objetivo.camuflaje <= 0.0:
		estado = Estado.RECUPERARSE if _proximo_ataque > 0 else Estado.POSICIONARSE
		var distancia: float = global_position.distance_to(objetivo.global_position)
		var ve_objetivo: bool = AreaDano.visible_entre(self, global_position, objetivo.global_position)
		if not _detectado and distancia <= DatosEnemigos.DETECCION * objetivo.estadisticas.obtener(&"deteccion"):
			alertar()
		var hacia: Vector2 = global_position.direction_to(objetivo.global_position)
		if hacia != Vector2.ZERO:
			orientarse(hacia, delta)
		if _proximo_ataque <= 0.0 and ve_objetivo and distancia <= float(_datos["alcance"]) and puede_atacar():
			_rumbo_ataque = frente
			_cargar_variante()
			preparar_aviso()
			aviso_restante = _datos["aviso"]
			_proximo_ataque = float(_datos["intervalo"])
			estado = Estado.AVISO
			if figura != null:
				figura.anticipar()
			Sonido.sfx(&"enemigo_aviso", global_position)
		elif _detectado:
			direccion = (rumbo_movimiento(distancia, ve_objetivo) + _separacion()).limit_length()
	var rapidez: float = float(_datos["velocidad"]) * (DatosEnemigos.ELITE_VELOCIDAD if modificador == &"veloz" else 1.0) * Contratos.velocidad_enemigos()
	velocity = direccion * rapidez * factor + _empuje
	move_and_slide()
	_refrescar_visual()


func _refrescar_visual() -> void:
	if figura != null:
		actualizar_figura()
	var necesita_dibujo: bool = figura == null or aviso_restante > 0.0 or has_meta(&"destello") or (elite and figura.material_entidad() == null)
	if necesita_dibujo or _dibujo_activo:
		queue_redraw()
		_dibujo_activo = necesita_dibujo


func rumbo_movimiento(_distancia: float, _visible: bool) -> Vector2:
	var destino: Vector2 = destino_persecucion()
	# B-050: ya está encima de su presa. Sin esto daba un paso entero, la sobrepasaba y volvía en cada fotograma: el
	# Cortafuegos (escudo de giro lento) la veía cambiar de lado 180° por fotograma y no atacaba nunca.
	if global_position.distance_to(destino) <= DatosEnemigos.DISTANCIA_CONTACTO:
		return Vector2.ZERO
	return navegacion.rumbo(self, destino) if navegacion != null else global_position.direction_to(destino)


## A quién persigue: al jugador o al señuelo del Rootkit si hay uno cerca (GDD §14.6).
func destino_persecucion() -> Vector2:
	for nodo: Node in get_tree().get_nodes_in_group(DatosArmas.GRUPO_SENUELOS):
		var senuelo: Node2D = nodo as Node2D
		if global_position.distance_to(senuelo.global_position) <= DatosArmas.SENUELO_ATRAER:
			return senuelo.global_position
	return objetivo.global_position


func atacar(_direccion: Vector2) -> void:
	pass


func golpe_base() -> Golpe:
	var golpe: Golpe = Golpe.new(_datos["dano"] * escala_dano, self)
	golpe.empuje = DatosEnemigos.EMPUJE
	golpe.etiquetas.append(tipo)
	if cargado:
		golpe.agregar_estado(estado_variante(), DatosEstados.QUEMADO_ATAQUE if estado_variante() == &"quemado" else 0.0)
	return golpe


## V2.2: estado de la variante de zona (&"" si no tiene).
func estado_variante() -> StringName:
	return StringName(variante.get("estado", &""))


func _preparar_variante() -> void:
	variante = DatosZonas.variante(int(Juego.partida.get("zona", 1)), tipo, int(Juego.partida.get("sala", 0)), bool(Juego.partida.get("sobrecarga", false)))
	# Los invocados no marcan (la marca llama refuerzos: sin cadenas de invocaciones).
	if invocado and estado_variante() == &"marcado":
		variante.erase("estado")
	_arco_reloj = DatosZonas.ARCO_CADA * (0.5 + 0.5 * fposmod(position.x * 0.013, 1.0))
	if estado_variante() == &"marcado" and is_instance_valid(objetivo):
		objetivo.salud.estados.marca_cumplida.connect(_al_cumplir_marca)


## ¿El ataque que empieza a avisar lleva el estado de la zona? Uno de cada `cada`; suena con el sonido del estado.
func _cargar_variante() -> void:
	cargado = false
	if estado_variante() == &"":
		return
	_ataques_variante += 1
	cargado = _ataques_variante % int(variante.get("cada", 1)) == 0
	if cargado:
		Sonido.sfx(DatosEstados.SONIDOS.get(estado_variante(), &"enemigo_aviso"), global_position)


## Marca cumplida (nadie te golpeó): quien te marcó llama un refuerzo.
func _al_cumplir_marca(fuente: int) -> void:
	if fuente != get_instance_id() or salud.vida <= 0.0 or _refuerzos_marca >= DatosEstados.MARCA_REFUERZOS_MAX or not is_inside_tree():
		return
	_refuerzos_marca += 1
	Efectos.disparar(&"enemigo_marca_refuerzo", get_parent(), global_position, Vector2.UP, figura)
	pedir_refuerzo(DatosEstados.MARCA_REFUERZO, 0)


## Núcleo: arco eléctrico con aviso hacia el compañero más cercano (cortocircuito: aplica sobrecarga).
func _avanzar_arco(delta: float) -> void:
	if not variante.get("arco", false) or not _detectado or salud.estados.factor_velocidad() <= 0.0:
		return
	_arco_reloj -= delta
	if _arco_reloj > 0.0:
		return
	_arco_reloj = DatosZonas.ARCO_CADA
	var mejor: Enemigo = null
	var distancia: float = DatosZonas.ARCO_DISTANCIA
	for nodo: Variant in _vecinos():
		if nodo == self or not is_instance_valid(nodo) or not nodo is Enemigo or (nodo as Enemigo).salud.vida <= 0.0:
			continue
		var otro: Enemigo = nodo as Enemigo
		var lejos: float = global_position.distance_to(otro.global_position)
		if lejos > 0.0 and lejos <= distancia and AreaDano.visible_entre(self, global_position, otro.global_position):
			mejor = otro
			distancia = lejos
	if mejor == null:
		return
	var arco: Peligro = Peligro.new()
	arco.objetivo = objetivo
	arco.forma = Peligro.Forma.LASER
	arco.golpe = Golpe.new(DatosZonas.ARCO_DANO * escala_dano, self)
	arco.golpe.etiquetas.append(tipo)
	arco.golpe.agregar_estado(&"sobrecarga")
	arco.position = get_parent().to_local(global_position)
	arco.segmento = mejor.global_position - global_position
	arco.radio = DatosZonas.ARCO_ANCHO
	arco.aviso = DatosZonas.ARCO_AVISO
	arco.duracion = DatosZonas.ARCO_DURACION
	get_parent().add_child(arco)
	Sonido.sfx(DatosEstados.SONIDOS[&"sobrecarga"], global_position, 0.8)
	Efectos.disparar(&"enemigo_arco", get_parent(), global_position, global_position.direction_to(mejor.global_position), figura)


func _vecinos() -> Array:
	return companeros if not companeros.is_empty() else get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS)


## Despierta a toda la oleada: cuando uno detecta al jugador, todos lo persiguen.
func alertar() -> void:
	_detectado = true
	for nodo: Variant in _vecinos():
		if is_instance_valid(nodo) and nodo is Enemigo:
			(nodo as Enemigo)._detectado = true


func _separacion() -> Vector2:
	var total: Vector2 = Vector2.ZERO
	for nodo: Variant in _vecinos():
		if nodo == self or not is_instance_valid(nodo) or nodo.is_queued_for_deletion():
			continue
		var otro: Node2D = nodo as Node2D
		var diferencia: Vector2 = global_position - otro.global_position
		var distancia: float = diferencia.length()
		if distancia > 0.0 and distancia < DatosEnemigos.RADIO_SEPARACION:
			total += diferencia / distancia * (1.0 - distancia / DatosEnemigos.RADIO_SEPARACION)
	return total.limit_length()


func _al_recibir(cantidad: float, golpe: Golpe) -> void:
	alertar()
	_empuje += golpe.direccion * golpe.empuje
	if is_instance_valid(golpe.origen) and golpe.origen is Jugador:
		Juego.partida["dano_hecho"] = float(Juego.partida.get("dano_hecho", 0.0)) + cantidad
	if is_instance_valid(golpe.origen) and golpe.origen == objetivo:
		objetivo.mejoras.robar_vida(minf(cantidad, _vida_antes_golpe))
		Eventos.publicar_golpe_dado(golpe)
		# V2.2: contramedidas: golpear a quien te silenció o marcó lo rompe; golpear a cualquiera descarga la sobrecarga.
		objetivo.salud.estados.romper_fuente(get_instance_id())
		objetivo.salud.estados.descargar()
	if not golpe.etiquetas.has(&"periodico"):
		Sonido.sfx(&"golpe_critico" if golpe.critico else &"golpe", global_position)
		if figura != null and salud.vida > 0.0:
			figura.danar()
			figura.pulso(Vector2(1.2, 0.82), 0.11)
	Efectos.impacto(self, cantidad, golpe, salud.vida <= 0.0)


func _al_bloquear(_golpe: Golpe) -> void:
	if is_inside_tree():
		Efectos.disparar(&"escudo_bloquea", get_parent(), global_position + frente * 8.0, frente)
	if figura != null:
		figura.temblar(2.0, 0.12)


func _al_curar(cantidad: float) -> void:
	if cantidad >= 1.0 and is_inside_tree():
		Efectos.disparar(&"elite_vampiro", get_parent(), global_position, Vector2.UP, figura)


func _al_aplicar_estado(id: StringName) -> void:
	if is_inside_tree():
		Efectos.disparar(StringName("estado_" + String(id)), get_parent(), global_position, Vector2.UP, figura)


func _al_congelar() -> void:
	if is_inside_tree():
		Efectos.disparar(&"estado_congelado", get_parent(), global_position, Vector2.UP, figura)


func _al_acabar_estado(id: StringName) -> void:
	if is_inside_tree():
		Efectos.disparar(StringName("estado_" + String(id) + "_fin"), get_parent(), global_position, Vector2.UP, figura)


func _al_morir(_golpe: Golpe) -> void:
	if modificador == &"explosivo" and not desvanecido:
		var bomba: Peligro = crear_peligro(global_position)
		bomba.golpe.dano = DatosEnemigos.EXPLOSION_ELITE * escala_dano
		get_parent().add_child.call_deferred(bomba)
	remove_from_group(DatosCombate.GRUPO_ENEMIGOS)
	if figura != null and not desvanecido:
		figura.soltar()
	if Efectos.activados():
		Fx.lanzar(get_parent(), &"muerte", global_position, Vector2.RIGHT, 1.0, Paleta.ENEMIGO)
	if not self is Jefe:
		Efectos.disparar(&"enemigo_muerte", get_parent(), global_position)
	Eventos.publicar_enemigo_muerto(self, global_position)
	queue_free()


func _marcar_disparo() -> void:
	var alcance: float = DatosEnemigos.VELOCIDAD_BALA * DatosCombate.PROYECTIL_DURACION
	var destino: Vector2 = global_position + _rumbo_ataque * alcance
	if _rayo_aviso == null:
		_rayo_aviso = PhysicsRayQueryParameters2D.create(global_position, destino, DatosCombate.MUNDO)
	else:
		_rayo_aviso.from = global_position
		_rayo_aviso.to = destino
	var contacto: Dictionary = get_world_2d().direct_space_state.intersect_ray(_rayo_aviso)
	_fin_aviso = contacto.get("position", destino)


func _draw() -> void:
	var color: Color = Efectos.color_destello(self, Paleta.ENEMIGO)
	if figura == null:
		dibujar_cuerpo(color)
		draw_line(frente * 3.0 - frente.orthogonal() * 2.0, frente * 3.0 + frente.orthogonal() * 2.0, color, 2.0)
	# Sin shader (efectos apagados o sin pantalla) el aura dorada de élite sigue dibujada.
	if elite and (figura == null or figura.material_entidad() == null):
		draw_circle(Vector2.ZERO, DatosEnemigos.RADIO + 6, Color.GOLD, false, 1.5)
	if aviso_restante > 0.0:
		_dibujar_aviso()


func _dibujar_aviso() -> void:
	var progreso: float = 1.0 - aviso_restante / float(_datos["aviso"])
	var color: Color = Color(Paleta.ENEMIGO, lerpf(0.4, 0.95, progreso))
	# V2.2: un ataque cargado avisa con el color y el glifo de su estado.
	if cargado:
		color = Color(DibujoEstados.color(estado_variante()), color.a)
	dibujar_aviso(color, progreso)
	if cargado:
		DibujoEstados.sello(self, estado_variante(), Vector2(0.0, -DatosEnemigos.RADIO - 9.0), color.a)


func dibujar_aviso(color: Color, progreso: float) -> void:
	var angulo: float = _rumbo_ataque.angle()
	draw_arc(Vector2.ZERO, _datos["alcance"], angulo - 0.95, angulo + 0.95, 18, color, 1.3 + progreso, true)


func dibujar_cuerpo(color: Color) -> void:
	draw_circle(Vector2.ZERO, DatosEnemigos.RADIO, Paleta.FONDO)
	draw_arc(Vector2.ZERO, DatosEnemigos.RADIO, frente.angle() + 0.5, frente.angle() + TAU - 0.5, 24, color, 2.0, true)


func preparar_aviso() -> void:
	pass

func orientarse(hacia: Vector2, _delta: float) -> void:
	frente = hacia

func bloquea(_golpe: Golpe) -> bool:
	return false

func puede_atacar() -> bool:
	return true

func ataque_en_curso(_delta: float, _factor: float) -> bool:
	return false

func crear_peligro(pos: Vector2) -> Peligro:
	var peligro: Peligro = Peligro.new()
	peligro.objetivo = objetivo
	peligro.golpe = golpe_base()
	peligro.position = get_parent().to_local(pos)
	return peligro

func atacar_area(direccion: Vector2, radio: float, arco: float = TAU) -> void:
	var area: AreaDano = AreaDano.new()
	area.golpe = golpe_base()
	area.bando_jugador = false
	area.radio = radio
	area.rumbo = direccion
	area.arco = arco
	add_child(area)
	area.golpear()
	area.queue_free()

func esquiva(pos: Vector2) -> Vector2:
	var distancia: float = pos.distance_to(global_position)
	if distancia > float(_datos["alcance"]) + DatosClases.RADIO:
		return Vector2.ZERO
	var fuera: Vector2 = global_position.direction_to(pos)
	return fuera if fuera != Vector2.ZERO else -frente

func esquiva_linea(pos: Vector2, ancho: float) -> Vector2:
	var lateral: Vector2 = _rumbo_ataque.orthogonal()
	var delta_pos: Vector2 = pos - global_position
	if delta_pos.dot(_rumbo_ataque) < 0 or absf(delta_pos.dot(lateral)) > ancho + DatosClases.RADIO:
		return Vector2.ZERO
	return lateral if delta_pos.dot(lateral) >= 0 else -lateral

## Retirada por la muerte de su jefe: desaparece sin botín ni efectos de muerte (la Sala no la cuenta como baja).
func desvanecer() -> void:
	desvanecido = true
	if salud.vida > 0.0:
		salud.recibir.call_deferred(Golpe.new(salud.maxima() * DatosJefes.DESVANECER_DANO))

## Invocado por un jefe (directamente o por un invocado suyo).
func de_jefe() -> bool:
	return invocado and is_instance_id_valid(raiz) and instance_from_id(raiz) is Jefe


func pedir_refuerzo(id: StringName, indice: int) -> void:
	refuerzos_pendientes += 1
	refuerzo.emit(id, posicion_vecina(indice), self)

func posicion_vecina(indice: int) -> Vector2:
	var lado: Vector2 = Vector2.RIGHT if indice % 2 == 0 else Vector2.LEFT
	var vecino: Vector2 = global_position + lado * DatosSala.TILE
	if navegacion != null:
		var centro: Vector2 = navegacion.centro_libre(vecino)
		if centro != Vector2.INF and AreaDano.visible_entre(self, global_position, centro):
			return centro
	return global_position

## Bloqueo de escudo salvo que el golpe venga de alguien con Rompeguardias.
func bloquea_golpe(golpe: Golpe) -> bool:
	if is_instance_valid(golpe.origen) and golpe.origen is Jugador and (golpe.origen as Jugador).gestor.nivel(&"rompeguardias") > 0:
		return false
	# V2-3 (módulo desfase): los ataques tras un dash atraviesan el escudo frontal.
	if golpe.etiquetas.has(&"desfase"):
		return false
	return bloquea(golpe)

func _preparar_impacto(golpe: Golpe) -> void:
	_vida_antes_golpe = salud.vida
	golpe.bloqueado = bloquea_golpe(golpe)
	if golpe.bloqueado:
		return
	if golpe.etiquetas.has(&"periodico") and is_instance_valid(objetivo) and objetivo.gestor.sinergias.tiene(&"fuga_memoria") and salud.estados.tiene(&"corrupto"):
		golpe.dano *= DatosSinergias.FUGA_FACTOR
		if _reloj - _fuga_fx >= 0.45 and is_inside_tree():
			_fuga_fx = _reloj
			Efectos.disparar(&"sinergia_fuga_memoria", get_parent(), global_position)
	if is_instance_valid(golpe.origen) and golpe.origen is Jugador:
		var mejoras: GestorCombate = (golpe.origen as Jugador).mejoras
		mejoras.preparar(golpe, self)
		golpe.ejecutar = mejoras.ejecutar_umbral(golpe, self)
		golpe.termico = mejoras.exploits.sinergias.tiene(&"choque_termico")

func _confirmar_impacto(golpe: Golpe, cantidad: float, choque: bool) -> void:
	if is_instance_valid(golpe.origen) and golpe.origen is Jugador:
		(golpe.origen as Jugador).mejoras.confirmar(golpe, self, cantidad, choque)

func _notificar_baja(_golpe: Golpe) -> void:
	if desvanecido:
		return
	if is_instance_valid(objetivo):
		objetivo.mejoras.muerte_enemigo(self)
