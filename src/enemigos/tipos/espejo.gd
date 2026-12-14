extends Centinela

func _init() -> void:
	tipo = &"espejo"

var _salto: float = DatosEnemigos.TELETRANSPORTE_INTERVALO

func _physics_process(delta: float) -> void:
	_salto -= delta
	if _salto <= 0 and aviso_restante <= 0 and salud.estados.factor_velocidad() > 0 and objetivo.camuflaje <= 0 and navegacion != null and salud.vida > 0:
		_salto = DatosEnemigos.TELETRANSPORTE_INTERVALO
		var angulo: float = Juego.rng.randf_range(0, TAU)
		for giro: int in range(4):
			var candidato: Vector2 = objetivo.global_position + Vector2.from_angle(angulo + giro * PI / 2) * DatosEnemigos.DISTANCIA_CENTINELA
			var lugar: Vector2 = navegacion.centro_libre(candidato)
			# V2-1: solo a un sitio libre y alcanzable (nunca la sala oculta ni pegado a la decoración).
			if lugar != Vector2.INF:
				lugar = Sala.libre_para(self, lugar)
			if lugar != Vector2.INF and AreaDano.visible_entre(self, lugar, objetivo.global_position):
				var antes: Vector2 = global_position
				global_position = lugar
				Efectos.disparar(&"enemigo_espejo_tp", get_parent(), antes)
				Efectos.disparar(&"enemigo_espejo_tp", get_parent(), lugar, Vector2.RIGHT, figura)
				break
	super(delta)


func preparar_aviso() -> void:
	super()
	Sonido.sfx(&"laser_carga", global_position, 1.2)


func atacar(direccion: Vector2) -> void:
	var laser: Peligro = crear_peligro(global_position)
	laser.forma = Peligro.Forma.LASER
	laser.segmento = _fin_aviso - global_position
	if laser.segmento.dot(direccion) <= 0:
		laser.free()
		return
	laser.radio = DatosEnemigos.LASER_ANCHO
	laser.aviso = 0
	laser.duracion = DatosEnemigos.LASER_DESTELLO
	get_parent().add_child(laser)
	Efectos.disparar(&"enemigo_espejo_laser", get_parent(), global_position, direccion, figura)

func esquiva(pos: Vector2) -> Vector2:
	return esquiva_linea(pos, DatosEnemigos.LASER_ANCHO)
