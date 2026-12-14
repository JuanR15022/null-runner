extends RefCounted

## V2.5 · bloque 7 (mando y teclado en los menús). Hipótesis del «subir y bajar con el joystick falla» comprobadas una a
## una con eventos simulados por el camino completo (Input.parse_input_event -> PantallaPrincipal._input -> filtrar ->
## NavegadorStick.avanzar): tiempo real con Engine.time_scale distinto de 1, rampa de stick realista con ruido, deriva y
## rebote al soltar, diagonal, mando desconectado con el stick inclinado y reconectado con otro índice, cruceta y flechas
## con la misma repetición que el stick, un segundo mando «fantasma» con la cruceta pulsada, foco perdido (red de
## seguridad), zona muerta al máximo y la pulsación que cierra un menú sin que el jugador ataque o haga dash (B-048f).

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _snapshot() -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "mando_activo": ControlHumano.mando_activo,
		"dispositivo": ControlHumano.dispositivo_mando, "tipo_mando": ControlHumano.tipo_mando, "escala": Engine.time_scale}


func _restaurar(previo: Dictionary, main: PantallaPrincipal, arbol: SceneTree) -> void:
	Engine.time_scale = float(previo["escala"])
	_soltar()
	if is_instance_valid(main):
		main.free()
	arbol.paused = false
	Ajustes.persistir = false
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.aplicar_teclas()
	Ajustes.aplicar(false)
	Ajustes.persistir = bool(previo["persistir"])
	ControlHumano.fijar_dispositivo(bool(previo["mando_activo"]), int(previo["dispositivo"]), StringName(previo["tipo_mando"]))
	ControlHumano.valores_eje.clear()
	ControlHumano.mandos_simulados.clear()


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _eje(eje: JoyAxis, valor: float, dispositivo: int = 0) -> void:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = dispositivo
	ev.axis = eje
	ev.axis_value = valor
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _boton(boton: JoyButton, pulsado: bool, dispositivo: int = 0) -> void:
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.device = dispositivo
	ev.button_index = boton
	ev.pressed = pulsado
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tecla(tecla: Key, pulsada: bool, eco: bool = false) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = tecla
	ev.keycode = tecla
	ev.pressed = pulsada
	ev.echo = eco
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## Stick como uno real: (x, y) por fotograma.
func _trayecto(arbol: SceneTree, puntos: Array[Vector2], dispositivo: int = 0) -> void:
	for punto: Vector2 in puntos:
		_eje(JOY_AXIS_LEFT_X, punto.x, dispositivo)
		_eje(JOY_AXIS_LEFT_Y, punto.y, dispositivo)
		await arbol.process_frame


## Empujón realista hacia abajo (o arriba con signo -1): rampa 0,1 -> 0,3 -> 0,7 -> 1,0 con ruido ±0,05 y deriva en X.
func _rampa(signo: float) -> Array[Vector2]:
	return [Vector2(0.03, 0.1 * signo), Vector2(-0.05, 0.3 * signo), Vector2(0.06, 0.7 * signo), Vector2(0.02, 0.97 * signo),
		Vector2(-0.04, 1.0 * signo)]


## Soltar con rebote: el stick vuelve al centro y cruza al signo contrario antes de pararse.
func _suelta_con_rebote(signo: float) -> Array[Vector2]:
	return [Vector2(0.02, 0.6 * signo), Vector2(-0.03, 0.2 * signo), Vector2(0.04, -0.58 * signo), Vector2(-0.02, -0.25 * signo),
		Vector2(0.01, 0.04 * signo), Vector2(0.0, 0.0)]


func _soltar() -> void:
	for eje: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		_eje(eje, 0.0)
	for boton: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A]:
		_boton(boton, false)
	for tecla: Key in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		_tecla(tecla, false)


func _foco(main: Node) -> Control:
	return main.get_viewport().gui_get_focus_owner()


func _indice(main: PantallaPrincipal) -> int:
	return main._caja.get_children().find(_foco(main))


