extends RefCounted

## V2.2 (Steam Deck / 1280x800): los paneles principales (menú, Opciones y todas sus secciones, créditos, pausa, selector,
## tienda, elección de exploit, HUD, diálogo, teclado en pantalla y fin de partida) caben en 1280x800 y en 1280x720, y
## ningún texto visible de la interfaz mide menos de 12 px reales; con mando, ninguna acción enseña una tecla.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _esperar(arbol: SceneTree, veces: int = 3) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


## Textos visibles con letra de menos de DatosAccesibilidad.FUENTE_MINIMA px reales (escala incluida) y controles fuera.
func _revisar(raiz: Node, vista: Rect2, nombre: String) -> PackedStringArray:
	var fallos: PackedStringArray = []
	for nodo: Node in raiz.find_children("*", "Control", true, false):
		var control: Control = nodo as Control
		if not control.is_visible_in_tree() or control.modulate.a <= 0.01:
			continue
		var con_texto: bool = (control is Label and not (control as Label).text.strip_edges().is_empty()) or (control is Button and not (control as Button).text.is_empty())
		if not con_texto:
			continue
		var escala: float = control.get_global_transform().get_scale().y
		var real: float = control.get_theme_font_size(&"font_size") * escala
		if real < DatosAccesibilidad.FUENTE_MINIMA - 0.01:
			fallos.append("%s: «%s» a %.1f px" % [nombre, (control as Label).text if control is Label else (control as Button).text, real])
		var dentro_de_lista: bool = false
		var padre: Node = control.get_parent()
		while padre != null and padre != raiz:
			dentro_de_lista = dentro_de_lista or padre is ScrollContainer
			padre = padre.get_parent()
		if control is Button and not dentro_de_lista and not vista.grow(1.0).encloses(Tema.rect_real(control)):
			fallos.append("%s: «%s» fuera de %s" % [nombre, (control as Button).text, str(vista.size)])
	return fallos


func _panel(main: PantallaPrincipal, vista: Rect2, nombre: String) -> PackedStringArray:
	var fallos: PackedStringArray = []
	if is_instance_valid(main._caja):
		var fondo: Control = main._caja.get_parent().get_parent() as Control
		if fondo is PanelContainer and not vista.grow(1.0).encloses(Tema.rect_real(fondo)):
			fallos.append("%s: el panel se sale %s" % [nombre, str(Tema.rect_real(fondo))])
	if is_instance_valid(main._panel):
		fallos.append_array(_revisar(main._panel, vista, nombre))
	return fallos


