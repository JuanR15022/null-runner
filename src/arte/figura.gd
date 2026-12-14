class_name Figura
extends Node2D

## Sprite animado de una entidad desde los manifiestos (fase 4): AnimatedSprite2D con sombra, pies en el pivote,
## volteo según la dirección y material de entidad (destello, contorno de élite, disolución, camuflaje, tinte).
## Si el sprite no carga, `cargada` queda en false y la entidad sigue dibujando su marcador.

const SHADER: String = "res://assets/shaders/entidad.gdshader"
static var _shader: Shader

var id: StringName = &""
var cargada: bool = false
var sprite: AnimatedSprite2D
var sombra: Sprite2D
var mirando_izquierda: bool = false
var _pivote: Vector2 = Vector2.ZERO
var _ancho: float = 0.0
var _material: ShaderMaterial
var _danado: float = 0.0
## Animación de reposo cuando la pedida no existe ("quieto", "mover" o "default").
var _reposo: StringName = &""
var _siguiente: StringName = &""
var _estado_visto: StringName = &""
var _estado_fx: AnimatedSprite2D
var _tween_anim: Tween
## V2-4: skin aplicada y sus uniformes (se guardan aunque no haya pantalla: así se prueban en headless).
var skin: StringName = DatosSkins.POR_DEFECTO
var uniformes_skin: Dictionary = {}


## Crea la figura como hija de `padre` con los pies `pie` píxeles bajo su origen. Devuelve null si el sprite no carga.
static func crear(padre: Node2D, sprite_id: StringName, pie: float = 0.0) -> Figura:
	var figura: Figura = Figura.new()
	figura.name = &"Figura"
	figura.position = Vector2(0.0, pie)
	if not figura.configurar(sprite_id):
		figura.free()
		return null
	padre.add_child(figura)
	return figura


## Cambia el sprite (variantes de fase o de arma). Devuelve si cargó.
func configurar(sprite_id: StringName) -> bool:
	var conjunto: SpriteFrames = Arte.frames(sprite_id)
	if conjunto == null:
		return false
	id = sprite_id
	if sprite == null:
		sombra = Sprite2D.new()
		sombra.modulate = Color(1, 1, 1, 0.6)
		sombra.show_behind_parent = true
		add_child(sombra)
		sprite = AnimatedSprite2D.new()
		sprite.centered = false
		add_child(sprite)
	var actual: StringName = sprite.animation
	sprite.sprite_frames = conjunto
	_pivote = Arte.pivote(sprite_id)
	_ancho = float(Arte.info(sprite_id).get("ancho", 16))
	sombra.texture = Arte.sombra(sprite_id)
	sombra.visible = sombra.texture != null
	_reposo = &""
	for nombre: StringName in [&"quieto", &"mover", &"default", &"activo", &"cerrada", &"cerrado", &"apagada", &"sentado"]:
		if conjunto.has_animation(nombre):
			_reposo = nombre
			break
	if _reposo == &"":
		_reposo = conjunto.get_animation_names()[0]
	animar(actual if conjunto.has_animation(actual) else _reposo, true)
	_colocar()
	cargada = true
	return true


func _colocar() -> void:
	var x: float = (_ancho - _pivote.x) if mirando_izquierda else _pivote.x
	sprite.offset = Vector2(-x, -_pivote.y)
	sprite.flip_h = mirando_izquierda


## V2-pulido: rectángulo (global) del fotograma actual del sprite (para apartar rótulos de los interactuables).
func caja() -> Rect2:
	if not cargada or sprite == null or sprite.sprite_frames == null:
		return Rect2(global_position, Vector2.ZERO)
	var textura: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var lado: Vector2 = textura.get_size() if textura != null else Vector2.ZERO
	return sprite.global_transform * Rect2(sprite.offset, lado)


func tiene(nombre: StringName) -> bool:
	return cargada and sprite.sprite_frames.has_animation(nombre)


