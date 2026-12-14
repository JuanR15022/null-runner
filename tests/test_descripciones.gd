extends RefCounted

## Fase 8R (revisión 8Q, P3-8): las descripciones visibles de armas, habilidades, exploits (3 niveles), sinergias,
## artefactos, contratos, pactos, desafíos y eventos no llevan números escritos: salen de `src/datos` con marcadores
## que rellena `Descripciones`. Recorre todos los ids en español e inglés y para las tres clases.

## Lista blanca mínima de números que son chiste o decorado, no datos de juego (clave → literales permitidos).
const PERMITIDOS: Dictionary = {
	"EVT_ACTUALIZACION_1": ["3, 2"],
	"EVT_HUEVO_2": ["0x2"], "EVT_HUEVO_B_R": ["0x3"], "EVT_HUEVO_BIEN": ["0x0"], "EVT_HUEVO_MAL": ["0x4"],
	"EVT_RADIO_LUCI": ["0x7"],
	"EVT_CEMENTERIO_1": ["v0.9", "v1.0"],
	"EVT_CRON_1": [],
	"EVT_CRON_B_R": ["00:00"],
	"EVT_404_1": [], "EVT_404_2": ["404"],
	"EVT_KERNEL_1": ["7"],
	"EVT_MERCADO_1": ["dos", "two"], "EVT_HUERFANO_B_R": ["dos", "two"], "EVT_ABUELA_3": ["tres", "three"],
	"EVT_ABUELA_A_R": ["dos", "two"], "EVT_ESPEJO_B_R": ["siete", "seven"], "EVT_FORK_A_R": ["dos", "two"],
	"EVT_FORK_B_R": ["dos", "two"],
}
## Palabras que son números (un «un» o «una» es artículo y no cuenta).
const PALABRAS: Array[String] = ["dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "doble", "triple",
	"mitad", "cuarto", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "double", "triple", "twice",
	"half", "quarter"]


## Todas las claves de descripción visibles que dependen de datos.
static func claves() -> Array[String]:
	var lista: Array[String] = []
	for id: String in DatosExploits.CATALOGO:
		for nivel: int in range(1, DatosExploits.MAXIMO + 1):
			lista.append("DESC_%s_%d" % [id.to_upper(), nivel])
			if id in ["multihilo", "perforar", "rebote"]:
				lista.append("DESC_%s_CAC_%d" % [id.to_upper(), nivel])
	for id: StringName in DatosSinergias.COMBOS:
		lista.append("DESC_" + String(id).to_upper())
	for id: StringName in DatosArtefactos.CATALOGO:
		lista.append("DESC_" + String(id).to_upper())
	for id: StringName in DatosArmas.ARMAS:
		lista.append("DESC_ARMA_" + String(id).to_upper())
	for id: StringName in DatosArmas.HABILIDADES:
		lista.append("DESC_HAB_" + String(id).to_upper())
	for id: StringName in DatosContratos.CONTRATOS:
		lista.append("DESC_CONTRATO_" + String(id).to_upper())
	for id: StringName in DatosSecretos.PACTOS:
		lista.append("PACTO_" + String(id).to_upper())
	for id: String in ["inflacion", "prisa", "fragil", "dash_menos"]:
		lista.append("PACTO_ESTADO_" + id.to_upper())
	for id: StringName in DatosSecretos.REGLAS:
		lista.append("REGLA_" + String(id).to_upper())
	for evento: Dictionary in DatosEventos.EVENTOS.values():
		for clave: String in evento["intro"] + evento.get("intro_2", []):
			lista.append(clave)
		for opcion: Dictionary in evento["opciones"]:
			lista.append(String(opcion["texto"]))
			for resultado: Dictionary in opcion["resultados"]:
				if not String(resultado["texto"]) in lista:
					lista.append(String(resultado["texto"]))
	lista.append_array(["EVT_RADIO_LUCI", "EVT_HUEVO_BIEN", "EVT_HUEVO_MAL"])
	return lista


## Lo que queda de la plantilla al quitar sus marcadores y los literales permitidos de esa clave.
static func sin_marcadores(clave: String, plantilla: String) -> String:
	var marcador: RegEx = RegEx.create_from_string("\\{[a-z_0-9]+\\}")
	var resto: String = marcador.sub(plantilla, "", true)
	for literal: String in PERMITIDOS.get(clave, []):
		resto = resto.replacen(literal, "")
	return resto


