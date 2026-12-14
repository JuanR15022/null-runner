class_name CineRoot
extends CanvasLayer

## V2.2: cinemática del código secreto, en el sitio y sobre NULL con el juego en pausa (sin paneles ni recuadros).
## Activación (~5 s): (1) corte: el mundo se oscurece, NULL se eleva unos píxeles (su sombra se queda en el suelo) y le
## nace un aura; (2) torrente: columnas de glifos caen del cielo con estela y convergen en él; (3) los iconos reales (armas,
## exploits, artefactos, habilidades, sinergias, PARCHE) entran en espiral logarítmica, con un destello y un tic que sube
## de tono en cada tanda; (4) clímax: implosión, estallido de luz con onda de choque, rayos y glitch; (5) «ROOT ACCESS
## GRANTED» se descifra con glitch y, debajo, «Acceso root concedido · MODO PRUEBA»; (6) NULL baja y vuelve el juego.
## Desactivación (`reversa`, ~1,8 s): glitch, los iconos salen despedidos en espiral, el aura se apaga y «ROOT ACCESS
## REVOKED». Sin NULL en pantalla (Opciones) se ve su retrato en el centro.
## La línea de tiempo vive en DatosCodigos y avanza con `avanzar(dt)` (se prueba paso a paso). El estado del juego ya está
## aplicado antes de empezar: saltarla (aceptar, cancelar, pausa o interactuar tras CINE_GRACIA) solo la cierra. Sin
## pantalla (headless / bot) no construye nada y termina en el siguiente fotograma. Respeta «Sacudida», «Glitch y
## destellos» y, si existe, «reducir destellos».

signal terminada(saltada: bool)

## Segundos hasta que se puede saltar (así la tecla que envió el código no la salta al instante).
const GRACIA: float = DatosCodigos.CINE_GRACIA
const SEMILLA_AZAR: int = 2611
const ICONO_LADO: float = 40.0
const LETRA_TITULO: int = 54
const LETRA_SUB: int = 20
const LETRA_GLIFO: int = 15

## Si se construye la pantalla (false en headless; las pruebas lo fuerzan para recorrer el dibujo).
var construir: bool = DisplayServer.get_name() != "headless"
## Desactivación (la animación corta en reversa).
var reversa: bool = false
## NULL (el Jugador) sobre el que se reproduce; null = en el centro de la pantalla con su retrato.
var objetivo: Node2D
## Capas que se ocultan mientras dura (la HUD: el texto no se pisa con sus paneles); vuelven al acabar o saltarla.
var ocultar: Array[CanvasLayer] = []
var tiempo: float = 0.0
var duracion: float = DatosCodigos.CINE_DURACION
var acabada: bool = false
var saltada: bool = false
## Iconos absorbidos (o expulsados en reversa) y tandas de absorción.
var absorbidos: int = 0
var tandas: int = 0

var _fondo: Lienzo
var _frente: Lienzo
var _null: Sprite2D
var _aviso: Label
var _azar: RandomNumberGenerator
var _iconos: Array[Dictionary] = []
var _gotas: Array[Dictionary] = []
var _rayos: Array[float] = []
var _hitos: Dictionary = {}
var _anillos: Array[float] = []
var _pulso: float = 0.0
var _temblor: float = 0.0
var _desplazamiento: Vector2 = Vector2.ZERO
var _figura: Figura
var _figura_visible: bool = true
## Pies de NULL en pantalla, píxeles de pantalla por píxel del mundo y alto del sprite (en pantalla).
var _centro: Vector2 = Vector2.ZERO
var _escala: float = 1.0
var _alto: float = 32.0
var _radio_inicio: float = 600.0
var _ultimo_us: int = 0
var _ocultas: Dictionary = {}


class Lienzo extends Control:
	var cine: CineRoot
	var frente: bool = false

	func _draw() -> void:
		if is_instance_valid(cine):
			cine.dibujar(self, frente)


