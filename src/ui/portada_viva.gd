class_name PortadaViva
extends Control

## Capa animada sobre la portada del menú principal (fase 7A2): estrellas que titilan, lluvia de datos,
## anillos de la torre OBELISCO girando y pulsando, luces parpadeantes de edificios y racks, rejilla que avanza
## hacia el horizonte y la capa de NULL ondeando al viento. Solo usa un RNG propio; se apaga con efectos_pantalla.

const ANCHO_BASE: float = 640.0
const ALTO_BASE: float = 360.0
const HORIZONTE_Y: float = 0.578
const TORRE_CENTRO: Vector2 = Vector2(0.5, 0.21)
const TORRE_PUNTA_Y: float = 0.025
const NULL_POS: Vector2 = Vector2(0.5, 0.888)

var _tiempo: float = 0.0
var _estrellas: Array[Dictionary] = []
var _luces: Array[Dictionary] = []
var _lluvia: Array[Dictionary] = []
var _paquetes: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng: RandomNumberGenerator = Juego.rng_presentacion(7021)
	for _i: int in range(48):
		_estrellas.append({
			"uv": Vector2(rng.randf_range(0.02, 0.98), rng.randf_range(0.02, 0.46)),
			"vel": rng.randf_range(1.4, 4.2),
			"fase": rng.randf_range(0.0, TAU),
			"tam": rng.randf_range(1.2, 2.5),
			"color": [Paleta.TINTA, Paleta.JUGADOR, Color("#ff8ce6"), Paleta.DATOS][rng.randi_range(0, 3)],
		})
	for _i: int in range(38):
		var lateral: bool = rng.randf() < 0.45
		var x: float = rng.randf_range(0.04, 0.26) if lateral and rng.randf() < 0.5 else (rng.randf_range(0.74, 0.96) if lateral else rng.randf_range(0.12, 0.88))
		var y: float = rng.randf_range(0.46, 0.568)
		_luces.append({
			"uv": Vector2(x, y),
			"vel": rng.randf_range(1.2, 5.5),
			"fase": rng.randf_range(0.0, TAU),
			"umbral": rng.randf_range(-0.15, 0.35),
			"color": [Paleta.JUGADOR, Color("#ff3bd4"), Paleta.DATOS, Paleta.ENEMIGO][rng.randi_range(0, 3)],
		})
	for _i: int in range(14):
		_lluvia.append({
			"x": rng.randf_range(0.05, 0.95),
			"vel": rng.randf_range(0.09, 0.22),
			"fase": rng.randf(),
			"largo": rng.randi_range(4, 9),
			"color": Paleta.JUGADOR if rng.randf() < 0.7 else Paleta.XP,
		})
	for _i: int in range(10):
		_paquetes.append({
			"carril": rng.randf_range(-0.42, 0.42),
			"vel": rng.randf_range(0.22, 0.48),
			"fase": rng.randf(),
		})


func _process(delta: float) -> void:
	var activo: bool = Efectos.activados()
	visible = activo
	if not activo:
		return
	_tiempo += delta
	queue_redraw()


## Rectángulo real de la portada 640×360 con STRETCH_KEEP_ASPECT_COVERED para alinear efectos al píxel.
func _rect_portada() -> Rect2:
	var tam: Vector2 = size if size.x > 0.0 and size.y > 0.0 else Vector2(1280.0, 720.0)
	var escala: float = maxf(tam.x / ANCHO_BASE, tam.y / ALTO_BASE)
	var dibujo: Vector2 = Vector2(ANCHO_BASE, ALTO_BASE) * escala
	return Rect2((tam - dibujo) * 0.5, dibujo)


func _punto(rect: Rect2, uv: Vector2) -> Vector2:
	return rect.position + Vector2(uv.x * rect.size.x, uv.y * rect.size.y)


func _draw() -> void:
	if not Efectos.activados():
		return
	var rect: Rect2 = _rect_portada()
	var escala: float = rect.size.x / ANCHO_BASE
	var con_destellos: bool = Efectos.destellos()
	_dibujar_estrellas(rect, escala, con_destellos)
	_dibujar_lluvia(rect, escala)
	_dibujar_torre(rect, escala, con_destellos)
	_dibujar_luces_ciudad(rect, escala)
	_dibujar_rejilla(rect, escala)
	_dibujar_capa_null(rect, escala)


func _dibujar_estrellas(rect: Rect2, escala: float, con_destellos: bool) -> void:
	for estrella: Dictionary in _estrellas:
		var brillo: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(_tiempo * float(estrella["vel"]) + float(estrella["fase"])))
		var pos: Vector2 = _punto(rect, estrella["uv"] as Vector2)
		var tam: float = float(estrella["tam"]) * escala * (0.65 + 0.45 * brillo)
		var col: Color = estrella["color"] as Color
		draw_rect(Rect2(pos - Vector2.ONE * tam * 0.5, Vector2.ONE * tam), Color(col, brillo * 0.9))
		if con_destellos and brillo > 0.85:
			var cruz: Color = Color(col, (brillo - 0.85) * 4.0)
			draw_line(pos - Vector2(tam * 1.4, 0.0), pos + Vector2(tam * 1.4, 0.0), cruz, 1.0)
			draw_line(pos - Vector2(0.0, tam * 1.4), pos + Vector2(0.0, tam * 1.4), cruz, 1.0)


