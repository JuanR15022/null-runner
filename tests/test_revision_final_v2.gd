extends RefCounted

## Arreglos de la revisión final de V2 (logs/revision-final-v2.md): luz del jugador con skins, ejes del mando que se
## sueltan en pausa, sticks remapeados, Esc en la tienda y tabla de récords desplazable con el stick.


func _snapshot() -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "mando": ControlHumano.mando_activo,
		"disp": ControlHumano.dispositivo_mando, "tipo": ControlHumano.tipo_mando}


func _restaurar(previo: Dictionary) -> void:
	Ajustes.persistir = false
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.aplicar_teclas()
	Ajustes.persistir = bool(previo["persistir"])
	ControlHumano.fijar_dispositivo(bool(previo["mando"]), int(previo["disp"]), StringName(previo["tipo"]))
	ControlHumano.valores_eje.clear()


func _eje(eje: JoyAxis, valor: float) -> InputEventJoypadMotion:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = eje
	ev.axis_value = valor
	return ev


func test_skin_serie_no_apaga_la_luz_ni_pisa_las_auxiliares(_arbol: SceneTree) -> String:
	var nodo: Node2D = Node2D.new()
	var principal: PointLight2D = Luces.crear(nodo, &"jugador", Vector2.ZERO, Color(0, 0, 0, 0), true)
	var calida: PointLight2D = Luces.crear(nodo, &"jugador_calida", Vector2.ZERO, Color(0, 0, 0, 0), true)
	var propia: PointLight2D = Luces.crear(nodo, &"jugador_propia", Vector2.ZERO, Color(0, 0, 0, 0), true)
	var err: String = ""
	PanelesHub.pintar_luz_jugador(nodo, Color.RED)
	if principal.color != Color.RED:
		err = "La luz principal debe tomar el color de la skin"
	elif calida.color != DatosArte.LUCES[&"jugador_calida"]["color"] or propia.color != DatosArte.LUCES[&"jugador_propia"]["color"]:
		err = "La luz cálida y la propia del Rootkit no deben cambiar con la skin"
	else:
		PanelesHub.pintar_luz_jugador(nodo, DatosSkins.color_luz({}, &"rompehielos"))
		if principal.color != DatosArte.LUCES[&"jugador"]["color"] or principal.color.a == 0.0:
			err = "Con la skin serie la luz vuelve al color de base (no a transparente)"
	nodo.free()
	return err


