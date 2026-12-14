extends RefCounted


## Pruebas del sistema de mandos, DualSense, remapeo completo, vibración y barra LED (V2-2).

const RUTA_TMP: String = "user://test_mandos_v22.json"


func _limpiar_tmp() -> void:
	for sufijo: String in ["", ".tmp", ".bak", ".v1.bak", ".v2.bak"]:
		var ruta_f: String = RUTA_TMP + sufijo
		if FileAccess.file_exists(ruta_f):
			DirAccess.remove_absolute(ruta_f)


func _snapshot() -> Dictionary:
	return {
		"valores": Ajustes.valores.duplicate(true),
		"ruta": Ajustes.ruta,
		"persistir": Ajustes.persistir,
		"mando_activo": ControlHumano.mando_activo,
		"dispositivo": ControlHumano.dispositivo_mando,
		"tipo_mando": ControlHumano.tipo_mando,
		"tipo_actual": ControlHumano.tipo_actual,
	}


func _restaurar(previo: Dictionary) -> void:
	Ajustes.persistir = false
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.ruta = String(previo["ruta"])
	Ajustes.aplicar_teclas()
	Ajustes.aplicar(false)
	Ajustes.persistir = bool(previo["persistir"])
	ControlHumano.fijar_dispositivo(bool(previo["mando_activo"]), int(previo["dispositivo"]), StringName(previo["tipo_mando"]))
	SalidaMando.en_pausa = false
	SalidaMando.forzar_sin_headless = false
	SalidaMando.fn_vibrar = Callable()
	SalidaMando.fn_parar = Callable()
	SalidaMando.fn_tiene_luz = Callable()
	SalidaMando.fn_poner_luz = Callable()
	SalidaMando.reiniciar_contadores()
	_limpiar_tmp()


func _pulsar_boton(indice: JoyButton, presionado: bool, device: int = 0) -> InputEventJoypadButton:
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.device = device
	ev.button_index = indice
	ev.pressed = presionado
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	return ev


func _mover_eje(eje_idx: JoyAxis, valor: float, device: int = 0) -> InputEventJoypadMotion:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = eje_idx
	ev.axis_value = valor
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	return ev


func _soltar_todo_mando(ctrl: ControlHumano) -> void:
	for btn: JoyButton in [
		JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y,
		JOY_BUTTON_BACK, JOY_BUTTON_GUIDE, JOY_BUTTON_START,
		JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK,
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER,
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
		JOY_BUTTON_TOUCHPAD,
	]:
		var rel: InputEventJoypadButton = _pulsar_boton(btn, false)
		ctrl.recibir_evento(rel)
	for ax: JoyAxis in [
		JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y,
		JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y,
		JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT,
	]:
		var cero: InputEventJoypadMotion = _mover_eje(ax, 0.0)
		ctrl.recibir_evento(cero)


func test_tipo_mando_deteccion(_arbol: SceneTree) -> String:
	if TipoMando.de_info("DualSense Wireless Controller", {"vendor_id": 0x054C, "product_id": 0x0CE6}) != DatosControles.TIPO_PLAYSTATION:
		return "DualSense debe detectarse como playstation"
	if TipoMando.de_info("DualSense Edge Wireless Controller", {"vendor_id": "054c", "product_id": "0df2"}) != DatosControles.TIPO_PLAYSTATION:
		return "DualSense Edge (IDs hex en texto) debe detectarse como playstation"
	if TipoMando.de_info("Wireless Controller", {"vendor_id": 0x054C, "product_id": 0x09CC}) != DatosControles.TIPO_PLAYSTATION:
		return "DualShock 4 debe detectarse como playstation"
	if TipoMando.de_info("PS5 Controller", {}) != DatosControles.TIPO_PLAYSTATION:
		return "Nombre PS5 debe detectarse como playstation"
	if TipoMando.de_info("Xbox Series X Controller", {"vendor_id": 0x045E, "product_id": 0x0B12}) != DatosControles.TIPO_XBOX:
		return "Xbox debe detectarse como xbox"
	if TipoMando.de_info("Sony Controller via XInput", {"xinput_index": 0, "vendor_id": 0x054C}) != DatosControles.TIPO_XBOX:
		return "Dispositivo XInput debe tratarse como xbox"
	if TipoMando.de_info("Logitech Pad", {"vendor_id": 0x046D, "product_id": 0xC21D}) != DatosControles.TIPO_GENERICO:
		return "Mando desconocido debe ser generico"
	if TipoMando.familia_iconos(DatosControles.TIPO_PLAYSTATION, "auto") != DatosControles.TIPO_PLAYSTATION:
		return "Familia automatica para PS debe ser playstation"
	if TipoMando.familia_iconos(DatosControles.TIPO_GENERICO, "auto") != DatosControles.TIPO_XBOX:
		return "Familia automatica para generico debe caer a xbox"
	if TipoMando.familia_iconos(DatosControles.TIPO_XBOX, "playstation") != DatosControles.TIPO_PLAYSTATION:
		return "Preferencia playstation debe forzar iconos PS"
	if TipoMando.familia_iconos(DatosControles.TIPO_PLAYSTATION, "xbox") != DatosControles.TIPO_XBOX:
		return "Preferencia xbox debe forzar iconos Xbox"
	return ""


