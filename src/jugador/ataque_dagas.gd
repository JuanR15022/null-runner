extends AccionClase

func ejecutar(jugador: Jugador) -> void:
	jugador._tajo(true)
	jugador._golpes_dagas = roundi(jugador.estadisticas.obtener(&"golpes_dagas")) - 1
	jugador._intervalo_dagas = DatosClases.DAGAS_INTERVALO
	Efectos.disparar(&"arma_dagas", jugador.get_parent(), jugador.global_position + jugador.frente * 10.0, jugador.frente, jugador.figura)
