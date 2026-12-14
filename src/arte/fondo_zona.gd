class_name FondoZona
extends Node2D

## Fondos vivos detrás de las salas (fase 7A2): paralaje sutil fuera de las paredes sin tapar la jugabilidad.
## Zona 1 (Perímetro): tráfico de paquetes de luz. Zona 2 (Bóveda): columnas de recuerdos que suben.
## Zona 3 (Núcleo): pulso expansivo del núcleo. Hub: motas cálidas y ventanal vivo del Mirador con la Malla.

var zona: int = 1
var es_hub: bool = false
var rect_sala: Rect2 = Rect2(0, 0, 640, 400)
var _tiempo: float = 0.0
var _cam_origen: Vector2 = Vector2.ZERO
var _cam_actual: Vector2 = Vector2.ZERO
var _elementos: Array[Dictionary] = []
var _ventanal: VentanalMirador
## Segundos hasta el próximo redibujado con el fondo animado «reducido».
var _espera: float = 0.0


class VentanalMirador extends Node2D:
	var finales: Array = []
	var _tiempo: float = 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		# Z absoluta: como hijo de FondoZona (z -10) quedaba detrás de las paredes y el suelo del Mirador (revisión 7A).
		z_as_relative = false
		z_index = DatosArte.Z_SUELO

	func _process(delta: float) -> void:
		var activo: bool = Efectos.activados()
		visible = activo
		if not activo:
			return
		_tiempo += delta
		queue_redraw()

	func _draw() -> void:
		if not Efectos.activados():
			return
		var col_a: Color = Paleta.JUGADOR
		var col_b: Color = Color("#ffb02e")
		var es_a: bool = "a" in finales
		var es_b: bool = "b" in finales
		var primario: Color = col_a if es_a or not es_b else col_b
		var secundario: Color = col_b if es_b else col_a
		var marco: Rect2 = Rect2(-22.0, -18.0, 44.0, 18.0)
		draw_rect(marco, Color(0.03, 0.05, 0.1, 0.88))
		# Rejilla móvil de la Malla vista por el ventanal del Mirador.
		for indice: int in range(4):
			var z: float = fmod(float(indice) * 0.25 + _tiempo * 0.25, 1.0)
			var y: float = lerpf(marco.position.y + 8.0, marco.end.y - 1.0, z * z)
			draw_line(Vector2(marco.position.x + 1.0, y), Vector2(marco.end.x - 1.0, y), Color(primario, 0.45 * z), 1.0)
		for barra: int in range(-3, 4):
			var x_base: float = float(barra) * 6.0
			draw_line(Vector2(x_base * 0.35, marco.position.y + 8.0), Vector2(x_base, marco.end.y - 1.0), Color(primario, 0.28), 1.0)
		# Silueta de nodos y paquetes de luz cruzando el horizonte.
		for nodo: int in range(-2, 3):
			var pulso: float = 0.5 + 0.5 * sin(_tiempo * 2.4 + float(nodo))
			var x: float = float(nodo) * 8.0
			var alto: float = 3.0 + float(absi(nodo) % 2) * 2.5
			draw_line(Vector2(x, marco.position.y + 8.0), Vector2(x, marco.position.y + 8.0 - alto), Color(secundario, 0.55 + 0.35 * pulso), 1.5)
		var paq_x: float = lerpf(marco.position.x + 2.0, marco.end.x - 2.0, fmod(_tiempo * 0.35, 1.0))
		draw_circle(Vector2(paq_x, marco.position.y + 8.0), 1.4, Color(Color.WHITE, 0.85))
		draw_rect(marco, Color(primario, 0.65), false, 1.0)


static func crear(num_zona: int, hub_activo: bool, datos: DatosSala) -> FondoZona:
	var fondo: FondoZona = FondoZona.new()
	fondo.zona = clampi(num_zona, 1, 3)
	fondo.es_hub = hub_activo
	if datos != null:
		fondo.rect_sala = Rect2(Vector2.ZERO, Vector2(datos.tamano) * DatosSala.TILE)
		fondo._cam_origen = fondo.rect_sala.get_center()
		fondo._cam_actual = fondo._cam_origen
	return fondo


