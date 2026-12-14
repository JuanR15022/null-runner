class_name DatosInventarioVoces
extends RefCounted

## V2.6: inventario de líneas con voz posible. Recorre los datos reales del juego (guiones de cine, jefes, diálogos del hub,
## decisiones, finales, eventos y gc) con la MISMA regla que usa el juego para pedir una voz (DatosVoces.clave_de_paso), así
## que la clave de cada entrada es la que llegará a Sonido.reproducir_voz. Lo usan tools/voces/inventario.gd (escribe
## logs/voces_inventario.json para el generador de voces) y tests/test_voces.gd. Usa autoloads: cargarlo con load() en
## scripts -s, después del arranque.
##
## Cada línea: {clave, personaje, contexto, texto_es, caracteres}. Las líneas con formato (%d, %s, {n}, args) van aparte en
## `con_formato`: nunca tienen archivo. Una clave sale una sola vez (la primera que se encuentra).
## Contextos: intro, jefe, final_a, final_b, final_c, epilogo, coda, poscreditos, escena_extra, hub, decision, evento,
## comerciante, muerte.
##
## NO incluye (se muestran con Dialogo y sonarían si hubiera archivo, pero no se inventarían): avisos y cofres de exploración
## («sistema»/«terminal»/«archivo»: BOVEDA_*, ALTAR_*, CMD_*, SERIE_*, fragmentos de lore), el mirador, el rescate de
## personajes y NPC_MUDANZA (la misma clave la dicen varios NPC), ni títulos, carteles, créditos y «MUERTE_FRASE_*».

const CONTEXTOS: Array[String] = ["intro", "jefe", "final_a", "final_b", "final_c", "epilogo", "coda", "poscreditos",
	"escena_extra", "hub", "decision", "evento", "comerciante", "muerte"]


