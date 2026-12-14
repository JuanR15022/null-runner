extends AccionClase

## Guanteletes (Rompehielos): golpes cortos y rápidos; el cuarto de cada serie hace el doble y empuja más.

var serie: int = 0
## V2.5: un ataque repetido (eco, fork fantasma) copia el último golpe real sin avanzar la serie. Antes el fantasma
## contaba como golpe y se quedaba siempre el cuarto (fuerte, a la espalda y al 40 %): la legendaria hacía menos daño
## de frente que la común.
var _ultimo_fuerte: bool = false


func ejecutar(jugador: Jugador) -> void:
	jugador.efecto_tajo = &""
	var fuerte: bool = _ultimo_fuerte
	if not jugador.ataque_repetido:
		serie += 1
		fuerte = serie >= DatosArmas.GUANTES_CUARTO
		if fuerte:
			serie = 0
		_ultimo_fuerte = fuerte
	if fuerte:
		jugador._tajo(false, DatosArmas.GUANTES_FACTOR, DatosArmas.GUANTES_EMPUJE)
	else:
		jugador._tajo()
	# El puño golpea delante, donde se apunta.
	var efecto: AnimatedSprite2D = Fx.pegar(jugador, &"golpe_guantelete_fuerte" if fuerte else &"golpe_guantelete", jugador.frente)
	if efecto != null:
		efecto.position = jugador.frente * jugador.estadisticas.obtener(&"alcance") * 0.6
	Efectos.disparar(&"arma_guanteletes_fuerte" if fuerte else &"arma_guanteletes", jugador.get_parent(), jugador.global_position + jugador.frente * 14.0, jugador.frente, jugador.figura)
