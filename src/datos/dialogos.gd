class_name DatosDialogos
extends RefCounted

## Guiones como datos (docs/GUION.md). Cada paso: {"quien": id de PERSONAJES, "texto": clave} o
## {"opciones": [{"id", "texto", "bloqueo"?}]}. La lógica vive en src/ui/dialogo.gd y src/cine/.

const PERSONAJES: Dictionary[StringName, Dictionary] = {
	&"null": {"nombre": "PJ_NULL", "color": Color("#29f0ff")},
	&"eco": {"nombre": "PJ_ECO", "color": Color("#8fd3ff")},
	&"parche": {"nombre": "PJ_PARCHE", "color": Color("#ffd23c")},
	&"luci": {"nombre": "PJ_LUCI", "color": Color("#ff6fd8")},
	&"bit": {"nombre": "PJ_BIT", "color": Color("#b6ff3c")},
	&"arconte": {"nombre": "PJ_ARCONTE", "color": Color("#ff3b5c")},
	&"cerbero": {"nombre": "PJ_CERBERO", "color": Color("#ff9a3c")},
	&"archivista": {"nombre": "PJ_ARCHIVISTA", "color": Color("#c49bff")},
	&"terminal": {"nombre": "PJ_TERMINAL", "color": Color("#5dff8a")},
	&"sistema": {"nombre": "PJ_SISTEMA", "color": Color("#e8f1ff")},
	&"archivo": {"nombre": "PJ_ARCHIVO", "color": Color("#29f0ff")},
	&"auditor": {"nombre": "PJ_AUDITOR", "color": Color("#ffb02e")},
	&"cartero": {"nombre": "PJ_CARTERO", "color": Color("#ffd28a")},
	&"abuela_cobol": {"nombre": "PJ_ABUELA_COBOL", "color": Color("#9fe3b0")},
	&"cuatro_cero_cuatro": {"nombre": "PJ_404", "color": Color("#b0b8c8")},
	&"kernel_panico": {"nombre": "PJ_KERNEL_PANICO", "color": Color("#ff7a5c")},
	# V2-3: comerciante ambulante.
	&"proxy": {"nombre": "PJ_PROXY", "color": Color("#7dffb0")},
	# V2.2: la presencia que recoge lo borrado y la voz de la red de arriba (sin retrato: recuadro con inicial).
	&"gc": {"nombre": "PJ_GC", "color": Color("#8a7dff")},
	&"tesela": {"nombre": "PJ_TESELA", "color": Color("#e8e8ff")},
}

## V2-3: líneas del comerciante PROXY (humor seco; rota una por visita).
const COMERCIANTE: Array[String] = ["PROXY_1", "PROXY_2", "PROXY_3"]

## Hub: un diálogo nuevo por visita; el último se repite.
const HUB: Dictionary[StringName, Array] = {
	&"eco": ["ECO_1", "ECO_2", "ECO_3", "ECO_4", "ECO_5", "ECO_6"],
	&"parche": ["PARCHE_1", "PARCHE_2", "PARCHE_3", "PARCHE_4", "PARCHE_5"],
	&"luci": ["LUCI_1", "LUCI_2", "LUCI_3", "LUCI_4", "LUCI_5"],
	&"bit": ["BIT_1", "BIT_2", "BIT_3"],
	# NPC escondidos ya mudados al hub (GDD §14.4): diálogos por partes.
	&"cartero": ["CARTERO_1", "CARTERO_2", "CARTERO_3", "CARTERO_4", "CARTERO_5"],
	&"abuela_cobol": ["ABUELA_1", "ABUELA_2", "ABUELA_3", "ABUELA_4", "ABUELA_5"],
	&"cuatro_cero_cuatro": ["CUATRO_1", "CUATRO_2", "CUATRO_3", "CUATRO_4"],
	&"kernel_panico": ["KERNEL_1", "KERNEL_2", "KERNEL_3", "KERNEL_4", "KERNEL_5"],
}
const RADIO_HABLAR: float = 26.0

