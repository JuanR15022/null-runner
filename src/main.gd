class_name PantallaPrincipal
extends Node2D

var flujo: Partida
var persistir: bool = true
var _hud: Hud
var _interfaz: CanvasLayer
var _panel: Container
var _panel_saliente: Control
var _caja: VBoxContainer
var _velo: Control
var _velo_pausa: ColorRect
var _cartel_zona: Control
var _ultima_zona: int = -1
var _semilla_fija: String = ""
var _guardada: Variant
var _pausa_manual: bool = false
## V2.5: artículo de la tienda que tenía el foco al abrir la pausa encima (vuelve a él al reanudar).
var _foco_tienda: StringName = &""
var _atras_panel: Callable
var _cambio_pestana: Callable
var _entorno: WorldEnvironment
var _fps_label: Label
var _fps_reloj: float = 0.0
var _cine: Cinematica
var _dialogo: Dialogo
## V2.6: clave de la voz de gc que suena en la pantalla de muerte (se corta al salir de ella).
var _voz_muerte: String = ""
## Diálogos en espera mientras otro está abierto: [pasos, al_terminar].
var _cola_dialogos: Array[Array] = []
var _mapa_abierto: bool = false
## Momentos de jefe (presentación o caída) que llegaron con otro modal abierto: [id, momento]. Suenan al volver al juego.
var _jefes_pendientes: Array[Array] = []
## Portada y logo del menú principal (fuera de la caja de botones).
var _portada: Control
## Rótulo de guardado automático en pantalla (las pruebas lo activan también sin pantalla).
var aviso_guardado: Label
var aviso_guardado_en_headless: bool = false
## V2.2: el stick izquierdo navega el foco de todos los menús (con repetición).
var navegador_stick: NavegadorStick

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	if "--perf" in argumentos:
		var perf: ModoPerf = ModoPerf.new()
		perf.argumentos = argumentos
		add_child(perf)
		return
	if "--bot" in argumentos:
		var director: DirectorBot = DirectorBot.new()
		director.argumentos = argumentos
		add_child(director)
		return
	for argumento: String in argumentos:
		if argumento.begins_with("--semilla="):
			_semilla_fija = argumento.get_slice("=", 1)
	if DisplayServer.get_name() != "headless":
		_crear_entorno()
		Tema.poner_reticula()
		# Sprites, sonidos y guiones se cargan en el menú, no en el primer combate (fase 4B, tirones).
		Precalentar.recursos()
	preparar_interfaz()
	_menu()


## Capa de menús y avisos de jefe. El modo de capturas (`-- --perf --escena=...`) la usa para montar cualquier pantalla.
func preparar_interfaz() -> void:
	if is_instance_valid(_interfaz):
		return
	Tema.aplicar()
	_interfaz = CanvasLayer.new()
	_interfaz.layer = 5
	add_child(_interfaz)
	Eventos.jefe_iniciado.connect(_jefe_momento.bind("presentacion"))
	Eventos.jefe_derrotado.connect(_jefe_momento.bind("muerte"))
	Eventos.jefe_fase.connect(_jefe_fase)
	# V2.1: al acabar la entrada cinematográfica de un jefe suena su diálogo (esperaba porque el juego estaba en pausa).
	Eventos.cine_jefe_terminada.connect(func(_id: StringName) -> void: _jefe_pendiente.call_deferred())
	# Fase 6: aviso de guardado automático y textos rehechos al cambiar de idioma.
	Guardado.guardado.connect(_aviso_guardado)
	Ajustes.cambiado.connect(_ajuste_cambiado)
	_crear_fps_label()
	# V2.2: foco, mando desconectado, errores de guardado y de cinemáticas, registro y plataforma (Steam/nula).
	Vigia.crear(self)
	navegador_stick = NavegadorStick.instalar(self)
	navegador_stick.panel_abierto = panel_navegable


## V2.5: el menú abierto (para la red de seguridad del foco de NavegadorStick), o null en partida o si se está yendo.
func panel_navegable() -> Control:
	if not is_instance_valid(_panel) or _panel.is_queued_for_deletion() or not _panel.is_visible_in_tree():
		return null
	return _panel


func _crear_fps_label() -> void:
	_fps_label = Label.new()
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.add_theme_font_size_override("font_size", 12)
	_fps_label.add_theme_color_override("font_color", Paleta.XP)
	_fps_label.add_theme_color_override("font_outline_color", Paleta.FONDO)
	_fps_label.add_theme_constant_override("outline_size", 4)
	_fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps_label.offset_left = -140.0
	_fps_label.offset_right = -16.0
	_fps_label.offset_top = 2.0
	_fps_label.offset_bottom = 22.0
	_interfaz.add_child(_fps_label)
	_actualizar_fps_label()


func _actualizar_fps_label() -> void:
	if not is_instance_valid(_fps_label):
		return
	_fps_label.visible = DisplayServer.get_name() != "headless" and bool(Ajustes.valores.get("mostrar_fps", false))
	if _fps_label.visible:
		_fps_label.text = tr("FPS_CONTADOR") % Engine.get_frames_per_second()


func _process(delta: float) -> void:
	if not is_instance_valid(_fps_label) or not _fps_label.visible:
		return
	_fps_reloj += delta
	if _fps_reloj >= 0.25:
		_fps_reloj = 0.0
		_fps_label.text = tr("FPS_CONTADOR") % Engine.get_frames_per_second()

func _limpiar_panel() -> void:
	if _voz_muerte != "":
		if Sonido.clave_voz() == _voz_muerte:
			Sonido.detener_voz()
		_voz_muerte = ""
	_atras_panel = Callable()
	_cambio_pestana = Callable()
	if is_instance_valid(_portada):
		_portada.queue_free()
	_portada = null
	if is_instance_valid(_panel_saliente):
		_panel_saliente.queue_free()
	_panel_saliente = null
	if is_instance_valid(_panel):
		_panel_saliente = AnimacionUI.salida_panel(_panel)
	_panel = null


## Cierra todo lo que puede quedar encima al salir de una partida (B-026): diálogo abierto y su cola, cinemática,
## momentos de jefe en espera y el velo negro de una transición a medias.
func _cerrar_modales() -> void:
	_cola_dialogos.clear()
	_jefes_pendientes.clear()
	Efectos.limpiar_filtros(0.0)
	_poner_velo_pausa(false)
	if is_instance_valid(_cartel_zona):
		_cartel_zona.queue_free()
	_cartel_zona = null
	if is_instance_valid(_panel_saliente):
		_panel_saliente.queue_free()
	_panel_saliente = null
	if is_instance_valid(_dialogo) and not _dialogo.is_queued_for_deletion():
		_dialogo.queue_free()
	_dialogo = null
	_cerrar_avisos_fase()
	if is_instance_valid(_cine) and not _cine.is_queued_for_deletion():
		_cine.queue_free()
	_cine = null
	if is_instance_valid(_velo):
		_velo.queue_free()
	_velo = null


