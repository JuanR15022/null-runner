extends AccionClase

## ssh (Script-Kiddie): teletransporte hacia donde apuntas (se detiene en las paredes) y deja una bomba lógica
## en el punto de salida que estalla poco después.

func ejecutar(jugador: Jugador) -> void:
	var origen: Vector2 = jugador.global_position
	var bomba: BombaLogica = BombaLogica.new()
	bomba.golpe = jugador._crear_golpe(DatosArmas.dano_habilidad(&"ssh"))
	bomba.radio = DatosArmas.SSH_BOMBA_RADIO * jugador.estadisticas.obtener(&"area")
	jugador.get_parent().add_child(bomba)
	bomba.global_position = origen
	jugador.move_and_collide(jugador.frente * DatosArmas.SSH_DISTANCIA)
	Efectos.disparar(&"hab_ssh", jugador.get_parent(), origen, jugador.frente)
	Efectos.particulas(&"dash", jugador.global_position)
	Efectos.destello_luz(jugador.get_parent(), jugador.global_position, Paleta.JUGADOR, 1.6, 1.4, 0.18)
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(0.78, 1.28), 0.16)
	Fx.lanzar(jugador.get_parent(), &"marca_ssh", jugador.global_position)


class BombaLogica extends Node2D:
	var golpe: Golpe
	var radio: float = DatosArmas.SSH_BOMBA_RADIO
	var restante: float = DatosArmas.SSH_BOMBA_RETARDO
	var _figura: Figura

	func _ready() -> void:
		_figura = Figura.crear(self, &"bomba_logica", 3.0)
		if _figura != null:
			_figura.aparecer()
		Luces.crear(self, &"peligro", Vector2.ZERO, Paleta.JUGADOR)

	func _physics_process(delta: float) -> void:
		restante -= delta
		queue_redraw()
		if restante > 0.0:
			return
		var onda: AreaDano = AreaDano.new()
		onda.golpe = golpe
		onda.radio = radio
		add_child(onda)
		onda.golpear()
		Fx.lanzar(get_parent(), &"explosion", global_position, Vector2.RIGHT, radio / DatosArte.EXPLOSION_RADIO)
		Efectos.disparar(&"hab_ssh_explota", get_parent(), global_position)
		queue_free()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radio * (1.0 - restante / DatosArmas.SSH_BOMBA_RETARDO), 0, TAU, 24, Color(Paleta.JUGADOR, 0.5), 1.0)
		if _figura == null:
			draw_rect(Rect2(-3, -3, 6, 6), Paleta.JUGADOR)