## Decisiones (GUION §3): texto previo, opciones y respuesta de cada opción.
const DECISIONES: Dictionary[StringName, Dictionary] = {
	&"bit": {
		"previo": [{"quien": &"bit", "texto": "DEC1_1"}, {"quien": &"sistema", "texto": "DEC1_2"}],
		"opciones": {&"liberar": "DEC1_A", &"absorber": "DEC1_B"},
		"respuestas": {
			&"liberar": [{"quien": &"null", "texto": "DEC1_A_1"}],
			&"absorber": [{"quien": &"bit", "texto": "DEC1_B_1"}, {"quien": &"sistema", "texto": "DEC1_B_2"}, {"quien": &"null", "texto": "DEC1_B_3"}],
		},
	},
	&"boveda": {
		"previo": [{"quien": &"sistema", "texto": "DEC2_1"}, {"quien": &"eco", "texto": "DEC2_2"}],
		"opciones": {&"copiar": "DEC2_A", &"quemar": "DEC2_B"},
		"respuestas": {
			&"copiar": [{"quien": &"null", "texto": "DEC2_A_1"}],
			&"quemar": [{"quien": &"null", "texto": "DEC2_B_1"}, {"quien": &"eco", "texto": "DEC2_B_2"}],
		},
	},
	&"trono": {
		"previo": [{"quien": &"arconte", "texto": "DEC3_1"}],
		"opciones": {&"abrir": "DEC3_A", &"tomar": "DEC3_B"},
		"respuestas": {&"abrir": [], &"tomar": [], &"restaurar": []},
	},
}
## Efecto de cada opción en los contadores de la partida (GDD §3).
const EMPATIA: Array[StringName] = [&"liberar", &"copiar"]
const CONTROL: Array[StringName] = [&"absorber", &"quemar"]
## Opción que exige Empatía ≥ 1 y texto que la tacha.
const REQUIERE_EMPATIA: StringName = &"abrir"
const BLOQUEO_TEXTO: String = "DEC3_BLOQUEADA"
const ABSORBER_DANO: float = 0.2

## Líneas de los jefes. "presentacion" se muestra al iniciar la pelea; "fases" al cruzar umbrales; "muerte" al caer.
const JEFES: Dictionary[StringName, Dictionary] = {
	&"cerbero": {
		"presentacion": [
			{"quien": &"cerbero", "texto": "JEFE1_1"}, {"quien": &"cerbero", "texto": "JEFE1_2"}, {"quien": &"cerbero", "texto": "JEFE1_3"},
			{"quien": &"null", "texto": "JEFE1_4"}, {"quien": &"cerbero", "texto": "JEFE1_5"}, {"quien": &"cerbero", "texto": "JEFE1_6"},
			{"quien": &"cerbero", "texto": "JEFE1_7"},
		],
		"fases": {},
		"muerte": [{"quien": &"cerbero", "texto": "JEFE1_MUERE_1"}, {"quien": &"cerbero", "texto": "JEFE1_MUERE_2"}, {"quien": &"cerbero", "texto": "JEFE1_MUERE_3"}],
	},
	&"archivista": {
		"presentacion": [{"quien": &"archivista", "texto": "JEFE2_1"}, {"quien": &"null", "texto": "JEFE2_2"}, {"quien": &"archivista", "texto": "JEFE2_3"}],
		"fases": {},
		"muerte": [{"quien": &"archivista", "texto": "JEFE2_MUERE_1"}, {"quien": &"archivista", "texto": "JEFE2_MUERE_2"}],
	},
	&"arconte": {
		"presentacion": [{"quien": &"arconte", "texto": "JEFE3_1"}, {"quien": &"null", "texto": "JEFE3_2"}, {"quien": &"arconte", "texto": "JEFE3_3"}],
		"fases": {2: [{"quien": &"arconte", "texto": "JEFE3_FASE2"}], 3: [{"quien": &"arconte", "texto": "JEFE3_FASE3"}]},
		"muerte": [{"quien": &"arconte", "texto": "JEFE3_MUERE_1"}],
	},
}