func _abrir(titulo: String) -> void:
	_limpiar_panel()
	_panel = CenterContainer.new()
	_interfaz.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo: PanelContainer = PanelContainer.new()
	_panel.add_child(fondo)
	var margen: MarginContainer = MarginContainer.new()
	for borde: String in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + borde, 24)
	fondo.add_child(margen)
	_caja = VBoxContainer.new()
	_caja.custom_minimum_size.x = 320
	margen.add_child(_caja)
	_caja.add_theme_constant_override("separation", DatosArte.PANEL_SEPARACION)
	# Jerarquía (fase 4B): el título va más grande, en el color de acento y separado del contenido.
	var rotulo: Label = Label.new()
	rotulo.text = titulo
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", DatosArte.PANEL_TITULO)
	rotulo.add_theme_color_override("font_color", Paleta.JUGADOR)
	rotulo.add_theme_color_override("font_outline_color", Paleta.FONDO)
	rotulo.add_theme_constant_override("outline_size", 4)
	_caja.add_child(rotulo)
	AnimacionUI.entrada_panel(fondo, true)
	# V2.2: con texto grande o a 1280x800, un panel que no cabe se encoge hasta caber.
	Tema.encajar(_panel, fondo)

func _boton(titulo: String, accion: Callable, habilitado: bool = true, destino: Container = null) -> Button:
	var boton: Button = Button.new()
	boton.text = titulo
	boton.disabled = not habilitado
	var contenedor: Container = _caja if destino == null else destino
	contenedor.add_child(boton)
	boton.pressed.connect(_accion_del_panel(accion))
	AnimacionUI.conectar_boton(boton)
	var foco: Control = get_viewport().gui_get_focus_owner()
	if habilitado and (foco == null or not _caja.is_ancestor_of(foco)):
		boton.set_meta(&"silencio_foco", true)
		boton.grab_focus()
		boton.remove_meta(&"silencio_foco")
	return boton


## Un botón saliente puede seguir vivo durante su animación. Solo el panel actual recibe sus acciones.
func _accion_del_panel(accion: Callable) -> Callable:
	var origen: int = _panel.get_instance_id() if is_instance_valid(_panel) else 0
	return func() -> void:
		if origen == 0 or (is_instance_valid(_panel) and _panel.get_instance_id() == origen):
			accion.call()


## Menú principal (fase 6): portada a pantalla completa con el logo arriba a la izquierda y los botones en columna
## abajo a la izquierda, sin caja opaca (NULL y la torre quedan a la vista). Continuar solo si hay partida guardada.
func _menu() -> void:
	_cerrar_modales()
	_ultima_zona = -1
	if is_instance_valid(flujo):
		flujo.free()
	if is_instance_valid(_hud):
		_hud.free()
	get_tree().paused = false
	_pausa_manual = false
	Sonido.atenuar(&"pausa", false)
	_guardada = null
	_abrir_menu()
	if persistir:
		if Guardado.hay_partida_en_curso():
			_boton(tr("MENU_CONTINUAR"), _continuar_reciente)
		_boton(tr("MENU_JUGAR"), _ranuras)
	else:
		_boton(tr("MENU_JUGAR"), _jugar_primera)
	# V2-5: modo Arcade (disponible desde el principio; no toca la partida de la historia).
	_boton(tr("MENU_ARCADE"), _arcade)
	_boton(tr("OPCIONES"), _opciones.bind(_menu))
	_boton(tr("MENU_INTRO"), _ver_intro.bind(false))
	_boton(tr("MENU_CREDITOS"), _creditos_menu)
	_boton(tr("MENU_SALIR"), get_tree().quit)
	_poner_portada()
	# V2.2: versión visible en la esquina.
	PanelCreditos.etiqueta_version(_portada if is_instance_valid(_portada) else _panel)
	Sonido.musica(&"menu")


## Columna de botones del menú principal: abajo a la izquierda y sin panel de fondo.
func _abrir_menu() -> void:
	_limpiar_panel()
	var margen: MarginContainer = MarginContainer.new()
	_panel = margen
	_interfaz.add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_theme_constant_override("margin_left", DatosArte.MENU_MARGEN.x)
	margen.add_theme_constant_override("margin_bottom", DatosArte.MENU_MARGEN.y)
	_caja = VBoxContainer.new()
	_caja.custom_minimum_size.x = DatosArte.MENU_ANCHO
	_caja.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_caja.size_flags_vertical = Control.SIZE_SHRINK_END
	_caja.add_theme_constant_override("separation", DatosArte.PANEL_SEPARACION)
	margen.add_child(_caja)
	# Entrada: la columna se desliza desde la izquierda.
	_caja.modulate.a = 0.0
	var entrada: Tween = _caja.create_tween().set_parallel(true)
	entrada.tween_property(_caja, "modulate:a", 1.0, DatosArte.MENU_ENTRADA)
	entrada.tween_property(margen, "theme_override_constants/margin_left", DatosArte.MENU_MARGEN.x, DatosArte.MENU_ENTRADA).from(DatosArte.MENU_MARGEN.x - 40).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Opciones (desde el menú o la pausa); `volver` es a dónde regresa.
func _opciones(volver: Callable) -> void:
	PanelOpciones.abrir(self, volver)


## Créditos desde el menú: los de siempre más el resumen de CREDITS.md.
func _creditos_menu() -> void:
	# V2.2: pantalla de créditos desplazable con Licencias (la cinemática de siempre se ve desde ahí).
	PanelCreditos.abrir(self, _menu)

## V2.3: pantalla de selección de partida (ranuras de guardado).
func _ranuras(aviso: String = "") -> void:
	PanelRanuras.muestra = {}
	PanelRanuras.abrir(self, -1, aviso)


func _continuar_reciente() -> void:
	for ranura: int in Guardado.ranuras_para_continuar():
		_guardada = Guardado.cargar_partida_ranura(ranura)
		if _guardada is Dictionary:
			_continuar()
			return
	_ranuras(tr("MENU_CONTINUAR_SIN_PARTIDA"))


func _jugar_primera() -> void:
	if Guardado.historia.get("intro_vista", false):
		_volver_hub()
	else:
		_ver_intro(true)

