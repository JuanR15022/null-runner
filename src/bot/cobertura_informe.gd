class_name CoberturaInforme
extends RefCounted

## Comprueba la cobertura de un informe del bot. Devuelve "" si es correcta o el motivo del fallo.
## Las partidas inmortales deben llegar al final y, entre todas, enfrentar los 10 tipos y los 3 jefes.
## Si se pidió ejercitar la segunda vida y el reinicio, ambos deben constar en alguna partida.
## `esperado` (si no está vacío) trae el modo con el que se lanzó el bot ({"inmortal", "revivir", "decisiones", "ruta"}):
## se compara con lo que dice el informe y se usa en lugar de fiarse de él.
static func verificar(informe: Dictionary, esperado: Dictionary = {}) -> String:
	if not esperado.is_empty():
		var motivo: String = modo(informe, esperado)
		if motivo != "":
			return motivo
	var segunda: int = 0
	var reinicio: int = 0
	var tipos: Dictionary = {}
	var jefes: Dictionary = {}
	var inmortal: bool = esperado.get("inmortal", informe.get("inmortal", false))
	for partida: Dictionary in informe["partidas"]:
		segunda += int(partida.get("segunda_vida_usada", false))
		reinicio += int(partida.get("reinicio_usado", false))
		for id: String in partida.get("enfrentados", []):
			tipos[id] = true
		for pelea: Dictionary in partida.get("jefes", []):
			jefes[pelea["id"]] = true
		if inmortal and not partida["victoria"]:
			return "Una partida inmortal no llegó al final."
	var revivir: Dictionary = informe.get("revivir", {})
	if int(revivir.get("segunda_vida", -1)) != segunda or int(revivir.get("reinicio", -1)) != reinicio:
		return "El informe no registra bien la segunda vida y el reinicio."
	if esperado.get("revivir", revivir.get("solicitado", false)) and (segunda < 1 or reinicio < 1):
		return "La partida del bot no ejercitó la segunda vida y el reinicio."
	if String(esperado.get("ruta", "")) == "explorar":
		var explorado: String = exploracion(informe)
		if explorado != "":
			return explorado
	if inmortal:
		for id: String in DatosZonas.COSTES:
			if not tipos.has(id):
				return "Ningún bot enfrentó al enemigo " + id
		for id: String in DatosZonas.JEFES:
			if not jefes.has(id):
				return "Ningún bot enfrentó al jefe " + id
	return ""


## Partidas cortas (--sectores < 3): modo, sectores, y si se pidió rotar, todas las armas y habilidades usadas (V2-4: 13 y 13)
## (el informe desglosa victorias por arma y habilidad y suma bien sus partidas).
static func cortas(informe: Dictionary, esperado: Dictionary) -> String:
	var motivo: String = modo(informe, esperado)
	if motivo != "":
		return motivo
	if int(informe.get("sectores", 0)) != int(esperado.get("sectores", 0)):
		return "El informe no coincide con los sectores pedidos."
	if not informe.get("errores", []).is_empty() or not informe.get("salas_atascadas", []).is_empty():
		return "Partidas cortas con errores o salas atascadas."
	for par: Array in [["por_arma", "arma", DatosArmas.todas_armas()], ["por_habilidad", "habilidad_clase", DatosArmas.todas_habilidades()]]:
		var tabla: Dictionary = informe.get(par[0], {})
		var cuenta: Dictionary = {}
		for partida: Dictionary in informe["partidas"]:
			cuenta[String(partida.get(par[1], ""))] = int(cuenta.get(String(partida.get(par[1], "")), 0)) + 1
		for id: String in cuenta:
			if int(tabla.get(id, {}).get("partidas", -1)) != int(cuenta[id]):
				return "El informe no suma bien las partidas por " + String(par[1])
		if esperado.get("armas", false):
			for id: StringName in par[2]:
				if not cuenta.has(String(id)):
					return "Ninguna partida usó " + String(id)
	if esperado.get("inmortal", false):
		for partida: Dictionary in informe["partidas"]:
			if not partida["victoria"]:
				return "Una partida corta inmortal no venció al jefe del sector."
	# V2-4 (`--skin=rotar`): cada partida lleva una skin válida y entre todas recorren las skins.
	if esperado.get("skins", false):
		var vistas: Dictionary = {}
		for partida: Dictionary in informe["partidas"]:
			if not DatosSkins.existe(StringName(str(partida.get("skin", "")))):
				return "Una partida no lleva una skin válida."
			vistas[str(partida["skin"])] = true
		if vistas.size() < mini(DatosSkins.SKINS.size(), informe["partidas"].size()):
			return "Las partidas no recorrieron las skins (%d)." % vistas.size()
	# B-017: cada partida lleva los contratos pedidos (efectivos tras validarlos) y usó de verdad su arma y su habilidad.
	var contratos: int = int(esperado.get("contratos", 0))
	if int(informe.get("contratos", 0)) != contratos:
		return "El informe no coincide con los contratos pedidos."
	for partida: Dictionary in informe["partidas"]:
		if partida.get("contratos", []).size() != contratos:
			return "Una partida no llevó los %d contratos pedidos." % contratos
		if esperado.get("armas", false) and (int(partida.get("ataques", 0)) <= 0 or int(partida.get("habilidades_usadas", 0)) <= 0):
			return "Una partida no usó su arma o su habilidad: " + String(partida.get("arma", "")) + " / " + String(partida.get("habilidad_clase", ""))
	return ""


