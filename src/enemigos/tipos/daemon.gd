extends Centinela

func _init() -> void:
	tipo = &"daemon"

## El Daemon huye del jugador (GDD): se aleja en línea recta rodeando muros y no se acerca si ya lo ve.
func rumbo_movimiento(distancia: float, ve_objetivo: bool) -> Vector2:
	if not ve_objetivo:
		return super(distancia, ve_objetivo)
	if distancia >= DatosEnemigos.DAEMON_HUIDA:
		return Vector2.ZERO
	var huida: Vector2 = objetivo.global_position.direction_to(global_position)
	if huida == Vector2.ZERO:
		huida = -frente
	for giro: float in DatosEnemigos.DAEMON_GIROS:
		var rumbo: Vector2 = huida.rotated(giro)
		if AreaDano.visible_entre(self, global_position, global_position + rumbo * DatosEnemigos.DISTANCIA_RODEO):
			return rumbo
	return Vector2.ZERO

func puede_atacar() -> bool:
	for i: int in range(invocados.size() - 1, -1, -1):
		if not is_instance_id_valid(invocados[i]) or instance_from_id(invocados[i]).is_queued_for_deletion():
			invocados.remove_at(i)
	return invocados.size() + refuerzos_pendientes < DatosEnemigos.INVOCADOS_MAX

func atacar(_direccion: Vector2) -> void:
	if puede_atacar():
		Efectos.disparar(&"enemigo_daemon", get_parent(), global_position, Vector2.UP, figura)
		for i: int in range(mini(DatosEnemigos.CRIAS, DatosEnemigos.INVOCADOS_MAX - invocados.size() - refuerzos_pendientes)):
			pedir_refuerzo(&"escaner", i)

func dibujar_aviso(color: Color, progreso: float) -> void:
	draw_arc(Vector2.ZERO, DatosEnemigos.RADIO + 5 * progreso, 0, TAU, 20, color, 2)

func esquiva(_pos: Vector2) -> Vector2:
	return Vector2.ZERO
