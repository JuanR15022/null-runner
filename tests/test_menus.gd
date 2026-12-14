extends RefCounted

## Fase 6: navegación de cada menú con acciones simuladas (ui_up/down/left/right, ui_accept, ui_cancel) sin trampas de
## foco: al abrir siempre hay foco dentro del panel, desde él se alcanzan todos los controles enfocables y Atrás vuelve.
## También: tarjetas de exploit verticales, HUD mínima del hub, sala del desarrollador oculta, carteles apilados,
## pausa con abandonar y aviso de guardado.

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


## Controles enfocables visibles y activos dentro del panel abierto.
func _enfocables(main: PantallaPrincipal) -> Array[Control]:
	var lista: Array[Control] = []
	for nodo: Node in main._panel.find_children("*", "Control", true, false):
		var control: Control = nodo as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree() and not (control is BaseButton and (control as BaseButton).disabled):
			lista.append(control)
	return lista


## Sin trampas de foco: hay foco en el panel y desde él, moviéndose en las cuatro direcciones y con Tab, se llega a todos.
func _sin_trampas(main: PantallaPrincipal, nombre: String) -> String:
	var todos: Array[Control] = _enfocables(main)
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	if foco == null or not main._panel.is_ancestor_of(foco):
		return "%s: sin foco al abrir" % nombre
	var vistos: Array[Control] = [foco]
	var pendientes: Array[Control] = [foco]
	while not pendientes.is_empty():
		var actual: Control = pendientes.pop_back()
		var vecinos: Array[Control] = [actual.find_next_valid_focus(), actual.find_prev_valid_focus()]
		for lado: Side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
			vecinos.append(actual.find_valid_focus_neighbor(lado))
		for vecino: Control in vecinos:
			if vecino != null and main._panel.is_ancestor_of(vecino) and not vecino in vistos:
				vistos.append(vecino)
				pendientes.append(vecino)
	for control: Control in todos:
		if not control in vistos:
			return "%s: no se llega a %s" % [nombre, control.name if not control is Button else (control as Button).text]
	return ""


