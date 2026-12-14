extends AccionClase

func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	for indice: int in range(cantidad):
		var desvio: float = (indice - (cantidad - 1) * 0.5) * DatosClases.SEPARACION_BALAS
		jugador._disparar(jugador.frente.rotated(desvio), jugador._datos["dano"])
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 1.8, 0.08)
	Efectos.disparar(&"arma_pistola", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)
