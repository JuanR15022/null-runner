class_name Luces
extends Node

## Luces 2D (fase 4): PointLight2D con la textura radial de Arte y el color de su tipo (DatosArte.LUCES).
## Un nodo Luces por sala reparte el presupuesto: como mucho DatosArte.LUCES_MAX encendidas a la vez, primero las de más
## prioridad y, a igualdad, las más cercanas al jugador. Las balas no usan luz (material aditivo HDR).
## Sin pantalla (headless) no se crea ninguna luz.

## Sombras de paredes (LightOccluder2D): DatosArte.OCLUSORES o `-- --perf --oclusores` para medir su coste.
static var oclusores: bool = DatosArte.OCLUSORES
## Destellos breves vivos (disparos, impactos, recogibles: Luces.destello).
const GRUPO_DESTELLOS: StringName = &"luces_destello"

## Nodo alrededor del cual se priorizan las luces (el jugador).
var foco: Node2D
var _reloj: float = 0.0


## Tope de luces encendidas según Opciones -> Gráficos.
static func tope() -> int:
	return Ajustes.luces_maximas()


## Aplica la calidad de brillo (glow) al entorno del mundo.
static func aplicar_brillo(entorno: Environment, calidad: String = "") -> void:
	if entorno == null:
		return
	var clave: String = calidad if not calidad.is_empty() else String(Ajustes.valores.get("brillo_calidad", "alto"))
	var perfil: Dictionary = DatosArte.GLOW_PERFILES.get(clave, DatosArte.GLOW_PERFILES["alto"])
	entorno.glow_enabled = bool(perfil.get("activo", true))
	entorno.glow_intensity = float(perfil.get("intensidad", DatosArte.GLOW_INTENSIDAD))
	entorno.glow_strength = float(perfil.get("fuerza", DatosArte.GLOW_FUERZA))
	var niveles: Array = perfil.get("niveles", DatosArte.GLOW_NIVELES)
	for nivel: int in range(niveles.size()):
		entorno.set_glow_level(nivel, float(niveles[nivel]))


## Luz del tipo dado como hija de `padre`. Null sin pantalla (salvo `forzar`, para las pruebas).
static func crear(padre: Node, tipo: StringName, desplazamiento: Vector2 = Vector2.ZERO, color: Color = Color(0, 0, 0, 0), forzar: bool = false) -> PointLight2D:
	if not forzar and not Arte.graficos():
		return null
	var datos: Dictionary = DatosArte.LUCES.get(tipo, DatosArte.LUCES[&"objeto"])
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = Arte.textura_luz()
	luz.color = datos["color"] if color.a == 0.0 else color
	luz.texture_scale = float(datos["escala"])
	luz.energy = float(datos["energia"])
	luz.position = desplazamiento
	luz.blend_mode = Light2D.BLEND_MODE_ADD
	luz.shadow_enabled = oclusores
	luz.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	luz.set_meta(&"prioridad", int(datos["prioridad"]))
	luz.set_meta(&"tipo", tipo)
	luz.add_to_group(DatosArte.GRUPO_LUCES)
	padre.add_child(luz)
	return luz


static var _destello_padre: Node
static var _destello_pool: Array[PointLight2D] = []


static func _soltar_destello(luz: PointLight2D) -> void:
	if not is_instance_valid(luz) or luz.is_queued_for_deletion() or bool(luz.get_meta(&"en_pool", false)):
		return
	luz.remove_from_group(GRUPO_DESTELLOS)
	luz.remove_from_group(DatosArte.GRUPO_LUCES)
	luz.enabled = false
	if luz.get_parent() != _destello_padre or _destello_pool.size() >= DatosGraficos.POOL_DESTELLOS:
		luz.queue_free()
		return
	luz.set_meta(&"en_pool", true)
	_destello_pool.append(luz)


## Destello breve de luz 2D (disparos, explosiones, recogibles, impactos). Respeta el tope de luces y el ajuste de destellos.
static func destello(padre: Node, pos: Vector2, color: Color, escala: float = 1.4, energia: float = 1.4, duracion: float = 0.16) -> PointLight2D:
	if padre == null or not padre.is_inside_tree() or not Arte.graficos() or not Efectos.destellos():
		return null
	var arbol: SceneTree = padre.get_tree()
	# 7AF: como mucho DESTELLOS_MAX a la vez y nunca más de LUCES_MAX encendidas: si el tope está lleno el destello
	# ocupa el hueco de la luz encendida de menos prioridad (el siguiente reparto lo reordena).
	# V2.2: el tope de destellos lo pone el preset (Bajo: ninguno).
	if arbol.get_node_count_in_group(GRUPO_DESTELLOS) >= Ajustes.destellos_maximos():
		return null
	if encendidas(arbol) >= tope() and not _ceder_hueco(arbol, DatosArte.DESTELLO_PRIORIDAD):
		return null
	if padre != _destello_padre:
		for vieja: PointLight2D in _destello_pool:
			if is_instance_valid(vieja) and not vieja.is_queued_for_deletion():
				vieja.queue_free()
		_destello_pool.clear()
		_destello_padre = padre
	var luz: PointLight2D
	while not _destello_pool.is_empty():
		var libre: PointLight2D = _destello_pool.pop_back()
		if is_instance_valid(libre) and libre.get_parent() == padre and not libre.is_queued_for_deletion():
			libre.set_meta(&"en_pool", false)
			luz = libre
			break
	if luz == null:
		luz = PointLight2D.new()
		luz.texture = Arte.textura_luz()
		luz.blend_mode = Light2D.BLEND_MODE_ADD
		luz.shadow_enabled = false
		luz.set_meta(&"prioridad", DatosArte.DESTELLO_PRIORIDAD)
		padre.add_child(luz)
	luz.color = color
	luz.texture_scale = escala
	luz.energy = energia
	luz.enabled = true
	luz.add_to_group(DatosArte.GRUPO_LUCES)
	luz.add_to_group(GRUPO_DESTELLOS)
	luz.global_position = pos
	var animacion: Tween = luz.create_tween().set_parallel(true).set_ignore_time_scale(true)
	animacion.tween_property(luz, "energy", 0.0, duracion).set_ease(Tween.EASE_OUT)
	animacion.tween_property(luz, "texture_scale", escala * 0.65, duracion)
	animacion.chain().tween_callback(Luces._soltar_destello.bind(luz))
	return luz


