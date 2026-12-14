class_name OrdenDibujo
extends RefCounted

## Regla única de dibujo de la sala (V2-1; ARQUITECTURA §5b). La sala ordena por Y a sus hijos:
## - lo plano (peligros, marcas, grietas, avisos, baldosas, puertas) va en DatosArte.Z_SUELO: siempre detrás;
## - lo alto (decoración, muebles, objetos) y los personajes van en DatosArte.Z_ENTIDADES y se ordenan por la Y de su
##   BASE: los pies de la Figura (su pivote) o el borde inferior de la casilla del tile de decoración (y_sort_origin);
## - balas y efectos por encima (Z_BALAS, Z_FX).
## Las entidades (CharacterBody2D o Node2D con Figura) se preparan con `preparar`: ordenan sus hijos por Y dentro de la
## sala, así la Figura (pies en su posición) se ordena por los pies y no por el centro del cuerpo.


## Capa y orden de una entidad de la sala (jugador, enemigo, objeto, puesto del hub...).
static func preparar(entidad: CanvasItem, capa: int = DatosArte.Z_ENTIDADES) -> void:
	entidad.z_index = capa
	entidad.y_sort_enabled = true


## y_sort_origin de una pieza de decoración: el borde inferior de la casilla donde apoya (su pie). Las piezas de 1×2 se
## dibujan subidas con texture_origin y apoyan en la misma casilla.
static func origen_pieza() -> int:
	return DatosSala.TILE / 2


## z efectivo de un nodo (suma los z relativos de sus antepasados).
static func z_efectivo(item: CanvasItem) -> int:
	var z: int = item.z_index
	var nodo: CanvasItem = item
	while nodo.z_as_relative and nodo.get_parent() is CanvasItem:
		nodo = nodo.get_parent() as CanvasItem
		z += nodo.z_index
	return z


## Nodo por el que se ordena `item`: él mismo si su padre ordena por Y; si no, se dibuja con su padre (y así hacia arriba).
static func ordenado_por(item: CanvasItem) -> CanvasItem:
	var nodo: CanvasItem = item
	while nodo.get_parent() is CanvasItem and not (nodo.get_parent() as CanvasItem).y_sort_enabled:
		nodo = nodo.get_parent() as CanvasItem
	return nodo


## Clave de dibujo: (z efectivo, Y por la que se ordena). Se dibuja antes la clave menor (z primero, luego Y).
static func clave(item: CanvasItem) -> Vector2:
	var nodo: Node2D = ordenado_por(item) as Node2D
	var y: float = nodo.global_position.y if nodo != null else 0.0
	return Vector2(z_efectivo(item), y)


## Clave de dibujo de la celda de una capa de tiles ordenada por Y (y_sort_origin de la capa y del tile).
static func clave_celda(capa: TileMapLayer, celda: Vector2i) -> Vector2:
	var datos: TileData = capa.get_cell_tile_data(celda)
	var origen: int = capa.y_sort_origin + (datos.y_sort_origin if datos != null else 0)
	return Vector2(z_efectivo(capa), capa.to_global(capa.map_to_local(celda)).y + origen)


## Clave de dibujo de una entidad: la de su Figura si la tiene (los pies), si no la suya.
static func clave_entidad(entidad: Node2D) -> Vector2:
	var figura: Node = entidad.get_node_or_null(^"Figura")
	return clave(figura as CanvasItem) if figura is CanvasItem else clave(entidad)


## ¿`a` se dibuja antes (detrás) que `b`?
static func antes(a: Vector2, b: Vector2) -> bool:
	return a.x < b.x or (a.x == b.x and a.y < b.y)