func test_entrada_simulada_botones_y_ejes(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.restaurar()
	Ajustes.valores["auto_apuntado"] = false
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	var ctrl: ControlHumano = ControlHumano.new()
	var err: String = ""

	# Stick izquierdo y derecho + gatillos R2/L2.
	ctrl.recibir_evento(_mover_eje(JOY_AXIS_LEFT_X, 1.0))
	ctrl.recibir_evento(_mover_eje(JOY_AXIS_RIGHT_Y, -1.0))
	ctrl.recibir_evento(_mover_eje(JOY_AXIS_TRIGGER_RIGHT, 0.85))
	ctrl.recibir_evento(_mover_eje(JOY_AXIS_TRIGGER_LEFT, 0.85))
	ctrl.leer(actor)
	if not ControlHumano.mando_activo:
		err = "El stick debe activar el modo mando"
	elif ctrl.movimiento.x <= 0.5:
		err = "Stick izquierdo no movió al personaje (x=%f)" % ctrl.movimiento.x
	elif ctrl.punteria.y >= -0.5:
		err = "Stick derecho no apuntó hacia arriba (y=%f)" % ctrl.punteria.y
	elif not ctrl.ataque_pulsado or not ctrl.ataque_nuevo:
		err = "Gatillo R2 no disparó ataque"
	elif not ctrl.habilidad_nueva:
		err = "Gatillo L2 no activó habilidad"
	_soltar_todo_mando(ctrl)
	await arbol.process_frame

	if err.is_empty():
		# D-pad derecha + D-pad arriba (usar_objeto) + R1 + L1 + Cruz (dash) + Cuadrado (interactuar).
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_DPAD_UP, true))
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_RIGHT_SHOULDER, true))
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_LEFT_SHOULDER, true))
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_A, true))
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_X, true))
		ctrl.leer(actor)
		if not ctrl.objeto_nuevo:
			err = "D-pad arriba no activó usar_objeto"
		elif ctrl.movimiento != Vector2.ZERO:
			# V2-pulido: en juego la cruceta no mueve (arriba = usar objeto); mueve el stick izquierdo.
			err = "D-pad arriba no debe mover al personaje (%s)" % str(ctrl.movimiento)
		elif ctrl.ataque_pulsado:
			# V2.2: L1/R1 cambian de arma (atacar y habilidad quedan en los gatillos R2/L2).
			err = "R1 no debe atacar"
		elif not ctrl.cambiar_arma_nuevo:
			err = "L1/R1 no cambiaron de arma"
		elif not ctrl.dash_nuevo:
			err = "Botón Cruz/A no activó dash"
		elif not ctrl.interaccion:
			err = "Botón Cuadrado/X no activó interactuar"
		_soltar_todo_mando(ctrl)
		await arbol.process_frame

	if err.is_empty():
		# Touchpad -> mapa, R3 -> minimapa, Opciones -> pausa, L3 -> alternar auto_apuntado.
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_TOUCHPAD, true))
		if not Input.is_action_pressed(&"mapa"):
			err = "Touchpad (botón 20) no activó mapa"
		_pulsar_boton(JOY_BUTTON_TOUCHPAD, false)
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_RIGHT_STICK, true))
		if not Input.is_action_pressed(&"minimapa"):
			err = "R3 no activó minimapa"
		_pulsar_boton(JOY_BUTTON_RIGHT_STICK, false)
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_START, true))
		if not Input.is_action_pressed(&"pausa"):
			err = "Botón Opciones/Start no activó pausa"
		_pulsar_boton(JOY_BUTTON_START, false)
		ctrl.recibir_evento(_pulsar_boton(JOY_BUTTON_LEFT_STICK, true))
		ctrl.leer(actor)
		if not bool(Ajustes.valores.get("auto_apuntado", false)):
			err = "L3 no alternó auto_apuntado"
		_soltar_todo_mando(ctrl)

	actor.queue_free()
	await arbol.process_frame
	_restaurar(previo)
	return err


