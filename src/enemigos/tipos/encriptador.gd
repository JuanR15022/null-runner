extends Centinela

func _init() -> void:
	tipo = &"encriptador"

func atacar(direccion: Vector2) -> void:
	for angulo: float in DatosEnemigos.ABANICO:
		disparar(direccion.rotated(angulo), DatosEnemigos.BALA_LENTA)
	Efectos.disparar(&"enemigo_encriptador", get_parent(), global_position + direccion * 8.0, direccion, figura)
	var charco: Peligro = crear_peligro(objetivo.global_position)
	charco.radio = DatosEnemigos.CHARCO_RADIO
	charco.duracion = DatosEnemigos.CHARCO_DURACION
	charco.golpe.dano = 0.0
	# V2.2: el charco es de escarcha (Lag) salvo en el Núcleo, donde el suelo se calienta y quema.
	var charco_estado: StringName = StringName(variante.get("charco", &"lag"))
	charco.golpe.agregar_estado(charco_estado, DatosEstados.QUEMADO_ATAQUE if charco_estado == &"quemado" else 0.0)
	get_parent().add_child(charco)
	Efectos.disparar(&"peligro_fuego" if charco_estado == &"quemado" else &"enemigo_encriptador_charco", get_parent(), objetivo.global_position)

func dibujar_aviso(color: Color, progreso: float) -> void:
	for angulo: float in DatosEnemigos.ABANICO:
		draw_line(Vector2.ZERO, _rumbo_ataque.rotated(angulo) * float(_datos["alcance"]), color, 1 + progreso)

func esquiva(pos: Vector2) -> Vector2:
	for angulo: float in DatosEnemigos.ABANICO:
		var eje: Vector2 = _rumbo_ataque.rotated(angulo)
		var diferencia: Vector2 = pos - global_position
		var lateral: Vector2 = eje.orthogonal()
		if diferencia.dot(eje) >= 0 and absf(diferencia.dot(lateral)) <= DatosClases.RADIO + DatosCombate.PROYECTIL_RADIO:
			return lateral if diferencia.dot(lateral) >= 0 else -lateral
	return Vector2.ZERO
