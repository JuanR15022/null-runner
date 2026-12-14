class_name TilesAmbiente
extends RefCounted

## TileSet de un ambiente ("zona1".."zona3", "hub") desde su atlas del manifiesto (fase 4), con caché.
## Piezas: suelo_0..5 (variantes), pared_<máscara> y hueco_<máscara> (autotile 0..15: arriba=1, derecha=2, abajo=4,
## izquierda=8; bit activo = el vecino también es pared/hueco), peligro_0..3 (tile animado), deco_* (sin colisión, con
## y_sort_origin en su base: OrdenDibujo). Paredes y huecos llevan colisión en la capa de mundo (y oclusor de luz si
## Luces.oclusores). V2-1: cada suelo tiene una alternativa SOLIDA con colisión para las casillas de decoración y muebles:
## la colisión la pone siempre la capa base (una sola fuente de verdad: DatosSala.solida).

static var _cache: Dictionary = {}

## Arriba, derecha, abajo, izquierda → bit de la máscara.
const VECINOS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
## Id de la alternativa con colisión de cada pieza de suelo.
const SOLIDA: int = 1


## {"tile_set": TileSet, "piezas": {nombre: Vector2i}, "decos": [nombres], "suelos": [nombres]} o {} si el atlas no carga.
static func crear(ambiente: StringName) -> Dictionary:
	var clave: String = "%s/%s" % [ambiente, Luces.oclusores]
	if _cache.has(clave):
		return _cache[clave]
	var resultado: Dictionary = _construir(ambiente)
	_cache[clave] = resultado
	return resultado


static func _construir(ambiente: StringName) -> Dictionary:
	var datos: Dictionary = Arte.atlas(ambiente)
	var hoja: Texture2D = Arte.textura(String(datos.get("ruta", "")))
	var piezas: Dictionary = datos.get("piezas", {})
	var celda: int = int(datos.get("celda", DatosSala.TILE))
	if hoja == null or piezas.is_empty() or celda != DatosSala.TILE:
		return {}
	var fuente: TileSetAtlasSource = TileSetAtlasSource.new()
	fuente.texture = hoja
	fuente.texture_region_size = Vector2i(celda, celda)
	var conjunto: TileSet = TileSet.new()
	conjunto.tile_size = Vector2i(celda, celda)
	conjunto.add_physics_layer()
	conjunto.set_physics_layer_collision_layer(0, DatosCombate.MUNDO)
	if Luces.oclusores:
		conjunto.add_occlusion_layer()
	conjunto.add_source(fuente, 0)
	var coordenadas: Dictionary = {}
	var decos: Array[String] = []
	var suelos: Array[String] = []
	var peligro: Dictionary = datos.get("peligro", {}) if datos.get("peligro") is Dictionary else {}
	var animados: Array = peligro.get("frames", [])
	for nombre: String in piezas:
		if nombre in animados and nombre != animados[0]:
			continue
		var rect: Array = piezas[nombre]
		var origen: Vector2i = Vector2i(int(rect[0]) / celda, int(rect[1]) / celda)
		var tamano: Vector2i = Vector2i(maxi(1, int(rect[2]) / celda), maxi(1, int(rect[3]) / celda))
		if fuente.has_tile(origen) or not fuente.has_room_for_tile(origen, tamano, 1, Vector2i.ZERO, 1):
			continue
		fuente.create_tile(origen, tamano)
		coordenadas[nombre] = origen
		var tile: TileData = fuente.get_tile_data(origen, 0)
		if tamano != Vector2i.ONE:
			tile.texture_origin = Vector2i(0, (tamano.y - 1) * celda / 2)
		var r: float = celda * 0.5
		var cuadro: PackedVector2Array = PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)])
		if nombre.begins_with("pared_") or nombre.begins_with("hueco_"):
			tile.add_collision_polygon(0)
			tile.set_collision_polygon_points(0, 0, cuadro)
			if Luces.oclusores and nombre.begins_with("pared_"):
				var oclusor: OccluderPolygon2D = OccluderPolygon2D.new()
				oclusor.polygon = cuadro
				tile.set_occluder(0, oclusor)
			if nombre.begins_with("pared_"):
				tile.modulate = DatosArte.hdr(DatosArte.MODULATE_PARED)
		elif nombre.begins_with("deco_"):
			tile.y_sort_origin = OrdenDibujo.origen_pieza()
			if nombre != DatosArte.PIEZA_MARCA:
				decos.append(nombre)
		elif nombre.begins_with("suelo_"):
			suelos.append(nombre)
			# Suelo oscuro pero visible: un escalón por debajo de las paredes (fase 4B).
			tile.modulate = DatosArte.hdr(DatosArte.MODULATE_SUELO_HUB if ambiente == &"hub" else DatosArte.MODULATE_SUELO)
			fuente.create_alternative_tile(origen, SOLIDA)
			var solida: TileData = fuente.get_tile_data(origen, SOLIDA)
			solida.modulate = tile.modulate
			solida.add_collision_polygon(0)
			solida.set_collision_polygon_points(0, 0, cuadro)
	if not animados.is_empty() and coordenadas.has(animados[0]):
		var primero: Vector2i = coordenadas[animados[0]]
		var cuantos: int = animados.size()
		if fuente.has_room_for_tile(primero, Vector2i.ONE, cuantos, Vector2i.ZERO, cuantos, primero):
			fuente.set_tile_animation_columns(primero, cuantos)
			fuente.set_tile_animation_frames_count(primero, cuantos)
			fuente.set_tile_animation_speed(primero, float(peligro.get("fps", 6)))
	suelos.sort()
	return {"tile_set": conjunto, "piezas": coordenadas, "decos": decos, "suelos": suelos}


