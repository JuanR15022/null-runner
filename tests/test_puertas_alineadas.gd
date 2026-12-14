extends RefCounted

## V2.1: puertas, portal y arcos del hub encajan en su hueco. Antes el arco de cada zona se colocaba sobre la arista entre
## dos casillas (una casilla a la izquierda del pasillo de 2 de ancho) y el óvalo del portal quedaba 7 px por encima de
## su casilla. Se comprueba el rectángulo dibujado contra el hueco en las 4 orientaciones y en el hub y las 3 zonas.

const TOLERANCIA: float = 0.51
const TILE: float = float(DatosSala.TILE)
const LADOS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## Filas del óvalo del portal dentro de su fotograma de 32 x 32 (el resto son chispas).
const PORTAL_FILAS: Vector2 = Vector2(11.0, 28.0)


## Sala de 20 x 14 con un hueco de 2 casillas abierto en cada muro de la habitación (rect) hacia el exterior.
static func _sala_con_huecos() -> DatosSala:
	var datos: DatosSala = DatosSala.new(Vector2i(20, 20))
	datos.pintar(Rect2i(Vector2i.ZERO, datos.tamano), DatosSala.Tile.PARED)
	datos.pintar(Rect2i(5, 5, 10, 10), DatosSala.Tile.SUELO)
	datos.pintar(Rect2i(9, 0, 2, 5), DatosSala.Tile.SUELO)
	datos.pintar(Rect2i(9, 15, 2, 5), DatosSala.Tile.SUELO)
	datos.pintar(Rect2i(0, 9, 5, 2), DatosSala.Tile.SUELO)
	datos.pintar(Rect2i(15, 9, 5, 2), DatosSala.Tile.SUELO)
	return datos


## Hueco de 2 x 2 casillas (muro y primera fila de suelo) de la habitación (5,5,10,10) en cada lado, en píxeles.
static func _hueco(lado: Vector2i) -> Rect2:
	if lado == Vector2i.UP:
		return _px(9, 4)
	if lado == Vector2i.DOWN:
		return _px(9, 14)
	if lado == Vector2i.LEFT:
		return _px(4, 9)
	return _px(14, 9)


## Rectángulo de 2 x 2 casillas con la esquina en la casilla (x, y), en píxeles.
static func _px(x: int, y: int) -> Rect2:
	return Rect2(float(x) * TILE, float(y) * TILE, TILE * 2.0, TILE * 2.0)


static func _cerca(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) <= TOLERANCIA and a.size.distance_to(b.size) <= TOLERANCIA


func test_arco_encaja_en_el_hueco_en_las_4_orientaciones(_arbol: SceneTree) -> String:
	var rect: Rect2i = Rect2i(5, 5, 10, 10)
	var datos: DatosSala = _sala_con_huecos()
	for lado: Vector2i in LADOS:
		var fila: int = 9
		var pie: Vector2 = DatosHub.pie_arco(rect, lado, fila)
		var dibujado: Rect2 = Rect2(pie - Vector2(TILE, TILE * 2.0), Vector2(TILE * 2.0, TILE * 2.0))
		var hueco: Rect2 = _hueco(lado)
		if not _cerca(dibujado, hueco):
			return "Arco hacia %s: dibujado %s, hueco %s" % [str(lado), str(dibujado), str(hueco)]
		# El hueco que enmarca es realmente de suelo y sus vecinos laterales son pared.
		var celdas: Rect2i = Rect2i(Vector2i(hueco.position / TILE), Vector2i(2, 2))
		for y: int in range(celdas.position.y, celdas.end.y):
			for x: int in range(celdas.position.x, celdas.end.x):
				if datos.tile_en(Vector2i(x, y)) != DatosSala.Tile.SUELO:
					return "Hueco hacia %s con casilla (%d,%d) que no es suelo" % [str(lado), x, y]
		# Fila (o columna) del muro dentro del hueco: sus dos vecinos a lo largo del muro son pared.
		var lateral: Vector2i = Vector2i(1, 0) if lado.x == 0 else Vector2i(0, 1)
		var muro: Vector2i = celdas.position + Vector2i(1 if lado == Vector2i.RIGHT else 0, 1 if lado == Vector2i.DOWN else 0)
		for vecino: Vector2i in [muro - lateral, muro + lateral * 2]:
			if datos.tile_en(vecino) != DatosSala.Tile.PARED:
				return "El hueco hacia %s no está flanqueado por muro en %s" % [str(lado), str(vecino)]
	return ""


