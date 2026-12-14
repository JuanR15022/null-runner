extends RefCounted

## V2.5 · bloque 7 (C): pantalla «Probar mando» de Opciones > Mando. Se abre con el mando, muestra «sin mando» sin
## ninguno, en vivo los ejes, los botones, la zona muerta, la dirección que ve el menú y sus pasos, escribe el registro
## (rotado al pasar del máximo) y se cierra con B / Círculo o Esc volviendo a Opciones > Mando.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const CARPETA: String = "user://prueba_mando_test"


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _inicio() -> Dictionary:
	var previo: Dictionary = {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "mando_activo": ControlHumano.mando_activo,
		"dispositivo": ControlHumano.dispositivo_mando, "tipo_mando": ControlHumano.tipo_mando, "ruta": PruebaMando.ruta_log}
	_borrar_carpeta()
	PruebaMando.ruta_log = CARPETA + "/mando.log"
	Ajustes.persistir = false
	return previo


func _fin(previo: Dictionary, main: PantallaPrincipal, arbol: SceneTree) -> void:
	_soltar()
	if is_instance_valid(main):
		main.free()
	arbol.paused = false
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.persistir = bool(previo["persistir"])
	ControlHumano.fijar_dispositivo(bool(previo["mando_activo"]), int(previo["dispositivo"]), StringName(previo["tipo_mando"]))
	ControlHumano.dispositivo_mando = int(previo["dispositivo"])
	ControlHumano.valores_eje.clear()
	ControlHumano.mandos_simulados.clear()
	PruebaMando.ruta_log = String(previo["ruta"])
	_borrar_carpeta()


func _borrar_carpeta() -> void:
	for nombre: String in ["mando.log", "mando.1.log"]:
		if FileAccess.file_exists(CARPETA + "/" + nombre):
			DirAccess.remove_absolute(CARPETA + "/" + nombre)
	if DirAccess.dir_exists_absolute(CARPETA):
		DirAccess.remove_absolute(CARPETA)


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _eje(eje: JoyAxis, valor: float) -> void:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = eje
	ev.axis_value = valor
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _boton(boton: JoyButton, pulsado: bool) -> void:
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.device = 0
	ev.button_index = boton
	ev.pressed = pulsado
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tecla(tecla: Key, pulsada: bool) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = tecla
	ev.keycode = tecla
	ev.pressed = pulsada
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _soltar() -> void:
	for eje: JoyAxis in PruebaMando.EJES:
		_eje(eje, 0.0)
	for boton: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_DPAD_DOWN]:
		_boton(boton, false)
	_tecla(KEY_ESCAPE, false)


func _prueba(main: PantallaPrincipal) -> PruebaMando:
	if not is_instance_valid(main._panel):
		return null
	var lista: Array[Node] = main._panel.find_children("*", "PruebaMando", true, false)
	return lista[0] as PruebaMando if not lista.is_empty() else null


func _boton_probar(main: PantallaPrincipal) -> Button:
	if not is_instance_valid(main._panel):
		return null
	for nodo: Node in main._panel.find_children("*", "Button", true, false):
		if (nodo as Button).text == main.tr("PRUEBA_MANDO"):
			return nodo as Button
	return null


func _lineas(ruta: String) -> PackedStringArray:
	if not FileAccess.file_exists(ruta):
		return PackedStringArray()
	return FileAccess.get_file_as_string(ruta).strip_edges().split("\n")


