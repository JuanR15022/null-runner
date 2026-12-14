class_name Peligro
extends Node2D

enum Forma {CIRCULO, BALDOSA, LASER, ONDA}

var forma: Forma = Forma.CIRCULO
var objetivo: Jugador
var golpe: Golpe
var radio: float = DatosEnemigos.EXPLOSION_RADIO
var aviso: float = DatosEnemigos.EXPLOSION_AVISO
var duracion: float = 0.0
var repetir: bool = false
var segmento: Vector2 = Vector2.ZERO
var tiempo: float = 0.0
var _impactado: bool = false
## V2.2: estado que aplica (su color y su glifo en la telegrafía; &"" si ninguno).
var estado: StringName = &""

func _ready() -> void:
	add_to_group(&"peligros")
	if golpe != null and not golpe.estados.is_empty():
		estado = StringName(golpe.estados[0].get("id", &""))
	z_index = DatosArte.Z_SUELO
	self_modulate = DatosArte.hdr(DatosArte.AVISO_HDR)
	if repetir:
		Luces.crear(self, &"peligro", segmento * 0.5)

func _physics_process(delta: float) -> void:
	var anterior: float = tiempo
	tiempo += delta
	if anterior < aviso and tiempo >= aviso:
		match forma:
			Forma.CIRCULO:
				Fx.lanzar(get_parent(), &"explosion", global_position, Vector2.RIGHT, radio / DatosArte.EXPLOSION_RADIO)
				Efectos.disparar(&"peligro_explosion", get_parent(), global_position)
			Forma.LASER:
				Efectos.disparar(&"peligro_laser", get_parent(), global_position, segmento.normalized())
			Forma.BALDOSA:
				var es_hielo: bool = false
				if golpe != null:
					for efecto: Dictionary in golpe.estados:
						if efecto.get("id", &"") == &"lag":
							es_hielo = true
							break
				if not is_instance_valid(objetivo) or global_position.distance_squared_to(objetivo.global_position) <= 220.0 * 220.0:
					Efectos.disparar(&"peligro_hielo" if es_hielo else &"peligro_fuego", get_parent(), global_position)
			Forma.ONDA:
				Efectos.destello_luz(get_parent(), global_position, Paleta.ENEMIGO, 1.5, 1.1, 0.16)
	if tiempo >= aviso and not _impactado and is_instance_valid(objetivo) and amenaza(objetivo.global_position, anterior):
		var impacto: Golpe = golpe.copia()
		impacto.direccion = global_position.direction_to(objetivo.global_position)
		var antes: int = objetivo.salud.golpes_aplicados
		objetivo.salud.recibir(impacto)
		# Solo cuenta si el daño o el estado se aplicaron de verdad (no con invulnerabilidad).
		if objetivo.salud.golpes_aplicados != antes:
			_impactado = true
	if tiempo >= aviso + duracion:
		if repetir:
			tiempo = -DatosZonas.PELIGRO_REPOSO
			_impactado = false
		else:
			queue_free()
	queue_redraw()

func amenaza(pos: Vector2, anterior: float = -1.0) -> bool:
	if tiempo < 0.0 or _impactado:
		return false
	var local: Vector2 = to_local(pos)
	match forma:
		Forma.BALDOSA:
			return Rect2(-Vector2.ONE * radio, Vector2.ONE * radio * 2).has_point(local)
		Forma.LASER:
			return local.distance_to(Geometry2D.get_closest_point_to_segment(local, Vector2.ZERO, segmento)) <= radio + DatosClases.RADIO
		Forma.ONDA:
			if tiempo >= aviso:
				var borde: float = (tiempo - aviso) * DatosEnemigos.ONDA_VELOCIDAD
				var previo: float = maxf(0, anterior - aviso) * DatosEnemigos.ONDA_VELOCIDAD if anterior >= 0 else borde
				return local.length() <= borde + DatosClases.RADIO and local.length() >= previo - DatosClases.RADIO and AreaDano.visible_entre(self, global_position, pos)
	return local.length() <= radio and AreaDano.visible_entre(self, global_position, pos)

func esquiva(pos: Vector2) -> Vector2:
	if not amenaza(pos):
		return Vector2.ZERO
	if forma == Forma.LASER:
		var normal: Vector2 = segmento.normalized().orthogonal()
		return normal if normal.dot(pos - global_position) >= 0 else -normal
	var fuera: Vector2 = global_position.direction_to(pos)
	return Vector2.RIGHT if fuera == Vector2.ZERO else fuera

func _draw() -> void:
	if tiempo < 0:
		return
	var activo: bool = tiempo >= aviso
	var color: Color = Color(Paleta.ENEMIGO if estado == &"" else DibujoEstados.color(estado), 1.0 if activo else 0.5 + 0.35 * clampf(tiempo / maxf(aviso, 0.01), 0, 1))
	var relleno: Color = Color(color, 0.45 if activo else 0.12)
	if estado != &"":
		DibujoEstados.sello(self, estado, segmento * 0.5 if forma == Forma.LASER else Vector2.ZERO, color.a)
	match forma:
		Forma.LASER:
			draw_line(Vector2.ZERO, segmento, relleno, radio * 2)
			draw_line(Vector2.ZERO, segmento, color, radio if activo else 1.0)
		Forma.BALDOSA:
			var caja: Rect2 = Rect2(-Vector2.ONE * radio, Vector2.ONE * radio * 2)
			draw_rect(caja, relleno)
			draw_rect(caja, color, false, 1.5)
		_:
			var borde: float = maxf(1, (tiempo - aviso) * DatosEnemigos.ONDA_VELOCIDAD) if forma == Forma.ONDA and activo else radio
			draw_circle(Vector2.ZERO, borde, relleno)
			draw_arc(Vector2.ZERO, borde, 0, TAU, 48, color, 2.0)
