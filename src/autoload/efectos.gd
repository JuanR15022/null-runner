extends Node

var _sacudida: float = 0.0
var _resto: float = 0.0
var _duracion: float = 0.0
var _fase: float = 0.0
var _escala_previa: float = 1.0
var _pausa_impacto: SceneTreeTimer
var _fin_impacto: int = 0
## V2.1: cámara lenta de la derrota de un jefe (escala previa, fin en ms y temporizador real).
var _lenta_activa: bool = false
var _lenta_previa: float = 1.0
var _lenta_fin: int = 0
var _lenta_timer: SceneTreeTimer
## Capas de los shaders de pantalla (debajo del HUD, que va en la capa 3).
var _pantalla: ShaderMaterial
var _onda: ShaderMaterial
var _rect_onda: ColorRect
var _rect_pantalla: ColorRect
## Sala activa: partículas y números de daño cuelgan de ella y se van con ella (B-026; antes de current_scene).
var contenedor: Node
## Las pruebas encienden los efectos en headless para comprobar los ajustes.
var forzar: bool = false
var _glitch: float = 0.0
var _glitch_total: float = 0.0
var _aberracion: float = 0.0
var _desaturacion: float = 0.0
var _desenfoque: float = 0.0
var _tween_desat: Tween
var _tween_desenf: Tween
var _onda_tiempo: float = -1.0
var _luz_reloj: float = 0.0
var _jefe_luz: StringName = &""
var _jefe_luz_restante: float = 0.0
const CAPA_ONDA: int = 1
const CAPA_PANTALLA: int = 2


func _ready() -> void:
	# Los efectos de pantalla se apagan aunque el juego esté en pausa (diálogos, menús).
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Fase 6 / V2-2: vibración del mando y luz DualSense por eventos (desactivables en Opciones).
	Eventos.jugador_danado.connect(func(_cantidad: float, _vida: float) -> void: vibrar(&"golpe"))
	Eventos.jugador_muerto.connect(func() -> void: vibrar(&"muerte"))
	Eventos.golpe_dado.connect(func(info: Golpe) -> void:
		if info != null and info.critico:
			vibrar(&"critico"))
	Eventos.nivel_subido.connect(func(_nivel: int) -> void: vibrar(&"nivel"))
	Eventos.jefe_iniciado.connect(func(id: StringName) -> void:
		_jefe_luz = id
		_jefe_luz_restante = DatosJefes.PRESENTACION
		vibrar(&"jefe"))
	Eventos.jefe_fase.connect(func(_id: StringName, _numero: int) -> void: vibrar(&"jefe_fase"))
	Eventos.jefe_derrotado.connect(func(_id: StringName) -> void:
		_jefe_luz = &""
		_jefe_luz_restante = 0.0
		vibrar(&"jefe_derrotado"))
	# V2.2: brillo y gamma de la imagen final (Opciones > Pantalla).
	Ajustes.cambiado.connect(func(clave: String) -> void:
		if clave in ["brillo", "gamma"]:
			aplicar_imagen())
	aplicar_imagen.call_deferred()


# --- V2.2 · Rendimiento: brillo/gamma, color en compatibilidad y pool de números de daño ---

## Capa final de brillo y gamma (solo existe fuera de los valores neutros) y su material.
var _rect_imagen: ColorRect
var _imagen: ShaderMaterial
## Números de daño libres para reutilizar (cuelgan de `_numeros_padre`, la sala activa; se van con ella).
var _numeros_libres: Array[Label] = []
var _numeros_padre: Node
var _inicio_impacto: int = 0
var _ultimo_fin_impacto: int = 0


## ¿Brillo y gamma neutros? (entonces no hay capa ni coste).
static func imagen_neutra(brillo: float, gamma: float) -> bool:
	return is_equal_approx(brillo, DatosGraficos.BRILLO_NEUTRO) and is_equal_approx(gamma, DatosGraficos.GAMMA_NEUTRO)


