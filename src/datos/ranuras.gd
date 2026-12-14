class_name DatosRanuras
extends RefCounted

## V2.3: ranuras de guardado. Cada ranura de campaña es un guardado completo (meta, historia, partida de la historia y
## partida del Arcade) en su propio archivo; la partida en modo prueba vive en una ranura aparte (PRUEBA) y nunca en una
## de campaña. Lo que es de la cuenta y no de una campaña (logros con sus contadores y récords, galería, Armería del
## Archivo y récords del Arcade) va además en un archivo global que comparten todas las ranuras.
## Aquí están los números y las cuentas puras (sin autoloads): archivos, claves globales, el resumen que enseña la
## pantalla de selección y las medidas de sus tarjetas.

## Ranuras de campaña (1..CAMPANA) e identificador de la ranura de prueba.
const CAMPANA: int = 4
const PRUEBA: int = 0
const CARPETA: String = "user://ranuras"
const GLOBAL: String = "user://global.json"
const VERSION_GLOBAL: int = 1
## Huecos de partida de un guardado.
const HUECOS: Array[String] = ["partida", "partida_arcade"]

## Claves globales de la historia: listas (se unen), contadores (el mayor) y récords (el mejor).
const GLOBAL_LISTAS: Array[String] = ["logros", "vistos", "eventos_distintos", "armeria_vista"]
const GLOBAL_CONTADORES: String = "contadores"
const GLOBAL_RECORDS: String = "records"
## Récords en los que menos es mejor.
const RECORDS_MENOR: Array[String] = ["mejor_tiempo"]
## Clave global de la meta: los récords del Arcade (tablas por modo y marcas sueltas; se mezclan con `fusionar_arcade`).
const CLAVE_ARCADE: String = "records_arcade"
## Marcas sueltas del Arcade en las que menos es mejor (RecordsArcade.CLAVE_MEJOR_TIEMPO).
const ARCADE_MENOR: Array[String] = ["sprint_mejor_tiempo"]
## Clave (aditiva) de la historia con los segundos jugados en partidas ya acabadas.
const CLAVE_TIEMPO: String = "tiempo_total"

## «Acceso root» (0-100 %): cuánto de la campaña está abierto. Pesos de cada parte (suman 1).
const PESO_FINALES: float = 0.4
const PESO_LORE: float = 0.25
const PESO_ARBOL: float = 0.2
const PESO_PERSONAJES: float = 0.15
## Jefe de cada sector, en orden.
const JEFES: Array[StringName] = [&"cerbero", &"archivista", &"arconte"]

# --- Pantalla de selección ---
const TARJETA: Vector2 = Vector2(216, 380)
const TARJETA_SEPARACION: int = 10
const TARJETA_MARGEN: float = 10.0
## Miniatura animada (personaje sobre la rejilla de su sector): posición vertical y alto.
const MINIATURA: Vector2 = Vector2(32.0, 104.0)
## Margen (px) entre el personaje de la miniatura y el marco, arriba y abajo.
const MINIATURA_SUELO: float = 10.0
## Alturas (px desde arriba) de cada renglón de la tarjeta.
const Y_TITULO: float = 23.0
const Y_PERSONAJE: float = 156.0
const Y_RED_ROTULO: float = 176.0
const Y_RED: float = 196.0
const Y_UBICACION: float = 228.0
const Y_ROOT: float = 250.0
const Y_ROOT_BARRA: float = 256.0
const Y_DATOS: float = 284.0
const RENGLON: float = 18.0
const RED_MARGEN: float = 26.0
const NODO_RADIO: float = 8.0
const ROOT_BARRA_ALTO: float = 6.0
const LETRA_TITULO: int = 16
const LETRA_DATO: int = 12
const LETRA_PEQUENA: int = 10
## Ancho del texto de las confirmaciones.
const TEXTO_ANCHO: float = 460.0
const COLOR_PRUEBA: Color = Color("#ffb02e")
## Segundos de un pulso de la red (nodo actual) y de una vuelta del barrido de la miniatura.
const PULSO: float = 1.2
const BARRIDO: float = 3.0