## Crea y lanza la cinemática sobre `padre` (la pantalla), sobre `objetivo_nodo` (NULL) o en el centro. Conecta
## `terminada` después de llamar.
static func reproducir(padre: Node, objetivo_nodo: Node2D = null, en_reversa: bool = false, capas_ocultas: Array[CanvasLayer] = []) -> CineRoot:
	var cine: CineRoot = CineRoot.new()
	cine.objetivo = objetivo_nodo
	cine.reversa = en_reversa
	cine.ocultar = capas_ocultas
	padre.add_child(cine)
	return cine


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 24
	duracion = DatosCodigos.cine_duracion(reversa)
	if not construir:
		_terminar.call_deferred(false)
		return
	_azar = Juego.rng_presentacion(SEMILLA_AZAR + int(reversa))
	_fondo = _nuevo_lienzo(false)
	_null = Sprite2D.new()
	_null.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_null)
	_frente = _nuevo_lienzo(true)
	_aviso = Label.new()
	_aviso.text = tr("CINE_ROOT_SALTAR") % [Controles.texto_de(&"interactuar"), Controles.texto_de(&"ui_cancel")]
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.modulate.a = 0.0
	add_child(_aviso)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_aviso.offset_left = -520.0
	_aviso.offset_right = -24.0
	_aviso.offset_top = 16.0
	_aviso.offset_bottom = 44.0
	for capa: CanvasLayer in ocultar:
		if is_instance_valid(capa):
			_ocultas[capa] = capa.visible
			capa.visible = false
	_preparar_null()
	_preparar_iconos()
	_preparar_torrente()
	for _r: int in range(DatosCodigos.CINE_RAYOS):
		_rayos.append(_azar.randf() * TAU)
	_actualizar_null()


func _nuevo_lienzo(es_frente: bool) -> Lienzo:
	var lienzo: Lienzo = Lienzo.new()
	lienzo.cine = self
	lienzo.frente = es_frente
	lienzo.mouse_filter = Control.MOUSE_FILTER_STOP if es_frente else Control.MOUSE_FILTER_IGNORE
	lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(lienzo)
	lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return lienzo


## NULL: una copia del fotograma actual de su sprite (con el material de su skin) encima del oscurecido; la figura real se
## oculta mientras dura. Sin NULL en pantalla, su retrato.
func _preparar_null() -> void:
	var jugador: Jugador = objetivo as Jugador
	if jugador != null and is_instance_valid(jugador.figura) and jugador.figura.cargada and jugador.figura.is_inside_tree():
		_figura = jugador.figura
		var sprite: AnimatedSprite2D = _figura.sprite
		_null.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		_null.centered = false
		_null.offset = sprite.offset
		_null.flip_h = sprite.flip_h
		_null.material = sprite.material
		_figura_visible = _figura.visible
		_figura.visible = false
		if _null.texture != null:
			_alto = _null.texture.get_height()
		return
	if objetivo != null:
		_null.visible = false
		return
	var clase: String = String(Juego.partida.get("clase", ""))
	var retrato: Texture2D = Arte.retrato(StringName("null_" + clase))
	if retrato == null:
		retrato = Arte.retrato(&"null")
	_null.texture = retrato
	_null.centered = false
	if retrato != null:
		_null.offset = Vector2(-retrato.get_width() * 0.5, -retrato.get_height())
		_alto = retrato.get_height()
	_null.visible = retrato != null


## Iconos reales: se reparten por categorías (con llaves y los retratos de los personajes nuevos de propina).
func _preparar_iconos() -> void:
	var pilas: Array[Array] = []
	for categoria: String in DatosCodigos.CINE_CATEGORIAS:
		var ids: Array = Arte.iconos(categoria).keys()
		ids.sort()
		var pila: Array = []
		for id: Variant in ids:
			var textura: Texture2D = Arte.icono(StringName(id), 32, categoria)
			if textura != null:
				pila.append(textura)
		_barajar(pila)
		pilas.append(pila)
	var extras: Array[Texture2D] = []
	for _caso: int in range(3):
		extras.append(Arte.fotograma(&"llave_hud", 0, &"llena"))
	for id: StringName in [&"null_daemonista", &"null_phreaker"]:
		extras.append(Arte.retrato(id))
	var cantidad: int = DatosCodigos.CINE_ICONOS_FUERA if reversa else DatosCodigos.CINE_ICONOS
	var elegidos: Array[Texture2D] = []
	var vueltas: int = 0
	while elegidos.size() < cantidad and vueltas < 64:
		for pila: Array in pilas:
			if not pila.is_empty() and elegidos.size() < cantidad:
				elegidos.append(pila.pop_back())
		if vueltas % 3 == 1 and not extras.is_empty():
			elegidos.append(extras.pop_back())
		vueltas += 1
	var validos: Array[Texture2D] = []
	for textura: Texture2D in elegidos:
		if textura != null:
			validos.append(textura)
	var fase: Vector2 = (DatosCodigos.CINE_FUERA_FASES[&"expulsion"] if reversa else DatosCodigos.CINE_FASES[&"espiral"])
	var total: int = validos.size()
	for indice: int in range(total):
		var u: float = float(indice) / maxf(1.0, total - 1.0)
		var viaje: float
		var salida: float
		if reversa:
			viaje = 0.75
			salida = fase.x + (fase.y - fase.x - viaje) * u
		else:
			# Llegadas cada vez más seguidas (raíz de u) y viajes cada vez más cortos: la espiral acelera.
			viaje = lerpf(0.95, 0.45, u)
			salida = fase.x + 0.95 + (fase.y - fase.x - 0.95) * sqrt(u) - viaje
		_iconos.append({
			"tex": validos[indice], "t0": salida, "dur": viaje, "angulo": indice * 2.39996 + _azar.randf() * 0.3,
			"giro": 1.0 if indice % 2 == 0 else -1.0, "hecho": false, "n": indice,
		})


