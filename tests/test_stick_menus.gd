extends RefCounted

## V2.2 · el stick izquierdo navega el foco en los menús (NavegadorStick): eventos simulados del eje (como un DualSense,
## que sube por pasos), repetición al mantener, zona muerta, sin paso doble con la cruceta, quieto mientras se captura una
## tecla y sin tocar el foco en partida (ahí el stick mueve a NULL).

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _snapshot() -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "mando_activo": ControlHumano.mando_activo,
		"dispositivo": ControlHumano.dispositivo_mando, "tipo_mando": ControlHumano.tipo_mando}


func _restaurar(previo: Dictionary, main: PantallaPrincipal, arbol: SceneTree) -> void:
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


## Inclina el stick izquierdo como uno real: el valor sube por pasos, uno por fotograma.
func _inclinar(arbol: SceneTree, eje: JoyAxis, destino: float) -> void:
	for parte: float in [0.15, 0.35, 0.6, 1.0]:
		_eje(eje, destino * parte)
		await arbol.process_frame


func _soltar() -> void:
	for eje: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		_eje(eje, 0.0)
	for boton: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		_boton(boton, false)


func _foco(main: Node) -> Control:
	return main.get_viewport().gui_get_focus_owner()


func _boton_texto(main: PantallaPrincipal, clave: String) -> Button:
	for nodo: Node in main._panel.find_children("*", "Button", true, false):
		if (nodo as Button).text == main.tr(clave):
			return nodo as Button
	return null


# --- Causa raíz y menú principal ---

