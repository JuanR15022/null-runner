extends SceneTree

## QA final (fase 8Q). Uso: -- <carpeta de tools/qa.sh>
## Lee `partidas.txt` (una línea por partida: nombre|argumentos del bot), y de cada partida su informe (.json),
## su log (.log) y su estado (.estado: "ok N s", "colgada N s" o "salida=C N s"). Verifica cada informe con
## CoberturaInforme.qa, cuenta las líneas con ERROR / SCRIPT ERROR / WARNING de cada log y escribe `resumen.md`
## (tabla de las partidas con totales y tasa de victoria por clase). Sale con 0 solo si todas pasan.
func _initialize() -> void:
	call_deferred("_ejecutar")


func _ejecutar() -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	if argumentos.is_empty():
		printerr("Uso: -- <carpeta>")
		quit(2)
		return
	var carpeta: String = argumentos[0]
	var manifiesto: String = FileAccess.get_file_as_string(carpeta.path_join("partidas.txt"))
	var filas: Array[Dictionary] = []
	for linea: String in manifiesto.split("\n", false):
		if "|" in linea:
			filas.append(revisar(carpeta, linea.get_slice("|", 0), linea.get_slice("|", 1).split(" ", false)))
	if filas.is_empty():
		printerr("No hay partidas en ", carpeta)
		quit(1)
		return
	var texto: String = markdown(filas)
	var archivo: FileAccess = FileAccess.open(carpeta.path_join("resumen.md"), FileAccess.WRITE)
	if archivo != null:
		archivo.store_string(texto)
		archivo.close()
	var malas: int = 0
	for fila: Dictionary in filas:
		if fila["motivo"] != "":
			malas += 1
			print("FALLA %s: %s" % [fila["nombre"], fila["motivo"]])
	print(texto.get_slice("<!-- TOTALES -->", 1).strip_edges())
	var agregado: String = cobertura_agregada(filas)
	print("QA: cobertura agregada %s" % ("completa" if agregado == "" else "INCOMPLETA: " + agregado))
	print("QA: %d/%d partidas limpias" % [filas.size() - malas, filas.size()])
	quit(0 if malas == 0 and agregado == "" else 1)


## Revisión 8Q (P2-3): cobertura de la tanda entera (CoberturaInforme.qa_agregado).
static func cobertura_agregada(filas: Array[Dictionary]) -> String:
	var informes: Array = []
	var esperados: Array = []
	for fila: Dictionary in filas:
		# V2-5: las partidas del Arcade no cuentan para la cobertura de la historia (finales, nodos, exploración).
		if not (fila.get("informe", {}) as Dictionary).is_empty() and not (fila["esperado"] as Dictionary).has("modo"):
			informes.append(fila["informe"])
			esperados.append(fila["esperado"])
	return CoberturaInforme.qa_agregado(informes, esperados)


## Lo pedido a partir de los argumentos del bot de una línea del manifiesto.
static func esperado_de(opciones: PackedStringArray) -> Dictionary:
	var esperado: Dictionary = {"inmortal": "--inmortal" in opciones, "revivir": false, "ruta": "corta", "contratos": 0,
		"sectores": DatosZonas.ESCALA.size()}
	for opcion: String in opciones:
		var valor: String = opcion.get_slice("=", 1)
		if opcion.begins_with("--decisiones="):
			esperado["decisiones"] = Array(valor.split(","))
		elif opcion.begins_with("--ruta="):
			esperado["ruta"] = valor
		elif opcion.begins_with("--sectores="):
			esperado["sectores"] = valor.to_int()
		elif opcion.begins_with("--contratos="):
			esperado["contratos"] = valor.to_int()
		elif opcion.begins_with("--clase="):
			esperado["clase"] = valor
		elif opcion.begins_with("--arma="):
			esperado["arma"] = valor
		elif opcion.begins_with("--habilidad_clase="):
			esperado["habilidad_clase"] = valor
		elif opcion.begins_with("--habilidad="):
			esperado["habilidad"] = valor.to_float()
		elif opcion.begins_with("--semilla="):
			esperado["semilla"] = valor.to_int()
		# V2-5: partidas del Arcade (se verifican con InformeArcade).
		elif opcion.begins_with("--modo="):
			esperado["modo"] = valor
		elif opcion.begins_with("--oleadas="):
			esperado["oleadas"] = valor.to_int()
	return esperado


## Líneas de log con ERROR, SCRIPT ERROR o WARNING (como check.sh).
static func lineas_malas(texto_log: String) -> PackedStringArray:
	var malas: PackedStringArray = []
	for linea: String in texto_log.split("\n", false):
		if "ERROR" in linea or "WARNING" in linea:
			malas.append(linea)
	return malas


