class_name AnalisisBalance
extends RefCounted

## Análisis de los informes del simulador de balance (fase 7B): tasas de victoria, duraciones, curva de daño, muertes,
## exploits, sinergias, armas, rutas, contratos, economía y jefes aprendibles, y comprobación de los objetivos de
## `DatosBalance`. `tools/balance_informe.gd` lo usa para escribir docs/BALANCE.md.
## Cada lote es {"grupo": String, "informe": Dictionary} (el informe JSON de una tanda del bot).

const MARCA_CAMBIOS: String = "<!-- CAMBIOS -->"
const MARCA_CAMBIOS_FIN: String = "<!-- /CAMBIOS -->"


## Partidas de los lotes de un grupo (y de una habilidad si `habilidad` ≥ 0), con la habilidad del lote anotada.
static func partidas(lotes: Array, grupo: String, habilidad: float = -1.0) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for lote: Dictionary in lotes:
		var informe: Dictionary = lote["informe"]
		var nivel: float = float(informe.get("habilidad", -1.0))
		if String(lote["grupo"]) != grupo or (habilidad >= 0.0 and absf(nivel - habilidad) > 0.001):
			continue
		for partida: Dictionary in informe.get("partidas", []):
			var copia: Dictionary = partida.duplicate()
			copia["habilidad_bot"] = nivel
			lista.append(copia)
	return lista


static func filtrar(lista: Array[Dictionary], campo: String, valor: Variant) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	for partida: Dictionary in lista:
		if String(partida.get(campo, "")) == String(valor):
			salida.append(partida)
	return salida


static func ganadas(lista: Array[Dictionary]) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	for partida: Dictionary in lista:
		if partida.get("victoria", false):
			salida.append(partida)
	return salida


static func tasa(lista: Array[Dictionary]) -> float:
	return float(ganadas(lista).size()) / lista.size() if not lista.is_empty() else NAN


static func media(valores: Array) -> float:
	if valores.is_empty():
		return NAN
	var total: float = 0.0
	for valor: Variant in valores:
		total += float(valor)
	return total / valores.size()


static func mediana(valores: Array) -> float:
	if valores.is_empty():
		return NAN
	var orden: Array = valores.duplicate()
	orden.sort()
	var medio: int = orden.size() / 2
	return float(orden[medio]) if orden.size() % 2 == 1 else (float(orden[medio - 1]) + float(orden[medio])) * 0.5


## Llegó al jefe del sector 1 (lo enfrentó).
static func llego_jefe1(partida: Dictionary) -> bool:
	for pelea: Dictionary in partida.get("jefes", []):
		if String(pelea.get("id", "")) == String(DatosZonas.JEFES[0]):
			return true
	return false


static func tasa_jefe1(lista: Array[Dictionary]) -> float:
	if lista.is_empty():
		return NAN
	var llegan: int = 0
	for partida: Dictionary in lista:
		llegan += int(llego_jefe1(partida))
	return float(llegan) / lista.size()


## Duraciones (s) de las salas de combate hasta despejarlas.
static func tiempos_combate(lista: Array[Dictionary]) -> Array:
	var tiempos: Array = []
	for partida: Dictionary in lista:
		for sala: Dictionary in partida.get("salas_bot", []):
			if String(sala["tipo"]) == "combate" and float(sala.get("combate", -1.0)) > 0.0:
				tiempos.append(float(sala["combate"]))
	return tiempos


## Duración media de cada jefe (peleas completas o no) y su tasa de derrota del jefe.
static func jefes(lista: Array[Dictionary]) -> Dictionary:
	var filas: Dictionary = {}
	for id: StringName in DatosZonas.JEFES:
		filas[String(id)] = {"peleas": 0, "derrotas": 0, "duraciones": [], "duraciones_ganadas": []}
	for partida: Dictionary in lista:
		for pelea: Dictionary in partida.get("jefes", []):
			var fila: Dictionary = filas.get(String(pelea["id"]), {})
			if fila.is_empty():
				continue
			fila["peleas"] += 1
			fila["duraciones"].append(float(pelea["duracion"]))
			if pelea.get("derrotado", false):
				fila["derrotas"] += 1
				fila["duraciones_ganadas"].append(float(pelea["duracion"]))
	return filas


## Fase 8R: percentil `p` (0–1) de una lista de valores (por rango más cercano).
static func percentil(valores: Array, p: float) -> float:
	if valores.is_empty():
		return NAN
	var orden: Array = valores.duplicate()
	orden.sort()
	return float(orden[clampi(ceili(p * orden.size()) - 1, 0, orden.size() - 1)])


