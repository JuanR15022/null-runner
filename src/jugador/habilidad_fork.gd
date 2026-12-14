extends AccionClase

func ejecutar(jugador: Jugador) -> void:
	var arco: float = deg_to_rad(DatosClases.FORK_ARCO)
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles_fork")))
	for indice: int in range(cantidad):
		var fraccion: float = float(indice) / (cantidad - 1) if cantidad > 1 else 0.5
		jugador._disparar(jugador.frente.rotated(lerpf(-arco * 0.5, arco * 0.5, fraccion)), DatosArmas.dano_habilidad(&"fork"))
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 3.5, 0.14)
	Fx.pegar(jugador, &"fogonazo_escopeta", jugador.frente)
	Efectos.disparar(&"hab_fork", jugador.get_parent(), jugador.global_position, jugador.frente)
