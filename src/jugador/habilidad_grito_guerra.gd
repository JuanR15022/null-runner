extends AccionClase

## Grito de guerra (Rompehielos): provoca (todos los enemigos te persiguen), +30 % de armadura 4 s y onda de Lag.

func ejecutar(jugador: Jugador) -> void:
	jugador.modificar_temporal(&"grito_guerra", &"armadura", DatosArmas.GRITO_ARMADURA, DatosArmas.GRITO_DURACION)
	var onda: AreaDano = AreaDano.new()
	onda.golpe = Golpe.new(0.0, jugador)
	onda.golpe.agregar_estado(&"lag")
	onda.radio = DatosArmas.GRITO_RADIO * jugador.estadisticas.obtener(&"area")
	jugador.add_child(onda)
	onda.golpear()
	onda.queue_free()
	for enemigo: Enemigo in jugador.mejoras.enemigos():
		enemigo.alertar()
	Fx.pegar(jugador, &"grito", Vector2.RIGHT, onda.radio / DatosArte.GRITO_RADIO)
	Efectos.disparar(&"hab_grito_guerra", jugador.get_parent(), jugador.global_position, Vector2.RIGHT, jugador.figura)