## Reproduce la animación (si existe; si no, la de reposo). No reinicia la que ya suena salvo `reiniciar`.
func animar(nombre: StringName, reiniciar: bool = false) -> void:
	if sprite == null:
		return
	if _danado > 0.0 and nombre != &"muerte" and nombre != &"danado":
		return
	var elegida: StringName = nombre if sprite.sprite_frames.has_animation(nombre) else _reposo
	if elegida == sprite.animation and sprite.is_playing() and not reiniciar:
		return
	if elegida == sprite.animation and not reiniciar and not sprite.sprite_frames.get_animation_loop(elegida):
		return
	sprite.play(elegida)


## Reproduce `primera` y, al acabar, `despues` (aparecer → activo, desplegar → activa, abriendo → abierta).
func secuencia(primera: StringName, despues: StringName) -> void:
	if not cargada:
		return
	if not tiene(primera):
		animar(despues)
		return
	animar(primera, true)
	if not sprite.animation_finished.is_connected(_tras_secuencia):
		sprite.animation_finished.connect(_tras_secuencia)
	_siguiente = despues


func _tras_secuencia() -> void:
	if _siguiente != &"":
		var siguiente: StringName = _siguiente
		_siguiente = &""
		animar(siguiente, true)


## Fotograma fijo (jardín por etapas, baldosas por color).
func fijar(nombre: StringName, cuadro: int) -> void:
	if not tiene(nombre):
		return
	sprite.animation = nombre
	sprite.stop()
	sprite.frame = clampi(cuadro, 0, sprite.sprite_frames.get_frame_count(nombre) - 1)


## Animación breve de daño (vuelve sola a la que toque).
func danar() -> void:
	if tiene(&"danado"):
		_danado = 0.0
		animar(&"danado", true)
		_danado = DatosArte.DANADO_DURACION


func mirar(direccion: Vector2) -> void:
	if direccion.x == 0.0 or sprite == null:
		return
	var izquierda: bool = direccion.x < 0.0
	if izquierda != mirando_izquierda:
		mirando_izquierda = izquierda
		_colocar()


func _process(delta: float) -> void:
	if _danado > 0.0:
		_danado -= delta
		if _danado <= 0.0:
			sprite.play(_reposo)
	if sprite != null and _estado_visto == &"aturdido" and Efectos.activados() and (_tween_anim == null or not _tween_anim.is_running()):
		sprite.position.x = sin(float(Time.get_ticks_msec()) * 0.03) * 1.2
	elif sprite != null and sprite.position.x != 0.0 and (_tween_anim == null or not _tween_anim.is_running()):
		sprite.position.x = 0.0
	if _material != null:
		var padre: Node = get_parent()
		_material.set_shader_parameter(&"destello", 1.0 if padre != null and padre.has_meta(&"destello") else 0.0)


func _iniciar_tween() -> Tween:
	if not cargada or sprite == null or not is_inside_tree() or not Efectos.activados():
		return null
	if _tween_anim != null and _tween_anim.is_valid():
		_tween_anim.kill()
	sprite.scale = Vector2.ONE
	sprite.position = Vector2.ZERO
	sprite.rotation = 0.0
	_tween_anim = create_tween().set_ignore_time_scale(true)
	return _tween_anim


