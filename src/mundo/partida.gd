class_name Partida
extends Node

signal sala_cambiada(actual: Sala)
signal elegir_exploit(opciones: Array[StringName])
signal tienda_abierta()
signal terminada(victoria: bool, resumen: Dictionary)
signal transicion()
signal decision_pendiente(id: StringName)
signal npc_hablar(id: StringName)
signal portal_pedido()
## Diálogo de exploración (eventos, terminales, altares, bóvedas, lore): la pantalla lo muestra y llama a responder().
signal pregunta(pasos: Array[Dictionary])
## Zonas del hub que se abrieron desde la última visita (mini-escena y cartel NUEVO).
signal hub_aperturas(zonas: Array[StringName])

var sala: Sala
var bot: bool = false
var habilidad: float = DatosPrototipo.BOT_HABILIDAD
var inmortal: bool = false
var ruta_guardado: String = Guardado.RUTA
var persistir: bool = true
var hub: bool = false
var ofertas: Array[StringName] = []
var tienda: Tienda = Tienda.new()
var en_tienda: bool = false
var acabada: bool = false
var _pendientes: int = 0
var _cambiando: bool = false
## Mapa del sector actual (GDD §14.1) y caché por zona para la semilla de la partida.
var _mapa: Dictionary = {}
var _mapas: Dictionary = {}
var exploracion: Exploracion
## V2-3: armas con rareza, consumibles de cofres y comerciante PROXY.
var armeria: Armeria
## Tienda abierta ahora (la de la sala o la del comerciante); null = la de la sala.
var _tienda_activa: Tienda
## Política de ruta del bot: corta, explorar o azar (GDD §14, entregable 6).
var ruta: StringName = &"corta"
var _respuesta: Callable
var _tarea_bot: Dictionary = {}
## Último punto de control guardado de la sala (al entrar o la última foto estable); vacío en el hub.
var _punto_control: Dictionary = {}
## Hay algo ganado o gastado en la sala que aún no está en el guardado: se guarda en cuanto la sala quede estable.
var _guardar_pendiente: bool = false
var _despejada_ya: bool = false
var azar_premios: RandomNumberGenerator
## Política del bot para las decisiones: empatia, control o azar (también una lista que rota por partida).
var politica: StringName = &"empatia"
## La pantalla principal muestra el diálogo de decisión y el selector del portal.
var decision_manual: bool = false
var portal_manual: bool = false
var hub_nodo: Hub
## Historia persistente (por defecto la del guardado; las pruebas usan una propia).
var historia: Dictionary = Guardado.historia
var _rng_bot: RandomNumberGenerator
## Elección del portal (GDD §14.6) y contratos aceptados (§14.5). Vacíos: los guardados en la historia o los de base.
var arma_elegida: StringName = &""
var habilidad_elegida: StringName = &""
var contratos_elegidos: Array = []
## Sectores que hay que vencer para ganar (el bot usa 1 para partidas cortas; el juego, los 3).
var sectores: int = DatosZonas.ESCALA.size()
## Variantes sin comprobar desbloqueo (bot con --todo_desbloqueado).
var todo_desbloqueado: bool = false
## V2-5: modo de juego (reglas en Modo / DatosArcade). `modo_juego` es el que pide quien empieza la partida.
var modo: Modo = Modo.historia()
var modo_juego: StringName = DatosArcade.HISTORIA
## V2.1: partida de prueba (código secreto «juanjose»): todo desbloqueado y al máximo sobre una capa temporal (ModoPrueba).
var prueba: bool = false
## El código pendiente es el de ESTA partida (empezó con él): una partida de prueba continuada no gasta un código nuevo.
var _codigo_propio: bool = false

func _init() -> void:
	exploracion = Exploracion.new(self)
	armeria = Armeria.new(self)

func _ready() -> void:
	Eventos.nivel_subido.connect(_al_subir)
	Eventos.sinergia_activada.connect(func(_id: StringName) -> void: _revisar_logros())
	Eventos.artefacto_obtenido.connect(func(_id: StringName) -> void: _revisar_logros())
	Eventos.jefe_derrotado.connect(_jefe_vencido)

func empezar(clase: StringName, semilla: int, en_hub: bool = true) -> void:
	# V2.1: el código secreto pendiente se gasta en la primera partida que empieza (la capa temporal va desde ahora).
	if not prueba and ModoPrueba.pendiente():
		ModoPrueba.iniciar(historia)
		prueba = true
		_codigo_propio = true
	Juego.iniciar_partida(clase, semilla)
	exploracion.informe_llaves.clear()
	_reiniciar_azar()
	_preparar_eleccion(clase)
	Juego.partida["meta_nodos"] = Juego.meta.get("nodos", {}).duplicate()
	Juego.partida["sobrecarga"] = DatosMeta.sobrecarga_disponible() and Juego.meta.get("sobrecarga", false)
	Juego.partida["retiradas"] = int(DatosMeta.bono(&"utilidad_retirada")) + int(historia.get("retirada_extra", 0))
	# V2-5: el modo prepara su partida (el Arcade: sin hub, sin Sobrecarga ni contratos; el Sprint, nivel y arma).
	var oleadas_max: int = modo.oleadas_max
	modo = Modo.de(modo_juego)
	modo.oleadas_max = oleadas_max
	modo.preparar(self)
	if not modo.extras_historia():
		en_hub = false
	if modo.extras_historia() and DatosLore.en_hub(historia, &"cartero"):
		exploracion.sumar_llaves(DatosHub.CARTERO_LLAVES, "cartero")
	var inicial: StringName = StringName(historia.get("artefacto_inicial", "")) if modo.extras_historia() else &""
	if inicial in DatosArtefactos.CATALOGO and not DatosArtefactos.tiene(inicial):
		Juego.partida["artefactos"].append(inicial)
	if DatosMeta.bono(&"ataque_exploit_inicial") > 0:
		var comunes: Array[StringName] = []
		for id: StringName in DatosExploits.CATALOGO:
			if DatosExploits.CATALOGO[id]["rareza"] == "C" and DatosExploits.permitido(id, clase):
				comunes.append(id)
		Juego.partida["exploits"][comunes[Juego.rng.randi_range(0, comunes.size() - 1)]] = 1
	if modo.extras_historia() and historia.get("bit_en_hub", false):
		var regalos: Array[StringName] = DatosDialogos.REGALOS_BIT
		var regalo: StringName = regalos[Juego.rng.randi_range(0, regalos.size() - 1)]
		if not DatosArtefactos.tiene(regalo):
			Juego.partida["artefactos"].append(regalo)
		Juego.partida["regalo_bit"] = String(regalo)
	hub = en_hub
	if prueba:
		ModoPrueba.aplicar(clase)
	_entrar()