## Gotas del torrente: caen desde arriba en columnas y se curvan hacia NULL.
func _preparar_torrente() -> void:
	if reversa:
		return
	var fase: Vector2 = DatosCodigos.CINE_FASES[&"torrente"]
	for indice: int in range(DatosCodigos.CINE_GOTAS):
		var u: float = float(indice) / float(DatosCodigos.CINE_GOTAS)
		var dur: float = _azar.randf_range(0.55, 1.05)
		_gotas.append({
			"x": _azar.randf(), "t0": lerpf(fase.x, fase.y - dur, u) + _azar.randf_range(-0.05, 0.05), "dur": dur,
			"semilla": _azar.randi_range(0, 9999), "brillo": _azar.randf_range(0.5, 1.0),
		})


func _barajar(lista: Array) -> void:
	for i: int in range(lista.size() - 1, 0, -1):
		lista.insert(_azar.randi_range(0, i), lista.pop_at(i))


## Avanza con el tiempo real (no le afectan el hit-stop, la cámara lenta ni la velocidad de juego de Accesibilidad).
func _process(_delta: float) -> void:
	var ahora: int = Time.get_ticks_usec()
	if _ultimo_us > 0:
		avanzar(clampf(float(ahora - _ultimo_us) / 1000000.0, 0.0, 0.1))
	_ultimo_us = ahora


## Adelanta la cinemática `delta` segundos (sonidos, absorciones, sacudida y fin).
func avanzar(delta: float) -> void:
	if acabada or not construir:
		return
	tiempo += delta
	_pulso = maxf(0.0, _pulso - delta * 4.0)
	_temblor = maxf(0.0, _temblor - delta * 7.0)
	if is_instance_valid(_aviso):
		_aviso.modulate.a = clampf((tiempo - GRACIA - 0.3) * 0.8, 0.0, 0.55)
	_hitos_de_sonido()
	for icono: Dictionary in _iconos:
		if not icono["hecho"] and tiempo >= float(icono["t0"]) + float(icono["dur"]) * (0.0 if reversa else 1.0):
			icono["hecho"] = true
			absorbidos += 1
			if absorbidos % DatosCodigos.CINE_TANDA == 0 or absorbidos == _iconos.size():
				_tanda()
	if tiempo >= duracion:
		_terminar(false)
		return
	_actualizar_null()
	if is_instance_valid(_fondo):
		_fondo.queue_redraw()
	if is_instance_valid(_frente):
		_frente.queue_redraw()


## Fin de una tanda: destello, anillo y un tic que sube de tono (en reversa, baja).
func _tanda() -> void:
	tandas += 1
	_pulso = 1.0
	_anillos.append(tiempo)
	var tono: float = (1.25 - 0.06 * tandas) if reversa else (0.85 + 0.09 * tandas)
	Sonido.sfx(&"recoger_xp", null, clampf(tono, 0.5, 2.0))
	if tandas % 3 == 0:
		_sacudir(2.5)


func _hito(clave: String, cuando: float) -> bool:
	if tiempo >= cuando and not _hitos.has(clave):
		_hitos[clave] = true
		return true
	return false


func _fase(nombre: StringName) -> Vector2:
	return (DatosCodigos.CINE_FUERA_FASES if reversa else DatosCodigos.CINE_FASES).get(nombre, Vector2.ZERO)


func _avance(nombre: StringName) -> float:
	return DatosCodigos.cine_avance(nombre, tiempo, reversa)


