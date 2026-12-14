extends AccionClase

func ejecutar(jugador: Jugador) -> void:
	jugador.camuflaje = DatosClases.CAMUFLAJE_DURACION
	jugador._critico_camuflaje = true
	var minas: int = Mina.cantidad(jugador, 1)
	for indice: int in range(minas):
		var lado: Vector2 = jugador.frente.orthogonal() * DatosArmas.CADENA_SEPARACION * (indice - (minas - 1) * 0.5)
		Mina.crear(jugador, jugador.global_position + lado)
	Efectos.disparar(&"hab_camuflaje", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)