## Crea, ajusta u oculta la capa de brillo y gamma según los ajustes. Devuelve si la capa está activa.
func aplicar_imagen() -> bool:
	var brillo: float = Ajustes.brillo_imagen()
	var gamma: float = Ajustes.gamma_imagen()
	var activa: bool = not imagen_neutra(brillo, gamma) and (forzar or DisplayServer.get_name() != "headless")
	if not activa:
		if is_instance_valid(_rect_imagen):
			_rect_imagen.visible = false
		return false
	if _imagen == null:
		var shader: Shader = load("res://assets/shaders/imagen.gdshader") as Shader
		if shader == null:
			return false
		_imagen = ShaderMaterial.new()
		_imagen.shader = shader
		_rect_imagen = _capa(DatosGraficos.CAPA_IMAGEN, _imagen)
	_imagen.set_shader_parameter(&"brillo", brillo)
	_imagen.set_shader_parameter(&"gamma", gamma)
	_imagen.set_shader_parameter(&"lineal", hdr_lineal())
	_rect_imagen.visible = true
	return true


## ¿La pantalla llega en lineal a los shaders de pantalla? (HDR 2D en Forward+; el renderizador de compatibilidad
## no tiene HDR 2D y ya da sRGB: ahí los shaders no convierten.)
func hdr_lineal() -> bool:
	return is_inside_tree() and get_viewport().use_hdr_2d and RenderingServer.get_current_rendering_method() != DatosGraficos.METODO_COMPATIBILIDAD


## ¿Distorsión de la onda de choque? (Bajo la apaga.)
func onda_activa() -> bool:
	return bool(Ajustes.valores.get("onda", true))


func activados() -> bool:
	return (forzar or DisplayServer.get_name() != "headless") and Ajustes.valores.get("efectos_pantalla", true)


## Dónde cuelgan los efectos del mundo de un uso (la sala activa) o null si no hay sala.
func contenedor_mundo() -> Node:
	return contenedor if is_instance_valid(contenedor) and contenedor.is_inside_tree() and not contenedor.is_queued_for_deletion() else null


func sacudir(fuerza: float, dur: float) -> void:
	if not activados():
		return
	# Fase 6: la sacudida se escala con su ajuste (0-100 %).
	var factor: float = clampf(float(Ajustes.valores.get("sacudida", 1.0)), 0.0, 1.0)
	if factor <= 0.0:
		return
	_iniciar_sacudida(fuerza * factor, dur)


## ¿Se permiten glitch, aberración y destellos de pantalla? (ajuste "glitch/destellos").
func destellos() -> bool:
	return activados() and bool(Ajustes.valores.get("destellos", true))


## Vibración del mando por motivo (DatosControles.VIBRACION), solo si el último dispositivo es un mando y está activada.
## Devuelve si se pidió la vibración.
func vibrar(motivo: StringName, escala: float = 1.0) -> bool:
	return SalidaMando.vibrar(motivo, escala)


## Destello breve de luz 2D (no-op en headless o con glitch/destellos desactivados).
func destello_luz(padre: Node, pos: Vector2, color: Color, escala: float = 1.4, energia: float = 1.4, duracion: float = 0.16) -> void:
	if not activados():
		return
	Luces.destello(padre, pos, color, escala, energia, duracion)