## Ambiente del atlas para una zona (1..3) o el hub.
static func de_zona(zona: int, hub: bool) -> StringName:
	return &"hub" if hub else StringName("zona%d" % clampi(zona, 1, 3))


## Máscara de autotile de la casilla: vecinos del mismo grupo (fuera del mapa cuenta como lleno).
static func mascara(datos: DatosSala, celda: Vector2i, grupo: Array[int]) -> int:
	var total: int = 0
	for indice: int in range(VECINOS.size()):
		var vecino: Vector2i = celda + VECINOS[indice]
		if not Rect2i(Vector2i.ZERO, datos.tamano).has_point(vecino) or datos.rejilla[vecino.y * datos.tamano.x + vecino.x] in grupo:
			total |= 1 << indice
	return total


## Nombre de la pieza de la capa base para la casilla (suelo con variante, pared o hueco por máscara, peligro).
static func pieza(datos: DatosSala, celda: Vector2i, azar: RandomNumberGenerator, conjunto: Dictionary) -> String:
	var tipo: int = datos.rejilla[celda.y * datos.tamano.x + celda.x]
	var piezas: Dictionary = conjunto["piezas"]
	match tipo:
		DatosSala.Tile.PARED, DatosSala.Tile.GRIETA:
			return "pared_%d" % mascara(datos, celda, [DatosSala.Tile.PARED, DatosSala.Tile.GRIETA])
		DatosSala.Tile.HUECO:
			return "hueco_%d" % mascara(datos, celda, [DatosSala.Tile.HUECO])
		DatosSala.Tile.PELIGRO:
			if piezas.has("peligro_0"):
				return "peligro_0"
	return suelo(azar, conjunto)


## Alternativa de la pieza base: los objetos altos (decoración, muebles) se pintan con el suelo SOLIDA (con colisión).
static func alternativa(datos: DatosSala, celda: Vector2i) -> int:
	return SOLIDA if datos.rejilla[celda.y * datos.tamano.x + celda.x] in DatosSala.OBJETOS else 0


## Variante de suelo: la 0 la mayoría de las veces y el resto repartido.
static func suelo(azar: RandomNumberGenerator, conjunto: Dictionary) -> String:
	var suelos: Array = conjunto["suelos"]
	if suelos.is_empty():
		return ""
	if azar == null or azar.randf() < 0.6:
		return suelos[0]
	return suelos[azar.randi_range(0, suelos.size() - 1)]