func _ready() -> void:
	z_index = DatosArte.Z_FONDO
	var rng: RandomNumberGenerator = Juego.rng_presentacion(4100 + zona * 131 + (99 if es_hub else 0))
	var area: Rect2 = rect_sala.grow(220.0)
	if es_hub:
		for _i: int in range(36):
			_elementos.append({
				"pos": Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y)),
				"vel": rng.randf_range(4.0, 11.0),
				"fase": rng.randf_range(0.0, TAU),
				"tam": rng.randf_range(1.2, 2.8),
				"paralaje": rng.randf_range(0.12, 0.28),
				"color": Paleta.DATOS if rng.randf() < 0.65 else Color("#ff9a3c"),
			})
		if &"mirador" in DatosHub.abiertas(Guardado.historia, Juego.meta):
			_ventanal = VentanalMirador.new()
			_ventanal.finales = Juego.meta.get("finales", []).duplicate()
			var mirador: Rect2i = DatosHub.ZONAS[&"mirador"]["rect"]
			_ventanal.position = Vector2(mirador.position + Vector2i(8, 0)) * DatosSala.TILE + Vector2(DatosSala.TILE * 0.5, DatosSala.TILE * 1.1)
			add_child(_ventanal)
		return
	match zona:
		1:
			for _i: int in range(26):
				var horizontal: bool = rng.randf() < 0.65
				_elementos.append({
					"pos": Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y)),
					"dir": Vector2(1.0 if rng.randf() < 0.5 else -1.0, 0.0) if horizontal else Vector2(0.0, 1.0 if rng.randf() < 0.5 else -1.0),
					"vel": rng.randf_range(42.0, 110.0),
					"largo": rng.randf_range(14.0, 34.0),
					"paralaje": rng.randf_range(0.16, 0.34),
					"color": Paleta.JUGADOR if rng.randf() < 0.6 else DatosZonas.LUCES[0],
				})
		2:
			for _i: int in range(24):
				_elementos.append({
					"x": rng.randf_range(area.position.x, area.end.x),
					"y": rng.randf_range(area.position.y, area.end.y),
					"ancho": rng.randf_range(6.0, 16.0),
					"alto": rng.randf_range(24.0, 64.0),
					"vel": rng.randf_range(16.0, 36.0),
					"paralaje": rng.randf_range(0.14, 0.30),
					"color": DatosZonas.ACENTOS[1] if rng.randf() < 0.55 else DatosZonas.LUCES[1],
				})
		3:
			for _i: int in range(30):
				_elementos.append({
					"pos": Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y)),
					"vel": rng.randf_range(12.0, 28.0),
					"fase": rng.randf_range(0.0, TAU),
					"tam": rng.randf_range(1.4, 3.0),
					"paralaje": rng.randf_range(0.15, 0.32),
					"color": DatosZonas.ACENTOS[2] if rng.randf() < 0.7 else Paleta.DATOS,
				})


func _process(delta: float) -> void:
	var activo: bool = Efectos.activados()
	visible = activo
	if not activo:
		return
	_tiempo += delta
	if is_inside_tree() and get_viewport() != null:
		var cam: Camera2D = get_viewport().get_camera_2d()
		if cam != null:
			_cam_actual = cam.get_screen_center_position()
	# V2.2: con «fondo animado: reducido» (preset Bajo) se redibuja a DatosGraficos.FONDO_REDUCIDO_HZ.
	if String(Ajustes.valores.get("fondo_animado", "completo")) == "reducido":
		_espera -= delta
		if _espera > 0.0:
			return
		_espera = 1.0 / DatosGraficos.FONDO_REDUCIDO_HZ
	queue_redraw()


