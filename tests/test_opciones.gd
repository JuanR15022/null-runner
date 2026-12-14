extends RefCounted

## Fase 6: remapeo (asignar, conflicto, restaurar, persistencia), ajustes ida y vuelta, borrar progreso con .bak,
## cambio de idioma en caliente y vibración desactivable.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const RUTA: String = "user://test_opciones.json"


func _preparar() -> Dictionary:
	var previo: Dictionary = {"valores": Ajustes.valores.duplicate(true), "ruta": Ajustes.ruta, "persistir": Ajustes.persistir}
	Ajustes.ruta = RUTA
	Ajustes.persistir = true
	for archivo: String in [RUTA, RUTA + ".bak", RUTA + ".tmp"]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(archivo)
	return previo


func _restaurar(previo: Dictionary) -> void:
	Ajustes.restaurar()
	Ajustes.valores.clear()
	Ajustes.valores.merge(previo["valores"])
	Ajustes.ruta = previo["ruta"]
	Ajustes.persistir = previo["persistir"]
	Ajustes.aplicar_teclas()
	Ajustes.aplicar()
	TranslationServer.set_locale("es")
	for archivo: String in [RUTA, RUTA + ".bak", RUTA + ".tmp"]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(archivo)


func _tecla(codigo: Key) -> InputEventKey:
	var tecla: InputEventKey = InputEventKey.new()
	tecla.physical_keycode = codigo
	return tecla


func test_remapeo_conflicto_restaurar_y_persistencia(_arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	var fallos: PackedStringArray = []
	var original_usar: String = Ajustes.serializar(Ajustes.asignacion(&"interactuar", DatosControles.TECLADO))
	var hecho: Dictionary = Ajustes.asignar(&"dash", _tecla(KEY_K))
	if not hecho["ok"] or hecho["conflicto"] != &"" or Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.TECLADO)) != "k:%d" % KEY_K:
		fallos.append("asignar")
	# K ya es del dash: sin intercambio no cambia nada; con intercambio el dash se queda con la tecla de usar.
	var negado: Dictionary = Ajustes.asignar(&"interactuar", _tecla(KEY_K), false)
	if negado["ok"] or negado["conflicto"] != &"dash":
		fallos.append("conflicto sin intercambio")
	var cambio: Dictionary = Ajustes.asignar(&"interactuar", _tecla(KEY_K))
	if not cambio["ok"] or cambio["conflicto"] != &"dash":
		fallos.append("conflicto detectado")
	if Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.TECLADO)) != original_usar:
		fallos.append("intercambio")
	if not Ajustes.sin_asignar().is_empty():
		fallos.append("acción sin tecla: %s" % str(Ajustes.sin_asignar()))
	# Mando: botón Y al dash; una tecla no vale para apuntar (solo mando).
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_Y
	if not Ajustes.asignar(&"dash", boton)["ok"] or Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.MANDO)) != "jb:%d" % JOY_BUTTON_Y:
		fallos.append("mando")
	if Ajustes.asignar(&"apuntar_arriba", _tecla(KEY_I))["ok"]:
		fallos.append("tecla en acción de mando")
	# Persistencia: lo guardado se aplica sobre las asignaciones de serie.
	var guardado: Dictionary = Guardado.leer(RUTA)["ajustes"]["teclas"]
	if not guardado.has("interactuar") or String(guardado["interactuar"].get("teclado", "")) != "k:%d" % KEY_K:
		fallos.append("persistencia en el archivo")
	var copia: Dictionary = Ajustes.valores["teclas"].duplicate(true)
	Ajustes.restaurar()
	if not Ajustes.por_defecto(&"interactuar", DatosControles.TECLADO) or not Ajustes.valores["teclas"].is_empty():
		fallos.append("restaurar")
	Ajustes.valores["teclas"] = copia
	Ajustes.aplicar_teclas()
	if Ajustes.serializar(Ajustes.asignacion(&"interactuar", DatosControles.TECLADO)) != "k:%d" % KEY_K:
		fallos.append("recargar")
	if Ajustes.serializar(Ajustes.deserializar("ja:5:1")) != "ja:5:1" or Ajustes.deserializar("x:1") != null:
		fallos.append("serializar")
	_restaurar(previo)
	return "" if fallos.is_empty() else ", ".join(fallos)


