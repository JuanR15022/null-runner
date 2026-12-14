class_name MapaSector
extends RefCounted

## Generación y consultas del mapa de nodos de un sector (GDD §14.1). Ver DatosMapa.
## Un mapa es {"zona", "nodos": {id: nodo}, "entrada": 0, "jefe": 7}; cada nodo es
## {"id", "col", "carril", "tipo", "salidas": Array[int], "opcional", "premio", "regla", "cerradura", "trampa"}.

## Tipos opcionales garantizados de cada sector para una semilla: entre los tres sectores salen los seis.
static func garantizados(zona: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var tipos: Array[StringName] = DatosMapa.OPCIONALES.duplicate()
	for i: int in range(tipos.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var cambio: StringName = tipos[i]
		tipos[i] = tipos[j]
		tipos[j] = cambio
	var desde: int = (zona - 1) * DatosMapa.GARANTIZADOS_POR_SECTOR
	return tipos.slice(desde, desde + DatosMapa.GARANTIZADOS_POR_SECTOR)


static func generar(zona: int, rng: RandomNumberGenerator, fijos: Array[StringName] = []) -> Dictionary:
	var nodos: Dictionary[int, Dictionary] = {}
	var columnas: Array[Array] = []
	for col: int in range(DatosMapa.COLUMNA_JEFE + 1):
		columnas.append([])
	_nodo(nodos, columnas, 0, 0, &"entrada")
	for col: int in DatosMapa.COLUMNAS_AVANCE:
		var carriles: int = rng.randi_range(DatosMapa.CARRILES_MIN, DatosMapa.CARRILES_MAX)
		for carril: int in range(carriles):
			var tipo: StringName = DatosZonas.PASOS[col] if carril == 0 else &"combate"
			if carril > 0 and col in [2, 4] and rng.randf() < DatosMapa.PROB_TIENDA_EXTRA:
				tipo = &"tienda"
			_nodo(nodos, columnas, col, carril, tipo)
	_nodo(nodos, columnas, DatosMapa.COLUMNA_ELITE, 0, &"elite")
	_nodo(nodos, columnas, DatosMapa.COLUMNA_JEFE, 0, &"jefe")
	# Conexiones principales: cada nodo sigue su carril (o el más cercano) y a veces cruza al vecino.
	for col: int in range(DatosMapa.COLUMNA_JEFE):
		var siguiente: Array = columnas[col + 1]
		for id: int in columnas[col]:
			var nodo: Dictionary = nodos[id]
			var destino: int = siguiente[mini(nodo["carril"], siguiente.size() - 1)]
			nodo["salidas"].append(destino)
			for vecino: int in [nodo["carril"] - 1, nodo["carril"] + 1]:
				if vecino >= 0 and vecino < siguiente.size() and not siguiente[vecino] in nodo["salidas"] and rng.randf() < DatosMapa.PROB_CRUCE:
					nodo["salidas"].append(siguiente[vecino])
		for id: int in siguiente:
			if not _tiene_entrada(nodos, columnas[col], id):
				var carril: int = mini(nodos[id]["carril"], columnas[col].size() - 1)
				nodos[columnas[col][carril]]["salidas"].append(id)
	_opcionales(nodos, columnas, rng, fijos)
	for id: int in nodos:
		var nodo: Dictionary = nodos[id]
		if nodo["tipo"] in [&"combate", &"elite"]:
			nodo["premio"] = DatosZonas.PREMIOS[rng.randi_range(0, DatosZonas.PREMIOS.size() - 1)]
		elif nodo["tipo"] == &"desafio":
			nodo["regla"] = DatosSecretos.REGLAS[rng.randi_range(0, DatosSecretos.REGLAS.size() - 1)]
		elif nodo["tipo"] == &"tesoro":
			nodo["cerradura"] = rng.randf() < DatosMapa.TESORO_CERRADURA
			nodo["trampa"] = not nodo["cerradura"] and rng.randf() < DatosMapa.TESORO_TRAMPA
	_completar_cerraduras(nodos)
	return {"zona": zona, "nodos": nodos, "entrada": 0, "jefe": DatosMapa.COLUMNA_JEFE}


static func tiene_cerradura(nodo: Dictionary) -> bool:
	return nodo.get("tipo") == &"boveda" or nodo.get("cerradura", false)


## Completa la oferta de botín cerrado sin cambiar tipos, conexiones ni consumir azar del mapa.
static func _completar_cerraduras(nodos: Dictionary[int, Dictionary]) -> void:
	var pendientes: int = DatosMapa.CERRADURAS_MIN
	var candidatos: Array[Dictionary] = []
	var trampas: Array[Dictionary] = []
	var tesoros: Array[Dictionary] = []
	for nodo: Dictionary in nodos.values():
		if tiene_cerradura(nodo):
			pendientes -= 1
		elif nodo["opcional"] and nodo["tipo"] == &"tesoro":
			if nodo["trampa"]:
				trampas.append(nodo)
			else:
				tesoros.append(nodo)
	# Primero un cofre extra en un desvío (el tesoro abierto sigue siendo una sala gratis), luego el tesoro y la trampa.
	for tipo: StringName in DatosMapa.CERRADURAS_DESVIOS:
		for nodo: Dictionary in nodos.values():
			if nodo["opcional"] and nodo["tipo"] == tipo:
				candidatos.append(nodo)
	candidatos.append_array(tesoros)
	candidatos.append_array(trampas)
	for indice: int in range(mini(pendientes, candidatos.size())):
		candidatos[indice]["cerradura"] = true
		candidatos[indice]["trampa"] = false


static func _nodo(nodos: Dictionary[int, Dictionary], columnas: Array[Array], col: int, carril: int, tipo: StringName, opcional: bool = false) -> Dictionary:
	var id: int = col + carril * DatosMapa.ID_CARRIL
	if opcional:
		id = DatosMapa.ID_OPCIONAL + nodos.size()
		while nodos.has(id):
			id += 1
	var nodo: Dictionary = {"id": id, "col": col, "carril": carril, "tipo": tipo, "salidas": [], "opcional": opcional,
		"premio": &"", "regla": &"", "cerradura": false, "trampa": false}
	nodos[id] = nodo
	if not opcional:
		columnas[col].append(id)
	return nodo


static func _tiene_entrada(nodos: Dictionary[int, Dictionary], origenes: Array, id: int) -> bool:
	for origen: int in origenes:
		if id in nodos[origen]["salidas"]:
			return true
	return false


## Cuelga los opcionales: los garantizados de la columna vertebral (en columnas distintas) y el resto donde quepan.
static func _opcionales(nodos: Dictionary[int, Dictionary], columnas: Array[Array], rng: RandomNumberGenerator, fijos: Array[StringName]) -> void:
	var cantidad: int = maxi(rng.randi_range(DatosMapa.OPCIONALES_MIN, DatosMapa.OPCIONALES_MAX), fijos.size())
	var tipos: Array[StringName] = fijos.duplicate()
	var resto: Array[StringName] = []
	for tipo: StringName in DatosMapa.OPCIONALES:
		if not tipo in tipos:
			resto.append(tipo)
	while tipos.size() < cantidad and not resto.is_empty():
		tipos.append(resto.pop_at(rng.randi_range(0, resto.size() - 1)))
	var usadas: Array[int] = []
	for indice: int in range(tipos.size()):
		var tipo: StringName = tipos[indice]
		var desde: Array[int] = DatosMapa.ATAJO_DESDE if tipo == &"atajo" else DatosMapa.DESVIO_DESDE
		var candidatos: Array[int] = []
		for col: int in desde:
			for id: int in columnas[col]:
				var en_columna_vertebral: bool = nodos[id]["carril"] == 0
				if nodos[id]["salidas"].size() >= DatosMapa.SALIDAS_MAX:
					continue
				# Los garantizados cuelgan de la columna vertebral, cada uno en una columna distinta.
				if indice < fijos.size() and (not en_columna_vertebral or col in usadas):
					continue
				candidatos.append(id)
		if candidatos.is_empty():
			continue
		var padre: Dictionary = nodos[candidatos[rng.randi_range(0, candidatos.size() - 1)]]
		if indice < fijos.size():
			usadas.append(padre["col"])
		var nodo: Dictionary = _nodo(nodos, columnas, padre["col"], padre["carril"], tipo, true)
		var objetivo: Array = columnas[padre["col"] + (DatosMapa.ATAJO_SALTO if tipo == &"atajo" else 1)]
		var principal: int = objetivo[mini(padre["carril"], objetivo.size() - 1)]
		nodo["salidas"].append(principal)
		if objetivo.size() > 1 and rng.randf() < DatosMapa.PROB_SEGUNDA_SALIDA:
			var otro: int = objetivo[rng.randi_range(0, objetivo.size() - 1)]
			if otro != principal:
				nodo["salidas"].append(otro)
		padre["salidas"].append(nodo["id"])


static func buscar(mapa: Dictionary, id: int) -> Dictionary:
	return mapa["nodos"].get(id, {})


## Ids alcanzables desde `origen` (incluido), sin pasar por `excluido`.
static func alcanzables(mapa: Dictionary, origen: int, excluido: int = -1, sin_cerraduras: bool = false) -> Dictionary:
	if sin_cerraduras and tiene_cerradura(buscar(mapa, origen)):
		return {}
	var vistos: Dictionary = {origen: true}
	var cola: Array[int] = [origen]
	while not cola.is_empty():
		var actual: int = cola.pop_front()
		for siguiente: int in mapa["nodos"][actual]["salidas"]:
			if siguiente != excluido and not vistos.has(siguiente):
				if sin_cerraduras and tiene_cerradura(buscar(mapa, siguiente)):
					continue
				vistos[siguiente] = true
				cola.append(siguiente)
	return vistos


## Cantidad de salas del camino más corto de la entrada al jefe (ambas incluidas). Sin `con_atajos` no se usan atajos.
static func camino_minimo(mapa: Dictionary, con_atajos: bool = true) -> int:
	var distancia: Dictionary = {mapa["entrada"]: 1}
	var cola: Array[int] = [mapa["entrada"]]
	while not cola.is_empty():
		var actual: int = cola.pop_front()
		if actual == mapa["jefe"]:
			return distancia[actual]
		for siguiente: int in mapa["nodos"][actual]["salidas"]:
			if not con_atajos and mapa["nodos"][siguiente]["tipo"] == &"atajo":
				continue
			if not distancia.has(siguiente):
				distancia[siguiente] = distancia[actual] + 1
				cola.append(siguiente)
	return -1


## Comprueba las garantías del GDD. Devuelve "" si el mapa es válido o el motivo del fallo.
static func validar(mapa: Dictionary) -> String:
	var nodos: Dictionary = mapa["nodos"]
	var opcionales: int = 0
	var tiendas: int = 0
	var desde_entrada: Dictionary = alcanzables(mapa, mapa["entrada"])
	for id: int in nodos:
		var actual: Dictionary = nodos[id]
		if not actual["tipo"] in DatosMapa.TIPOS:
			return "Tipo desconocido %s" % actual["tipo"]
		if tiene_cerradura(actual) and not actual["opcional"]:
			return "Cerradura en el nodo obligatorio %d" % id
		if actual["salidas"].size() > DatosMapa.SALIDAS_MAX:
			return "El nodo %d tiene demasiadas salidas" % id
		if actual["salidas"].is_empty() and id != mapa["jefe"]:
			return "El nodo %d no tiene salida" % id
		for siguiente: int in actual["salidas"]:
			if not nodos.has(siguiente):
				return "Salida a un nodo inexistente"
		if not desde_entrada.has(id):
			return "El nodo %d no es alcanzable" % id
		if not alcanzables(mapa, id).has(mapa["jefe"]):
			return "Desde el nodo %d no se llega al jefe" % id
		if actual["opcional"]:
			opcionales += 1
			var salto: int = DatosMapa.ATAJO_SALTO if actual["tipo"] == &"atajo" else 1
			for siguiente: int in actual["salidas"]:
				if nodos[siguiente]["col"] != actual["col"] + salto or nodos[siguiente]["opcional"]:
					return "El opcional %d no lleva a la columna correcta" % id
		elif actual["tipo"] == &"tienda":
			tiendas += 1
	if tiendas == 0:
		return "No hay tienda alcanzable"
	if nodos[mapa["jefe"]]["tipo"] != &"jefe" or nodos[mapa["entrada"]]["tipo"] != &"entrada":
		return "Entrada o jefe incorrectos"
	if not alcanzables(mapa, mapa["entrada"], -1, true).has(mapa["jefe"]):
		return "No se llega al jefe sin llaves"
	var elite: int = DatosMapa.COLUMNA_ELITE
	if nodos[elite]["tipo"] != &"elite" or alcanzables(mapa, mapa["entrada"], elite).has(mapa["jefe"]):
		return "La élite no es obligatoria antes del jefe"
	if opcionales < DatosMapa.OPCIONALES_MIN:
		return "Solo hay %d salas opcionales" % opcionales
	# Sin atajos el camino más corto sigue siendo de 8 salas; cada atajo ahorra una (GDD §14.1).
	if camino_minimo(mapa, false) != DatosMapa.CAMINO_MINIMO:
		return "El camino mínimo mide %d salas" % camino_minimo(mapa, false)
	var hay_atajo: bool = false
	for id: int in nodos:
		hay_atajo = hay_atajo or nodos[id]["tipo"] == &"atajo"
	if hay_atajo and camino_minimo(mapa) >= DatosMapa.CAMINO_MINIMO:
		return "El atajo no acorta el camino"
	return ""


## V2.2: ids de los nodos con una salida hacia `id` (para recorrer el mapa hacia atrás en la vista).
static func entradas(mapa: Dictionary, id: int) -> Array[int]:
	var lista: Array[int] = []
	for otro: int in mapa["nodos"]:
		if id in mapa["nodos"][otro]["salidas"]:
			lista.append(otro)
	return lista


## V2.2: estado de un nodo para el jugador: actual, visitado, disponible (una salida del actual), pendiente (aún se
## puede llegar) o perdido (ya no se puede llegar desde el actual).
static func estado(mapa: Dictionary, id: int, actual: int, visitados: Array, alcance: Dictionary = {}) -> StringName:
	if id == actual:
		return &"actual"
	if id in visitados:
		return &"visitado"
	var nodos: Dictionary = mapa["nodos"]
	if nodos.has(actual) and id in nodos[actual]["salidas"]:
		return &"disponible"
	var desde_actual: Dictionary = alcance if not alcance.is_empty() else (alcanzables(mapa, actual) if nodos.has(actual) else {})
	return &"pendiente" if desde_actual.has(id) else &"perdido"


## Tipos de nodo visibles para el jugador: sin revelar, solo hasta la columna siguiente a la actual y lo visitado.
static func visible(mapa: Dictionary, id: int, actual: int, visitados: Array, revelado: bool) -> bool:
	if revelado or id in visitados or id == actual:
		return true
	var nodos: Dictionary = mapa["nodos"]
	if not nodos.has(actual):
		return false
	return id in nodos[actual]["salidas"] or nodos[id]["col"] <= nodos[actual]["col"] + 1
