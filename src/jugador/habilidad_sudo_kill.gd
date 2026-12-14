extends AccionClase

## V2-4 · sudo kill (Daemonista): sacrifica un proceso, que salta al marcado (o al enemigo más cercano, o delante de NULL)
## y explota en grande; vuelve a los SUDO_REGRESO s. Sin procesos presentes no hay sacrificio: el enfriamiento se devuelve
## casi entero. Con la habilidad prestada a otra clase (sin procesos) explota igual.

func ejecutar(jugador: Jugador) -> void:
	var destino: Vector2 = objetivo(jugador)
	if jugador.procesos != null and not jugador.procesos.sacrificar(destino):
		jugador.habilidad_restante = DatosPersonajes.SUDO_REEMBOLSO
		return
	var area: AreaDano = AreaDano.new()
	area.radio = DatosPersonajes.SUDO_RADIO * jugador.estadisticas.obtener(&"area")
	area.golpe = jugador.mejoras.golpe_invocacion(DatosArmas.dano_habilidad(&"sudo_kill"))
	jugador.get_parent().add_child(area)
	area.global_position = destino
	area.golpear()
	area.queue_free()
	Efectos.disparar(&"hab_sudo_kill", jugador.get_parent(), destino, jugador.frente)


## Dónde explota: el marcado más cercano, si no el enemigo más cercano (a SUDO_ALCANCE) o delante de NULL.
static func objetivo(jugador: Jugador) -> Vector2:
	var blanco: Enemigo = null
	if jugador.procesos != null:
		blanco = jugador.procesos.marcado_cercano(jugador.global_position, DatosPersonajes.SUDO_ALCANCE)
	if blanco == null:
		blanco = jugador.mejoras.cercano(jugador.global_position, DatosPersonajes.SUDO_ALCANCE)
	if blanco != null:
		return blanco.global_position
	var delante: Vector2 = jugador.global_position + jugador.frente * DatosPersonajes.SUDO_DISTANCIA
	return delante if AreaDano.visible_entre(jugador, jugador.global_position, delante) else jugador.global_position
