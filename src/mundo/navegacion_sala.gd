class_name NavegacionSala
extends RefCounted

var _siguientes: Dictionary[Vector2i, Dictionary] = {}
var _datos: DatosSala
var origen_mundo: Vector2
var _rejilla: AStarGrid2D = AStarGrid2D.new()


func configurar(datos: DatosSala, origen: Vector2 = Vector2.ZERO) -> void:
	_datos = datos
	_siguientes.clear()
	origen_mundo = origen
	_rejilla.region = Rect2i(Vector2i.ONE, datos.tamano - Vector2i(2, 2))
	_rejilla.cell_size = Vector2.ONE * DatosSala.TILE
	_rejilla.offset = _rejilla.cell_size * 0.5
	_rejilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_rejilla.update()
	for y: int in range(1, datos.tamano.y - 1):
		for x: int in range(1, datos.tamano.x - 1):
			_rejilla.set_point_solid(Vector2i(x, y), not datos.transitable(y * datos.tamano.x + x))
			if datos.rejilla[y * datos.tamano.x + x] == DatosSala.Tile.PELIGRO:
				_rejilla.set_point_weight_scale(Vector2i(x, y), DatosZonas.PESO_PELIGRO)

## Una casilla que pasa a ser transitable (grieta rota): se descartan los caminos guardados.
func abrir(punto: Vector2i) -> void:
	if _rejilla.region.has_point(punto):
		_rejilla.set_point_solid(punto, false)
	_siguientes.clear()

func celda(pos: Vector2) -> Vector2i:
	return Vector2i(((pos - origen_mundo) / DatosSala.TILE).floor())

func centro_libre(pos: Vector2) -> Vector2:
	var punto: Vector2i = celda(pos)
	if _rejilla.region.has_point(punto) and not _rejilla.is_point_solid(punto):
		return origen_mundo + _datos.centro(punto)
	return Vector2.INF

## Hay visión con el margen del cuerpo y el segmento no cruza baldosas de peligro.
func recta_libre(actor: Node2D, desde: Vector2, hasta: Vector2) -> bool:
	var margen: Vector2 = desde.direction_to(hasta).orthogonal() * DatosEnemigos.RADIO
	if not AreaDano.visible_entre(actor, desde + margen, hasta + margen) or not AreaDano.visible_entre(actor, desde - margen, hasta - margen):
		return false
	var pasos: int = ceili(desde.distance_to(hasta) / (DatosSala.TILE * 0.5))
	for i: int in range(pasos + 1):
		var punto: Vector2i = celda(desde.lerp(hasta, float(i) / maxi(pasos, 1)))
		if _datos.tamano.x > punto.x and _datos.tamano.y > punto.y and punto.x >= 0 and punto.y >= 0 and _datos.rejilla[punto.y * _datos.tamano.x + punto.x] == DatosSala.Tile.PELIGRO:
			return false
	return true

func rumbo(actor: Node2D, destino: Vector2) -> Vector2:
	var desde: Vector2 = actor.global_position
	var origen: Vector2i = celda(desde)
	var llegada: Vector2i = celda(destino)
	if origen == llegada or not _rejilla.region.has_point(origen) or not _rejilla.region.has_point(llegada):
		return desde.direction_to(destino)
	if recta_libre(actor, desde, destino):
		return desde.direction_to(destino)
	if not _siguientes.has(llegada):
		# Conserva los caminos de varios actores hacia un objetivo común.
		if _siguientes.size() >= DatosZonas.CACHE_DESTINOS:
			_siguientes.erase(_siguientes.keys()[0])
		_siguientes[llegada] = {}
	var pasos: Dictionary = _siguientes[llegada]
	if not pasos.has(origen):
		var ruta: Array[Vector2i] = _rejilla.get_id_path(origen, llegada)
		for i: int in range(ruta.size() - 1):
			pasos[ruta[i]] = ruta[i + 1]
	if not pasos.has(origen):
		return desde.direction_to(destino)
	var siguiente: Vector2i = pasos[origen]
	var meta: Vector2 = origen_mundo + _datos.centro(siguiente)
	# Antes de doblar, centra el cuerpo para que su radio libre la esquina.
	var centro: Vector2 = origen_mundo + _datos.centro(origen)
	var margen: Vector2 = desde.direction_to(meta).orthogonal() * DatosEnemigos.RADIO
	if not AreaDano.visible_entre(actor, desde + margen, meta + margen) or not AreaDano.visible_entre(actor, desde - margen, meta - margen):
		meta = centro
	return desde.direction_to(meta)
