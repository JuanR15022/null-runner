class_name AreaDano
extends Area2D

var golpe: Golpe
var radio: float
var rumbo: Vector2 = Vector2.RIGHT
var arco: float = TAU
var bando_jugador: bool = true
var usa_espalda: bool = false
var factor_espalda: float = DatosClases.DAGAS_ESPALDA_FACTOR
var reflejo: float = 0.0
var _alcanzados: Dictionary[int, bool] = {}


func _ready() -> void:
	collision_layer = DatosCombate.GOLPES_JUGADOR if bando_jugador else DatosCombate.GOLPES_ENEMIGOS
	collision_mask = 0
	monitoring = false
	monitorable = false


func golpear() -> int:
	var grupo: StringName = DatosCombate.GRUPO_ENEMIGOS if bando_jugador else DatosCombate.GRUPO_JUGADOR
	var limite: float = radio * radio
	var semiarco: float = arco * 0.5
	var impactos: int = 0
	for nodo: Node in get_tree().get_nodes_in_group(grupo):
		var objetivo: Node2D = nodo as Node2D
		var id: int = objetivo.get_instance_id()
		var diferencia: Vector2 = objetivo.global_position - global_position
		if _alcanzados.has(id) or diferencia.length_squared() > limite:
			continue
		var direccion: Vector2 = diferencia.normalized() if diferencia != Vector2.ZERO else rumbo
		# Un área de círculo completo no mira el ángulo: angle_to da π en float32 (un pelo más que TAU / 2 en float64)
		# y dejaba fuera al blanco que quedaba justo detrás del centro (la onda del martillo con Centinela).
		if (arco < TAU and absf(rumbo.angle_to(direccion)) > semiarco) or not visible_entre(self, global_position, objetivo.global_position):
			continue
		_alcanzados[id] = true
		var impacto: Golpe = golpe.copia()
		impacto.direccion = direccion
		if usa_espalda:
			var frente: Vector2 = objetivo.get("frente")
			if frente.dot(direccion) > DatosClases.DAGAS_ESPALDA_UMBRAL:
				impacto.dano *= factor_espalda
		var salud_objetivo: Salud = objetivo.get("salud") as Salud
		if salud_objetivo.recibir(impacto) > 0.0:
			impactos += 1
	if bando_jugador and golpe.origen is Jugador:
		# Las grietas de pared (GDD §14.2): los golpes cuentan y las explosiones (área completa) las rompen.
		Interactuable.golpear_grietas(get_tree(), global_position, radio, arco >= TAU, rumbo, arco)
	if reflejo > 0.0 and golpe.origen is Jugador:
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
			var bala: Proyectil = nodo as Proyectil
			var diferencia: Vector2 = bala.global_position - global_position
			if diferencia.length_squared() <= limite and (arco >= TAU or absf(rumbo.angle_to(diferencia)) <= semiarco) and visible_entre(self, global_position, bala.global_position):
				bala.reflejar(golpe.origen as Jugador, reflejo)
	return impactos


static var _rayo: PhysicsRayQueryParameters2D


static func visible_entre(nodo: Node2D, desde: Vector2, hasta: Vector2) -> bool:
	if desde.is_equal_approx(hasta):
		return true
	if _rayo == null:
		_rayo = PhysicsRayQueryParameters2D.create(desde, hasta, DatosCombate.MUNDO)
		_rayo.hit_from_inside = true
	else:
		_rayo.from = desde
		_rayo.to = hasta
	return nodo.get_world_2d().direct_space_state.intersect_ray(_rayo).is_empty()
