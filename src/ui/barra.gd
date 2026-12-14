class_name BarraArte
extends Control

## Barra con marco y relleno del manifiesto de UI (vida, escudo, XP, jefe), escalada ×DatosArte.UI_ESCALA.
## Fase 7A2: soporta rastro de daño ("sangrado"), sacudida al recibir golpe, latido de vida baja,
## chispa al llenarse y grietas de fase en la barra de jefe. Todo se apaga con `Efectos.activados()`.

var max_value: float = 100.0
var value: float = 100.0
var color: Color = Paleta.JUGADOR
var mostrar_rastro: bool = false
var color_rastro: Color = Color("#ff5c77")
var pulso_latido: float = 0.0
var chispa_punta: float = 0.0
var grietas: int = 0

var _marco: Texture2D
var _relleno: Texture2D
var _interior: Rect2 = Rect2()
var _rastro: float = -1.0
var _espera_rastro: float = 0.0
var _sacudida: float = 0.0
var _desvio: Vector2 = Vector2.ZERO
var _tiempo: float = 0.0
var _destello: float = 0.0
var _destello_grieta: float = 0.0


## `marco` y `relleno` son ids de la UI ("barra_vida_marco", "barra_vida_relleno").
static func crear(marco: StringName, relleno: StringName, tamano: Vector2, tinte: Color) -> BarraArte:
	var barra: BarraArte = BarraArte.new()
	barra.custom_minimum_size = tamano
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.color = tinte
	barra._marco = Arte.ui(marco)
	barra._relleno = Arte.ui(relleno)
	var datos: Dictionary = Arte.info_ui(marco)
	var interior: Array = datos.get("interior", [])
	if interior.size() == 4 and barra._marco != null:
		barra._interior = Rect2(float(interior[0]), float(interior[1]), float(interior[2]), float(interior[3]))
	return barra


func con_arte() -> bool:
	return _marco != null and _relleno != null and _interior.size != Vector2.ZERO


func sacudir_barra(fuerza: float = 5.0) -> void:
	if Efectos.activados():
		_sacudida = maxf(_sacudida, fuerza)


func destello_llenado() -> void:
	if Efectos.activados():
		chispa_punta = 1.0
		_destello = 0.85


func agrietar(cantidad: int) -> void:
	grietas = maxi(grietas, cantidad)
	if Efectos.activados():
		_destello_grieta = 1.0
		sacudir_barra(7.0)


func _process(delta: float) -> void:
	if _rastro < 0.0:
		_rastro = value
	if not Efectos.activados():
		_rastro = value
		_espera_rastro = 0.0
		_sacudida = 0.0
		_desvio = Vector2.ZERO
		chispa_punta = 0.0
		_destello = 0.0
		_destello_grieta = 0.0
		queue_redraw()
		return
	_tiempo += delta
	if value > _rastro:
		_rastro = value
		_espera_rastro = 0.0
	elif value < _rastro:
		if _espera_rastro <= 0.0 and not mostrar_rastro:
			_rastro = value
		elif _espera_rastro > 0.0:
			_espera_rastro -= delta
		else:
			_rastro = maxf(value, _rastro - maxf(max_value, 1.0) * DatosArte.BARRA_RASTRO_VEL * delta)
	if _sacudida > 0.01:
		_desvio = Vector2(sin(_tiempo * 78.0), cos(_tiempo * 63.0)) * _sacudida
		_sacudida = maxf(0.0, _sacudida - delta * 26.0)
	else:
		_sacudida = 0.0
		_desvio = Vector2.ZERO
	chispa_punta = maxf(0.0, chispa_punta - delta * 2.6)
	_destello = maxf(0.0, _destello - delta * 3.0)
	_destello_grieta = maxf(0.0, _destello_grieta - delta * 2.2)
	queue_redraw()


func registrar_golpe_rastro() -> void:
	if _rastro < 0.0:
		_rastro = value
	_espera_rastro = DatosArte.BARRA_RASTRO_ESPERA


