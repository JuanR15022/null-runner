extends AccionClase

## Señuelo (Rootkit): un clon que atrae a los enemigos cercanos y explota al acabar (45 de daño en área).

func ejecutar(jugador: Jugador) -> void:
	var senuelo: Senuelo = Senuelo.new()
	senuelo.golpe = jugador._crear_golpe(DatosArmas.dano_habilidad(&"senuelo"))
	senuelo.radio = DatosArmas.SENUELO_RADIO * jugador.estadisticas.obtener(&"area")
	jugador.get_parent().add_child(senuelo)
	var destino: Vector2 = jugador.global_position + jugador.frente * DatosArmas.SENUELO_DISTANCIA
	var sitio: Vector2 = destino if AreaDano.visible_entre(jugador, jugador.global_position, destino) else jugador.global_position
	senuelo.global_position = Sala.libre_para(jugador, sitio, DatosClases.RADIO)
	Efectos.disparar(&"hab_senuelo", jugador.get_parent(), senuelo.global_position, Vector2.UP, jugador.figura)


class Senuelo extends Node2D:
	var golpe: Golpe
	var radio: float = DatosArmas.SENUELO_RADIO
	var restante: float = DatosArmas.SENUELO_DURACION

	var _figura: Figura

	func _ready() -> void:
		add_to_group(DatosArmas.GRUPO_SENUELOS)
		OrdenDibujo.preparar(self)
		_figura = Figura.crear(self, &"senuelo", DatosArte.PIE_JUGADOR)
		if _figura != null:
			_figura.aparecer()
		Luces.crear(self, &"objeto", Vector2.ZERO, Paleta.JUGADOR)

	func _physics_process(delta: float) -> void:
		restante -= delta
		queue_redraw()
		if restante <= 0.0:
			explotar()

	func explotar() -> void:
		if is_queued_for_deletion():
			return
		remove_from_group(DatosArmas.GRUPO_SENUELOS)
		var onda: AreaDano = AreaDano.new()
		onda.golpe = golpe
		onda.radio = radio
		add_child(onda)
		onda.golpear()
		Fx.lanzar(get_parent(), &"explosion", global_position, Vector2.RIGHT, radio / DatosArte.EXPLOSION_RADIO)
		Efectos.disparar(&"hab_senuelo_explota", get_parent(), global_position)
		queue_free()

	func _draw() -> void:
		var color: Color = Color(Paleta.JUGADOR, 0.45 + 0.3 * sin(restante * 12.0))
		if _figura != null:
			_figura.modulate.a = 0.7 + 0.3 * sin(restante * 12.0)
			return
		draw_circle(Vector2.ZERO, DatosClases.RADIO, Paleta.FONDO)
		draw_circle(Vector2.ZERO, DatosClases.RADIO, color, false, 2.0)
		draw_circle(Vector2.ZERO, 3.0, color)