func test_ninguna_descripcion_lleva_numeros_escritos(_arbol: SceneTree) -> String:
	var idioma: String = TranslationServer.get_locale()
	var fallos: PackedStringArray = []
	var cifra: RegEx = RegEx.create_from_string("\\d")
	var palabra: RegEx = RegEx.create_from_string("(?i)(?<!\\p{L})(" + "|".join(PALABRAS) + ")(?!\\p{L})")
	var lista: Array[String] = claves()
	for locale: String in ["es", "en"]:
		TranslationServer.set_locale(locale)
		for clave: String in lista:
			var plantilla: String = TranslationServer.translate(clave)
			if plantilla == clave:
				fallos.append("%s (%s): sin texto" % [clave, locale])
				continue
			var resto: String = sin_marcadores(clave, plantilla)
			var suelto: RegExMatch = cifra.search(resto)
			if suelto == null:
				suelto = palabra.search(resto)
			if suelto != null:
				fallos.append("%s (%s): número escrito «%s» en «%s»" % [clave, locale, suelto.get_string(), plantilla])
			for clase: StringName in DatosClases.ORDEN:
				var texto: String = Descripciones.texto(clave, clase)
				if "{" in texto or "}" in texto:
					fallos.append("%s (%s, %s): marcador sin resolver en «%s»" % [clave, locale, clase, texto])
					break
	TranslationServer.set_locale(idioma)
	if fallos.size() > 0:
		return "%d fallos; los primeros: %s" % [fallos.size(), " | ".join(fallos.slice(0, 6))]
	return ""


## Los números que se ven son los de los datos (y los daños, los de la clase con la que se juega).
func test_los_numeros_salen_de_los_datos(_arbol: SceneTree) -> String:
	var idioma: String = TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	var fallos: PackedStringArray = []
	var casos: Array = [
		["DESC_DASH_GOLPE_2", &"rompehielos", DatosArmas.dano_relativo(DatosExploits.valor(&"dash_golpe", 2), &"rompehielos")],
		["DESC_DASH_GOLPE_2", &"script_kiddie", DatosArmas.dano_relativo(DatosExploits.valor(&"dash_golpe", 2), &"script_kiddie")],
		["DESC_TORMENTA_3", &"rootkit", DatosExploits.valor(&"tormenta", 3)],
		["DESC_ARMA_ESCOPETA", &"script_kiddie", float(DatosArmas.ARMAS[&"escopeta"]["dano"])],
		["DESC_ARMA_ESCOPETA", &"script_kiddie", float(DatosArmas.ESCOPETA_PERDIGONES)],
		["DESC_HAB_FORK", &"rompehielos", DatosArmas.dano_habilidad(&"fork")],
		["DESC_HAB_SENUELO", &"rootkit", DatosArmas.dano_habilidad(&"senuelo")],
		["DESC_CONTRATO_RELOJ", &"rootkit", roundf(DatosContratos.RELOJ_LIMITE / 60.0)],
		["DESC_SANGUIJUELA_1", &"rootkit", DatosCombate.ROBO_TOPE * 100.0],
		["EVT_CRON_2", &"rootkit", float(DatosEventos.CRON_MARGEN)],
		["REGLA_HORDA", &"rootkit", float(DatosSecretos.HORDA_EXTRA)],
	]
	for caso: Array in casos:
		var esperado: float = caso[2]
		var numero: String = Descripciones.numero(float(roundi(esperado)) if esperado >= 10.0 else snappedf(esperado, 0.1))
		var texto: String = Descripciones.texto(caso[0], caso[1])
		if not numero in texto:
			fallos.append("%s (%s) no dice %s: «%s»" % [caso[0], caso[1], numero, texto])
	# El daño de un exploit cambia con la clase (es relativo a su arma de base).
	if Descripciones.texto("DESC_DASH_GOLPE_2", &"rompehielos") == Descripciones.texto("DESC_DASH_GOLPE_2", &"script_kiddie"):
		fallos.append("El daño de dash_golpe no cambia con la clase")
	# Probabilidades del evento con azar.
	var fuente: String = Sucesos.texto_opcion(DatosEventos.EVENTOS[&"fuente_entropia"]["opciones"][0])
	if not "55" in fuente or not "×3" in fuente:
		fallos.append("La opción de la fuente no muestra sus probabilidades y premios: «%s»" % fuente)
	TranslationServer.set_locale("en")
	if not "2.5" in Descripciones.texto("DESC_PUERTA_TRASERA_2", &"rootkit") and not "3.5" in Descripciones.texto("DESC_PUERTA_TRASERA_2", &"rootkit"):
		fallos.append("En inglés los decimales llevan punto")
	TranslationServer.set_locale(idioma)
	return "" if fallos.is_empty() else " | ".join(fallos)