## Los arcos que de verdad dibuja el hub (V2.2: uno por entrada, en el muro de la madre): cada uno cubre justo el hueco de
## 2 x 2 casillas de la boca de su pasillo.
func test_arcos_del_hub_centrados_en_el_pasillo(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 1, "partidas": 30, "finales": ["a"], "nodos": {}, "sobrecarga": false}
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.portal_manual = true
	flujo.historia = {"fragmentos": ["diario_1"], "bit_en_hub": true, "visitas_hub": 1,
		"escondidos_hub": ["cartero", "abuela_cobol", "cuatro_cero_cuatro", "kernel_panico"]}
	arbol.root.add_child(flujo)
	flujo.empezar(&"rompehielos", 321)
	await arbol.process_frame
	await arbol.process_frame
	var hub: Hub = flujo.hub_nodo
	var datos: DatosSala = flujo.sala.datos
	var fallo: String = ""
	var vistos: int = 0
	for entrada: Dictionary in DatosHub.entradas(flujo.historia, Juego.meta):
		var zona: StringName = entrada["zona"]
		var sprite: Sprite2D = hub.entradas.get(zona) as Sprite2D
		if sprite == null:
			fallo = "No se dibuja el arco de la zona %s" % zona
			break
		vistos += 1
		var arco: Rect2 = Rect2(sprite.position + sprite.offset, sprite.texture.get_size())
		var celda: Vector2i = Vector2i(arco.position / TILE)
		if not _cerca(arco, _px(celda.x, celda.y)):
			fallo = "Arco de %s fuera de la rejilla: %s" % [zona, str(arco)]
		for y: int in range(celda.y, celda.y + 2):
			for x: int in range(celda.x, celda.x + 2):
				if datos.tile_en(Vector2i(x, y)) != DatosSala.Tile.SUELO:
					fallo = "Arco de %s sobre una casilla que no es suelo (%d,%d)" % [zona, x, y]
		if not fallo.is_empty():
			break
	if fallo.is_empty() and vistos != DatosHub.ORDEN.size() - 1:
		fallo = "Se esperaban %d arcos, hay %d" % [DatosHub.ORDEN.size() - 1, vistos]
	flujo.free()
	Juego.meta = meta_previa
	return fallo


## El portal del hub: su óvalo queda centrado en la casilla del portal (la que pisa el jugador para usarlo).
func test_portal_centrado_en_su_casilla(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 1, "partidas": 30, "finales": ["a"], "nodos": {}, "sobrecarga": false}
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.portal_manual = true
	arbol.root.add_child(flujo)
	flujo.empezar(&"rompehielos", 322)
	await arbol.process_frame
	var fallo: String = ""
	var puerta: Puerta = flujo.sala.puertas[0]
	if puerta.figura == null:
		fallo = "El portal no tiene sprite"
	else:
		var caja: Rect2 = puerta.figura.caja()
		var oval: Vector2 = Vector2(caja.get_center().x, caja.position.y + (PORTAL_FILAS.x + PORTAL_FILAS.y + 1.0) * 0.5)
		if oval.distance_to(puerta.global_position) > 1.0:
			fallo = "Óvalo del portal en %s, casilla en %s" % [str(oval), str(puerta.global_position)]
		elif puerta.figura.sprite.rotation != 0.0 or puerta.figura.mirando_izquierda:
			fallo = "Portal girado o volteado"
	flujo.free()
	Juego.meta = meta_previa
	return fallo


## Puertas de las 3 zonas con el hueco en cada lado de la sala: centradas en su casilla, apoyadas en su borde inferior,
## dentro de la sala y sin girar (el sprite es de frente: la misma variante vale en las 4 orientaciones).
func test_puertas_de_zona_alineadas_en_las_4_orientaciones(arbol: SceneTree) -> String:
	var datos: DatosSala = _sala_con_huecos()
	var casillas: Dictionary[Vector2i, Vector2i] = {Vector2i.UP: Vector2i(9, 5), Vector2i.DOWN: Vector2i(10, 14), Vector2i.LEFT: Vector2i(5, 9), Vector2i.RIGHT: Vector2i(14, 10)}
	var limites: Rect2 = Rect2(Vector2.ZERO, Vector2(datos.tamano) * TILE)
	var soporte: Node2D = Node2D.new()
	arbol.root.add_child(soporte)
	var fallo: String = ""
	for zona: int in range(1, 4):
		Juego.iniciar_partida(&"rompehielos", 77 + zona)
		Juego.partida["zona"] = zona
		for lado: Vector2i in LADOS:
			var celda: Vector2i = casillas[lado]
			var puerta: Puerta = Puerta.new()
			puerta.premio = &"exploit"
			puerta.tipo = &"combate"
			puerta.position = datos.centro(celda)
			soporte.add_child(puerta)
			if puerta.figura == null:
				fallo = "Zona %d: la puerta no carga su sprite" % zona
			else:
				var caja: Rect2 = puerta.figura.caja()
				var centro: Vector2 = datos.centro(celda)
				if absf(caja.get_center().x - centro.x) > TOLERANCIA:
					fallo = "Zona %d, hacia %s: puerta centrada en x=%s, casilla en x=%s" % [zona, str(lado), str(caja.get_center().x), str(centro.x)]
				elif absf(caja.end.y - (centro.y + TILE * 0.5)) > TOLERANCIA:
					fallo = "Zona %d, hacia %s: la puerta apoya en y=%s, el borde de su casilla es %s" % [zona, str(lado), str(caja.end.y), str(centro.y + TILE * 0.5)]
				elif caja.size != Vector2(32, 32) or not limites.encloses(caja):
					fallo = "Zona %d, hacia %s: caja %s fuera de la sala o de tamaño inesperado" % [zona, str(lado), str(caja)]
				elif puerta.figura.sprite.rotation != 0.0 or puerta.figura.mirando_izquierda or puerta.figura.id != StringName("puerta_zona%d" % zona):
					fallo = "Zona %d, hacia %s: variante o giro inesperado (%s)" % [zona, str(lado), puerta.figura.id]
			if not fallo.is_empty():
				break
		if not fallo.is_empty():
			break
	soporte.free()
	return fallo