## Dispara la receta completa de un efecto de DatosArte.CATALOGO_EFECTOS (animación, partículas, luz, sonido, sacudida, vibración).
func disparar(id: StringName, padre: Node, pos: Vector2, rumbo: Vector2 = Vector2.RIGHT, figura_nodo: Figura = null, tono_extra: float = 1.0) -> bool:
	# V2-4: también las recetas de las clases nuevas (DatosEfectosPersonajes).
	# V2.2: y las de los estados y ataques nuevos (DatosEfectosAtaques).
	var fila: Dictionary = DatosArte.CATALOGO_EFECTOS.get(id, DatosEfectosArma.CATALOGO.get(id, DatosEfectosPersonajes.CATALOGO.get(id, DatosEfectosAtaques.CATALOGO.get(id, {}))))
	if fila.is_empty():
		return false
	var destino: Node = padre
	if destino == null or not is_instance_valid(destino) or not destino.is_inside_tree():
		# Sin padre válido, a la sala activa (como `particulas`, B-026): nunca a la escena raíz, donde sobrevivirían a la sala.
		destino = contenedor_mundo()
	if fila.has("sonido"):
		Sonido.sfx(StringName(fila["sonido"]), pos, float(fila.get("tono", 1.0)) * tono_extra)
	if fila.get("particulas", &"") == &"explosion" and is_inside_tree():
		var jugador_nodo: Node2D = get_tree().get_first_node_in_group(DatosCombate.GRUPO_JUGADOR) as Node2D
		if is_instance_valid(jugador_nodo):
			SalidaMando.vibrar_explosion(pos, jugador_nodo.global_position)
	elif fila.has("vibracion"):
		vibrar(StringName(fila["vibracion"]))
	if not activados():
		return true
	if fila.has("particulas") and destino != null:
		Particulas.lanzar(destino, StringName(fila["particulas"]), pos)
	if fila.has("fx") and destino != null:
		Fx.lanzar(destino, StringName(fila["fx"]), pos, rumbo, float(fila.get("fx_escala", 1.0)), fila.get("fx_color", Color.WHITE) as Color)
	if fila.has("luz_color") and destino != null:
		Luces.destello(destino, pos, fila["luz_color"] as Color, float(fila.get("luz_escala", 1.4)), float(fila.get("luz_energia", 1.3)), float(fila.get("luz_dur", 0.16)))
	if fila.has("sacudida"):
		sacudir(float(fila["sacudida"]), float(fila.get("sacudida_dur", 0.1)))
	if fila.has("hit_stop"):
		hit_stop(float(fila["hit_stop"]))
	if bool(fila.get("onda", false)):
		onda(pos)
	if fila.has("glitch"):
		glitch(1.0, float(fila["glitch"]))
	if bool(fila.get("aberracion", false)):
		aberracion()
	if figura_nodo != null and is_instance_valid(figura_nodo) and fila.has("pulso"):
		figura_nodo.pulso(fila["pulso"] as Vector2)
	return true


