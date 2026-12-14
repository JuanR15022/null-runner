extends RefCounted

## Fase 6F (B-026): una prueba de regresión por cada punto de la revisión de Gemini Neon sobre las fases 4/4B/6
## (docs/tareas/revision-fase6.md). Cada una falla sin su arreglo.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _cerrar(main: PantallaPrincipal, arbol: SceneTree) -> void:
	main.free()
	arbol.paused = false


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _accion(main: Node, nombre: StringName) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = nombre
	evento.pressed = true
	main.get_viewport().push_input(evento)
	var suelta: InputEventAction = InputEventAction.new()
	suelta.action = nombre
	suelta.pressed = false
	main.get_viewport().push_input(suelta)


func _partida(main: PantallaPrincipal, clase: StringName, semilla: int, hub: bool = false) -> void:
	main._nuevo_flujo()
	main.flujo.empezar(clase, semilla, hub)


func _boton(main: PantallaPrincipal, clave: String) -> Button:
	if not is_instance_valid(main._caja):
		return null
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if (nodo as Button).text == main.tr(clave):
			return nodo
	return null


## Alto del panel abierto (debe caber en 1280×720) y si sus botones van dentro de un ScrollContainer.
func _panel_cabe(main: PantallaPrincipal, nombre: String) -> String:
	var fondo: Control = main._caja.get_parent().get_parent() as Control
	if fondo.get_combined_minimum_size().y > 720.0:
		return "%s: el panel mide %d px de alto" % [nombre, roundi(fondo.get_combined_minimum_size().y)]
	var desplazables: Array[Node] = main._caja.find_children("*", "ScrollContainer", true, false)
	if desplazables.is_empty() or desplazables[0].find_children("*", "Button", true, false).size() < 2:
		return "%s: la lista no va en un ScrollContainer" % nombre
	return ""


# --- P1 ---

