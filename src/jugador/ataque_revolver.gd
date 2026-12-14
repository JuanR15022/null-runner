extends AccionClase

## V2.2 · Revólver (Overflow): bala rápida con críticos enormes (la pasiva «Desbordamiento» suma daño según la vida que le
## falta y daño de crítico: Jugador._crear_golpe → DatosPersonajes.riesgo). Modo "proyectil" como la pistola.

func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	for indice: int in range(cantidad):
		var desvio: float = (indice - (cantidad - 1) * 0.5) * DatosClases.SEPARACION_BALAS
		var bala: Proyectil = jugador._disparar(jugador.frente.rotated(desvio), float(jugador.datos_combate()["dano"]))
		bala.cambiar_sprite(&"bala_revolver")
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 1.8, 0.07)
	Efectos.disparar(&"arma_revolver", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)
