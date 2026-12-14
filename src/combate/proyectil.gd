class_name Proyectil
extends Area2D

var _inicio: Vector2
var rumbo: Vector2
var rapidez: float
var golpe: Golpe
var bando_jugador: bool
var _restante: float = DatosCombate.PROYECTIL_DURACION
var _agotado: bool = false
var perforaciones: int = 0
var rebotes: int = 0
var _alcanzados: Array[int] = []
var _redireccionado: bool = false
var radio: float = DatosCombate.PROYECTIL_RADIO
## Latencia cero: bono de daño según la distancia recorrida (hasta LATENCIA_DISTANCIA).
var bono_distancia: float = 0.0
## Sprite de la bala (vacío = el de su bando); gira hacia donde va y brilla con material aditivo HDR (sin luz real).
var sprite_id: StringName = &""
var _sprite: AnimatedSprite2D
static var _aditivo: ShaderMaterial
## V2.2 (rendimiento): formas de colisión compartidas por radio (antes una CircleShape2D nueva por bala) y la consulta
## de rayo de cada bala, reutilizada en cada paso de física (antes un objeto y un array nuevos por bala y fotograma).
static var _formas: Dictionary[float, CircleShape2D] = {}
var _rayo: PhysicsRayQueryParameters2D
var _rayo_excluye: bool = false
static var _sin_excluir: Array[RID] = []
## V2-5: tope de balas enemigas a la vez (lo fija la sala según el modo; 0 = sin tope). Las de los jefes no cuentan.
static var tope_enemigas: int = 0


func configurar(pos: Vector2, direccion: Vector2, velocidad: float, impacto: Golpe, aliado: bool, duracion: float = DatosCombate.PROYECTIL_DURACION) -> void:
	_inicio = pos
	_restante = duracion
	rumbo = direccion.normalized()
	rapidez = velocidad
	golpe = impacto
	bando_jugador = aliado


func _ready() -> void:
	global_position = _inicio
	var forma: CollisionShape2D = CollisionShape2D.new()
	forma.shape = forma_circulo(radio)
	add_child(forma)
	collision_layer = DatosCombate.GOLPES_JUGADOR if bando_jugador else DatosCombate.GOLPES_ENEMIGOS
	var objetivos: int = DatosCombate.ENEMIGOS if bando_jugador else DatosCombate.JUGADOR
	collision_mask = DatosCombate.MUNDO | objetivos
	monitorable = false
	body_entered.connect(_contacto_area)
	if not bando_jugador:
		if tope_enemigas > 0 and not (golpe != null and is_instance_valid(golpe.origen) and golpe.origen is Jefe) and get_tree().get_node_count_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS) >= tope_enemigas:
			retirar()
			return
		add_to_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS)
	z_index = DatosArte.Z_BALAS
	cambiar_sprite(sprite_id)


func _physics_process(delta: float) -> void:
	if _agotado:
		return
	_restante -= delta
	_redireccionado = false
	if _sprite != null:
		_sprite.rotation = rumbo.angle()
	var destino: Vector2 = global_position + rumbo * rapidez * delta
	var rayo: PhysicsRayQueryParameters2D = _consulta(global_position, destino)
	var ignorados: Array[RID] = _sin_excluir
	while true:
		var contacto: Dictionary = get_world_2d().direct_space_state.intersect_ray(rayo)
		if contacto.is_empty():
			global_position = destino
			break
		var cuerpo: Node2D = contacto["collider"] as Node2D
		if not (cuerpo is Enemigo or cuerpo is Jugador) and rebotes > 0 and contacto["normal"] != Vector2.ZERO:
			# Fase 8R: una bala que rebota también golpea la grieta (con Rebote el bot no podía romperla y se atascaba).
			if bando_jugador:
				Interactuable.golpear_grietas(get_tree(), contacto["position"], DatosCombate.PROYECTIL_RADIO, false)
			rebotes -= 1
			rumbo = rumbo.bounce(contacto["normal"])
			global_position = contacto["position"] + rumbo * DatosCombate.PROYECTIL_RADIO
			Efectos.disparar(&"proyectil_rebote", get_parent(), contacto["position"], rumbo)
			break
		if not (cuerpo is Enemigo or cuerpo is Jugador):
			if bando_jugador:
				Interactuable.golpear_grietas(get_tree(), contacto["position"], DatosCombate.PROYECTIL_RADIO, false)
			Efectos.disparar(&"proyectil_pared", get_parent(), contacto["position"], -rumbo)
			retirar()
			break
		var anterior: Vector2 = global_position
		global_position = contacto["position"]
		_impactar(cuerpo)
		if _agotado or _redireccionado:
			break
		global_position = anterior
		if ignorados.is_empty():
			ignorados = []
		ignorados.append(contacto["rid"])
		rayo.exclude = ignorados
		_rayo_excluye = true
	if _restante <= 0.0:
		retirar()


## Forma de colisión circular compartida para un radio (las balas no la cambian después de crearse).
static func forma_circulo(r: float) -> CircleShape2D:
	if not _formas.has(r):
		var figura: CircleShape2D = CircleShape2D.new()
		figura.radius = r
		_formas[r] = figura
	return _formas[r]


