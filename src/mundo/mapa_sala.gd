class_name MapaSala
extends TileMapLayer

## Suelo, paredes, huecos y peligros de la sala (física de mundo). Con el arte (fase 4) usa el TileSet del ambiente
## (TilesAmbiente): autotile de paredes, variantes de suelo al azar con un azar derivado de rng_mundo, peligros animados
## y una capa de decoración encima. Si el atlas no carga, vuelve a las baldosas de color dibujadas por código.
## V2-1: la colisión de TODAS las casillas sólidas (paredes, huecos, decoración, muebles) la pone esta capa (DatosSala.solida);
## la capa Decoracion solo dibuja (ordenada por Y por la base de cada pieza) y la capa Marcas dibuja lo plano (Z_SUELO).

static var _tiles: Dictionary[int, TileSet] = {}

var datos: DatosSala
var ambiente: StringName = &""
## TileSet del atlas en uso ({} si se usa el marcador).
var conjunto: Dictionary = {}
var decoracion: TileMapLayer
## Marcas planas del suelo (Tile.MARCA): hija de esta capa, encima de los tiles y debajo de todo lo demás.
var marcas: TileMapLayer
## Centros (locales) de la decoración que da luz.
var luminosas: Array[Vector2] = []
var _azar: RandomNumberGenerator

func construir(nuevos: DatosSala, zona: int = 1, hub: bool = false, azar: RandomNumberGenerator = null) -> void:
	datos = nuevos
	ambiente = TilesAmbiente.de_zona(zona, hub)
	_azar = azar if azar != null else Juego.rng_mundo(zona, 0)
	conjunto = TilesAmbiente.crear(ambiente)
	if conjunto.is_empty():
		_construir_marcador(zona)
		return
	tile_set = conjunto["tile_set"]
	decoracion = TileMapLayer.new()
	decoracion.name = &"Decoracion"
	decoracion.tile_set = tile_set
	decoracion.collision_enabled = false
	# Fase 4B: la decoración se ordena por Y con los personajes (lo de abajo tapa a lo de arriba) si la sala ordena por Y.
	var padre: Node2D = get_parent() as Node2D
	if padre != null and padre.y_sort_enabled:
		OrdenDibujo.preparar(decoracion)
		padre.add_child(decoracion)
	else:
		add_child(decoracion)
	marcas = TileMapLayer.new()
	marcas.name = &"Marcas"
	marcas.tile_set = tile_set
	marcas.collision_enabled = false
	marcas.z_index = DatosArte.Z_SUELO
	add_child(marcas)
	var decos: Array = conjunto["decos"]
	var piezas: Dictionary = conjunto["piezas"]
	for y: int in range(datos.tamano.y):
		for x: int in range(datos.tamano.x):
			var celda: Vector2i = Vector2i(x, y)
			_pintar(celda)
			if datos.rejilla[y * datos.tamano.x + x] == DatosSala.Tile.MARCA and piezas.has(DatosArte.PIEZA_MARCA):
				marcas.set_cell(celda, 0, piezas[DatosArte.PIEZA_MARCA])
			if datos.rejilla[y * datos.tamano.x + x] == DatosSala.Tile.DECORACION and not decos.is_empty():
				var nombre: String = decos[_azar.randi_range(0, decos.size() - 1)]
				decoracion.set_cell(celda, 0, conjunto["piezas"][nombre])
				if nombre in DatosArte.DECORACION_LUMINOSA:
					luminosas.append(datos.centro(celda))
	update_internals()


func _pintar(celda: Vector2i) -> void:
	var nombre: String = TilesAmbiente.pieza(datos, celda, _azar, conjunto)
	var piezas: Dictionary = conjunto["piezas"]
	if piezas.has(nombre):
		set_cell(celda, 0, piezas[nombre], TilesAmbiente.alternativa(datos, celda))


func _construir_marcador(zona: int) -> void:
	if not _tiles.has(zona):
		_tiles[zona] = _crear_tiles(zona)
	tile_set = _tiles[zona]
	for y: int in range(datos.tamano.y):
		for x: int in range(datos.tamano.x):
			set_cell(Vector2i(x, y), 0, Vector2i(datos.rejilla[y * datos.tamano.x + x], 0))
	update_internals()

## Abre una casilla (la grieta rota): pasa a suelo, deja de chocar y las paredes vecinas recalculan su pieza.
func abrir(celda: Vector2i) -> void:
	if conjunto.is_empty():
		set_cell(celda, 0, Vector2i(DatosSala.Tile.SUELO, 0))
	else:
		_pintar(celda)
		for paso: Vector2i in TilesAmbiente.VECINOS:
			if Rect2i(Vector2i.ZERO, datos.tamano).has_point(celda + paso):
				_pintar(celda + paso)
	update_internals()

static func _crear_tiles(zona: int) -> TileSet:
	var lado: int = DatosSala.TILE
	var acento: Color = DatosZonas.ACENTOS[zona - 1]
	var colores: Array[Color] = [Paleta.SUELO.lerp(acento, 0.07), Paleta.PARED.lerp(acento, 0.25), Paleta.FONDO, Color.DIM_GRAY, Paleta.SUELO,
		Paleta.PARED.lerp(acento, 0.22), Paleta.SUELO.lerp(acento, 0.15), Paleta.SUELO]
	var imagen: Image = Image.create_empty(lado * colores.size(), lado, false, Image.FORMAT_RGBA8)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	for indice: int in range(colores.size()):
		var x: int = indice * lado
		imagen.fill_rect(Rect2i(x, 0, lado, lado), colores[indice].lightened(0.12))
		imagen.fill_rect(Rect2i(x + 1, 1, lado - 1, lado - 1), colores[indice])
		if indice == DatosSala.Tile.PELIGRO:
			for paso: int in range(2, lado - 2):
				imagen.set_pixel(x + paso, paso, Paleta.ENEMIGO)
		if indice in [DatosSala.Tile.DECORACION, DatosSala.Tile.MUEBLE, DatosSala.Tile.MARCA]:
			imagen.fill_rect(Rect2i(x + 3, 5, 7, 2), acento.darkened(0.45))
	atlas.texture = ImageTexture.create_from_image(imagen)
	atlas.texture_region_size = Vector2i(lado, lado)
	var marcador: TileSet = TileSet.new()
	marcador.tile_size = atlas.texture_region_size
	marcador.add_physics_layer()
	marcador.set_physics_layer_collision_layer(0, DatosCombate.MUNDO)
	marcador.add_source(atlas, 0)
	for indice: int in range(colores.size()):
		var coordenada: Vector2i = Vector2i(indice, 0)
		atlas.create_tile(coordenada)
		if indice in DatosSala.SOLIDOS:
			var tile: TileData = atlas.get_tile_data(coordenada, 0)
			tile.add_collision_polygon(0)
			var r: float = lado * 0.5
			tile.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-r,-r), Vector2(r,-r), Vector2(r,r), Vector2(-r,r)]))
	return marcador
