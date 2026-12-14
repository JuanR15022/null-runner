extends AccionClase

## Látigo de datos (Rootkit): barrido de alcance medio que aplica Corrupto.

func ejecutar(jugador: Jugador) -> void:
	var corrupto: Array[Dictionary] = [{"id": &"corrupto", "duracion": DatosArmas.LATIGO_CORRUPTO}]
	jugador.efecto_tajo = &"latigo"
	jugador._tajo(false, 1.0, 1.0, corrupto)
	Efectos.disparar(&"arma_latigo", jugador.get_parent(), jugador.global_position + jugador.frente * 16.0, jugador.frente, jugador.figura)