## Fase 8R: duraciones de pelea por clase y jefe ({"clase|jefe": [s, …]}) y la pelea más larga de todas.
static func peleas_por_clase(lista: Array[Dictionary]) -> Dictionary:
	var filas: Dictionary = {}
	var maxima: float = 0.0
	var peor: String = ""
	for partida: Dictionary in lista:
		for pelea: Dictionary in partida.get("jefes", []):
			var duracion: float = float(pelea.get("duracion", 0.0))
			(filas.get_or_add("%s|%s" % [partida.get("clase", "?"), pelea.get("id", "?")], []) as Array).append(duracion)
			if duracion > maxima:
				maxima = duracion
				peor = "%s contra %s" % [partida.get("clase", "?"), pelea.get("id", "?")]
	return {"filas": filas, "maxima": maxima, "peor": peor}


## Fase 8R: comprobación dura del simulador y de la QA: ninguna pelea de jefe pasa de DatosJefes.PELEA_MAXIMA.
## Devuelve "" o el motivo.
static func peleas_largas(lotes: Array) -> String:
	for lote: Dictionary in lotes:
		for partida: Dictionary in lote["informe"].get("partidas", []):
			for pelea: Dictionary in partida.get("jefes", []):
				if float(pelea.get("duracion", 0.0)) > DatosJefes.PELEA_MAXIMA:
					return "pelea de %.0f s (> %.0f s): %s contra %s (%s)" % [float(pelea["duracion"]), DatosJefes.PELEA_MAXIMA, partida.get("clase", "?"), pelea.get("id", "?"), lote.get("grupo", "?")]
	return ""


## Daño medio recibido por sala de combate, por (zona, columna), en orden de recorrido.
static func curva(lista: Array[Dictionary]) -> Array[Dictionary]:
	var cuentas: Dictionary = {}
	for partida: Dictionary in lista:
		for sala: Dictionary in partida.get("salas_bot", []):
			if not String(sala["tipo"]) in DatosBalance.SALAS_COMBATE:
				continue
			var clave: int = int(sala["zona"]) * 100 + int(sala["col"])
			var fila: Dictionary = cuentas.get_or_add(clave, {"zona": int(sala["zona"]), "col": int(sala["col"]), "danos": []})
			fila["danos"].append(float(sala["dano"]))
	var claves: Array = cuentas.keys()
	claves.sort()
	var salida: Array[Dictionary] = []
	for clave: int in claves:
		var fila: Dictionary = cuentas[clave]
		salida.append({"zona": fila["zona"], "col": fila["col"], "media": media(fila["danos"]), "salas": fila["danos"].size()})
	return salida


## Subida relativa de cada sala respecto a la anterior de la curva (la primera, 0).
static func saltos(filas: Array[Dictionary]) -> Array[float]:
	var salida: Array[float] = []
	for i: int in range(filas.size()):
		if i == 0 or float(filas[i - 1]["media"]) <= 0.0:
			salida.append(0.0)
		else:
			salida.append(float(filas[i]["media"]) / float(filas[i - 1]["media"]) - 1.0)
	return salida


## Exploits: en qué fracción de las partidas de su clase se eligió al menos una vez y la tasa de victoria entonces.
static func exploits(lista: Array[Dictionary]) -> Dictionary:
	var filas: Dictionary = {}
	for id: StringName in DatosExploits.CATALOGO:
		var posibles: int = 0
		var elegido: int = 0
		var ganadas_con: int = 0
		for partida: Dictionary in lista:
			if not DatosExploits.permitido(id, StringName(String(partida.get("clase", "")))):
				continue
			posibles += 1
			if int(partida.get("elecciones", {}).get(String(id), 0)) > 0:
				elegido += 1
				ganadas_con += int(partida.get("victoria", false))
		filas[String(id)] = {"posibles": posibles, "elegido": elegido, "tasa": float(elegido) / posibles if posibles > 0 else NAN,
			"victoria": float(ganadas_con) / elegido if elegido > 0 else NAN}
	return filas


static func media_exploits(filas: Dictionary) -> float:
	var valores: Array = []
	for id: String in filas:
		if not is_nan(float(filas[id]["tasa"])):
			valores.append(filas[id]["tasa"])
	return media(valores)


## Sinergias: fracción de partidas ganadas en que se activó, y tasa de victoria de las partidas con ella.
static func sinergias(lista: Array[Dictionary]) -> Dictionary:
	var filas: Dictionary = {}
	var victorias: Array[Dictionary] = ganadas(lista)
	for id: StringName in DatosSinergias.COMBOS:
		var con: Array[Dictionary] = []
		var en_ganadas: int = 0
		for partida: Dictionary in lista:
			if String(id) in partida.get("sinergias_activadas", []):
				con.append(partida)
				en_ganadas += int(partida.get("victoria", false))
		filas[String(id)] = {"partidas": con.size(), "en_ganadas": float(en_ganadas) / victorias.size() if not victorias.is_empty() else NAN,
			"victoria": tasa(con)}
	return filas


