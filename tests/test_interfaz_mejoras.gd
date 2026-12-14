extends RefCounted

func test_catalogo_traducido_y_guia_de_parche(arbol: SceneTree) -> String:
	var previa: Dictionary = Juego.meta
	var idioma: String = TranslationServer.get_locale()
	Juego.meta = Guardado.nuevo()["meta"]
	Juego.meta["datos"] = 65
	var escena: PackedScene = load("res://src/main.tscn")
	var main: Node = escena.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	main._volver_hub()
	main._arbol_meta()
	await arbol.process_frame
	await arbol.process_frame
	var ramas: HBoxContainer = main._caja.get_child(1)
	var ataque: VBoxContainer = ramas.get_child(0)
	var defensa: VBoxContainer = ramas.get_child(1)
	var foco: Control = arbol.root.gui_get_focus_owner()
	var estructura: bool = ramas.get_child_count() == 3 and ataque.get_child_count() == 7 and foco == ataque.get_child(1)
	var derecha: InputEventJoypadButton = InputEventJoypadButton.new()
	derecha.button_index = JOY_BUTTON_DPAD_RIGHT
	derecha.pressed = true
	Input.parse_input_event(derecha)
	await arbol.process_frame
	var mando: bool = arbol.root.gui_get_focus_owner() == defensa.get_child(1)
	var soltar_derecha: InputEventJoypadButton = derecha.duplicate()
	soltar_derecha.pressed = false
	Input.parse_input_event(soltar_derecha)
	var aceptar: InputEventKey = InputEventKey.new()
	aceptar.keycode = KEY_ENTER
	aceptar.physical_keycode = KEY_ENTER
	aceptar.pressed = true
	Input.parse_input_event(aceptar)
	await arbol.process_frame
	var soltar_aceptar: InputEventKey = aceptar.duplicate()
	soltar_aceptar.pressed = false
	Input.parse_input_event(soltar_aceptar)
	await arbol.process_frame
	var compra: bool = DatosMeta.nivel(&"defensa_vida") == 1 and Juego.meta["datos"] == 65 - int(DatosMeta.COSTES[&"defensa_vida"][0])
	var traducciones: bool = true
	for locale: String in ["es", "en"]:
		TranslationServer.set_locale(locale)
		traducciones = traducciones and String(TranslationServer.translate(&"FICHA_EXPLOIT")).count("%s") == 4
		for id: StringName in DatosExploits.CATALOGO:
			for nivel: int in range(1, 4):
				var clave: String = "DESC_%s_%d" % [String(id).to_upper(), nivel]
				traducciones = traducciones and TranslationServer.translate(clave) != clave
		for catalogo: Array in [DatosArtefactos.CATALOGO, DatosSinergias.COMBOS.keys()]:
			for id: StringName in catalogo:
				var clave: String = "DESC_" + String(id).to_upper()
				traducciones = traducciones and TranslationServer.translate(clave) != clave
	TranslationServer.set_locale(idioma)
	main.free()
	arbol.paused = false
	Juego.meta = previa
	if not estructura or not mando or not compra or not traducciones:
		return "Árbol=%s · mando=%s · compra=%s · traducciones=%s" % [estructura, mando, compra, traducciones]
	return ""

func test_tienda_eleccion_y_resumen(arbol: SceneTree) -> String:
	var escena: PackedScene = load("res://src/main.tscn")
	var main: Node = escena.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	Juego.iniciar_partida(&"rompehielos", 7)
	Juego.partida.merge({"zona": 1, "sala": 3, "vida": 50, "bits": 100, "datos": 17}, true)
	main._guardada = Juego.partida.duplicate(true)
	var meta_previa: int = Juego.meta["datos"]
	main._continuar()
	await arbol.physics_frame
	await arbol.physics_frame
	var flujo: Partida = main.flujo
	var correcto: bool = arbol.paused and flujo.en_tienda
	main._comprar(&"curar")
	correcto = correcto and Juego.partida["bits"] == 88 and flujo.sala.jugador.salud.vida == 86 and not flujo.comprar(&"curar")
	main._comprar(&"artefacto")
	correcto = correcto and Juego.partida["artefactos"].size() == 1
	var vendido: StringName = flujo.tienda.articulos[&"exploit"]
	var saldo: int = Juego.partida["bits"] - flujo.tienda.precio(&"exploit")
	main._comprar(&"exploit")
	correcto = correcto and arbol.paused and flujo.sala.jugador.gestor.nivel(vendido) == 1
	correcto = correcto and flujo.ofertas.is_empty() and flujo.en_tienda and Juego.partida["bits"] == saldo
	main._salir_tienda()
	Juego.ganar_xp(Juego.xp_siguiente())
	correcto = correcto and arbol.paused and flujo.ofertas.size() == 3
	var tarjetas: Array[Button] = PanelEleccion.botones(main)
	correcto = correcto and tarjetas.size() == 3
	tarjetas[1].pressed.emit()
	correcto = correcto and not arbol.paused
	# La vuelta al hub no debe abonar los datos otra vez.
	flujo.sala.jugador.salud.recibir(Golpe.new(1000))
	flujo.sala.jugador.salud.recibir(Golpe.new(1000))
	correcto = correcto and Juego.meta["datos"] == meta_previa + 17
	main.free()
	arbol.paused = false
	return "" if correcto else "Compra, pausa, selección o transferencia de datos"