func _hitos_de_sonido() -> void:
	if reversa:
		if _hito("corte", 0.02):
			Sonido.sfx(&"glitch", null, 0.7)
			Sonido.sfx(&"menu_atras", null, 0.6)
			Efectos.glitch(1.0, 0.2)
			_sacudir(4.0)
		if _hito("expulsion", _fase(&"expulsion").x):
			Sonido.sfx(&"teletransporte", null, 0.7)
		if _hito("texto", _fase(&"texto").x):
			Sonido.sfx(&"glitch", null, 0.9)
			Efectos.aberracion()
		return
	if _hito("corte", 0.02):
		Sonido.sfx(&"glitch", null, 0.8)
		Sonido.sfx(&"teletransporte", null, 0.7)
	if _hito("torrente", _fase(&"torrente").x):
		Sonido.sfx(&"recoger_datos", null, 0.8)
	if _hito("espiral", _fase(&"espiral").x):
		Sonido.sfx(&"recoger_artefacto", null, 0.9)
	if _hito("implosion", _fase(&"climax").x):
		Sonido.sfx(&"sinergia", null, 0.9)
	if _hito("estallido", _momento_estallido()):
		Sonido.sfx(&"arma_legendaria", null, 1.0)
		Sonido.sfx(&"subir_nivel", null, 1.0)
		_sacudir(10.0)
		Efectos.glitch(1.8, 0.35)
		Efectos.aberracion()
		Efectos.sacudir(8.0, 0.4)
		if is_instance_valid(objetivo) and objetivo.is_inside_tree():
			Efectos.onda(objetivo.global_position)
	if _hito("texto", _fase(&"texto").x):
		Sonido.sfx(&"glitch", null, 1.3)
	if _hito("bajada", _fase(&"bajada").x):
		Sonido.sfx(&"teletransporte", null, 1.15)


func _momento_estallido() -> float:
	var climax: Vector2 = _fase(&"climax")
	return climax.x + (climax.y - climax.x) * 0.3


## Sacudida de la propia cinemática (escalada por el ajuste «Sacudida»).
func _sacudir(fuerza: float) -> void:
	_temblor = maxf(_temblor, fuerza * clampf(float(Ajustes.valores.get("sacudida", 1.0)), 0.0, 1.0))


func _input(evento: InputEvent) -> void:
	if acabada or not evento.is_pressed() or evento.is_echo():
		return
	if evento.is_action_pressed("ui_accept") or evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("pausa") or evento.is_action_pressed("interactuar"):
		# Mientras dura, ni la pausa ni los menús reciben estas teclas (la pausa no se cierra a medias).
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		if tiempo >= GRACIA:
			saltar()


func saltar() -> void:
	if acabada:
		return
	_terminar(true)


func _terminar(fue_saltada: bool) -> void:
	if acabada:
		return
	acabada = true
	saltada = fue_saltada
	_devolver_figura()
	terminada.emit(fue_saltada)
	queue_free()


func _exit_tree() -> void:
	_devolver_figura()


func _devolver_figura() -> void:
	if is_instance_valid(_figura):
		_figura.visible = _figura_visible
	_figura = null
	for capa: Variant in _ocultas:
		if is_instance_valid(capa):
			(capa as CanvasLayer).visible = bool(_ocultas[capa])
	_ocultas.clear()


# --- Posición de NULL ---

## Pies de NULL en pantalla y su escala (sigue a la cámara aunque tiemble); el sprite copiado se eleva y late.
func _actualizar_null() -> void:
	var vista: Vector2 = _tamano()
	_radio_inicio = maxf(vista.x, vista.y) * 0.62
	if is_instance_valid(_figura):
		var transformada: Transform2D = _figura.get_global_transform_with_canvas()
		_centro = transformada.origin
		_escala = maxf(0.5, absf(transformada.get_scale().x))
	elif is_instance_valid(objetivo) and objetivo.is_inside_tree():
		var transformada: Transform2D = objetivo.get_global_transform_with_canvas()
		_centro = transformada.origin
		_escala = maxf(0.5, absf(transformada.get_scale().x))
	else:
		_centro = Vector2(vista.x * 0.5, vista.y * 0.68)
		_escala = DatosCodigos.CINE_RETRATO_ESCALA
	if not is_instance_valid(_null):
		return
	var latido: float = 1.0 + 0.06 * _pulso
	_null.position = _centro - Vector2(0.0, elevacion()) + _desplazamiento
	_null.scale = Vector2(_escala, _escala) * latido
	var brillo: float = 1.0 + 0.35 * _pulso + destello_climax() * (1.2 if Efectos.destellos() else 0.3)
	_null.modulate = Color(brillo, brillo, brillo, 1.0)


func _tamano() -> Vector2:
	if is_instance_valid(_fondo) and _fondo.size.x > 0.0:
		return _fondo.size
	return get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)


## Píxeles de pantalla que NULL está elevado ahora (sube en el corte, flota y baja al final).
func elevacion() -> float:
	var alto: float = DatosCodigos.CINE_ELEVACION * _escala
	if reversa:
		return alto * 0.6 * clampf(tiempo / 0.15, 0.0, 1.0) * (1.0 - _suave(_avance(&"bajada")))
	var flota: float = sin(tiempo * 5.0) * 0.12
	return alto * (_suave(_avance(&"corte")) + flota * _avance(&"corte")) * (1.0 - _suave(_avance(&"bajada")))