## Arma, habilidad y contratos de la partida: lo elegido en el portal (o lo recordado en la historia), si está desbloqueado.
func _preparar_eleccion(clase: StringName) -> void:
	var seleccion: Dictionary = historia.get("seleccion", {})
	var arma: StringName = arma_elegida
	var poder: StringName = habilidad_elegida
	if arma == &"" and String(seleccion.get("clase", "")) == String(clase):
		arma = StringName(seleccion.get("arma", ""))
	if poder == &"" and String(seleccion.get("clase", "")) == String(clase):
		poder = StringName(seleccion.get("habilidad", ""))
	arma = DatosArmas.arma_valida(clase, arma)
	poder = DatosArmas.habilidad_valida(clase, poder)
	if not todo_desbloqueado and not DatosArmas.desbloqueada(historia, arma):
		arma = DatosArmas.base_arma(clase)
	if not todo_desbloqueado and not DatosArmas.desbloqueada(historia, poder):
		poder = DatosArmas.base_habilidad(clase)
	Juego.partida["arma"] = String(arma)
	# V2-3: el arma del portal (la equipada puede cambiar en la partida con las armas que se encuentran).
	Juego.partida["arma_inicial"] = String(arma)
	Juego.partida["habilidad_clase"] = String(poder)
	var pedidos: Array = contratos_elegidos
	if pedidos.is_empty() and not bot and DatosLore.en_hub(historia, &"kernel_panico"):
		pedidos = historia.get("contratos_activos", [])
	Juego.partida["contratos"] = Contratos.depurar(pedidos, historia, todo_desbloqueado)

func continuar(datos: Dictionary) -> void:
	Juego.continuar(datos)
	# V2.1: una partida de prueba guardada sigue siendo de prueba (y una normal no hereda la capa de otra).
	if bool(Juego.partida.get("modo_prueba", false)) != prueba:
		if Juego.prueba:
			ModoPrueba.terminar(historia)
		prueba = bool(Juego.partida.get("modo_prueba", false))
		_codigo_propio = false
		if prueba:
			ModoPrueba.iniciar(historia)
	# V2-5: el modo de la partida guardada (historia o Arcade).
	var oleadas_max: int = modo.oleadas_max
	modo = Modo.de_partida(Juego.partida)
	modo.oleadas_max = oleadas_max
	modo.continuar(self)
	# Un guardado con contratos incompatibles (B-015) se queda con los válidos.
	Juego.partida["contratos"] = Contratos.depurar(Juego.partida.get("contratos", []))
	_reiniciar_azar()
	if int(Juego.partida.get("mapa_version", 0)) != DatosMapa.VERSION:
		Juego.partida["mapa_version"] = DatosMapa.VERSION
		# V2.5 (revisión Codex, 2.ª y 3.ª ronda, B-084): el Sprint y el Infinito no usan el mapa de MapaSector (su
		# recorrido no depende de DatosMapa.VERSION): conservan sala, nodo (en el Infinito, su tramo de oleadas), lo
		# recorrido y lo que haya en la sala. La arena del Infinito no tiene puertas, así que no cambia nada; en el Sprint
		# la sala se regenera y lo guardado por casilla se recoloca en una casilla libre (`Armeria.al_entrar`).
		if modo.mapa_propio():
			if modo.estructura() != &"arena":
				Juego.partida["usados_sala"] = []
				Juego.partida["recolocar_sala"] = true
		else:
			_recolocar_al_inicio_del_sector()
	hub = false
	_entrar(true)


## Partida de un generador anterior: se recoloca al inicio de su sector con todo lo ganado (P3-7).
func _recolocar_al_inicio_del_sector() -> void:
	Juego.partida["sala"] = 0
	Juego.partida["nodo"] = 0
	Juego.partida["visitados"] = []
	Juego.partida["despejada"] = false
	Juego.partida["sala_registrada"] = false
	Juego.partida["usados_sala"] = []
	# Nada de la sala anterior sigue en la nueva sala de inicio (revisión X3, P3-7).
	Juego.partida["evento_sorpresa"] = {}
	Juego.partida["tienda_sala"] = {}
	Juego.partida["rm_sala"] = ""
	Juego.partida["sorteo_sala"] = {}
	# V2.5 (revisión Codex, P2): objetos colocados por coordenada en la sala anterior (armas del suelo y sus cofres,
	# el puesto de PROXY) tampoco valen en la sala de inicio.
	Juego.partida["armas_sala"] = []
	Juego.partida["cofres_arma_sala"] = []
	if Juego.partida.get("comerciante") is Dictionary:
		for clave: String in ["nodo", "x", "y", "tienda"]:
			(Juego.partida["comerciante"] as Dictionary).erase(clave)
	Eventos.publicar_aviso("MAPA_ACTUALIZADO")

func _reiniciar_azar() -> void:
	_mapas.clear()
	_rng_bot = null

## Mapa del sector de una zona para la semilla de la partida (en caché).
func mapa(zona: int) -> Dictionary:
	# V2-5: la arena del Infinito y el sector corto del Sprint tienen su propio mapa.
	if modo.mapa_propio():
		return modo.mapa(zona)
	if not _mapas.has(zona):
		var fijos: Array[StringName] = MapaSector.garantizados(zona, Juego.rng_mundo(0, DatosMapa.FLUJO_GARANTIAS))
		_mapas[zona] = MapaSector.generar(zona, Juego.rng_mundo(zona, DatosMapa.FLUJO_MAPA), fijos)
		ajustar_reglas(_mapas[zona], StringName(Juego.partida.get("habilidad_clase", "")))
	return _mapas[zona]

## B-029 (punto 2): con una habilidad sin daño (grito de guerra) el desafío «solo habilidad» es imposible: el mapa
## pone otra regla en su lugar (también lo que enseña el mapa antes de entrar).
static func ajustar_reglas(sector: Dictionary, habilidad_clase: StringName) -> void:
	if DatosArmas.hace_dano(habilidad_clase):
		return
	for nodo: Dictionary in sector.get("nodos", {}).values():
		if nodo.get("regla", &"") == &"solo_habilidad":
			nodo["regla"] = DatosSecretos.SOLO_HABILIDAD_SUSTITUTA

