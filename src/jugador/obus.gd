class_name Obus
extends Node2D

## V2.2 · Obús de la Artillera: vuela en arco (no choca con nada en el aire) hasta su destino y estalla en área. Con
## `rebotes` la explosión salta a 1/2/3 enemigos cercanos al MORTERO_REBOTE_FACTOR del daño. Todo el daño por AreaDano
## (Salud.recibir). Sin pantalla no crea sprite: el vuelo y la explosión funcionan igual.

var golpe: Golpe
var radio: float = DatosPersonajes.MORTERO_RADIO
var rebotes: int = 0
var origen: Vector2
var destino: Vector2
var vuelo: float = 0.2
var altura: float = DatosPersonajes.MORTERO_ALTURA
## Efecto de la explosión (receta de DatosEfectosPersonajes).
var receta: StringName = &"mortero_explota"
var _t: float = 0.0
var _sprite: AnimatedSprite2D


## Lanza un obús desde el jugador hacia `destino` (coordenadas globales) en la sala del jugador.
static func lanzar(jugador: Jugador, hasta: Vector2, impacto: Golpe, radio_explosion: float, saltos: int = 0) -> Obus:
	var obus: Obus = Obus.new()
	obus.golpe = impacto
	obus.radio = radio_explosion
	obus.rebotes = saltos
	obus.origen = jugador.global_position
	obus.destino = hasta
	obus.vuelo = maxf(DatosPersonajes.MORTERO_VUELO_MIN, obus.origen.distance_to(hasta) / DatosPersonajes.MORTERO_VELOCIDAD)
	obus.z_index = DatosArte.Z_BALAS
	jugador.get_parent().add_child(obus)
	obus.global_position = obus.origen
	return obus


## Punto al que apunta un arma de área: el enemigo visible más cercano dentro del cono de tiro o, si no hay, `alcance`
## delante; nunca detrás de una pared.
static func apuntar(jugador: Node2D, rumbo: Vector2, alcance: float, cono: float = DatosPersonajes.MORTERO_CONO) -> Vector2:
	var desde: Vector2 = jugador.global_position
	var mejor: float = alcance
	var punto: Vector2 = desde + rumbo * alcance
	for nodo: Node in jugador.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Node2D = nodo as Node2D
		var hacia: Vector2 = enemigo.global_position - desde
		var distancia: float = hacia.length()
		if distancia > mejor or distancia < 1.0 or absf(rumbo.angle_to(hacia)) > cono:
			continue
		if AreaDano.visible_entre(jugador, desde, enemigo.global_position):
			mejor = distancia
			punto = enemigo.global_position
	var mundo: World2D = jugador.get_world_2d()
	if mundo != null:
		var consulta: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(desde, punto, DatosCombate.MUNDO)
		var choque: Dictionary = mundo.direct_space_state.intersect_ray(consulta)
		if not choque.is_empty():
			punto = (choque["position"] as Vector2) - rumbo * 4.0
	return punto


func _ready() -> void:
	if Arte.graficos():
		var conjunto: SpriteFrames = Arte.frames(&"obus")
		if conjunto != null:
			_sprite = AnimatedSprite2D.new()
			_sprite.sprite_frames = conjunto
			_sprite.play()
			add_child(_sprite)


func _physics_process(delta: float) -> void:
	avanzar(delta)


## Un paso del vuelo; al llegar estalla (las pruebas lo llaman directo).
func avanzar(delta: float) -> void:
	_t += delta
	var k: float = clampf(_t / vuelo, 0.0, 1.0)
	global_position = origen.lerp(destino, k)
	if _sprite != null:
		_sprite.position = Vector2(0.0, -sin(k * PI) * altura)
		_sprite.rotation = (destino - origen).angle()
	queue_redraw()
	if k >= 1.0:
		estallar()


func estallar() -> void:
	if is_queued_for_deletion():
		return
	var padre: Node = get_parent()
	var alcanzados: Array[int] = _explosion(global_position, radio, golpe)
	if rebotes > 0:
		var ecos: Golpe = golpe.copia()
		ecos.dano *= DatosPersonajes.MORTERO_REBOTE_FACTOR
		var lista: Array[Node2D] = []
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
			var enemigo: Node2D = nodo as Node2D
			if not enemigo.get_instance_id() in alcanzados and enemigo.global_position.distance_to(global_position) <= DatosPersonajes.MORTERO_REBOTE_RADIO:
				lista.append(enemigo)
		lista.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
		for i: int in range(mini(rebotes, lista.size())):
			_explosion(lista[i].global_position, radio * 0.6, ecos)
	Efectos.disparar(receta, padre, global_position, Vector2.UP)
	Fx.lanzar(padre, &"explosion", global_position, Vector2.RIGHT, radio / DatosArte.EXPLOSION_RADIO)
	queue_free()


func _explosion(pos: Vector2, r: float, impacto: Golpe) -> Array[int]:
	var onda: AreaDano = AreaDano.new()
	onda.golpe = impacto
	onda.radio = r
	get_parent().add_child(onda)
	onda.global_position = pos
	onda.golpear()
	var ids: Array[int] = []
	ids.assign(onda._alcanzados.keys())
	onda.queue_free()
	return ids


func _draw() -> void:
	# Sombra en el suelo y el radio en el que va a caer (aviso legible, también sin sprite).
	var local: Vector2 = destino - global_position
	draw_arc(local, radio, 0.0, TAU, 20, Color(DatosPersonajes.COLOR[&"artillera"], 0.35), 1.0)
	if _sprite == null:
		var k: float = clampf(_t / vuelo, 0.0, 1.0)
		draw_circle(Vector2(0.0, -sin(k * PI) * altura), 3.0, DatosPersonajes.COLOR[&"artillera"])
