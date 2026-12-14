extends RefCounted

## Versión visible en el menú principal y en Opciones; Créditos desplazables con quién hizo
## qué (incluida la declaración honesta del desarrollo asistido por IA) y la subpantalla de Licencias con el texto del
## motor; navegable con teclado y mando, y la cinemática de créditos de siempre sigue funcionando.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _textos(raiz: Node) -> String:
	var lista: PackedStringArray = []
	for nodo: Node in raiz.find_children("*", "Label", true, false):
		lista.append((nodo as Label).text)
	for nodo: Node in raiz.find_children("*", "Button", true, false):
		lista.append((nodo as Button).text)
	return "\n".join(lista)


func test_version_en_menu_y_opciones(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	if String(ProjectSettings.get_setting("application/config/version", "")) != "2.7.0" or PanelCreditos.version() != "v2.7.0":
		fallos.append("versión del proyecto: %s" % PanelCreditos.version())
	var main: PantallaPrincipal = _principal(arbol)
	await arbol.process_frame
	if not _textos(main._interfaz).contains("v2.7.0"):
		fallos.append("el menú no enseña la versión")
	# La versión no es un botón ni se mete en la columna del menú.
	for hijo: Node in main._caja.get_children():
		if not hijo is Button:
			fallos.append("algo que no es botón en la columna del menú")
	Ajustes.persistir = false
	PanelOpciones.abrir(main, main._menu)
	await arbol.process_frame
	if not _textos(main._caja).contains("v2.7.0"):
		fallos.append("Opciones no enseña la versión")
	if not _textos(main._caja).contains(main.tr("OPCIONES_CARPETA")) or PanelOpciones.abrir_carpeta():
		fallos.append("botón de carpeta (en headless no abre nada)")
	main.free()
	arbol.paused = false
	return "; ".join(fallos)


func test_creditos_y_licencias(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var main: PantallaPrincipal = _principal(arbol)
	await arbol.process_frame
	# El botón Créditos del menú abre la pantalla nueva.
	for hijo: Node in main._caja.get_children():
		if hijo is Button and (hijo as Button).text == main.tr("MENU_CREDITOS"):
			(hijo as Button).pressed.emit()
	await arbol.process_frame
	var todo: String = _textos(main._caja)
	for clave: String in ["CREDITOS_1", "CRED_DIRECCION", "CRED_IA", "CREDITOS_ARTE", "CREDITOS_AUDIO", "CRED_LETRA", "CRED_MOTOR", "CREDITOS_LICENCIAS"]:
		if not todo.contains(main.tr(clave)):
			fallos.append("créditos sin %s" % clave)
	if not todo.contains("Juan José Restrepo") or not main.tr("CRED_IA").contains("Claude"):
		fallos.append("quién hizo qué")
	if main._caja.find_children("*", "ScrollContainer", true, false).is_empty():
		fallos.append("créditos no desplazables")
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	if foco == null or not main._panel.is_ancestor_of(foco):
		fallos.append("sin foco (mando)")
	if not main._atras_panel.is_valid():
		fallos.append("sin Atrás")
	PanelCreditos.licencias(main, main._menu)
	await arbol.process_frame
	var licencia: String = _textos(main._caja)
	if not licencia.contains("Permission is hereby granted") or not licencia.contains("FreeType"):
		fallos.append("licencias sin el texto del motor")
	# Atrás desde Licencias vuelve a Créditos y desde Créditos al menú.
	main._atras_panel.call()
	await arbol.process_frame
	if (main._caja.get_child(0) as Label).text != main.tr("CREDITOS_TITULO"):
		fallos.append("Atrás desde Licencias")
	main._atras_panel.call()
	await arbol.process_frame
	if not _textos(main._caja).contains(main.tr("MENU_JUGAR")):
		fallos.append("Atrás desde Créditos")
	# La cinemática de siempre se puede ver y vuelve a Créditos.
	PanelCreditos.abrir(main, main._menu)
	for hijo: Node in main._caja.get_children():
		if hijo is Button and (hijo as Button).text == main.tr("CREDITOS_VER_CINE"):
			(hijo as Button).pressed.emit()
	await arbol.process_frame
	if not is_instance_valid(main._cine):
		fallos.append("no abre la cinemática de créditos")
	else:
		main._cine.saltar()
		for _vez: int in range(4):
			await arbol.process_frame
		if not is_instance_valid(main._caja) or (main._caja.get_child(0) as Label).text != main.tr("CREDITOS_TITULO"):
			fallos.append("tras la cinemática no vuelve a Créditos")
	main.free()
	arbol.paused = false
	return "; ".join(fallos)
