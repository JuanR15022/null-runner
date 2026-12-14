class_name RotulosMundo
extends RefCounted

## V2.4: regla única para cualquier rótulo dibujado en el mundo (`Label`).
## - Siempre por encima de decoraciones, entidades y partículas (`DatosArte.Z_ROTULOS`, `z_as_relative = false`).
## - Fondo legible (`StyleBoxFlat`) y contorno oscuro para separarse de cualquier baldosa o luz.
## - Recolocación automática evitando obstáculos de la sala (`Puerta`, `Decoracion`, `Mueble`, `Interactuable`,
##   arcos y otros rótulos) sin salirse de los límites de la sala.

static var _estilo_base: StyleBoxFlat


## Da capa, contorno y fondo oscuro al rótulo. `con_fondo = false` solo deja capa y contorno.
static func preparar(rotulo: Label, borde: Color = Color(Paleta.BORDE, DatosArte.ROTULO_BORDE_ALFA), con_fondo: bool = true) -> void:
	if not is_instance_valid(rotulo):
		return
	rotulo.z_as_relative = false
	rotulo.z_index = DatosArte.Z_ROTULOS
	rotulo.add_theme_color_override(&"font_outline_color", Paleta.FONDO)
	rotulo.add_theme_constant_override(&"outline_size", DatosArte.ROTULO_CONTORNO)
	if not con_fondo:
		rotulo.remove_theme_stylebox_override(&"normal")
		return
	var estilo: StyleBoxFlat
	if borde == Color(Paleta.BORDE, DatosArte.ROTULO_BORDE_ALFA):
		if _estilo_base == null:
			_estilo_base = _crear_estilo(borde)
		estilo = _estilo_base
	else:
		estilo = _crear_estilo(borde)
	rotulo.add_theme_stylebox_override(&"normal", estilo)


static func _crear_estilo(borde: Color) -> StyleBoxFlat:
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(Paleta.FONDO, DatosArte.ROTULO_FONDO_ALFA)
	estilo.border_color = borde
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = DatosArte.ROTULO_MARGEN.x
	estilo.content_margin_right = DatosArte.ROTULO_MARGEN.x
	estilo.content_margin_top = DatosArte.ROTULO_MARGEN.y
	estilo.content_margin_bottom = DatosArte.ROTULO_MARGEN.y
	return estilo


## Rectángulo en coordenadas globales del rótulo respetando escala y tamaño mínimo del texto.
static func caja_de(rotulo: Label) -> Rect2:
	if not is_instance_valid(rotulo):
		return Rect2()
	rotulo.reset_size()
	return Rect2(rotulo.global_position, rotulo.get_combined_minimum_size() * rotulo.scale)


## Límites transitables interiores en píxeles locales de la sala (fuera de las paredes exteriores).
static func limites_interiores(datos: DatosSala) -> Rect2:
	if datos == null:
		return Rect2()
	var t: float = float(DatosSala.TILE)
	return Rect2(t, t, float(maxi(1, datos.tamano.x - 2)) * t, float(maxi(1, datos.tamano.y - 2)) * t)