func test_p1_sin_pausa_ni_mapa_en_la_transicion_y_sin_velo_pegado(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	_partida(main, &"rompehielos", 31)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	main.flujo._cambiando = true
	_accion(main, &"pausa")
	await _esperar(arbol, 1)
	if arbol.paused or main._pausa_manual:
		fallos.append("la pausa se abre durante la transición")
	_accion(main, &"mapa")
	await _esperar(arbol, 1)
	if arbol.paused or main._mapa_abierto:
		fallos.append("el mapa se abre durante la transición")
	main.flujo._cambiando = false
	# Velo negro de una transición a medias: Salir al menú lo quita.
	var velo: ColorRect = ColorRect.new()
	main._interfaz.add_child(velo)
	main._velo = velo
	main._menu()
	await _esperar(arbol)
	if is_instance_valid(velo):
		fallos.append("el velo de la transición queda pegado sobre el menú")
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_p1_momento_de_jefe_no_pisa_modales_y_menu_cierra_dialogos(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	_partida(main, &"rompehielos", 32)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	arbol.paused = true
	main._pausa_manual = true
	main._mostrar_pausa()
	await _esperar(arbol)
	Eventos.jefe_iniciado.emit(&"cerbero")
	await _esperar(arbol)
	if _boton(main, "SEGUIR") == null:
		fallos.append("la presentación del jefe borró la pausa")
	main._reanudar()
	await _esperar(arbol, 3)
	if not is_instance_valid(main._cine) or main._cine.is_queued_for_deletion():
		fallos.append("el momento de jefe en espera no suena al volver al juego")
	else:
		main._cine.saltar()
		await _esperar(arbol, 3)
	if arbol.paused:
		fallos.append("tras la cinemática del jefe el juego queda en pausa sin panel (softlock)")
	# Diálogo abierto y otro en cola: Salir al menú los cierra.
	var pasos: Array[Dictionary] = [{"quien": &"sistema", "texto": "MIRADOR_A"}]
	main._mostrar_dialogo(pasos, func(_opcion: StringName) -> void: pass)
	main._mostrar_dialogo(pasos, func(_opcion: StringName) -> void: pass)
	var dialogo: Dialogo = main._dialogo
	main._menu()
	await _esperar(arbol)
	if is_instance_valid(dialogo) or not main._cola_dialogos.is_empty():
		fallos.append("el diálogo y su cola siguen abiertos sobre el menú")
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_p1_ventana_cabe_en_el_area_util(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var decoracion: Vector2i = Vector2i(16, 40)
	var area: Rect2i = Rect2i(0, 0, 1920, 1040)
	var marco: Rect2i = Ajustes.encajar_ventana(Vector2i(1920, 1080), area, decoracion)
	var exterior: Rect2i = Rect2i(marco.position - Vector2i(8, 32), marco.size + decoracion)
	if not area.encloses(exterior):
		fallos.append("la ventana se sale del área útil: %s" % str(exterior))
	if "1920x1080" in Ajustes.resoluciones_para(area.size - decoracion):
		fallos.append("se ofrece una resolución que no cabe en ventana")
	if Ajustes.resolucion_valida("2560x1440", area.size - decoracion) != "1600x900":
		fallos.append("la resolución guardada que no cabe no se cambia por la mayor que cabe")
	# El desplegable muestra siempre la resolución guardada (sincronizada si no estaba en la lista).
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var previo: bool = Ajustes.persistir
	var guardada: String = String(Ajustes.valores["resolucion"])
	Ajustes.persistir = false
	Ajustes.valores["resolucion"] = "9999x9999"
	PanelOpciones.abrir(main, main._menu)
	PanelOpciones.pantalla_seccion(main)
	await _esperar(arbol)
	var listas: Array[Node] = main._caja.find_children("*", "OptionButton", true, false)
	var resolucion: OptionButton = listas[1] as OptionButton if listas.size() > 1 else null
	if resolucion == null or resolucion.selected < 0 or resolucion.get_item_text(resolucion.selected) != String(Ajustes.valores["resolucion"]):
		fallos.append("el desplegable no coincide con la resolución guardada (%s)" % Ajustes.valores["resolucion"])
	Ajustes.valores["resolucion"] = guardada
	Ajustes.persistir = previo
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- P2 ---

func test_p2_arranque_con_ventana_pedida_no_fuerza_pantalla_completa(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	if not Ajustes.omitir_ventana(PackedStringArray(["--windowed", "--resolution", "1280x720"]), PackedStringArray()):
		fallos.append("--windowed")
	if not Ajustes.omitir_ventana(PackedStringArray(), PackedStringArray(["--perf"])):
		fallos.append("--perf")
	if not Ajustes.omitir_ventana(PackedStringArray(), PackedStringArray(["--bot", "--partidas=1"])):
		fallos.append("--bot")
	if Ajustes.omitir_ventana(PackedStringArray(), PackedStringArray()):
		fallos.append("sin argumentos sí se aplica el modo guardado")
	return "" if fallos.is_empty() else "Debe respetar la ventana pedida en: " + ", ".join(fallos)


func test_p2_remapeo_rechaza_key_none_y_restaura_defectos(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var captura: PanelOpciones.Captura = PanelOpciones.Captura.new()
	var vacia: InputEventKey = InputEventKey.new()
	vacia.pressed = true
	if captura.filtrar(vacia) != null:
		fallos.append("Captura acepta una tecla sin código")
	var logica: InputEventKey = InputEventKey.new()
	logica.pressed = true
	logica.keycode = KEY_J
	var elegida: InputEvent = captura.filtrar(logica)
	if not elegida is InputEventKey or Ajustes.codigo_tecla(elegida as InputEventKey) != KEY_J:
		fallos.append("Captura no usa el keycode de respaldo")
	var escape: InputEventKey = InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	if captura.filtrar(escape) != null:
		fallos.append("Captura acepta Esc lógico")
	captura.free()
	var previo: bool = Ajustes.persistir
	Ajustes.persistir = false
	if Ajustes.asignar(&"dash", InputEventKey.new())["ok"] or not Ajustes.sin_asignar().is_empty():
		fallos.append("asignar guarda una tecla KEY_NONE (\"k:0\")")
	# aplicar_teclas parte de las de serie: lo guardado es solo la diferencia.
	var otra: InputEventKey = InputEventKey.new()
	otra.physical_keycode = KEY_F7
	Ajustes._poner(&"dash", DatosControles.TECLADO, otra)
	Ajustes.valores["teclas"] = {}
	Ajustes.aplicar_teclas()
	if not Ajustes.por_defecto(&"dash", DatosControles.TECLADO):
		fallos.append("aplicar_teclas no restaura las de serie")
	Ajustes.valores["teclas"] = {"dash": {"teclado": "k:0"}}
	Ajustes.aplicar_teclas()
	if not Ajustes.sin_asignar().is_empty() or not Ajustes.por_defecto(&"dash", DatosControles.TECLADO):
		fallos.append("un \"k:0\" guardado deja la acción sin tecla")
	Ajustes.valores["teclas"] = {}
	Ajustes.restaurar()
	Ajustes.persistir = previo
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_p2_hud_refresca_teclas_tras_remapear(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	_partida(main, &"rompehielos", 33)
	await _esperar(arbol)
	var hud: Hud = main._hud
	var mando: bool = ControlHumano.mando_activo
	ControlHumano.mando_activo = false
	hud._actualizar_controles()
	var previo: bool = Ajustes.persistir
	Ajustes.persistir = false
	var tecla: InputEventKey = InputEventKey.new()
	tecla.physical_keycode = KEY_F7
	Ajustes.asignar(&"dash", tecla)
	var nombre: String = Ajustes.nombre_evento(tecla)
	var fallos: PackedStringArray = []
	if not _tiene_letra(hud._teclas_accion[&"dash"], nombre):
		fallos.append("la insignia de dash no muestra la tecla nueva")
	if hud._fila_controles.get_child_count() > 0 and not _tiene_letra(hud._fila_controles, nombre):
		fallos.append("la ayuda de teclas no muestra la tecla nueva")
	Ajustes.restaurar()
	Ajustes.persistir = previo
	ControlHumano.mando_activo = mando
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func _tiene_letra(raiz: Node, texto: String) -> bool:
	for nodo: Node in raiz.find_children("*", "Label", true, false):
		if not nodo.is_queued_for_deletion() and (nodo as Label).text == texto:
			return true
	return false


func test_p2_musica_sigue_la_atenuacion_tras_el_fundido(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var pista: AudioStreamWAV = AudioStreamWAV.new()
	Sonido.poner_musica(pista)
	# Se abre un diálogo en mitad del cambio de pista: al acabar el fundido la música debe quedar atenuada.
	Sonido.atenuar(&"prueba", true)
	Sonido._fundido.custom_step(10.0)
	if Sonido._ajuste != null and Sonido._ajuste.is_valid():
		Sonido._ajuste.custom_step(10.0)
	await _esperar(arbol)
	if not is_equal_approx(Sonido._musica.volume_db, Sonido.nivel_musica_db()):
		fallos.append("sin atenuar tras el fundido (%.1f dB)" % Sonido._musica.volume_db)
	# Y se cierra durante otro cambio de pista: no se queda atascada al -30 %.
	Sonido.poner_musica(AudioStreamWAV.new())
	Sonido.atenuar(&"prueba", false)
	Sonido._fundido.custom_step(10.0)
	if Sonido._ajuste != null and Sonido._ajuste.is_valid():
		Sonido._ajuste.custom_step(10.0)
	await _esperar(arbol)
	if not is_equal_approx(Sonido._musica.volume_db, 0.0):
		fallos.append("atascada atenuada tras el fundido (%.1f dB)" % Sonido._musica.volume_db)
	# atenuar() mata el ajuste anterior en vez de apilar tweens.
	Sonido.atenuar(&"prueba", true)
	var primero: Tween = Sonido._ajuste
	Sonido.atenuar(&"prueba", false)
	if primero == null or primero.is_valid():
		fallos.append("atenuar no mata el tween anterior")
	Sonido._ajuste.custom_step(10.0)
	Sonido._musica.stop()
	Sonido._musica.stream = null
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_p2_efectos_pantalla_con_control_y_destellos_apagados(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var previo: bool = Ajustes.persistir
	Ajustes.persistir = false
	PanelOpciones.abrir(main, main._menu)
	PanelOpciones.efectos(main)
	await _esperar(arbol)
	var hay_casilla: bool = false
	for nodo: Node in main._caja.find_children("*", "Label", true, false):
		hay_casilla = hay_casilla or (nodo as Label).text == main.tr("OPCION_EFECTOS_PANTALLA")
	if not hay_casilla:
		fallos.append("Opciones no tiene el control de efectos de pantalla")
	_cerrar(main, arbol)
	var guardados: Dictionary = {"efectos_pantalla": Ajustes.valores.get("efectos_pantalla", true), "destellos": Ajustes.valores.get("destellos", true)}
	Efectos.forzar = true
	Efectos._preparar_pantalla()
	# Destellos apagados: ni glitch ni aberración activos, ni destello blanco, ni onda.
	Ajustes.valores["destellos"] = false
	Efectos._glitch_total = 0.2
	Efectos._glitch = 0.2
	Efectos._aberracion = 0.1
	Efectos._process(0.0)
	if float(Efectos._pantalla.get_shader_parameter(&"glitch")) > 0.0 or float(Efectos._pantalla.get_shader_parameter(&"aberracion")) > 0.0:
		fallos.append("el glitch o la aberración activos siguen con destellos apagados")
	var golpeado: Node2D = Node2D.new()
	arbol.root.add_child(golpeado)
	Efectos.destello(golpeado)
	if golpeado.has_meta(&"destello"):
		fallos.append("el destello blanco de golpe sale con destellos apagados")
	golpeado.free()
	Efectos.onda(Vector2.ZERO)
	if Efectos._onda_tiempo >= 0.0:
		fallos.append("la onda de choque sale con destellos apagados")
	# Efectos de pantalla apagados: la capa del shader se oculta.
	Ajustes.valores["destellos"] = true
	Ajustes.valores["efectos_pantalla"] = false
	Efectos._process(0.0)
	if Efectos._rect_pantalla.visible:
		fallos.append("la capa de pantalla sigue visible con los efectos apagados")
	Ajustes.valores["efectos_pantalla"] = guardados["efectos_pantalla"]
	Ajustes.valores["destellos"] = guardados["destellos"]
	_quitar_capas()
	Efectos.forzar = false
	Ajustes.persistir = previo
	return "" if fallos.is_empty() else "; ".join(fallos)


## Las capas de shaders no existen en headless: se quitan tras forzarlas en una prueba.
func _quitar_capas() -> void:
	for rect: ColorRect in [Efectos._rect_pantalla, Efectos._rect_onda]:
		if is_instance_valid(rect):
			rect.get_parent().free()
	Efectos._pantalla = null
	Efectos._onda = null
	Efectos._glitch = 0.0
	Efectos._aberracion = 0.0
	Efectos._onda_tiempo = -1.0


func test_p2_foco_visible_pausa_con_b_y_listas_desplazables(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	_partida(main, &"rompehielos", 34)
	await _esperar(arbol)
	arbol.paused = true
	main._pausa_manual = true
	main._mostrar_pausa()
	await _esperar(arbol)
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	if arbol.paused or is_instance_valid(main._panel):
		fallos.append("B (ui_cancel) no cierra la pausa")
	# Build: el texto enfocado dibuja su recuadro.
	arbol.paused = true
	main._pausa_manual = true
	PanelPausa.inventario(main)
	await _esperar(arbol)
	var error: String = _foco_dibujado(main, "build")
	if not error.is_empty():
		fallos.append(error)
	main._reanudar()
	# Hub: Archivo con foco visible; contratos, altar y artefacto inicial con barra de desplazamiento.
	_partida(main, &"rompehielos", 35, true)
	await _esperar(arbol)
	PanelesHub.archivo(main)
	await _esperar(arbol)
	error = _foco_dibujado(main, "archivo")
	if not error.is_empty():
		fallos.append(error)
	for panel: Array in [["contratos", PanelesHub.contratos.bind(main)], ["altar", PanelesHub.altar.bind(main)], ["artefacto inicial", PanelesHub._canjear.bind(main, &"diario")]]:
		(panel[1] as Callable).call()
		await _esperar(arbol)
		error = _panel_cabe(main, String(panel[0]))
		if not error.is_empty():
			fallos.append(error)
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func _foco_dibujado(main: PantallaPrincipal, nombre: String) -> String:
	for nodo: Node in main._caja.find_children("*", "Label", true, false):
		var etiqueta: Label = nodo as Label
		if etiqueta.focus_mode != Control.FOCUS_ALL:
			continue
		etiqueta.grab_focus()
		if not Tema.foco_dibujado(etiqueta):
			return "%s: el texto enfocado no dibuja el foco" % nombre
		return ""
	return "%s: sin textos enfocables" % nombre


func test_p2_efectos_del_mundo_en_la_sala_activa(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	_partida(main, &"rompehielos", 36)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	if Efectos.contenedor_mundo() != main.flujo.sala:
		fallos.append("partículas y números de daño no cuelgan de la sala activa")
	main._menu()
	await _esperar(arbol)
	if Efectos.contenedor_mundo() != null:
		fallos.append("sin sala los efectos del mundo cuelgan de %s" % Efectos.contenedor_mundo())
	# Sin sala ni escena actual (el árbol de pruebas no tiene current_scene) no rompe.
	Efectos.forzar = true
	Efectos.numero_dano(Vector2.ZERO, 5.0, false)
	Efectos.particulas(&"impacto", Vector2.ZERO)
	Efectos.forzar = false
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_p2_informe_de_perf_en_el_exe(_arbol: SceneTree) -> String:
	var perf: ModoPerf = ModoPerf.new()
	perf.argumentos = PackedStringArray(["--informe=user://logs/otra.json"])
	perf.configurar(true)
	var pedida: String = perf.ruta
	perf.free()
	var defecto: ModoPerf = ModoPerf.new()
	defecto.configurar(true)
	var plantilla: String = defecto.ruta
	defecto.free()
	if pedida != "user://logs/otra.json":
		return "El .exe ignora --informe (%s)" % pedida
	return "" if plantilla == "user://logs/perf.json" else "Ruta por defecto del .exe: %s" % plantilla


func test_p2_drift_del_stick_respeta_la_zona_muerta(_arbol: SceneTree) -> String:
	var mando: bool = ControlHumano.mando_activo
	var zona: float = float(Ajustes.valores.get("zona_muerta", 0.25))
	Ajustes.valores["zona_muerta"] = 0.5
	ControlHumano.mando_activo = false
	var drift: InputEventJoypadMotion = InputEventJoypadMotion.new()
	drift.axis = JOY_AXIS_LEFT_X
	drift.axis_value = 0.35
	var con_drift: bool = ControlHumano.detectar(drift)
	drift.axis_value = 0.7
	var inclinado: bool = ControlHumano.detectar(drift)
	Ajustes.valores["zona_muerta"] = zona
	ControlHumano.mando_activo = mando
	if con_drift:
		return "Un drift dentro de la zona muerta activa el mando"
	return "" if inclinado else "Inclinar el stick fuera de la zona muerta debe activar el mando"


# --- P3 ---

func test_p3_precalentado_una_vez_por_sesion(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	if DatosArte.PERF_FOTOGRAMAS_CARGA < DatosArte.PRECALENTAR_FOTOGRAMAS:
		fallos.append("PERF_FOTOGRAMAS_CARGA < PRECALENTAR_FOTOGRAMAS")
	var previo: bool = Precalentar._pipelines_listos
	Precalentar._pipelines_listos = false
	Efectos.forzar = true
	var primera: Precalentar = Precalentar.crear()
	var segunda: Precalentar = Precalentar.crear()
	Efectos.forzar = false
	if primera == null or segunda != null:
		fallos.append("el precalentado de pipelines debe hacerse solo en la primera sala")
	if primera != null:
		primera.free()
	if segunda != null:
		segunda.free()
	Precalentar._pipelines_listos = previo or primera != null
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_p3_tarjeta_con_foco_conserva_su_escala(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	_partida(main, &"script_kiddie", 37)
	await _esperar(arbol)
	main._eleccion(DatosArte.CAPTURA_EXPLOITS)
	await _esperar(arbol, ceili((DatosArte.TARJETA_ENTRADA + DatosArte.TARJETA_ENTRADA_RETARDO * 3.0) * 60.0) + 10)
	var tarjetas: Array[Button] = PanelEleccion.botones(main)
	var escala: float = (tarjetas[0].get_parent() as Control).scale.x if not tarjetas.is_empty() else 0.0
	_cerrar(main, arbol)
	return "" if is_equal_approx(escala, DatosArte.TARJETA_FOCO_ESCALA) else "La entrada aplasta la escala de foco de la primera tarjeta (%.2f)" % escala


func test_p3_shaders_sin_repeticion_y_cine_relativa_a_la_pantalla(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	for ruta: String in ["res://assets/shaders/pantalla.gdshader", "res://assets/shaders/onda_choque.gdshader"]:
		var codigo: String = FileAccess.get_file_as_string(ruta)
		if not codigo.contains("hint_screen_texture, filter_nearest, repeat_disable"):
			fallos.append("%s sin repeat_disable" % ruta.get_file())
	var cine: Cinematica = Cinematica.new()
	cine.pasos = GuionesCine.jefe(&"cerbero", "presentacion")
	arbol.root.add_child(cine)
	var pantalla: Vector2 = cine.tamano_pantalla()
	if not is_equal_approx(cine._terminal.anchor_right, 1.0) or not is_equal_approx(cine._retrato.position.x, pantalla.x):
		fallos.append("la cinemática fija posiciones de 1280×720")
	await _esperar(arbol)
	cine.saltar()
	cine.free()
	return "" if fallos.is_empty() else "; ".join(fallos)