## Resumen de un guardado para su tarjeta. `datos` vacío = ranura sin archivo.
static func resumen(datos: Dictionary) -> Dictionary:
	var meta: Dictionary = datos.get("meta", {}) if datos.get("meta") is Dictionary else {}
	var historia: Dictionary = datos.get("historia", {}) if datos.get("historia") is Dictionary else {}
	var partida: Variant = datos.get("partida")
	var arcade: Variant = datos.get("partida_arcade")
	var en_curso: bool = partida is Dictionary
	var curso: Dictionary = partida if en_curso else ((arcade as Dictionary) if arcade is Dictionary else {})
	var seleccion: Dictionary = historia.get("seleccion", {}) if historia.get("seleccion") is Dictionary else {}
	var clase: String = String(curso.get("clase", seleccion.get("clase", "")))
	if not DatosClases.CLASES.has(StringName(clase)):
		clase = String(DatosClases.ORDEN[0])
	var arma: String = String(curso.get("arma", seleccion.get("arma", "")))
	if not DatosArmas.ARMAS.has(StringName(arma)):
		arma = String(DatosArmas.base_arma(StringName(clase)))
	var sectores: int = DatosZonas.ESCALA.size()
	var salas: int = DatosZonas.PASOS.size()
	var zona: int = clampi(int(curso.get("zona", 1)), 1, sectores) if en_curso else 0
	var sala: int = clampi(int(curso.get("sala", 0)), 0, salas - 1) if en_curso else 0
	# Jefes vencidos en la partida en curso: los de los sectores ya pasados y el de este si su sala ya está despejada.
	var vencidos: int = 0
	if en_curso:
		vencidos = zona - 1
		if sala == salas - 1 and bool(curso.get("despejada", false)):
			vencidos += 1
	var finales: Array[String] = []
	for final: Variant in meta.get("finales", []):
		if String(final) in DatosFinales.FINALES and not String(final) in finales:
			finales.append(String(final))
	var fragmentos: int = (historia.get("fragmentos", []) as Array).size() if historia.get("fragmentos") is Array else 0
	var tiempo: float = float(historia.get(CLAVE_TIEMPO, 0.0)) + (float(curso.get("tiempo", 0.0)) if en_curso else 0.0)
	var vacia: bool = datos.is_empty() or (not en_curso and not arcade is Dictionary and int(meta.get("partidas", 0)) == 0
		and not bool(historia.get("intro_vista", false)) and int(historia.get("visitas_hub", 0)) == 0 and int(meta.get("datos", 0)) == 0)
	return {
		"vacia": vacia, "en_curso": en_curso, "arcade_en_curso": arcade is Dictionary,
		"prueba": bool(curso.get("modo_prueba", false)), "clase": clase, "arma": arma,
		"zona": zona, "sala": sala, "salas": salas, "sectores": sectores, "jefes_vencidos": vencidos,
		"intrusion": (float((zona - 1) * salas + sala) / float(sectores * salas)) if en_curso else 0.0,
		"jefe": String(JEFES[clampi(zona, 1, JEFES.size()) - 1]) if en_curso else "",
		"root": acceso_root(meta, historia), "tiempo": tiempo, "fragmentos": fragmentos,
		"fragmentos_total": DatosLore.todos().size(), "finales": finales,
		"partidas": int(meta.get("partidas", 0)), "victorias": int(meta.get("victorias", 0)),
		"nivel": int(curso.get("nivel", 1)) if en_curso else 0,
		"tiempo_partida": float(curso.get("tiempo", 0.0)),
	}


## Porcentaje de «acceso root» de una campaña: finales vistos, fragmentos de lore, árbol de PARCHE y personajes.
static func acceso_root(meta: Dictionary, historia: Dictionary) -> int:
	var finales: int = 0
	for final: String in DatosFinales.FINALES:
		if final in meta.get("finales", []):
			finales += 1
	var lore: int = (historia.get("fragmentos", []) as Array).size() if historia.get("fragmentos") is Array else 0
	var nodos: Dictionary = meta.get("nodos", {}) if meta.get("nodos") is Dictionary else {}
	var bloqueables: int = 0
	var abiertos: int = 0
	for clase: StringName in DatosPersonajes.DESBLOQUEO:
		bloqueables += 1
		if String(clase) in historia.get("personajes", []):
			abiertos += 1
	var total: float = PESO_FINALES * float(finales) / float(DatosFinales.FINALES.size())
	total += PESO_LORE * minf(1.0, float(lore) / maxf(1.0, float(DatosLore.todos().size())))
	total += PESO_ARBOL * minf(1.0, float(DatosMeta.gastado(nodos)) / maxf(1.0, float(DatosMeta.coste_total())))
	total += PESO_PERSONAJES * (float(abiertos) / float(bloqueables) if bloqueables > 0 else 1.0)
	return clampi(floori(total * 100.0 + 0.0001), 0, 100)