func test_mapa_por_defecto_cada_boton_y_eje(_arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.restaurar()
	var fallos: PackedStringArray = []
	var botones: Array = [
		[JOY_BUTTON_A, &"dash"], [JOY_BUTTON_B, &"ui_cancel"], [JOY_BUTTON_X, &"interactuar"],
		[JOY_BUTTON_BACK, &"mapa"], [JOY_BUTTON_TOUCHPAD, &"mapa"], [JOY_BUTTON_START, &"pausa"],
		[JOY_BUTTON_LEFT_STICK, &"auto_apuntado"], [JOY_BUTTON_RIGHT_STICK, &"minimapa"],
		# V2.2: L1/R1 cambian de arma (atacar y habilidad, en R2/L2).
		[JOY_BUTTON_LEFT_SHOULDER, &"cambiar_arma"], [JOY_BUTTON_RIGHT_SHOULDER, &"cambiar_arma"],
		[JOY_BUTTON_LEFT_SHOULDER, &"ui_tab_izq"], [JOY_BUTTON_RIGHT_SHOULDER, &"ui_tab_der"],
		# V2-pulido: la cruceta navega los menús (ui_*) y arriba usa el objeto; no mueve en juego.
		[JOY_BUTTON_DPAD_UP, &"ui_up"], [JOY_BUTTON_DPAD_DOWN, &"ui_down"],
		[JOY_BUTTON_DPAD_LEFT, &"ui_left"], [JOY_BUTTON_DPAD_RIGHT, &"ui_right"],
		[JOY_BUTTON_DPAD_UP, &"usar_objeto"],
	]
	for boton: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		_pulsar_boton(boton, true)
		for accion: StringName in [&"mover_arriba", &"mover_abajo", &"mover_izq", &"mover_der"]:
			if Input.is_action_pressed(accion):
				fallos.append("la cruceta (botón %d) no debe activar %s" % [int(boton), String(accion)])
		_pulsar_boton(boton, false)
	for fila: Array in botones:
		_pulsar_boton(fila[0] as JoyButton, true)
		if not Input.is_action_pressed(fila[1] as StringName):
			fallos.append("botón %d no activa %s" % [int(fila[0]), String(fila[1])])
		_pulsar_boton(fila[0] as JoyButton, false)
		if Input.is_action_pressed(fila[1] as StringName):
			fallos.append("botón %d no suelta %s" % [int(fila[0]), String(fila[1])])
	var ejes: Array = [
		[JOY_AXIS_LEFT_X, 1.0, &"mover_der"], [JOY_AXIS_LEFT_X, -1.0, &"mover_izq"],
		[JOY_AXIS_LEFT_Y, 1.0, &"mover_abajo"], [JOY_AXIS_LEFT_Y, -1.0, &"mover_arriba"],
		[JOY_AXIS_RIGHT_X, 1.0, &"apuntar_der"], [JOY_AXIS_RIGHT_X, -1.0, &"apuntar_izq"],
		[JOY_AXIS_RIGHT_Y, 1.0, &"apuntar_abajo"], [JOY_AXIS_RIGHT_Y, -1.0, &"apuntar_arriba"],
		[JOY_AXIS_TRIGGER_RIGHT, 1.0, &"atacar"], [JOY_AXIS_TRIGGER_LEFT, 1.0, &"habilidad"],
	]
	for fila: Array in ejes:
		_mover_eje(fila[0] as JoyAxis, float(fila[1]))
		if not Input.is_action_pressed(fila[2] as StringName):
			fallos.append("eje %d (%.0f) no activa %s" % [int(fila[0]), float(fila[1]), String(fila[2])])
		_mover_eje(fila[0] as JoyAxis, 0.0)
		if Input.is_action_pressed(fila[2] as StringName):
			fallos.append("eje %d no suelta %s" % [int(fila[0]), String(fila[2])])
	_restaurar(previo)
	return "; ".join(fallos)


func test_iconos_reales_de_cada_boton_y_eje(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var tablas: Array[Dictionary] = [DatosControles.ICONOS_BOTON_PS, DatosControles.ICONOS_BOTON_XBOX,
		DatosControles.ICONOS_EJE_PS, DatosControles.ICONOS_EJE_XBOX]
	for tabla: Dictionary in tablas:
		for id_icono: Variant in tabla.values():
			if Arte.ui(StringName(String(id_icono))) == null:
				fallos.append("falta el icono de UI %s" % String(id_icono))
			if String(id_icono).begins_with("ps_") or String(id_icono).begins_with("xbox_"):
				if Arte.icono(StringName(String(id_icono)), 32, "mandos") == null:
					fallos.append("falta el icono 32 de %s" % String(id_icono))
	return "; ".join(fallos)


func test_gatillo_histeresis_y_zonas_muertas(_arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	if ControlHumano.zona_muerta_radial(Vector2(0.15, 0.15), 0.25) != Vector2.ZERO:
		_restaurar(previo)
		return "Zona muerta radial debe devolver Vector2.ZERO dentro del radio"
	var fuera: Vector2 = ControlHumano.zona_muerta_radial(Vector2(0.6, 0.0), 0.25)
	if not is_equal_approx(fuera.x, (0.6 - 0.25) / 0.75):
		_restaurar(previo)
		return "Reescalado de zona muerta radial incorrecto: %f" % fuera.x
	if ControlHumano.evaluar_gatillo(0.30, false, 0.35):
		_restaurar(previo)
		return "Gatillo no debe disparar por debajo del umbral"
	if not ControlHumano.evaluar_gatillo(0.40, false, 0.35):
		_restaurar(previo)
		return "Gatillo debe disparar al superar el umbral"
	if not ControlHumano.evaluar_gatillo(0.30, true, 0.35):
		_restaurar(previo)
		return "La histéresis debe mantener activo el gatillo justo bajo el umbral"
	if ControlHumano.evaluar_gatillo(0.15, true, 0.35):
		_restaurar(previo)
		return "El gatillo debe soltarse al bajar de umbral - histeresis"

	Ajustes.valores["zona_muerta"] = 0.15
	Ajustes.valores["zona_muerta_der"] = 0.45
	Ajustes.aplicar(false)
	var dz_izq: float = InputMap.action_get_deadzone(&"mover_izq")
	var dz_der: float = InputMap.action_get_deadzone(&"apuntar_izq")
	if not is_equal_approx(dz_izq, 0.15) or not is_equal_approx(dz_der, 0.45):
		_restaurar(previo)
		return "Las zonas muertas izq/der no se aplicaron por separado (%f / %f)" % [dz_izq, dz_der]
	_restaurar(previo)
	return ""


func test_remapeo_mando_e_intercambio(_arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	_limpiar_tmp()
	Ajustes.ruta = RUTA_TMP
	Ajustes.persistir = true
	Ajustes.restaurar()

	if not Ajustes.sin_asignar().is_empty():
		_restaurar(previo)
		return "Hay acciones sin asignar de serie: %s" % str(Ajustes.sin_asignar())
	for accion: StringName in Ajustes.reasignables():
		if Ajustes.asignacion(accion, DatosControles.MANDO) == null:
			_restaurar(previo)
			return "La acción %s no tiene asignación de mando" % String(accion)

	# GUIDE no es remapeable.
	var ev_guide: InputEventJoypadButton = InputEventJoypadButton.new()
	ev_guide.button_index = JOY_BUTTON_GUIDE
	if bool(Ajustes.asignar(&"dash", ev_guide)["ok"]):
		_restaurar(previo)
		return "JOY_BUTTON_GUIDE no debe poder reasignarse"

	# Conflicto al asignar BACK (mapa) a dash -> intercambia ambas sin afectar teclado.
	var teclado_dash_antes: String = Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.TECLADO))
	var ev_mapa: InputEventJoypadButton = InputEventJoypadButton.new()
	ev_mapa.button_index = JOY_BUTTON_BACK
	var res: Dictionary = Ajustes.asignar(&"dash", ev_mapa, true)
	if not bool(res["ok"]) or res["conflicto"] != &"mapa":
		_restaurar(previo)
		return "Conflicto dash/mapa inesperado: %s" % str(res)
	if Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.MANDO)) != "jb:%d" % JOY_BUTTON_BACK:
		_restaurar(previo)
		return "dash no tomó el botón nuevo de mando"
	if Ajustes.serializar(Ajustes.asignacion(&"mapa", DatosControles.MANDO)) != "jb:%d" % JOY_BUTTON_A:
		_restaurar(previo)
		return "mapa no recibió el botón previo de dash"
	if Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.TECLADO)) != teclado_dash_antes:
		_restaurar(previo)
		return "Remapear el mando modificó el teclado"

	# Persiste tras recarga desde Guardado.
	var datos: Dictionary = Guardado.leer(RUTA_TMP)
	Ajustes.valores = (datos["ajustes"] as Dictionary).duplicate(true)
	Ajustes.aplicar_teclas()
	if Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.MANDO)) != "jb:%d" % JOY_BUTTON_BACK:
		_restaurar(previo)
		return "El remapeo de mando no persistió en Guardado"
	Ajustes.restaurar()
	if Ajustes.serializar(Ajustes.asignacion(&"dash", DatosControles.MANDO)) != "jb:%d" % JOY_BUTTON_A:
		_restaurar(previo)
		return "restaurar() no devolvió dash al botón original"
	_restaurar(previo)
	return ""


