extends AccionClase

## V2-4 · Ruido blanco (Phreaker): zona de RUIDO_DURACION s delante de NULL donde los enemigos tienen Lag (cada RUIDO_TICK s)
## y sus disparos se desvían (las balas que salen de dentro o la cruzan, una vez cada una).

func ejecutar(jugador: Jugador) -> void:
	var zona: ZonaRuido = ZonaRuido.new()
	zona.jugador = jugador
	zona.radio = DatosPersonajes.RUIDO_RADIO * jugador.estadisticas.obtener(&"area")
	jugador.get_parent().add_child(zona)
	var delante: Vector2 = jugador.global_position + jugador.frente * DatosPersonajes.RUIDO_DISTANCIA
	zona.global_position = delante if AreaDano.visible_entre(jugador, jugador.global_position, delante) else jugador.global_position
	zona.pulso()
	Efectos.disparar(&"hab_ruido_blanco", jugador.get_parent(), zona.global_position, Vector2.UP, jugador.figura)


class ZonaRuido extends Node2D:
	var jugador: Jugador
	var radio: float = DatosPersonajes.RUIDO_RADIO
	var restante: float = DatosPersonajes.RUIDO_DURACION
	var _tick: float = DatosPersonajes.RUIDO_TICK
	## Balas desviadas (pruebas e informe).
	var desviadas: int = 0

	func _ready() -> void:
		z_index = DatosArte.Z_SUELO

	func _physics_process(delta: float) -> void:
		avanzar(delta)

	func avanzar(delta: float) -> void:
		restante -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick += DatosPersonajes.RUIDO_TICK
			pulso()
		desviar()
		queue_redraw()
		if restante <= 0.0:
			queue_free()

	## Lag a los enemigos de dentro.
	func pulso() -> void:
		if not is_instance_valid(jugador):
			return
		var onda: AreaDano = AreaDano.new()
		onda.radio = radio
		onda.golpe = Golpe.new(0.0, jugador)
		onda.golpe.agregar_estado(&"lag")
		add_child(onda)
		onda.golpear()
		onda.queue_free()

	## Las balas enemigas que salen de dentro o entran en la zona se desvían una vez.
	func desviar() -> void:
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
			var bala: Proyectil = nodo as Proyectil
			if bala == null or bala.has_meta(&"ruido"):
				continue
			var dentro: bool = bala.global_position.distance_to(global_position) <= radio
			var origen: Node2D = bala.golpe.origen as Node2D if bala.golpe != null and is_instance_valid(bala.golpe.origen) else null
			if origen != null and origen.global_position.distance_to(global_position) <= radio:
				dentro = true
			if not dentro:
				continue
			bala.set_meta(&"ruido", true)
			var angulo: float = Juego.rng.randf_range(DatosPersonajes.RUIDO_DESVIO_MIN, DatosPersonajes.RUIDO_DESVIO_MAX)
			bala.rumbo = bala.rumbo.rotated(angulo if Juego.rng.randf() < 0.5 else -angulo)
			desviadas += 1
			Efectos.disparar(&"ruido_desvia", get_parent(), bala.global_position, bala.rumbo)

	func _draw() -> void:
		var alfa: float = clampf(restante / DatosPersonajes.RUIDO_DURACION, 0.25, 1.0)
		draw_circle(Vector2.ZERO, radio, Color(Paleta.TINTA, 0.06 * alfa))
		var fase: float = fmod(restante * 3.0, 1.0)
		draw_arc(Vector2.ZERO, radio, 0.0, TAU, 40, Color(Paleta.TINTA, 0.45 * alfa), 1.5, true)
		draw_arc(Vector2.ZERO, radio * fase, 0.0, TAU, 32, Color(Paleta.XP, 0.3 * alfa * (1.0 - fase)), 1.0, true)
