extends AccionClase

## Martillo (Rompehielos): golpe lento en arco que aturde y suelta una onda en área alrededor del impacto.

func ejecutar(jugador: Jugador) -> void:
	var aturdir: Array[Dictionary] = [{"id": &"aturdido", "duracion": DatosArmas.MARTILLO_ATURDIDO}]
	jugador._tajo(false, 1.0, 1.0, aturdir)
	var onda: AreaDano = AreaDano.new()
	onda.radio = DatosArmas.MARTILLO_ONDA_RADIO * jugador.estadisticas.obtener(&"area")
	onda.golpe = jugador._crear_golpe(float(jugador.datos_combate()["dano"]) * DatosArmas.MARTILLO_ONDA_FACTOR)
	jugador.add_child(onda)
	onda.position = jugador.frente * jugador.estadisticas.obtener(&"alcance") * 0.5
	onda.golpear()
	onda.queue_free()
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(1.28, 0.74), 0.18)
	Fx.lanzar(jugador.get_parent(), &"onda_martillo", onda.global_position, Vector2.RIGHT, onda.radio / DatosArte.MARTILLO_ONDA_RADIO)
	Efectos.disparar(&"arma_martillo", jugador.get_parent(), onda.global_position, jugador.frente)