## Ruta explorar (B-009, B-016): el bot rompe grietas, completa hackeos (comando ejecutado), abre cofres,
## resuelve eventos y cumple algún desafío (intentarlo no basta).
static func exploracion(informe: Dictionary) -> String:
	var secretos: Dictionary = {}
	var desafios: int = 0
	var cumplidos: int = 0
	var comandos: int = 0
	var eventos: int = 0
	for partida: Dictionary in informe["partidas"]:
		for clave: String in partida.get("secretos", {}):
			secretos[clave] = int(secretos.get(clave, 0)) + int(partida["secretos"][clave])
		desafios += partida.get("desafios", []).size()
		for desafio: Dictionary in partida.get("desafios", []):
			cumplidos += int(bool(desafio.get("cumplido", false)))
		comandos += partida.get("comandos", []).size()
		eventos += partida.get("eventos", []).size()
	for clave: String in ["grietas", "terminales", "cofres"]:
		if int(secretos.get(clave, 0)) <= 0:
			return "El bot explorador no registró " + clave
	if eventos <= 0 or informe.get("eventos", {}).is_empty():
		return "El bot explorador no resolvió eventos."
	if desafios <= 0:
		return "El bot explorador no intentó ningún desafío."
	if comandos <= 0:
		return "El bot explorador no completó ningún hackeo."
	if cumplidos <= 0:
		return "El bot explorador no cumplió ningún desafío."
	return ""