## V2.2: «segunda partida» (ya se vio un final). Presentaciones de jefe con doble lectura y el previo de BIT con su firma.
const JEFES_SEGUNDA: Dictionary[StringName, Dictionary] = {
	&"cerbero": {"presentacion": [
		{"quien": &"cerbero", "texto": "JEFE1_1"}, {"quien": &"cerbero", "texto": "JEFE1_S_1"}, {"quien": &"cerbero", "texto": "JEFE1_S_2"},
		{"quien": &"null", "texto": "JEFE_S_QUIEN"}, {"quien": &"cerbero", "texto": "JEFE1_6"}, {"quien": &"cerbero", "texto": "JEFE1_7"},
	]},
	&"archivista": {"presentacion": [
		{"quien": &"archivista", "texto": "JEFE2_S_1"}, {"quien": &"null", "texto": "JEFE_S_QUIEN"}, {"quien": &"archivista", "texto": "JEFE2_S_2"},
	]},
	&"arconte": {"presentacion": [
		{"quien": &"arconte", "texto": "JEFE3_S_1"}, {"quien": &"null", "texto": "JEFE3_S_2"}, {"quien": &"arconte", "texto": "JEFE3_S_3"},
	]},
}
const DECISIONES_SEGUNDA: Dictionary[StringName, Array] = {
	&"bit": [{"quien": &"bit", "texto": "DEC1_1"}, {"quien": &"sistema", "texto": "DEC1_2_S"}],
}

const MUERTE_FRASES: Array[String] =["MUERTE_FRASE_1", "MUERTE_FRASE_2", "MUERTE_FRASE_3", "MUERTE_FRASE_4"]
## Carteles de la primera sala de la primera partida: clave y posición en tiles desde la entrada.
const TUTORIAL: Dictionary[String, Vector2i] = {
	"TUTORIAL_MOVER": Vector2i(2, -2), "TUTORIAL_ATACAR": Vector2i(2, 0),
	"TUTORIAL_DASH": Vector2i(2, 2), "TUTORIAL_HABILIDAD": Vector2i(2, 4),
}
const CREDITOS: Array[String] = ["CREDITOS_TITULO", "CREDITOS_1", "CREDITOS_2", "CREDITOS_3"]
## Créditos especiales al ganar con 3 contratos y escena extra con los 24 fragmentos.
## Fase 6: resumen de CREDITS.md en los créditos del menú principal.
const CREDITOS_MENU: Array[String] = ["CREDITOS_ARTE", "CREDITOS_AUDIO", "CREDITOS_MOTOR", "CREDITOS_GRACIAS"]
const CREDITOS_CONTRATOS: Array[String] = ["CREDITOS_CONTRATOS_1", "CREDITOS_CONTRATOS_2"]
const ESCENA_EXTRA: Array[String] = ["ESCENA_EXTRA_1", "ESCENA_EXTRA_2", "ESCENA_EXTRA_3"]

## Artefactos que BIT puede regalar al empezar cada partida.
const REGALOS_BIT: Array[StringName] = [&"ventilador", &"bateria", &"copia_seguridad", &"disco_rayado"]

## Ritmo del texto.
const LETRA: float = 0.025
const ESPERA_LINEA: float = 1.4
## Cinemáticas (fase 6): alto de las bandas de cine y lado del retrato grande de presentación (px de pantalla).
const CINE_BANDA: float = 64.0
## V2.2: alto de la caja de la terminal de las cinemáticas (cabe un bloque de terminal a 150 % de texto en 1280×720).
const TERMINAL_ALTO: float = 330.0
const CINE_RETRATO: float = 320.0
const SALTAR_MANTENER: float = 0.8
## Durante los primeros segundos de cada línea el ataque (y el clic) no la avanzan.
const IGNORAR_ATAQUE: float = 0.3


## Efecto persistente en la partida de absorber a BIT (+20 % de daño).
static func aplicar(estadisticas: Estadisticas) -> void:
	if String(Juego.partida.get("decisiones", {}).get("bit", "")) == "absorber":
		estadisticas.modificar(&"absorber", &"dano", 0.0, 1.0, ABSORBER_DANO)


## Clave del diálogo que toca para un NPC según las visitas guardadas (el último se repite).
static func parte_hub(npc: StringName, historia: Dictionary) -> String:
	var partes: Array = HUB[npc]
	var vistos: int = int(historia.get("dialogos_vistos", {}).get(String(npc), 0))
	return partes[mini(vistos, partes.size() - 1)]