func _draw() -> void:
	if not Efectos.activados():
		return
	var area: Rect2 = rect_sala.grow(220.0)
	var desvio_cam: Vector2 = _cam_actual - _cam_origen
	if es_hub:
		for mota: Dictionary in _elementos:
			var p: Vector2 = (mota["pos"] as Vector2) - desvio_cam * float(mota["paralaje"])
			p.y -= fmod(_tiempo * float(mota["vel"]), area.size.y)
			p.x += sin(_tiempo * 1.4 + float(mota["fase"])) * 6.0
			p = _envolver(p, area)
			var pulso: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_tiempo * 2.2 + float(mota["fase"])))
			draw_circle(p, float(mota["tam"]), Color(mota["color"] as Color, 0.36 * pulso))
		return
	match zona:
		1:
			# Líneas tenues de red más allá de los bordes y paquetes de luz circulando.
			var paso: float = 48.0
			var off: Vector2 = -desvio_cam * 0.14
			for ix: int in range(int(area.position.x / paso), int(area.end.x / paso) + 1):
				var x: float = float(ix) * paso + fmod(off.x, paso)
				draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(Paleta.JUGADOR, 0.06), 1.0)
			for iy: int in range(int(area.position.y / paso), int(area.end.y / paso) + 1):
				var y: float = float(iy) * paso + fmod(off.y, paso)
				draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(Paleta.JUGADOR, 0.06), 1.0)
			for paq: Dictionary in _elementos:
				var dir: Vector2 = paq["dir"] as Vector2
				var pos: Vector2 = (paq["pos"] as Vector2) + dir * _tiempo * float(paq["vel"]) - desvio_cam * float(paq["paralaje"])
				pos = _envolver(pos, area)
				var cola: Vector2 = pos - dir * float(paq["largo"])
				var col: Color = paq["color"] as Color
				draw_line(cola, pos, Color(col, 0.28), 1.5)
				draw_circle(pos, 1.8, Color(col, 0.65))
		2:
			for col_rec: Dictionary in _elementos:
				var x: float = float(col_rec["x"]) - desvio_cam.x * float(col_rec["paralaje"])
				var y: float = float(col_rec["y"]) - _tiempo * float(col_rec["vel"]) - desvio_cam.y * float(col_rec["paralaje"])
				var p: Vector2 = _envolver(Vector2(x, y), area)
				var ancho: float = float(col_rec["ancho"])
				var alto: float = float(col_rec["alto"])
				var col: Color = col_rec["color"] as Color
				draw_rect(Rect2(p.x - ancho * 0.5, p.y, ancho, alto), Color(col, 0.12))
				draw_rect(Rect2(p.x - ancho * 0.5, p.y, ancho, 2.0), Color(col, 0.45))
		3:
			var centro: Vector2 = rect_sala.get_center() - desvio_cam * 0.15
			for anillo: int in range(4):
				var prog: float = fmod(_tiempo * 0.16 + float(anillo) * 0.25, 1.0)
				var radio: float = lerpf(80.0, rect_sala.size.length() * 0.72, prog)
				var alfa: float = sin(prog * PI) * 0.24
				draw_arc(centro, radio, 0.0, TAU, 48, Color(DatosZonas.ACENTOS[2], alfa), 2.0)
			for chispa: Dictionary in _elementos:
				var p: Vector2 = (chispa["pos"] as Vector2) - desvio_cam * float(chispa["paralaje"])
				p.y -= _tiempo * float(chispa["vel"])
				p = _envolver(p, area)
				var brillo: float = 0.4 + 0.6 * (0.5 + 0.5 * sin(_tiempo * 3.0 + float(chispa["fase"])))
				draw_circle(p, float(chispa["tam"]), Color(chispa["color"] as Color, 0.4 * brillo))


static func _envolver(p: Vector2, area: Rect2) -> Vector2:
	var x: float = area.position.x + fposmod(p.x - area.position.x, area.size.x)
	var y: float = area.position.y + fposmod(p.y - area.position.y, area.size.y)
	return Vector2(x, y)