## QA final (fase 8Q): informe de UNA partida completa lanzada por tools/qa.sh. `esperado` trae lo pedido
## ({"inmortal", "decisiones", "ruta", "sectores", "clase", "arma", "habilidad_clase", "contratos", "habilidad"}).
## Exige que coincida con lo pedido, sin errores ni salas atascadas, que la partida termine de verdad (victoria con
## los 3 jefes vencidos y su final, o derrota con su causa) y que los totales del informe sumen bien.
static func qa(informe: Dictionary, esperado: Dictionary) -> String:
	var motivo: String = modo(informe, esperado)
	if motivo != "":
		return motivo
	if int(informe.get("sectores", 0)) != int(esperado.get("sectores", DatosZonas.ESCALA.size())):
		return "El informe no coincide con los sectores pedidos."
	if not informe.get("errores", []).is_empty():
		return "La partida registró errores: " + str(informe["errores"][0])
	if not informe.get("salas_atascadas", []).is_empty():
		return "La partida se atascó en una sala."
	var partidas: Array = informe.get("partidas", [])
	if partidas.size() != 1:
		return "Se esperaba exactamente una partida terminada y hay %d." % partidas.size()
	var partida: Dictionary = partidas[0]
	for clave: String in ["clase", "arma", "habilidad_clase"]:
		if esperado.has(clave) and String(partida.get(clave, "")) != String(esperado[clave]):
			return "La partida no usó la %s pedida (%s en vez de %s)." % [clave, partida.get(clave, ""), esperado[clave]]
	if esperado.has("habilidad") and not is_equal_approx(float(informe.get("habilidad", -1.0)), float(esperado["habilidad"])):
		return "El informe no coincide con la habilidad pedida."
	# Revisión 8Q (P2-3): la semilla del informe es la pedida (si no, la partida no es reproducible).
	if esperado.has("semilla") and int(informe.get("semilla", -1)) != int(esperado["semilla"]):
		return "El informe no coincide con la semilla pedida (%s en vez de %s)." % [informe.get("semilla", "—"), esperado["semilla"]]
	var contratos: int = int(esperado.get("contratos", 0))
	if int(informe.get("contratos", -1)) != contratos or partida.get("contratos", []).size() != contratos:
		return "La partida no llevó los %d contratos pedidos." % contratos
	if float(partida.get("tiempo", 0.0)) <= 0.0 or partida.get("salas_bot", []).is_empty():
		return "La partida no registró tiempo ni salas."
	var alcanzada: int = int(partida.get("sala_alcanzada", 0))
	if alcanzada < 1 or alcanzada > DatosZonas.ESCALA.size() * DatosZonas.PASOS.size():
		return "Sala alcanzada fuera de rango: %d." % alcanzada
	if int(partida.get("ataques", 0)) <= 0:
		return "La partida no atacó nunca."
	var inmortal: bool = bool(esperado.get("inmortal", false))
	# Revisión 8Q (P2-3): las inmortales recorren todo el juego: tienen que usar la habilidad de clase.
	if inmortal and int(partida.get("habilidades_usadas", 0)) <= 0:
		return "Una partida inmortal no usó nunca su habilidad (%s)." % partida.get("habilidad_clase", "")
	# Jefes vencidos por id (no basta con contar: tres veces el mismo jefe no es una victoria).
	var vencidos: Dictionary = {}
	for pelea: Dictionary in partida.get("jefes", []):
		if bool(pelea.get("derrotado", false)):
			vencidos[String(pelea.get("id", ""))] = true
		if int(informe.get("jefes", {}).get(String(pelea.get("id", "")), {}).get("peleas", 0)) <= 0:
			return "El informe no suma bien las peleas de jefe."
	# Fase 8R: ninguna pelea de jefe pasa de DatosJefes.PELEA_MAXIMA simulados.
	for pelea: Dictionary in partida.get("jefes", []):
		if float(pelea.get("duracion", 0.0)) > DatosJefes.PELEA_MAXIMA:
			return "Pelea contra %s de %.0f s (tope %.0f s)." % [pelea.get("id", "?"), float(pelea["duracion"]), DatosJefes.PELEA_MAXIMA]
	for id: String in informe.get("frecuencia_exploits", {}):
		if int(informe["frecuencia_exploits"][id]) != int(partida.get("elecciones", {}).get(id, 0)):
			return "El informe no suma bien las elecciones de exploits."
	if inmortal and not partida.get("victoria", false):
		return "Una partida inmortal no llegó al final."
	if partida.get("victoria", false):
		for id: String in DatosZonas.JEFES:
			if not vencidos.has(id):
				return "Victoria sin vencer a los %d jefes distintos (falta %s)." % [DatosZonas.JEFES.size(), id]
		var decisiones: Dictionary = partida.get("decisiones", {})
		var final: String = DatosFinales.final_de(decisiones, int(partida.get("empatia", 0)))
		if decisiones.size() != DatosJefes.DECISIONES.size() or String(partida.get("final", "")) != final:
			return "La victoria no registra sus decisiones o su final."
	elif String(partida.get("muerte", {}).get("causa", "")) == "":
		return "La derrota no registra su causa."
	return ""


## Revisión 8Q (P2-3): cobertura de TODA la tanda de tools/qa.sh (informes y lo pedido, en el mismo orden): entre todas
## las partidas se enfrentan los 10 tipos de enemigo y se visitan todos los tipos de nodo, salen los dos finales, hay al
## menos una victoria sin --inmortal y las inmortales exploradoras (--ruta=explorar), juntas, exploran de verdad
## (`exploracion`: grietas, terminales, cofres, eventos, hackeos y algún desafío cumplido; una sola partida puede no ver
## un cofre o no cumplir un desafío por azar, las cuatro juntas no).
static func qa_agregado(informes: Array, esperados: Array) -> String:
	var tipos: Dictionary = {}
	var finales: Dictionary = {}
	var normales: int = 0
	var exploradoras: Dictionary = {"partidas": [], "eventos": {}}
	for indice: int in range(informes.size()):
		var informe: Dictionary = informes[indice]
		var pedido: Dictionary = esperados[indice] if indice < esperados.size() else {}
		var inmortal: bool = bool(pedido.get("inmortal", informe.get("inmortal", false)))
		if inmortal and String(pedido.get("ruta", informe.get("ruta", "corta"))) == "explorar":
			(exploradoras["partidas"] as Array).append_array(informe.get("partidas", []))
			(exploradoras["eventos"] as Dictionary).merge(informe.get("eventos", {}))
		for partida: Dictionary in informe.get("partidas", []):
			for id: String in partida.get("enfrentados", []):
				tipos[id] = true
			if bool(partida.get("victoria", false)):
				finales[String(partida.get("final", ""))] = true
				normales += int(not inmortal)
	for id: String in DatosZonas.COSTES:
		if not tipos.has(id):
			return "Ninguna partida de la QA enfrentó al enemigo " + id
	var nodos: String = tipos_nodo(informes)
	if nodos != "":
		return nodos
	for final: String in ["a", "b"]:
		if not finales.has(final):
			return "Ninguna partida de la QA llegó al final " + final.to_upper()
	if normales < 1:
		return "Ninguna partida normal (sin --inmortal) de la QA ganó."
	if not (exploradoras["partidas"] as Array).is_empty():
		var explorado: String = exploracion(exploradoras)
		if explorado != "":
			return "Inmortales exploradoras de la QA: " + explorado
	return ""