## Reproduce una cinemática (la pantalla queda en pausa) y llama a `siguiente` al terminar.
func _reproducir(pasos: Array[Dictionary], siguiente: Callable, escena: bool = true) -> Cinematica:
	_limpiar_panel()
	if is_instance_valid(_cine) and not _cine.is_queued_for_deletion():
		_cine.free()
	get_tree().paused = true
	_cine = Cinematica.new()
	_cine.pasos = pasos
	_cine.escena = escena
	add_child(_cine)
	var actual: Cinematica = _cine
	_cine.terminada.connect(func(_saltada: bool) -> void:
		actual.queue_free()
		siguiente.call(), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	return _cine

func _ver_intro(despues_hub: bool) -> void:
	if is_instance_valid(flujo):
		flujo.free()
	if is_instance_valid(_hud):
		_hud.free()
	_reproducir(GuionesCine.intro(), _fin_intro.bind(despues_hub))

func _fin_intro(despues_hub: bool) -> void:
	Guardado.historia["intro_vista"] = true
	_guardar_historia()
	if despues_hub:
		_volver_hub()
	else:
		_menu()

func _guardar_historia() -> void:
	var ruta: String = flujo.ruta_guardado if is_instance_valid(flujo) else Guardado.RUTA
	if persistir and Guardado.guardar_meta(ruta) != OK:
		push_error("No se pudo guardar la historia.")

func _volver_hub() -> void:
	var clase: StringName = Juego.partida.get("clase", DatosClases.ORDEN[0])
	_jugar(clase)

## Portal del Sótano: clase → arma → habilidad (con vista previa) y a la partida (GDD §14.6).
func _selector() -> void:
	PanelesHub.selector_clase(self)

func _reanudar_hub() -> void:
	_reanudar()
	if is_instance_valid(flujo) and is_instance_valid(flujo.hub_nodo):
		flujo.hub_nodo.reposo()

func _salir_meta() -> void:
	_reanudar_hub()

## Interactuables del hub: los NPC dicen una parte nueva por visita (persistida) y luego abren su servicio
## (PARCHE el árbol, 404 la Sala de espejos, Kernel Pánico el tablón, El Cartero el buzón, Abuela COBOL el altar).
func _hablar(id: StringName) -> void:
	match id:
		&"sobrecarga":
			_alternar_sobrecarga()
			return
		&"gato":
			_acariciar_gato()
			return
		&"armario":
			_reaccion_hub(id, &"hub_servicio")
			PanelesHub.armario(self)
			return
		&"archivo":
			_reaccion_hub(id, &"hub_servicio")
			PanelesHub.archivo(self)
			return
		&"tablon":
			_reaccion_hub(id, &"hub_servicio")
			PanelesHub.contratos(self)
			return
		&"buzon":
			_reaccion_hub(id, &"hub_servicio")
			PanelesHub.encargos(self)
			return
		&"altar":
			_reaccion_hub(id, &"hub_servicio")
			PanelesHub.altar(self)
			return
		&"vista":
			_reaccion_hub(id, &"hub_servicio")
			_mostrar_dialogo([{"quien": &"sistema", "texto": texto_mirador(Juego.meta)}], func(_opcion: StringName) -> void: _reanudar_hub())
			return
	if not DatosDialogos.HUB.has(id):
		return
	_reaccion_hub(id, &"hub_hablar")
	var clave: String = DatosDialogos.visitar_hub(id, Guardado.historia, Juego.meta)
	_guardar_historia()
	var pasos: Array[Dictionary] = [{"quien": id, "texto": clave}]
	_mostrar_dialogo(pasos, func(_opcion: StringName) -> void: _servicio(id))


func _reaccion_hub(id: StringName, efecto_id: StringName) -> void:
	if is_instance_valid(flujo) and is_instance_valid(flujo.hub_nodo) and flujo.hub_nodo.puestos.has(id):
		(flujo.hub_nodo.puestos[id] as Hub.PuestoHub).reaccionar(efecto_id)

## Servicio de cada NPC tras su diálogo.
func _servicio(id: StringName) -> void:
	match id:
		&"parche":
			_arbol_meta()
		&"cuatro_cero_cuatro":
			PanelesHub.espejos(self)
		&"kernel_panico":
			PanelesHub.contratos(self)
		&"cartero":
			PanelesHub.encargos(self)
		&"abuela_cobol":
			PanelesHub.altar(self)
		_:
			_reanudar_hub()

## El Mirador cambia según los finales logrados.
static func texto_mirador(meta: Dictionary) -> String:
	var finales: Array = meta.get("finales", [])
	# V2.2: tras el final verdadero, la Malla que guarda copia (y las otras redes al fondo).
	if "c" in finales:
		return "MIRADOR_C"
	if "a" in finales and "b" in finales:
		return "MIRADOR_AB"
	return "MIRADOR_A" if "a" in finales else "MIRADOR_B"

func _acariciar_gato() -> void:
	Logros.acariciar_gato(Guardado.historia, Juego.meta)
	_guardar_historia()
	if is_instance_valid(flujo) and is_instance_valid(flujo.hub_nodo) and flujo.hub_nodo.puestos.has(&"gato"):
		(flujo.hub_nodo.puestos[&"gato"] as Hub.PuestoHub).reaccionar(&"hub_gato")
	else:
		Sonido.sfx(&"menu_aceptar")
	Eventos.publicar_aviso("GATO_MIAU")
	if is_instance_valid(flujo) and is_instance_valid(flujo.hub_nodo):
		flujo.hub_nodo.reposo()

## Zonas nuevas del hub: cartel con su nombre y una línea de ECO que avanza sola (no pausa ni captura la entrada).
func _aperturas_hub(zonas: Array[StringName]) -> void:
	for zona: StringName in zonas:
		Eventos.publicar_aviso("HUB_ZONA_" + String(zona).to_upper())
	if is_instance_valid(flujo) and is_instance_valid(flujo.sala) and is_instance_valid(flujo.sala.jugador):
		Efectos.disparar(&"hub_zona_nueva", flujo.sala, flujo.sala.jugador.global_position, Vector2.UP, flujo.sala.jugador.figura)
	else:
		Sonido.sfx(&"sinergia")
	var aviso: Dialogo = Dialogo.new()
	aviso.auto = DatosDialogos.ESPERA_LINEA
	add_child(aviso)
	aviso.set_process_input(false)
	aviso.terminado.connect(func(_nada: StringName) -> void: aviso.queue_free(), CONNECT_ONE_SHOT)
	aviso.mostrar(DatosHub.pasos_apertura(zonas))

## Elección completa del portal: se recuerda y empieza la partida (o se prueba en la Sala de espejos).
func _empezar_seleccion(clase: StringName, arma: StringName, poder: StringName, destino: StringName = &"portal") -> void:
	# V2-4: una clase bloqueada (Daemonista, Phreaker) no se puede elegir: se vuelve al portal.
	if not DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, clase):
		Sonido.sfx(&"compra_denegada")
		PanelesHub.selector_clase(self, destino)
		return
	# V2-5: el mismo selector empieza una partida del Arcade.
	if destino == &"arcade":
		_empezar_arcade(clase, arma, poder)
		return
	Guardado.historia["seleccion"] = {"clase": String(clase), "arma": String(arma), "habilidad": String(poder)}
	_guardar_historia()
	_pausa_manual = false
	get_tree().paused = false
	# B-027: desde Pausa → «Cambiar clase» en el Sótano quedaban el velo, el desenfoque y la música atenuada.
	_poner_velo_pausa(false)
	Efectos.fijar_desenfoque(0.0, 0.14)
	Sonido.atenuar(&"pausa", false)
	_limpiar_panel()
	flujo.arma_elegida = arma
	flujo.habilidad_elegida = poder
	flujo.empezar(clase, Juego.partida["semilla"], destino == &"espejos")

