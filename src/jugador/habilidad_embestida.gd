extends AccionClase

func ejecutar(jugador: Jugador) -> void:
	jugador._embestida_restante = DatosClases.EMBESTIDA_DURACION
	jugador._direccion_impulso = jugador.frente
	jugador._embestida = AreaDano.new()
	jugador._embestida.radio = DatosClases.EMBESTIDA_RADIO * jugador.estadisticas.obtener(&"area")
	jugador._embestida.rumbo = jugador.frente
	jugador._embestida.golpe = jugador._crear_golpe(DatosArmas.dano_habilidad(&"embestida"))
	jugador._embestida.golpe.estados.append({"id": &"aturdido", "duracion": DatosClases.EMBESTIDA_ATURDIDO})
	jugador.add_child(jugador._embestida)
	Efectos.disparar(&"hab_embestida", jugador.get_parent(), jugador.global_position, jugador.frente, jugador.figura)
