extends RefCounted

## V2.2 (listo para Steam): controles. Todas las acciones de juego del proyecto (teclado, ratón y mando, también los
## sticks) se pueden reasignar y «restaurar» las devuelve todas; inversión de ejes y sensibilidad del stick derecho;
## ataque fijo; la vibración conserva la casilla antigua y su intensidad 0-100 %; Opciones ofrece los ajustes nuevos.


func _snapshot() -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "mando_activo": ControlHumano.mando_activo,
		"dispositivo": ControlHumano.dispositivo_mando, "tipo_mando": ControlHumano.tipo_mando}


func _restaurar(previo: Dictionary) -> void:
	_soltar()
	Ajustes.persistir = false
	Ajustes.restaurar()
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.aplicar_teclas()
	Ajustes.aplicar(false)
	Ajustes.persistir = bool(previo["persistir"])
	ControlHumano.fijar_dispositivo(bool(previo["mando_activo"]), int(previo["dispositivo"]), StringName(previo["tipo_mando"]))
	ControlHumano.valores_eje.clear()


func _eje(ctrl: ControlHumano, eje: JoyAxis, valor: float) -> void:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = eje
	ev.axis_value = valor
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	if ctrl != null:
		ctrl.recibir_evento(ev)
	else:
		ControlHumano.detectar(ev)


func _soltar() -> void:
	for eje: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		_eje(null, eje, 0.0)


## Acciones de juego de project.godot (las ui_* son de los menús de Godot y no se reasignan).
func _acciones_de_juego() -> Array[StringName]:
	var lista: Array[StringName] = []
	for propiedad: Dictionary in ProjectSettings.get_property_list():
		var nombre: String = String(propiedad["name"])
		if nombre.begins_with("input/") and not nombre.begins_with("input/ui_"):
			lista.append(StringName(nombre.trim_prefix("input/")))
	return lista