## Tasa de victoria agrupada por un campo de la partida (arma, habilidad_clase, clase...).
static func por_campo(lista: Array[Dictionary], campo: String) -> Dictionary:
	var grupos: Dictionary = {}
	for partida: Dictionary in lista:
		var valor: Variant = partida.get(campo, "")
		var clave: String = ",".join(valor) if valor is Array else String(valor)
		grupos.get_or_add(clave, [] as Array[Dictionary]).append(partida)
	var filas: Dictionary = {}
	for clave: String in grupos:
		filas[clave] = {"partidas": grupos[clave].size(), "victoria": tasa(grupos[clave])}
	return filas


## Mayor diferencia de tasa de victoria entre dos valores del campo (y respecto a la media de los valores).
static func dispersion(filas: Dictionary) -> Dictionary:
	var tasas: Array = []
	for clave: String in filas:
		tasas.append(float(filas[clave]["victoria"]))
	if tasas.is_empty():
		return {"max": NAN, "min": NAN, "media": NAN, "desvio": NAN}
	var promedio: float = media(tasas)
	var desvio: float = 0.0
	for valor: float in tasas:
		desvio = maxf(desvio, absf(valor - promedio))
	return {"max": tasas.max(), "min": tasas.min(), "media": promedio, "desvio": desvio}


## Datos de meta ganados en la partida (lo recogido más el bonus de contratos).
static func datos_partida(partida: Dictionary) -> int:
	return int(partida.get("datos", 0)) + int(partida.get("bonus_contratos", 0))


## Dónde se muere: por zona, por tipo de sala, por (zona, columna) y por causa (enemigo o patrón).
static func muertes(lista: Array[Dictionary]) -> Dictionary:
	var salida: Dictionary = {"total": 0, "zona": {}, "tipo": {}, "sala": {}, "causa": {}}
	for partida: Dictionary in lista:
		if partida.get("victoria", false) or not partida.has("muerte"):
			continue
		var muerte: Dictionary = partida["muerte"]
		salida["total"] += 1
		for par: Array in [["zona", str(int(muerte["zona"]))], ["tipo", String(muerte["tipo"])],
				["sala", "%d-%d" % [int(muerte["zona"]), int(muerte["col"])]], ["causa", String(muerte["causa"])]]:
			salida[par[0]][par[1]] = int(salida[par[0]].get(par[1], 0)) + 1
	return salida


## Jefes aprendibles: tasa de derrota de cada jefe según el número de intento del bot (`--aprende`).
static func aprendizaje(lista: Array[Dictionary]) -> Dictionary:
	var filas: Dictionary = {}
	for partida: Dictionary in lista:
		for pelea: Dictionary in partida.get("jefes", []):
			var intento: int = mini(int(pelea.get("intento", 1)), 4)
			var fila: Dictionary = filas.get_or_add(String(pelea["id"]), {}).get_or_add(intento, {"peleas": 0, "derrotas": 0})
			fila["peleas"] += 1
			fila["derrotas"] += int(pelea.get("derrotado", false))
	return filas


## Combinaciones distintas de exploits (el conjunto de ids elegidos) entre las primeras `cuantas` partidas.
static func combinaciones(lista: Array[Dictionary], cuantas: int = 100) -> int:
	var vistas: Dictionary = {}
	for partida: Dictionary in lista.slice(0, cuantas):
		var ids: Array = partida.get("exploits", {}).keys()
		ids.sort()
		vistas[",".join(ids)] = true
	return vistas.size()


static func dentro(valor: float, rango: Vector2) -> bool:
	return not is_nan(valor) and valor >= rango.x and valor <= rango.y


static func pct(valor: float) -> String:
	return "—" if is_nan(valor) else "%.1f %%" % (valor * 100.0)


static func seg(valor: float) -> String:
	return "—" if is_nan(valor) else "%.0f s" % valor


static func minutos(valor: float) -> String:
	return "—" if is_nan(valor) else "%.1f min" % (valor / 60.0)


