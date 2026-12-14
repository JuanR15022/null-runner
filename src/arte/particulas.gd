class_name Particulas
extends RefCounted

## Partículas (fase 4): GPUParticles2D con su ParticleProcessMaterial y, si el renderizador no las admite
## (Compatibilidad o sin pantalla), CPUParticles2D convertidas desde las mismas. Ajustes en DatosArte.PARTICULAS.
## Textura: un fotograma de fx/particulas.png (0 cuadrado, 1 chispa, 2 bit).


const GRUPO: StringName = &"particulas_activas"


## ¿Se pueden usar partículas por GPU?
static func gpu_disponible() -> bool:
	return Arte.graficos() and RenderingServer.get_current_rendering_method() != "gl_compatibility"


## Materiales de proceso compartidos por id (fase 4B: crear uno nuevo en cada golpe creaba texturas en combate).
static var _materiales: Dictionary[StringName, ParticleProcessMaterial] = {}


static func material(id: StringName) -> ParticleProcessMaterial:
	if not _materiales.has(id):
		_materiales[id] = _material(DatosArte.PARTICULAS.get(id, DatosArte.PARTICULAS[&"impacto"]))
	return _materiales[id]


static func _material(datos: Dictionary) -> ParticleProcessMaterial:
	var proceso: ParticleProcessMaterial = ParticleProcessMaterial.new()
	var velocidad: Vector2 = datos.get("vel", Vector2(20, 80))
	proceso.direction = Vector3(0, -1, 0)
	proceso.spread = 180.0
	proceso.initial_velocity_min = velocidad.x
	proceso.initial_velocity_max = velocidad.y
	var gravedad: Vector2 = datos.get("gravedad", Vector2.ZERO)
	proceso.gravity = Vector3(gravedad.x, gravedad.y, 0)
	proceso.damping_min = velocidad.y * 0.8
	proceso.damping_max = velocidad.y * 1.2
	proceso.scale_min = float(datos.get("escala", 1.0)) * 0.6
	proceso.scale_max = float(datos.get("escala", 1.0)) * 1.4
	var color: Color = datos.get("color", Color.WHITE)
	var desvanecer: Gradient = Gradient.new()
	desvanecer.set_color(0, Color(color * 1.6, 1.0))
	desvanecer.set_color(1, Color(color, 0.0))
	var rampa: GradientTexture1D = GradientTexture1D.new()
	rampa.gradient = desvanecer
	proceso.color_ramp = rampa
	return proceso


## Cantidad de partículas escalada según Opciones -> Gráficos (50/75/100 %).
static func cantidad_escalada(base: int) -> int:
	return maxi(1, roundi(float(base) * Ajustes.escala_particulas()))


## Sistema de un disparo del tipo `id` (sin añadir al árbol). `cpu` fuerza la versión CPU.
static func crear(id: StringName, cpu: bool = false) -> Node2D:
	var datos: Dictionary = DatosArte.PARTICULAS.get(id, DatosArte.PARTICULAS[&"impacto"])
	var gpu: GPUParticles2D = GPUParticles2D.new()
	gpu.amount = cantidad_escalada(int(datos["cantidad"]))
	gpu.lifetime = float(datos["vida"])
	gpu.one_shot = true
	gpu.explosiveness = 0.95
	gpu.emitting = false
	gpu.process_material = material(id if DatosArte.PARTICULAS.has(id) else &"impacto")
	gpu.texture = Arte.fotograma(&"particulas", int(datos.get("textura", 0)))
	gpu.z_index = DatosArte.Z_FX
	if cpu or not gpu_disponible():
		var respaldo: CPUParticles2D = CPUParticles2D.new()
		respaldo.convert_from_particles(gpu)
		respaldo.one_shot = true
		respaldo.emitting = false
		respaldo.z_index = DatosArte.Z_FX
		gpu.free()
		return respaldo
	return gpu


static var _pool_padre: Node
static var _pool: Dictionary = {}


static func _obtener_pool(padre: Node, id: StringName) -> Node2D:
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
			var sis: Node2D = nodo as Node2D
			sis.set_meta(&"en_pool", false)
			return sis
	return null


static func _devolver_pool(sistema: Node2D, id: StringName) -> void:
	if not is_instance_valid(sistema) or sistema.is_queued_for_deletion() or bool(sistema.get_meta(&"en_pool", false)):
		return
	sistema.remove_from_group(GRUPO)
	if sistema.get_parent() != _pool_padre:
		sistema.queue_free()
		return
	var lista: Array = _pool.get_or_add(id, [])
	if lista.size() >= DatosGraficos.POOL_PARTICULAS:
		sistema.queue_free()
		return
	sistema.set_meta(&"en_pool", true)
	sistema.visible = false
	lista.append(sistema)


## Lanza un sistema en `pos` (coordenadas globales) dentro de `padre`; se recicla en el pool al acabar.
static func lanzar(padre: Node, id: StringName, pos: Vector2) -> Node2D:
	if padre == null or not padre.is_inside_tree() or not Efectos.activados():
		return null
	if padre.get_tree().get_node_count_in_group(GRUPO) >= DatosArte.PARTICULAS_MAX:
		return null
	var clave: StringName = id if DatosArte.PARTICULAS.has(id) else &"impacto"
	var sistema: Node2D = _obtener_pool(padre, clave)
	if sistema == null:
		sistema = crear(clave)
		padre.add_child(sistema)
		var cb: Callable = _devolver_pool.bind(sistema, clave)
		if sistema is GPUParticles2D:
			(sistema as GPUParticles2D).finished.connect(cb)
		else:
			(sistema as CPUParticles2D).finished.connect(cb)
	sistema.visible = true
	sistema.add_to_group(GRUPO)
	sistema.global_position = pos
	if sistema is GPUParticles2D:
		var gpu: GPUParticles2D = sistema as GPUParticles2D
		gpu.restart()
		gpu.emitting = true
	else:
		var cpu: CPUParticles2D = sistema as CPUParticles2D
		cpu.restart()
		cpu.emitting = true
	return sistema