func test_probar_mando_en_vivo_y_vuelve_con_b_o_esc(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	for via: String in ["mando", "teclado"]:
		PanelOpciones.abrir(main, main._menu)
		PanelOpciones.controles(main, DatosControles.MANDO)
		await _esperar(arbol)
		var probar: Button = _boton_probar(main)
		if probar == null:
			fallos.append("Opciones > Mando sin «Probar mando»")
			break
		if main.get_viewport().gui_get_focus_owner() != probar:
			fallos.append("%s: «Probar mando» no es el foco inicial de Opciones > Mando" % via)
		probar.grab_focus()
		# Se abre con la Cruz (o Enter) como cualquier botón.
		if via == "mando":
			_boton(JOY_BUTTON_A, true)
			await _esperar(arbol, 1)
			_boton(JOY_BUTTON_A, false)
		else:
			_tecla(KEY_ENTER, true)
			await _esperar(arbol, 1)
			_tecla(KEY_ENTER, false)
		await _esperar(arbol, 2)
		var prueba: PruebaMando = _prueba(main)
		if prueba == null:
			fallos.append("%s: aceptar no abre la pantalla" % via)
			break
		var foco: Control = main.get_viewport().gui_get_focus_owner()
		if foco == null or not main._panel.is_ancestor_of(foco):
			fallos.append("%s: la pantalla abre sin foco" % via)
		# Sin mando conectado ni registrado.
		ControlHumano.dispositivo_mando = -1
		await _esperar(arbol, 2)
		if not prueba.text.contains(main.tr("PRUEBA_MANDO_SIN_MANDO")):
			fallos.append("%s: sin mando no dice «sin mando»" % via)
		# Con el mando 0: un stick abajo y la Cuadrado/X pulsada se ven; el menú ve «abajo» y da un paso.
		ControlHumano.mandos_simulados.assign([0])
		_boton(JOY_BUTTON_X, true)
		for valor: float in [0.2, 0.6, 1.0]:
			_eje(JOY_AXIS_LEFT_Y, valor)
			_eje(JOY_AXIS_TRIGGER_RIGHT, valor)
			await arbol.process_frame
		await _esperar(arbol, 1)
		var d: Dictionary = prueba.lectura()
		if bool(d["sin_mando"]) or int(d["dispositivo"]) != 0:
			fallos.append("%s: no ve el mando 0 (%s)" % [via, str(d["dispositivo"])])
		if not is_equal_approx((d["crudos"] as Array[float])[1], 1.0) or not is_equal_approx((d["crudos"] as Array[float])[5], 1.0):
			fallos.append("%s: ejes crudos %s" % [via, str(d["crudos"])])
		if not JOY_BUTTON_X in (d["botones"] as Array[int]):
			fallos.append("%s: no ve el botón pulsado (%s)" % [via, str(d["botones"])])
		if d["dir"] != Vector2i.DOWN or int(d["pasos"]) < 1:
			fallos.append("%s: el menú ve %s con %d pasos" % [via, str(d["dir"]), int(d["pasos"])])
		if not prueba.text.contains(main.tr("PRUEBA_MANDO_DIR_ABAJO")) or not prueba.text.contains("%.2f" % float(Ajustes.valores.get("zona_muerta", 0.25))):
			fallos.append("%s: el texto no muestra la dirección o la zona muerta" % via)
		_eje(JOY_AXIS_LEFT_Y, 0.0)
		_eje(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		_boton(JOY_BUTTON_X, false)
		await _esperar(arbol, 2)
		if prueba.lineas_log < 3:
			fallos.append("%s: el registro apenas tiene %d líneas" % [via, prueba.lineas_log])
		# Volver con B / Círculo o con Esc: a Opciones > Mando.
		if via == "mando":
			_boton(JOY_BUTTON_B, true)
			await _esperar(arbol, 1)
			_boton(JOY_BUTTON_B, false)
		else:
			_tecla(KEY_ESCAPE, true)
			await _esperar(arbol, 1)
			_tecla(KEY_ESCAPE, false)
		await _esperar(arbol, 3)
		if _prueba(main) != null or _boton_probar(main) == null:
			fallos.append("%s: Atrás no vuelve a Opciones > Mando" % via)
		ControlHumano.mandos_simulados.clear()
	var lineas: PackedStringArray = _lineas(PruebaMando.ruta_log)
	if lineas.is_empty() or not lineas[0].begins_with("==="):
		fallos.append("el registro no tiene cabecera")
	elif not lineas[lineas.size() - 1].ends_with("cerrada"):
		fallos.append("el registro no marca el cierre")
	var con_eje: bool = false
	for linea: String in lineas:
		con_eje = con_eje or (linea.contains("L=(+0.000,+1.000)") and linea.contains("dir=(0, 1)"))
	if not con_eje:
		fallos.append("el registro no anota el stick abajo y la dirección del menú")
	_fin(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_registro_del_mando_rota_al_pasar_del_maximo(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var lleno: FileAccess = FileAccess.open(PruebaMando.ruta_log, FileAccess.WRITE)
	lleno.store_string("x".repeat(DatosControles.PRUEBA_MANDO_LOG_MAX))
	lleno.close()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	PruebaMando.abrir(main)
	await _esperar(arbol, 3)
	var fallos: PackedStringArray = []
	var rotado: String = CARPETA + "/mando.1.log"
	if not FileAccess.file_exists(rotado):
		fallos.append("no rota a mando.1.log")
	var tamano: int = FileAccess.get_file_as_bytes(PruebaMando.ruta_log).size()
	if tamano <= 0 or tamano >= DatosControles.PRUEBA_MANDO_LOG_MAX:
		fallos.append("tras rotar, mando.log mide %d bytes" % tamano)
	_fin(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)
