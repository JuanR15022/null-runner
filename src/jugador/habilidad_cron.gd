extends AccionClase

## V2-4 · cron (Daemonista): lanza CRON_PROCESOS procesos kamikaze en abanico que buscan al marcado (o al más cercano) y
## explotan. Cuentan como invocaciones (botnet y Enjambre les aplican).

func ejecutar(jugador: Jugador) -> void:
	var dano: float = DatosArmas.dano_habilidad(&"cron")
	var cantidad: int = DatosPersonajes.CRON_PROCESOS
	for indice: int in range(cantidad):
		var fraccion: float = float(indice) / (cantidad - 1) - 0.5 if cantidad > 1 else 0.0
		var rumbo: Vector2 = jugador.frente.rotated(fraccion * DatosPersonajes.CRON_ABANICO * 2.0)
		ProcesoKamikaze.crear(jugador, jugador.global_position + rumbo * DatosClases.RADIO, rumbo, dano)
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(0.86, 1.18), 0.14)
	Efectos.disparar(&"hab_cron", jugador.get_parent(), jugador.global_position, jugador.frente, jugador.figura)
