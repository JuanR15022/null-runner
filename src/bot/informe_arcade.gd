class_name InformeArcade
extends RefCounted

## V2-5: informe del bot en el Arcade (`--modo=infinito|sprint`, `--oleadas=N`) y su verificación en tools/check.sh:
## por partida, oleada alcanzada, puntuación, racha máxima, jefes vencidos y compras al comerciante.


## Línea de consola de una partida del Arcade.
static func linea(resumen: Dictionary) -> String:
	var fila: Dictionary = fila_partida(resumen)
	return "Arcade %s | %s | oleada %d | puntos %d | racha máx. x%.2f | jefes %d | compras al comerciante %d | puesto %d" % [
		fila["modo"], "completada" if fila["completada"] else "derrota", fila["oleada"], fila["puntos"], fila["racha_max"],
		fila["jefes"], fila["compras_comerciante"], fila["puesto"]]


## Lo que el informe guarda de cada partida del Arcade.
static func fila_partida(resumen: Dictionary) -> Dictionary:
	var estado: Dictionary = resumen.get("arcade", {})
	var compras: int = 0
	for cantidad: Variant in resumen.get("informe_armas", {}).get("compras_comerciante", {}).values():
		compras += int(cantidad)
	var vencidos: int = 0
	for pelea: Dictionary in resumen.get("jefes", []):
		vencidos += int(pelea.get("derrotado", false))
	return {"modo": String(estado.get("modo", "")), "completada": bool(resumen.get("victoria", false)), "oleada": int(estado.get("oleada", 0)),
		"puntos": int(resumen.get("puntos", estado.get("puntos", 0))), "racha_max": float(estado.get("racha_max", 1.0)),
		"jefes": vencidos, "compras_comerciante": compras, "puesto": int(resumen.get("puesto", 0)),
		"bajas": int(estado.get("bajas", 0)), "elites": int(estado.get("elites", 0)), "salas_perfectas": int(estado.get("salas_perfectas", 0)),
		"tiempo": float(resumen.get("tiempo", 0.0))}


## Resumen global del informe (vacío si no hubo partidas del Arcade).
static func global(partidas: Array) -> Dictionary:
	var filas: Array = []
	for partida: Dictionary in partidas:
		if partida.has("arcade"):
			filas.append(fila_partida(partida))
	if filas.is_empty():
		return {}
	var oleada_max: int = 0
	var puntos_max: int = 0
	var jefes: int = 0
	var compras: int = 0
	for fila: Dictionary in filas:
		oleada_max = maxi(oleada_max, int(fila["oleada"]))
		puntos_max = maxi(puntos_max, int(fila["puntos"]))
		jefes += int(fila["jefes"])
		compras += int(fila["compras_comerciante"])
	return {"partidas": filas, "oleada_max": oleada_max, "puntos_max": puntos_max, "jefes_vencidos": jefes, "compras_comerciante": compras}


## Comprueba el informe de una tanda del Arcade. `esperado`: modo, oleadas (corte) e inmortal. Devuelve el motivo
## del fallo ("" si está bien).
static func verificar(informe: Dictionary, esperado: Dictionary) -> String:
	var modo: String = String(esperado.get("modo", ""))
	if String(informe.get("modo", "")) != modo:
		return "Arcade: el informe es del modo %s y se esperaba %s" % [informe.get("modo", ""), modo]
	var partidas: Array = informe.get("partidas", [])
	if partidas.is_empty():
		return "Arcade: sin partidas"
	for partida: Dictionary in partidas:
		if not partida.has("arcade") or String((partida["arcade"] as Dictionary).get("modo", "")) != modo:
			return "Arcade: una partida no tiene el marcador del modo %s" % modo
		if partida.has("final") or int(partida.get("bonus_contratos", 0)) != 0 or not partida.get("contratos", []).is_empty():
			return "Arcade: una partida dio final o contratos de la historia"
		if not partida.get("decisiones", {}).is_empty():
			return "Arcade: una partida tomó decisiones de la historia"
		var fila: Dictionary = fila_partida(partida)
		if fila["racha_max"] < DatosArcade.RACHA_MIN or fila["racha_max"] > DatosArcade.RACHA_MAX + 0.0001:
			return "Arcade: racha fuera de ×%.1f–×%.1f" % [DatosArcade.RACHA_MIN, DatosArcade.RACHA_MAX]
		var motivo: String = _sprint(partida, fila) if modo == String(DatosArcade.SPRINT) else _infinito(partida, fila, esperado)
		if motivo != "":
			return motivo
	return ""


static func _infinito(partida: Dictionary, fila: Dictionary, esperado: Dictionary) -> String:
	var corte: int = int(esperado.get("oleadas", 0))
	if esperado.get("inmortal", false) and corte > 0:
		if not fila["completada"] or int(fila["oleada"]) < corte:
			return "Infinito: la partida inmortal no llegó a la oleada %d (oleada %d)" % [corte, fila["oleada"]]
		var jefes_esperados: int = corte / DatosArcade.JEFE_CADA
		if int(fila["jefes"]) < jefes_esperados:
			return "Infinito: %d jefes vencidos de %d" % [fila["jefes"], jefes_esperados]
		var zonas: Dictionary = {}
		for sala: Dictionary in partida.get("salas_bot", []):
			zonas[int(sala.get("zona", 0))] = true
			if String(sala.get("tipo", "")) != "arena":
				return "Infinito: sala que no es de la arena (%s)" % sala.get("tipo", "")
		if corte > DatosArcade.ZONA_CADA and zonas.size() < 2:
			return "Infinito: la arena no cambió de zona (%s)" % str(zonas.keys())
		if corte >= DatosArcade.COMERCIANTE_CADA and int(partida.get("informe_armas", {}).get("comerciantes", 0)) < corte / DatosArcade.COMERCIANTE_CADA:
			return "Infinito: el comerciante no llegó cada %d oleadas" % DatosArcade.COMERCIANTE_CADA
	var minimo: int = int(fila["oleada"]) * DatosArcade.PUNTOS_OLEADA
	if int(fila["puntos"]) < minimo:
		return "Infinito: puntos (%d) por debajo de oleadas × %d" % [fila["puntos"], DatosArcade.PUNTOS_OLEADA]
	if int(fila["puesto"]) < 1:
		return "Infinito: la partida no quedó en la tabla de récords vacía"
	return ""


static func _sprint(partida: Dictionary, fila: Dictionary) -> String:
	for sala: Dictionary in partida.get("salas_bot", []):
		if int(sala.get("col", 0)) >= DatosArcade.SPRINT_SALAS.size():
			return "Sprint: columna %d fuera del sector de %d salas" % [sala.get("col", 0), DatosArcade.SPRINT_SALAS.size()]
	if fila["completada"]:
		if int(fila["jefes"]) != 1:
			return "Sprint: completado sin vencer a su jefe"
		if int(fila["puntos"]) <= 0 or int(fila["puesto"]) < 1:
			return "Sprint: completado sin puntos o sin récord"
		if partida.get("recorrido", {}).size() < 4:
			return "Sprint: recorrido incompleto %s" % str(partida.get("recorrido", {}))
	elif int(fila["puntos"]) != 0:
		return "Sprint: una partida sin acabar no puntúa"
	return ""
