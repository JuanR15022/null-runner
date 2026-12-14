class_name DatosLore
extends RefCounted

## Lore escondido (GDD §14.4): 24 fragmentos de memoria en 4 series de 6 y los 4 NPCs escondidos.
## El texto de cada fragmento es la clave LORE_<ID>; el de cada serie, SERIE_<SERIE>.

const SERIES: Dictionary[StringName, Array] = {
	&"diario": [&"diario_1", &"diario_2", &"diario_3", &"diario_4", &"diario_5", &"diario_6"],
	&"actas": [&"actas_1", &"actas_2", &"actas_3", &"actas_4", &"actas_5", &"actas_6"],
	&"recuerdos": [&"recuerdos_1", &"recuerdos_2", &"recuerdos_3", &"recuerdos_4", &"recuerdos_5", &"recuerdos_6"],
	&"registros": [&"registros_1", &"registros_2", &"registros_3", &"registros_4", &"registros_5", &"registros_6"],
}
## Premio de cada serie completa (lo canjea el hub de la fase X2; aquí queda registrado).
const PREMIOS_SERIE: Dictionary[StringName, StringName] = {
	&"diario": &"artefacto_inicial", &"actas": &"contrato_nuevo", &"recuerdos": &"color_visor", &"registros": &"retirada_extra",
}

## NPCs escondidos: se encuentran en eventos y cámaras; con 2 encuentros se mudan al hub y abren un servicio.
const NPCS: Dictionary[StringName, Dictionary] = {
	&"cartero": {"evento": &"el_cartero", "servicio": &"encargos"},
	&"abuela_cobol": {"evento": &"abuela_cobol", "servicio": &"variantes"},
	&"cuatro_cero_cuatro": {"evento": &"cuatro_cero_cuatro", "servicio": &"sala_espejos"},
	&"kernel_panico": {"evento": &"kernel_panic", "servicio": &"contratos"},
}
const ENCUENTROS_MUDANZA: int = 2


static func todos() -> Array[StringName]:
	var lista: Array[StringName] = []
	for serie: StringName in SERIES:
		lista.append_array(SERIES[serie])
	return lista


static func serie_de(id: StringName) -> StringName:
	for serie: StringName in SERIES:
		if id in SERIES[serie]:
			return serie
	return &""


static func clave(id: StringName) -> String:
	return "LORE_" + String(id).to_upper()


## Fragmento nuevo al azar (sin duplicados hasta tenerlos todos); &"" si ya están los 24.
## V2.2: tras ver un final, mientras falte alguno de la serie clave (DatosFinales.SERIE_CLAVE, el origen) sale de ella:
## así el final verdadero se alcanza en 2–3 partidas sin depender de la suerte. `meta` vacía = la del juego.
static func siguiente(historia: Dictionary, rng: RandomNumberGenerator, meta: Dictionary = {}) -> StringName:
	var tenidos: Array = historia.get("fragmentos", [])
	var faltan: Array[StringName] = []
	for id: StringName in todos():
		if not String(id) in tenidos:
			faltan.append(id)
	if meta.is_empty():
		meta = _meta_juego()
	if DatosFinales.visto_alguno(meta):
		var de_serie: Array[StringName] = []
		for id: StringName in SERIES[DatosFinales.SERIE_CLAVE]:
			if id in faltan:
				de_serie.append(id)
		if not de_serie.is_empty():
			faltan = de_serie
	return &"" if faltan.is_empty() else faltan[rng.randi_range(0, faltan.size() - 1)]


## La meta del juego sin depender del autoload al compilar (mismo patrón que DatosCodigos.visible).
static func _meta_juego() -> Dictionary:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null or arbol.root == null:
		return {}
	var juego: Node = arbol.root.get_node_or_null(^"Juego")
	var meta: Variant = juego.get(&"meta") if juego != null else null
	return meta if meta is Dictionary else {}


## Registra un fragmento. Devuelve la serie que se completó con él (&"" si ninguna).
static func obtener(historia: Dictionary, id: StringName) -> StringName:
	var tenidos: Array = historia.get_or_add("fragmentos", [])
	if String(id) in tenidos or not id in todos():
		return &""
	tenidos.append(String(id))
	var serie: StringName = serie_de(id)
	for otro: StringName in SERIES[serie]:
		if not String(otro) in tenidos:
			return &""
	var series: Array = historia.get_or_add("series", [])
	if not String(serie) in series:
		series.append(String(serie))
	return serie


## Registra un encuentro con un NPC escondido. Devuelve true si con él se muda al hub.
static func encontrar(historia: Dictionary, npc: StringName) -> bool:
	var encuentros: Dictionary = historia.get_or_add("escondidos", {})
	encuentros[String(npc)] = int(encuentros.get(String(npc), 0)) + 1
	var mudados: Array = historia.get_or_add("escondidos_hub", [])
	if int(encuentros[String(npc)]) >= ENCUENTROS_MUDANZA and not String(npc) in mudados:
		mudados.append(String(npc))
		return true
	return false


static func en_hub(historia: Dictionary, npc: StringName) -> bool:
	# V2.1: en el modo prueba (código secreto) todos los NPC están en el Sótano.
	return DatosCodigos.visible() or String(npc) in historia.get("escondidos_hub", [])
