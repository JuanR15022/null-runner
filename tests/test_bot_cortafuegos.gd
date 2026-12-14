extends RefCounted

## B-083 (V2.5): en la tanda de balance (rootkit 0,95, semilla 25000, partida 6) el bot cuerpo a cuerpo quedó pegado a
## un Cortafuegos (a ~1 px) con el escudo de frente: el rodeo de 26 px chocaba con el propio cuerpo del enemigo, el bot
## giraba más rápido que el escudo y ninguno se hacía daño, así que la sala no se despejaba nunca. Ahora, a menos de
## medio rodeo, el bot se aparta primero (se aleja del escudo) y flanquea desde fuera.


func _sala(arbol: SceneTree, clase: StringName) -> Sala:
	Juego.iniciar_partida(clase, 25000)
	var sala: Sala = Sala.new()
	sala.tipo = &"entrada"
	sala.clase = clase
	sala.control = ControlFuente.new()
	arbol.root.add_child(sala)
	sala.set_physics_process(false)
	sala.jugador.set_physics_process(false)
	sala.jugador.salud.inmortal = true
	return sala


func test_bot_pegado_al_escudo_del_cortafuegos_se_aparta(arbol: SceneTree) -> String:
	var fallos: Array[String] = []
	for desfase: Vector2 in [Vector2(-0.91, 0.57), Vector2(0.8, 0.3), Vector2(0.0, -1.2)]:
		var sala: Sala = _sala(arbol, &"rootkit")
		var bot: ControlBot = ControlBot.new()
		bot.habilidad = 0.95
		bot.navegacion = sala.navegacion
		sala.jugador.control = bot
		var pos: Vector2 = sala.jugador.global_position + desfase
		sala._aparecer(&"cortafuegos", pos)
		var escudo: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
		escudo.set_physics_process(false)
		escudo.global_position = pos
		# El escudo mira al jugador: atacarle de frente no hace daño.
		escudo.frente = pos.direction_to(sala.jugador.global_position)
		escudo._detectado = true
		await arbol.physics_frame
		bot.leer(sala.jugador)
		var hacia_escudo: Vector2 = sala.jugador.global_position.direction_to(pos)
		if bot.movimiento == Vector2.ZERO or bot.movimiento.normalized().dot(hacia_escudo) > -0.5:
			fallos.append("desfase %s: movimiento %s no se aparta del escudo" % [desfase, bot.movimiento])
		sala.free()
	return "; ".join(fallos)