func nodo_actual() -> Dictionary:
	return MapaSector.buscar(_mapa, int(Juego.partida.get("nodo", 0))) if not _mapa.is_empty() else {}

func _entrar(reanudada: bool = false) -> void:
	if is_instance_valid(sala):
		sala.free()
	if prueba and not hub and _codigo_propio:
		_codigo_propio = false
		ModoPrueba.consumir(historia)
	_cambiando = false
	_despejada_ya = false
	_guardar_pendiente = false
	_tarea_bot = {}
	en_tienda = false
	_tienda_activa = null
	tienda = Tienda.new()
	var zona: int = Juego.partida["zona"]
	_mapa = mapa(zona)
	var nodo: Dictionary = MapaSector.buscar(_mapa, int(Juego.partida.get("nodo", 0)))
	if nodo.is_empty() or int(nodo["col"]) != int(Juego.partida["sala"]):
		# Datos sin nodo (o de la v1): la sala indica la columna vertebral del mapa.
		Juego.partida["nodo"] = int(Juego.partida["sala"])
		nodo = MapaSector.buscar(_mapa, int(Juego.partida["nodo"]))
	var indice: int = Juego.partida["nodo"]
	if not hub:
		exploracion.anotar_mapa_llaves(_mapa, nodo)
	azar_premios = Juego.rng_mundo(zona, modo.nodo_azar() + DatosZonas.FLUJO_PREMIOS)
	Juego.partida["mapa_version"] = DatosMapa.VERSION
	if not hub and not reanudada:
		Modificadores.entrar_sala()
		Juego.partida["usados_sala"] = []
		Juego.partida["sala_registrada"] = false
		Juego.partida["evento_sorpresa"] = {}
		Juego.partida["tienda_sala"] = {}
		Juego.partida["rm_sala"] = ""
		Juego.partida["sorteo_sala"] = {}
	if not hub and persistir:
		Juego.partida["rng_combate"] = str(Juego.rng.state)
	sala = Sala.new()
	sala.process_mode = Node.PROCESS_MODE_PAUSABLE
	sala.modo = modo
	if hub:
		sala.datos = Hub.crear_datos(historia, Juego.meta)
	sala.clase = Juego.partida["clase"]
	sala.tipo = &"hub" if hub else nodo["tipo"]
	sala.nodo_mapa = {} if hub else nodo
	sala.inmortal = inmortal
	sala.reanudada = reanudada
	sala.sin_combate = reanudada and not hub and Juego.partida.get("despejada", false)
	_preparar_salidas()
	if bot:
		var control: ControlBot = ControlBot.new()
		control.navegacion = sala.navegacion
		control.habilidad = habilidad
		control.planificador = tarea_bot
		sala.control = control
		elegir_exploit.connect(control.seleccionar_oferta.bind(self))
		tienda_abierta.connect(control.visitar_tienda.bind(self))
	else:
		sala.control = ControlHumano.new()
	sala.artefacto_recogido.connect(_artefacto)
	sala.permiso_artefacto = exploracion.permiso_artefacto_opcional
	sala.finalizada.connect(_al_limpiar)
	add_child(sala)
	sala.jugador.firmware.efecto.connect(_efecto_firmware)
	if not hub:
		# V2-5: el Arcade no tiene secretos, eventos ni objetos de exploración (sí armas y comerciante).
		if modo.exploracion():
			exploracion.poblar(sala)
		armeria.al_entrar(sala, reanudada)
		if modo.exploracion():
			exploracion.al_entrar(sala)
		modo.al_entrar(self, sala, reanudada)
		if bot and sala.desafio != null and sala.desafio.regla == &"sin_dash":
			(sala.control as ControlBot).sin_dash = true
	if hub:
		hub_nodo = Hub.new()
		hub_nodo.sala = sala
		hub_nodo.historia = historia
		hub_nodo.hablar.connect(npc_hablar.emit)
		sala.add_child(hub_nodo)
	elif not bot and zona == 1 and indice == 0 and int(Juego.meta.get("partidas", 0)) == 0 and modo.extras_historia():
		_carteles_tutorial()
	_punto_control = {} if hub else Juego.partida.duplicate(true)
	if persistir and not hub and Guardado.guardar_partida(Juego.partida, ruta_guardado, modo.hueco()) != OK:
		push_error("No se pudo guardar la entrada de sala.")
	sala_cambiada.emit(sala)
	if not hub:
		modo.tras_entrar(self)
	if hub and is_instance_valid(hub_nodo):
		var nuevas: Array[StringName] = DatosHub.nuevas(historia, Juego.meta)
		var logros: Array[StringName] = Logros.comprobar(historia, Juego.meta)
		if not nuevas.is_empty() or not logros.is_empty():
			guardar_historia()
		hub_nodo.marcar_nuevas()
		if not nuevas.is_empty():
			hub_aperturas.emit(nuevas)
	if hub:
		Sonido.musica(&"hub")
	elif sala.tipo == &"jefe":
		Sonido.musica(&"jefe_final" if zona == 3 else &"jefe")
	elif int(Juego.partida.get("radio_zona", 0)) == zona:
		# V2.5 (B-073): la radio pirata cambia la música del resto de la zona (GDD §14.3).
		Sonido.musica(&"radio")
	else:
		Sonido.musica("zona%d" % zona)

## Logros que se pueden lograr en plena partida (nivel, sinergias, artefactos, jefes).
func _revisar_logros() -> void:
	if acabada or hub or prueba or Juego.partida.is_empty() or not modo.extras_historia():
		return
	if not Logros.comprobar(historia, Juego.meta, Juego.partida).is_empty():
		guardar_historia()

func _jefe_vencido(id: StringName) -> void:
	if acabada or hub or not is_instance_valid(sala):
		return
	if is_zero_approx(sala.dano_recibido):
		Juego.partida.get_or_add("jefes_sin_dano", []).append(String(id))
	_revisar_logros.call_deferred()

