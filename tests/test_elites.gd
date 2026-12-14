extends RefCounted

func test_modificadores_y_artefacto(arbol: SceneTree) -> String:
	for modificador: StringName in DatosEnemigos.MODIFICADORES:
		Juego.iniciar_partida(&"script_kiddie", 53)
		var sala: Sala = Sala.new()
		sala.tipo = &"entrada"
		sala.clase = &"script_kiddie"
		sala.control = ControlFuente.new()
		arbol.root.add_child(sala)
		sala.set_physics_process(false)
		sala.jugador.set_physics_process(false)
		var rival: Escaner = Escaner.new()
		rival.elite = true
		rival.modificador = modificador
		rival.escala_vida = DatosZonas.VIDA_ELITE
		rival.escala_dano = DatosZonas.DANO_ELITE
		rival.objetivo = sala.jugador
		rival.position = sala.jugador.position + Vector2.RIGHT * 55
		sala.add_child(rival)
		rival.set_physics_process(false)
		await arbol.physics_frame
		rival._physics_process(1.0 / 60)
		var rapidez: float = DatosEnemigos.TIPOS[&"escaner"]["velocidad"] * (DatosEnemigos.ELITE_VELOCIDAD if modificador == &"veloz" else 1.0)
		var correcto: bool = is_equal_approx(rival.velocity.length(), rapidez) and is_equal_approx(rival.salud.maxima(), float(DatosEnemigos.TIPOS[&"escaner"]["vida"]) * DatosZonas.VIDA_ELITE) and is_equal_approx(rival.golpe_base().dano, float(DatosEnemigos.TIPOS[&"escaner"]["dano"]) * DatosZonas.DANO_ELITE)
		var recibido: float = rival.salud.recibir(Golpe.new(10))
		correcto = correcto and is_equal_approx(recibido, 6.5 if modificador == &"blindado" else 10.0)
		var antes: float = rival.salud.vida
		sala.jugador.salud.recibir(rival.golpe_base())
		correcto = correcto and ((rival.salud.vida > antes) == (modificador == &"vampiro"))
		rival.salud.recibir(Golpe.new(1000))
		await arbol.process_frame
		var hallado: bool = false
		for recogible: Recogible in arbol.get_nodes_in_group(&"xp_sala"):
			hallado = hallado or recogible.tipo == &"artefacto"
		correcto = correcto and hallado and (arbol.get_node_count_in_group(&"peligros") > 0) == (modificador == &"explosivo")
		sala.free()
		if not correcto:
			return "Modificador o botín de %s" % modificador
	return ""


func test_elite_es_el_tipo_mas_caro(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"script_kiddie", 54)
	var sala: Sala = Sala.new()
	sala.tipo = &"elite"
	sala.clase = &"script_kiddie"
	sala.control = ControlFuente.new()
	arbol.root.add_child(sala)
	sala.set_physics_process(false)
	sala.jugador.set_physics_process(false)
	sala.oleadas = [[&"escaner", &"centinela"], [&"guardia_kernel", &"gusano"]]
	var lejos: Vector2 = sala.jugador.global_position + Vector2(300, 0)
	var correcto: bool = sala.tipo_elite() == &"guardia_kernel"
	for id: StringName in [&"escaner", &"centinela", &"guardia_kernel", &"guardia_kernel"]:
		sala._aparecer(id, lejos)
	var elites: Array[StringName] = []
	for nodo: Node in arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		if (nodo as Enemigo).elite:
			elites.append((nodo as Enemigo).tipo)
	sala.free()
	return "" if correcto and elites == [&"guardia_kernel"] else "La élite debe ser el tipo más caro y solo una"