func test_gatillo_soltado_en_pausa_no_queda_enganchado(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.restaurar()
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	var ctrl: ControlHumano = ControlHumano.new()
	var err: String = ""
	ctrl.recibir_evento(_eje(JOY_AXIS_TRIGGER_RIGHT, 0.9))
	ctrl.recibir_evento(_eje(JOY_AXIS_LEFT_X, 1.0))
	ctrl.leer(actor)
	if not ctrl.ataque_pulsado or ctrl.movimiento.x <= 0.5:
		err = "R2 y el stick deben actuar antes de la pausa"
	else:
		# En pausa el Jugador no recibe eventos; solo PantallaPrincipal._input llama a detectar().
		ControlHumano.detectar(_eje(JOY_AXIS_TRIGGER_RIGHT, 0.0))
		ControlHumano.detectar(_eje(JOY_AXIS_LEFT_X, 0.0))
		ctrl.leer(actor)
		if ctrl.ataque_pulsado:
			err = "R2 soltado en pausa sigue disparando al reanudar"
		elif ctrl.movimiento != Vector2.ZERO:
			err = "Stick soltado en pausa sigue moviendo al reanudar"
	actor.free()
	_restaurar(previo)
	return err


func test_sticks_remapeados_respetan_la_asignacion(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.restaurar()
	var guardados: Dictionary = {}
	for accion: StringName in [&"mover_izq", &"mover_der"]:
		guardados[accion] = InputMap.action_get_events(accion)
		for ev: InputEvent in InputMap.action_get_events(accion):
			if ev is InputEventJoypadMotion:
				InputMap.action_erase_event(accion, ev)
	# Movimiento horizontal pasado al stick derecho e invertido.
	InputMap.action_add_event(&"mover_der", _eje(JOY_AXIS_RIGHT_X, -1.0))
	InputMap.action_add_event(&"mover_izq", _eje(JOY_AXIS_RIGHT_X, 1.0))
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	var ctrl: ControlHumano = ControlHumano.new()
	var err: String = ""
	ctrl.recibir_evento(_eje(JOY_AXIS_LEFT_X, 1.0))
	ctrl.leer(actor)
	if absf(ctrl.movimiento.x) > 0.01:
		err = "El stick izquierdo no debe mover si el movimiento se reasignó al derecho (x=%f)" % ctrl.movimiento.x
	else:
		ctrl.recibir_evento(_eje(JOY_AXIS_LEFT_X, 0.0))
		ctrl.recibir_evento(_eje(JOY_AXIS_RIGHT_X, -1.0))
		ctrl.leer(actor)
		if ctrl.movimiento.x <= 0.5:
			err = "El eje reasignado e invertido debe mover a la derecha (x=%f)" % ctrl.movimiento.x
	actor.free()
	for accion: StringName in guardados:
		InputMap.action_erase_events(accion)
		for ev: InputEvent in guardados[accion]:
			InputMap.action_add_event(accion, ev)
	_restaurar(previo)
	return err


func test_esc_cierra_la_tienda(arbol: SceneTree) -> String:
	var escena: PackedScene = load("res://src/main.tscn")
	var main: Node = escena.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	Juego.iniciar_partida(&"rompehielos", 7)
	Juego.partida.merge({"zona": 1, "sala": 3, "vida": 50, "bits": 100, "datos": 0}, true)
	main._guardada = Juego.partida.duplicate(true)
	main._continuar()
	await arbol.physics_frame
	await arbol.physics_frame
	var flujo: Partida = main.flujo
	var err: String = ""
	if not flujo.en_tienda:
		err = "La partida de prueba debía abrir la tienda"
	elif main._atras_panel != Callable(main, &"_salir_tienda"):
		err = "Esc / Círculo / B deben cerrar la tienda"
	else:
		main._atras_panel.call()
		if flujo.en_tienda or arbol.paused:
			err = "Atrás no cerró la tienda ni reanudó"
	main.free()
	arbol.paused = false
	return err


func test_tabla_de_records_se_desplaza_con_el_stick(arbol: SceneTree) -> String:
	var caja: VBoxContainer = VBoxContainer.new()
	arbol.root.add_child(caja)
	var scroll: ScrollContainer = PanelArcade.desplazable(caja, Vector2(300, 100))
	var tabla: VBoxContainer = VBoxContainer.new()
	tabla.custom_minimum_size = Vector2(280, 900)
	scroll.add_child(tabla)
	await arbol.process_frame
	await arbol.process_frame
	var desplazador: DesplazadorStick = null
	for hijo: Node in scroll.get_children(true):
		if hijo is DesplazadorStick:
			desplazador = hijo
	var err: String = ""
	if desplazador == null:
		err = "La tabla desplazable debe llevar su DesplazadorStick"
	elif scroll.get_children().size() != 1:
		err = "El desplazador debe ser hijo interno (el ScrollContainer conserva un solo hijo)"
	else:
		ControlHumano.valores_eje[JOY_AXIS_RIGHT_Y] = 0.1
		var quieto: int = desplazador.desplazar(0.1)
		ControlHumano.valores_eje[JOY_AXIS_RIGHT_Y] = 1.0
		var movido: int = desplazador.desplazar(0.1)
		if quieto != 0:
			err = "Dentro de la zona muerta no debe desplazar"
		elif movido <= 0:
			err = "Con el stick derecho abajo la tabla debe bajar"
	ControlHumano.valores_eje.clear()
	caja.free()
	return err