func _carteles_tutorial() -> void:
	var obs: Array[Rect2] = RotulosMundo.obstaculos_sala(sala)
	var limites: Rect2 = RotulosMundo.limites_interiores(sala.datos)
	if limites.size != Vector2.ZERO:
		limites = Rect2(sala.global_position + limites.position, limites.size)
	for clave: String in DatosDialogos.TUTORIAL:
		var cartel: Label = Label.new()
		cartel.text = Controles.texto_tutorial(clave)
		cartel.scale = Vector2.ONE * 0.4
		cartel.modulate = Paleta.TINTA
		RotulosMundo.preparar(cartel)
		# V2-pulido: el texto sigue al último dispositivo usado (teclado, Xbox o PlayStation) y al remapeo.
		cartel.set_meta(&"tutorial", clave)
		cartel.add_to_group(GRUPO_TUTORIAL)
		sala.add_child(cartel)
		var preferida: Vector2 = sala.global_position + sala.datos.centro(sala.datos.entrada + DatosDialogos.TUTORIAL[clave])
		RotulosMundo.colocar_libre(cartel, preferida, obs, limites, true)
	if not Eventos.dispositivo_cambiado.is_connected(refrescar_tutorial):
		Eventos.dispositivo_cambiado.connect(refrescar_tutorial)
	if not Ajustes.cambiado.is_connected(_ajuste_tutorial):
		Ajustes.cambiado.connect(_ajuste_tutorial)


## Remapeo, iconos del mando o idioma: los carteles del tutorial se reescriben.
func _ajuste_tutorial(clave: String) -> void:
	if clave in ["teclas", "iconos_mando", "idioma"]:
		refrescar_tutorial()


## V2-pulido: carteles del tutorial de la primera sala (se rehacen al cambiar de dispositivo).
const GRUPO_TUTORIAL: StringName = &"carteles_tutorial"


func refrescar_tutorial(_tipo: StringName = &"") -> void:
	if not is_inside_tree():
		return
	var obs: Array[Rect2] = RotulosMundo.obstaculos_sala(sala) if is_instance_valid(sala) else []
	var limites: Rect2 = RotulosMundo.limites_interiores(sala.datos) if is_instance_valid(sala) and sala.datos != null else Rect2()
	if limites.size != Vector2.ZERO:
		limites = Rect2(sala.global_position + limites.position, limites.size)
	for nodo: Node in get_tree().get_nodes_in_group(GRUPO_TUTORIAL):
		var cartel: Label = nodo as Label
		if cartel != null and is_ancestor_of(cartel):
			var clave: String = String(cartel.get_meta(&"tutorial", ""))
			cartel.text = Controles.texto_tutorial(clave)
			if is_instance_valid(sala) and sala.datos != null and DatosDialogos.TUTORIAL.has(clave):
				var preferida: Vector2 = sala.global_position + sala.datos.centro(sala.datos.entrada + DatosDialogos.TUTORIAL[clave])
				RotulosMundo.colocar_libre(cartel, preferida, obs, limites, true)

## V2-3: veces que saltó cada módulo o legendario (informe del bot).
func _efecto_firmware(id: StringName) -> void:
	var efectos: Dictionary = Juego.partida.get_or_add("informe_armas", {}).get_or_add("efectos", {})
	efectos[String(id)] = int(efectos.get(String(id), 0)) + 1

func zona_actual() -> int:
	return int(Juego.partida.get("zona", 1))

func mapa_sector() -> Dictionary:
	return _mapa

func _al_subir(_nivel: int) -> void:
	if not acabada and not hub:
		_pendientes += 1
		_ofrecer()

func _ofrecer() -> void:
	while _pendientes > 0 and ofertas.is_empty():
		_pendientes -= 1
		ofertas = sala.jugador.gestor.ofrecer(azar_premios)
		if ofertas.is_empty():
			continue
		elegir_exploit.emit(ofertas)

## Oferta de exploit con rareza mínima (premio de desafío: raro o mejor).
func ofrecer_minimo(minima: String) -> void:
	if acabada or not is_instance_valid(sala):
		return
	var opciones: Array[StringName] = sala.jugador.gestor.ofrecer(azar_premios, 0, [], minima)
	if opciones.is_empty():
		_premiar(&"exploit")
		return
	if ofertas.is_empty():
		ofertas = opciones
		elegir_exploit.emit(ofertas)
	else:
		_pendientes += 1

func elegir(id: StringName) -> void:
	if id in ofertas:
		var elecciones: Dictionary = Juego.partida.get_or_add("elecciones", {})
		elecciones[id] = int(elecciones.get(id, 0)) + 1
		sala.jugador.gestor.aplicar(id)
		ofertas.clear()
		Sonido.sfx(&"exploit_elegir")
		_ofrecer()

func puede_retirar() -> bool:
	if ofertas.is_empty() or int(Juego.partida["retiradas"]) <= 0:
		return false
	for id: StringName in DatosExploits.CATALOGO:
		if not id in ofertas and sala.jugador.gestor.nivel(id) < DatosExploits.MAXIMO:
			return true
	return false

func _retirar() -> bool:
	if not puede_retirar():
		return false
	var cantidad: int = DatosExploits.OPCIONES + int(DatosArtefactos.tiene(&"semilla_rota"))
	var alternativas: Array[StringName] = sala.jugador.gestor.ofrecer(azar_premios, cantidad, ofertas)
	if alternativas.size() < cantidad:
		alternativas.append_array(sala.jugador.gestor.ofrecer(azar_premios, cantidad - alternativas.size(), alternativas))
	Juego.partida["retiradas"] -= 1
	ofertas.assign(alternativas)
	return true

func retirar_oferta() -> void:
	if _retirar():
		elegir_exploit.emit(ofertas)

func _sortear_artefacto() -> StringName:
	var disponibles: Array[StringName] = DatosArtefactos.disponibles()
	return &"" if disponibles.is_empty() else disponibles[azar_premios.randi_range(0, disponibles.size() - 1)]


func _artefacto(id: StringName = &"") -> void:
	if id == &"":
		id = _sortear_artefacto()
	if not id in DatosArtefactos.CATALOGO or DatosArtefactos.tiene(id):
		return
	Juego.partida["artefactos"].append(id)
	sala.jugador.aplicar_artefacto(id)
	if id == &"antena":
		_preparar_salidas()
		sala._configurar_puertas()
		for objeto: Interactuable in sala.interactuables:
			objeto.revelado = true
			objeto.queue_redraw()
	Eventos.publicar_artefacto_obtenido(id)