func test_ajustes_ida_y_vuelta(_arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	var cambios: Dictionary = {"vol_master": 0.35, "vol_musica": 0.5, "vol_sfx": 0.65, "modo_pantalla": "ventana", "resolucion": "1600x900",
		"vsync": false, "sacudida": 0.4, "destellos": false, "vibracion": false, "zona_muerta": 0.3, "sensibilidad": 1.5, "idioma": "en"}
	var fallos: PackedStringArray = []
	for clave: String in cambios:
		if Ajustes.cambiar(clave, cambios[clave]) != OK:
			fallos.append("guardar " + clave)
	var leidos: Dictionary = Guardado.leer(RUTA)["ajustes"]
	for clave: String in cambios:
		var valor: Variant = leidos.get(clave)
		var igual: bool = is_equal_approx(float(valor), float(cambios[clave])) if cambios[clave] is float else valor == cambios[clave]
		if not igual:
			fallos.append("%s: %s" % [clave, str(valor)])
	if not is_equal_approx(InputMap.action_get_deadzone(&"mover_izq"), 0.3):
		fallos.append("zona muerta aplicada")
	if not is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Musica")), 0.5):
		fallos.append("volumen aplicado")
	if TranslationServer.get_locale() != "en":
		fallos.append("idioma aplicado")
	if not leidos["pantalla_completa"] is bool or leidos["pantalla_completa"]:
		fallos.append("pantalla_completa sincronizada")
	_restaurar(previo)
	return "" if fallos.is_empty() else ", ".join(fallos)


func test_borrar_progreso_deja_bak(arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	var historia: Dictionary = Guardado.historia.duplicate(true)
	var meta: Dictionary = Juego.meta.duplicate(true)
	var datos: Dictionary = Guardado.nuevo()
	datos["meta"]["datos"] = 99
	datos["historia"]["intro_vista"] = true
	Guardado.escribir(datos, RUTA)
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	PanelOpciones.abrir(main, main._menu)
	var correcto: bool = _boton(main, "OPCIONES_BORRAR") != null
	_boton(main, "OPCIONES_BORRAR").pressed.emit()
	# Primera confirmación: el foco empieza en Cancelar.
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	correcto = correcto and foco is Button and (foco as Button).text == main.tr("CANCELAR")
	_boton(main, "BORRAR_SI").pressed.emit()
	correcto = correcto and FileAccess.file_exists(RUTA) and not FileAccess.file_exists(RUTA + ".bak")
	_boton(main, "BORRAR_DEFINITIVO").pressed.emit()
	var copia: Dictionary = Guardado.leer(RUTA + ".bak")
	var limpio: Dictionary = Guardado.leer(RUTA)
	correcto = correcto and int(copia["meta"]["datos"]) == 99 and copia["historia"]["intro_vista"]
	correcto = correcto and int(limpio["meta"]["datos"]) == 0 and not limpio["historia"]["intro_vista"]
	correcto = correcto and _boton(main, "VOLVER_MENU") != null
	main.free()
	Guardado.historia = historia
	Juego.meta = meta
	_restaurar(previo)
	return "" if correcto else "Borrar progreso con doble confirmación y copia .bak"


func test_idioma_en_caliente(arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	PanelOpciones.abrir(main, main._menu)
	_boton(main, "OPCIONES_IDIOMA").pressed.emit()
	var ingles: Button = null
	for hijo: Node in main._caja.get_children():
		if hijo is Button and hijo.has_meta(&"idioma") and String(hijo.get_meta(&"idioma")) == "en":
			ingles = hijo
	var correcto: bool = ingles != null
	ingles.pressed.emit()
	var titulo: Label = main._caja.get_child(0) as Label
	correcto = correcto and TranslationServer.get_locale() == "en" and titulo.text == "Language"
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	correcto = correcto and foco is Button and String(foco.get_meta(&"idioma", "")) == "en"
	main._menu()
	correcto = correcto and _texto_en_caja(main, "Options") and String(Ajustes.valores["idioma"]) == "en"
	main.free()
	_restaurar(previo)
	return "" if correcto else "El idioma debe cambiar al instante en los paneles y guardarse"


func test_captura_de_tecla_y_cancelar(arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	PanelOpciones.abrir(main, main._menu)
	PanelOpciones.controles(main, DatosControles.TECLADO)
	var fila_dash: Button = _fila_dash(main)
	var captura: PanelOpciones.Captura = PanelOpciones.capturar(main, &"dash", DatosControles.TECLADO, fila_dash)
	var sin_pulsar: bool = captura.filtrar(_tecla(KEY_J)) == null
	var tecla_j: InputEventKey = _tecla(KEY_J)
	tecla_j.pressed = true
	var correcto: bool = sin_pulsar and captura.filtrar(tecla_j) is InputEventKey
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_A
	boton.pressed = true
	correcto = correcto and captura.filtrar(boton) == null
	var pulsada: InputEventKey = _tecla(KEY_J)
	pulsada.pressed = true
	captura.terminar(captura.filtrar(pulsada))
	await arbol.process_frame
	correcto = correcto and Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.TECLADO)) == "k:%d" % KEY_J
	# Una captura cancelada (Esc o tiempo) no cambia nada. El panel se rehízo: la fila es otra.
	fila_dash = _fila_dash(main)
	var otra: PanelOpciones.Captura = PanelOpciones.capturar(main, &"dash", DatosControles.TECLADO, fila_dash)
	otra.terminar(null)
	await arbol.process_frame
	correcto = correcto and Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.TECLADO)) == "k:%d" % KEY_J
	correcto = correcto and _texto_en_caja(main, main.tr("REMAP_CANCELADO"))
	var mando_captura: PanelOpciones.Captura = PanelOpciones.capturar(main, &"dash", DatosControles.MANDO, _fila_dash(main))
	var eje: InputEventJoypadMotion = InputEventJoypadMotion.new()
	eje.axis = JOY_AXIS_TRIGGER_LEFT
	eje.axis_value = 0.9
	var limpio: InputEvent = mando_captura.filtrar(eje)
	correcto = correcto and limpio is InputEventJoypadMotion and is_equal_approx((limpio as InputEventJoypadMotion).axis_value, 1.0)
	mando_captura.terminar(null)
	await arbol.process_frame
	main.free()
	_restaurar(previo)
	return "" if correcto else "Captura de tecla, filtro por dispositivo y cancelación"


