extends RefCounted

## Terminales (GDD §14.2): mini-hackeo de 6 s con oleadas extra y los 5 comandos.

func test_hackeo_con_oleadas_y_progreso(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	var sala: Sala = flujo.sala
	sala.oleadas.clear()
	await arbol.physics_frame
	await arbol.physics_frame
	var terminal: Interactuable = EscenarioExploracion.poner(flujo, &"terminal")
	var oleadas: int = sala.oleadas.size()
	var correcto: bool = sala.despejada and flujo.exploracion.interactuar(terminal) and terminal.usado
	correcto = correcto and flujo.exploracion.hackeo_activo() and not sala.despejada and sala.oleadas.size() > oleadas
	correcto = correcto and sala.oleadas.size() - oleadas <= DatosSecretos.HACKEO_OLEADAS_MAX
	# Lejos de la terminal no avanza; cerca, en 6 s se ejecuta el comando.
	sala.jugador.global_position = terminal.global_position + Vector2(200, 0)
	flujo.exploracion.avanzar(3.0)
	correcto = correcto and is_zero_approx(flujo.exploracion.progreso_hackeo())
	sala.jugador.global_position = terminal.global_position
	flujo.exploracion.avanzar(DatosSecretos.HACKEO_DURACION * 0.5)
	correcto = correcto and flujo.exploracion.hackeo_activo()
	flujo.exploracion.avanzar(DatosSecretos.HACKEO_DURACION * 0.5 + 0.01)
	correcto = correcto and not flujo.exploracion.hackeo_activo() and Juego.partida["comandos"].size() == 1
	flujo.free()
	return "" if correcto else "El hackeo debe cerrar la sala con oleadas y ejecutar el comando a los 6 s junto a la terminal"


func test_cada_comando(arbol: SceneTree) -> String:
	for comando: StringName in DatosSecretos.COMANDOS:
		var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"exploits": {"overclock": 1}})
		var grieta: Interactuable = EscenarioExploracion.poner(flujo, &"grieta")
		var fragmentos: int = flujo.historia["fragmentos"].size()
		var niveles: int = EscenarioExploracion.niveles(Juego.partida["exploits"])
		flujo.exploracion.ejecutar_comando(comando)
		var correcto: bool = String(comando) in Juego.partida["comandos"]
		match comando:
			&"ls":
				correcto = correcto and Exploracion.revelado() and grieta.revelado
			&"sudo":
				correcto = correcto and Juego.partida["sudo"] and flujo.exploracion.puede_abrir() and flujo.exploracion.gastar_llave() and not Juego.partida["sudo"]
			&"rm":
				var tipo: StringName = StringName(Juego.partida["rm_tipo"])
				correcto = correcto and tipo in DatosZonas.PESOS[0].keys()
				var otra: Sala = flujo.sala
				otra.oleadas.assign([[tipo, tipo], [tipo, &"glitch"]])
				Modificadores.filtrar_oleadas(otra)
				correcto = correcto and otra.oleadas == [[&"glitch"]] and Juego.partida["rm_tipo"] == ""
			&"cat":
				correcto = correcto and flujo.historia["fragmentos"].size() == fragmentos + 1
			&"make":
				correcto = correcto and EscenarioExploracion.niveles(Juego.partida["exploits"]) == niveles + 1
		flujo.free()
		if not correcto:
			return "Comando %s" % comando
	return ""


func test_terminal_ofrece_tres_comandos(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	flujo.decision_manual = true
	var preguntas: Array = []
	flujo.pregunta.connect(func(pasos: Array[Dictionary]) -> void: preguntas.append(pasos))
	var terminal: Interactuable = EscenarioExploracion.poner(flujo, &"terminal")
	flujo.exploracion.interactuar(terminal)
	var opciones: Array = preguntas[0].back()["opciones"] if preguntas.size() == 1 else []
	var correcto: bool = opciones.size() == DatosSecretos.TERMINAL_OPCIONES and flujo.esperando_respuesta()
	for opcion: Dictionary in opciones:
		correcto = correcto and opcion["id"] in DatosSecretos.COMANDOS
	if correcto:
		flujo.responder(opciones[1]["id"])
		correcto = flujo.exploracion.hackeo_activo() and flujo.exploracion._hackeo["comando"] == opciones[1]["id"]
	flujo.free()
	return "" if correcto else "La terminal debe ofrecer 3 de los 5 comandos y hackear el elegido"