## Lo global de un guardado: {"historia": {...}, "meta": {...}} (copias).
static func extraer_global(datos: Dictionary) -> Dictionary:
	var salida: Dictionary = {"historia": {}, "meta": {}}
	var historia: Dictionary = datos.get("historia", {}) if datos.get("historia") is Dictionary else {}
	var meta: Dictionary = datos.get("meta", {}) if datos.get("meta") is Dictionary else {}
	for clave: String in GLOBAL_LISTAS:
		if historia.get(clave) is Array:
			salida["historia"][clave] = (historia[clave] as Array).duplicate(true)
	for clave: String in [GLOBAL_CONTADORES, GLOBAL_RECORDS]:
		if historia.get(clave) is Dictionary:
			salida["historia"][clave] = (historia[clave] as Dictionary).duplicate(true)
	if meta.get(CLAVE_ARCADE) is Dictionary:
		salida["meta"][CLAVE_ARCADE] = (meta[CLAVE_ARCADE] as Dictionary).duplicate(true)
	return salida


## Une lo global de `origen` en `datos` sin perder nada de ninguno: las listas se unen, de cada contador queda el
## mayor, de cada récord el mejor y las tablas del Arcade se mezclan (`fusionar_arcade`). Sirve en los dos sentidos: del
## archivo global a la ranura que se lee y de la ranura que se escribe al global.
static func fusionar(datos: Dictionary, origen: Dictionary) -> void:
	if not datos.get("historia") is Dictionary or not datos.get("meta") is Dictionary:
		return
	var historia: Dictionary = datos["historia"]
	var de: Dictionary = origen.get("historia", {}) if origen.get("historia") is Dictionary else {}
	for clave: String in GLOBAL_LISTAS:
		if not de.get(clave) is Array:
			continue
		if not historia.get(clave) is Array:
			historia[clave] = []
		var lista: Array = historia[clave]
		var presentes: Dictionary = {}
		for id: Variant in lista:
			presentes[str(id)] = true
		for id: Variant in de[clave]:
			if not presentes.has(str(id)):
				presentes[str(id)] = true
				lista.append(id)
	for clave: String in [GLOBAL_CONTADORES, GLOBAL_RECORDS]:
		if not de.get(clave) is Dictionary:
			continue
		if not historia.get(clave) is Dictionary:
			historia[clave] = {}
		var destino: Dictionary = historia[clave]
		for id: Variant in de[clave]:
			var valor: Variant = de[clave][id]
			if not (valor is int or valor is float):
				continue
			if not destino.has(id) or not (destino[id] is int or destino[id] is float):
				destino[id] = valor
			elif clave == GLOBAL_RECORDS and String(id) in RECORDS_MENOR:
				destino[id] = minf(float(destino[id]), float(valor))
			elif float(valor) > float(destino[id]):
				destino[id] = valor
	if origen.get("meta") is Dictionary and (origen["meta"] as Dictionary).get(CLAVE_ARCADE) is Dictionary:
		if not datos["meta"].get(CLAVE_ARCADE) is Dictionary:
			datos["meta"][CLAVE_ARCADE] = {}
		fusionar_arcade(datos["meta"][CLAVE_ARCADE], origen["meta"][CLAVE_ARCADE])


