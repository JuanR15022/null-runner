extends Escaner

func _init() -> void:
	tipo = &"cortafuegos"


func atacar(direccion: Vector2) -> void:
	atacar_area(direccion, _datos["alcance"], DatosEnemigos.MORDIDA_ARCO)
	Efectos.disparar(&"enemigo_cortafuegos", get_parent(), global_position + direccion * 12.0, direccion, figura)

func orientarse(hacia: Vector2, delta: float) -> void:
	frente = Vector2.from_angle(rotate_toward(frente.angle(), hacia.angle(), DatosEnemigos.ESCUDO_GIRO * delta))
	queue_redraw()

func puede_atacar() -> bool:
	return frente.dot(global_position.direction_to(objetivo.global_position)) > cos(DatosEnemigos.MORDIDA_ARCO / 2)

func bloquea(golpe: Golpe) -> bool:
	return not golpe.etiquetas.has(&"periodico") and golpe.direccion.dot(frente) < 0.0

func _draw() -> void:
	super()
	draw_arc(Vector2.ZERO, DatosEnemigos.RADIO + 2, frente.angle() - PI / 2, frente.angle() + PI / 2, 16, Color.ORANGE, 3)