func _premiar(premio: StringName) -> void:
	match premio:
		&"bits":
			Juego.moneda(&"bits", Juego.con_bono(&"bits", DatosZonas.BITS_PREMIO, sala.jugador.estadisticas.obtener(&"bits")))
		&"reparacion":
			sala.jugador.salud.curar(DatosZonas.CURA)
		&"artefacto":
			_artefacto()
		&"exploit":
			_pendientes += 1
			_ofrecer()

## Tienda abierta ahora: la de la sala o la del comerciante PROXY (V2-3).
func tienda_actual() -> Tienda:
	return _tienda_activa if _tienda_activa != null else tienda

## V2-3: abre una tienda (la del comerciante) con la pantalla de compra.
func abrir_tienda(cual: Tienda) -> void:
	if acabada or not is_instance_valid(sala):
		return
	_tienda_activa = cual
	en_tienda = true
	if ofertas.is_empty():
		tienda_abierta.emit()

## Cierra la tienda abierta (la de la sala sigue con lo vendido; la del comerciante, en su guardado).
func cerrar_tienda() -> void:
	en_tienda = false
	_tienda_activa = null

func disponible(id: StringName) -> bool:
	return en_tienda and tienda_actual().disponible(id, sala.jugador)

func comprar(id: StringName) -> bool:
	if not disponible(id):
		return false
	var actual: Tienda = tienda_actual()
	var tipo: StringName = actual.categoria(id)
	var precio: int = actual.precio(id)
	if not actual.es_servicio(id) and tipo != &"vender":
		actual.vendidos.append(id)
	marcar_punto_control()
	if tipo != &"vender":
		Juego.partida["compras"] = int(Juego.partida.get("compras", 0)) + 1
		Juego.moneda(&"bits", -precio)
	match tipo:
		&"artefacto": _artefacto(actual.articulos[id])
		&"curar": sala.jugador.salud.curar(DatosZonas.CURA * (1.0 + DatosMeta.bono(&"defensa_curacion_tienda")))
		&"exploit": sala.jugador.gestor.aplicar(actual.articulos[id])
		# V2.2: el arma comprada va a la mano; la que llevabas, a la segunda ranura (o al suelo si las dos están llenas).
		&"arma": armeria.tomar(actual.armas[id], sala.jugador.global_position, &"comerciante" if actual.comerciante else &"tienda")
		&"llave":
			exploracion.sumar_llaves(1, "proxy" if actual.comerciante else "tienda")
		&"consumible": Consumibles.recibir(actual.articulos[id])
		&"reforjar": armeria.reforjar()
		&"mejorar": armeria.mejorar(actual.siguiente_rareza())
		&"resurtir":
			actual.resurtir(sala.jugador.gestor, Juego.rng_mundo(int(Juego.partida["zona"]), modo.nodo_azar() + DatosTienda.FLUJO_TIENDA + actual.resurtidos + 1))
		&"vender":
			# El comerciante paga sus bits (Armeria.vender_artefacto) y el artefacto se va.
			armeria.vender_artefacto(StringName(String(id).trim_prefix("vender_")))
	var compras: Dictionary = Juego.partida.get_or_add("informe_armas", {}).get_or_add("compras_comerciante" if actual.comerciante else "compras_tienda", {})
	compras[String(tipo)] = int(compras.get(String(tipo), 0)) + 1
	if actual.comerciante:
		armeria.guardar_comerciante()
	Sonido.sfx(&"compra")
	return true

func _al_limpiar(viva: bool, _resumen: Dictionary) -> void:
	if _cambiando or acabada:
		return
	if not viva:
		_finalizar(false)
		return
	if exploracion.cerrar_pelea() or _despejada_ya:
		return
	_despejada_ya = true
	# Al continuar una sala ya despejada (punto de control) no se repiten premios ni sorpresas.
	if not hub and not Juego.partida.get("despejada", false):
		# V2-5: el Arcade reparte sus propios premios (sin decisiones, eventos ni secretos de la historia).
		if modo.arcade():
			modo.al_despejar(self)
		else:
			if sala.tipo == &"jefe":
				_recompensa_jefe()
			else:
				_premiar(Juego.partida["recompensa"])
			exploracion.al_despejar(sala)
			armeria.al_despejar(sala)
	if sala.tipo == &"tienda" and Contratos.sin_tiendas():
		Eventos.publicar_aviso("TIENDA_CERRADA")
	elif sala.tipo == &"tienda":
		var guardada: Dictionary = Juego.partida.get("tienda_sala", {})
		if guardada.is_empty():
			tienda.preparar(sala.jugador.gestor, azar_premios, Juego.rng_mundo(zona_actual(), modo.nodo_azar() + DatosTienda.FLUJO_TIENDA))
		else:
			tienda.restaurar(guardada)
		_tienda_activa = null
		en_tienda = true
		if ofertas.is_empty():
			tienda_abierta.emit()

## Recompensa de jefe: artefacto, curación completa y datos. Después queda pendiente la decisión del GDD §3.
func _recompensa_jefe() -> void:
	var zona: int = Juego.partida["zona"]
	_artefacto()
	# V2.1: la recompensa cae con énfasis (haz de luz y onda; una sola vez por derrota).
	CineJefe.recompensa(sala, sala.jugador.global_position)
	# V2-3: el jefe siempre suelta un arma (V2.2: épica o legendaria; DatosRarezasArma.FUENTES).
	armeria.soltar(&"jefe")
	sala.jugador.salud.curar(sala.jugador.salud.maxima())
	Juego.partida["vida"] = sala.jugador.salud.vida
	Juego.moneda(&"datos", Juego.con_bono(&"datos", DatosJefes.DATOS[zona - 1], sala.jugador.estadisticas.obtener(&"datos")))
	if DatosSecretos.JEFE_FRAGMENTO:
		exploracion.dar_fragmento(true)
	var id: StringName = DatosJefes.DECISIONES[zona - 1]
	decision_pendiente.emit(id)
	if not decision_manual and not Juego.partida["decisiones"].has(String(id)):
		decidir(id, opcion_automatica(id))

## Opción que toma el bot (o la partida sin pantalla) según su política.
func opcion_automatica(id: StringName) -> StringName:
	var opciones: Array = DatosJefes.OPCIONES[id]
	var indice: int = 0
	match politica:
		&"control":
			indice = 1
		&"azar":
			indice = rng_bot().randi_range(0, opciones.size() - 1)
		&"verdadero":
			# V2.2: camino del final C (libera, copia y, en el trono, restaura si las condiciones están).
			if id == &"trono" and opcion_disponible(id, DatosFinales.RESTAURAR, historia):
				return DatosFinales.RESTAURAR
	if not opcion_disponible(id, opciones[indice]):
		indice = 1 - indice
	return opciones[indice]