## Coloca `rotulo` lo más cerca posible de su esquina preferida `preferida` (en coordenadas globales)
## sin cruzar ningún rectángulo de `obstaculos` ni salirse de `limites` (si `limites.size != Vector2.ZERO`).
## Añade la caja elegida (con `margen`) a `obstaculos` para que los rótulos siguientes también la respeten.
static func colocar_libre(rotulo: Label, preferida: Vector2, obstaculos: Array[Rect2], limites: Rect2 = Rect2(), preferir_arriba: bool = true, margen: float = 2.0) -> Rect2:
	if not is_instance_valid(rotulo):
		return Rect2()
	rotulo.global_position = preferida
	var tam: Vector2 = caja_de(rotulo).size
	if tam == Vector2.ZERO:
		return Rect2(preferida, Vector2.ZERO)
	var vertical_1: float = -1.0 if preferir_arriba else 1.0
	var vertical_2: float = -vertical_1
	var origen: Vector2 = _encajar(preferida, tam, limites)
	var paso_y: float = maxf(6.0, tam.y + 3.0)
	var paso_x: float = maxf(8.0, tam.x * 0.45)
	var candidatos: Array[Vector2] = [origen]
	for nivel: int in range(1, DatosArte.ROTULO_PASOS_BUSQUEDA + 1):
		var dy: float = float(nivel) * paso_y * 0.5
		var dx: float = float(nivel) * paso_x * 0.5
		candidatos.append(_encajar(preferida + Vector2(0.0, vertical_1 * dy), tam, limites))
		candidatos.append(_encajar(preferida + Vector2(0.0, vertical_2 * dy), tam, limites))
		candidatos.append(_encajar(preferida + Vector2(-dx, 0.0), tam, limites))
		candidatos.append(_encajar(preferida + Vector2(dx, 0.0), tam, limites))
		candidatos.append(_encajar(preferida + Vector2(-dx, vertical_1 * dy), tam, limites))
		candidatos.append(_encajar(preferida + Vector2(dx, vertical_1 * dy), tam, limites))
		candidatos.append(_encajar(preferida + Vector2(-dx, vertical_2 * dy), tam, limites))
		candidatos.append(_encajar(preferida + Vector2(dx, vertical_2 * dy), tam, limites))
	var elegido: Vector2 = origen
	for pos: Vector2 in candidatos:
		var caja: Rect2 = Rect2(pos, tam).grow(margen)
		var libre: bool = true
		for obs: Rect2 in obstaculos:
			if obs.intersects(caja):
				libre = false
				break
		if libre:
			elegido = pos
			break
	rotulo.global_position = elegido
	var final: Rect2 = Rect2(elegido, tam)
	obstaculos.append(final.grow(margen))
	return final


static func _encajar(pos: Vector2, tam: Vector2, limites: Rect2) -> Vector2:
	if limites.size == Vector2.ZERO:
		return pos
	var max_x: float = maxf(limites.position.x, limites.end.x - tam.x)
	var max_y: float = maxf(limites.position.y, limites.end.y - tam.y)
	return Vector2(clampf(pos.x, limites.position.x, max_x), clampf(pos.y, limites.position.y, max_y))


## Cajas (globales) de todos los obstáculos visuales de `sala` (decoración, muebles, puertas, interactuables y adornos),
## excluyendo opcionalmente nodos propios.
static func obstaculos_sala(sala: Sala, excluir: Array[Node] = []) -> Array[Rect2]:
	var cajas: Array[Rect2] = []
	if sala == null or sala.datos == null:
		return cajas
	var origen: Vector2 = sala.global_position
	var t: float = float(DatosSala.TILE)
	for y: int in range(sala.datos.tamano.y):
		for x: int in range(sala.datos.tamano.x):
			var tile: int = sala.datos.rejilla[y * sala.datos.tamano.x + x]
			if tile in DatosSala.OBJETOS:
				# La decoración alta sobresale media casilla hacia arriba sobre su base.
				cajas.append(Rect2(origen + Vector2(float(x) * t, float(y) * t - t * 0.5), Vector2(t, t * 1.5)))
	for puerta: Puerta in sala.puertas:
		if not is_instance_valid(puerta) or puerta in excluir:
			continue
		if is_instance_valid(puerta.figura):
			cajas.append(puerta.figura.caja())
		else:
			cajas.append(Rect2(puerta.global_position - Vector2(t, t * 1.5), Vector2(t * 2.0, t * 2.0)))
	for obj: Interactuable in sala.interactuables:
		if not is_instance_valid(obj) or obj in excluir or obj.oculto:
			continue
		if is_instance_valid(obj.figura):
			cajas.append(obj.figura.caja())
		else:
			cajas.append(Rect2(obj.global_position - Vector2(t * 0.5, t), Vector2(t, t * 1.5)))
	for adorno: Node2D in sala.adornos:
		if not is_instance_valid(adorno) or adorno in excluir:
			continue
		cajas.append(Rect2(adorno.global_position - Vector2(t, t), Vector2(t * 2.0, t * 1.5)))
	return cajas
