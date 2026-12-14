class_name EscenarioExploracion
extends RefCounted

## Ayudas de las pruebas de exploración: partidas sin guardado ni pantalla, en un nodo del tipo pedido.


## Busca una semilla cuyo mapa tenga un nodo del tipo pedido (y que cumpla `filtro`). Devuelve {semilla, zona, nodo}.
static func buscar(tipo: StringName, filtro: Callable = Callable()) -> Dictionary:
	for semilla: int in range(1, 400):
		Juego.iniciar_partida(&"rompehielos", semilla)
		for zona: int in range(1, DatosZonas.ESCALA.size() + 1):
			var fijos: Array[StringName] = MapaSector.garantizados(zona, Juego.rng_mundo(0, DatosMapa.FLUJO_GARANTIAS))
			var mapa: Dictionary = MapaSector.generar(zona, Juego.rng_mundo(zona, DatosMapa.FLUJO_MAPA), fijos)
			for id: int in mapa["nodos"]:
				var nodo: Dictionary = mapa["nodos"][id]
				if nodo["tipo"] == tipo and (not filtro.is_valid() or filtro.call(nodo)):
					return {"semilla": semilla, "zona": zona, "nodo": nodo}
	return {}


## Partida sin guardado (historia propia) entrando directamente en el nodo pedido.
static func flujo_en(arbol: SceneTree, tipo: StringName, filtro: Callable = Callable(), clase: StringName = &"rompehielos", extra: Dictionary = {}) -> Partida:
	var hallado: Dictionary = buscar(tipo, filtro)
	if hallado.is_empty():
		return null
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {"fragmentos": [], "series": [], "escondidos": {}, "escondidos_hub": [], "dialogos_vistos": {}}
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(clase, hallado["semilla"])
	datos.merge({"zona": hallado["zona"], "sala": hallado["nodo"]["col"], "nodo": hallado["nodo"]["id"], "bits": 100, "datos": 20}, true)
	datos.merge(extra, true)
	flujo.continuar(datos)
	return flujo


## Partida en una sala de combate de la zona 1 (para objetos sueltos, terminales y efectos).
static func flujo_combate(arbol: SceneTree, extra: Dictionary = {}) -> Partida:
	return flujo_en(arbol, &"combate", Callable(), &"rompehielos", extra)


static func objetos(flujo: Partida, tipo: StringName) -> Array[Interactuable]:
	var lista: Array[Interactuable] = []
	for objeto: Interactuable in flujo.sala.interactuables:
		if objeto.tipo == tipo:
			lista.append(objeto)
	return lista


## Pone un objeto nuevo en la sala (para probarlo aunque la sala no lo haya sorteado).
static func poner(flujo: Partida, tipo: StringName, datos: Dictionary = {}) -> Interactuable:
	var celda: Vector2i = Exploracion.celda_libre(flujo.sala, flujo.sala.datos.tamano / 2)
	return flujo.exploracion._poner(flujo.sala, tipo, celda, datos)


## Espera (fotogramas de física) a que la sala quede despejada y su premio se haya repartido.
static func esperar_despejada(flujo: Partida, arbol: SceneTree, maximo: int = 600) -> bool:
	for _paso: int in range(maximo):
		if flujo._despejada_ya and flujo.sala.en_calma():
			return true
		await arbol.physics_frame
	return false


## Espera a que el punto de control pendiente quede escrito (la sala tiene que estar estable).
static func esperar_guardado(flujo: Partida, arbol: SceneTree, maximo: int = 600) -> bool:
	for _paso: int in range(maximo):
		if not flujo._guardar_pendiente:
			return true
		await arbol.physics_frame
	return false


static func niveles(exploits: Dictionary) -> int:
	var total: int = 0
	for id: StringName in exploits:
		total += int(exploits[id])
	return total
