extends RefCounted

func test_escaner_llega_en_200_salas(arbol: SceneTree) -> String:
	for semilla: int in range(200):
		Juego.iniciar_partida(&"rompehielos", semilla)
		var sala: Sala = Sala.new()
		sala.clase = &"rompehielos"
		sala.control = ControlFuente.new()
		sala.datos = GeneradorSala.generar(&"combate", semilla % 3 + 1, semilla % 8, Juego.rng)
		arbol.root.add_child(sala)
		sala.set_physics_process(false)
		var rival: Escaner = Escaner.new()
		rival.objetivo = sala.jugador
		rival.navegacion = sala.navegacion
		rival.position = sala.datos.centro(sala.datos.apariciones.back())
		sala.add_child(rival)
		rival.set_physics_process(false)
		rival.salud.recibir(Golpe.new(1.0))
		await arbol.physics_frame
		for paso: int in range(2000):
			rival._physics_process(1.0 / 60.0)
			if rival.estado == Enemigo.Estado.AVISO:
				break
		var fallo: String = ""
		if rival.estado != Enemigo.Estado.AVISO:
			fallo = "Semilla %d, plano %d, atorado en %s hacia %s" % [semilla, sala.datos.arquetipo, rival.position, sala.jugador.position]
		sala.free()
		if fallo != "":
			return fallo
	return ""


func _sala_con_muro(arbol: SceneTree, muro: bool) -> Sala:
	Juego.iniciar_partida(&"rompehielos", 9)
	var sala: Sala = Sala.new()
	sala.clase = &"rompehielos"
	sala.control = ControlFuente.new()
	sala.datos = GeneradorSala.generar(&"entrada", 1, 1, Juego.rng)
	# V2-1: la decoración es sólida; estas pruebas miden solo el rodeo del muro (sala sin decoración).
	for indice: int in range(sala.datos.rejilla.size()):
		if sala.datos.rejilla[indice] == DatosSala.Tile.DECORACION:
			sala.datos.rejilla[indice] = DatosSala.Tile.SUELO
	if muro:
		sala.datos.pintar(Rect2i(14, 2, 1, 11), DatosSala.Tile.PARED)
	arbol.root.add_child(sala)
	sala.set_physics_process(false)
	sala.jugador.set_physics_process(false)
	return sala


func test_va_en_linea_recta_si_ve_al_jugador(arbol: SceneTree) -> String:
	var sala: Sala = _sala_con_muro(arbol, false)
	var rival: Escaner = Escaner.new()
	rival.objetivo = sala.jugador
	rival.navegacion = sala.navegacion
	sala.jugador.position = sala.datos.centro(Vector2i(4, 4))
	rival.position = sala.datos.centro(Vector2i(20, 11)) + Vector2(5, 3)
	sala.add_child(rival)
	rival.set_physics_process(false)
	await arbol.physics_frame
	var esperado: Vector2 = rival.global_position.direction_to(sala.jugador.global_position)
	var rumbo: Vector2 = sala.navegacion.rumbo(rival, sala.jugador.global_position)
	var correcto: bool = rumbo.is_equal_approx(esperado) and absf(rumbo.x) > 0.1 and absf(rumbo.y) > 0.1
	sala.free()
	return "" if correcto else "Con visión libre debe ir en línea recta, no en escalera"


func test_rodea_el_muro_con_diagonales(arbol: SceneTree) -> String:
	var sala: Sala = _sala_con_muro(arbol, true)
	var rival: Escaner = Escaner.new()
	rival.objetivo = sala.jugador
	rival.navegacion = sala.navegacion
	sala.jugador.position = sala.datos.centro(Vector2i(20, 6))
	rival.position = sala.datos.centro(Vector2i(8, 6))
	sala.add_child(rival)
	rival.set_physics_process(false)
	await arbol.physics_frame
	var correcto: bool = not sala.navegacion.recta_libre(rival, rival.global_position, sala.jugador.global_position)
	var diagonales: int = 0
	var llegada: bool = false
	for paso: int in range(1500):
		var rumbo: Vector2 = sala.navegacion.rumbo(rival, sala.jugador.global_position)
		diagonales += int(absf(rumbo.x) > 0.2 and absf(rumbo.y) > 0.2)
		rival.velocity = rumbo * 90.0
		rival.move_and_slide()
		if rival.global_position.distance_to(sala.jugador.global_position) < 20.0:
			llegada = true
			break
	sala.free()
	return "" if correcto and llegada and diagonales > 10 else "Debe rodear el muro por una ruta con diagonales sin atascarse"