## Consulta de rayo de esta bala para el tramo `desde` → `hasta` (la misma de siempre, sin exclusiones al empezar).
func _consulta(desde: Vector2, hasta: Vector2) -> PhysicsRayQueryParameters2D:
	if _rayo == null:
		_rayo = PhysicsRayQueryParameters2D.new()
		_rayo.hit_from_inside = true
	_rayo.from = desde
	_rayo.to = hasta
	_rayo.collision_mask = collision_mask
	if _rayo_excluye:
		_rayo.exclude = _sin_excluir
		_rayo_excluye = false
	return _rayo


func _contacto_area(cuerpo: Node2D) -> void:
	if rebotes > 0 and not (cuerpo is Enemigo or cuerpo is Jugador):
		return # La normal de la pared se calcula en el raycast.
	_impactar(cuerpo)

func retirar() -> void:
	_agotado = true
	queue_free()


func _impactar(cuerpo: Node2D) -> void:
	if _agotado:
		return
	if not (cuerpo is Enemigo or cuerpo is Jugador):
		if rebotes == 0:
			retirar()
		return
	var id: int = cuerpo.get_instance_id()
	if id in _alcanzados:
		return
	var salud_objetivo: Salud = cuerpo.get("salud") as Salud
	if salud_objetivo.vida <= 0.0 or salud_objetivo.invulnerable:
		return
	# V2-3 (consumible humo): las balas atraviesan a NULL mientras dura (el cuerpo a cuerpo sí le da).
	if cuerpo is Jugador and (cuerpo as Jugador).humo > 0.0:
		return
	_alcanzados.append(id)
	golpe.direccion = rumbo
	if cuerpo is Enemigo and (cuerpo as Enemigo).bloquea_golpe(golpe):
		var bloqueador: Enemigo = cuerpo as Enemigo
		Efectos.disparar(&"escudo_bloquea", get_parent(), global_position, -rumbo)
		if bloqueador.figura != null:
			bloqueador.figura.temblar(2.0, 0.12)
		retirar()
		return
	var impacto: Golpe = golpe
	if bono_distancia > 0.0:
		impacto = golpe.copia()
		impacto.dano *= 1.0 + bono_distancia * minf(1.0, _inicio.distance_to(global_position) / DatosExploits.LATENCIA_DISTANCIA)
	salud_objetivo.recibir(impacto)
	if perforaciones > 0:
		perforaciones -= 1
		return
	if rebotes > 0 and is_instance_valid(golpe.origen) and golpe.origen is Jugador:
		var jugador: Jugador = golpe.origen as Jugador
		var vecino: Enemigo = jugador.mejoras.cercano(cuerpo.global_position, DatosExploits.REBOTE_RADIO, _alcanzados)
		if vecino != null:
			rebotes -= 1
			rumbo = global_position.direction_to(vecino.global_position)
			_redireccionado = true
			return
	retirar()

func reflejar(origen: Jugador, factor: float) -> void:
	if _agotado:
		return
	Efectos.disparar(&"proyectil_reflejo", get_parent(), global_position, -rumbo)
	retirar()
	var devuelto: Proyectil = Proyectil.new()
	devuelto.configurar(global_position, -rumbo, rapidez, Golpe.new(golpe.dano * factor, origen), true)
	get_parent().add_child.call_deferred(devuelto)


## Cambia el sprite de la bala (perdigón, bala de jefe...). Si no carga, se dibuja el marcador.
func cambiar_sprite(id: StringName) -> void:
	sprite_id = id
	if not is_inside_tree():
		return
	var elegido: StringName = id if id != &"" else (&"bala_jugador" if bando_jugador else &"bala_enemiga")
	var conjunto: SpriteFrames = Arte.frames(elegido)
	if conjunto == null:
		return
	if _sprite == null:
		_sprite = AnimatedSprite2D.new()
		add_child(_sprite)
		if Efectos.activados():
			_sprite.material = Proyectil.material_aditivo()
	_sprite.sprite_frames = conjunto
	_sprite.rotation = rumbo.angle()
	_sprite.play()
	queue_redraw()


## Material aditivo compartido por todas las balas.
static func material_aditivo() -> ShaderMaterial:
	if _aditivo == null:
		var shader: Shader = load("res://assets/shaders/aditivo.gdshader") as Shader
		if shader == null:
			return null
		_aditivo = ShaderMaterial.new()
		_aditivo.shader = shader
		_aditivo.set_shader_parameter(&"brillo", DatosArte.BALA_HDR)
	return _aditivo


func _draw() -> void:
	if _sprite != null:
		_sprite.rotation = rumbo.angle()
		return
	var color: Color = Paleta.JUGADOR if bando_jugador else Paleta.ENEMIGO
	draw_line(-rumbo * 7.0, Vector2.ZERO, color * Color(1, 1, 1, 0.45), 2.4)
	draw_circle(Vector2.ZERO, radio, color)