## Aplastar y estirar con retorno elástico (saltos, golpes, interacciones). No altera la posición física del nodo padre.
func pulso(escala_pico: Vector2 = Vector2(1.22, 0.8), duracion: float = 0.16) -> void:
	var anim: Tween = _iniciar_tween()
	if anim == null:
		return
	var mitad: float = maxf(0.03, duracion * 0.4)
	anim.tween_property(sprite, "scale", escala_pico, mitad).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	anim.tween_property(sprite, "scale", Vector2.ONE, maxf(0.04, duracion - mitad)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Compresión de anticipación antes de un ataque o salto.
func anticipar(escala_prep: Vector2 = Vector2(0.84, 1.18), duracion: float = 0.14) -> void:
	var anim: Tween = _iniciar_tween()
	if anim == null:
		return
	var mitad: float = maxf(0.03, duracion * 0.55)
	anim.tween_property(sprite, "scale", escala_prep, mitad).set_ease(Tween.EASE_IN_OUT)
	anim.tween_property(sprite, "scale", Vector2.ONE, maxf(0.03, duracion - mitad)).set_ease(Tween.EASE_OUT)


## Retroceso visual breve del sprite al disparar o empujar.
func retroceso(rumbo: Vector2, distancia: float = 2.5, duracion: float = 0.12) -> void:
	var anim: Tween = _iniciar_tween()
	if anim == null:
		return
	var atras: Vector2 = -(rumbo.normalized() if rumbo != Vector2.ZERO else Vector2.RIGHT) * distancia
	var ida: float = maxf(0.02, duracion * 0.3)
	var vuelta: float = maxf(0.03, duracion - ida)
	anim.set_parallel(true)
	anim.tween_property(sprite, "position", atras, ida).set_ease(Tween.EASE_OUT)
	anim.tween_property(sprite, "scale", Vector2(0.88, 1.12), ida).set_ease(Tween.EASE_OUT)
	anim.chain().set_parallel(true)
	anim.tween_property(sprite, "position", Vector2.ZERO, vuelta).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	anim.tween_property(sprite, "scale", Vector2.ONE, vuelta).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Entrada elástica al aparecer en escena (de estrecho/alto → ancho → normal).
func aparecer(duracion: float = 0.24) -> void:
	var anim: Tween = _iniciar_tween()
	if anim == null:
		return
	sprite.scale = Vector2(0.25, 1.45)
	var t1: float = maxf(0.04, duracion * 0.55)
	var t2: float = maxf(0.04, duracion - t1)
	anim.tween_property(sprite, "scale", Vector2(1.12, 0.88), t1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	anim.tween_property(sprite, "scale", Vector2.ONE, t2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Sacudida lateral rápida del sprite (escudo bloqueado, grieta golpeada, maniquí).
func temblar(intensidad: float = 2.5, duracion: float = 0.18) -> void:
	var anim: Tween = _iniciar_tween()
	if anim == null:
		return
	var paso: float = maxf(0.02, duracion * 0.25)
	anim.tween_property(sprite, "position:x", -intensidad, paso)
	anim.tween_property(sprite, "position:x", intensidad, paso)
	anim.tween_property(sprite, "position:x", -intensidad * 0.5, paso)
	anim.tween_property(sprite, "position:x", 0.0, paso)


## Balanceo angular elástico (maniquí golpeado, impacto fuerte).
func balancear(rumbo_x: float, duracion: float = 0.28) -> void:
	var anim: Tween = _iniciar_tween()
	if anim == null:
		return
	var lado: float = 0.22 * (1.0 if rumbo_x >= 0.0 else -1.0)
	var t1: float = maxf(0.03, duracion * 0.35)
	var t2: float = maxf(0.04, duracion - t1)
	anim.tween_property(sprite, "rotation", lado, t1).set_ease(Tween.EASE_OUT)
	anim.tween_property(sprite, "rotation", 0.0, t2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


## Material de entidad (solo con pantalla y efectos activados; si no, todo queda en no-op).
func material_entidad() -> ShaderMaterial:
	if _material != null or not cargada or not Efectos.activados():
		return _material
	if _shader == null:
		_shader = load(SHADER) as Shader
	if _shader == null:
		return null
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter(&"bloque", DatosArte.DISOLVER_BLOQUE)
	_material.set_shader_parameter(&"camuflaje_alfa", DatosArte.CAMUFLAJE_ALFA)
	sprite.material = _material
	return _material


## V2-4: paleta de la skin por el shader de entidad (cuerpo, acento/visor, translúcida, HDR, glitch, ciclo de tono).
## Sin pantalla o con los efectos apagados solo guarda los uniformes (no-op seguro).
func aplicar_skin(skin_id: StringName, visor: Color = Color(0, 0, 0, 0)) -> void:
	skin = skin_id if DatosSkins.existe(skin_id) else DatosSkins.POR_DEFECTO
	uniformes_skin = DatosSkins.uniformes(skin, visor, Efectos.destellos())
	var activa: bool = float(uniformes_skin["skin_activa"]) > 0.0
	var material_actual: ShaderMaterial = material_entidad() if activa or _material != null else null
	if material_actual != null:
		for clave: String in uniformes_skin:
			material_actual.set_shader_parameter(StringName(clave), uniformes_skin[clave])


## V2-4: material de entidad suelto con la skin (vistas previas dibujadas: selector de clase, Armario, fin de partida).
## Null sin pantalla o con los efectos apagados.
static func material_skin(skin_id: StringName, visor: Color = Color(0, 0, 0, 0)) -> ShaderMaterial:
	if not Efectos.activados():
		return null
	if _shader == null:
		_shader = load(SHADER) as Shader
	if _shader == null:
		return null
	var material_nuevo: ShaderMaterial = ShaderMaterial.new()
	material_nuevo.shader = _shader
	var valores: Dictionary = DatosSkins.uniformes(skin_id, visor, Efectos.destellos())
	for clave: String in valores:
		material_nuevo.set_shader_parameter(StringName(clave), valores[clave])
	return material_nuevo


## Contorno de 1 px alrededor del sprite (`fuerza` es su opacidad: 1 élite, tenue para separar del fondo).
func contorno(color: Color, fuerza: float = 1.0) -> void:
	var material_actual: ShaderMaterial = material_entidad()
	if material_actual != null:
		material_actual.set_shader_parameter(&"contorno", fuerza)
		material_actual.set_shader_parameter(&"color_contorno", color)


## Los píxeles rojos/naranjas del sprite emiten (HDR, disparan el bloom). 0 = apagado.
func emitir(factor: float) -> void:
	var material_actual: ShaderMaterial = material_entidad() if factor > 0.0 or _material != null else null
	if material_actual != null:
		material_actual.set_shader_parameter(&"emision", factor)


## Tinte por estado: quemado / lag / corrupto (el primero activo). Vacío = sin tinte.
## Además, un pequeño efecto en bucle (fuego, hielo, corrupción) sobre la figura mientras dura.
func tenir(estado: StringName) -> void:
	_efecto_estado(estado)
	var material_actual: ShaderMaterial = material_entidad() if estado != &"" or _material != null else null
	if material_actual == null:
		return
	material_actual.set_shader_parameter(&"tinte", DatosArte.TINTES.get(estado, Color.WHITE))
	material_actual.set_shader_parameter(&"tinte_fuerza", DatosArte.TINTE_FUERZA if DatosArte.TINTES.has(estado) else 0.0)


func camuflar(activo: bool) -> void:
	var material_actual: ShaderMaterial = material_entidad() if activo or _material != null else null
	if material_actual != null:
		material_actual.set_shader_parameter(&"camuflaje", 1.0 if activo else 0.0)
	elif activo:
		sprite.modulate.a = DatosArte.CAMUFLAJE_ALFA
	else:
		sprite.modulate.a = 1.0


## Primer estado con tinte que tenga el componente de estados.
static func estado_visible(estados: Estados) -> StringName:
	for estado: StringName in DatosArte.TINTES:
		if estados.tiene(estado):
			return estado
	return &""


## Al morir la entidad: la figura se queda en el sitio, reproduce "muerte" y se disuelve en píxeles.
## Sin pantalla no hace nada (se libera con su entidad).
func soltar() -> void:
	if not cargada or not Arte.graficos() or not is_inside_tree():
		return
	var destino: Node = get_parent().get_parent()
	if destino == null:
		return
	if _tween_anim != null and _tween_anim.is_valid():
		_tween_anim.kill()
	if sprite != null:
		sprite.scale = Vector2.ONE
		sprite.position = Vector2.ZERO
		sprite.rotation = 0.0
	var donde: Vector2 = global_position
	_danado = 0.0
	reparent(destino)
	global_position = donde
	set_process(false)
	animar(&"muerte", true)
	var animacion: Tween = create_tween()
	var material_actual: ShaderMaterial = material_entidad()
	if material_actual != null:
		material_actual.set_shader_parameter(&"destello", 0.0)
		animacion.tween_method(func(valor: float) -> void: material_actual.set_shader_parameter(&"disolver", valor), 0.0, 1.0, DatosArte.DISOLVER_DURACION).set_delay(DatosArte.DISOLVER_DURACION * 0.5)
	else:
		animacion.tween_property(self, "modulate:a", 0.0, DatosArte.DISOLVER_DURACION).set_delay(DatosArte.DISOLVER_DURACION * 0.5)
	animacion.tween_callback(queue_free)


static var _estela_padre: Node
static var _estela_pool: Array[Sprite2D] = []


static func _soltar_estela(copia: Sprite2D) -> void:
	if not is_instance_valid(copia) or copia.is_queued_for_deletion() or bool(copia.get_meta(&"en_pool", false)):
		return
	if copia.get_parent() != _estela_padre or _estela_pool.size() >= DatosGraficos.POOL_ESTELAS:
		copia.queue_free()
		return
	copia.set_meta(&"en_pool", true)
	copia.visible = false
	_estela_pool.append(copia)


## Copias del sprite que se desvanecen detrás (estela del dash). `duracion` multiplica la de base (skin fantasma).
func estela(color: Color, duracion: float = 1.0) -> void:
	if not cargada or not Arte.graficos() or not is_inside_tree() or get_parent().get_parent() == null:
		return
	var padre: Node = get_parent().get_parent()
	if padre != _estela_padre:
		for vieja: Sprite2D in _estela_pool:
			if is_instance_valid(vieja) and not vieja.is_queued_for_deletion():
				vieja.queue_free()
		_estela_pool.clear()
		_estela_padre = padre
	var copia: Sprite2D
	while not _estela_pool.is_empty():
		var libre: Sprite2D = _estela_pool.pop_back()
		if is_instance_valid(libre) and libre.get_parent() == padre and not libre.is_queued_for_deletion():
			libre.set_meta(&"en_pool", false)
			copia = libre
			break
	if copia == null:
		copia = Sprite2D.new()
		copia.centered = false
		copia.z_index = DatosArte.Z_ENTIDADES
		padre.add_child(copia)
	copia.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	copia.offset = sprite.offset
	copia.flip_h = sprite.flip_h
	copia.modulate = Color(color, 0.55)
	copia.visible = true
	copia.global_position = global_position
	var animacion: Tween = copia.create_tween()
	animacion.tween_property(copia, "modulate:a", 0.0, DatosArte.ESTELA_DURACION * duracion)
	animacion.tween_callback(Figura._soltar_estela.bind(copia))


func _efecto_estado(estado: StringName) -> void:
	if estado == _estado_visto or not cargada:
		return
	_estado_visto = estado
	if is_instance_valid(_estado_fx):
		_estado_fx.queue_free()
	_estado_fx = null
	var efecto_id: StringName = DatosArte.FX_ESTADOS.get(estado, &"")
	if efecto_id == &"" or not Arte.graficos():
		return
	_estado_fx = Fx.crear(efecto_id)
	if _estado_fx != null:
		_estado_fx.position = Vector2(0.0, -_pivote.y * 0.5)
		_estado_fx.modulate.a = 0.8
		add_child(_estado_fx)
		_estado_fx.play()
