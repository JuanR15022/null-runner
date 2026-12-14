extends AccionClase

## Escopeta de paquetes (Script-Kiddie): abanico de perdigones de corto alcance. Multihilo añade perdigones.

func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = DatosArmas.ESCOPETA_PERDIGONES + maxi(0, roundi(jugador.estadisticas.obtener(&"proyectiles")) - 1)
	var abanico: float = deg_to_rad(DatosArmas.ESCOPETA_ABANICO)
	for indice: int in range(cantidad):
		var fraccion: float = float(indice) / (cantidad - 1) if cantidad > 1 else 0.5
		var rumbo: Vector2 = jugador.frente.rotated(lerpf(-abanico * 0.5, abanico * 0.5, fraccion))
		var perdigon: Proyectil = jugador._disparar(rumbo, float(jugador.datos_combate()["dano"]), DatosArmas.ESCOPETA_VELOCIDAD, DatosArmas.ESCOPETA_DURACION)
		perdigon.cambiar_sprite(&"perdigon")
	var fogonazo: AnimatedSprite2D = Fx.pegar(jugador, &"fogonazo_escopeta", jugador.frente)
	if fogonazo != null:
		fogonazo.position = jugador.frente * DatosArte.BOCA_CANON
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 3.5, 0.14)
	Efectos.disparar(&"arma_escopeta", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)
