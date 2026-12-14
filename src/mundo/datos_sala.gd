class_name DatosSala
extends RefCounted

## DECORACION: objeto alto del atlas (servidor, caja, pilar...): sólido, cobertura y ordenado por Y con los personajes.
## MARCA: dibujo plano en el suelo (transitable, Z_SUELO). MUEBLE: sólido sin pieza de decoración (lo dibuja un sprite propio:
## pedestales de la Archivista, muebles del hub).
enum Tile {SUELO, PARED, HUECO, PELIGRO, DECORACION, GRIETA, MARCA, MUEBLE}
const TILE: int = 16
## Casillas que chocan (capa de mundo), cortan la visión y la navegación. Una sola fuente de verdad: `solida`.
const SOLIDOS: Array[int] = [Tile.PARED, Tile.HUECO, Tile.GRIETA, Tile.DECORACION, Tile.MUEBLE]
## Objetos altos que ocupan su casilla (la decoración no se pega a puntos clave ni a otros objetos).
const OBJETOS: Array[int] = [Tile.DECORACION, Tile.MUEBLE]
const VECINOS_8: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
var tamano: Vector2i
var rejilla: PackedByteArray
var entrada: Vector2i
var puertas: Array[Vector2i] = []
var apariciones: Array[Vector2i] = []
var pedestales: Array[Vector2i] = []
var arquetipo: int
# Casilla de la tercera puerta (antena); (-1, -1) si la sala no la reserva.
var reserva: Vector2i = Vector2i(-1, -1)
## Pared agrietada (GDD §14.2) y la sala oculta que hay detrás; (-1, -1) / vacío si no hay.
var grieta: Vector2i = Vector2i(-1, -1)
var oculta: Rect2i = Rect2i()

func _init(medidas: Vector2i) -> void:
	tamano = medidas
	rejilla.resize(tamano.x * tamano.y)

func poner(punto: Vector2i, tile: int) -> void:
	rejilla[punto.y * tamano.x + punto.x] = tile

func pintar(rectangulo: Rect2i, tile: int) -> void:
	for y: int in range(rectangulo.position.y, rectangulo.end.y):
		for x: int in range(rectangulo.position.x, rectangulo.end.x):
			rejilla[y * tamano.x + x] = tile

func transitable(indice: int) -> bool:
	return not solida(indice)

## Pared, hueco, grieta, decoración o mueble: choca, tapa balas y láseres y la navegación la rodea.
func solida(indice: int) -> bool:
	return rejilla[indice] in SOLIDOS

func tile_en(punto: Vector2i) -> int:
	return rejilla[punto.y * tamano.x + punto.x] if Rect2i(Vector2i.ZERO, tamano).has_point(punto) else Tile.PARED

## Entrada, puertas, reserva y apariciones: casillas que nunca se tapan.
func puntos_clave() -> Array[Vector2i]:
	var lista: Array[Vector2i] = [entrada]
	lista.append_array(puertas)
	lista.append_array(apariciones)
	if reserva != Vector2i(-1, -1):
		lista.append(reserva)
	return lista

## ¿Puede ir un objeto alto (decoración o mueble) en `punto`? Sobre suelo, a más de 1 casilla (8 vecinos) de cada casilla
## de `protegidos` (los puntos clave y lo que pida quien llama: `puntos_clave() + extra`), y sin estrechar pasos: sus 8
## vecinos son transitables (si `contra_pared`, la fila de arriba puede ser pared). Así una decoración nunca parte la sala
## ni tapa un paso de 1 casilla.
func admite_objeto(punto: Vector2i, protegidos: Array[Vector2i], contra_pared: bool = false) -> bool:
	if not Rect2i(Vector2i.ONE, tamano - Vector2i(2, 2)).has_point(punto) or tile_en(punto) != Tile.SUELO:
		return false
	for clave: Vector2i in protegidos:
		if absi(clave.x - punto.x) <= 1 and absi(clave.y - punto.y) <= 1:
			return false
	for paso: Vector2i in VECINOS_8:
		var vecino: Vector2i = punto + paso
		var tile: int = tile_en(vecino)
		if tile in OBJETOS or (tile in SOLIDOS and not (contra_pared and paso.y == -1 and tile == Tile.PARED)):
			return false
	return true

## Casillas con un objeto alto (decoración o mueble) en ellas o en sus 8 vecinos (1 = cerca de un objeto).
func cerca_de_objetos() -> PackedByteArray:
	var mascara: PackedByteArray = PackedByteArray()
	mascara.resize(rejilla.size())
	for y: int in range(tamano.y):
		for x: int in range(tamano.x):
			if not rejilla[y * tamano.x + x] in OBJETOS:
				continue
			for vy: int in range(maxi(0, y - 1), mini(tamano.y, y + 2)):
				for vx: int in range(maxi(0, x - 1), mini(tamano.x, x + 2)):
					mascara[vy * tamano.x + vx] = 1
	return mascara