func _mostrar_dialogo(pasos: Array[Dictionary], al_terminar: Callable) -> void:
	if is_instance_valid(_dialogo) and _dialogo.abierto():
		_cola_dialogos.append([pasos, al_terminar])
		return
	_limpiar_panel()
	get_tree().paused = true
	if is_instance_valid(_dialogo):
		_dialogo.free()
	_dialogo = Dialogo.new()
	add_child(_dialogo)
	var actual: Dialogo = _dialogo
	_dialogo.terminado.connect(func(opcion: StringName) -> void:
		actual.queue_free()
		al_terminar.call(opcion)
		if not _cola_dialogos.is_empty() and not (is_instance_valid(_dialogo) and _dialogo != actual and _dialogo.abierto()):
			var siguiente: Array = _cola_dialogos.pop_front()
			_mostrar_dialogo(siguiente[0], siguiente[1]), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	_dialogo.mostrar(pasos)

## Diálogo de exploración (eventos, terminales, altares, bóvedas, lore) con respuesta a la partida.
func _pregunta(pasos: Array[Dictionary]) -> void:
	_mostrar_dialogo(pasos, func(opcion: StringName) -> void:
		flujo.responder(opcion)
		if not flujo.esperando_respuesta() and _cola_dialogos.is_empty() and not (is_instance_valid(_dialogo) and _dialogo.abierto()):
			_seguir_jugando())

## Decisiones 1-3 (GUION §3): diálogo con opciones, efecto en la partida y respuesta.
func _decision(id: StringName) -> void:
	if Juego.partida["decisiones"].has(String(id)):
		return
	# V2.2: «segunda partida» (previo con doble lectura) y, en el trono, la tercera opción (abierta o «???» con su motivo).
	var historia_c: Dictionary = flujo.historia if is_instance_valid(flujo) else Guardado.historia
	var contexto: Dictionary = {"segunda": DatosFinales.visto_alguno(Juego.meta),
		"c": DatosFinales.estado(Juego.meta, historia_c, Juego.partida.get("decisiones", {}))}
	_mostrar_dialogo(DatosDialogos.pasos_decision(id, int(Juego.partida.get("empatia", 0)), contexto), _decidido.bind(id))

func _decidido(opcion: StringName, id: StringName) -> void:
	if opcion == &"" or not flujo.decidir(id, opcion):
		flujo.decidir(id, flujo.opcion_automatica(id))
		opcion = StringName(Juego.partida["decisiones"][String(id)])
	if id == &"trono":
		return
	var respuesta: Array[Dictionary] = []
	respuesta.assign(DatosDialogos.DECISIONES[id]["respuestas"][opcion])
	if respuesta.is_empty():
		_seguir_jugando()
	else:
		_mostrar_dialogo(respuesta, func(_nada: StringName) -> void: _seguir_jugando())

## Tras un diálogo de decisión: vuelve a la elección de exploit o a la tienda si quedaron abiertas.
func _seguir_jugando() -> void:
	if not flujo.ofertas.is_empty():
		_eleccion(flujo.ofertas)
	elif flujo.en_tienda:
		_tienda()
	else:
		_reanudar()

## Líneas de los jefes al presentarse y al caer (pausa el combate). Si ya hay un modal abierto (pausa, mapa, elección
## de exploit, tienda, diálogo o cinemática) no lo pisa: el momento espera y suena al volver al juego (B-026).
func _jefe_momento(id: StringName, momento: String) -> void:
	# V2-5: en el Arcade la presentación del jefe es abreviada y sin diálogo.
	if not is_instance_valid(flujo) or flujo.acabada or not flujo.modo.dialogos():
		return
	if modal_abierto():
		_jefes_pendientes.append([id, momento])
		return
	_reproducir(GuionesCine.jefe(id, momento), _tras_jefe, false)


## ¿Hay algo que tapa el juego y espera al jugador? (el árbol en pausa, un diálogo o una cinemática).
func modal_abierto() -> bool:
	return get_tree().paused or (is_instance_valid(_cine) and not _cine.is_queued_for_deletion()) or (is_instance_valid(_dialogo) and _dialogo.abierto())


## Tras la cinemática de un jefe: el siguiente momento en espera o lo que quedó por hacer (elección, tienda o juego).
func _tras_jefe() -> void:
	if not is_instance_valid(flujo) or flujo.acabada:
		return
	if not _jefes_pendientes.is_empty():
		var siguiente: Array = _jefes_pendientes.pop_front()
		_reproducir(GuionesCine.jefe(siguiente[0], siguiente[1]), _tras_jefe, false)
		return
	_seguir_jugando()


## Al volver al juego suena el momento de jefe que quedó en espera.
func _jefe_pendiente() -> void:
	if _jefes_pendientes.is_empty() or modal_abierto() or not is_instance_valid(flujo) or flujo.acabada:
		return
	var siguiente: Array = _jefes_pendientes.pop_front()
	_jefe_momento(siguiente[0], siguiente[1])

func _jefe_fase(id: StringName, fase: int) -> void:
	var lineas: Dictionary = DatosDialogos.JEFES[id]["fases"]
	if not lineas.has(fase) or not is_instance_valid(flujo) or not flujo.modo.dialogos():
		return
	var aviso: Dialogo = Dialogo.new()
	aviso.set_meta(&"aviso_fase", true)
	aviso.auto = DatosDialogos.ESPERA_LINEA
	add_child(aviso)
	# El aviso de fase avanza solo: no consume Esc ni se cierra con clic.
	aviso.set_process_input(false)
	aviso.terminado.connect(func(_nada: StringName) -> void: aviso.queue_free(), CONNECT_ONE_SHOT)
	var pasos: Array[Dictionary] = []
	pasos.assign(lineas[fase])
	aviso.mostrar(pasos)


func _cerrar_avisos_fase() -> void:
	for hijo: Node in get_children():
		if hijo.has_meta(&"aviso_fase"):
			remove_child(hijo)
			hijo.queue_free()

func _arbol_meta(foco_id: StringName = &"") -> void:
	get_tree().paused = true
	PanelMeta.arbol_meta(self, foco_id)

func _comprar_meta(id: StringName) -> void:
	var comprado: bool = DatosMeta.comprar(id, flujo.ruta_guardado, persistir)
	if comprado:
		Sonido.sfx(&"compra")
		if is_instance_valid(flujo) and is_instance_valid(flujo.sala) and is_instance_valid(flujo.sala.jugador):
			Efectos.disparar(&"tienda_comprar", flujo.sala, flujo.sala.jugador.global_position, Vector2.UP, flujo.sala.jugador.figura)
	else:
		Sonido.sfx(&"compra_denegada")
	PanelMeta.arbol_meta(self, id, id if comprado else &"")

func _alternar_sobrecarga() -> void:
	if DatosMeta.alternar_sobrecarga(flujo.ruta_guardado, persistir):
		Juego.partida["sobrecarga"] = Juego.meta["sobrecarga"]
		var efecto_id: StringName = &"hub_sobrecarga_on" if Juego.meta.get("sobrecarga", false) else &"hub_sobrecarga_off"
		if is_instance_valid(flujo.hub_nodo) and flujo.hub_nodo.puestos.has(&"sobrecarga"):
			(flujo.hub_nodo.puestos[&"sobrecarga"] as Hub.PuestoHub).reaccionar(efecto_id)
		else:
			Sonido.sfx(&"menu_aceptar")
	if is_instance_valid(flujo.hub_nodo) and flujo.hub_nodo.puestos.has(&"sobrecarga"):
		flujo.hub_nodo.puestos[&"sobrecarga"].queue_redraw()

func _seleccionar_clase(id: StringName) -> void:
	_empezar_seleccion(id, &"", &"")

func _nuevo_flujo() -> void:
	_cerrar_avisos_fase()
	_ultima_zona = -1
	Efectos.limpiar_filtros(0.0)
	_poner_velo_pausa(false)
	get_tree().paused = false
	_pausa_manual = false
	_limpiar_panel()
	if is_instance_valid(_hud):
		_hud.free()
	if is_instance_valid(flujo):
		flujo.free()
	flujo = Partida.new()
	flujo.process_mode = Node.PROCESS_MODE_PAUSABLE
	flujo.persistir = persistir
	flujo.decision_manual = true
	flujo.portal_manual = true
	flujo.npc_hablar.connect(_hablar)
	flujo.portal_pedido.connect(_selector)
	flujo.decision_pendiente.connect(_decision)
	flujo.pregunta.connect(_pregunta)
	flujo.sala_cambiada.connect(_al_entrar)
	flujo.elegir_exploit.connect(_eleccion)
	flujo.tienda_abierta.connect(_tienda)
	flujo.terminada.connect(_fin)
	flujo.transicion.connect(_fundido)
	flujo.hub_aperturas.connect(_aperturas_hub)
	add_child(flujo)

func _jugar(id: StringName) -> void:
	_nuevo_flujo()
	var semilla: int = int(_semilla_fija) if _semilla_fija.is_valid_int() else int(Time.get_unix_time_from_system() * 1000000)
	flujo.empezar(id, semilla)

func _continuar() -> void:
	_nuevo_flujo()
	flujo.continuar(_guardada)

func _al_entrar(sala: Sala) -> void:
	if is_instance_valid(_hud):
		_hud.free()
	_hud = Hud.new()
	_hud.sala = sala
	_hud.flujo = flujo
	add_child(_hud)
	if is_instance_valid(_velo):
		var velo_actual: Control = _velo
		_velo = null
		# El tween cuelga del velo: si se libera antes (menú, fin de partida) muere con él.
		var tween: Tween = velo_actual.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if velo_actual is AnimacionUI.VeloTransicion:
			tween.tween_property(velo_actual, ^"progreso", 0.0, DatosZonas.TRANSICION)
		else:
			tween.tween_property(velo_actual, "modulate:a", 0.0, DatosZonas.TRANSICION)
		tween.tween_callback(func() -> void:
			if is_instance_valid(velo_actual):
				velo_actual.queue_free())
	if sala.tipo != &"hub":
		var zona: int = clampi(int(Juego.partida.get("zona", 1)), 1, DatosZonas.ESCALA.size())
		if zona != _ultima_zona:
			_ultima_zona = zona
			_mostrar_cartel_zona(zona)
	# V2-5: la HUD del Arcade (oleada, puntos, racha y récord a batir; o el reloj del Sprint).
	if is_instance_valid(flujo) and flujo.modo.arcade():
		HudArcade.crear(_hud)

func _fundido() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var es_portal: bool = is_instance_valid(flujo) and (flujo.hub or (is_instance_valid(flujo.sala) and flujo.sala.tipo == &"jefe"))
	var zona: int = clampi(int(Juego.partida.get("zona", 1)), 1, DatosZonas.ACENTOS.size())
	var acento: Color = Paleta.DATOS if es_portal else DatosZonas.ACENTOS[zona - 1]
	Efectos.glitch(1.4 if es_portal else 1.0, DatosArte.GLITCH_TRANSICION)
	Sonido.sfx(&"teletransporte" if es_portal else &"glitch", null, 0.9 if es_portal else 1.15)
	if is_instance_valid(_velo):
		_velo.queue_free()
	var velo: AnimacionUI.VeloTransicion = AnimacionUI.crear_velo_glitch(_interfaz, es_portal, acento)
	_velo = velo
	velo.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(velo, ^"progreso", 1.0, DatosZonas.TRANSICION)

func _eleccion(opciones: Array[StringName]) -> void:
	PanelEleccion.eleccion(self, opciones)

func _descripcion_exploit(id: StringName, nivel: int) -> String:
	return PanelEleccion.descripcion_exploit(self, id, nivel)

func _elegir(id: StringName) -> void:
	flujo.elegir(id)
	if flujo.ofertas.is_empty():
		if flujo.en_tienda:
			_tienda()
		else:
			_reanudar()

func _tienda() -> void:
	PanelTienda.tienda(self)

func _comprar(id: StringName) -> void:
	var posible: bool = is_instance_valid(flujo) and flujo.disponible(id)
	flujo.comprar(id)
	if is_instance_valid(flujo) and is_instance_valid(flujo.sala) and is_instance_valid(flujo.sala.jugador):
		Efectos.disparar(&"tienda_comprar" if posible else &"tienda_sin_bits", flujo.sala, flujo.sala.jugador.global_position, Vector2.UP, flujo.sala.jugador.figura)
	if flujo.ofertas.is_empty():
		_tienda()
		PanelTienda.restaurar_foco(self, id, true)

func _salir_tienda() -> void:
	flujo.cerrar_tienda()
	_reanudar()

## V2.5: Start (o el botón PS) dentro de la tienda abre la pausa encima de ella (antes la cerraba como Atrás).
func _pausar_tienda() -> void:
	var foco: Control = get_viewport().gui_get_focus_owner()
	_foco_tienda = StringName(foco.get_meta(&"ranura", &"")) if foco != null and _panel.is_ancestor_of(foco) else &""
	_pausa_manual = true
	_mostrar_pausa()

func _reanudar() -> void:
	# V2.5: con la tienda aún abierta (pausa u Opciones encima, código en vivo) se vuelve a ella: quitar la pausa sin más
	# dejaba el juego corriendo con en_tienda puesto (sin puertas ni interacción) y sin panel.
	if is_instance_valid(flujo) and flujo.en_tienda and not flujo.acabada:
		_mapa_abierto = false
		_quitar_pausa_manual()
		_tienda()
		PanelTienda.restaurar_foco(self, _foco_tienda)
		_foco_tienda = &""
		return
	_limpiar_panel()
	_mapa_abierto = false
	_quitar_pausa_manual()
	get_tree().paused = false
	# V2.5: el botón que cerró el panel (B también es atacar) no cuenta para el jugador hasta soltarlo.
	if is_instance_valid(flujo) and is_instance_valid(flujo.sala) and flujo.sala.control is ControlHumano:
		(flujo.sala.control as ControlHumano).bloquear_acciones_del_modal()
	if not _jefes_pendientes.is_empty():
		_jefe_pendiente.call_deferred()

func _quitar_pausa_manual() -> void:
	_pausa_manual = false
	_poner_velo_pausa(false)
	Efectos.fijar_desenfoque(0.0, 0.14)
	Sonido.atenuar(&"pausa", false)

func _fin(victoria: bool, resumen: Dictionary) -> void:
	_cerrar_modales()
	get_tree().paused = true
	# V2-5: el Arcade tiene su propia pantalla de fin (sin finales ni créditos).
	if is_instance_valid(flujo) and flujo.modo.arcade():
		Efectos.fijar_desaturacion(0.0 if victoria else 0.6, 0.4)
		PanelArcade.fin(self, victoria, resumen)
		return
	if victoria:
		var final: String = resumen.get("final", "b")
		# V2.2: epílogo con los personajes presentes y, en el C, la variante de los 24 fragmentos.
		var contexto: Dictionary = DatosFinales.contexto(Guardado.historia, Juego.meta, resumen["decisiones"], final)
		_reproducir(GuionesCine.final(final, resumen["decisiones"], contexto), _creditos.bind(resumen))
		return
	Sonido.musica(&"muerte")
	Efectos.fijar_desaturacion(0.88, 0.55)
	Efectos.glitch(2.0, 0.22)
	_abrir(tr("HUD_MUERTE"))
	var titulo_muerte: Label = _caja.get_child(0) as Label
	titulo_muerte.add_theme_color_override("font_color", Paleta.ENEMIGO)
	if Efectos.activados() and titulo_muerte.is_inside_tree():
		var total_chars: int = titulo_muerte.text.length()
		titulo_muerte.visible_characters = 0
		var tecleo: Tween = titulo_muerte.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
		for paso: int in range(1, total_chars + 1):
			tecleo.tween_interval(DatosArte.MUERTE_TECLEO)
			tecleo.tween_callback(func() -> void:
				if is_instance_valid(titulo_muerte):
					titulo_muerte.visible_characters = paso
					if paso % 2 == 1:
						Sonido.sfx(&"dialogo_letra", null, 0.68))
	for clave: String in ["MUERTE_SUB", DatosDialogos.MUERTE_FRASES[Juego.rng.randi_range(0, DatosDialogos.MUERTE_FRASES.size() - 1)]]:
		var linea: Label = Label.new()
		linea.text = tr(clave)
		linea.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		linea.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_caja.add_child(linea)
	# V2.2: en algunas partidas, una línea de la presencia que recoge lo borrado (gc).
	var clave_gc: String = DatosFinales.linea_gc(int(Juego.meta.get("partidas", 0)))
	if clave_gc != "" and not resumen.get("prueba", false):
		var susurro: Label = Label.new()
		susurro.text = tr(clave_gc)
		susurro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		susurro.add_theme_color_override("font_color", DatosFinales.GC_COLOR)
		susurro.modulate.a = 0.75
		_caja.add_child(susurro)
		# V2.6: la línea de gc suena con voz si existe su archivo (DatosVoces.clave_de_paso es la regla única).
		var voz_gc: String = DatosVoces.clave_de_paso({"t": "susurro", "texto": clave_gc}, susurro.text)
		if voz_gc != "" and Sonido.reproducir_voz(voz_gc) > 0.0:
			_voz_muerte = voz_gc
	PanelFin.resumen(self, resumen)
	_resumen_extra(resumen)
	_boton(tr("VOLVER_HUB"), _volver_hub)

## Bonus de contratos y logros nuevos al acabar la partida.
func _resumen_extra(resumen: Dictionary) -> void:
	# V2.1: la partida de prueba (código secreto) no cuenta para nada.
	if resumen.get("prueba", false):
		var prueba: Label = Label.new()
		prueba.text = tr("FIN_MODO_PRUEBA")
		prueba.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		prueba.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prueba.custom_minimum_size.x = 420
		prueba.add_theme_color_override("font_color", DatosCodigos.HUD_COLOR)
		_caja.add_child(prueba)
	if int(resumen.get("bonus_contratos", 0)) > 0:
		var bonus: Label = Label.new()
		bonus.text = tr("FIN_BONUS_CONTRATOS") % int(resumen["bonus_contratos"])
		_caja.add_child(bonus)
	for id: Variant in resumen.get("logros_nuevos", []):
		var logro: Label = Label.new()
		logro.text = tr("LOGRO_AVISO") % tr("LOGRO_" + String(id).to_upper())
		logro.add_theme_color_override("font_color", Paleta.XP)
		_caja.add_child(logro)

func _creditos(resumen: Dictionary) -> void:
	var todos: bool = Guardado.historia.get("fragmentos", []).size() >= DatosLore.todos().size()
	# V2.2: tras los créditos del final verdadero va el poscréditos (saltable); tras A y B, la coda va dentro de los créditos.
	var final: String = String(resumen.get("final", "b"))
	var despues: Callable = _poscreditos.bind(resumen) if final == "c" else _cierre_final.bind(resumen)
	_reproducir(GuionesCine.creditos(resumen.get("tres_contratos", false), todos, final), despues)

## V2.2: escena poscréditos del final verdadero (la red de arriba, gc y «continuará»).
func _poscreditos(resumen: Dictionary) -> void:
	var contexto: Dictionary = DatosFinales.contexto(Guardado.historia, Juego.meta, resumen.get("decisiones", {}), "c")
	_reproducir(GuionesCine.poscreditos(contexto), _cierre_final.bind(resumen))

## Tras el final y los créditos: resumen, aviso de Sobrecarga y vuelta al menú.
func _cierre_final(resumen: Dictionary) -> void:
	Efectos.limpiar_filtros(0.0)
	get_tree().paused = true
	_abrir(tr(DatosFinales.TITULOS.get(String(resumen.get("final", "b")), "FINAL_B_TITULO")))
	Sonido.musica(&"victoria")
	Sonido.sfx(&"subir_nivel", null, 1.05)
	AnimacionUI.destello_control(_caja.get_child(0) as Control, Color(1.4, 1.7, 1.2, 1.0), 0.35)
	var sub: Label = Label.new()
	sub.text = tr("VICTORIA_SUB")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Paleta.XP)
	_caja.add_child(sub)
	PanelFin.resumen(self, resumen)
	if resumen.get("sobrecarga_nueva", false):
		var aviso: Label = Label.new()
		aviso.text = tr("SOBRECARGA_DESBLOQUEADA")
		_caja.add_child(aviso)
	_resumen_extra(resumen)
	_boton(tr("VOLVER_MENU"), _menu)