## Azar propio de las políticas del bot (decisiones, rutas, eventos): no altera el azar de combate.
func rng_bot() -> RandomNumberGenerator:
	if _rng_bot == null:
		_rng_bot = Juego.rng_mundo(0, DatosMapa.FLUJO_BOT)
	return _rng_bot

## Abrir la Malla exige Empatía ≥ 1 (GUION §3). V2.2: restaurar a ARCONTE (final C) exige DatosFinales.estado
## (`con_historia`: la de la partida; si no, la del guardado).
static func opcion_disponible(_id: StringName, opcion: StringName, con_historia: Variant = null) -> bool:
	if opcion == DatosFinales.RESTAURAR:
		var datos: Dictionary = con_historia if con_historia is Dictionary else Guardado.historia
		return DatosFinales.estado(Juego.meta, datos, Juego.partida.get("decisiones", {}))["disponible"]
	return opcion != DatosDialogos.REQUIERE_EMPATIA or int(Juego.partida.get("empatia", 0)) > 0

## Aplica una decisión: contadores Empatía/Control, efecto de juego y, tras el trono, el final.
func decidir(id: StringName, opcion: StringName) -> bool:
	if not opcion in DatosFinales.opciones(id) or Juego.partida["decisiones"].has(String(id)) or not opcion_disponible(id, opcion, historia):
		return false
	Juego.partida["decisiones"][String(id)] = String(opcion)
	if opcion in DatosDialogos.EMPATIA:
		Juego.partida["empatia"] = int(Juego.partida.get("empatia", 0)) + 1
	elif opcion in DatosDialogos.CONTROL:
		Juego.partida["control"] = int(Juego.partida.get("control", 0)) + 1
	match opcion:
		&"liberar":
			# La historia va al disco junto con el punto de control de la partida (B-022): si se escribiera ya,
			# quedaría BIT liberado con el jefe aún sin despejar en el guardado.
			historia["bit_en_hub"] = true
		&"absorber":
			if is_instance_valid(sala):
				DatosDialogos.aplicar(sala.jugador.estadisticas)
	Eventos.publicar_decision_tomada(id, opcion)
	if id == &"trono":
		_cerrar_con_final.call_deferred()
	elif not acabada:
		# Punto de control tras decidir: al continuar, la sala del jefe ya está despejada, no se vuelve a decidir
		# y el tiempo de la pelea ya cuenta en el reloj (B-013).
		marcar_punto_control()
		guardar_si_estable()
	return true

func _cerrar_con_final() -> void:
	if acabada:
		return
	_registrar_sala()
	_finalizar(true)

## Final A con la Malla abierta y Empatía ≥ 1; si no, Final B. V2.2: C si se restauró a ARCONTE (DatosFinales.final_de).
static func final_actual() -> String:
	return DatosFinales.final_de(Juego.partida.get("decisiones", {}), int(Juego.partida.get("empatia", 0)))

func _physics_process(delta: float) -> void:
	if not is_instance_valid(sala) or _cambiando or acabada:
		return
	if not hub:
		exploracion.avanzar(delta)
		modo.avanzar(self, delta)
		if Contratos.reloj_agotado(float(Juego.partida["tiempo"]) + sala.tiempo):
			sala.jugador.causa_muerte = &"reloj"
			_finalizar(false)
			return
		if _guardar_pendiente:
			guardar_si_estable()
	if not sala.despejada or en_tienda or not ofertas.is_empty() or esperando_respuesta():
		return
	if sala.jugador.control.interaccion and not (hub and portal_manual and is_instance_valid(hub_nodo) and hub_nodo.cercano() != &""):
		if not hub:
			var objeto: Interactuable = exploracion.cercano(sala.jugador.global_position)
			if bot and objeto != _tarea_bot.get("objeto"):
				objeto = null
			if objeto != null:
				exploracion.interactuar(objeto)
				return
		if bot and _tarea_bot.has("puerta"):
			usar_puerta(int(_tarea_bot["puerta"]))
			return
		for indice: int in range(sala.puertas.size()):
			if usar_puerta(indice):
				break

## `forzar` (V2-5): sin acercarse a la puerta (acaba el respiro del Infinito y se pasa a la siguiente sala de la arena).
func usar_puerta(indice: int, forzar: bool = false) -> bool:
	if indice < 0 or indice >= sala.puertas.size():
		return false
	if _cambiando or acabada or not sala.despejada or en_tienda or not ofertas.is_empty():
		return false
	var puerta: Puerta = sala.puertas[indice]
	if not forzar and sala.jugador.global_position.distance_to(puerta.global_position) > DatosZonas.RADIO_PUERTA:
		return false
	if hub and portal_manual:
		portal_pedido.emit()
		return false
	_cambiando = true
	sala.jugador.salud.retirada = true
	sala.process_mode = Node.PROCESS_MODE_DISABLED
	Eventos.publicar_puerta_elegida(indice)
	if hub:
		hub = false
	else:
		_registrar_sala()
		Juego.partida["rama"] = indice
		var actual: Dictionary = nodo_actual()
		# V2-5: en el Arcade el modo decide la sala siguiente (otra sala de la arena o la siguiente del Sprint).
		if modo.arcade():
			if modo.salir(self, actual, indice):
				_finalizar(true)
				return true
		else:
			exploracion.al_salir(actual)
			Juego.partida["despejada"] = false
			if actual.get("tipo", &"") == &"jefe":
				if Juego.partida["zona"] >= mini(sectores, DatosZonas.ESCALA.size()):
					_finalizar(true)
					return true
				Juego.partida["sala"] = 0
				Juego.partida["nodo"] = 0
				Juego.partida["visitados"] = []
				Juego.partida["zona"] += 1
			else:
				Juego.partida.get_or_add("visitados", []).append(int(actual.get("id", Juego.partida["nodo"])))
				var destino: Dictionary = MapaSector.buscar(_mapa, sala.destinos[indice])
				Juego.partida["nodo"] = int(destino["id"])
				Juego.partida["sala"] = int(destino["col"])
		Juego.partida["recompensa"] = String(puerta.premio)
	Juego.partida["vida"] = sala.jugador.salud.vida
	Sonido.sfx(&"puerta_entra")
	transicion.emit()
	_cambiar.call_deferred()
	return true