## {"lineas": Array[Dictionary], "con_formato": Array[Dictionary], "resumen": {...}}.
static func construir() -> Dictionary:
	var acumulado: Dictionary = {"lineas": [], "con_formato": [], "vistas": {}}
	var todos: Dictionary = {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": true, "cartero": true, "copias": 3}
	# Intro y jefes.
	_guion(GuionesCine.intro(), "intro", acumulado)
	for id: StringName in DatosZonas.JEFES:
		for segunda: int in [0, 1]:
			_guion(GuionesCine.jefe(id, "presentacion", segunda), "jefe", acumulado)
		_guion(GuionesCine.jefe(id, "muerte", 0), "jefe", acumulado)
		for fase: int in DatosDialogos.JEFES[id]["fases"]:
			_guion(_como_guion(DatosDialogos.JEFES[id]["fases"][fase]), "jefe", acumulado)
	# Finales (todas las variantes de decisiones), epílogos, escena extra del Archivo, coda y poscréditos.
	for final: String in DatosFinales.FINALES:
		for bit: String in ["liberar", "absorber"]:
			for boveda: String in ["copiar", "quemar"]:
				var decisiones: Dictionary = {"bit": bit, "boveda": boveda}
				_guion(GuionesCine.final(final, decisiones), "final_" + final, acumulado)
				_guion(GuionesCine.final(final, decisiones, todos), "final_" + final, acumulado)
	_guion(GuionesCine.final("c", {}, {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": true, "cartero": false}), "final_c", acumulado)
	_guion(GuionesCine.final("c", {}, {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": false, "cartero": false}), "final_c", acumulado)
	_guion(GuionesCine.creditos(true, true), "escena_extra", acumulado)
	_guion(GuionesCine.coda(), "coda", acumulado)
	_guion(GuionesCine.poscreditos(todos), "poscreditos", acumulado)
	# Hub: rotación de cada NPC, líneas tras un final y aviso de zonas nuevas de ECO.
	for npc: StringName in DatosDialogos.HUB:
		for clave: String in DatosDialogos.HUB[npc]:
			_dialogo(npc, clave, "hub", acumulado)
	for npc: StringName in DatosFinales.HUB_TRAS_FINAL:
		for final: String in DatosFinales.HUB_TRAS_FINAL[npc]:
			for clave: String in DatosFinales.HUB_TRAS_FINAL[npc][final]:
				_dialogo(npc, clave, "hub", acumulado)
	for zona: StringName in DatosHub.ZONAS:
		_dialogo(&"eco", "HUB_ECO_" + String(zona).to_upper(), "hub", acumulado)
	# Decisiones: previos (también el de «segunda partida» y el del final C), respuestas.
	for id: StringName in DatosDialogos.DECISIONES:
		var datos: Dictionary = DatosDialogos.DECISIONES[id]
		_guion(_como_guion(datos["previo"]), "decision", acumulado)
		for opcion: StringName in datos["respuestas"]:
			_guion(_como_guion(datos["respuestas"][opcion]), "decision", acumulado)
	for id: StringName in DatosDialogos.DECISIONES_SEGUNDA:
		_guion(_como_guion(DatosDialogos.DECISIONES_SEGUNDA[id]), "decision", acumulado)
	_dialogo(&"sistema", DatosFinales.PREVIO_C, "decision", acumulado)
	# Comerciante y eventos raros.
	for clave: String in DatosDialogos.COMERCIANTE:
		_dialogo(&"proxy", clave, "comerciante", acumulado)
	for id: StringName in DatosEventos.EVENTOS:
		var evento: Dictionary = DatosEventos.EVENTOS[id]
		var quien: StringName = evento["quien"]
		for lista: String in ["intro", "intro_2"]:
			for clave: String in evento.get(lista, []):
				_dialogo(quien, clave, "evento", acumulado)
		for opcion: Dictionary in evento["opciones"]:
			for resultado: Dictionary in opcion["resultados"]:
				_dialogo(quien, String(resultado["texto"]), "evento", acumulado)
	_dialogo(&"luci", "EVT_RADIO_LUCI", "evento", acumulado)
	# Pantalla de muerte: las líneas de gc.
	for clave: String in DatosFinales.GC_PARTIDAS.values():
		_paso({"t": "susurro", "texto": clave}, "muerte", acumulado)
	acumulado["resumen"] = _resumen(acumulado["lineas"])
	return {"lineas": acumulado["lineas"], "con_formato": acumulado["con_formato"], "resumen": acumulado["resumen"]}


## Texto en español de una clave (sin formatear), sea cual sea el idioma activo.
static func texto_es(clave: String) -> String:
	var traduccion: Translation = TranslationServer.get_translation_object("es")
	if traduccion != null:
		var mensaje: String = String(traduccion.get_message(StringName(clave)))
		if mensaje != "":
			return mensaje
	return clave


## Claves de las líneas (para pruebas).
static func claves(inventario: Dictionary) -> Array[String]:
	var lista: Array[String] = []
	for fila: Dictionary in inventario["lineas"]:
		lista.append(String(fila["clave"]))
	return lista


static func _como_guion(lista: Array) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = []
	for linea: Dictionary in lista:
		if linea.has("texto"):
			pasos.append({"t": "linea", "quien": linea["quien"], "texto": linea["texto"]})
	return pasos


static func _dialogo(quien: StringName, clave: String, contexto: String, acumulado: Dictionary) -> void:
	_paso({"t": "linea", "quien": quien, "texto": clave}, contexto, acumulado)


static func _guion(pasos: Array, contexto: String, acumulado: Dictionary) -> void:
	for paso: Dictionary in pasos:
		_paso(paso, contexto, acumulado)


static func _paso(paso: Dictionary, contexto: String, acumulado: Dictionary) -> void:
	var tipo: String = String(paso.get("t", "linea"))
	if not tipo in DatosVoces.TIPOS_HABLADOS or not paso.has("texto") or not bool(paso.get("voz", true)):
		return
	var clave: String = String(paso["texto"])
	var vistas: Dictionary = acumulado["vistas"]
	if clave == "" or vistas.has(clave):
		return
	vistas[clave] = true
	var texto: String = texto_es(clave)
	var personaje: String = String(paso.get("quien", &"terminal" if tipo == "terminal" else &"gc"))
	if tipo == "susurro":
		personaje = "gc"
	var fila: Dictionary = {"clave": clave, "personaje": personaje, "contexto": "epilogo" if clave.begins_with("EPI_") else contexto,
		"texto_es": texto, "caracteres": texto.length()}
	if DatosVoces.clave_de_paso(paso, texto) == "":
		(acumulado["con_formato"] as Array).append(fila)
	else:
		(acumulado["lineas"] as Array).append(fila)


## Líneas y caracteres por contexto y por personaje.
static func _resumen(lineas: Array) -> Dictionary:
	var por_contexto: Dictionary = {}
	var por_personaje: Dictionary = {}
	for fila: Dictionary in lineas:
		for par: Array in [[por_contexto, fila["contexto"]], [por_personaje, fila["personaje"]]]:
			var tabla: Dictionary = par[0]
			var datos: Dictionary = tabla.get_or_add(par[1], {"lineas": 0, "caracteres": 0})
			datos["lineas"] = int(datos["lineas"]) + 1
			datos["caracteres"] = int(datos["caracteres"]) + int(fila["caracteres"])
	return {"por_contexto": por_contexto, "por_personaje": por_personaje}
