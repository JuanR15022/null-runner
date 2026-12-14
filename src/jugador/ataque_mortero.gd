extends AccionClase

## V2.2 · Mortero (Artillera): obús en arco que estalla en área al llegar al primer enemigo de la línea de tiro (o a
## DatosPersonajes.MORTERO_ALCANCE). Modo "proyectil": multihilo = más obuses en abanico; perforar = +15 % de radio por
## nivel; rebote = la explosión salta a 1/2/3 enemigos cercanos. Pasiva «Asentada»: quieta, sus obuses pegan más.

func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	var factor: float = factor_asentada(jugador)
	var radio: float = radio_explosion(jugador)
	var saltos: int = jugador.gestor.nivel(&"rebote")
	for indice: int in range(cantidad):
		var rumbo: Vector2 = jugador.frente.rotated((indice - (cantidad - 1) * 0.5) * DatosPersonajes.MORTERO_ABANICO)
		var destino: Vector2 = Obus.apuntar(jugador, rumbo, DatosPersonajes.MORTERO_ALCANCE)
		Obus.lanzar(jugador, destino, jugador._crear_golpe(float(jugador.datos_combate()["dano"]) * factor), radio, saltos)
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 2.2, 0.1)
	Efectos.disparar(&"arma_mortero", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)


## +ASENTADA_DANO si la Artillera está quieta al disparar.
static func factor_asentada(jugador: Jugador) -> float:
	return 1.0 + (DatosPersonajes.ASENTADA_DANO if jugador.velocity.length() < DatosPersonajes.ASENTADA_UMBRAL else 0.0)


## Radio de la explosión con área, perforar (+15 % por nivel) y Carga hueca.
static func radio_explosion(jugador: Jugador) -> float:
	var extra: float = jugador.gestor.nivel(&"perforar") * DatosExploits.PERFORAR_ALCANCE + jugador.gestor.valor(&"carga_hueca")
	return DatosPersonajes.MORTERO_RADIO * jugador.estadisticas.obtener(&"area") * (1.0 + extra)
