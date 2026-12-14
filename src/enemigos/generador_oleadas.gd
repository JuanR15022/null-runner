class_name GeneradorOleadas
extends RefCounted

static func presupuesto(zona: int, sala: int) -> int:
	return DatosZonas.PRESUPUESTO_BASE + (zona - 1) * DatosZonas.PRESUPUESTO_ZONA + sala

static func generar(tipo: StringName, zona: int, sala: int, rng: RandomNumberGenerator) -> Array[Array]:
	var oleadas: Array[Array] = []
	if tipo == &"jefe":
		oleadas.append([&"jefe"])
		return oleadas
	if tipo not in [&"combate", &"elite", &"desafio"]:
		return oleadas
	var restante: int = presupuesto(zona, sala)
	# Fase 8R: las salas de desafío ya son difíciles por su regla; no llevan la subida de presupuesto de la tanda 4.
	if tipo == &"desafio":
		restante = roundi(restante * DatosSecretos.DESAFIO_PRESUPUESTO)
	var cantidad: int = rng.randi_range(DatosZonas.OLEADAS_MIN, DatosZonas.OLEADAS_MAX)
	var primero: StringName = DatosZonas.presentado(zona, sala)
	var pendientes: Array[StringName] = DatosZonas.pendientes(zona, sala)
	if primero != &"":
		cantidad = DatosZonas.OLEADAS_MAX
	for indice: int in range(cantidad):
		var limite: int = floori(float(restante) / (cantidad - indice))
		var mezcla: Array[StringName] = []
		var distancia: Array[StringName] = []
		if primero != &"" and indice == 0:
			oleadas.append([primero])
			restante -= DatosZonas.COSTES[primero]
			continue
		while limite > 0:
			var opciones: Array[StringName] = []
			for id: StringName in DatosZonas.PESOS[zona - 1]:
				if id in pendientes:
					continue
				if id in DatosZonas.A_DISTANCIA and id not in distancia and distancia.size() >= DatosZonas.MAX_TIPOS_DISTANCIA[zona - 1]:
					continue
				if DatosEnemigos.GUIONES.has(id) and DatosZonas.COSTES[id] <= limite:
					for peso: int in range(DatosZonas.PESOS[zona - 1][id]):
						opciones.append(id)
			if opciones.is_empty():
				break
			var elegido: StringName = opciones[rng.randi_range(0, opciones.size() - 1)]
			mezcla.append(elegido)
			if elegido in DatosZonas.A_DISTANCIA and elegido not in distancia:
				distancia.append(elegido)
			limite -= DatosZonas.COSTES[elegido]
			restante -= DatosZonas.COSTES[elegido]
		oleadas.append(mezcla)
	return oleadas
