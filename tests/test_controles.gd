extends RefCounted

func test_entrada_y_punteria_de_mando(arbol: SceneTree) -> String:
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	var control: ControlHumano = ControlHumano.new()
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.button_index = JOY_BUTTON_A
	boton.pressed = true
	control.recibir_evento(boton)
	Input.action_press(&"mover_izq")
	control.leer(actor)
	var movimiento: bool = control.movimiento == Vector2.LEFT and control.punteria == Vector2.LEFT
	Input.action_press(&"apuntar_abajo")
	control.leer(actor)
	var prioridad_stick: bool = control.punteria == Vector2.DOWN
	Input.action_release(&"mover_izq")
	Input.action_release(&"apuntar_abajo")
	actor.free()
	if not InputMap.event_is_action(boton, &"dash"):
		return "El botón A no está asociado al dash"
	return "" if movimiento and prioridad_stick else "El stick derecho debe prevalecer sobre el movimiento"