func _cambiar() -> void:
	if not bot and DisplayServer.get_name() != "headless":
		# Temporizador que se detiene con la pausa (B-026): la sala nueva nunca entra con el árbol en pausa.
		await get_tree().create_timer(DatosZonas.TRANSICION, false).timeout
	if not acabada:
		_entrar()

func _registrar_sala() -> void:
	_sumar_sala(Juego.partida)


## Suma la sala a `datos` (la partida o una foto del punto de control): tiempo, bajas, daño, ataques y habilidades.
## El recorrido, el presupuesto y la fila de daño se apuntan una sola vez: si la sala ya se sumó en un punto
## de control (`sala_registrada`), al continuar solo se añade lo de después (B-013).
func _sumar_sala(datos: Dictionary) -> void:
	var danos: Array = datos.get_or_add("danos", [])
	if not datos.get("sala_registrada", false):
		if not hub:
			var recorrido: Dictionary = datos.get_or_add("recorrido", {})
			recorrido[String(sala.tipo)] = int(recorrido.get(String(sala.tipo), 0)) + 1
		var gasto: int = 0
		for oleada: Array in sala.oleadas:
			for id: StringName in oleada:
				gasto += int(DatosZonas.COSTES.get(id, 0))
		datos.get_or_add("presupuestos", []).append({"zona": datos["zona"], "sala": datos["sala"], "coste": gasto})
		danos.append(sala.dano_recibido)
	elif danos.is_empty():
		danos.append(sala.dano_recibido)
	else:
		danos[-1] = float(danos[-1]) + sala.dano_recibido
	datos["tiempo"] = float(datos["tiempo"]) + sala.tiempo
	datos["eliminados"] = int(datos["eliminados"]) + sala.eliminados
	if is_instance_valid(sala.jugador):
		datos["ataques"] = int(datos.get("ataques", 0)) + sala.jugador.ataques_hechos
		datos["habilidades_usadas"] = int(datos.get("habilidades_usadas", 0)) + sala.jugador.habilidades_usadas
	datos["sala_registrada"] = not hub

func _finalizar(victoria: bool) -> void:
	if acabada:
		return
	acabada = true
	if not victoria:
		_registrar_sala()
	Juego.partida["vida"] = sala.jugador.salud.vida
	var resumen: Dictionary = Juego.partida.duplicate(true)
	resumen["victoria"] = victoria
	resumen["sinergias"] = sala.jugador.gestor.sinergias.activas.duplicate()
	resumen["sala_alcanzada"] = (int(resumen["zona"]) - 1) * Sector.PASOS.size() + int(resumen["sala"]) + 1
	resumen["causa_muerte"] = String(sala.jugador.causa_muerte)
	if prueba:
		_finalizar_prueba(victoria, resumen)
		return
	# V2-5: el Arcade no da finales, no desbloquea Sobrecarga ni cuenta para la historia: su récord y sus datos (50 %).
	if modo.arcade():
		modo.cerrar(self, resumen, victoria)
		_sumar_tiempo_jugado(resumen)
		# V2-4: clases ganadas (p. ej. Phreaker en la oleada 15) antes de guardar: el aviso sale una sola vez.
		resumen["clases_nuevas"] = DatosPersonajes.actualizar(historia, Juego.meta)
		if persistir and Guardado.guardar_partida(null, ruta_guardado, modo.hueco()) != OK:
			push_error("No se pudo guardar el resultado.")
		Juego.terminar_partida(victoria, resumen)
		terminada.emit(victoria, resumen)
		return
	resumen["sobrecarga_nueva"] = victoria and not DatosMeta.sobrecarga_ganada()
	Juego.meta["datos"] += Juego.partida["datos"]
	# Contratos: bonus de datos sobre lo recogido en la partida.
	var bonus: int = roundi(int(Juego.partida["datos"]) * Contratos.bonus())
	Juego.meta["datos"] += bonus
	resumen["bonus_contratos"] = bonus
	resumen["tres_contratos"] = victoria and Contratos.activos().size() >= DatosContratos.MAXIMO
	if victoria:
		# Banco de datos: lo depositado vuelve con interés solo si se gana.
		Juego.meta["datos"] += roundi(int(Juego.partida.get("banco", 0)) * (1.0 + DatosEventos.BANCO_INTERES))
	Juego.meta["partidas"] += 1
	_sumar_tiempo_jugado(resumen)
	resumen["parcial"] = victoria and int(Juego.partida["zona"]) < DatosZonas.ESCALA.size()
	if victoria:
		Juego.meta["victorias"] += 1
	if victoria and not resumen["parcial"]:
		var final: String = final_actual()
		Juego.partida["final"] = final
		resumen["final"] = final
		if not final in Juego.meta["finales"]:
			Juego.meta["finales"].append(final)
		# V2.2: el último final visto decide las líneas nuevas del hub (clave aditiva de la historia).
		historia["ultimo_final"] = final
	resumen["logros_nuevos"] = Logros.al_terminar(historia, Juego.meta, resumen)
	resumen["clases_nuevas"] = DatosPersonajes.actualizar(historia, Juego.meta)
	if persistir and Guardado.guardar_partida(null, ruta_guardado) != OK:
		push_error("No se pudo guardar el resultado.")
	Juego.terminar_partida(victoria, resumen)
	terminada.emit(victoria, resumen)

## V2.3: el tiempo de una partida acabada se suma al tiempo jugado de la campaña (lo enseña la tarjeta de la ranura).
func _sumar_tiempo_jugado(resumen: Dictionary) -> void:
	historia[DatosRanuras.CLAVE_TIEMPO] = float(historia.get(DatosRanuras.CLAVE_TIEMPO, 0.0)) + maxf(0.0, float(resumen.get("tiempo", 0.0)))


