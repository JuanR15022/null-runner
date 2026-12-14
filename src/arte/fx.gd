class_name Fx
extends RefCounted

## Efectos de sprite de un solo uso (tajo, explosión, impacto, ondas, fogonazo...): se colocan por su punto de
## "origen" del manifiesto, giran hacia donde se apunta y se borran al acabar la animación.


## Crea el efecto sin añadirlo al árbol (null si el sprite no carga). Lo usan las pruebas en headless.
static func crear(id: StringName, rumbo: Vector2 = Vector2.RIGHT, escala: float = 1.0, color: Color = Color.WHITE) -> AnimatedSprite2D:
	var conjunto: SpriteFrames = Arte.frames(id)
	if conjunto == null:
		return null
	var efecto: AnimatedSprite2D = AnimatedSprite2D.new()
	efecto.sprite_frames = conjunto
	efecto.centered = false
	efecto.offset = -Arte.origen(id)
	efecto.rotation = rumbo.angle() if rumbo != Vector2.ZERO else 0.0
	efecto.scale = Vector2.ONE * escala
	# Fase 4B: los FX (tajos, impactos, explosiones) van algo por encima de 1 para que el glow los recoja.
	efecto.modulate = Color(color.r * DatosArte.FX_HDR, color.g * DatosArte.FX_HDR, color.b * DatosArte.FX_HDR, color.a)
	efecto.z_index = DatosArte.Z_FX
	efecto.animation = conjunto.get_animation_names()[0]
	return efecto


static var _pool_padre: Node
static var _pool: Dictionary = {}


static func _obtener_pool(padre: Node, id: StringName) -> AnimatedSprite2D:
	if padre != _pool_padre:
		for lista_vieja: Array in _pool.values():
			for nodo_viejo: Variant in lista_vieja:
				if is_instance_valid(nodo_viejo) and not (nodo_viejo as Node).is_queued_for_deletion():
					(nodo_viejo as Node).queue_free()
		_pool.clear()
		_pool_padre = padre
	var lista: Array = _pool.get(id, [])
	while not lista.is_empty():
		var nodo: Variant = lista.pop_back()
		if is_instance_valid(nodo) and (nodo as Node).get_parent() == padre and not (nodo as Node).is_queued_for_deletion():
			var efecto: AnimatedSprite2D = nodo as AnimatedSprite2D
			efecto.set_meta(&"en_pool", false)
			return efecto
	return null


static func _devolver_pool(efecto: AnimatedSprite2D, id: StringName) -> void:
	if not is_instance_valid(efecto) or efecto.is_queued_for_deletion() or bool(efecto.get_meta(&"en_pool", false)):
		return
	efecto.stop()
	if efecto.get_parent() != _pool_padre:
		efecto.queue_free()
		return
	var lista: Array = _pool.get_or_add(id, [])
	if lista.size() >= DatosGraficos.POOL_FX:
		efecto.queue_free()
		return
	efecto.set_meta(&"en_pool", true)
	efecto.visible = false
	lista.append(efecto)


## Lanza el efecto en `pos` (global) dentro de `padre` reciclando instancias de la misma sala. Sin pantalla no hace nada.
static func lanzar(padre: Node, id: StringName, pos: Vector2, rumbo: Vector2 = Vector2.RIGHT, escala: float = 1.0, color: Color = Color.WHITE) -> AnimatedSprite2D:
	if padre == null or not Arte.graficos() or not padre.is_inside_tree():
		return null
	var efecto: AnimatedSprite2D = _obtener_pool(padre, id)
	if efecto == null:
		efecto = crear(id, rumbo, escala, color)
		if efecto == null:
			return null
		padre.add_child(efecto)
		var cb: Callable = _devolver_pool.bind(efecto, id)
		efecto.animation_looped.connect(cb)
		efecto.animation_finished.connect(cb)
	else:
		efecto.offset = -Arte.origen(id)
		efecto.rotation = rumbo.angle() if rumbo != Vector2.ZERO else 0.0
		efecto.scale = Vector2.ONE * escala
		efecto.modulate = Color(color.r * DatosArte.FX_HDR, color.g * DatosArte.FX_HDR, color.b * DatosArte.FX_HDR, color.a)
		efecto.frame = 0
		efecto.visible = true
	efecto.global_position = pos
	efecto.play()
	return efecto


## Efecto pegado a un nodo (sigue al jugador: tajo, látigo, grito...).
static func pegar(nodo: Node2D, id: StringName, rumbo: Vector2 = Vector2.RIGHT, escala: float = 1.0, color: Color = Color.WHITE) -> AnimatedSprite2D:
	if nodo == null or not Arte.graficos() or not nodo.is_inside_tree():
		return null
	var efecto: AnimatedSprite2D = crear(id, rumbo, escala, color)
	if efecto == null:
		return null
	nodo.add_child(efecto)
	efecto.animation_looped.connect(efecto.queue_free)
	efecto.animation_finished.connect(efecto.queue_free)
	efecto.play()
	return efecto