func test_iconos_y_cambio_dinamico_ui(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	for fam: StringName in [DatosControles.TIPO_TECLADO, DatosControles.TIPO_PLAYSTATION, DatosControles.TIPO_XBOX]:
		for accion: StringName in Ajustes.reasignables():
			var info: Dictionary = Controles.icono_de(accion, fam, 16)
			var txt: String = Controles.texto_de(accion, fam)
			if txt.is_empty():
				_restaurar(previo)
				return "texto_de vacío para %s (%s)" % [String(accion), String(fam)]
			if info["textura"] == null and String(info["letra"]).is_empty():
				_restaurar(previo)
				return "icono_de devolvió vacío para %s (%s)" % [String(accion), String(fam)]

	# Señal dispositivo_cambiado y actualización en vivo de Dialogo.
	var cambios: Array[StringName] = []
	var cb: Callable = func(tipo: StringName) -> void: cambios.append(tipo)
	Eventos.dispositivo_cambiado.connect(cb)
	ControlHumano.fijar_dispositivo(false, 0, DatosControles.TIPO_TECLADO)
	var dlg: Dialogo = Dialogo.new()
	arbol.root.add_child(dlg)
	await arbol.process_frame
	var txt_tec: String = dlg._indicador.text
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_PLAYSTATION)
	await arbol.process_frame
	var txt_ps: String = dlg._indicador.text
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_XBOX)
	await arbol.process_frame
	var txt_xbox: String = dlg._indicador.text
	dlg.queue_free()
	await arbol.process_frame
	if Eventos.dispositivo_cambiado.is_connected(cb):
		Eventos.dispositivo_cambiado.disconnect(cb)

	if not (DatosControles.TIPO_PLAYSTATION in cambios and DatosControles.TIPO_XBOX in cambios):
		_restaurar(previo)
		return "No se emitió dispositivo_cambiado al alternar entre teclado/PS/Xbox (%s)" % str(cambios)
	if txt_tec == txt_ps or txt_ps == txt_xbox:
		_restaurar(previo)
		return "El indicador del diálogo no cambió entre dispositivos (%s / %s / %s)" % [txt_tec, txt_ps, txt_xbox]

	# Menú de controles de mando navegable y con scroll.
	var escena: PackedScene = load("res://src/main.tscn") as PackedScene
	var pantalla: PantallaPrincipal = escena.instantiate() as PantallaPrincipal
	pantalla.persistir = false
	arbol.root.add_child(pantalla)
	await arbol.process_frame
	PanelOpciones.abrir(pantalla, pantalla._menu)
	PanelOpciones.controles(pantalla, DatosControles.MANDO)
	await arbol.process_frame
	await arbol.process_frame
	var foco: Control = pantalla.get_viewport().gui_get_focus_owner()
	var con_foco: bool = foco != null and pantalla._caja.is_ancestor_of(foco)
	var listas: int = pantalla._caja.find_children("*", "OptionButton", true, false).size()
	pantalla.free()
	arbol.paused = false
	_restaurar(previo)
	if not con_foco:
		return "PanelOpciones.controles(MANDO) no asignó foco dentro del panel"
	if listas < 1:
		return "PanelOpciones.controles(MANDO) no tiene la lista de iconos del mando"
	return ""


