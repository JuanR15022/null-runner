extends Enemigo

func _init() -> void:
	tipo = &"guardia_kernel"

func dibujar_aviso(color: Color, progreso: float) -> void:
	draw_arc(Vector2.ZERO, _datos["alcance"], 0, TAU, 48, color, 1 + progreso)

func atacar(_direccion: Vector2) -> void:
	var onda: Peligro = crear_peligro(global_position)
	onda.forma = Peligro.Forma.ONDA
	onda.radio = _datos["alcance"]
	onda.aviso = 0
	onda.duracion = onda.radio / DatosEnemigos.ONDA_VELOCIDAD
	get_parent().add_child(onda)
	Efectos.disparar(&"enemigo_guardia", get_parent(), global_position, Vector2.RIGHT, figura)
