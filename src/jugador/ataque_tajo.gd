extends AccionClase

func ejecutar(jugador: Jugador) -> void:
	jugador._tajo()
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(1.18, 0.86), 0.12)
	Efectos.disparar(&"arma_hacha", jugador.get_parent(), jugador.global_position + jugador.frente * 12.0, jugador.frente)