## Objetivos de la tarea con su valor medido: [{nombre, valor, cumple (true/false/null sin datos)}].
static func objetivos(lotes: Array) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	var base07: Array[Dictionary] = partidas(lotes, "base", 0.7)
	var base04: Array[Dictionary] = partidas(lotes, "base", 0.4)
	var base095: Array[Dictionary] = partidas(lotes, "base", 0.95)
	var mitad: Array[Dictionary] = partidas(lotes, "mitad", 0.7)
	var base: Array[Dictionary] = partidas(lotes, "base")
	var anotar: Callable = func(nombre: String, valor: String, cumple: Variant) -> void:
		salida.append({"nombre": nombre, "valor": valor, "cumple": cumple})
	var t07: float = tasa(base07)
	anotar.call("Habilidad 0,7 sin meta gana 20–40 %", pct(t07), null if base07.is_empty() else dentro(t07, DatosBalance.VICTORIA_07))
	var tm: float = tasa(mitad)
	anotar.call("Habilidad 0,7 con el árbol a la mitad gana 45–65 %", pct(tm), null if mitad.is_empty() else dentro(tm, DatosBalance.VICTORIA_07_MITAD))
	var j04: float = tasa_jefe1(base04)
	anotar.call("Habilidad 0,4 sin meta llega al jefe 1 en ≥ 50 %", pct(j04), null if base04.is_empty() else j04 >= DatosBalance.JEFE1_04)
	var t095: float = tasa(base095)
	anotar.call("Habilidad 0,95 gana ≥ 70 %", pct(t095), null if base095.is_empty() else t095 >= DatosBalance.VICTORIA_095)
	var clases: Dictionary = dispersion(por_campo(base, "clase"))
	anotar.call("Clases a ≤ 15 puntos entre sí (todas las habilidades sin meta)", "%s – %s" % [pct(clases["min"]), pct(clases["max"])],
		null if base.is_empty() else float(clases["max"]) - float(clases["min"]) <= DatosBalance.CLASES_MARGEN + 0.0001)
	# B-029 (P3-11): juntar las tres habilidades diluye la brecha (a 0,4 todas pierden): también por separado.
	for par: Array in [["0,7", base07], ["0,95", base095]]:
		var lista_clases: Array[Dictionary] = par[1]
		var por_nivel: Dictionary = dispersion(por_campo(lista_clases, "clase"))
		anotar.call("Clases a ≤ 15 puntos entre sí (%s sin meta)" % par[0], "%s – %s" % [pct(por_nivel["min"]), pct(por_nivel["max"])],
			null if lista_clases.is_empty() else float(por_nivel["max"]) - float(por_nivel["min"]) <= DatosBalance.CLASES_MARGEN + 0.0001)
	var duraciones: Array = []
	for partida: Dictionary in ganadas(base07) + ganadas(mitad):
		duraciones.append(float(partida["tiempo"]))
	var dur: float = media(duraciones)
	anotar.call("Partida ganada 25–40 min (0,7)", minutos(dur), null if duraciones.is_empty() else dentro(dur, DatosBalance.PARTIDA_GANADA))
	var combate: float = media(tiempos_combate(base07))
	anotar.call("Combate normal 45–90 s (0,7)", seg(combate), null if is_nan(combate) else dentro(combate, DatosBalance.COMBATE))
	var filas_jefes: Dictionary = jefes(base07 + mitad)
	var textos: Array[String] = []
	var jefes_bien: Variant = null
	for id: String in filas_jefes:
		var lista: Array = filas_jefes[id]["duraciones_ganadas"]
		if lista.is_empty():
			continue
		var valor: float = media(lista)
		textos.append("%s %s" % [id, seg(valor)])
		jefes_bien = (true if jefes_bien == null else jefes_bien) and dentro(valor, DatosBalance.JEFE)
	anotar.call("Jefes 90–180 s (peleas ganadas, 0,7)", ", ".join(textos), jefes_bien)
	# Fase 8R: tope duro de cualquier pelea (todas las tandas) y percentil 90 por clase y jefe (0,7 sin meta).
	var largas: String = peleas_largas(lotes)
	var todas: Array[Dictionary] = []
	for lote: Dictionary in lotes:
		for partida: Dictionary in lote["informe"].get("partidas", []):
			todas.append(partida)
	var picos: Dictionary = peleas_por_clase(todas)
	anotar.call("Ninguna pelea de jefe > %.0f s (todas las tandas)" % DatosJefes.PELEA_MAXIMA, "la más larga %s (%s)" % [seg(float(picos["maxima"])), picos["peor"]],
		null if todas.is_empty() else largas == "")
	var p90: Dictionary = peleas_por_clase(base07)["filas"]
	# V2-4: cuenta las clases que jugaron (las que se ganan jugando solo salen con --todo_desbloqueado).
	var jugadas: Dictionary = {}
	for partida: Dictionary in base07:
		jugadas[String(partida.get("clase", ""))] = true
	var fuera_p90: Array[String] = []
	for clave: String in p90:
		var valor: float = percentil(p90[clave], 0.9)
		if not dentro(valor, DatosBalance.JEFE_P90):
			fuera_p90.append("%s %s" % [clave.replace("|", "/"), seg(valor)])
	anotar.call("P90 de pelea 90–200 s por clase y jefe (0,7 sin meta)", "fuera: " + (", ".join(fuera_p90) if not fuera_p90.is_empty() else "ninguno"),
		null if p90.is_empty() else fuera_p90.is_empty() and p90.size() == jugadas.size() * DatosZonas.JEFES.size())
	var filas: Array[Dictionary] = curva(base07)
	var subidas: Array[float] = saltos(filas)
	var peor: float = 0.0
	for valor: float in subidas:
		peor = maxf(peor, valor)
	anotar.call("Curva: el daño por sala no sube > 35 % entre salas seguidas", "peor subida %s" % pct(peor), null if filas.is_empty() else peor <= DatosBalance.CURVA_SALTO)
	var filas_exploits: Dictionary = exploits(base)
	var promedio: float = media_exploits(filas_exploits)
	var fuera: Array[String] = []
	for id: String in filas_exploits:
		var valor: float = float(filas_exploits[id]["tasa"])
		if not is_nan(valor) and (valor < DatosBalance.EXPLOIT_MINIMO or valor > promedio * DatosBalance.EXPLOIT_TOPE_MEDIA):
			fuera.append("%s %s" % [id, pct(valor)])
	anotar.call("Exploits: ninguno < 3 %% ni > 3× la media (%s)" % pct(promedio), "fuera: " + (", ".join(fuera) if not fuera.is_empty() else "ninguno"),
		null if base.is_empty() else fuera.is_empty())
	var filas_sinergias: Dictionary = sinergias(base + mitad)
	var raras: Array[String] = []
	for id: String in filas_sinergias:
		var valor: float = float(filas_sinergias[id]["en_ganadas"])
		if is_nan(valor) or valor < DatosBalance.SINERGIA_GANADAS:
			raras.append("%s %s" % [id, pct(valor)])
	anotar.call("Toda sinergia en ≥ 5 % de las partidas ganadas", "por debajo: " + (", ".join(raras) if not raras.is_empty() else "ninguna"),
		null if base.is_empty() else raras.is_empty())
	var datos: Array = []
	for partida: Dictionary in base07:
		datos.append(datos_partida(partida))
	var datos_medios: float = media(datos)
	anotar.call("Datos por partida media 80–150 (0,7 sin meta)", "%.0f" % datos_medios if not is_nan(datos_medios) else "—",
		null if datos.is_empty() else dentro(datos_medios, DatosBalance.DATOS_PARTIDA))
	var completas: Array = []
	for lote: Dictionary in lotes:
		if String(lote["grupo"]) != "progresivo":
			continue
		for fila: Dictionary in lote["informe"].get("progreso_meta", []):
			if fila.get("completo", false):
				completas.append(int(fila["partida"]))
				break
	var arbol: float = media(completas)
	anotar.call("Árbol completo en 25–40 partidas (progresivo, 0,7)", "%.1f partidas (%d tandas)" % [arbol, completas.size()] if not completas.is_empty() else "—",
		null if completas.is_empty() else dentro(arbol, DatosBalance.PARTIDAS_ARBOL))
	var armas: Array[Dictionary] = partidas(lotes, "armas", 0.7)
	var por_arma: Dictionary = dispersion(por_campo(armas, "arma"))
	anotar.call("Las 9 armas a ± 12 puntos de la media", "media %s, mayor desvío %s" % [pct(por_arma["media"]), pct(por_arma["desvio"])],
		null if armas.is_empty() else float(por_arma["desvio"]) <= DatosBalance.ARMAS_MARGEN + 0.0001)
	var explorar: Array[Dictionary] = partidas(lotes, "explorar", 0.7)
	if not explorar.is_empty() and not base07.is_empty():
		var ventaja: float = tasa(explorar) - t07
		var mins: float = (media(_tiempos(explorar)) - media(_tiempos(base07))) / 60.0
		anotar.call("Explorar: +10–25 puntos de victoria frente a ruta corta", pct(ventaja), dentro(ventaja, DatosBalance.EXPLORAR_VICTORIA))
		anotar.call("Explorar: +5–10 min de partida", "%+.1f min" % mins, dentro(mins, DatosBalance.EXPLORAR_MINUTOS))
	else:
		anotar.call("Explorar: +10–25 puntos de victoria frente a ruta corta", "—", null)
		anotar.call("Explorar: +5–10 min de partida", "—", null)
	var contratos: Array[Dictionary] = partidas(lotes, "contratos")
	var por_contrato: Dictionary = por_campo(contratos, "contratos")
	var imposibles: Array[String] = []
	for id: String in por_contrato:
		if float(por_contrato[id]["victoria"]) <= 0.0:
			imposibles.append(id)
	anotar.call("Ningún contrato imposible (alguna victoria con cada uno, 0,95)", "sin victorias: " + (", ".join(imposibles) if not imposibles.is_empty() else "ninguno"),
		null if contratos.is_empty() else imposibles.is_empty() and por_contrato.size() >= DatosContratos.CONTRATOS.size())
	return salida