func _draw() -> void:
	var fraccion: float = clampf(value / maxf(max_value, 0.001), 0.0, 1.0)
	var fraccion_rastro: float = clampf((_rastro if _rastro >= 0.0 else value) / maxf(max_value, 0.001), fraccion, 1.0)
	var caja_dibujo: Rect2 = Rect2(_desvio, size)
	var dentro: Rect2 = caja_dibujo
	if not con_arte():
		draw_rect(caja_dibujo, Paleta.PARED)
		if mostrar_rastro and fraccion_rastro > fraccion and Efectos.activados():
			draw_rect(Rect2(_desvio + Vector2(size.x * fraccion, 0.0), Vector2(size.x * (fraccion_rastro - fraccion), size.y)), color_rastro)
		var col_fill: Color = color.lerp(Color.WHITE, _destello * 0.65)
		draw_rect(Rect2(_desvio, Vector2(size.x * fraccion, size.y)), col_fill)
	else:
		# El marco se estira entero (los tamaños de la HUD son múltiplos del original) y el relleno ocupa su interior.
		var escala: Vector2 = size / Vector2(_marco.get_size())
		dentro = Rect2(_desvio + _interior.position * escala, _interior.size * escala)
		draw_texture_rect(_marco, caja_dibujo, false)
		if mostrar_rastro and fraccion_rastro > fraccion and Efectos.activados():
			var x_rastro: float = dentro.position.x + dentro.size.x * fraccion
			var w_rastro: float = dentro.size.x * (fraccion_rastro - fraccion)
			draw_rect(Rect2(Vector2(x_rastro, dentro.position.y), Vector2(w_rastro, dentro.size.y)), color_rastro)
		var rect_fill: Rect2 = Rect2(dentro.position, Vector2(dentro.size.x * fraccion, dentro.size.y))
		draw_texture_rect(_relleno, rect_fill, false, Color.WHITE.lerp(Color(1.6, 1.6, 1.6, 1.0), _destello))
	if Efectos.activados():
		if pulso_latido > 0.0:
			var latido: float = 0.5 + 0.5 * sin(_tiempo * 8.5)
			draw_rect(caja_dibujo, Color(Paleta.ENEMIGO, 0.35 + 0.45 * latido), false, 2.0)
		if chispa_punta > 0.01 and fraccion > 0.0:
			var punta: Vector2 = Vector2(dentro.position.x + dentro.size.x * fraccion, dentro.get_center().y)
			var radio_c: float = 4.0 + chispa_punta * 5.0
			draw_circle(punta, radio_c, Color(color, 0.55 * chispa_punta))
			draw_circle(punta, radio_c * 0.45, Color(Color.WHITE, 0.95 * chispa_punta))
		if grietas > 0:
			_dibujar_grietas(dentro)


func _dibujar_grietas(dentro: Rect2) -> void:
	var marcas: Array[float] = []
	for umbral: float in DatosJefes.UMBRALES:
		marcas.append(umbral)
	marcas.sort()
	marcas.reverse()
	var cuantas: int = mini(grietas, marcas.size())
	var col_grieta: Color = Paleta.FONDO.lerp(Color.WHITE, _destello_grieta)
	for indice: int in range(cuantas):
		var gx: float = dentro.position.x + dentro.size.x * marcas[indice]
		var top_y: float = dentro.position.y - 2.0
		var bot_y: float = dentro.end.y + 2.0
		var mid_y: float = (top_y + bot_y) * 0.5
		var pts: PackedVector2Array = PackedVector2Array([
			Vector2(gx - 2.0, top_y),
			Vector2(gx + 3.0, lerpf(top_y, mid_y, 0.6)),
			Vector2(gx - 3.0, lerpf(mid_y, bot_y, 0.4)),
			Vector2(gx + 2.0, bot_y),
		])
		draw_polyline(pts, col_grieta, 2.0)
		if _destello_grieta > 0.05:
			draw_circle(Vector2(gx, mid_y), 8.0 * _destello_grieta, Color(Paleta.ENEMIGO, 0.55 * _destello_grieta))
