extends AccionClase

## Cadena de minas (Rootkit): 3 minas en línea hacia delante; al explotar una saltan las vecinas.

func ejecutar(jugador: Jugador) -> void:
	var minas: int = Mina.cantidad(jugador, DatosArmas.CADENA_MINAS)
	for indice: int in range(minas):
		var destino: Vector2 = jugador.global_position + jugador.frente * DatosArmas.CADENA_SEPARACION * (indice + 1)
		if not AreaDano.visible_entre(jugador, jugador.global_position, destino):
			break
		Mina.crear(jugador, destino, true)
	Efectos.disparar(&"hab_cadena_minas", jugador.get_parent(), jugador.global_position, jugador.frente, jugador.figura)