## Rebote breve de un Control de UI (botón comprado, tarjeta, aviso).
func pulso_ui(control: Control, fuerza: float = 1.08, duracion: float = 0.14) -> void:
	if not activados() or control == null or not is_instance_valid(control) or not control.is_inside_tree():
		return
	control.pivot_offset = control.size * 0.5
	# Un pulso nuevo corta el anterior y parte de escala 1 (pulsos seguidos no se acumulan ni dejan la escala a medias).
	var previo: Tween = control.get_meta(&"pulso_ui") as Tween if control.has_meta(&"pulso_ui") else null
	if previo != null and previo.is_valid():
		previo.kill()
		control.scale = Vector2.ONE
	var anim: Tween = control.create_tween().set_ignore_time_scale(true)
	control.set_meta(&"pulso_ui", anim)
	var mitad: float = maxf(0.03, duracion * 0.45)
	anim.tween_property(control, "scale", Vector2.ONE * fuerza, mitad).set_ease(Tween.EASE_OUT)
	anim.tween_property(control, "scale", Vector2.ONE, maxf(0.04, duracion - mitad)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Sacudida breve de un Control de UI por rotación (compra denegada o error, seguro dentro de contenedores).
func temblar_ui(control: Control, intensidad: float = 0.035, duracion: float = 0.2) -> void:
	if not activados() or control == null or not is_instance_valid(control) or not control.is_inside_tree():
		return
	control.pivot_offset = control.size * 0.5
	var previo: Tween = control.get_meta(&"temblar_ui") as Tween if control.has_meta(&"temblar_ui") else null
	if previo != null and previo.is_valid():
		previo.kill()
	var anim: Tween = control.create_tween().set_ignore_time_scale(true)
	control.set_meta(&"temblar_ui", anim)
	var paso: float = maxf(0.02, duracion * 0.25)
	anim.tween_property(control, "rotation", -intensidad, paso)
	anim.tween_property(control, "rotation", intensidad, paso)
	anim.tween_property(control, "rotation", -intensidad * 0.5, paso)
	anim.tween_property(control, "rotation", 0.0, paso)

func _iniciar_sacudida(fuerza: float, dur: float) -> void:
	_sacudida = maxf(_sacudida, fuerza)
	_resto = maxf(_resto, dur)
	_duracion = _resto


func desplazamiento(delta: float) -> Vector2:
	if not activados():
		return Vector2.ZERO
	return avanzar_sacudida(delta)

func avanzar_sacudida(delta: float) -> Vector2:
	if _resto <= 0.0:
		return Vector2.ZERO
	_resto = maxf(0.0, _resto - delta)
	_fase += delta * 123.0
	var desvio: Vector2 = Vector2(sin(_fase), cos(_fase * 1.37))
	var fuerza: float = _sacudida * _resto / _duracion
	if _resto == 0.0:
		_sacudida = 0.0
	return desvio * fuerza


func hit_stop(ms: float) -> void:
	if not activados() or ms <= 0.0:
		return
	_iniciar_impacto(ms)


func _iniciar_impacto(ms: float) -> void:
	var ahora: int = Time.get_ticks_msec()
	if _pausa_impacto == null:
		if not _lenta_activa and _ultimo_fin_impacto > 0 and ahora - _ultimo_fin_impacto < DatosCombate.HIT_STOP_ENFRIAMIENTO_MS:
			return
		_inicio_impacto = ahora
		_fin_impacto = ahora + ceili(minf(ms, DatosCombate.HIT_STOP_TOPE_MS))
		_escala_previa = Engine.time_scale
		Engine.time_scale = 0.05
		_programar_fin(float(_fin_impacto - ahora) / 1000.0)
		return
	var tope: int = _inicio_impacto + ceili(DatosCombate.HIT_STOP_TOPE_MS)
	_fin_impacto = mini(maxi(_fin_impacto, ahora + ceili(ms)), tope)


func _programar_fin(segundos: float) -> void:
	_pausa_impacto = get_tree().create_timer(segundos, true, false, true)
	_pausa_impacto.timeout.connect(_terminar_impacto)


func _terminar_impacto() -> void:
	var resto: int = _fin_impacto - Time.get_ticks_msec()
	if resto > 0:
		_programar_fin(float(resto) / 1000.0)
		return
	_pausa_impacto = null
	_fin_impacto = 0
	_ultimo_fin_impacto = Time.get_ticks_msec()
	Engine.time_scale = _escala_previa


## V2.1: cámara lenta (derrota de un jefe): `escala` × la escala de tiempo vigente durante `segundos` reales. Convive con el
## hit-stop (si éste termina después, restaura la escala lenta; si la lenta termina durante él, éste restaura la de antes).
## No-op sin pantalla. Devuelve si se aplicó.
func camara_lenta(escala: float, segundos: float) -> bool:
	if not activados() or segundos <= 0.0 or escala >= 1.0 or not is_inside_tree():
		return false
	if not _lenta_activa:
		_lenta_activa = true
		_lenta_previa = _escala_previa if _pausa_impacto != null else Engine.time_scale
	if _pausa_impacto != null:
		_escala_previa = _lenta_previa * escala
	else:
		Engine.time_scale = _lenta_previa * escala
	_lenta_fin = maxi(_lenta_fin, Time.get_ticks_msec() + ceili(segundos * 1000.0))
	if _lenta_timer == null:
		_programar_lenta(segundos)
	return true


func _programar_lenta(segundos: float) -> void:
	_lenta_timer = get_tree().create_timer(segundos, true, false, true)
	_lenta_timer.timeout.connect(_terminar_lenta)


func _terminar_lenta() -> void:
	_lenta_timer = null
	if not _lenta_activa:
		return
	var resto: int = _lenta_fin - Time.get_ticks_msec()
	if resto > 0:
		_programar_lenta(float(resto) / 1000.0)
		return
	restaurar_lenta()


## Termina ya la cámara lenta y deja la escala de tiempo como estaba (también al saltar la cinemática o cambiar de escena).
func restaurar_lenta() -> void:
	if not _lenta_activa:
		return
	_lenta_activa = false
	_lenta_fin = 0
	if _pausa_impacto != null:
		_escala_previa = _lenta_previa
	else:
		Engine.time_scale = _lenta_previa


func lenta_activa() -> bool:
	return _lenta_activa


## V2.2 (accesibilidad): 1 de serie; con «reducir destellos», el tope de intensidad de glitch, aberración y destellos.
static func tope_destellos() -> float:
	return DatosAccesibilidad.DESTELLO_MAX if bool(Ajustes.valores.get("reducir_destellos", false)) else 1.0


## V2.2: velocidad de juego (Opciones > Accesibilidad) como escala de tiempo base. Si hay un hit-stop o una cámara lenta
## en curso, cambia la escala a la que vuelven al acabar (no las corta). Devuelve la escala base fijada.
func fijar_velocidad(escala: float) -> float:
	var base: float = clampf(escala, 0.1, 1.0)
	if _lenta_activa:
		var factor: float = Engine.time_scale / maxf(_lenta_previa, 0.001) if _pausa_impacto == null else _escala_previa / maxf(_lenta_previa, 0.001)
		_lenta_previa = base
		if _pausa_impacto != null:
			_escala_previa = base * factor
		else:
			Engine.time_scale = base * factor
	elif _pausa_impacto != null:
		_escala_previa = base
	else:
		Engine.time_scale = base
	return base


func destello(nodo: CanvasItem) -> void:
	# El destello blanco de golpe también se apaga con «glitch y destellos» (B-026).
	if not destellos():
		return
	var anterior: Tween = nodo.get_meta(&"destello", null) as Tween if nodo.has_meta(&"destello") else null
	if anterior != null and anterior.is_valid():
		anterior.kill()
	var animacion: Tween = nodo.create_tween().set_ignore_time_scale(true)
	nodo.set_meta(&"destello", animacion)
	nodo.queue_redraw()
	animacion.tween_interval(0.1)
	animacion.tween_callback(_quitar_destello.bind(nodo))


func color_destello(nodo: CanvasItem, color: Color) -> Color:
	return Color.WHITE if nodo.has_meta(&"destello") else color


func _quitar_destello(nodo: CanvasItem) -> void:
	nodo.remove_meta(&"destello")
	nodo.queue_redraw()


func particulas(id: StringName, pos: Vector2) -> void:
	if not activados() or contenedor_mundo() == null:
		return
	Particulas.lanzar(contenedor_mundo(), id, pos)


func arco_electrico(padre: Node2D, desde: Vector2, hasta: Vector2) -> void:
	if not activados():
		return
	var arco: Line2D = Line2D.new()
	arco.width = 2.0
	arco.default_color = Paleta.JUGADOR
	arco.z_index = DatosArte.Z_FX
	var inicio: Vector2 = padre.to_local(desde)
	var fin: Vector2 = padre.to_local(hasta)
	var desvio: Vector2 = (fin - inicio).normalized().orthogonal() * 3.0
	arco.points = PackedVector2Array([inicio, inicio.lerp(fin, 0.33) + desvio, inicio.lerp(fin, 0.66) - desvio, fin])
	padre.add_child(arco)
	var animacion: Tween = arco.create_tween().set_ignore_time_scale(true)
	animacion.tween_property(arco, "modulate:a", 0.0, 0.17)
	animacion.tween_callback(arco.queue_free)
	# Rayo que cae sobre el objetivo (sprite "rayo", pies en el punto).
	var rayo: AnimatedSprite2D = Fx.lanzar(padre, &"rayo", hasta, Vector2.RIGHT)
	if rayo != null:
		rayo.offset = Vector2(-rayo.sprite_frames.get_frame_texture(rayo.animation, 0).get_width() * 0.5, -rayo.sprite_frames.get_frame_texture(rayo.animation, 0).get_height())

## V2.5: `atenuado` (golpe recortado por el blindaje de un jefe) sale apagado.
func numero_dano(pos: Vector2, n: float, critico: bool, atenuado: bool = false) -> void:
	if not activados() or contenedor_mundo() == null:
		return
	# V2.2: las etiquetas se reutilizan (antes una Label nueva con sus temas por golpe); el aspecto es el mismo.
	var etiqueta: Label = numero_libre(contenedor_mundo())
	etiqueta.text = tr("NUMERO_DANO") % roundi(n)
	etiqueta.add_theme_color_override("font_color", Paleta.XP if critico else Paleta.TINTA)
	etiqueta.position = pos + Vector2(-6.0, -15.0)
	etiqueta.modulate = Color(DatosJefes.BLINDAJE_TINTE, DatosJefes.BLINDAJE_ALFA_NUMERO) if atenuado else Color.WHITE
	etiqueta.visible = true
	var animacion: Tween = etiqueta.create_tween().set_parallel(true).set_ignore_time_scale(true)
	animacion.tween_property(etiqueta, "position:y", etiqueta.position.y - 13.0, 0.42)
	animacion.tween_property(etiqueta, "modulate:a", 0.0, 0.28).set_delay(0.14)
	animacion.finished.connect(soltar_numero.bind(etiqueta))


## Etiqueta de número de daño en `padre`: una libre del pool si la hay (de la misma sala) o una nueva.
func numero_libre(padre: Node) -> Label:
	if padre != _numeros_padre:
		_numeros_libres.clear()
		_numeros_padre = padre
	while not _numeros_libres.is_empty():
		var libre: Label = _numeros_libres.pop_back()
		if is_instance_valid(libre) and libre.get_parent() == padre and not libre.is_queued_for_deletion():
			return libre
	var etiqueta: Label = Label.new()
	etiqueta.add_theme_color_override("font_outline_color", Paleta.FONDO)
	etiqueta.add_theme_constant_override("outline_size", 3)
	etiqueta.scale = Vector2.ONE * 0.4
	etiqueta.z_as_relative = false
	etiqueta.z_index = DatosArte.Z_NUMEROS
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(etiqueta)
	return etiqueta


## Devuelve la etiqueta al pool (oculta) o la borra si el pool está lleno o la sala cambió.
func soltar_numero(etiqueta: Label) -> void:
	if not is_instance_valid(etiqueta):
		return
	if etiqueta.get_parent() != _numeros_padre or _numeros_libres.size() >= DatosGraficos.POOL_NUMEROS:
		etiqueta.queue_free()
		return
	etiqueta.visible = false
	_numeros_libres.append(etiqueta)


## Glitch de pantalla (daño, transiciones, cambios de fase): nunca más de DatosArte.GLITCH_MAX segundos.
func glitch(intensidad: float, dur: float) -> void:
	sacudir(intensidad, minf(dur, DatosArte.GLITCH_MAX))
	if not destellos() or not _preparar_pantalla():
		return
	_glitch_total = clampf(dur, 0.01, DatosArte.GLITCH_MAX)
	_glitch = _glitch_total


## Aberración cromática breve (impactos fuertes).
func aberracion(dur: float = DatosArte.ABERRACION_DURACION) -> void:
	if not destellos() or not _preparar_pantalla():
		return
	_aberracion = maxf(_aberracion, minf(dur, DatosArte.GLITCH_MAX))


## Onda de choque que distorsiona la imagen desde un punto del mundo (explosiones, ondas de jefe).
func onda(pos: Vector2) -> void:
	# V2.2: el preset Bajo apaga la distorsión (ajuste «onda»).
	if not destellos() or not onda_activa() or not _preparar_pantalla():
		return
	if _onda_tiempo >= 0.0 and _onda_tiempo < DatosArte.ONDA_MIN_REINICIO:
		return
	var vista: Viewport = get_viewport()
	var tamano: Vector2 = vista.get_visible_rect().size
	var en_pantalla: Vector2 = vista.get_canvas_transform() * pos
	_onda.set_shader_parameter(&"centro", en_pantalla / tamano)
	_onda.set_shader_parameter(&"aspecto", tamano.x / maxf(1.0, tamano.y))
	_onda_tiempo = 0.0
	_rect_onda.visible = true


## V2: dibuja la onda de choque una vez con el centro fuera de la pantalla (bajo el velo del precalentado): su tubería
## queda compilada antes del primer uso real. Se apaga sola como cualquier onda.
func precalentar_onda() -> void:
	if not destellos() or not _preparar_pantalla():
		return
	_onda.set_shader_parameter(&"centro", Vector2(-4.0, -4.0))
	_onda_tiempo = 0.0
	_rect_onda.visible = true


## Capas de shaders de pantalla listas desde el principio de la sala (viñeta y líneas siempre visibles).
func preparar_pantalla() -> void:
	if activados():
		_preparar_pantalla()


## Desaturación progresiva de la pantalla (muerte). Se apaga con efectos_pantalla.
func fijar_desaturacion(valor: float, dur: float = 0.4) -> void:
	var objetivo: float = clampf(valor, 0.0, 1.0)
	if not activados() and objetivo > 0.0:
		_desaturacion = 0.0
		return
	if _tween_desat != null and _tween_desat.is_valid():
		_tween_desat.kill()
	if objetivo > 0.0:
		_preparar_pantalla()
	if dur <= 0.0 or not is_inside_tree():
		_desaturacion = objetivo
		return
	_tween_desat = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	_tween_desat.tween_property(self, ^"_desaturacion", objetivo, dur).set_ease(Tween.EASE_OUT)


## Desenfoque y atenuado suave de la pantalla (pausa). Se apaga con efectos_pantalla.
func fijar_desenfoque(valor: float, dur: float = 0.18) -> void:
	var objetivo: float = clampf(valor, 0.0, 1.0)
	if not activados() and objetivo > 0.0:
		_desenfoque = 0.0
		return
	if _tween_desenf != null and _tween_desenf.is_valid():
		_tween_desenf.kill()
	if objetivo > 0.0:
		_preparar_pantalla()
	if dur <= 0.0 or not is_inside_tree():
		_desenfoque = objetivo
		return
	_tween_desenf = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	_tween_desenf.tween_property(self, ^"_desenfoque", objetivo, dur).set_ease(Tween.EASE_OUT)


func limpiar_filtros(dur: float = 0.15) -> void:
	fijar_desaturacion(0.0, dur)
	fijar_desenfoque(0.0, dur)


## Crea las capas de shaders la primera vez (solo con pantalla). Devuelve si están listas.
func _preparar_pantalla() -> bool:
	if _pantalla != null:
		return true
	var shader_pantalla: Shader = load("res://assets/shaders/pantalla.gdshader") as Shader
	var shader_onda: Shader = load("res://assets/shaders/onda_choque.gdshader") as Shader
	if shader_pantalla == null or shader_onda == null:
		return false
	_onda = ShaderMaterial.new()
	_onda.shader = shader_onda
	_onda.set_shader_parameter(&"fuerza", DatosArte.ONDA_FUERZA)
	_onda.set_shader_parameter(&"radio", DatosArte.ONDA_RADIO)
	_rect_onda = _capa(CAPA_ONDA, _onda)
	_rect_onda.visible = false
	_pantalla = ShaderMaterial.new()
	_pantalla.shader = shader_pantalla
	_pantalla.set_shader_parameter(&"vineta", DatosArte.VINETA)
	_pantalla.set_shader_parameter(&"lineas", DatosArte.LINEAS)
	_rect_pantalla = _capa(CAPA_PANTALLA, _pantalla)
	return true


func _capa(numero: int, material_capa: ShaderMaterial) -> ColorRect:
	var capa: CanvasLayer = CanvasLayer.new()
	capa.layer = numero
	add_child(capa)
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = material_capa
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(rect)
	return rect


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		SalidaMando.parar_vibracion()


func _actualizar_salida_mando(delta: float) -> void:
	if not is_inside_tree():
		return
	var pausado: bool = get_tree().paused
	SalidaMando.fijar_pausa(pausado)
	if _jefe_luz_restante > 0.0 and not pausado:
		_jefe_luz_restante = maxf(0.0, _jefe_luz_restante - delta)
		if _jefe_luz_restante <= 0.0:
			_jefe_luz = &""
	_luz_reloj -= delta
	if _luz_reloj > 0.0:
		return
	_luz_reloj = 0.08
	var en_menu: bool = pausado or not is_instance_valid(contenedor) or not contenedor.is_inside_tree()
	var clase_actual: StringName = StringName(Juego.partida.get("clase", ""))
	var vida_frac: float = 1.0
	var jugador_nodo: Jugador = get_tree().get_first_node_in_group(DatosCombate.GRUPO_JUGADOR) as Jugador
	if is_instance_valid(jugador_nodo) and jugador_nodo.salud != null and jugador_nodo.salud.maxima() > 0.0:
		clase_actual = jugador_nodo.clase
		vida_frac = jugador_nodo.salud.vida / jugador_nodo.salud.maxima()
		if jugador_nodo.get_parent() is Sala and (jugador_nodo.get_parent() as Sala).tipo == &"hub":
			en_menu = true
	var color_luz: Color = SalidaMando.color_objetivo(en_menu, clase_actual, vida_frac, float(Time.get_ticks_msec()) * 0.001, _jefe_luz if _jefe_luz_restante > 0.0 else &"")
	SalidaMando.aplicar_luz(color_luz)


func _process(delta: float) -> void:
	_actualizar_salida_mando(delta)
	if _pantalla == null:
		return
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	# Con los efectos de pantalla apagados la capa se oculta (no corre el shader); con «glitch y destellos» apagado
	# se cortan también el glitch, la aberración y la onda ya activos (B-026).
	var visible_efectos: bool = activados()
	_rect_pantalla.visible = visible_efectos
	if not visible_efectos:
		_glitch = 0.0
		_aberracion = 0.0
		_desaturacion = 0.0
		_desenfoque = 0.0
		_onda_tiempo = -1.0
		_rect_onda.visible = false
		_pantalla.set_shader_parameter(&"desaturacion", 0.0)
		_pantalla.set_shader_parameter(&"desenfoque", 0.0)
		return
	var con_destellos: bool = destellos()
	var lineal: bool = hdr_lineal()
	_pantalla.set_shader_parameter(&"codificar", lineal)
	_onda.set_shader_parameter(&"codificar", lineal)
	_pantalla.set_shader_parameter(&"vineta", DatosArte.VINETA)
	_pantalla.set_shader_parameter(&"lineas", DatosArte.LINEAS)
	_pantalla.set_shader_parameter(&"desaturacion", _desaturacion)
	_pantalla.set_shader_parameter(&"desenfoque", _desenfoque)
	_glitch = maxf(0.0, _glitch - real)
	_aberracion = maxf(0.0, _aberracion - real)
	# V2.2 (accesibilidad): «reducir destellos» deja el glitch y la aberración en un tope seguro.
	var tope: float = tope_destellos()
	_pantalla.set_shader_parameter(&"glitch", tope * _glitch / _glitch_total if _glitch > 0.0 and con_destellos else 0.0)
	_pantalla.set_shader_parameter(&"semilla", fmod(float(Time.get_ticks_msec()) * 0.001, 100.0))
	_pantalla.set_shader_parameter(&"aberracion", tope * DatosArte.ABERRACION_FUERZA * _aberracion / DatosArte.ABERRACION_DURACION if con_destellos else 0.0)
	if _onda_tiempo >= 0.0:
		_onda_tiempo += real
		var progreso: float = _onda_tiempo / DatosArte.ONDA_DURACION
		_onda.set_shader_parameter(&"progreso", minf(progreso, 1.0))
		if progreso >= 1.0 or not con_destellos:
			_onda_tiempo = -1.0
			_rect_onda.visible = false


func impacto(nodo: Node2D, cantidad: float, golpe: Golpe, letal: bool) -> void:
	if golpe.etiquetas.has(&"periodico"):
		return
	destello(nodo)
	numero_dano(nodo.global_position, cantidad, golpe.critico, golpe.blindado)
	sacudir(minf(cantidad * DatosCombate.SACUDIDA_POR_DANO, DatosCombate.SACUDIDA_MAXIMA), DatosCombate.SACUDIDA_DURACION)
	hit_stop(DatosCombate.HIT_STOP_FUERTE_MS if letal or golpe.critico else DatosCombate.HIT_STOP_MS)
	particulas(&"critico" if golpe.critico else &"impacto", nodo.global_position)
	if activados():
		Fx.lanzar(nodo.get_parent(), &"impacto", nodo.global_position, golpe.direccion, 1.0, Paleta.XP if golpe.critico else (Paleta.ENEMIGO if nodo is Jugador else Paleta.TINTA))
	if (golpe.critico and letal) or cantidad >= DatosArte.IMPACTO_FUERTE:
		aberracion()
	if nodo is Jugador:
		glitch(1.0, DatosArte.GLITCH_DANO)
