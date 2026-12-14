extends RefCounted

const Escenario = preload("res://tests/escenario_mejoras.gd")

func test_artefactos_de_combate(arbol: SceneTree) -> String:
	for id: StringName in DatosArtefactos.CATALOGO:
		if id in [&"llave_maestra", &"copia_seguridad", &"semilla_rota", &"antena", &"parche_beta"]:
			continue
		var escena: Escenario = Escenario.new()
		escena.iniciar(arbol, &"script_kiddie" if id in [&"disco_rayado", &"script_auto"] else &"rompehielos")
		Juego.partida["artefactos"].append(id)
		escena.jugador.aplicar_artefacto(id)
		var correcto: bool = _efecto(escena, id)
		escena.free()
		if not correcto:
			return "Efecto de %s" % id
	return ""

func _efecto(escena: Escenario, id: StringName) -> bool:
	var jugador: Jugador = escena.jugador
	match id:
		&"disco_rayado":
			jugador.control.ataque_pulsado = true
			var dobles: int = 0
			for _i: int in range(250):
				jugador._ataque_restante = 0.0
				jugador._procesar_ataque(0.0)
				var disparos: Array[Proyectil] = escena.disparos()
				dobles += int(disparos.size() == 2)
				if disparos.size() < 1 or disparos.size() > 2:
					return false
				for bala: Proyectil in disparos:
					bala.free()
			return dobles >= 22 and dobles <= 54
		&"ventilador":
			return is_equal_approx(jugador.estadisticas.obtener(&"velocidad"), 1.2) and jugador.estadisticas.obtener(&"deteccion") > 1.0
		&"bateria":
			return is_equal_approx(jugador.estadisticas.obtener(&"dano"), 1.4) and is_equal_approx(jugador.salud.maxima(), 105.0)
		&"cable_rojo":
			jugador.habilidad_restante = 4.0
			escena.enemigo(Vector2(10, 0)).salud.recibir(escena.ataque(2000.0))
			return jugador.habilidad_restante == 3.0
		&"cursor_dorado":
			var dano: float = jugador.salud.recibir(Golpe.new(20.0))
			return jugador.estadisticas.obtener(&"bits") == 2.0 and is_equal_approx(dano, 20.0 * 0.85 * 1.15)
		&"nucleo_frio":
			var rival: Enemigo = escena.enemigo(Vector2(10, 0))
			rival.salud.recibir(escena.ataque(1))
			var sin_lag: bool = not rival.salud.estados.tiene(&"lag")
			rival.salud.recibir(escena.ataque(1, true))
			return sin_lag and rival.salud.estados.tiene(&"lag")
		&"script_auto":
			escena.enemigo(Vector2(10, 0))
			escena.enemigo(Vector2(20, 20))
			jugador.mejoras.avanzar(1.49)
			var espera: bool = escena.disparos().is_empty()
			jugador.mejoras.avanzar(0.02)
			var balas: Array[Proyectil] = escena.disparos()
			return espera and balas.size() == 1 and balas[0].rumbo == Vector2.RIGHT and is_equal_approx(balas[0].golpe.dano, float(DatosArmas.ARMAS[&"pistola"]["dano"]) * DatosArtefactos.AUTO_DANO)
	return false

func test_artefactos_de_sala_y_recompensa(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 88)
	Juego.partida["vida"] = 60
	Juego.partida["sala"] = 1
	Juego.partida["artefactos"] = ["copia_seguridad", "parche_beta", "antena", "semilla_rota"]
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	flujo.continuar(Juego.partida)
	var jugador: Jugador = flujo.sala.jugador
	var correcto: bool = is_equal_approx(jugador.salud.vida, 60.0)
	correcto = correcto and flujo.sala.puertas.size() == flujo.nodo_actual()["salidas"].size() and flujo.sala.datos.valida()
	for puerta: Puerta in flujo.sala.puertas:
		correcto = correcto and puerta._prevision != null
	var beta: StringName = jugador.mejoras.estado_beta
	correcto = correcto and beta in DatosArtefactos.ESTADOS and jugador.gestor.ofrecer(Juego.rng).size() == 4
	var rival: Enemigo = Enemigo.new()
	rival.tipo = &"escaner"
	rival.objetivo = jugador
	flujo.sala.add_child(rival)
	rival.salud.recibir(jugador._crear_golpe(1.0))
	correcto = correcto and rival.salud.estados.tiene(beta)
	flujo._artefacto(&"antena")
	correcto = correcto and Juego.partida["artefactos"].size() == 4
	flujo.sala.artefacto_recogido.emit()
	for tipo: StringName in [&"elite", &"jefe"]:
		flujo.sala.tipo = tipo
		flujo._despejada_ya = false
		flujo._al_limpiar(true, {})
	correcto = correcto and Juego.partida["artefactos"].size() == 6
	flujo.free()
	return "" if correcto else "Curación de entrada, parche por sala, antena, semilla o premios únicos"


func test_antena_en_sala_valida_la_tercera_puerta(arbol: SceneTree) -> String:
	for semilla: int in range(12):
		Juego.iniciar_partida(&"rootkit", semilla)
		var sala: Sala = Sala.new()
		sala.tipo = &"combate"
		sala.clase = &"rootkit"
		sala.control = ControlFuente.new()
		sala.recompensas.assign([&"bits", &"exploit"])
		arbol.root.add_child(sala)
		sala.set_physics_process(false)
		Juego.partida["artefactos"] = ["antena"]
		sala.recompensas.append(&"reparacion")
		var bloqueada: bool = semilla % 2 == 1
		if bloqueada:
			# Una reserva aislada no puede convertirse en puerta.
			var reserva: Vector2i = sala.datos.reserva
			sala.datos.pintar(Rect2i(reserva.x - 1, reserva.y - 1, 3, 3), DatosSala.Tile.PARED)
			sala.datos.poner(reserva, DatosSala.Tile.SUELO)
		sala._configurar_puertas()
		var correcto: bool = (sala.puertas.size() == 2) if bloqueada else (sala.puertas.size() == 3 and sala.datos.alcanzable(sala.datos.puertas[2]) and sala.datos.valida())
		sala.free()
		if not correcto:
			return "La tercera puerta de la antena debe estar conectada (semilla %d)" % semilla
	return ""