## V2.1: la partida de prueba acaba sin tocar el progreso normal: ni meta (datos), ni logros, ni contadores, ni récords del
## Arcade, ni finales, ni la partida guardada. La meta y la historia en memoria vuelven a como estaban al empezar.
func _finalizar_prueba(victoria: bool, resumen: Dictionary) -> void:
	resumen["prueba"] = true
	if modo.arcade():
		modo.cerrar(self, resumen, victoria)
		resumen["datos_arcade"] = 0
		resumen["puesto"] = 0
	else:
		resumen["sobrecarga_nueva"] = false
		resumen["bonus_contratos"] = 0
		resumen["tres_contratos"] = false
		resumen["parcial"] = victoria and int(Juego.partida["zona"]) < DatosZonas.ESCALA.size()
		if victoria and not resumen["parcial"]:
			var final: String = final_actual()
			Juego.partida["final"] = final
			resumen["final"] = final
	resumen["logros_nuevos"] = []
	resumen["clases_nuevas"] = []
	ModoPrueba.terminar(historia)
	# V2.3 (B-054): se vacía el hueco de la ranura PRUEBA; la partida de campaña guardada no se toca.
	if persistir and Guardado.guardar_partida(null, ruta_guardado, modo.hueco(), true) != OK:
		push_error("No se pudo guardar el resultado.")
	Juego.terminar_partida(victoria, resumen)
	terminada.emit(victoria, resumen)


## V2.1: si la partida de prueba se abandona (menú, cerrar) la capa temporal se cierra sin tocar el progreso.
func _exit_tree() -> void:
	if prueba and Juego.prueba:
		ModoPrueba.terminar(historia)


## Puertas de la sala: una por salida del nodo, con el tipo de destino y su premio. El jefe tiene el portal.
func _preparar_salidas() -> void:
	sala.previsiones.clear()
	sala.destinos.clear()
	sala.tipos_destino.clear()
	var nodo: Dictionary = nodo_actual()
	# V2-5: la arena del Infinito tiene un portal (la siguiente sala de la arena), como el jefe.
	if hub or nodo.get("tipo", &"") in [&"jefe", &"arena"]:
		sala.recompensas.assign([&"portal"])
		sala.destinos.assign([-1])
		sala.tipos_destino.assign([&""])
		return
	var antena: bool = DatosArtefactos.tiene(&"antena")
	var premios: Array[StringName] = []
	for id: int in nodo["salidas"]:
		var destino: Dictionary = MapaSector.buscar(_mapa, id)
		sala.destinos.append(id)
		sala.tipos_destino.append(destino["tipo"])
		premios.append(destino["premio"])
		if antena:
			var mas_alla: Array[StringName] = []
			for siguiente: int in destino["salidas"]:
				mas_alla.append(MapaSector.buscar(_mapa, siguiente)["tipo"])
			sala.previsiones.append(mas_alla)
	sala.recompensas.assign(premios)


# --- Diálogos de exploración ---

## Pregunta con opciones (o aviso sin ellas). Con pantalla la muestra; sin ella (bot, pruebas) elige `automatica`.
func preguntar(pasos: Array[Dictionary], al_elegir: Callable, automatica: StringName) -> void:
	if decision_manual and not bot:
		_respuesta = al_elegir
		pregunta.emit(pasos)
	else:
		al_elegir.call(automatica)

func avisar(pasos: Array[Dictionary]) -> void:
	if pasos.is_empty():
		return
	preguntar(pasos, func(_opcion: StringName) -> void: pass, &"")

func responder(opcion: StringName) -> void:
	var accion: Callable = _respuesta
	_respuesta = Callable()
	if accion.is_valid():
		accion.call(opcion)

func esperando_respuesta() -> bool:
	return _respuesta.is_valid()

## Guarda la historia. En plena partida la historia y la partida se guardan juntas en el siguiente punto de control
## estable (B-006, B-011): así continuar no repite fragmentos ni encuentros y no pierde lo ganado con ellos.
## Solo se marca: el guardado se escribe en `_physics_process`, cuando ya terminaron todos los efectos síncronos
## del objeto, evento o pacto que cambió la historia (B-019).
func guardar_historia() -> void:
	if not persistir:
		return
	if not hub and not acabada and not _punto_control.is_empty():
		marcar_punto_control()
	elif Guardado.guardar_meta(ruta_guardado) != OK:
		push_error("No se pudo guardar la historia.")


## Algo ganado o gastado en la sala (objeto usado, compra, decisión, historia): hay que guardar la partida entera.
func marcar_punto_control() -> void:
	if persistir and not hub and not acabada:
		_guardar_pendiente = true


## Sala estable: despejada, sin pelea extra, hackeo, minijuego, oferta, pregunta ni decisión pendientes y sin botín
## en el aire. Es lo único que se puede guardar sin repetir ni perder nada al continuar (principio de la fase X3).
func punto_estable() -> bool:
	if hub or acabada or _cambiando or not is_instance_valid(sala) or not is_instance_valid(sala.jugador):
		return false
	if not _despejada_ya or not sala.en_calma() or not ofertas.is_empty() or _pendientes > 0 or esperando_respuesta():
		return false
	if exploracion.ocupada():
		return false
	if sala.tipo == &"jefe":
		var id: StringName = DatosJefes.DECISIONES[int(Juego.partida["zona"]) - 1]
		return Juego.partida["decisiones"].has(String(id))
	return true


## Guarda el punto de control pendiente si la sala está estable (si no, se reintenta cada fotograma).
func guardar_si_estable() -> bool:
	if not _guardar_pendiente or not persistir or not punto_estable():
		return false
	_guardar_pendiente = false
	_punto_control = foto_sala()
	if Guardado.guardar_partida(_punto_control, ruta_guardado, modo.hueco()) != OK:
		push_error("No se pudo guardar el punto de control.")
	return true


## La partida tal como está, lista para continuar en esta sala ya despejada: vida, azar de combate, la sala
## sumada una vez al recorrido y al reloj, y la tienda con lo vendido.
func foto_sala() -> Dictionary:
	var foto: Dictionary = Juego.partida.duplicate(true)
	foto["despejada"] = true
	foto["rng_combate"] = str(Juego.rng.state)
	foto["vida"] = sala.jugador.salud.vida
	_sumar_sala(foto)
	if not tienda.articulos.is_empty():
		foto["tienda_sala"] = tienda.exportar()
	return foto


# --- Bot (la política vive en src/bot/politica_bot.gd) ---

## Siguiente tarea del bot (la consulta su ControlBot); se recuerda para saber qué objeto o puerta usar.
func tarea_bot() -> Dictionary:
	_tarea_bot = PoliticaBot.tarea(self)
	return _tarea_bot

func elegir_puerta_bot() -> int:
	return PoliticaBot.elegir_puerta(self)

func cambiando() -> bool:
	return _cambiando