## ¿Hay un objeto alto (decoración o mueble) en `punto` o en sus 8 vecinos?
func junto_a_objeto(punto: Vector2i) -> bool:
	if tile_en(punto) in OBJETOS:
		return true
	for paso: Vector2i in VECINOS_8:
		if tile_en(punto + paso) in OBJETOS:
			return true
	return false

func tiene_oculta() -> bool:
	return grieta != Vector2i(-1, -1)

## Centro de la sala oculta (donde va su contenido).
func secreto() -> Vector2i:
	return oculta.position + oculta.size / 2

## La sala oculta solo se alcanza tras romper la grieta, y la grieta se puede golpear desde la sala.
func oculta_valida() -> bool:
	if not tiene_oculta():
		return true
	var antes: PackedByteArray = inundar()
	if antes.is_empty():
		return false
	for y: int in range(oculta.position.y, oculta.end.y):
		for x: int in range(oculta.position.x, oculta.end.x):
			if antes[y * tamano.x + x] == 1:
				return false
	var junto: bool = false
	for paso: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var vecino: Vector2i = grieta + paso
		if Rect2i(Vector2i.ZERO, tamano).has_point(vecino) and not oculta.has_point(vecino) and antes[vecino.y * tamano.x + vecino.x] == 1:
			junto = true
	if not junto:
		return false
	var tile: int = rejilla[grieta.y * tamano.x + grieta.x]
	poner(grieta, Tile.SUELO)
	var despues: PackedByteArray = inundar()
	poner(grieta, tile)
	var objetivo: Vector2i = secreto()
	return despues[objetivo.y * tamano.x + objetivo.x] == 1

## Casilla vecina a la grieta desde la que se la golpea (lado de la sala).
func frente_grieta() -> Vector2i:
	for paso: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var vecino: Vector2i = grieta + paso
		if Rect2i(Vector2i.ZERO, tamano).has_point(vecino) and not oculta.has_point(vecino) and transitable(vecino.y * tamano.x + vecino.x):
			return vecino
	return grieta

func centro(punto: Vector2i) -> Vector2:
	return (Vector2(punto) + Vector2.ONE * 0.5) * TILE

## Casillas alcanzables desde la entrada (1 = alcanzable). Vacío si la entrada no es transitable.
func inundar() -> PackedByteArray:
	var vistos: PackedByteArray = PackedByteArray()
	if not Rect2i(Vector2i.ZERO, tamano).has_point(entrada):
		return vistos
	var origen: int = entrada.y * tamano.x + entrada.x
	if not transitable(origen):
		return vistos
	vistos.resize(rejilla.size())
	var cola: PackedInt32Array = PackedInt32Array([origen])
	vistos[origen] = 1
	var cabeza: int = 0
	var ancho: int = tamano.x
	var pasos: PackedInt32Array = PackedInt32Array([-ancho, ancho, -1, 1])
	while cabeza < cola.size():
		var actual: int = cola[cabeza]
		cabeza += 1
		for paso: int in pasos:
			var vecino: int = actual + paso
			if vecino < 0 or vecino >= rejilla.size():
				continue
			if (paso == 1 and vecino % ancho == 0) or (paso == -1 and actual % ancho == 0):
				continue
			if vistos[vecino] == 0 and transitable(vecino):
				vistos[vecino] = 1
				cola.append(vecino)
	return vistos

func alcanzable(punto: Vector2i) -> bool:
	var vistos: PackedByteArray = inundar()
	return Rect2i(Vector2i.ZERO, tamano).has_point(punto) and not vistos.is_empty() and vistos[punto.y * tamano.x + punto.x] == 1

func valida() -> bool:
	var limites: Rect2i = Rect2i(Vector2i.ZERO, tamano)
	if not limites.has_point(entrada) or puertas.is_empty() or apariciones.is_empty():
		return false
	var vistos: PackedByteArray = inundar()
	if vistos.is_empty():
		return false
	var ancho: int = tamano.x
	var extra: Array[Vector2i] = []
	if reserva != Vector2i(-1, -1):
		extra.append(reserva)
	for punto: Vector2i in puertas + apariciones + extra:
		if not limites.has_point(punto) or vistos[punto.y * ancho + punto.x] == 0:
			return false
	var suelo: int = 0
	for indice: int in range(rejilla.size()):
		if transitable(indice):
			suelo += 1
	return vistos.count(1) >= suelo * 0.55
