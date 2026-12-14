extends AccionClase

## V2.2 · Doble o nada (Overflow): paga DOBLE_COSTE de la vida actual (por Salud.recibir; nunca la mata) y lanza una
## moneda con Juego.rng. Gana (DOBLE_PROBABILIDAD + Martingala tras cada derrota): +DOBLE_GANA_DANO de daño y
## +DOBLE_GANA_CRITICO de crítico DOBLE_DURACION s. Pierde: solo +DOBLE_PIERDE_DANO. Martingala se reinicia al ganar.

const FUENTE: StringName = &"doble_o_nada"

## Resultado de la última tirada (pruebas e informe): true = ganó.
var ultimo_gano: bool = false
var derrotas_seguidas: int = 0


func ejecutar(jugador: Jugador) -> void:
	var coste: float = minf(jugador.salud.vida * DatosPersonajes.DOBLE_COSTE, maxf(0.0, jugador.salud.vida - 1.0))
	if coste > 0.0:
		var pago: Golpe = Golpe.new(coste, jugador)
		pago.etiquetas.append(&"periodico")
		pago.etiquetas.append(FUENTE)
		pago.perforacion = 1.0
		jugador.salud.recibir(pago)
	ultimo_gano = Juego.rng.randf() < probabilidad(jugador)
	jugador.estadisticas.quitar(FUENTE)
	if ultimo_gano:
		derrotas_seguidas = 0
		jugador.modificar_temporal(FUENTE, &"dano", DatosPersonajes.DOBLE_GANA_DANO, DatosPersonajes.DOBLE_DURACION)
		jugador.modificar_temporal(FUENTE, &"critico", DatosPersonajes.DOBLE_GANA_CRITICO, DatosPersonajes.DOBLE_DURACION)
	else:
		derrotas_seguidas += 1
		jugador.modificar_temporal(FUENTE, &"dano", DatosPersonajes.DOBLE_PIERDE_DANO, DatosPersonajes.DOBLE_DURACION)
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(0.9, 1.18), 0.14)
	Fx.pegar(jugador, &"moneda_doble", Vector2.RIGHT, 1.4)
	Efectos.disparar(&"hab_doble_gana" if ultimo_gano else &"hab_doble_pierde", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)


## Probabilidad de ganar: la base más Martingala por cada derrota seguida (tope 0,9).
func probabilidad(jugador: Jugador) -> float:
	return minf(0.9, DatosPersonajes.DOBLE_PROBABILIDAD + derrotas_seguidas * jugador.gestor.valor(&"martingala"))