# --- V2-5: Arcade ---

## Pantalla de modo del Arcade (tarjetas, récords, semilla y Jugar).
func _arcade() -> void:
	_cerrar_modales()
	if is_instance_valid(flujo):
		flujo.free()
	if is_instance_valid(_hud):
		_hud.free()
	get_tree().paused = false
	_pausa_manual = false
	Efectos.limpiar_filtros(0.0)
	PanelArcade.pantalla(self)


## Empieza una partida del Arcade con lo elegido en el selector (el modo y la semilla, de la pantalla de modo).
func _empezar_arcade(clase: StringName, arma: StringName, poder: StringName) -> void:
	_nuevo_flujo()
	flujo.modo_juego = PanelArcade.modo_elegido
	flujo.arma_elegida = arma
	flujo.habilidad_elegida = poder
	var semilla: int = PanelArcade.semilla_pedida()
	if semilla < 0:
		semilla = int(_semilla_fija) if _semilla_fija.is_valid_int() else int(Time.get_unix_time_from_system() * 1000000)
	flujo.empezar(clase, semilla, false)


## Continúa la partida del Arcade guardada (su propio hueco del guardado).
func _continuar_arcade(guardada: Dictionary) -> void:
	_nuevo_flujo()
	flujo.continuar(guardada)