func test_salida_mando_vibracion_y_luz(_arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	SalidaMando.reiniciar_contadores()
	SalidaMando.forzar_sin_headless = true
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_PLAYSTATION)

	var vib_log: Array[Dictionary] = []
	var luz_log: Array[Color] = []
	SalidaMando.fn_vibrar = func(dev: int, debil: float, fuerte: float, dur: float) -> void:
		vib_log.append({"dev": dev, "debil": debil, "fuerte": fuerte, "dur": dur})
	SalidaMando.fn_parar = func() -> void: pass
	SalidaMando.fn_tiene_luz = func(dev: int) -> bool: return dev == 0
	SalidaMando.fn_poner_luz = func(_dev: int, col: Color) -> void: luz_log.append(col)

	Ajustes.valores["vibracion"] = true
	Ajustes.valores["vibracion_fuerza"] = 0.5
	SalidaMando.vibrar(&"golpe", 1.0)
	if vib_log.size() != 1 or not is_equal_approx(float(vib_log[0]["fuerte"]), 0.55 * 0.5):
		_restaurar(previo)
		return "La fuerza de vibración no escaló por 0.5"

	# Explosión lejana vs cercana y corte por radio máximo.
	SalidaMando.vibrar_explosion(Vector2(0, 0), Vector2(40, 0))
	SalidaMando.vibrar_explosion(Vector2(0, 0), Vector2(180, 0))
	SalidaMando.vibrar_explosion(Vector2(0, 0), Vector2(400, 0))
	if vib_log.size() != 3 or float(vib_log[1]["fuerte"]) <= float(vib_log[2]["fuerte"]):
		_restaurar(previo)
		return "La vibración por explosión no atenuó correctamente con la distancia"

	# Pausa detiene vibración y bloquea nuevas vibraciones.
	SalidaMando.fijar_pausa(true)
	SalidaMando.vibrar(&"golpe", 1.0)
	if SalidaMando.llamadas_parar < 1 or vib_log.size() != 3:
		_restaurar(previo)
		return "La pausa debe detener y silenciar la vibración"
	SalidaMando.fijar_pausa(false)

	# Desactivada no vibra.
	Ajustes.valores["vibracion"] = false
	if SalidaMando.vibrar(&"golpe", 1.0):
		_restaurar(previo)
		return "Con vibracion=false no debe vibrar"

	# Barra de luz: aplica color y se apaga al desactivar luz_mando, y en headless real no falla.
	Ajustes.valores["luz_mando"] = true
	SalidaMando.aplicar_luz(DatosControles.LUZ_CLASE[&"rompehielos"])
	Ajustes.valores["luz_mando"] = false
	SalidaMando.aplicar_luz(DatosControles.LUZ_CLASE[&"rompehielos"])
	if luz_log.size() != 2 or not luz_log[1].is_equal_approx(DatosControles.LUZ_APAGADA):
		_restaurar(previo)
		return "SalidaMando.aplicar_luz no actualizó o apagó la barra correctamente"
	Ajustes.valores["luz_mando"] = true
	var c_jefe: Color = SalidaMando.color_objetivo(false, &"rompehielos", 1.0, 0.0, &"cerbero")
	if not c_jefe.is_equal_approx(DatosControles.LUZ_JEFE[&"cerbero"]):
		_restaurar(previo)
		return "color_objetivo durante jefe incorrecto"
	Ajustes.valores["luz_mando"] = true
	SalidaMando.forzar_sin_headless = false
	SalidaMando.fn_tiene_luz = Callable()
	SalidaMando.fn_poner_luz = Callable()
	# Sin mock en headless debe devolver false sin errores.
	if SalidaMando.aplicar_luz(DatosControles.LUZ_MENU):
		_restaurar(previo)
		return "En headless sin mocks aplicar_luz debe hacer no-op (false)"

	_restaurar(previo)
	return ""


