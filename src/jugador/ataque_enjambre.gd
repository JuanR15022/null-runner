extends AccionClase

## V2-4 · Enjambre (Daemonista): mientras se ataca, los procesos giran alrededor de NULL como una sierra (no disparan).
## Golpe en área casi completa (cuerpo a cuerpo: multihilo = más arco, perforar = más alcance, rebote = devuelve balas);
## el daño escala con los procesos presentes (DatosPersonajes.SIERRA_MINIMO como mínimo).

func ejecutar(jugador: Jugador) -> void:
	var factor: float = 1.0
	if jugador.procesos != null:
		jugador.procesos.activar_sierra()
		factor = jugador.procesos.factor_sierra()
	jugador.efecto_tajo = &""
	jugador._tajo(false, factor)
	Fx.pegar(jugador, &"sierra_procesos", jugador.frente, jugador.estadisticas.obtener(&"alcance") / DatosArmas.ARMAS[&"enjambre"]["alcance"])
	Efectos.disparar(&"arma_enjambre", jugador.get_parent(), jugador.global_position, jugador.frente)