# --- 1. Tiempo real (Engine.time_scale) ---

func test_repeticion_en_tiempo_real_con_camara_lenta(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var nav: NavegadorStick = main.navegador_stick
	# Hit-stop (0,05), cámara lenta o la velocidad de juego de Accesibilidad: el menú debe repetir igual.
	for escala: float in [0.05, 0.5]:
		Engine.time_scale = escala
		main._caja.get_child(1).grab_focus()
		await _esperar(arbol, 1)
		var antes: int = nav.movimientos
		await _trayecto(arbol, _rampa(1.0))
		# 1 s real a 60 fps fijos: primer paso + repeticiones tras el retardo.
		for _vez: int in range(60):
			_eje(JOY_AXIS_LEFT_Y, 1.0)
			await arbol.process_frame
		var pasos: int = nav.movimientos - antes
		if pasos < 4:
			fallos.append("time_scale %.2f: %d pasos en 1 s" % [escala, pasos])
		_eje(JOY_AXIS_LEFT_Y, 0.0)
		await _esperar(arbol, 3)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 2. Stick realista: rampa, mantener, rebote, diagonal ---

func test_empujon_realista_es_un_paso_y_el_rebote_no_vuelve(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var nav: NavegadorStick = main.navegador_stick
	main._caja.get_child(1).grab_focus()
	await _esperar(arbol, 1)
	for signo: float in [1.0, -1.0]:
		var inicio: int = _indice(main)
		var antes: int = nav.movimientos
		await _trayecto(arbol, _rampa(signo))
		await _trayecto(arbol, _suelta_con_rebote(signo))
		await _esperar(arbol, 4)
		if nav.movimientos - antes != 1:
			fallos.append("signo %d: %d pasos (debe ser 1)" % [int(signo), nav.movimientos - antes])
		if _indice(main) != inicio + int(signo):
			fallos.append("signo %d: foco en %d, esperado %d" % [int(signo), _indice(main), inicio + int(signo)])
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_mantener_repite_con_los_tiempos_de_datos(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var teclado: TecladoPantalla = TecladoPantalla.new()
	main._interfaz.add_child(teclado)
	await _esperar(arbol)
	teclado.foco_inicial()
	await _esperar(arbol, 1)
	var nav: NavegadorStick = main.navegador_stick
	var antes: int = nav.movimientos
	var ruido: Array[float] = [0.03, -0.04, 0.05, -0.02]
	await _trayecto(arbol, [Vector2(0.1, 0.02), Vector2(0.3, -0.03), Vector2(0.7, 0.05), Vector2(1.0, -0.01)])
	var fotogramas: int = 60
	for vez: int in range(fotogramas):
		_eje(JOY_AXIS_LEFT_X, 0.97 + ruido[vez % 4] * 0.5)
		_eje(JOY_AXIS_LEFT_Y, ruido[(vez + 1) % 4])
		await arbol.process_frame
	var segundos: float = float(fotogramas) / 60.0
	var esperado: int = 1 + int(floor((segundos - DatosControles.NAV_STICK_RETARDO) / DatosControles.NAV_STICK_REPETICION)) + 1
	var pasos: int = nav.movimientos - antes
	_restaurar(previo, main, arbol)
	if absi(pasos - esperado) > 1:
		return "mantener 1 s: %d pasos, esperados ~%d" % [pasos, esperado]
	return ""


func test_diagonal_en_lista_vertical(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	main._caja.get_child(1).grab_focus()
	await _esperar(arbol, 1)
	var inicio: int = _indice(main)
	# Arriba con algo de X: ningún eje llega solo al umbral (0,5) pero el stick está claramente inclinado (0,58).
	await _trayecto(arbol, [Vector2(0.1, -0.15), Vector2(0.2, -0.3), Vector2(0.3, -0.45), Vector2(0.32, -0.48)])
	await _esperar(arbol, 2)
	if _indice(main) != inicio - 1:
		fallos.append("arriba en diagonal no sube (foco %d -> %d)" % [inicio, _indice(main)])
	await _trayecto(arbol, [Vector2(0.0, 0.0)])
	await _esperar(arbol, 2)
	# Deslizador con foco: abajo con algo de X baja de fila y no cambia el valor.
	PanelOpciones.abrir(main, main._menu)
	PanelOpciones.sonido(main)
	await _esperar(arbol)
	var barras: Array[Node] = main._panel.find_children("*", "HSlider", true, false)
	if barras.size() < 2:
		_restaurar(previo, main, arbol)
		return "Sonido sin deslizadores"
	var barra: HSlider = barras[0]
	barra.grab_focus()
	await _esperar(arbol, 1)
	var valor: float = barra.value
	await _trayecto(arbol, [Vector2(0.15, 0.2), Vector2(0.35, 0.45), Vector2(0.45, 0.6), Vector2(0.5, 0.75)])
	await _esperar(arbol, 2)
	if not is_equal_approx(barra.value, valor):
		fallos.append("la diagonal cambió el deslizador")
	if _foco(main) == barra:
		fallos.append("la diagonal hacia abajo no bajó")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 3. Dispositivo: desconexión con el stick inclinado y reconexión con otro índice ---

func test_desconectar_con_stick_inclinado_no_navega_solo(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var nav: NavegadorStick = main.navegador_stick
	main._caja.get_child(0).grab_focus()
	await _esperar(arbol, 1)
	await _trayecto(arbol, _rampa(1.0))
	if ControlHumano.dispositivo_mando != 0:
		fallos.append("el mando 0 no quedó registrado")
	# Se desconecta con el stick abajo: nadie manda el 0 final.
	Input.joy_connection_changed.emit(0, false)
	await _esperar(arbol, 2)
	var tras: int = nav.movimientos
	await _esperar(arbol, 60)
	if nav.movimientos != tras:
		fallos.append("sigue navegando solo tras desconectar (%d pasos)" % (nav.movimientos - tras))
	if ControlHumano.stick_inclinado():
		fallos.append("ControlHumano cree que el stick sigue inclinado (B-048e)")
	# Vuelve con otro índice (1): el primer empujón navega y no queda bloqueado esperando una suelta.
	Input.joy_connection_changed.emit(1, true)
	await _esperar(arbol, 1)
	var antes: int = nav.movimientos
	await _trayecto(arbol, _rampa(-1.0), 1)
	await _esperar(arbol, 2)
	if nav.movimientos - antes != 1:
		fallos.append("tras reconectar con el índice 1: %d pasos" % (nav.movimientos - antes))
	if ControlHumano.dispositivo_mando != 1:
		fallos.append("el índice nuevo no quedó registrado (%d)" % ControlHumano.dispositivo_mando)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_mando_registrado_con_ruido_no_tapa_al_que_se_mueve(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	main._caja.get_child(0).grab_focus()
	await _esperar(arbol, 1)
	# El mando 2 (p. ej. el virtual de Steam Input o DS4Windows) está registrado y conectado, quieto con algo de ruido; el
	# que se mueve es el 0: al pasar la zona muerta pasa a ser el registrado y su empujón navega un paso.
	ControlHumano.mandos_simulados.assign([0, 2])
	_eje(JOY_AXIS_LEFT_Y, 0.004, 2)
	ControlHumano.fijar_dispositivo(true, 2, DatosControles.TIPO_PLAYSTATION)
	var inicio: int = _indice(main)
	await _trayecto(arbol, _rampa(1.0), 0)
	await _esperar(arbol, 2)
	if ControlHumano.dispositivo_mando != 0:
		fallos.append("el mando que se mueve no quedó registrado (%d)" % ControlHumano.dispositivo_mando)
	if _indice(main) != inicio + 1:
		fallos.append("con otro mando registrado no navega un paso (%d -> %d)" % [inicio, _indice(main)])
	_eje(JOY_AXIS_LEFT_Y, 0.0, 2)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 4. Cruceta, flechas y mando fantasma ---

func test_cruceta_mantenida_repite_como_el_stick(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var teclado: TecladoPantalla = TecladoPantalla.new()
	main._interfaz.add_child(teclado)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var fila: Node = (teclado.botones["a"] as Control).get_parent()
	for modo: String in ["cruceta", "flechas"]:
		teclado.foco_inicial()
		await _esperar(arbol, 1)
		if modo == "cruceta":
			_boton(JOY_BUTTON_DPAD_RIGHT, true)
		else:
			_tecla(KEY_RIGHT, true)
		await _esperar(arbol, 1)
		if _foco(main) != fila.get_child(1):
			fallos.append("%s: la primera pulsación no movió un paso" % modo)
		for vez: int in range(59):
			# El sistema operativo manda ecos de la tecla a su ritmo: no deben sumar pasos al del juego.
			if modo == "flechas" and vez > 20 and vez % 2 == 0:
				_tecla(KEY_RIGHT, true, true)
			await arbol.process_frame
		var indice: int = fila.get_children().find(_foco(main))
		var esperado: int = 1 + int(floor((1.0 - DatosControles.NAV_STICK_RETARDO) / DatosControles.NAV_STICK_REPETICION)) + 1
		if absi(indice - esperado) > 1:
			fallos.append("%s mantenida 1 s: %d pasos, esperados ~%d" % [modo, indice, esperado])
		_soltar()
		await _esperar(arbol, 2)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_mando_fantasma_con_cruceta_no_bloquea_el_stick(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	main._caja.get_child(0).grab_focus()
	await _esperar(arbol, 1)
	# Un segundo dispositivo (3) conectado con la cruceta «pulsada» para siempre (un volante, una palanca, un driver).
	ControlHumano.mandos_simulados.assign([0, 3])
	_boton(JOY_BUTTON_DPAD_DOWN, true, 3)
	# El usuario usa el mando 0.
	_boton(JOY_BUTTON_A, false, 0)
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_PLAYSTATION)
	await _esperar(arbol, 1)
	var inicio: int = _indice(main)
	await _trayecto(arbol, _rampa(1.0))
	await _esperar(arbol, 2)
	if _indice(main) != inicio + 1:
		fallos.append("el stick del mando 0 no navega con el 3 «pulsado» (%d -> %d)" % [inicio, _indice(main)])
	_boton(JOY_BUTTON_DPAD_DOWN, false, 3)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 5. Foco perdido: red de seguridad ---

func test_sin_foco_la_primera_direccion_enfoca_el_panel(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	for via: String in ["stick", "cruceta", "flechas", "confirmar"]:
		PanelOpciones.abrir(main, main._menu)
		await _esperar(arbol, 2)
		main.get_viewport().gui_release_focus()
		await _esperar(arbol, 1)
		match via:
			"stick":
				await _trayecto(arbol, _rampa(1.0))
				await _trayecto(arbol, [Vector2.ZERO])
			"cruceta":
				_boton(JOY_BUTTON_DPAD_DOWN, true)
				await _esperar(arbol, 1)
				_boton(JOY_BUTTON_DPAD_DOWN, false)
			"flechas":
				_tecla(KEY_DOWN, true)
				await _esperar(arbol, 1)
				_tecla(KEY_DOWN, false)
			"confirmar":
				_boton(JOY_BUTTON_A, true)
				await _esperar(arbol, 1)
				_boton(JOY_BUTTON_A, false)
		await _esperar(arbol, 2)
		var foco: Control = _foco(main)
		if foco == null or not main._panel.is_ancestor_of(foco):
			fallos.append("%s: sin foco tras la primera pulsación" % via)
		elif main._caja.get_children().find(foco) != 1:
			fallos.append("%s: debe enfocar el primer control (no saltarlo), está en %d" % [via, main._caja.get_children().find(foco)])
		elif (main._caja.get_child(0) as Label).text != main.tr("OPCIONES"):
			fallos.append("%s: abrió otra pantalla en vez de solo enfocar" % via)
		main._menu()
		await _esperar(arbol, 2)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 8. Zona muerta al máximo ---

func test_zona_muerta_maxima_sigue_navegable(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	Ajustes.persistir = false
	Ajustes.valores["zona_muerta"] = DatosControles.ZONA_MUERTA_MAX
	var fallos: PackedStringArray = []
	main._caja.get_child(0).grab_focus()
	await _esperar(arbol, 1)
	var inicio: int = _indice(main)
	await _trayecto(arbol, _rampa(1.0))
	await _trayecto(arbol, _suelta_con_rebote(1.0))
	await _esperar(arbol, 2)
	if _indice(main) != inicio + 1:
		fallos.append("con zona muerta %.2f no baja un paso (%d -> %d)" % [DatosControles.ZONA_MUERTA_MAX, inicio, _indice(main)])
	# Por debajo de la zona muerta de Opciones no mueve ni en juego ni en menús.
	var antes: int = main.navegador_stick.movimientos
	await _trayecto(arbol, [Vector2(0.0, 0.3), Vector2(0.0, 0.55), Vector2(0.0, 0.55), Vector2(0.0, 0.0)])
	await _esperar(arbol, 2)
	if main.navegador_stick.movimientos != antes:
		fallos.append("mueve por debajo de la zona muerta de Opciones")
	if ControlHumano.zona_muerta_radial(Vector2(0.0, 0.55), float(Ajustes.valores["zona_muerta"])) != Vector2.ZERO:
		fallos.append("en juego la zona muerta no es la misma")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 7. La pulsación que cierra un menú no ataca ni hace dash al volver (B-048f) ---

func test_cerrar_menu_con_un_boton_no_actua_en_partida(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 31, false)
	await _esperar(arbol, 4)
	var jugador: Jugador = arbol.get_first_node_in_group(DatosCombate.GRUPO_JUGADOR) as Jugador
	if jugador == null:
		_restaurar(previo, main, arbol)
		return "sin jugador"
	var fallos: PackedStringArray = []
	var control: ControlFuente = jugador.control
	for caso: String in ["cruz", "gatillo"]:
		# Un modal (diálogo, cinemática de jefe) que se cierra al PULSAR: la misma pulsación llega al juego al reanudar.
		arbol.paused = true
		await _esperar(arbol, 3)
		if caso == "cruz":
			_boton(JOY_BUTTON_A, true)
		else:
			_eje(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		arbol.paused = false
		var dash: bool = false
		var ataque: bool = false
		for _vez: int in range(4):
			await arbol.physics_frame
			dash = dash or control.dash_nuevo
			ataque = ataque or control.ataque_nuevo
		if caso == "cruz" and dash:
			fallos.append("la Cruz que cerró el menú hizo dash")
		if caso == "gatillo" and ataque:
			fallos.append("el R2 que saltó la escena atacó al reanudar")
		# Al soltar y volver a pulsar, sí actúa.
		_boton(JOY_BUTTON_A, false)
		_eje(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await arbol.physics_frame
		await arbol.physics_frame
		if caso == "cruz":
			_boton(JOY_BUTTON_A, true)
		else:
			_eje(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		var despues: bool = false
		for _vez: int in range(3):
			await arbol.physics_frame
			despues = despues or (control.dash_nuevo if caso == "cruz" else control.ataque_nuevo)
		if not despues:
			fallos.append("%s: la pulsación siguiente ya no actúa" % caso)
		_boton(JOY_BUTTON_A, false)
		_eje(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await _esperar(arbol, 2)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 7. Campo de texto en edición: Esc / Círculo vuelve a la primera y arriba/abajo salen del campo ---

func test_campo_de_texto_no_atrapa_atras_ni_flechas(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	ControlHumano.fijar_dispositivo(false)
	for caso: String in ["esc", "flecha", "circulo", "stick"]:
		PanelOpciones.abrir(main, main._menu)
		PanelOpciones.codigo_secreto(main)
		await _esperar(arbol)
		var campo: LineEdit = null
		for nodo: Node in main._panel.find_children("*", "LineEdit", true, false):
			campo = nodo as LineEdit
		if campo == null:
			fallos.append("Opciones > Código sin campo")
			break
		campo.grab_focus()
		campo.edit()
		await _esperar(arbol, 1)
		if not campo.is_editing():
			fallos.append("%s: el campo no queda en edición (la prueba no reproduce)" % caso)
		match caso:
			"esc":
				_tecla(KEY_ESCAPE, true)
				await _esperar(arbol, 1)
				_tecla(KEY_ESCAPE, false)
			"flecha":
				_tecla(KEY_DOWN, true)
				await _esperar(arbol, 1)
				_tecla(KEY_DOWN, false)
			"circulo":
				_boton(JOY_BUTTON_B, true)
				await _esperar(arbol, 1)
				_boton(JOY_BUTTON_B, false)
			"stick":
				await _trayecto(arbol, _rampa(1.0))
				await _trayecto(arbol, [Vector2.ZERO])
		await _esperar(arbol, 2)
		var titulo: String = (main._caja.get_child(0) as Label).text
		if caso in ["esc", "circulo"] and titulo != main.tr("OPCIONES"):
			fallos.append("%s en el campo en edición no vuelve a Opciones («%s»)" % [caso, titulo])
		if caso in ["flecha", "stick"] and (_foco(main) == campo or _foco(main) == null):
			fallos.append("%s abajo en el campo en edición no sale del campo" % caso)
		main._menu()
		await _esperar(arbol, 2)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 1 bis. El stick derecho desplaza las listas en tiempo real; tras desconectar no sigue desplazando (B-043) ---

func test_desplazador_en_tiempo_real_y_sin_eje_viejo(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	# Con la pantalla principal: sus eventos pasan por ControlHumano.detectar como en el juego.
	var main: PantallaPrincipal = _principal(arbol)
	var fallos: PackedStringArray = []
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(200, 100)
	var largo: Control = Control.new()
	largo.custom_minimum_size = Vector2(200, 20000)
	scroll.add_child(largo)
	arbol.root.add_child(scroll)
	DesplazadorStick.instalar(scroll)
	# El mando 0 conectado y en uso (sin pantalla no hay mandos: se simula).
	ControlHumano.mandos_simulados.assign([0])
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_PLAYSTATION)
	await _esperar(arbol)
	var recorridos: Array[int] = []
	for escala: float in [1.0, 0.5, 0.05]:
		Engine.time_scale = escala
		scroll.scroll_vertical = 0
		_eje(JOY_AXIS_RIGHT_Y, 1.0)
		await _esperar(arbol, 20)
		recorridos.append(scroll.scroll_vertical)
		_eje(JOY_AXIS_RIGHT_Y, 0.0)
		await _esperar(arbol, 1)
	Engine.time_scale = float(previo["escala"])
	if recorridos[0] <= 0:
		fallos.append("el stick derecho no desplaza (%s)" % str(recorridos))
	elif recorridos[1] < recorridos[0] * 0.8 or recorridos[2] < recorridos[0] * 0.8:
		fallos.append("con time_scale bajo desplaza menos: %s px (1 / 0,5 / 0,05)" % str(recorridos))
	# Se desconecta con el stick derecho inclinado: la lista no sigue bajando sola.
	_eje(JOY_AXIS_RIGHT_Y, 1.0)
	await _esperar(arbol, 2)
	ControlHumano.mandos_simulados.clear()
	Input.joy_connection_changed.emit(0, false)
	await _esperar(arbol, 1)
	var quieto: int = scroll.scroll_vertical
	await _esperar(arbol, 10)
	if scroll.scroll_vertical != quieto:
		fallos.append("tras desconectar con el stick derecho inclinado la lista sigue bajando")
	scroll.free()
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 3 bis. B-048b: un stick con deriva quieta no impide que el ratón recupere el control ---

func test_deriva_del_stick_no_bloquea_el_raton(_arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var fallos: PackedStringArray = []
	Ajustes.valores["zona_muerta_der"] = 0.25
	var raton: InputEventMouseMotion = InputEventMouseMotion.new()
	raton.relative = Vector2(3, 0)
	# Stick derecho que se acaba de mover (apuntando): un ratón que se mueve solo no le quita el control (B-044).
	var eje: InputEventJoypadMotion = InputEventJoypadMotion.new()
	eje.device = 0
	eje.axis = JOY_AXIS_RIGHT_X
	eje.axis_value = 0.0
	ControlHumano.detectar(eje)
	eje.axis_value = 0.9
	ControlHumano.detectar(eje)
	ControlHumano.detectar(raton)
	if not ControlHumano.mando_activo:
		fallos.append("un ratón suelto le quita el control al stick que se está moviendo (B-044)")
	# Deriva: el stick se queda en 0,32 (sobre la zona muerta) sin cambiar durante STICK_QUIETO_MS.
	eje.axis_value = 0.32
	ControlHumano.detectar(eje)
	for ruido: float in [0.33, 0.31, 0.32]:
		eje.axis_value = ruido
		ControlHumano.detectar(eje)
	ControlHumano._cambio_stick_ms = Time.get_ticks_msec() - DatosControles.STICK_QUIETO_MS - 1
	ControlHumano.detectar(raton)
	if ControlHumano.mando_activo:
		fallos.append("con el stick quieto por deriva el ratón no recupera el control (B-048b)")
	eje.axis_value = 0.0
	ControlHumano.detectar(eje)
	_restaurar(previo, null, _arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- 7 bis. Una pulsación de aceptar mantenida no activa el botón al que llega el foco navegando ---

func test_aceptar_mantenido_no_activa_el_boton_al_que_se_llega(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	for via: String in ["stick", "cruceta"]:
		PanelOpciones.abrir(main, main._menu)
		await _esperar(arbol, 2)
		main._caja.get_child(1).grab_focus()
		await _esperar(arbol, 1)
		# A se pulsa y se mantiene; el foco baja; siguen llegando pulsaciones de A sin soltar (un mando duplicado por Steam
		# Input / DS4Windows o un driver que repite) y ecos de Enter; se suelta todo.
		_boton(JOY_BUTTON_A, true)
		await _esperar(arbol, 1)
		if via == "stick":
			await _trayecto(arbol, _rampa(1.0))
			await _trayecto(arbol, [Vector2.ZERO])
		else:
			_boton(JOY_BUTTON_DPAD_DOWN, true)
			await _esperar(arbol, 1)
			_boton(JOY_BUTTON_DPAD_DOWN, false)
		await _esperar(arbol, 1)
		var llegado: Control = _foco(main)
		for _vez: int in range(3):
			_boton(JOY_BUTTON_A, true)
			_tecla(KEY_ENTER, true, true)
			await _esperar(arbol, 1)
		_boton(JOY_BUTTON_A, false)
		_tecla(KEY_ENTER, false)
		await _esperar(arbol, 2)
		var titulo: String = (main._caja.get_child(0) as Label).text
		if titulo != main.tr("OPCIONES"):
			fallos.append("%s: el A mantenido abrió «%s»" % [via, titulo])
			main._menu()
			await _esperar(arbol, 2)
			continue
		if llegado == main._caja.get_child(1):
			fallos.append("%s: el foco no bajó" % via)
		# Una pulsación nueva sí activa el botón con foco.
		_boton(JOY_BUTTON_A, true)
		await _esperar(arbol, 1)
		_boton(JOY_BUTTON_A, false)
		await _esperar(arbol, 2)
		if (main._caja.get_child(0) as Label).text == main.tr("OPCIONES"):
			fallos.append("%s: una pulsación nueva tras soltar no activa el botón" % via)
		main._menu()
		await _esperar(arbol, 2)
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)
