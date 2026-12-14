extends AccionClase

## V2-4 · Consola (Daemonista): orden lenta que daña poco y MARCA al blanco (DatosPersonajes.MARCA_DURACION); los procesos
## de la pasiva concentran su fuego en el marcado. Proyectil: multihilo, perforar y rebote como la pistola.

func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	for indice: int in range(cantidad):
		var desvio: float = (indice - (cantidad - 1) * 0.5) * DatosClases.SEPARACION_BALAS
		var orden: Proyectil = jugador._disparar(jugador.frente.rotated(desvio), float(jugador.datos_combate()["dano"]))
		orden.golpe.etiquetas.append(&"marca")
		orden.cambiar_sprite(&"orden_consola")
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 1.4, 0.08)
	Efectos.disparar(&"arma_consola", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)