func _input(evento: InputEvent) -> void:
	ControlHumano.detectar(evento)
	# V2.2: el eje del stick izquierdo no llega a la interfaz con un menú enfocado (lo lleva NavegadorStick, con repetición).
	if is_instance_valid(navegador_stick) and navegador_stick.filtrar(evento):
		get_viewport().set_input_as_handled()


func _unhandled_input(evento: InputEvent) -> void:
	if _cambio_pestana.is_valid() and is_instance_valid(_panel):
		if evento.is_action_pressed("ui_tab_izq"):
			_cambio_pestana.call(-1)
			get_viewport().set_input_as_handled()
			return
		if evento.is_action_pressed("ui_tab_der"):
			_cambio_pestana.call(1)
			get_viewport().set_input_as_handled()
			return
	# V2.5: en la tienda, Start / PS abren la pausa encima; Atrás (Esc / B) sigue saliendo de ella (Esc es también pausa).
	if is_instance_valid(_panel) and _atras_panel == _salir_tienda and not evento.is_action_pressed("ui_cancel") \
			and (evento.is_action_pressed("pausa") or _boton_ps(evento)):
		_pausar_tienda()
		get_viewport().set_input_as_handled()
		return
	# Atrás (Esc / B / Start) en cualquier panel con vuelta, también en el menú principal y sin partida.
	if _atras_panel.is_valid() and is_instance_valid(_panel) and (evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("pausa")):
		Sonido.sfx(&"menu_atras")
		_atras_panel.call()
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(flujo) or flujo.acabada:
		return
	var es_ps: bool = _boton_ps(evento)
	# Durante el fundido entre salas no se abre ni la pausa ni el mapa (B-026: la sala nueva entraba en pausa).
	if flujo.cambiando() and (evento.is_action_pressed("pausa") or evento.is_action_pressed("mapa") or evento.is_action_pressed("minimapa") or es_ps):
		get_viewport().set_input_as_handled()
		return
	# La arena del Infinito no tiene mapa (Modo.tiene_mapa): ni minimapa ni mapa del sector.
	if (evento.is_action_pressed("minimapa") or evento.is_action_pressed("mapa")) and not flujo.modo.tiene_mapa():
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("minimapa") and not flujo.hub:
		get_viewport().set_input_as_handled()
		if is_instance_valid(_hud) and _hud.tiene_minimapa() and not get_tree().paused:
			_hud.alternar_minimapa_ampliado()
		elif _mapa_abierto:
			_reanudar()
		elif not get_tree().paused:
			get_tree().paused = true
			_mapa_abierto = true
			PanelPausa.mapa_sector(self, false)
		return
	if evento.is_action_pressed("mapa") and not flujo.hub:
		get_viewport().set_input_as_handled()
		if _mapa_abierto:
			_reanudar()
		elif not get_tree().paused:
			get_tree().paused = true
			_mapa_abierto = true
			PanelPausa.mapa_sector(self, false)
		return
	if not evento.is_action_pressed("pausa") and not es_ps:
		return
	if _pausa_manual:
		_reanudar()
	elif not get_tree().paused:
		get_tree().paused = true
		_pausa_manual = true
		_mostrar_pausa()

