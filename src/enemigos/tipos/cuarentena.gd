extends Enemigo

func _init() -> void:
	tipo = &"cuarentena"

var recorrido: float = 0.0
var impacto: bool = false

func preparar_aviso() -> void:
	recorrido = 0.0
	impacto = false

func dibujar_aviso(color: Color, progreso: float) -> void:
	draw_line(Vector2.ZERO, _rumbo_ataque * float(_datos["alcance"]), color, 2 + progreso)

func atacar(_direccion: Vector2) -> void:
	recorrido = _datos["alcance"]
	Efectos.disparar(&"enemigo_cuarentena_carga", get_parent(), global_position, _rumbo_ataque, figura)

func ataque_en_curso(delta: float, factor: float) -> bool:
	if recorrido <= 0 or _empuje != Vector2.ZERO:
		return false
	var paso: float = minf(recorrido, DatosEnemigos.CARGA_VELOCIDAD * delta * factor)
	var desde: Vector2 = global_position
	var choque: KinematicCollision2D = move_and_collide(_rumbo_ataque * paso)
	recorrido -= paso
	if choque != null:
		recorrido = 0.0
		salud.estados.aplicar(&"aturdido", DatosEnemigos.CARGA_ATURDIDO)
		Efectos.disparar(&"enemigo_cuarentena_choque", get_parent(), global_position, -_rumbo_ataque, figura)
	var cerca: Vector2 = desde
	if not desde.is_equal_approx(global_position):
		cerca = Geometry2D.get_closest_point_to_segment(objetivo.global_position, desde, global_position)
	if not impacto and cerca.distance_to(objetivo.global_position) <= DatosEnemigos.RADIO + DatosClases.RADIO and AreaDano.visible_entre(self, cerca, objetivo.global_position):
		impacto = true
		var golpe: Golpe = golpe_base()
		golpe.direccion = _rumbo_ataque
		objetivo.salud.recibir(golpe)
	return true

func esquiva(pos: Vector2) -> Vector2:
	return esquiva_linea(pos, DatosEnemigos.RADIO)