## Mezcla dos juegos de récords del Arcade en `destino`: de cada modo, las filas de los dos sin repetir, ordenadas por
## puntos (a igualdad, las de `destino` delante) y recortadas al máximo de la tabla; de las marcas sueltas, la mejor
## (menos tiempo, más oleada).
static func fusionar_arcade(destino: Dictionary, origen: Dictionary) -> void:
	for clave: Variant in origen:
		var valor: Variant = origen[clave]
		if valor is Array:
			if not destino.get(clave) is Array:
				destino[clave] = []
			var lista: Array = destino[clave]
			var presentes: Dictionary = {}
			for fila: Variant in lista:
				presentes[_clave_fila(fila)] = true
			for fila: Variant in valor:
				if not fila is Dictionary or presentes.has(_clave_fila(fila)):
					continue
				presentes[_clave_fila(fila)] = true
				var puesto: int = lista.size()
				for indice: int in range(lista.size()):
					if lista[indice] is Dictionary and int((lista[indice] as Dictionary).get("puntos", 0)) < int((fila as Dictionary).get("puntos", 0)):
						puesto = indice
						break
				lista.insert(puesto, (fila as Dictionary).duplicate(true))
			while lista.size() > DatosArcade.RECORDS_MAX:
				lista.pop_back()
		elif valor is int or valor is float:
			if not destino.has(clave) or not (destino[clave] is int or destino[clave] is float):
				destino[clave] = valor
			elif String(clave) in ARCADE_MENOR:
				destino[clave] = minf(float(destino[clave]), float(valor))
			elif float(valor) > float(destino[clave]):
				destino[clave] = valor


## Identidad de una fila de récord (los números pueden venir como int o como float del JSON).
static func _clave_fila(fila: Variant) -> String:
	if not fila is Dictionary:
		return str(fila)
	var datos: Dictionary = fila
	return "%d|%d|%s|%s|%s|%s" % [int(datos.get("puntos", 0)), int(datos.get("oleada", 0)), String.num(float(datos.get("tiempo", 0.0)), 2),
		str(datos.get("clase", "")), str(datos.get("semilla", "")), str(datos.get("fecha", ""))]


## Resúmenes de muestra para la escena de captura de la pantalla (sin tocar ningún guardado): una campaña a medias en
## el sector 2, otra avanzada en el sector 3 con dos finales, una acabada con el final verdadero, una vacía y la PRUEBA.
static func muestra(base: Dictionary, partida: Callable) -> Dictionary:
	var salida: Dictionary = {}
	var filas: Array[Dictionary] = [
		{"ranura": 1, "clase": &"rootkit", "zona": 2, "sala": 6, "nivel": 14, "tiempo": 2701.0, "fragmentos": 3, "finales": [], "arbol": 0.1},
		{"ranura": 2, "clase": &"script_kiddie", "zona": 3, "sala": 3, "nivel": 22, "tiempo": 15800.0, "fragmentos": 14, "finales": ["a", "b"], "arbol": 0.6},
		{"ranura": 3, "clase": &"rompehielos", "zona": 0, "sala": 0, "nivel": 1, "tiempo": 41000.0, "fragmentos": 99, "finales": ["a", "b", "c"], "arbol": 1.0},
		{"ranura": PRUEBA, "clase": &"script_kiddie", "zona": 1, "sala": 2, "nivel": 5, "tiempo": 46.0, "fragmentos": 0, "finales": [], "arbol": 0.0},
	]
	for fila: Dictionary in filas:
		var datos: Dictionary = base.duplicate(true)
		datos["historia"]["intro_vista"] = true
		datos["historia"][CLAVE_TIEMPO] = float(fila["tiempo"])
		datos["historia"]["fragmentos"] = DatosLore.todos().slice(0, int(fila["fragmentos"]))
		datos["meta"]["finales"] = (fila["finales"] as Array).duplicate()
		datos["meta"]["nodos"] = DatosMeta.arbol_parcial(float(fila["arbol"]))
		datos["meta"]["partidas"] = 1
		if int(fila["zona"]) > 0:
			var curso: Dictionary = partida.call(fila["clase"])
			curso.merge({"zona": int(fila["zona"]), "sala": int(fila["sala"]), "nivel": int(fila["nivel"]), "tiempo": 0.0,
				"modo_prueba": int(fila["ranura"]) == PRUEBA}, true)
			datos["partida"] = curso
		else:
			datos["historia"]["seleccion"] = {"clase": String(fila["clase"])}
		var uno: Dictionary = resumen(datos)
		uno["ranura"] = int(fila["ranura"])
		uno["activa"] = int(fila["ranura"]) == 1
		uno["prueba"] = int(fila["ranura"]) == PRUEBA
		salida[int(fila["ranura"])] = uno
	return salida


## Reloj de una tarjeta: h:mm (o m:ss por debajo de una hora).
static func reloj(segundos: float) -> String:
	var total: int = maxi(0, roundi(segundos))
	if total >= 3600:
		return "%d h %02d min" % [floori(total / 3600.0), floori((total % 3600) / 60.0)]
	return "%d min %02d s" % [floori(total / 60.0), total % 60]