func test_stick_en_rampa_mueve_el_menu_principal_una_vez(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	if not is_instance_valid(main.navegador_stick):
		fallos.append("sin NavegadorStick")
	var inicio: Control = _foco(main)
	# Antes de V2.2: con la rampa 0,15 -> 1,0 Godot no movía el foco (deadzone 0,25 de ui_* y «recién pulsada» a 0,5).
	await _inclinar(arbol, JOY_AXIS_LEFT_Y, 1.0)
	var segundo: Control = _foco(main)
	if segundo == inicio or segundo == null:
		fallos.append("el stick hacia abajo no mueve el foco del menú")
	elif main._caja.get_children().find(segundo) != main._caja.get_children().find(inicio) + 1:
		fallos.append("debe bajar exactamente una opción")
	# Antes del retardo de repetición no se mueve más.
	await _esperar(arbol, 8)
	if _foco(main) != segundo:
		fallos.append("se movió antes del retardo")
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	await _esperar(arbol, 1)
	await _inclinar(arbol, JOY_AXIS_LEFT_Y, -1.0)
	if _foco(main) != inicio:
		fallos.append("el stick hacia arriba no vuelve")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_dos_pantallas_no_dan_paso_doble(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var otra: PantallaPrincipal = _principal(arbol)
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	if NavegadorStick.activo != main.navegador_stick:
		fallos.append("el activo debe ser el último")
	main._caja.get_child(0).grab_focus()
	await _esperar(arbol, 1)
	await _inclinar(arbol, JOY_AXIS_LEFT_Y, 1.0)
	if main._caja.get_children().find(_foco(main)) != 1 or otra.navegador_stick.movimientos != 0:
		fallos.append("paso doble con dos pantallas")
	otra.free()
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- Repetición, zona muerta e histéresis ---

func test_repeticion_al_mantener_y_para_al_soltar(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var teclado: TecladoPantalla = TecladoPantalla.new()
	main._interfaz.add_child(teclado)
	await _esperar(arbol)
	teclado.foco_inicial()
	await _esperar(arbol, 1)
	var fallos: PackedStringArray = []
	var nav: NavegadorStick = main.navegador_stick
	var antes: int = nav.movimientos
	await _inclinar(arbol, JOY_AXIS_LEFT_X, 1.0)
	if nav.movimientos - antes != 1:
		fallos.append("al inclinar: %d pasos" % (nav.movimientos - antes))
	# ~0,3 s más: aún dentro del retardo (0,35 s desde el primer paso).
	await _esperar(arbol, 16)
	if nav.movimientos - antes != 1:
		fallos.append("repite antes del retardo: %d" % (nav.movimientos - antes))
	# ~0,6 s más: retardo + varias repeticiones (0,12 s).
	await _esperar(arbol, 36)
	var mantenido: int = nav.movimientos - antes
	if mantenido < 4 or mantenido > 7:
		fallos.append("repetición al mantener: %d pasos" % mantenido)
	var foco: Control = _foco(main)
	if not teclado.is_ancestor_of(foco) or foco == teclado.botones["a"]:
		fallos.append("el foco no avanzó por el teclado")
	elif foco != teclado.botones["a"].get_parent().get_child(mini(mantenido, 9)):
		fallos.append("el foco no coincide con los pasos")
	_eje(JOY_AXIS_LEFT_X, 0.0)
	await _esperar(arbol, 30)
	if nav.movimientos - antes != mantenido:
		fallos.append("sigue moviendo tras soltar")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_zona_muerta_e_histeresis(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var nav: NavegadorStick = main.navegador_stick
	var inicio: Control = _foco(main)
	# Por debajo del umbral (0,5) no mueve.
	_eje(JOY_AXIS_LEFT_Y, 0.4)
	await _esperar(arbol, 40)
	if _foco(main) != inicio or nav.movimientos != 0:
		fallos.append("mueve por debajo de la zona muerta")
	# La zona muerta de Opciones manda si es mayor.
	Ajustes.persistir = false
	Ajustes.valores["zona_muerta"] = 0.6
	_eje(JOY_AXIS_LEFT_Y, 0.55)
	await _esperar(arbol, 10)
	if nav.movimientos != 0:
		fallos.append("no respeta la zona muerta de Opciones")
	Ajustes.valores["zona_muerta"] = 0.25
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	await _esperar(arbol, 1)
	# Histéresis y eje dominante (función pura).
	var u: float = DatosControles.NAV_STICK_UMBRAL
	var h: float = DatosControles.NAV_STICK_HISTERESIS
	if NavegadorStick.direccion(Vector2(0.0, u - h * 0.5), Vector2i.DOWN, u, h) != Vector2i.DOWN:
		fallos.append("histéresis: soltó dentro de la banda")
	if NavegadorStick.direccion(Vector2(0.0, u - h * 0.5), Vector2i.ZERO, u, h) != Vector2i.ZERO:
		fallos.append("histéresis: entró por debajo del umbral")
	if NavegadorStick.direccion(Vector2(0.7, 0.6), Vector2i.DOWN, u, h) != Vector2i.DOWN:
		fallos.append("diagonal: cambió de eje sin superarlo")
	if NavegadorStick.direccion(Vector2(-0.9, 0.3), Vector2i.DOWN, u, h) != Vector2i.LEFT:
		fallos.append("eje dominante")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- Paneles: opciones (deslizador y lista), pausa, teclado y rejilla ---

func test_opciones_accesibilidad_deslizador_y_lista(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	PanelOpciones.abrir(main, main._menu)
	PanelOpciones.accesibilidad(main)
	await _esperar(arbol)
	var barras: Array[Node] = main._panel.find_children("*", "HSlider", true, false)
	var listas: Array[Node] = main._panel.find_children("*", "OptionButton", true, false)
	if barras.is_empty() or listas.is_empty():
		_restaurar(previo, main, arbol)
		return "Accesibilidad sin deslizador o lista"
	var barra: HSlider = barras[0]
	barra.value = (barra.min_value + barra.max_value) * 0.5
	barra.grab_focus()
	await _esperar(arbol, 1)
	var valor: float = barra.value
	await _inclinar(arbol, JOY_AXIS_LEFT_X, 1.0)
	if not is_equal_approx(barra.value, valor + barra.step):
		fallos.append("deslizador: %.1f -> %.1f (paso %.1f)" % [valor, barra.value, barra.step])
	_eje(JOY_AXIS_LEFT_X, 0.0)
	await _esperar(arbol, 1)
	await _inclinar(arbol, JOY_AXIS_LEFT_X, -1.0)
	if not is_equal_approx(barra.value, valor):
		fallos.append("deslizador a la izquierda")
	_eje(JOY_AXIS_LEFT_X, 0.0)
	await _esperar(arbol, 1)
	# Abajo pasa al siguiente control (sale del deslizador).
	await _inclinar(arbol, JOY_AXIS_LEFT_Y, 1.0)
	if _foco(main) == barra or not main._panel.is_ancestor_of(_foco(main)):
		fallos.append("abajo no sale del deslizador")
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	await _esperar(arbol, 1)
	# Lista: izquierda/derecha cambian la opción.
	var lista: OptionButton = listas[0]
	lista.select(0)
	lista.grab_focus()
	await _esperar(arbol, 1)
	var elegidas: Array[int] = []
	lista.item_selected.connect(func(indice: int) -> void: elegidas.append(indice))
	await _inclinar(arbol, JOY_AXIS_LEFT_X, 1.0)
	if lista.item_count > 1 and (lista.selected != 1 or elegidas != [1]):
		fallos.append("lista: seleccionada %d, avisos %s" % [lista.selected, str(elegidas)])
	if _foco(main) != lista:
		fallos.append("la lista perdió el foco")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_pausa_con_el_juego_parado(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 21, false)
	await _esperar(arbol)
	main.get_tree().paused = true
	main._pausa_manual = true
	main._mostrar_pausa()
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var seguir: Button = _boton_texto(main, "SEGUIR")
	if _foco(main) != seguir:
		fallos.append("la pausa no empieza en Seguir")
	await _inclinar(arbol, JOY_AXIS_LEFT_Y, 1.0)
	if _foco(main) == seguir or not main._panel.is_ancestor_of(_foco(main)):
		fallos.append("el stick no mueve el foco en pausa")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_teclado_en_pantalla_en_las_dos_direcciones(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var teclado: TecladoPantalla = TecladoPantalla.new()
	main._interfaz.add_child(teclado)
	await _esperar(arbol)
	teclado.foco_inicial()
	await _esperar(arbol, 1)
	var fallos: PackedStringArray = []
	await _inclinar(arbol, JOY_AXIS_LEFT_X, 1.0)
	if _foco(main) != teclado.botones["b"]:
		fallos.append("derecha: %s" % str(_foco(main)))
	_eje(JOY_AXIS_LEFT_X, 0.0)
	await _esperar(arbol, 1)
	await _inclinar(arbol, JOY_AXIS_LEFT_Y, 1.0)
	var foco: Control = _foco(main)
	if not teclado.is_ancestor_of(foco) or foco.get_parent() == teclado.botones["b"].get_parent():
		fallos.append("abajo no cambia de fila")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_rejilla_de_exploits(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"script_kiddie", 22, false)
	await _esperar(arbol)
	main._eleccion(DatosArte.CAPTURA_EXPLOITS)
	await _esperar(arbol, 3)
	var fallos: PackedStringArray = []
	var tarjetas: Array[Button] = PanelEleccion.botones(main)
	if tarjetas.size() < 2 or _foco(main) != tarjetas[0]:
		_restaurar(previo, main, arbol)
		return "sin tarjetas o sin foco en la primera"
	await _inclinar(arbol, JOY_AXIS_LEFT_X, 1.0)
	if _foco(main) != tarjetas[1]:
		fallos.append("derecha no pasa a la segunda tarjeta")
	_eje(JOY_AXIS_LEFT_X, 0.0)
	await _esperar(arbol, 1)
	await _inclinar(arbol, JOY_AXIS_LEFT_X, -1.0)
	if _foco(main) != tarjetas[0]:
		fallos.append("izquierda no vuelve a la primera")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- Sin paso doble, remapeo y partida ---

func test_cruceta_y_stick_a_la_vez_no_duplican(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	var nav: NavegadorStick = main.navegador_stick
	var botones: Array[Node] = main._caja.get_children()
	var inicio: int = botones.find(_foco(main))
	# Cruceta abajo y stick abajo en el mismo fotograma: un solo paso (el de la cruceta).
	_boton(JOY_BUTTON_DPAD_DOWN, true)
	_eje(JOY_AXIS_LEFT_Y, 1.0)
	await _esperar(arbol, 1)
	if not NavegadorStick.digital_pulsado():
		fallos.append("no ve la cruceta pulsada")
	# V2.5: la cruceta mantenida repite (tras NAV_STICK_RETARDO): aquí se mira antes del retardo.
	await _esperar(arbol, 15)
	if botones.find(_foco(main)) != inicio + 1:
		fallos.append("pasos con cruceta + stick: %d" % (botones.find(_foco(main)) - inicio))
	if nav.movimientos != 0:
		fallos.append("el stick movió con la cruceta pulsada")
	# Al soltar la cruceta con el stick aún inclinado no hay salto inmediato: sigue tras el retardo.
	_boton(JOY_BUTTON_DPAD_DOWN, false)
	await _esperar(arbol, 2)
	if nav.movimientos != 0:
		fallos.append("salto inmediato al soltar la cruceta")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_no_mueve_mientras_se_captura_una_tecla(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	PanelOpciones.abrir(main, main._menu)
	PanelOpciones.controles(main, DatosControles.MANDO)
	await _esperar(arbol)
	var foco: Control = _foco(main)
	if not foco is Button:
		_restaurar(previo, main, arbol)
		return "remapeo sin botón con foco"
	var nav: NavegadorStick = main.navegador_stick
	var captura: Node = PanelOpciones.capturar(main, &"atacar", DatosControles.MANDO, foco as Button)
	await _esperar(arbol, 1)
	# Por debajo de lo que captura (0,6) pero por encima del umbral de navegación.
	_eje(JOY_AXIS_LEFT_Y, 0.55)
	await _esperar(arbol, 30)
	if nav.movimientos != 0 or _foco(main) != foco:
		fallos.append("el foco se movió durante la captura")
	captura.call(&"terminar", null)
	await _esperar(arbol, 3)
	var tras: int = nav.movimientos
	await _esperar(arbol, 30)
	if nav.movimientos != tras:
		fallos.append("con el stick aún inclinado tras la captura, se movió sin soltarlo")
	_eje(JOY_AXIS_LEFT_Y, 0.0)
	await _esperar(arbol, 1)
	await _inclinar(arbol, JOY_AXIS_LEFT_Y, 1.0)
	if nav.movimientos != tras + 1:
		fallos.append("tras soltar no vuelve a navegar")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_en_partida_el_stick_mueve_al_jugador_y_no_el_foco(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 23, false)
	await _esperar(arbol, 4)
	var fallos: PackedStringArray = []
	var jugador: Node = arbol.get_first_node_in_group(DatosCombate.GRUPO_JUGADOR)
	if jugador == null:
		_restaurar(previo, main, arbol)
		return "sin jugador"
	var foco: Control = _foco(main)
	var nav: NavegadorStick = main.navegador_stick
	await _inclinar(arbol, JOY_AXIS_LEFT_X, 1.0)
	for _vez: int in range(6):
		await arbol.physics_frame
	var control: ControlFuente = jugador.get(&"control") as ControlFuente
	if control == null or control.movimiento.x <= 0.5:
		fallos.append("el stick no mueve a NULL (%s)" % (str(control.movimiento) if control != null else "sin control"))
	if nav.movimientos != 0 or _foco(main) != foco:
		fallos.append("el stick movió el foco en partida")
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)