## Intensidad 0..1 del destello del estallido (pico justo tras la implosión).
func destello_climax() -> float:
	if reversa:
		return 0.0
	var edad: float = tiempo - _momento_estallido()
	return clampf(1.0 - edad / 0.45, 0.0, 1.0) if edad >= 0.0 else 0.0


## Oscurecido del mundo (0..1).
func oscuridad() -> float:
	if reversa:
		return 0.6 * clampf(tiempo / 0.12, 0.0, 1.0) * (1.0 - _avance(&"bajada"))
	return DatosCodigos.CINE_OSCURIDAD * _suave(_avance(&"corte")) * (1.0 - _suave(_avance(&"bajada")))


static func _suave(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


# --- Dibujo ---

func _destellos() -> bool:
	return Efectos.destellos()


## Destellos suaves: ajuste «reducir destellos» (si existe) o «Glitch y destellos» apagado.
func _factor_destello() -> float:
	if not _destellos():
		return 0.25
	return 0.45 if bool(Ajustes.valores.get("reducir_destellos", false)) else 1.0


func _color() -> Color:
	return DatosCodigos.CINE_COLOR_FUERA if reversa else DatosCodigos.CINE_COLOR


## Dibujo de un lienzo: el de fondo (oscurecido, sombra, aura y torrente, debajo de NULL) o el de frente (iconos, anillos,
## estallido, rayos, glitch y texto).
func dibujar(c: Control, frente: bool) -> void:
	var tam: Vector2 = c.size
	if tam.x <= 0.0 or tam.y <= 0.0:
		return
	if not frente:
		_desplazamiento = Vector2(_azar.randf_range(-1.0, 1.0), _azar.randf_range(-1.0, 1.0)) * _temblor
	c.draw_set_transform(_desplazamiento, 0.0, Vector2.ONE)
	if frente:
		_dibujar_iconos(c)
		_dibujar_anillos(c)
		_dibujar_estallido(c, tam)
		_dibujar_glitch(c, tam)
		_dibujar_texto(c, tam)
	else:
		c.draw_rect(Rect2(-24, -24, tam.x + 48, tam.y + 48), Color(0.0, 0.01, 0.03, oscuridad()))
		_dibujar_sombra(c)
		_dibujar_aura(c)
		_dibujar_torrente(c, tam)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Centro del cuerpo de NULL (elevado) en pantalla.
func cuerpo() -> Vector2:
	return _centro - Vector2(0.0, elevacion() + _alto * 0.5 * _escala)


## Sombra en el suelo: se queda abajo, más pequeña y tenue cuanto más sube NULL.
func _dibujar_sombra(c: Control) -> void:
	var subida: float = clampf(elevacion() / maxf(1.0, DatosCodigos.CINE_ELEVACION * _escala), 0.0, 1.0)
	var radio: float = 9.0 * _escala * (1.0 - 0.35 * subida)
	c.draw_set_transform(_desplazamiento + _centro, 0.0, Vector2(1.0, 0.32))
	c.draw_circle(Vector2.ZERO, radio, Color(0.0, 0.0, 0.0, 0.55 * oscuridad() * (1.0 - 0.4 * subida)))
	c.draw_set_transform(_desplazamiento, 0.0, Vector2.ONE)


## Aura: halos que crecen con lo absorbido, arcos que giran y la implosión del clímax (en reversa se apaga).
func _dibujar_aura(c: Control) -> void:
	var color: Color = _color()
	var centro: Vector2 = cuerpo()
	var fuerza: float
	var radio: float
	if reversa:
		fuerza = 1.0 - _suave(_avance(&"expulsion"))
		radio = (22.0 + 26.0 * fuerza) * _escala * 0.5
	else:
		var progreso: float = clampf(float(absorbidos) / maxf(1.0, float(_iconos.size())), 0.0, 1.0)
		fuerza = _suave(_avance(&"corte")) * (1.0 - _avance(&"bajada") * 0.8)
		radio = (18.0 + 22.0 * progreso) * _escala * 0.5
		var climax: Vector2 = _fase(&"climax")
		if tiempo >= climax.x and tiempo < _momento_estallido():
			radio *= 1.0 - 0.85 * clampf((tiempo - climax.x) / (_momento_estallido() - climax.x), 0.0, 1.0)
		elif tiempo >= _momento_estallido():
			radio *= 1.0 + 0.5 * destello_climax()
	if fuerza <= 0.0:
		return
	radio += _pulso * 6.0 * _escala * 0.5
	for capa: int in range(6):
		var r: float = radio * (1.0 + capa * 0.35)
		c.draw_circle(centro, r, Color(color.r * 1.5, color.g * 1.5, color.b * 1.5, (0.07 + 0.06 * _pulso) * fuerza * (1.0 - capa * 0.15)))
	for anillo: int in range(3):
		var giro: float = tiempo * (2.2 + anillo * 1.3) * (1.0 if anillo % 2 == 0 else -1.0)
		var r: float = radio * (1.35 + anillo * 0.4)
		for tramo: int in range(3):
			var desde: float = giro + tramo * TAU / 3.0
			c.draw_arc(centro, r, desde, desde + 1.1, 18, Color(DatosCodigos.CINE_COLOR_2.lerp(color, anillo * 0.4), 0.55 * fuerza), 1.5 + 0.5 * anillo, true)


## Torrente: columnas de glifos que caen y se curvan hacia NULL, con estela.
func _dibujar_torrente(c: Control, tam: Vector2) -> void:
	if _gotas.is_empty():
		return
	var fuente: Font = Tema.fuente()
	var destino: Vector2 = cuerpo()
	var glifos: String = DatosCodigos.CINE_GLIFOS
	var cuadro: int = int(tiempo * 14.0)
	for gota: Dictionary in _gotas:
		var local: float = (tiempo - float(gota["t0"])) / float(gota["dur"])
		if local <= 0.0 or local >= 1.0 + DatosCodigos.CINE_ESTELA * 0.045:
			continue
		var x0: float = float(gota["x"]) * tam.x
		var inicio: Vector2 = Vector2(x0, -30.0)
		var control: Vector2 = Vector2(x0, lerpf(-30.0, destino.y, 0.6))
		for paso: int in range(DatosCodigos.CINE_ESTELA):
			var p: float = local - paso * 0.045
			if p < 0.0 or p > 1.0:
				continue
			var q: float = p * p
			var pos: Vector2 = inicio.lerp(control, q).lerp(control.lerp(destino, q), q)
			var indice: int = (int(gota["semilla"]) + (cuadro if paso == 0 else paso * 7)) % glifos.length()
			var alfa: float = float(gota["brillo"]) * (1.0 - float(paso) / DatosCodigos.CINE_ESTELA) * (1.0 - 0.6 * q)
			var tinte: Color = Color(1.6, 2.0, 1.4) if paso == 0 else DatosCodigos.CINE_COLOR.lerp(DatosCodigos.CINE_COLOR_2, 0.3 * q)
			c.draw_string(fuente, pos, glifos.substr(indice, 1), HORIZONTAL_ALIGNMENT_CENTER, -1, LETRA_GLIFO, Color(tinte, alfa))


## Posición de un icono en su espiral logarítmica (`p` 0 = fuera, 1 = en NULL).
func _posicion_espiral(icono: Dictionary, p: float) -> Vector2:
	var vueltas: float = DatosCodigos.CINE_VUELTAS * TAU
	var final: float = 6.0 * _escala * 0.5
	var b: float = log(_radio_inicio / maxf(1.0, final)) / vueltas
	var theta: float = p * vueltas
	var radio: float = _radio_inicio * exp(-b * theta)
	var angulo: float = float(icono["angulo"]) + theta * float(icono["giro"])
	return cuerpo() + Vector2(cos(angulo), sin(angulo) * 0.82) * radio


## Iconos en espiral con estela (entran; en reversa salen despedidos y se desvanecen).
func _dibujar_iconos(c: Control) -> void:
	for icono: Dictionary in _iconos:
		var local: float = (tiempo - float(icono["t0"])) / float(icono["dur"])
		if local < 0.0 or local > 1.0:
			continue
		var p: float = (1.0 - _suave(local)) if reversa else (local * local * (2.0 - local))
		var textura: Texture2D = icono["tex"]
		for estela: int in range(5):
			var pe: float = clampf(p + (0.035 * estela if reversa else -0.035 * estela), 0.0, 1.0)
			var pos: Vector2 = _posicion_espiral(icono, pe)
			var lado: float = ICONO_LADO * (1.0 - 0.6 * pe) * (1.0 - estela * 0.12)
			var alfa: float = (1.0 if estela == 0 else 0.32 / estela)
			alfa *= (1.0 - local) if reversa else (1.0 - clampf((p - 0.9) / 0.1, 0.0, 1.0))
			var brillo: float = 1.0 + (0.8 * pe if estela == 0 else 0.0)
			c.draw_texture_rect(textura, Rect2(pos - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false, Color(brillo, brillo, brillo, alfa))


## Anillos de luz de cada tanda.
func _dibujar_anillos(c: Control) -> void:
	var centro: Vector2 = cuerpo()
	for nacimiento: float in _anillos:
		var edad: float = tiempo - nacimiento
		if edad < 0.45:
			var radio: float = (8.0 + edad * 140.0) * _escala * 0.5
			c.draw_arc(centro, radio, 0.0, TAU, 40, Color(_color() * 1.6, (1.0 - edad / 0.45) * 0.85), 2.0, true)


## Clímax: destello de pantalla, onda de choque (dos anillos) y rayos radiales.
func _dibujar_estallido(c: Control, tam: Vector2) -> void:
	var destello: float = destello_climax()
	if destello <= 0.0:
		return
	var centro: Vector2 = cuerpo()
	var edad: float = tiempo - _momento_estallido()
	var factor: float = _factor_destello()
	c.draw_rect(Rect2(-24, -24, tam.x + 48, tam.y + 48), Color(1.4, 1.8, 1.3, destello * destello * 0.8 * factor))
	for onda: int in range(2):
		var radio: float = (edad - onda * 0.08) * maxf(tam.x, tam.y) * 1.3
		if radio > 0.0:
			c.draw_arc(centro, radio, 0.0, TAU, 64, Color(DatosCodigos.CINE_COLOR_2 * 1.5, destello * 0.8), 6.0 - onda * 2.5, true)
	for angulo: float in _rayos:
		var largo: float = (0.3 + 0.7 * (1.0 - destello)) * maxf(tam.x, tam.y) * 0.75
		var dir: Vector2 = Vector2.from_angle(angulo)
		c.draw_line(centro + dir * 10.0 * _escala * 0.5, centro + dir * largo, Color(1.5, 1.9, 1.2, destello * 0.7 * factor), 3.0 + 4.0 * destello, true)


## Glitch propio: tiras horizontales desplazadas cian y magenta en los momentos fuertes (solo con «Glitch y destellos»).
func _dibujar_glitch(c: Control, tam: Vector2) -> void:
	if not _destellos():
		return
	var fuerza: float
	if reversa:
		fuerza = maxf(1.0 - tiempo / 0.3, 0.25 * (1.0 - _avance(&"texto")) * float(int(tiempo * 9.0) % 3 == 0))
	else:
		fuerza = maxf(destello_climax(), 1.0 - clampf(tiempo / 0.18, 0.0, 1.0))
	fuerza *= _factor_destello()
	if fuerza <= 0.02:
		return
	var azar: RandomNumberGenerator = Juego.rng_presentacion(int(tiempo * 30.0) + 7)
	for _tira: int in range(6):
		var y: float = azar.randf() * tam.y
		var alto: float = azar.randf_range(3.0, 18.0)
		var color: Color = DatosCodigos.CINE_COLOR_2 if azar.randf() < 0.5 else Color(1.6, 0.25, 1.1)
		c.draw_rect(Rect2(azar.randf_range(-40.0, 40.0) * fuerza, y, tam.x, alto), Color(color, 0.16 * fuerza))


## Texto que se descifra: cada letra pasa por glifos al azar hasta fijarse (de izquierda a derecha), con copias cian y
## magenta mientras se descifra; debajo, el subtítulo pequeño.
func _dibujar_texto(c: Control, tam: Vector2) -> void:
	var fase: Vector2 = _fase(&"texto")
	if tiempo < fase.x:
		return
	var fuente: Font = Tema.fuente()
	var titulo: String = tr("CINE_ROOT_REVOKED" if reversa else "CINE_ROOT_GRANTED")
	var salida: float = (1.0 - _avance(&"bajada")) if not reversa else (1.0 - clampf((tiempo - fase.y) / 0.25, 0.0, 1.0))
	var alfa: float = clampf((tiempo - fase.x) / 0.12, 0.0, 1.0) * salida
	if alfa <= 0.0:
		return
	var descifrado: float = (fase.y - fase.x) * 0.55
	var caja: Dictionary = disposicion_texto(tam, titulo, tr(subtitulo_clave()))
	var letra_titulo: int = int(caja["letra"])
	var x: float = (caja["titulo"] as Rect2).position.x
	var y: float = (caja["titulo"] as Rect2).position.y + fuente.get_ascent(letra_titulo)
	var glifos: String = DatosCodigos.CINE_GLIFOS
	var cuadro: int = int(tiempo * 20.0)
	var color: Color = _color()
	for indice: int in range(titulo.length()):
		var letra: String = titulo.substr(indice, 1)
		var celda: float = fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, letra_titulo).x
		var fijada: float = fase.x + descifrado * float(indice) / maxf(1.0, titulo.length() - 1.0) + 0.06 * float((indice * 37) % 5)
		var mostrada: String = letra
		var revuelta: bool = tiempo < fijada and letra != " "
		if revuelta:
			mostrada = glifos.substr((indice * 13 + cuadro * 7) % glifos.length(), 1)
		var pos: Vector2 = Vector2(x, y)
		if (revuelta or tiempo - fijada < 0.15) and _destellos():
			var d: float = 3.0 + 3.0 * float(revuelta)
			c.draw_string(fuente, pos + Vector2(-d, 0), mostrada, HORIZONTAL_ALIGNMENT_LEFT, celda, letra_titulo, Color(0.1, 1.4, 1.6, 0.5 * alfa))
			c.draw_string(fuente, pos + Vector2(d, 0), mostrada, HORIZONTAL_ALIGNMENT_LEFT, celda, letra_titulo, Color(1.6, 0.2, 1.1, 0.5 * alfa))
		c.draw_string_outline(fuente, pos, mostrada, HORIZONTAL_ALIGNMENT_LEFT, celda, letra_titulo, 8, Color(0, 0, 0, 0.85 * alfa))
		var tinte: Color = Color(color.r * 1.3, color.g * 1.3, color.b * 1.3, alfa) if not revuelta else Color(DatosCodigos.CINE_COLOR_2, 0.8 * alfa)
		c.draw_string(fuente, pos, mostrada, HORIZONTAL_ALIGNMENT_LEFT, celda, letra_titulo, tinte)
		x += celda
	var sub_alfa: float = alfa * clampf((tiempo - fase.x - descifrado * 0.8) / 0.3, 0.0, 1.0)
	if sub_alfa <= 0.0:
		return
	var subtitulo: String = tr(subtitulo_clave())
	var letra_sub: int = int(caja["letra_sub"])
	var sub_y: float = (caja["sub"] as Rect2).position.y + fuente.get_ascent(letra_sub)
	c.draw_string_outline(fuente, Vector2(0, sub_y), subtitulo, HORIZONTAL_ALIGNMENT_CENTER, tam.x, letra_sub, 5, Color(0, 0, 0, 0.8 * sub_alfa))
	c.draw_string(fuente, Vector2(0, sub_y), subtitulo, HORIZONTAL_ALIGNMENT_CENTER, tam.x, letra_sub, Color(DatosCodigos.HUD_COLOR * 1.25, sub_alfa))


## Dónde va el texto: centrado en horizontal, el título a CINE_TITULO_ALTO del alto de la pantalla y el subtítulo debajo.
## La letra crece con «tamaño de texto» (Accesibilidad) y se encoge si no cabe en el ancho (margen CINE_TEXTO_MARGEN).
## Devuelve {titulo: Rect2, sub: Rect2, letra: int, letra_sub: int} (rectángulos en pantalla).
func disposicion_texto(tam: Vector2, titulo: String, subtitulo: String) -> Dictionary:
	var fuente: Font = Tema.fuente()
	var factor: float = clampf(float(Ajustes.valores.get("tamano_texto", 100)) / 100.0, 1.0, 2.0)
	var util: float = tam.x - 2.0 * DatosCodigos.CINE_TEXTO_MARGEN
	var letra: int = roundi(LETRA_TITULO * factor)
	var ancho: float = fuente.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x
	if ancho > util:
		letra = maxi(12, floori(letra * util / ancho))
		ancho = fuente.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x
	var letra_sub: int = roundi(LETRA_SUB * factor)
	var ancho_sub: float = fuente.get_string_size(subtitulo, HORIZONTAL_ALIGNMENT_LEFT, -1, letra_sub).x
	if ancho_sub > util:
		letra_sub = maxi(10, floori(letra_sub * util / ancho_sub))
		ancho_sub = fuente.get_string_size(subtitulo, HORIZONTAL_ALIGNMENT_LEFT, -1, letra_sub).x
	var alto: float = fuente.get_height(letra)
	var arriba: float = tam.y * DatosCodigos.CINE_TITULO_ALTO - alto * 0.5
	var rect_titulo: Rect2 = Rect2((tam.x - ancho) * 0.5, arriba, ancho, alto)
	var alto_sub: float = fuente.get_height(letra_sub)
	var rect_sub: Rect2 = Rect2((tam.x - ancho_sub) * 0.5, rect_titulo.end.y + alto_sub * 0.4, ancho_sub, alto_sub)
	return {"titulo": rect_titulo, "sub": rect_sub, "letra": letra, "letra_sub": letra_sub}


## Subtítulo: en vivo («MODO PRUEBA»), desde Opciones (próxima partida) o al apagarlo.
func subtitulo_clave() -> String:
	if reversa:
		return "CINE_ROOT_SUB_FUERA"
	return "CINE_ROOT_SUB_VIVO" if objetivo != null else "CINE_ROOT_SUB"