func _boton_ps(evento: InputEvent) -> bool:
	return evento is InputEventJoypadButton and evento.is_pressed() and not evento.is_echo() and (evento as InputEventJoypadButton).button_index == JOY_BUTTON_GUIDE

func _mostrar_pausa() -> void:
	_poner_velo_pausa(true)
	Efectos.fijar_desenfoque(1.0, 0.18)
	Sonido.atenuar(&"pausa", true)
	PanelPausa.mostrar_pausa(self)


func _poner_velo_pausa(activo: bool) -> void:
	if not is_instance_valid(_interfaz):
		return
	if not activo:
		if is_instance_valid(_velo_pausa):
			var saliente: ColorRect = _velo_pausa
			_velo_pausa = null
			if Efectos.activados() and saliente.is_inside_tree():
				var anim: Tween = saliente.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
				anim.tween_property(saliente, ^"modulate:a", 0.0, 0.14)
				anim.tween_callback(saliente.queue_free)
			else:
				saliente.queue_free()
		return
	if not Efectos.activados():
		return
	if not is_instance_valid(_velo_pausa):
		_velo_pausa = ColorRect.new()
		_velo_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_velo_pausa.color = Color(0.02, 0.03, 0.06, 0.52)
		_velo_pausa.modulate.a = 0.0
		_velo_pausa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_interfaz.add_child(_velo_pausa)
		_interfaz.move_child(_velo_pausa, 0)
	var anim_in: Tween = _velo_pausa.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	anim_in.tween_property(_velo_pausa, ^"modulate:a", 1.0, 0.18)