func test_vibracion_desactivable(_arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	var mando: bool = ControlHumano.mando_activo
	ControlHumano.mando_activo = true
	Ajustes.valores["vibracion"] = true
	var activa: bool = Efectos.vibrar(&"golpe")
	Ajustes.valores["vibracion"] = false
	var apagada: bool = Efectos.vibrar(&"golpe")
	ControlHumano.mando_activo = false
	Ajustes.valores["vibracion"] = true
	var con_teclado: bool = Efectos.vibrar(&"jefe")
	ControlHumano.mando_activo = mando
	_restaurar(previo)
	return "" if activa and not apagada and not con_teclado else "La vibración debe respetar el ajuste y el dispositivo"


func _fila_dash(main: PantallaPrincipal) -> Button:
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if nodo.get_meta(&"accion", &"") == &"dash":
			return nodo
	return null


func _boton(main: PantallaPrincipal, clave: String) -> Button:
	if not is_instance_valid(main._caja):
		return null
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if (nodo as Button).text == main.tr(clave):
			return nodo
	return null


func _texto_en_caja(main: PantallaPrincipal, texto: String) -> bool:
	for nodo: Node in main._caja.find_children("*", "", true, false):
		if (nodo is Button or nodo is Label) and nodo.text == texto:
			return true
	return false
