extends AccionClase

## V2-4 · Tono 2600 (Phreaker): pulso alrededor de NULL que aturde TONO_ATURDIDO s (sin daño) y devuelve las balas
## enemigas que hay dentro del radio. No es un ataque: sin la etiqueta «ataque» no gasta críticos garantizados ni
## dispara efectos de arma (como el Grito de guerra o el Ruido blanco).

func ejecutar(jugador: Jugador) -> void:
	var onda: AreaDano = AreaDano.new()
	onda.radio = DatosPersonajes.TONO_RADIO * jugador.estadisticas.obtener(&"area")
	onda.golpe = Golpe.new(DatosArmas.dano_habilidad(&"tono_2600"), jugador)
	onda.golpe.agregar_estado(&"aturdido", DatosPersonajes.TONO_ATURDIDO)
	onda.reflejo = DatosPersonajes.TONO_REFLEJO
	jugador.add_child(onda)
	onda.golpear()
	onda.queue_free()
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(1.24, 0.8), 0.16)
	Fx.pegar(jugador, &"tono_2600", Vector2.RIGHT, onda.radio / DatosPersonajes.FX_TONO_RADIO)
	Efectos.disparar(&"hab_tono_2600", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)