func test_menu_principal_con_acciones(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var error: String = _sin_trampas(main, "menú")
	if not error.is_empty():
		fallos.append(error)
	# Sin partida guardada: Nueva partida, Opciones, Ver intro, Créditos, Salir (sin título duplicado).
	var textos: PackedStringArray = []
	for hijo: Node in main._caja.get_children():
		textos.append((hijo as Button).text if hijo is Button else "?")
	# V2-5: «Arcade» va debajo de Nueva partida.
	if textos != PackedStringArray([main.tr("MENU_JUGAR"), main.tr("MENU_ARCADE"), main.tr("OPCIONES"), main.tr("MENU_INTRO"), main.tr("MENU_CREDITOS"), main.tr("MENU_SALIR")]):
		fallos.append("botones del menú: %s" % ", ".join(textos))
	var primero: Control = main.get_viewport().gui_get_focus_owner()
	_accion(main, &"ui_down")
	await _esperar(arbol, 1)
	var arcade: Control = main.get_viewport().gui_get_focus_owner()
	if arcade == primero or not arcade is Button or (arcade as Button).text != main.tr("MENU_ARCADE"):
		fallos.append("ui_down no baja a Arcade")
	_accion(main, &"ui_down")
	await _esperar(arbol, 1)
	var segundo: Control = main.get_viewport().gui_get_focus_owner()
	if segundo == primero or not segundo is Button or (segundo as Button).text != main.tr("OPCIONES"):
		fallos.append("ui_down no baja a Opciones")
	_accion(main, &"ui_accept")
	await _esperar(arbol)
	if not main._caja.get_child(0) is Label or (main._caja.get_child(0) as Label).text != main.tr("OPCIONES"):
		fallos.append("ui_accept no abre Opciones")
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	if not main._caja.get_child(0) is Button or (main._caja.get_child(0) as Button).text != main.tr("MENU_JUGAR"):
		fallos.append("ui_cancel no vuelve al menú")
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_opciones_navegables_sin_trampas(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var secciones: Array[Callable] = [PanelOpciones.raiz.bind(main), PanelOpciones.sonido.bind(main), PanelOpciones.pantalla_seccion.bind(main),
		PanelOpciones.efectos.bind(main), PanelOpciones.idioma.bind(main), PanelOpciones.controles.bind(main, DatosControles.TECLADO),
		PanelOpciones.controles.bind(main, DatosControles.MANDO), PanelOpciones.borrar.bind(main, 1)]
	var previo: bool = Ajustes.persistir
	Ajustes.persistir = false
	PanelOpciones.abrir(main, main._menu)
	for indice: int in range(secciones.size()):
		secciones[indice].call()
		await _esperar(arbol)
		var error: String = _sin_trampas(main, "opciones %d" % indice)
		if not error.is_empty():
			fallos.append(error)
		if indice > 0 and not main._atras_panel.is_valid():
			fallos.append("opciones %d sin Atrás" % indice)
	# Atrás desde una sección vuelve a la raíz de Opciones.
	PanelOpciones.sonido(main)
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	if (main._caja.get_child(0) as Label).text != main.tr("OPCIONES"):
		fallos.append("Atrás desde Sonido")
	Ajustes.persistir = previo
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_pausa_build_abandonar_y_fin(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 11, false)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	main.get_tree().paused = true
	main._pausa_manual = true
	main._mostrar_pausa()
	await _esperar(arbol)
	var error: String = _sin_trampas(main, "pausa")
	if not error.is_empty():
		fallos.append(error)
	for clave: String in ["SEGUIR", "OPCIONES", "PAUSA_BUILD", "MAPA_SECTOR", "PAUSA_ABANDONAR", "PAUSA_SALIR_MENU"]:
		if _boton(main, clave) == null:
			fallos.append("falta " + clave)
	if not Sonido.atenuada():
		fallos.append("la música no baja en la pausa")
	_boton(main, "PAUSA_BUILD").pressed.emit()
	await _esperar(arbol)
	error = _sin_trampas(main, "build")
	if not error.is_empty():
		fallos.append(error)
	if not _hay_texto(main, main.tr("BUILD_ESTADISTICAS")):
		fallos.append("build sin estadísticas")
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	_boton(main, "OPCIONES").pressed.emit()
	await _esperar(arbol)
	if _boton(main, "OPCIONES_BORRAR") != null:
		fallos.append("borrar progreso no debe salir en partida")
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	if _boton(main, "PAUSA_ABANDONAR") == null:
		fallos.append("Atrás de Opciones no vuelve a la pausa")
	_boton(main, "PAUSA_ABANDONAR").pressed.emit()
	await _esperar(arbol)
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	if not foco is Button or (foco as Button).text != main.tr("CANCELAR"):
		fallos.append("abandonar debe empezar en Cancelar")
	_boton(main, "ABANDONAR_SI").pressed.emit()
	await _esperar(arbol)
	if not main.flujo.acabada or (main._caja.get_child(0) as Label).text != main.tr("HUD_MUERTE"):
		fallos.append("abandonar no acaba la partida")
	for clave: String in ["FIN_TIEMPO", "FIN_SALAS", "FIN_ENEMIGOS", "FIN_DANO_HECHO", "FIN_DATOS"]:
		if not _hay_texto(main, main.tr(clave)):
			fallos.append("resumen sin " + clave)
	error = _sin_trampas(main, "fin")
	if not error.is_empty():
		fallos.append(error)
	if Sonido.atenuada():
		fallos.append("la música sigue atenuada")
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_tarjetas_de_exploit_verticales(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"script_kiddie", 12, false)
	await _esperar(arbol)
	main._eleccion(DatosArte.CAPTURA_EXPLOITS)
	await _esperar(arbol, 3)
	var fallos: PackedStringArray = []
	var tarjetas: Array[Button] = PanelEleccion.botones(main)
	if tarjetas.size() != 3:
		fallos.append("tarjetas: %d" % tarjetas.size())
	else:
		var fila: Container = tarjetas[0].get_parent().get_parent() as Container
		if not fila is HBoxContainer:
			fallos.append("las tarjetas deben ir una al lado de otra")
		for tarjeta: Button in tarjetas:
			var marco: Control = tarjeta.get_parent() as Control
			if not is_equal_approx(marco.size.x, PanelEleccion.ancho()) or marco.size.y <= marco.size.x:
				fallos.append("tarjeta no vertical (%s)" % str(marco.size))
		if main.get_viewport().gui_get_focus_owner() != tarjetas[0]:
			fallos.append("foco en la primera tarjeta")
		_accion(main, &"ui_right")
		await _esperar(arbol, 1)
		if main.get_viewport().gui_get_focus_owner() != tarjetas[1]:
			fallos.append("ui_right no pasa a la segunda tarjeta")
	var error: String = _sin_trampas(main, "exploits")
	if not error.is_empty():
		fallos.append(error)
	var estilo: StyleBoxTexture = Arte.estilo_tarjeta(&"tarjeta_raro")
	if estilo != null and not is_equal_approx(estilo.texture_margin_left + estilo.texture_margin_right, float(estilo.texture.get_width())):
		fallos.append("la tarjeta no debe estirarse a lo ancho")
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_selector_de_clase_con_ficha(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 13, true)
	await _esperar(arbol)
	main._selector()
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var error: String = _sin_trampas(main, "selector")
	if not error.is_empty():
		fallos.append(error)
	var vistas: Array[Node] = main._caja.find_children("*", "Control", true, false).filter(func(nodo: Node) -> bool: return nodo is PanelesHub.VistaClase)
	if vistas.size() != 1:
		fallos.append("sin vista previa")
	_accion(main, &"ui_down")
	await _esperar(arbol, 1)
	if vistas.size() == 1 and (vistas[0] as PanelesHub.VistaClase).clase != &"script_kiddie":
		fallos.append("la vista previa no sigue al foco")
	if not _hay_texto(main, PanelesHub.ficha_clase(main, &"script_kiddie")):
		fallos.append("sin estadísticas de la clase")
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_hud_minima_y_sala_dev_oculta(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rootkit", 14, true)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var hud: Hud = main._hud
	if hud._barra.visible or hud._acciones.visible:
		fallos.append("la HUD del hub debe ser mínima")
	var hub: Hub = main.flujo.hub_nodo
	if hub.creditos_visibles() or hub.sala_dev_abierta:
		fallos.append("la sala del desarrollador se ve desde fuera")
	hub.abrir_sala_dev()
	if not hub.creditos_visibles():
		fallos.append("al romper la pared deben verse los créditos")
	# Carteles del HUD: se apilan sin solaparse.
	for clave: String in ["HUB_ZONA_TALLER", "HUB_ZONA_ARCHIVO", "NIVEL_SUBIDO"]:
		Eventos.publicar_aviso(clave)
	var huecos: Array[int] = []
	for cartel: Label in hud.carteles:
		huecos.append(int(cartel.get_meta(&"hueco")))
	if huecos.size() != 3 or huecos[0] == huecos[1] or huecos[1] == huecos[2] or huecos[0] == huecos[2]:
		fallos.append("carteles solapados %s" % str(huecos))
	# Rótulos del mundo del hub: ninguno encima de otro.
	var rotulos: Array[Rect2] = []
	for nodo: Node in hub.find_children("*", "Label", true, false):
		var rotulo: Label = nodo as Label
		if not rotulo.is_visible_in_tree() or rotulo.text.is_empty() or rotulo.self_modulate.a == 0.0 or rotulo == hub.medidor:
			continue
		var caja: Rect2 = Rect2(rotulo.global_position, rotulo.size * rotulo.scale)
		for otra: Rect2 in rotulos:
			if otra.grow(-1.0).intersects(caja.grow(-1.0)):
				fallos.append("rótulos solapados: %s" % rotulo.text)
		rotulos.append(caja)
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_hud_acciones_sin_nombre_cortado(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 15, false)
	await _esperar(arbol)
	var hud: Hud = main._hud
	var fallos: PackedStringArray = []
	for nodo: Node in hud._acciones.find_children("*", "Label", true, false):
		var etiqueta: Label = nodo as Label
		if etiqueta.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			fallos.append("rótulo recortado: %s" % etiqueta.text)
	var mando: bool = ControlHumano.mando_activo
	ControlHumano.mando_activo = false
	hud._actualizar_controles()
	var teclado: Texture2D = hud._teclas_accion[&"dash"].texture
	ControlHumano.mando_activo = true
	hud._actualizar_controles()
	var boton: Texture2D = hud._teclas_accion[&"dash"].texture
	ControlHumano.mando_activo = mando
	if teclado != null and teclado == boton:
		fallos.append("la tecla no cambia con el dispositivo")
	if hud._acciones.get_combined_minimum_size().x > DatosArte.HUD_MINIMAPA.x + 64.0:
		fallos.append("panel de acciones demasiado ancho: %s" % str(hud._acciones.get_combined_minimum_size()))
	_cerrar(main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_aviso_de_guardado(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 16, true)
	main.persistir = true
	main.aviso_guardado_en_headless = true
	Guardado.guardado.emit("user://x.json")
	var correcto: bool = is_instance_valid(main.aviso_guardado) and main.aviso_guardado.text == main.tr("GUARDADO_AUTO")
	main.persistir = false
	_cerrar(main, arbol)
	return "" if correcto else "Debe salir el aviso de guardado automático"


func test_cinematica_con_bandas_y_retrato(arbol: SceneTree) -> String:
	var cine: Cinematica = Cinematica.new()
	cine.pasos = GuionesCine.jefe(&"cerbero", "presentacion")
	arbol.root.add_child(cine)
	await _esperar(arbol)
	var correcto: bool = cine.bandas() == 2
	var tipos: Array[String] = []
	for paso: Dictionary in GuionesCine.jefe(&"arconte", "presentacion"):
		tipos.append(String(paso["t"]))
	correcto = correcto and "retrato" in tipos and "musica" in tipos
	correcto = correcto and GuionesCine.jefe(&"arconte", "presentacion")[0]["id"] == "jefe_final"
	cine.saltar()
	cine.free()
	return "" if correcto else "Cinemática con bandas, retrato y música del jefe"


## B-027 (revisión 7A): Pausa en el Sótano → «Cambiar clase» → iniciar partida dejaba el velo de pausa, el desenfoque
## y la música atenuada durante toda la partida.
func test_b027_cambiar_clase_desde_la_pausa_quita_velo_y_atenuacion(arbol: SceneTree) -> String:
	var previo_efectos: bool = Efectos.forzar
	var e_pantalla_orig: Variant = Ajustes.valores.get("efectos_pantalla", true)
	var seleccion_orig: Variant = Guardado.historia.get("seleccion")
	Ajustes.valores["efectos_pantalla"] = true
	Efectos.forzar = true
	var fallos: PackedStringArray = []
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 11, true)
	await _esperar(arbol)
	main.get_tree().paused = true
	main._pausa_manual = true
	main._mostrar_pausa()
	await _esperar(arbol)
	if not is_instance_valid(main._velo_pausa) or not Sonido.atenuada():
		fallos.append("la pausa del Sótano no pone velo ni atenúa (prueba inválida)")
	var cambiar: Button = _boton(main, "HUB_CLASE")
	if cambiar == null:
		fallos.append("falta «Cambiar clase» en la pausa del Sótano")
	else:
		cambiar.pressed.emit()
		await _esperar(arbol)
	main._empezar_seleccion(&"rompehielos", &"", &"")
	for tween: Tween in arbol.get_processed_tweens():
		if tween.is_valid():
			tween.custom_step(1.0)
	await _esperar(arbol)
	if is_instance_valid(main._velo_pausa):
		fallos.append("el velo de pausa sigue puesto en la partida")
	if Efectos._desenfoque > 0.01:
		fallos.append("la pantalla sigue desenfocada (%.2f)" % Efectos._desenfoque)
	if Sonido.atenuada():
		fallos.append("la música sigue atenuada en la partida")
	if main.get_tree().paused:
		fallos.append("la partida empieza en pausa")
	_cerrar(main, arbol)
	Efectos.fijar_desenfoque(0.0, 0.0)
	Sonido.atenuar(&"pausa", false)
	Efectos.forzar = previo_efectos
	Ajustes.valores["efectos_pantalla"] = e_pantalla_orig
	if seleccion_orig == null:
		Guardado.historia.erase("seleccion")
	else:
		Guardado.historia["seleccion"] = seleccion_orig
	return "" if fallos.is_empty() else "; ".join(fallos)


func _boton(main: PantallaPrincipal, clave: String) -> Button:
	if not is_instance_valid(main._caja):
		return null
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if (nodo as Button).text == main.tr(clave):
			return nodo
	return null


func _hay_texto(main: PantallaPrincipal, texto: String) -> bool:
	for nodo: Node in main._caja.find_children("*", "Label", true, false):
		if (nodo as Label).text == texto:
			return true
	return false