func _mostrar_cartel_zona(zona: int) -> void:
	if not is_instance_valid(_interfaz):
		return
	if is_instance_valid(_cartel_zona):
		_cartel_zona.queue_free()
	var acento: Color = DatosZonas.ACENTOS[clampi(zona - 1, 0, DatosZonas.ACENTOS.size() - 1)]
	var contenedor: PanelContainer = PanelContainer.new()
	contenedor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenedor.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	contenedor.offset_left = -260.0
	contenedor.offset_right = 260.0
	contenedor.offset_top = 74.0
	contenedor.offset_bottom = 138.0
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(Paleta.FONDO, 0.86)
	estilo.border_color = acento
	estilo.set_border_width_all(2)
	estilo.set_content_margin_all(10.0)
	contenedor.add_theme_stylebox_override(&"panel", estilo)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	contenedor.add_child(caja)
	var titulo: Label = Label.new()
	titulo.text = tr("ZONA_%d" % zona).to_upper()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override(&"font_size", 24)
	titulo.add_theme_color_override(&"font_color", acento)
	titulo.add_theme_color_override(&"font_outline_color", Paleta.FONDO)
	titulo.add_theme_constant_override(&"outline_size", 4)
	caja.add_child(titulo)
	_interfaz.add_child(contenedor)
	_cartel_zona = contenedor
	Sonido.sfx(&"sinergia", null, 0.82 + float(zona) * 0.06)
	if not Efectos.activados():
		# Sin animación el cartel se va igual pasado su tiempo (7AF: antes se quedaba fijo sobre la HUD).
		var espera: Tween = contenedor.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		espera.tween_interval(DatosArte.CARTEL_ZONA_DUR + 0.6)
		espera.tween_callback(contenedor.queue_free)
		return
	contenedor.modulate.a = 0.0
	contenedor.offset_top = 48.0
	contenedor.offset_bottom = 112.0
	var anim: Tween = contenedor.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	anim.tween_property(contenedor, ^"modulate:a", 1.0, 0.24)
	anim.tween_property(contenedor, ^"offset_top", 74.0, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	anim.tween_property(contenedor, ^"offset_bottom", 138.0, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	anim.chain().tween_interval(DatosArte.CARTEL_ZONA_DUR)
	# B-028: chain() en el mismo tweener (set_parallel(true) tras chain() anulaba el encadenado y el cartel se iba a los 0,35 s).
	anim.chain().tween_property(contenedor, ^"modulate:a", 0.0, 0.35)
	anim.tween_property(contenedor, ^"offset_top", 60.0, 0.35)
	anim.chain().tween_callback(func() -> void:
		if is_instance_valid(contenedor):
			contenedor.queue_free())

func _mapa_sector() -> void:
	PanelPausa.mapa_sector(self)

func _inventario() -> void:
	PanelPausa.inventario(self)

## Fondo Canvas con glow aditivo (solo lo que pasa del umbral HDR brilla) y tonemap lineal; la UI (capas > 0) no se toca.
static func crear_entorno() -> WorldEnvironment:
	var iluminacion: WorldEnvironment = WorldEnvironment.new()
	var entorno: Environment = Environment.new()
	entorno.background_mode = Environment.BG_CANVAS
	entorno.background_canvas_max_layer = 0
	entorno.glow_enabled = true
	entorno.glow_intensity = DatosArte.GLOW_INTENSIDAD
	entorno.glow_strength = DatosArte.GLOW_FUERZA
	entorno.glow_bloom = DatosArte.GLOW_BLOOM
	entorno.glow_hdr_threshold = DatosArte.GLOW_UMBRAL
	entorno.glow_hdr_scale = DatosArte.GLOW_ESCALA_HDR
	entorno.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for nivel: int in range(DatosArte.GLOW_NIVELES.size()):
		entorno.set_glow_level(nivel, DatosArte.GLOW_NIVELES[nivel])
	entorno.glow_normalized = false
	entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	entorno.tonemap_white = DatosArte.TONEMAP_BLANCO
	Luces.aplicar_brillo(entorno)
	iluminacion.environment = entorno
	return iluminacion


func _crear_entorno() -> void:
	_entorno = crear_entorno()
	add_child(_entorno)


## Portada de fondo (más brillante: se ven el horizonte neón y la torre) y logo arriba a la izquierda (si el arte carga).
## El logo late despacio y la portada respira; nada tapa a NULL ni a la torre.
func _poner_portada() -> void:
	var fondo: Texture2D = Arte.ui(&"portada")
	var logo: Texture2D = Arte.ui(&"logo")
	if fondo == null and logo == null:
		return
	_portada = Control.new()
	_portada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interfaz.add_child(_portada)
	_interfaz.move_child(_portada, 0)
	_portada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if fondo != null:
		var imagen: TextureRect = _imagen_portada(fondo)
		imagen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		imagen.modulate = DatosArte.hdr(DatosArte.PORTADA_BRILLO)
		var respiro: Tween = imagen.create_tween().set_loops()
		respiro.tween_property(imagen, "modulate", DatosArte.hdr(DatosArte.PORTADA_BRILLO * 1.08), 2.4).set_trans(Tween.TRANS_SINE)
		respiro.tween_property(imagen, "modulate", DatosArte.hdr(DatosArte.PORTADA_BRILLO), 2.4).set_trans(Tween.TRANS_SINE)
	var viva: PortadaViva = PortadaViva.new()
	_portada.add_child(viva)
	if logo != null:
		var marca: TextureRect = _imagen_portada(logo)
		var tamano: Vector2 = Vector2(logo.get_size()) * DatosArte.LOGO_ESCALA
		marca.position = Vector2(DatosArte.MENU_MARGEN.x, DatosArte.LOGO_ARRIBA)
		marca.size = tamano
		marca.pivot_offset = tamano * 0.5
		var latido: Tween = marca.create_tween().set_loops()
		latido.tween_property(marca, "modulate", DatosArte.hdr(1.25), 1.6).set_trans(Tween.TRANS_SINE)
		latido.tween_property(marca, "modulate", Color.WHITE, 1.6).set_trans(Tween.TRANS_SINE)


func _imagen_portada(textura: Texture2D) -> TextureRect:
	var imagen: TextureRect = TextureRect.new()
	imagen.texture = textura
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	imagen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portada.add_child(imagen)
	return imagen


## Aviso de guardado automático: un rótulo pequeño abajo a la derecha que parpadea y se va (solo jugando).
func _aviso_guardado(_ruta: String) -> void:
	if not persistir or not is_instance_valid(flujo) or not is_instance_valid(_interfaz) or (DisplayServer.get_name() == "headless" and not aviso_guardado_en_headless):
		return
	if is_instance_valid(aviso_guardado):
		aviso_guardado.queue_free()
	aviso_guardado = Label.new()
	aviso_guardado.text = tr("GUARDADO_AUTO")
	aviso_guardado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso_guardado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	aviso_guardado.add_theme_color_override("font_color", Paleta.JUGADOR)
	aviso_guardado.add_theme_color_override("font_outline_color", Paleta.FONDO)
	aviso_guardado.add_theme_constant_override("outline_size", 4)
	aviso_guardado.add_theme_font_size_override("font_size", 13)
	_interfaz.add_child(aviso_guardado)
	aviso_guardado.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	aviso_guardado.offset_left = -260.0
	aviso_guardado.offset_right = -DatosArte.HUD_MARGEN
	aviso_guardado.offset_top = -40.0
	aviso_guardado.offset_bottom = -16.0
	var animacion: Tween = aviso_guardado.create_tween()
	animacion.tween_property(aviso_guardado, "modulate:a", 0.4, 0.3).from(1.0)
	animacion.tween_property(aviso_guardado, "modulate:a", 1.0, 0.3)
	animacion.tween_interval(DatosArte.AVISO_GUARDADO)
	animacion.tween_property(aviso_guardado, "modulate:a", 0.0, 0.4)
	animacion.tween_callback(aviso_guardado.queue_free)


## Cambio de idioma, brillo o FPS en caliente.
func _ajuste_cambiado(clave: String) -> void:
	if clave == "brillo_calidad" and is_instance_valid(_entorno):
		Luces.aplicar_brillo(_entorno.environment)
		return
	if clave == "mostrar_fps":
		_actualizar_fps_label()
		return
	if clave != "idioma" or not is_instance_valid(_hud) or not is_instance_valid(flujo) or not is_instance_valid(flujo.sala):
		return
	var sala_actual: Sala = _hud.sala
	_hud.free()
	_hud = Hud.new()
	_hud.sala = sala_actual
	_hud.flujo = flujo
	add_child(_hud)
	# V2-5: la HUD del Arcade también se rehace con el idioma nuevo.
	if flujo.modo.arcade():
		HudArcade.crear(_hud)


## Cambia el marco del panel abierto por una pieza de la UI (mapa, Archivo...).
func estilo_panel(id: StringName) -> void:
	var estilo: StyleBoxTexture = Arte.estilo(id)
	if estilo == null or not is_instance_valid(_caja):
		return
	var fondo: PanelContainer = _caja.get_parent().get_parent() as PanelContainer
	if fondo != null:
		fondo.add_theme_stylebox_override("panel", estilo)