## Bits flotando por toda la sala con el color de la zona (ambiente; persistente).
static func ambiente(rect: Rect2, color: Color, cpu: bool = false) -> Node2D:
	var cantidad: int = clampi(floori(rect.size.x * rect.size.y / float(DatosSala.TILE * DatosSala.TILE * DatosArte.AMBIENTE_TILES)), 4, DatosArte.AMBIENTE_MAX)
	var proceso: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proceso.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proceso.emission_box_extents = Vector3(rect.size.x * 0.5, rect.size.y * 0.5, 0)
	proceso.direction = Vector3(0, -1, 0)
	proceso.spread = 30.0
	proceso.initial_velocity_min = 3.0
	proceso.initial_velocity_max = 9.0
	proceso.gravity = Vector3.ZERO
	var desvanecer: Gradient = Gradient.new()
	desvanecer.set_color(0, Color(color, 0.0))
	desvanecer.add_point(0.5, Color(color * 1.3, 0.55))
	desvanecer.set_color(desvanecer.get_point_count() - 1, Color(color, 0.0))
	var rampa: GradientTexture1D = GradientTexture1D.new()
	rampa.gradient = desvanecer
	proceso.color_ramp = rampa
	var gpu: GPUParticles2D = GPUParticles2D.new()
	gpu.amount = cantidad_escalada(cantidad)
	gpu.lifetime = DatosArte.AMBIENTE_VIDA
	gpu.preprocess = DatosArte.AMBIENTE_VIDA
	gpu.process_material = proceso
	gpu.texture = Arte.fotograma(&"particulas", 2)
	gpu.position = rect.get_center()
	gpu.visibility_rect = Rect2(-rect.size * 0.5, rect.size)
	gpu.z_index = DatosArte.Z_PARTICULAS
	if cpu or not gpu_disponible():
		var respaldo: CPUParticles2D = CPUParticles2D.new()
		respaldo.convert_from_particles(gpu)
		respaldo.position = gpu.position
		respaldo.z_index = DatosArte.Z_PARTICULAS
		gpu.free()
		return respaldo
	return gpu


## Material del aura por color y radio, compartido (7AF: el aura de cada élite creaba material y textura en combate).
static var _materiales_aura: Dictionary[String, ParticleProcessMaterial] = {}


static func _material_aura(color: Color, radio: float) -> ParticleProcessMaterial:
	var clave: String = "%s_%.1f" % [color.to_html(), radio]
	if _materiales_aura.has(clave):
		return _materiales_aura[clave]
	var proceso: ParticleProcessMaterial = ParticleProcessMaterial.new()
	proceso.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	proceso.emission_ring_axis = Vector3(0, 0, 1)
	proceso.emission_ring_radius = radio
	proceso.emission_ring_inner_radius = radio * 0.6
	proceso.emission_ring_height = 0.0
	proceso.direction = Vector3(0, -1, 0)
	proceso.spread = 20.0
	proceso.initial_velocity_min = 8.0
	proceso.initial_velocity_max = 22.0
	proceso.gravity = Vector3(0, -12, 0)
	var desvanecer: Gradient = Gradient.new()
	desvanecer.set_color(0, Color(color * 2.0, 0.0))
	desvanecer.add_point(0.25, Color(color * 2.0, 0.9))
	desvanecer.set_color(desvanecer.get_point_count() - 1, Color(color, 0.0))
	var rampa: GradientTexture1D = GradientTexture1D.new()
	rampa.gradient = desvanecer
	proceso.color_ramp = rampa
	_materiales_aura[clave] = proceso
	return proceso


## Chispas que suben alrededor de un jefe (persistente, sigue al nodo padre). `color` en HDR para el glow.
static func aura(color: Color, radio: float, cpu: bool = false) -> Node2D:
	var proceso: ParticleProcessMaterial = _material_aura(color, radio)
	var gpu: GPUParticles2D = GPUParticles2D.new()
	gpu.amount = cantidad_escalada(DatosArte.AURA_JEFE_CANTIDAD)
	gpu.lifetime = DatosArte.AURA_JEFE_VIDA
	gpu.preprocess = DatosArte.AURA_JEFE_VIDA
	gpu.process_material = proceso
	gpu.texture = Arte.fotograma(&"particulas", 1)
	gpu.position = Vector2(0, -radio * 0.4)
	gpu.visibility_rect = Rect2(-Vector2.ONE * radio * 3.0, Vector2.ONE * radio * 6.0)
	gpu.z_index = DatosArte.Z_PARTICULAS
	if cpu or not gpu_disponible():
		var respaldo: CPUParticles2D = CPUParticles2D.new()
		respaldo.convert_from_particles(gpu)
		respaldo.position = gpu.position
		respaldo.z_index = DatosArte.Z_PARTICULAS
		gpu.free()
		return respaldo
	return gpu
