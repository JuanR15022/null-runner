class_name MinimapaSala
extends Control

## V2.2: minimapa de la SALA actual (modo alternativo del minimapa de la HUD con la acción minimapa): contorno de la
## sala, puertas con la forma de su destino, cofres / llaves / objetos a la vista, la sala oculta solo si ya se rompió su
## grieta y la posición del jugador. El suelo y las paredes se pintan una vez en una textura (una casilla = un píxel) y
## se rehacen solo al cambiar de sala o al abrirse la grieta; cada fotograma solo se dibujan las marcas.

var sala: Sala
var _textura: ImageTexture
var _clave: String = ""
var _tiempo: float = 0.0
static var _fondo: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if Efectos.activados():
		_tiempo += delta
	queue_redraw()


## ¿Se rompió ya la grieta de la sala (sala oculta descubierta)?
static func oculta_descubierta(una_sala: Sala) -> bool:
	if not is_instance_valid(una_sala) or una_sala.datos == null or not una_sala.datos.tiene_oculta():
		return false
	for objeto: Interactuable in una_sala.interactuables:
		if is_instance_valid(objeto) and objeto.tipo == &"grieta" and objeto.roto_ya():
			return true
	return false


## ¿Se dibuja la casilla como suelo? La sala oculta no se ve hasta descubrirla.
static func casilla_visible(datos: DatosSala, celda: Vector2i, descubierta: bool) -> bool:
	if datos.tiene_oculta() and not descubierta and (datos.oculta.has_point(celda) or celda == datos.grieta):
		return false
	return datos.transitable(celda.y * datos.tamano.x + celda.x)


func _preparar() -> void:
	var descubierta: bool = oculta_descubierta(sala)
	var clave: String = "%d:%s" % [sala.get_instance_id(), descubierta]
	if clave == _clave and _textura != null:
		return
	_clave = clave
	var datos: DatosSala = sala.datos
	var imagen: Image = Image.create(datos.tamano.x, datos.tamano.y, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0, 0, 0, 0))
	for y: int in range(datos.tamano.y):
		for x: int in range(datos.tamano.x):
			var celda: Vector2i = Vector2i(x, y)
			if casilla_visible(datos, celda, descubierta):
				var color: Color = DatosMapa.SALA_SUELO
				if descubierta and datos.oculta.has_point(celda):
					color = DatosMapa.SALA_SUELO.lerp(DatosMapa.SALA_OCULTA, 0.45)
				elif datos.tile_en(celda) == DatosSala.Tile.PELIGRO:
					color = DatosMapa.SALA_SUELO.lerp(Paleta.ENEMIGO, 0.4)
				imagen.set_pixel(x, y, color)
				continue
			# Pared del contorno: sólida y junto a una casilla visible.
			for paso: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var vecino: Vector2i = celda + paso
				if Rect2i(Vector2i.ZERO, datos.tamano).has_point(vecino) and casilla_visible(datos, vecino, descubierta):
					imagen.set_pixel(x, y, DatosMapa.SALA_PARED)
					break
	_textura = ImageTexture.create_from_image(imagen)


## Rectángulo (en el control) donde se dibuja la sala, con su proporción.
func area() -> Rect2:
	if not is_instance_valid(sala) or sala.datos == null:
		return Rect2(Vector2.ZERO, size)
	var hueco: Vector2 = size - Vector2.ONE * 12.0
	var tam: Vector2 = Vector2(sala.datos.tamano)
	var escala: float = minf(hueco.x / tam.x, hueco.y / tam.y)
	var medida: Vector2 = tam * escala
	return Rect2((size - medida) * 0.5, medida)


## Punto del control para una posición local de la sala (px del mundo).
func a_pantalla(local: Vector2) -> Vector2:
	var rect: Rect2 = area()
	return rect.position + local / float(DatosSala.TILE) * (rect.size.x / float(sala.datos.tamano.x))


func _draw() -> void:
	if _fondo == null:
		_fondo = StyleBoxFlat.new()
		_fondo.bg_color = Color(Paleta.FONDO, 0.82)
		_fondo.border_color = Color(Paleta.BORDE.lightened(0.2), 0.9)
		_fondo.set_border_width_all(1)
		_fondo.set_corner_radius_all(4)
	draw_style_box(_fondo, Rect2(Vector2.ZERO, size))
	if not is_instance_valid(sala) or sala.datos == null:
		return
	_preparar()
	var rect: Rect2 = area()
	var casilla: float = rect.size.x / float(sala.datos.tamano.x)
	draw_texture_rect(_textura, rect, false)
	var descubierta: bool = oculta_descubierta(sala)
	var lado: float = maxf(8.0, casilla * 2.2)
	for indice: int in range(sala.datos.puertas.size()):
		var tipo: StringName = sala.tipos_destino[indice] if indice < sala.tipos_destino.size() else &"desconocido"
		var centro_puerta: Vector2 = a_pantalla(sala.datos.centro(sala.datos.puertas[indice]))
		VistaMapa.dibujar_nodo(self, tipo, centro_puerta, lado * 1.3, DatosMapa.COLORES.get(tipo, Paleta.TINTA), Color(Paleta.FONDO, 0.9), false)
	for objeto: Interactuable in sala.interactuables:
		if not is_instance_valid(objeto) or objeto.usado or objeto.tipo in [&"grieta", &"baldosa"] or (objeto.oculto and not descubierta):
			continue
		var punto: Vector2 = a_pantalla(sala.to_local(objeto.global_position))
		if objeto.tipo in [&"cofre", &"boveda", &"arma"]:
			VistaMapa.dibujar_marca(self, &"m_cofre", punto, lado)
		elif objeto.tipo == &"llave":
			VistaMapa.dibujar_marca(self, &"m_llave", punto, lado)
		else:
			draw_circle(punto, maxf(2.0, casilla * 0.8), Paleta.TINTA)
	if descubierta:
		VistaMapa.dibujar_marca(self, &"m_secreto", a_pantalla(sala.datos.centro(sala.datos.secreto())), lado)
	if is_instance_valid(sala.jugador):
		var jugador: Vector2 = a_pantalla(sala.to_local(sala.jugador.global_position))
		var latido: float = (0.5 + 0.5 * sin(_tiempo * 6.0)) if Efectos.activados() else 0.0
		draw_circle(jugador, maxf(3.0, casilla * 1.1) + latido * 1.5, Color(Paleta.JUGADOR, 0.35))
		draw_circle(jugador, maxf(2.5, casilla * 0.8), Paleta.JUGADOR)