func test_todas_las_acciones_se_reasignan_y_restauran(_arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	var reasignables: Array[StringName] = Ajustes.reasignables()
	for accion: StringName in _acciones_de_juego():
		if not accion in reasignables:
			fallos.append("%s no se puede reasignar" % accion)
		elif not DatosControles.NOMBRES.has(accion):
			fallos.append("%s sin nombre en Opciones" % accion)
	# Una asignación nueva por acción y dispositivo (teclas libres F1.., botones y ejes): todo cambia y «restaurar» lo deshace.
	var tecla: int = KEY_F1
	for accion: StringName in DatosControles.ACCIONES:
		var nueva: InputEventKey = InputEventKey.new()
		nueva.physical_keycode = tecla as Key
		tecla += 1
		if not Ajustes.asignar(accion, nueva)["ok"]:
			fallos.append("teclado %s" % accion)
	var raton: InputEventMouseButton = InputEventMouseButton.new()
	raton.button_index = MOUSE_BUTTON_XBUTTON1
	if not Ajustes.asignar(&"dash", raton)["ok"]:
		fallos.append("botón del ratón")
	# Sticks: mover con el stick derecho y apuntar con el izquierdo (cambio completo de sticks).
	var cambios: Dictionary = {&"mover_izq": [JOY_AXIS_RIGHT_X, -1.0], &"apuntar_izq": [JOY_AXIS_LEFT_X, -1.0]}
	for accion: StringName in cambios:
		var eje: InputEventJoypadMotion = InputEventJoypadMotion.new()
		eje.axis = cambios[accion][0]
		eje.axis_value = cambios[accion][1]
		if not Ajustes.asignar(accion, eje)["ok"]:
			fallos.append("stick %s" % accion)
	if not Ajustes.sin_asignar().is_empty():
		fallos.append("acciones sin asignar: %s" % str(Ajustes.sin_asignar()))
	if Ajustes.teclas_actuales().size() < DatosControles.ACCIONES.size():
		fallos.append("no se guardaron las asignaciones")
	Ajustes.restaurar()
	for accion: StringName in Ajustes.reasignables():
		for disp: StringName in [DatosControles.TECLADO, DatosControles.MANDO]:
			if not Ajustes.por_defecto(accion, disp):
				fallos.append("restaurar no devolvió %s (%s)" % [accion, disp])
	if not Ajustes.teclas_actuales().is_empty():
		fallos.append("quedan asignaciones tras restaurar")
	_restaurar(previo)
	return "; ".join(fallos)


func test_invertir_y_sensibilidad_del_stick_derecho(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	Ajustes.valores["zona_muerta_der"] = 0.25
	Ajustes.aplicar(false)
	var fallos: PackedStringArray = []
	# Función pura: de serie no cambia nada.
	var stick: Vector2 = Vector2(0.3, -0.6)
	if ControlHumano.ajustar_apuntado(stick, {}) != stick or ControlHumano.ajustar_apuntado(stick, Guardado.nuevo()["ajustes"]) != stick:
		fallos.append("de serie cambia el stick")
	if ControlHumano.ajustar_apuntado(stick, {"invertir_y": true}) != Vector2(0.3, 0.6) or ControlHumano.ajustar_apuntado(stick, {"invertir_x": true}) != Vector2(-0.3, -0.6):
		fallos.append("inversión")
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	var ctrl: ControlHumano = ControlHumano.new()
	Ajustes.valores["invertir_y"] = true
	_eje(ctrl, JOY_AXIS_RIGHT_X, 0.0)
	_eje(ctrl, JOY_AXIS_RIGHT_Y, -0.9)
	ctrl.leer(actor)
	if not ctrl.apuntando_stick or ctrl.punteria.distance_to(Vector2.DOWN) > 0.05:
		fallos.append("invertir Y en juego: %s" % str(ctrl.punteria))
	Ajustes.valores["invertir_y"] = false
	# Sensibilidad: con la zona muerta en 0.25, inclinar 0.2 no apunta a 1.0 pero sí a 2.0.
	_eje(ctrl, JOY_AXIS_RIGHT_Y, 0.0)
	_eje(ctrl, JOY_AXIS_RIGHT_X, 0.2)
	ctrl.leer(actor)
	var a_uno: bool = ctrl.apuntando_stick
	Ajustes.valores["sensibilidad_apuntado"] = 2.0
	ctrl.leer(actor)
	if a_uno or not ctrl.apuntando_stick or ctrl.punteria.distance_to(Vector2.RIGHT) > 0.05:
		fallos.append("sensibilidad (1.0: %s, 2.0: %s)" % [a_uno, ctrl.apuntando_stick])
	actor.free()
	_restaurar(previo)
	return "; ".join(fallos)


func test_ataque_fijo(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	var ctrl: ControlHumano = ControlHumano.new()
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_XBOX)
	Ajustes.valores["ataque_alternar"] = true
	# Gatillo derecho (atacar de serie): pulsar y soltar deja el ataque puesto; otra pulsación lo quita. Entre lectura y
	# lectura pasa un fotograma (como en el juego: «recién pulsado» dura uno).
	var pasos: Array = [[1.0, true, "no se pone"], [0.0, true, "no queda puesto"], [1.0, false, "no se quita"], [0.0, false, "vuelve a ponerse"]]
	for paso: Array in pasos:
		_eje(ctrl, JOY_AXIS_TRIGGER_RIGHT, float(paso[0]))
		ctrl.leer(actor)
		if ctrl.ataque_pulsado != bool(paso[1]):
			fallos.append(String(paso[2]))
		await arbol.process_frame
	# Sin el ajuste, como siempre: soltar es dejar de atacar.
	Ajustes.valores["ataque_alternar"] = false
	_eje(ctrl, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	ctrl.leer(actor)
	var pulsado: bool = ctrl.ataque_pulsado
	await arbol.process_frame
	_eje(ctrl, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	ctrl.leer(actor)
	if not pulsado or ctrl.ataque_pulsado:
		fallos.append("de serie cambió")
	actor.free()
	_restaurar(previo)
	return "; ".join(fallos)


func test_vibracion_compatible_y_opciones_nuevas(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var serie: Dictionary = Guardado.nuevo()["ajustes"]
	# La casilla de siempre sigue y la intensidad es 0-100 %.
	if not serie.get("vibracion") is bool or not is_equal_approx(float(serie.get("vibracion_fuerza", -1.0)), 1.0):
		fallos.append("vibración de serie")
	var codigo: String = FileAccess.get_file_as_string("res://src/ui/opciones.gd")
	for clave: String in ["\"sensibilidad_apuntado\"", "\"invertir_x\"", "\"invertir_y\"", "\"ataque_alternar\"", "\"vibracion_fuerza\"", "REMAP_RESTAURAR"]:
		if not codigo.contains(clave):
			fallos.append("Opciones sin %s" % clave)
	# La sección del mando tiene los controles nuevos (casillas de inversión).
	var main: PantallaPrincipal = (load("res://src/main.tscn") as PackedScene).instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	PanelOpciones.controles(main, DatosControles.MANDO)
	await arbol.process_frame
	var textos: PackedStringArray = []
	for nodo: Node in main._caja.find_children("*", "Label", true, false):
		textos.append((nodo as Label).text)
	for clave: String in ["OPCION_INVERTIR_X", "OPCION_INVERTIR_Y", "OPCION_SENSIBILIDAD_APUNTADO", "OPCION_VIBRACION_FUERZA"]:
		if not main.tr(clave) in textos:
			fallos.append("mando sin %s" % clave)
	main.free()
	arbol.paused = false
	return "; ".join(fallos)