func _dibujar_lluvia(rect: Rect2, escala: float) -> void:
	for gota: Dictionary in _lluvia:
		var prog: float = fmod(float(gota["fase"]) + _tiempo * float(gota["vel"]), 1.0)
		var y_base: float = lerpf(0.01, HORIZONTE_Y - 0.03, prog)
		var x: float = float(gota["x"])
		var largo: int = int(gota["largo"])
		var base_col: Color = gota["color"] as Color
		for paso: int in range(largo):
			var y: float = y_base - float(paso) * 0.012
			if y < 0.01:
				continue
			var alfa: float = (1.0 - float(paso) / float(largo)) * 0.42
			var p: Vector2 = _punto(rect, Vector2(x, y))
			draw_rect(Rect2(p, Vector2(1.5, 2.5) * escala), Color(base_col, alfa))


func _dibujar_torre(rect: Rect2, escala: float, con_destellos: bool) -> void:
	var centro: Vector2 = _punto(rect, TORRE_CENTRO)
	var radios: Array[float] = [44.0, 58.0, 74.0]
	var velocidades: Array[float] = [0.42, -0.28, 0.18]
	var colores: Array[Color] = [Paleta.DATOS, Color("#ff9a3c"), Paleta.JUGADOR]
	for indice: int in range(radios.size()):
		var radio: float = radios[indice] * escala
		var pulso: float = 0.5 + 0.5 * sin(_tiempo * 1.9 + float(indice) * 1.3)
		var alfa: float = (0.35 + 0.4 * pulso) if con_destellos else 0.3
		var ang_base: float = _tiempo * velocidades[indice] + float(indice)
		var col: Color = Color(colores[indice], alfa)
		for seg: int in range(3):
			var inicio: float = ang_base + float(seg) * (TAU / 3.0)
			draw_arc(centro, radio, inicio, inicio + 1.15, 18, col, 1.5 * escala)
	# Pulso de datos subiendo por la columna de la torre OBELISCO.
	var subida: float = fmod(_tiempo * 0.45, 1.0)
	var y_pulso: float = lerpf(HORIZONTE_Y - 0.02, TORRE_PUNTA_Y, subida)
	var p_pulso: Vector2 = _punto(rect, Vector2(0.5, y_pulso))
	draw_circle(p_pulso, 2.5 * escala, Color(Paleta.DATOS, 0.85))
	var punta: Vector2 = _punto(rect, Vector2(0.5, TORRE_PUNTA_Y))
	var faro: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_tiempo * 3.4))
	draw_circle(punta, (4.0 + faro * 4.0) * escala, Color(Paleta.DATOS, 0.22 * faro))
	draw_circle(punta, 2.0 * escala, Color(Color.WHITE, 0.65 * faro))


func _dibujar_luces_ciudad(rect: Rect2, escala: float) -> void:
	for luz: Dictionary in _luces:
		var onda: float = sin(_tiempo * float(luz["vel"]) + float(luz["fase"]))
		if onda < float(luz["umbral"]):
			continue
		var pos: Vector2 = _punto(rect, luz["uv"] as Vector2)
		var alfa: float = clampf((onda - float(luz["umbral"])) * 1.4, 0.15, 0.95)
		draw_rect(Rect2(pos, Vector2(2.0, 2.0) * escala), Color(luz["color"] as Color, alfa))


func _dibujar_rejilla(rect: Rect2, escala: float) -> void:
	var y_hor: float = _punto(rect, Vector2(0.5, HORIZONTE_Y)).y
	var y_fin: float = rect.end.y
	var alto: float = maxf(1.0, y_fin - y_hor)
	var fuga: Vector2 = Vector2(rect.position.x + rect.size.x * 0.5, y_hor)
	# Líneas horizontales viajando desde el horizonte hacia el primer plano en perspectiva.
	for indice: int in range(7):
		var z: float = fmod(float(indice) / 7.0 + _tiempo * 0.18, 1.0)
		var y: float = y_hor + pow(z, 2.35) * alto
		var alfa: float = sin(z * PI) * 0.34
		var col: Color = Color(Paleta.JUGADOR, alfa)
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), col, 1.0 * escala)
	# Paquetes de luz que viajan hacia el punto de fuga por las líneas radiales.
	for paq: Dictionary in _paquetes:
		var z: float = 1.0 - fmod(float(paq["fase"]) + _tiempo * float(paq["vel"]), 1.0)
		var borde_x: float = rect.position.x + rect.size.x * (0.5 + float(paq["carril"]) * 2.2)
		var origen: Vector2 = Vector2(borde_x, y_fin)
		var pos: Vector2 = fuga.lerp(origen, pow(z, 1.6))
		var tam: float = (1.2 + z * 2.2) * escala
		draw_circle(pos, tam, Color(Paleta.JUGADOR, 0.75 * sin(z * PI)))


func _dibujar_capa_null(rect: Rect2, escala: float) -> void:
	var base: Vector2 = _punto(rect, NULL_POS)
	# Halo suave bajo la plataforma de NULL.
	var pulso_plat: float = 0.5 + 0.5 * sin(_tiempo * 2.1)
	draw_rect(Rect2(base + Vector2(-46.0, 10.0) * escala, Vector2(92.0, 2.5) * escala), Color(Paleta.JUGADOR, 0.18 + 0.14 * pulso_plat))
	# Cintas de la capa/bufanda digital de NULL ondeando suavemente.
	for tira: int in range(3):
		var y_off: float = float(tira - 1) * 2.2 * escala
		var pts: PackedVector2Array = PackedVector2Array()
		for paso: int in range(6):
			var t: float = float(paso) / 5.0
			var dx: float = -4.0 * escala - t * 14.0 * escala
			var dy: float = y_off + sin(_tiempo * 4.8 - t * 3.0 + float(tira) * 0.9) * (1.5 + t * 2.8) * escala
			pts.append(base + Vector2(dx, dy))
		draw_polyline(pts, Color(Paleta.JUGADOR, 0.55 - float(tira) * 0.1), 1.6 * escala)
