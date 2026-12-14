class_name ArenaInfinita
extends RefCounted

## V2-5: oleadas del modo Infinito («Bucle infinito»). Todo es función de la oleada (1, 2, 3…) y de la semilla:
## presupuesto creciente y acotado, mezcla de las zonas que se van abriendo, élites desde la oleada 5, un jefe cada 10
## (CERBERO → ARCHIVISTA → ARCONTE → se repiten más fuertes), zona visual que rota cada 10 y escala +6 %/oleada.
## Los números están en DatosArcade.


## Oleada dentro del tramo de la fórmula (1..OLEADA_MAX).
static func acotada(oleada: int) -> int:
	return clampi(oleada, 1, DatosArcade.OLEADA_MAX)


## Presupuesto de la oleada (costes de DatosZonas.COSTES): creciente y acotado.
static func presupuesto(oleada: int) -> int:
	return roundi(DatosArcade.PRESUPUESTO_BASE + DatosArcade.PRESUPUESTO_POR_OLEADA * (acotada(oleada) - 1))


static func es_jefe(oleada: int) -> bool:
	return oleada > 0 and oleada % DatosArcade.JEFE_CADA == 0


## Jefe de la oleada (solo si es_jefe): se repiten en el orden de las zonas.
static func jefe(oleada: int) -> StringName:
	var indice: int = maxi(0, oleada / DatosArcade.JEFE_CADA - 1)
	return DatosZonas.JEFES[indice % DatosZonas.JEFES.size()]


## Zona visual de la arena (1 → 2 → 3 → 1…) cada ZONA_CADA oleadas. El jefe de la oleada 10·k es el de su zona.
static func zona(oleada: int) -> int:
	return (maxi(0, oleada - 1) / DatosArcade.ZONA_CADA) % DatosZonas.JEFES.size() + 1


## Tramo de ZONA_CADA oleadas (0, 1, 2…): cambia la disposición de la arena.
static func tramo(oleada: int) -> int:
	return maxi(0, oleada - 1) / DatosArcade.ZONA_CADA


## Vueltas completas a los tres jefes antes de esta oleada (0 en las 30 primeras).
static func vuelta(oleada: int) -> int:
	return maxi(0, oleada - 1) / (DatosArcade.JEFE_CADA * DatosZonas.JEFES.size())


## Escala de vida y daño de los enemigos comunes: +6 % por oleada (acotada).
static func escala(oleada: int) -> float:
	return 1.0 + DatosArcade.ESCALA_POR_OLEADA * (acotada(oleada) - 1)


## Élites que trae la oleada (ninguna antes de ELITES_DESDE ni en las de jefe).
static func elites(oleada: int) -> int:
	if oleada < DatosArcade.ELITES_DESDE or es_jefe(oleada):
		return 0
	return mini(DatosArcade.ELITES_MAX, 1 + (acotada(oleada) - DatosArcade.ELITES_DESDE) / DatosArcade.ELITES_CADA)


static func comerciante(oleada: int) -> bool:
	return oleada > 0 and oleada % DatosArcade.COMERCIANTE_CADA == 0


static func exploit(oleada: int) -> bool:
	return oleada > 0 and oleada % DatosArcade.EXPLOIT_CADA == 0


## Vida y daño del jefe de la oleada respecto a los suyos de la historia.
static func jefe_vida(oleada: int) -> float:
	return DatosArcade.JEFE_VIDA * (1.0 + DatosArcade.JEFE_VIDA_CICLO * vuelta(oleada))


static func jefe_dano(oleada: int) -> float:
	return 1.0 + DatosArcade.JEFE_DANO_CICLO * vuelta(oleada)


## Pesos de la mezcla: los de cada zona ya abierta, sumados.
static func pesos(oleada: int) -> Dictionary:
	var suma: Dictionary = {}
	for indice: int in range(DatosArcade.APERTURA_ZONAS.size()):
		if oleada < DatosArcade.APERTURA_ZONAS[indice]:
			continue
		for id: String in DatosZonas.PESOS[indice]:
			suma[id] = int(suma.get(id, 0)) + int(DatosZonas.PESOS[indice][id])
	return suma


## Enemigos de la oleada (sin contar las élites, que se eligen al aparecer). Siempre al menos uno.
static func mezcla(oleada: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var lista: Array[StringName] = []
	if es_jefe(oleada):
		lista.append(&"jefe")
		return lista
	var tabla: Dictionary = pesos(oleada)
	var restante: int = presupuesto(oleada)
	var distancia: Array[StringName] = []
	var maximo_distancia: int = DatosZonas.MAX_TIPOS_DISTANCIA[mini(zona_abierta(oleada), DatosZonas.MAX_TIPOS_DISTANCIA.size()) - 1]
	while restante > 0:
		var bolsa: Array[StringName] = []
		for id: String in tabla:
			var tipo: StringName = StringName(id)
			if int(DatosZonas.COSTES[id]) > restante or not DatosEnemigos.GUIONES.has(tipo):
				continue
			if tipo in DatosZonas.A_DISTANCIA and not tipo in distancia and distancia.size() >= maximo_distancia:
				continue
			for _peso: int in range(int(tabla[id])):
				bolsa.append(tipo)
		if bolsa.is_empty():
			break
		var elegido: StringName = bolsa[rng.randi_range(0, bolsa.size() - 1)]
		lista.append(elegido)
		if elegido in DatosZonas.A_DISTANCIA and not elegido in distancia:
			distancia.append(elegido)
		restante -= int(DatosZonas.COSTES[String(elegido)])
	if lista.is_empty():
		lista.append(&"escaner")
	return lista


## Zonas abiertas en la mezcla de la oleada (1..3).
static func zona_abierta(oleada: int) -> int:
	var abiertas: int = 0
	for desde: int in DatosArcade.APERTURA_ZONAS:
		abiertas += int(oleada >= desde)
	return maxi(1, abiertas)


## Oleadas de una sala de la arena: de `primera` a `primera + cantidad − 1`. Cada oleada con su propio azar del mundo
## (misma semilla = mismas oleadas, también al continuar).
static func plan(primera: int, cantidad: int) -> Array[Array]:
	var oleadas: Array[Array] = []
	for oleada: int in range(primera, primera + cantidad):
		oleadas.append(mezcla(oleada, Juego.rng_mundo(zona(oleada), DatosArcade.FLUJO_OLEADAS + oleada)))
	return oleadas


## Tope de daño por golpe del Arcade: el 35 % de la vida de base de la clase más frágil.
static func tope_golpe() -> float:
	var minima: float = INF
	for id: StringName in DatosClases.CLASES:
		minima = minf(minima, float(DatosClases.CLASES[id]["vida"]))
	return minima * DatosArcade.TOPE_GOLPE