static func revisar(carpeta: String, nombre: String, opciones: PackedStringArray) -> Dictionary:
	var esperado: Dictionary = esperado_de(opciones)
	var fila: Dictionary = {"nombre": nombre, "esperado": esperado, "motivo": "", "partida": {}, "segundos": 0}
	var estado: String = FileAccess.get_file_as_string(carpeta.path_join(nombre + ".estado")).strip_edges()
	fila["segundos"] = estado.get_slice(" ", 1).to_int()
	var texto_log: String = FileAccess.get_file_as_string(carpeta.path_join(nombre + ".log"))
	var malas: PackedStringArray = lineas_malas(texto_log)
	var ruta_informe: String = carpeta.path_join(nombre + ".json")
	var informe: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_informe)) if FileAccess.file_exists(ruta_informe) else null
	# Revisión 8Q (P3-11): un informe sin "partidas" no rompe el resumen.
	var partidas: Variant = (informe as Dictionary).get("partidas", []) if informe is Dictionary else []
	if partidas is Array and not (partidas as Array).is_empty() and partidas[0] is Dictionary:
		fila["partida"] = partidas[0]
	fila["informe"] = informe if informe is Dictionary else {}
	if estado.begins_with("colgada"):
		fila["motivo"] = "colgada (vigilante de cuelgue)"
	elif not estado.begins_with("ok"):
		fila["motivo"] = "el proceso terminó mal (%s)" % estado
	elif not malas.is_empty():
		fila["motivo"] = "%d líneas con ERROR/WARNING en el log: %s" % [malas.size(), malas[0]]
	elif not informe is Dictionary:
		fila["motivo"] = "sin informe o ilegible"
	elif esperado.has("modo"):
		fila["motivo"] = InformeArcade.verificar(informe, esperado)
		var partida_arcade: Dictionary = fila["partida"]
		for clave: String in ["clase"]:
			if fila["motivo"] == "" and esperado.has(clave) and String(partida_arcade.get(clave, "")) != String(esperado[clave]):
				fila["motivo"] = "La partida del Arcade no usó la %s pedida (%s en vez de %s)." % [clave, partida_arcade.get(clave, ""), esperado[clave]]
	else:
		fila["motivo"] = CoberturaInforme.qa(informe, esperado)
	return fila


static func markdown(filas: Array[Dictionary]) -> String:
	var lineas: PackedStringArray = [
		"| # | Clase | Arma | Habilidad | Hab. bot | Ruta | Decisiones | Contratos | Modo | Resultado | Duración simulada | Sala alcanzada | Real | Verificación |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|",
	]
	var por_clase: Dictionary = {}
	var victorias: int = 0
	var inmortales: int = 0
	var limpias: int = 0
	var simulado: float = 0.0
	for fila: Dictionary in filas:
		var esperado: Dictionary = fila["esperado"]
		var partida: Dictionary = fila["partida"]
		var gana: bool = bool(partida.get("victoria", false))
		var clase: String = String(esperado.get("clase", partida.get("clase", "?")))
		var cuenta: Dictionary = por_clase.get_or_add(clase, {"partidas": 0, "victorias": 0, "normales": 0, "victorias_normales": 0})
		cuenta["partidas"] += 1
		cuenta["victorias"] += int(gana)
		if not esperado["inmortal"]:
			cuenta["normales"] += 1
			cuenta["victorias_normales"] += int(gana)
		victorias += int(gana)
		inmortales += int(esperado["inmortal"])
		limpias += int(fila["motivo"] == "")
		simulado += float(partida.get("tiempo", 0.0))
		var alcanzada: int = int(partida.get("sala_alcanzada", 0))
		var pasos: int = DatosZonas.PASOS.size()
		var resultado: String = "—" if partida.is_empty() else ("victoria (final %s)" % partida.get("final", "?") if gana else "derrota (%s)" % partida.get("muerte", {}).get("causa", "?"))
		lineas.append("| %s | %s | %s | %s | %.2f | %s | %s | %d | %s | %s | %s | %s | %d s | %s |" % [
			fila["nombre"], clase, esperado.get("arma", "?"), esperado.get("habilidad_clase", "?"), float(esperado.get("habilidad", 0.0)),
			esperado["ruta"], ",".join(esperado.get("decisiones", [])), int(esperado["contratos"]),
			"inmortal" if esperado["inmortal"] else "normal", resultado,
			"%.1f min" % (float(partida.get("tiempo", 0.0)) / 60.0) if not partida.is_empty() else "—",
			"%d (sector %d, sala %d)" % [alcanzada, (alcanzada - 1) / pasos + 1, (alcanzada - 1) % pasos + 1] if alcanzada > 0 else "—",
			int(fila["segundos"]), "OK" if fila["motivo"] == "" else "**FALLA**: " + String(fila["motivo"]),
		])
	lineas.append("")
	lineas.append("<!-- TOTALES -->")
	lineas.append("Partidas: %d (%d inmortales, %d normales) · limpias: %d/%d · victorias: %d · tiempo simulado total: %.1f min." % [
		filas.size(), inmortales, filas.size() - inmortales, limpias, filas.size(), victorias, simulado / 60.0])
	lineas.append("")
	lineas.append("| Clase | Partidas | Victorias | Tasa | Normales (sin inmortal) | Victorias normales | Tasa normal |")
	lineas.append("|---|---|---|---|---|---|---|")
	for clase: String in por_clase:
		var cuenta: Dictionary = por_clase[clase]
		lineas.append("| %s | %d | %d | %.0f %% | %d | %d | %s |" % [clase, cuenta["partidas"], cuenta["victorias"],
			100.0 * cuenta["victorias"] / maxi(1, cuenta["partidas"]), cuenta["normales"], cuenta["victorias_normales"],
			"%.0f %%" % (100.0 * cuenta["victorias_normales"] / cuenta["normales"]) if cuenta["normales"] > 0 else "—"])
	return "\n".join(lineas) + "\n"