## V2-3: suma de las partidas: armas equipadas por rareza, módulos y legendarios equipados, efectos que saltaron,
## compras por tipo (tienda y comerciante), consumibles usados y veces que salió el comerciante.
static func firmware_global(partidas: Array) -> Dictionary:
	var total: Dictionary = {"equipadas": {}, "modulos": {}, "legendarios": {}, "efectos": {}, "compras_tienda": {}, "compras_comerciante": {},
		"consumibles": {}, "caidas": {}, "comerciantes": 0,
		# V2.2: armas recogidas por fuente (cofre, jefe, élite, tienda, soltada...) y cambios entre las dos ranuras.
		"recogidas": {}, "cambios": 0}
	for partida: Variant in partidas:
		var informe: Dictionary = (partida as Dictionary).get("informe_armas", {})
		for clave: String in total:
			if clave in ["comerciantes", "cambios"]:
				total[clave] = int(total[clave]) + int(informe.get(clave, 0))
				continue
			var tabla: Dictionary = total[clave]
			for id: Variant in informe.get(clave, {}):
				tabla[String(id)] = int(tabla.get(String(id), 0)) + int(informe[clave][id])
	return total


## V2-3 (tanda «firmware» del check): entre todas las partidas se equiparon los 10 módulos y los 6 legendarios, se
## usaron los 4 consumibles y salió (y se visitó) el comerciante; el informe global suma bien lo de cada partida.
static func firmware(informe: Dictionary) -> String:
	var global: Dictionary = informe.get("firmware", {})
	var suma: Dictionary = firmware_global(informe.get("partidas", []))
	for clave: String in ["equipadas", "modulos", "legendarios", "consumibles", "compras_tienda", "compras_comerciante"]:
		for id: Variant in suma.get(clave, {}):
			if int(global.get(clave, {}).get(String(id), -1)) != int(suma[clave][id]):
				return "El informe no suma bien %s/%s" % [clave, id]
	for id: StringName in DatosRarezasArma.MODULOS:
		if int(global.get("modulos", {}).get(String(id), 0)) <= 0:
			return "Ninguna partida equipó el módulo " + String(id)
	for id: StringName in DatosRarezasArma.LEGENDARIOS:
		if int(global.get("legendarios", {}).get(String(id), 0)) <= 0:
			return "Ninguna partida equipó el legendario " + String(id)
	for id: StringName in DatosConsumibles.IDS:
		if int(global.get("consumibles", {}).get(String(id), 0)) <= 0:
			return "Ninguna partida usó el consumible " + String(id)
	if int(global.get("comerciantes", 0)) <= 0 or global.get("compras_comerciante", {}).is_empty():
		return "Ninguna partida vio (y le compró) al comerciante PROXY"
	return ""


## El informe dice el mismo modo con el que se lanzó el bot.
static func modo(informe: Dictionary, esperado: Dictionary) -> String:
	if bool(informe.get("inmortal", false)) != bool(esperado.get("inmortal", false)):
		return "El informe no coincide con el modo inmortal pedido."
	if bool(informe.get("revivir", {}).get("solicitado", false)) != bool(esperado.get("revivir", false)):
		return "El informe no coincide con el modo revivir pedido."
	if esperado.has("decisiones") and Array(informe.get("politicas", [])) != Array(esperado["decisiones"]):
		return "El informe no coincide con las políticas de decisión pedidas."
	if String(informe.get("ruta", "corta")) != String(esperado.get("ruta", "corta")):
		return "El informe no coincide con la ruta pedida."
	return ""


## Entre todos los informes se visitan todos los tipos de nodo del mapa; cada informe suma bien sus partidas.
static func tipos_nodo(informes: Array) -> String:
	var vistos: Dictionary = {}
	for informe: Dictionary in informes:
		var suma: Dictionary = {}
		for partida: Dictionary in informe.get("partidas", []):
			for tipo: String in partida.get("recorrido", {}):
				suma[tipo] = int(suma.get(tipo, 0)) + int(partida["recorrido"][tipo])
		var total: Dictionary = informe.get("nodos_por_tipo", {})
		for tipo: String in suma:
			if int(total.get(tipo, -1)) != int(suma[tipo]):
				return "El informe no suma bien los nodos de tipo " + tipo
		for tipo: String in total:
			vistos[tipo] = true
	for tipo: StringName in DatosMapa.TIPOS:
		if not vistos.has(String(tipo)):
			return "Ningún bot visitó un nodo de tipo " + String(tipo)
	return ""