## V2-pulido: la cruceta ya no mueve en juego (cruceta arriba estaba a la vez en mover_arriba y usar_objeto). Con
## eventos simulados: cada dirección de la cruceta deja el movimiento a cero y sigue navegando los menús; el stick
## izquierdo y el teclado siguen moviendo; la cruceta arriba usa el objeto.
func test_cruceta_no_mueve_en_juego(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.restaurar()
	Ajustes.valores["auto_apuntado"] = false
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	var ctrl: ControlHumano = ControlHumano.new()
	var fallos: PackedStringArray = []
	var menus: Dictionary = {JOY_BUTTON_DPAD_UP: &"ui_up", JOY_BUTTON_DPAD_DOWN: &"ui_down", JOY_BUTTON_DPAD_LEFT: &"ui_left",
		JOY_BUTTON_DPAD_RIGHT: &"ui_right"}
	for boton: int in menus:
		ctrl.recibir_evento(_pulsar_boton(boton as JoyButton, true))
		ctrl.leer(actor)
		if ctrl.movimiento != Vector2.ZERO:
			fallos.append("la cruceta %d mueve (%s)" % [boton, str(ctrl.movimiento)])
		if not Input.is_action_pressed(menus[boton] as StringName):
			fallos.append("la cruceta %d no navega (%s)" % [boton, String(menus[boton])])
		if (boton == JOY_BUTTON_DPAD_UP) != ctrl.objeto_nuevo:
			fallos.append("la cruceta %d: usar objeto = %s" % [boton, ctrl.objeto_nuevo])
		ctrl.recibir_evento(_pulsar_boton(boton as JoyButton, false))
		# «Recién pulsado» dura el fotograma: se deja pasar uno entre botones.
		await arbol.process_frame
	ctrl.recibir_evento(_mover_eje(JOY_AXIS_LEFT_Y, -1.0))
	ctrl.leer(actor)
	if ctrl.movimiento.y >= -0.5:
		fallos.append("el stick izquierdo ya no mueve hacia arriba")
	_soltar_todo_mando(ctrl)
	var tecla: InputEventKey = InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	Input.parse_input_event(tecla)
	Input.flush_buffered_events()
	ctrl.recibir_evento(tecla)
	ctrl.leer(actor)
	if ctrl.movimiento.y >= -0.5:
		fallos.append("W ya no mueve hacia arriba")
	var soltar: InputEventKey = tecla.duplicate() as InputEventKey
	soltar.pressed = false
	Input.parse_input_event(soltar)
	Input.flush_buffered_events()
	actor.queue_free()
	await arbol.process_frame
	_restaurar(previo)
	return "; ".join(fallos)
