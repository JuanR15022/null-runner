extends Enemigo

func _init() -> void:
	tipo = &"glitch"

var _salto: float = 0.0
var _rumbo: Vector2
var _detonado: bool = false

func rumbo_movimiento(distancia: float, ve_objetivo: bool) -> Vector2:
	_salto -= get_physics_process_delta_time()
	if _salto <= 0:
		_salto = DatosEnemigos.SALTO_TIEMPO
		_rumbo = super.rumbo_movimiento(distancia, ve_objetivo)
		if ve_objetivo:
			_rumbo = _rumbo.rotated(Juego.rng.randf_range(-DatosEnemigos.SALTO_ANGULO, DatosEnemigos.SALTO_ANGULO))
		if figura != null:
			figura.estela(Paleta.ENEMIGO)
		if is_inside_tree() and _detectado:
			Efectos.disparar(&"enemigo_glitch_salto", get_parent(), global_position)
	return _rumbo if _salto > DatosEnemigos.SALTO_TIEMPO * DatosEnemigos.SALTO_PAUSA else Vector2.ZERO

func dibujar_aviso(color: Color, progreso: float) -> void:
	draw_arc(Vector2.ZERO, DatosEnemigos.EXPLOSION_RADIO, 0, TAU, 36, color, 1 + progreso)

func atacar(direccion: Vector2) -> void:
	_detonado = true
	Efectos.disparar(&"enemigo_glitch_explota", get_parent(), global_position)
	atacar_area(direccion, DatosEnemigos.EXPLOSION_RADIO)
	salud.recibir(Golpe.new(salud.maxima() * DatosEnemigos.DANO_AUTODESTRUCCION))

func _al_morir(golpe: Golpe) -> void:
	if not _detonado:
		var bomba: Peligro = crear_peligro(global_position)
		get_parent().add_child.call_deferred(bomba)
	super(golpe)

func esquiva(pos: Vector2) -> Vector2:
	return global_position.direction_to(pos) if global_position.distance_to(pos) <= DatosEnemigos.EXPLOSION_RADIO else Vector2.ZERO