## Enciende como mucho `maximo` luces: más prioridad primero y, a igualdad, más cerca de `centro`. Devuelve las encendidas.
## V2.2: con `vista` (rectángulo visible del mundo) las luces cuyo halo cae entero fuera de pantalla se apagan y no
## gastan tope (el motor ya no las dibujaba; así el tope se reparte entre las que se ven). Solo las del lienzo del
## mundo (`lienzo`): las de una capa propia (cinemáticas) no se recortan.
static func repartir(luces: Array, centro: Vector2, maximo: int = -1, vista: Rect2 = Rect2(), lienzo: RID = RID()) -> int:
	var limite: int = maximo if maximo >= 0 else tope()
	var lista: Array[PointLight2D] = []
	var recortar: bool = vista.has_area()
	for nodo: Variant in luces:
		if is_instance_valid(nodo) and nodo is PointLight2D and (nodo as PointLight2D).is_visible_in_tree():
			if recortar and (nodo as PointLight2D).get_canvas() == lienzo and not vista.intersects(halo(nodo as PointLight2D)):
				(nodo as PointLight2D).enabled = false
				continue
			lista.append(nodo)
		elif is_instance_valid(nodo) and nodo is PointLight2D:
			(nodo as PointLight2D).enabled = false
	lista.sort_custom(func(a: PointLight2D, b: PointLight2D) -> bool:
		var pa: int = int(a.get_meta(&"prioridad", 0))
		var pb: int = int(b.get_meta(&"prioridad", 0))
		if pa != pb:
			return pa > pb
		return a.global_position.distance_squared_to(centro) < b.global_position.distance_squared_to(centro))
	for indice: int in range(lista.size()):
		lista[indice].enabled = indice < limite
	return mini(lista.size(), limite)


## Apaga la luz encendida de menor prioridad (si es menor que `prioridad`). Devuelve si dejó un hueco.
static func _ceder_hueco(arbol: SceneTree, prioridad: int) -> bool:
	var candidata: PointLight2D = null
	var minima: int = prioridad
	for nodo: Node in arbol.get_nodes_in_group(DatosArte.GRUPO_LUCES):
		var luz: PointLight2D = nodo as PointLight2D
		if luz.enabled and int(luz.get_meta(&"prioridad", 0)) < minima:
			minima = int(luz.get_meta(&"prioridad", 0))
			candidata = luz
	if candidata == null:
		return false
	candidata.enabled = false
	return true


static func encendidas(arbol: SceneTree) -> int:
	var total: int = 0
	for nodo: Node in arbol.get_nodes_in_group(DatosArte.GRUPO_LUCES):
		if (nodo as PointLight2D).enabled:
			total += 1
	return total


## Rectángulo (global) que ilumina una luz: su textura escalada alrededor de su posición.
static func halo(luz: PointLight2D) -> Rect2:
	var lado: float = float(DatosArte.LUZ_TEXTURA) * luz.texture_scale * maxf(absf(luz.global_scale.x), absf(luz.global_scale.y))
	if luz.texture != null:
		lado = float(maxi(luz.texture.get_width(), luz.texture.get_height())) * luz.texture_scale * maxf(absf(luz.global_scale.x), absf(luz.global_scale.y))
	return Rect2(luz.global_position - Vector2.ONE * lado * 0.5, Vector2.ONE * lado)


## Rectángulo del mundo visible en el viewport del nodo (con margen), o vacío si no se puede saber.
static func vista_mundo(nodo: Node) -> Rect2:
	if nodo == null or not nodo.is_inside_tree() or not Arte.graficos():
		return Rect2()
	var vista: Viewport = nodo.get_viewport()
	var rect: Rect2 = vista.get_canvas_transform().affine_inverse() * vista.get_visible_rect()
	return rect.grow(DatosArte.LUCES_MARGEN_VISTA)


func _process(delta: float) -> void:
	_reloj -= delta
	if _reloj > 0.0:
		return
	_reloj = DatosArte.LUCES_REPASO
	var centro: Vector2 = foco.global_position if is_instance_valid(foco) else Vector2.ZERO
	var lienzo: RID = get_viewport().world_2d.canvas if Arte.graficos() else RID()
	repartir(get_tree().get_nodes_in_group(DatosArte.GRUPO_LUCES), centro, -1, vista_mundo(self), lienzo)