## Registra una visita al NPC. Devuelve la clave mostrada. V2.2: con `meta` y un final visto, las primeras visitas tras
## ese final dicen sus líneas propias (DatosFinales.HUB_TRAS_FINAL) sin avanzar la rotación de siempre.
static func visitar_hub(npc: StringName, historia: Dictionary, meta: Dictionary = {}) -> String:
	var tras_final: String = DatosFinales.linea_hub(npc, historia, meta)
	if tras_final != "":
		DatosFinales.registrar_linea_hub(npc, historia, meta)
		return tras_final
	var clave: String = parte_hub(npc, historia)
	var vistos: Dictionary = historia.get_or_add("dialogos_vistos", {})
	vistos[String(npc)] = mini(int(vistos.get(String(npc), 0)) + 1, HUB[npc].size())
	return clave


## Líneas de un jefe en un momento; en «segunda partida» (ya se vio un final) la variante si la hay.
static func lineas_jefe(id: StringName, momento: String, segunda: bool = false) -> Array:
	if segunda and JEFES_SEGUNDA.has(id) and JEFES_SEGUNDA[id].has(momento):
		return JEFES_SEGUNDA[id][momento]
	return JEFES[id][momento]


## Pasos del diálogo de una decisión, con la opción bloqueada si no hay Empatía.
## V2.2: `contexto` opcional: "segunda" (ya se vio un final: previo con doble lectura) y "c" (DatosFinales.estado: el trono
## suma la tercera opción, abierta o «???» tachada con su motivo). Sin contexto, como siempre.
static func pasos_decision(id: StringName, empatia: int, contexto: Dictionary = {}) -> Array[Dictionary]:
	var datos: Dictionary = DECISIONES[id]
	var pasos: Array[Dictionary] = []
	pasos.assign(DECISIONES_SEGUNDA[id] if contexto.get("segunda", false) and DECISIONES_SEGUNDA.has(id) else datos["previo"])
	var opciones: Array[Dictionary] = []
	for opcion: StringName in datos["opciones"]:
		var fila: Dictionary = {"id": opcion, "texto": datos["opciones"][opcion]}
		if opcion == REQUIERE_EMPATIA and empatia <= 0:
			fila["bloqueo"] = BLOQUEO_TEXTO
		opciones.append(fila)
	if id == &"trono" and contexto.has("c"):
		var estado_c: Dictionary = contexto["c"]
		if estado_c.get("disponible", false):
			pasos.append({"quien": &"sistema", "texto": DatosFinales.PREVIO_C})
		opciones.append(DatosFinales.fila_opcion(estado_c))
	pasos.append({"opciones": opciones})
	return pasos


## Todas las claves de texto que usan los datos de historia (para la prueba de textos).
static func claves() -> Array[String]:
	var lista: Array[String] = []
	for id: StringName in PERSONAJES:
		lista.append(PERSONAJES[id]["nombre"])
	for npc: StringName in HUB:
		lista.append_array(HUB[npc])
	lista.append_array(COMERCIANTE)
	for id: StringName in DECISIONES:
		var datos: Dictionary = DECISIONES[id]
		lista.append_array(_textos(datos["previo"]))
		for opcion: StringName in datos["opciones"]:
			lista.append(datos["opciones"][opcion])
			lista.append_array(_textos(datos["respuestas"][opcion]))
	lista.append(BLOQUEO_TEXTO)
	for id: StringName in JEFES:
		lista.append_array(_textos(JEFES[id]["presentacion"]))
		lista.append_array(_textos(JEFES[id]["muerte"]))
		for fase: int in JEFES[id]["fases"]:
			lista.append_array(_textos(JEFES[id]["fases"][fase]))
	for id: StringName in JEFES_SEGUNDA:
		for momento: String in JEFES_SEGUNDA[id]:
			lista.append_array(_textos(JEFES_SEGUNDA[id][momento]))
	for id: StringName in DECISIONES_SEGUNDA:
		lista.append_array(_textos(DECISIONES_SEGUNDA[id]))
	lista.append_array(MUERTE_FRASES)
	lista.append_array(TUTORIAL.keys())
	lista.append_array(CREDITOS)
	lista.append_array(DatosFinales.claves())
	return lista


static func _textos(pasos: Array) -> Array[String]:
	var lista: Array[String] = []
	for paso: Dictionary in pasos:
		lista.append(paso["texto"])
	return lista