func test_paneles_caben_y_letra_minima(arbol: SceneTree) -> String:
	var tamano: Vector2i = arbol.root.size
	var persistir: bool = Ajustes.persistir
	Ajustes.persistir = false
	var meta: Dictionary = Juego.meta.duplicate(true)
	var historia: Dictionary = Guardado.historia.duplicate(true)
	var fallos: PackedStringArray = []
	for resolucion: Vector2i in [Vector2i(1280, 800), Vector2i(1280, 720)]:
		arbol.root.size = resolucion
		await _esperar(arbol, 1)
		var main: PantallaPrincipal = PRINCIPAL.instantiate()
		main.persistir = false
		arbol.root.add_child(main)
		await _esperar(arbol)
		var vista: Rect2 = Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size)
		if vista.size != Vector2(resolucion):
			fallos.append("el viewport mide %s y no %s" % [str(vista.size), str(resolucion)])
		fallos.append_array(_revisar(main._interfaz, vista, "menú %s" % str(resolucion)))
		var menus: Dictionary = {"opciones": PanelOpciones.abrir.bind(main, main._menu), "sonido": PanelOpciones.sonido.bind(main),
			"pantalla": PanelOpciones.pantalla_seccion.bind(main), "gráficos": PanelOpciones.graficos.bind(main),
			"efectos": PanelOpciones.efectos.bind(main), "accesibilidad": PanelOpciones.accesibilidad.bind(main),
			"idioma": PanelOpciones.idioma.bind(main), "teclado": PanelOpciones.controles.bind(main, DatosControles.TECLADO),
			"mando": PanelOpciones.controles.bind(main, DatosControles.MANDO), "código (teclado en pantalla)": PanelOpciones.codigo_secreto.bind(main),
			"borrar": PanelOpciones.borrar.bind(main, 1), "créditos": PanelCreditos.abrir.bind(main, main._menu),
			"licencias": PanelCreditos.licencias.bind(main, main._menu), "arcade": main._arcade}
		for nombre: String in menus:
			(menus[nombre] as Callable).call()
			await _esperar(arbol)
			fallos.append_array(_panel(main, vista, "%s %s" % [nombre, str(resolucion)]))
		# Partida: HUD, pausa, elección de exploit, tienda, diálogo y fin.
		main._nuevo_flujo()
		main.flujo.empezar(&"rompehielos", 11, false)
		await _esperar(arbol, 4)
		if is_instance_valid(main._hud):
			fallos.append_array(_revisar(main._hud, vista, "HUD %s" % str(resolucion)))
		arbol.paused = true
		main._pausa_manual = true
		main._mostrar_pausa()
		await _esperar(arbol)
		fallos.append_array(_panel(main, vista, "pausa %s" % str(resolucion)))
		main._selector()
		await _esperar(arbol)
		fallos.append_array(_panel(main, vista, "selector %s" % str(resolucion)))
		main._eleccion(DatosArte.CAPTURA_EXPLOITS)
		await _esperar(arbol)
		fallos.append_array(_panel(main, vista, "elección de exploit %s" % str(resolucion)))
		main._tienda()
		await _esperar(arbol)
		fallos.append_array(_panel(main, vista, "tienda %s" % str(resolucion)))
		var pasos: Array[Dictionary] = [{"quien": &"sistema", "texto": "MIRADOR_A"}]
		main._mostrar_dialogo(pasos, func(_opcion: StringName) -> void: pass)
		await _esperar(arbol)
		if is_instance_valid(main._dialogo):
			fallos.append_array(_revisar(main._dialogo, vista, "diálogo %s" % str(resolucion)))
		main._fin(false, {"tiempo": 10.0, "sala_alcanzada": 1, "eliminados": 2, "dano_hecho": 50.0, "danos": [10.0], "exploits": {}, "datos": 5})
		await _esperar(arbol, 4)
		fallos.append_array(_panel(main, vista, "fin de partida %s" % str(resolucion)))
		main.free()
		arbol.paused = false
		await _esperar(arbol, 1)
	arbol.root.size = tamano
	Ajustes.persistir = persistir
	Juego.meta = meta
	Guardado.historia = historia
	# Una sola línea por problema repetido (la misma etiqueta en varias pantallas).
	var unicos: PackedStringArray = []
	for fallo: String in fallos:
		if not fallo in unicos:
			unicos.append(fallo)
	return "; ".join(unicos)


func test_con_mando_nunca_se_ven_teclas(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	for familia: StringName in [DatosControles.TIPO_PLAYSTATION, DatosControles.TIPO_XBOX]:
		for accion: StringName in Ajustes.reasignables():
			var evento: InputEvent = Controles.evento_de(accion, familia)
			if evento != null and not (evento is InputEventJoypadButton or evento is InputEventJoypadMotion):
				fallos.append("%s con mando %s enseña %s" % [accion, familia, evento.as_text()])
	# Arranque sin ratón ni teclado: el menú tiene foco y cada acción de menú tiene botón o eje de mando.
	for accion: StringName in [&"ui_accept", &"ui_cancel", &"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
		var de_mando: bool = false
		for evento: InputEvent in InputMap.action_get_events(accion):
			de_mando = de_mando or evento is InputEventJoypadButton
		if not de_mando:
			fallos.append("%s sin botón de mando" % accion)
	return "; ".join(fallos)