## Duración de las partidas (todas, ganadas o no).
static func _tiempos(lista: Array[Dictionary]) -> Array:
	var tiempos: Array = []
	for partida: Dictionary in lista:
		tiempos.append(float(partida["tiempo"]))
	return tiempos


## docs/BALANCE.md completo. `cambios` es la sección escrita a mano (cambios de balance y su porqué) que se conserva.
static func markdown(lotes: Array, cambios: String) -> String:
	var t: PackedStringArray = []
	var total: int = 0
	for lote: Dictionary in lotes:
		total += lote["informe"].get("partidas", []).size()
	t.append("# BALANCE — NULL//RUNNER")
	t.append("")
	t.append("Generado por `bash tools/balance.sh` (simulador de la fase 7B) a partir de %d partidas del bot en %d tandas (`logs/balance/`)." % [total, lotes.size()])
	t.append("Tiempos en segundos simulados. Sin meta = árbol de PARCHE vacío; mitad = la mitad del coste del árbol comprada de lo más barato a lo más caro.")
	t.append("Las partidas del bot no son de una persona: sirven para comparar entre sí, no como tasa real.")
	t.append("")
	t.append("## Objetivos")
	t.append("")
	t.append("| Objetivo | Medido | ¿Cumple? |")
	t.append("|---|---|---|")
	for fila: Dictionary in objetivos(lotes):
		var cumple: Variant = fila["cumple"]
		t.append("| %s | %s | %s |" % [fila["nombre"], fila["valor"], "sin datos" if cumple == null else ("sí" if cumple else "**no**")])
	t.append("")
	t.append("## Tasa de victoria por clase y habilidad")
	t.append("")
	t.append("| Grupo | Habilidad | Clase | Partidas | Victoria | Llega al jefe 1 | Duración media | Duración ganadas |")
	t.append("|---|---|---|---|---|---|---|---|")
	for par: Array in [["base", 0.4], ["base", 0.7], ["base", 0.95], ["mitad", 0.7], ["explorar", 0.7], ["armas", 0.7]]:
		var lista: Array[Dictionary] = partidas(lotes, par[0], par[1])
		if lista.is_empty():
			continue
		for clase: StringName in DatosClases.ORDEN:
			var de_clase: Array[Dictionary] = filtrar(lista, "clase", clase)
			t.append("| %s | %.2f | %s | %d | %s | %s | %s | %s |" % [par[0], par[1], clase, de_clase.size(), pct(tasa(de_clase)), pct(tasa_jefe1(de_clase)),
				minutos(media(_tiempos(de_clase))), minutos(media(_tiempos(ganadas(de_clase))))])
		t.append("| %s | %.2f | **todas** | %d | **%s** | %s | %s | %s |" % [par[0], par[1], lista.size(), pct(tasa(lista)), pct(tasa_jefe1(lista)),
			minutos(media(_tiempos(lista))), minutos(media(_tiempos(ganadas(lista))))])
	var base: Array[Dictionary] = partidas(lotes, "base")
	var base07: Array[Dictionary] = partidas(lotes, "base", 0.7)
	t.append("")
	t.append("## Tiempo de combate y de cada jefe")
	t.append("")
	t.append("| Habilidad | Combate normal (media / mediana) | %s |" % " | ".join(DatosZonas.JEFES))
	t.append("|---|---|---|---|---|")
	for nivel: float in [0.4, 0.7, 0.95]:
		var lista: Array[Dictionary] = partidas(lotes, "base", nivel)
		if lista.is_empty():
			continue
		var tiempos: Array = tiempos_combate(lista)
		var filas_jefes: Dictionary = jefes(lista)
		var celdas: Array[String] = []
		for id: StringName in DatosZonas.JEFES:
			var fila: Dictionary = filas_jefes[String(id)]
			celdas.append("%s (vence %s, %d peleas)" % [seg(media(fila["duraciones"])), pct(float(fila["derrotas"]) / fila["peleas"] if int(fila["peleas"]) > 0 else NAN), int(fila["peleas"])])
		t.append("| %.2f | %s / %s | %s |" % [nivel, seg(media(tiempos)), seg(mediana(tiempos)), " | ".join(celdas)])
	t.append("")
	t.append("### Peleas de jefe por clase (0,7 sin meta; fase 8R: P90 90–200 s, ninguna > %.0f s)" % DatosJefes.PELEA_MAXIMA)
	t.append("")
	t.append("| Clase | Jefe | Peleas | Media | P90 | Máxima |")
	t.append("|---|---|---|---|---|---|")
	var por_clase_jefe: Dictionary = peleas_por_clase(base07)["filas"]
	for clase: StringName in DatosClases.ORDEN:
		for id: StringName in DatosZonas.JEFES:
			var duraciones: Array = por_clase_jefe.get("%s|%s" % [clase, id], [])
			var maxima: float = NAN
			for valor: Variant in duraciones:
				maxima = float(valor) if is_nan(maxima) else maxf(maxima, float(valor))
			t.append("| %s | %s | %d | %s | %s | %s |" % [clase, id, duraciones.size(), seg(media(duraciones)), seg(percentil(duraciones, 0.9)), seg(maxima)])
	t.append("")
	t.append("## Dónde se muere (sin meta, todas las habilidades)")
	t.append("")
	var muertos: Dictionary = muertes(base)
	t.append("Muertes: %d. Por zona: %s. Por tipo de sala: %s." % [int(muertos["total"]), _lista(muertos["zona"], 10), _lista(muertos["tipo"], 10)])
	t.append("")
	t.append("Salas (zona-columna) con más muertes: %s." % _lista(muertos["sala"], 10))
	t.append("")
	t.append("Causa (enemigo o patrón del jefe): %s." % _lista(muertos["causa"], 15))
	t.append("")
	t.append("## Curva de daño recibido por sala (0,7 sin meta, salas de combate)")
	t.append("")
	t.append("| Zona | Columna | Salas | Daño medio | Cambio |")
	t.append("|---|---|---|---|---|")
	var filas: Array[Dictionary] = curva(base07)
	var subidas: Array[float] = saltos(filas)
	for i: int in range(filas.size()):
		var marca: String = " **(salto)**" if subidas[i] > DatosBalance.CURVA_SALTO else ""
		t.append("| %d | %d | %d | %.1f | %+.0f %%%s |" % [filas[i]["zona"], filas[i]["col"], filas[i]["salas"], filas[i]["media"], subidas[i] * 100.0, marca])
	t.append("")
	t.append("## Exploits (sin meta, todas las habilidades)")
	t.append("")
	var filas_exploits: Dictionary = exploits(base)
	var ids: Array = filas_exploits.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return _orden(filas_exploits[a]["tasa"]) > _orden(filas_exploits[b]["tasa"]))
	t.append("Media de elección: %s (partidas de su clase en que se eligió al menos una vez)." % pct(media_exploits(filas_exploits)))
	t.append("")
	t.append("| Exploit | Rareza | Elegido | Victoria cuando se elige |")
	t.append("|---|---|---|---|")
	for id: String in ids:
		var fila: Dictionary = filas_exploits[id]
		t.append("| %s | %s | %s (%d/%d) | %s |" % [id, DatosExploits.CATALOGO[id]["rareza"], pct(fila["tasa"]), int(fila["elegido"]), int(fila["posibles"]), pct(fila["victoria"])])
	t.append("")
	t.append("## Sinergias (sin meta y mitad)")
	t.append("")
	t.append("| Sinergia | Partidas con ella | En partidas ganadas | Victoria con ella |")
	t.append("|---|---|---|---|")
	var filas_sinergias: Dictionary = sinergias(base + partidas(lotes, "mitad"))
	for id: String in filas_sinergias:
		var fila: Dictionary = filas_sinergias[id]
		t.append("| %s | %d | %s | %s |" % [id, int(fila["partidas"]), pct(fila["en_ganadas"]), pct(fila["victoria"])])
	var armas: Array[Dictionary] = partidas(lotes, "armas")
	if not armas.is_empty():
		t.append("")
		t.append("## Armas y habilidades (0,7 sin meta, todo desbloqueado)")
		t.append("")
		t.append("| Arma | Partidas | Victoria |")
		t.append("|---|---|---|")
		var por_arma: Dictionary = por_campo(armas, "arma")
		for id: String in por_arma:
			t.append("| %s | %d | %s |" % [id, int(por_arma[id]["partidas"]), pct(por_arma[id]["victoria"])])
		t.append("")
		t.append("| Habilidad | Partidas | Victoria |")
		t.append("|---|---|---|")
		var por_habilidad: Dictionary = por_campo(armas, "habilidad_clase")
		for id: String in por_habilidad:
			t.append("| %s | %d | %s |" % [id, int(por_habilidad[id]["partidas"]), pct(por_habilidad[id]["victoria"])])
	var explorar: Array[Dictionary] = partidas(lotes, "explorar")
	if not explorar.is_empty():
		t.append("")
		t.append("## Explorar (ruta larga) frente a ruta corta (0,7 sin meta)")
		t.append("")
		t.append("| Ruta | Partidas | Victoria | Duración media | Salas visitadas por partida | Datos por partida |")
		t.append("|---|---|---|---|---|---|")
		for par: Array in [["corta", base07], ["explorar", explorar]]:
			var lista: Array[Dictionary] = par[1]
			var salas: Array = []
			var datos: Array = []
			for partida: Dictionary in lista:
				salas.append(partida.get("salas_bot", []).size())
				datos.append(datos_partida(partida))
			t.append("| %s | %d | %s | %s | %.1f | %.0f |" % [par[0], lista.size(), pct(tasa(lista)), minutos(media(_tiempos(lista))), media(salas), media(datos)])
	var contratos: Array[Dictionary] = partidas(lotes, "contratos")
	if not contratos.is_empty():
		t.append("")
		t.append("## Contratos (uno cada vez, 0,95 sin meta)")
		t.append("")
		t.append("| Contrato | Partidas | Victoria |")
		t.append("|---|---|---|")
		var por_contrato: Dictionary = por_campo(contratos, "contratos")
		for id: String in por_contrato:
			t.append("| %s | %d | %s |" % [id, int(por_contrato[id]["partidas"]), pct(por_contrato[id]["victoria"])])
	t.append("")
	t.append("## Economía")
	t.append("")
	t.append("Coste del árbol completo: %d datos." % DatosMeta.coste_total())
	t.append("")
	t.append("| Grupo | Habilidad | Datos por partida (media) | Mínimo | Máximo |")
	t.append("|---|---|---|---|---|")
	for par: Array in [["base", 0.4], ["base", 0.7], ["base", 0.95], ["mitad", 0.7]]:
		var lista: Array[Dictionary] = partidas(lotes, par[0], par[1])
		if lista.is_empty():
			continue
		var datos: Array = []
		for partida: Dictionary in lista:
			datos.append(datos_partida(partida))
		t.append("| %s | %.2f | %.0f | %d | %d |" % [par[0], par[1], media(datos), int(datos.min()), int(datos.max())])
	for lote: Dictionary in lotes:
		if String(lote["grupo"]) != "progresivo":
			continue
		var progreso: Array = lote["informe"].get("progreso_meta", [])
		var clase: String = String(lote["informe"]["partidas"][0]["clase"]) if not lote["informe"].get("partidas", []).is_empty() else "?"
		var completa: int = -1
		var primeras: Array[String] = []
		var victorias: int = 0
		for fila: Dictionary in progreso:
			victorias += int(fila.get("victoria", false))
			if primeras.size() < 2:
				primeras.append("%d datos, %d compras" % [int(fila["datos_ganados"]), int(fila["compras"])])
			if completa < 0 and fila.get("completo", false):
				completa = int(fila["partida"])
		t.append("")
		t.append("Progresivo (%s): árbol completo en la partida %s; %d partidas, %d victorias; primeras dos: %s." % [clase,
			str(completa) if completa > 0 else "— (no se completó)", progreso.size(), victorias, "; ".join(primeras)])
	var aprende: Array[Dictionary] = partidas(lotes, "aprende")
	if not aprende.is_empty():
		t.append("")
		t.append("## Jefes aprendibles (`--aprende`, 0,7 sin meta)")
		t.append("")
		t.append("El bot empieza anticipando los patrones al %.0f %% y gana %.0f puntos por cada intento previo contra ese jefe." % [DatosPrototipo.BOT_APRENDE_BASE * 100.0, DatosPrototipo.BOT_APRENDE_PASO * 100.0])
		t.append("")
		t.append("| Jefe | Intento 1 | Intento 2 | Intento 3 | Intento 4+ |")
		t.append("|---|---|---|---|---|")
		var filas_aprende: Dictionary = aprendizaje(aprende)
		for id: String in filas_aprende:
			var celdas: Array[String] = []
			for intento: int in range(1, 5):
				var fila: Dictionary = filas_aprende[id].get(intento, {})
				celdas.append("—" if fila.is_empty() else "%s (%d)" % [pct(float(fila["derrotas"]) / fila["peleas"]), int(fila["peleas"])])
			t.append("| %s | %s |" % [id, " | ".join(celdas)])
	t.append("")
	t.append("## Variedad de builds")
	t.append("")
	t.append("Combinaciones distintas de exploits en las primeras 100 partidas sin meta: %d." % combinaciones(base, 100))
	t.append("")
	t.append(MARCA_CAMBIOS)
	t.append(cambios.strip_edges() if not cambios.strip_edges().is_empty() else "## Cambios de balance\n\n(Sin cambios anotados.)")
	t.append(MARCA_CAMBIOS_FIN)
	t.append("")
	return "\n".join(t)


## Sección de cambios escrita a mano dentro de un BALANCE.md anterior (vacía si no hay).
static func extraer_cambios(texto: String) -> String:
	var inicio: int = texto.find(MARCA_CAMBIOS)
	var fin: int = texto.find(MARCA_CAMBIOS_FIN)
	if inicio < 0 or fin < inicio:
		return ""
	return texto.substr(inicio + MARCA_CAMBIOS.length(), fin - inicio - MARCA_CAMBIOS.length())


static func _orden(valor: Variant) -> float:
	return -1.0 if is_nan(float(valor)) else float(valor)


## "clave n, clave n..." ordenado de mayor a menor (como mucho `cuantas`).
static func _lista(cuentas: Dictionary, cuantas: int) -> String:
	var claves: Array = cuentas.keys()
	claves.sort_custom(func(a: Variant, b: Variant) -> bool: return int(cuentas[a]) > int(cuentas[b]))
	var partes: Array[String] = []
	for clave: Variant in claves.slice(0, cuantas):
		partes.append("%s %d" % [clave, int(cuentas[clave])])
	return ", ".join(partes) if not partes.is_empty() else "—"
