class_name DatosSkins
extends RefCounted

## V2-4: estilos (skins) de NULL. Una skin = paleta que el shader de entidad aplica a la Figura del jugador (cuerpo:
## sombra → luz según el brillo del píxel; acento: los píxeles cian del visor y el circuito), color de luz, estela del dash,
## partículas de golpe y marco del retrato en la HUD. Vale para cualquier clase; se elige por clase (`historia.skin`).
## El visor y la estela del armario se combinan: si se eligió un color que no es el de base, ese manda sobre el de la skin.
## Desbloqueo: comprar con datos en el Armario o por juego ("condicion"); "solo_juego" = no se vende.
## Efectos: "alfa" (translúcida), "hdr" (brillo del acento), "glitch" (desfase RGB, se apaga con «Glitch y destellos»),
## "ciclo" (vueltas de tono por segundo) y "estela_duracion" (factor de la estela del dash).

const POR_DEFECTO: StringName = &"serie"
## Lado del retrato con marco de la HUD y de la vista previa del Armario (px de interfaz).
const RETRATO_HUD: float = 28.0
const VISTA_ARMARIO: Vector2 = Vector2(300, 170)
const VISTA_FIN: Vector2 = Vector2(220, 96)

const SKINS: Dictionary[StringName, Dictionary] = {
	&"serie": {"precio": 0, "cuerpo": Color("#8fa3c8"), "sombra": Color("#1a2347"), "acento": Color("#29f0ff"),
		"luz": Color("#5ff4ff"), "estela": Color("#29f0ff"), "particulas": &"chispas_cian", "marco": Color("#29f0ff")},
	&"terminal_verde": {"precio": 60, "cuerpo": Color("#3d8a52"), "sombra": Color("#06140a"), "acento": Color("#5dff8a"),
		"luz": Color("#7dffa0"), "estela": Color("#5dff8a"), "particulas": &"curar", "marco": Color("#5dff8a")},
	&"magenta_boveda": {"precio": 90, "cuerpo": Color("#9a3fae"), "sombra": Color("#1c0626"), "acento": Color("#ff3bd4"),
		"luz": Color("#ff7be3"), "estela": Color("#ff3bd4"), "particulas": &"corrupcion", "marco": Color("#ff3bd4")},
	&"ambar_nucleo": {"precio": 120, "cuerpo": Color("#b07a32"), "sombra": Color("#24140a"), "acento": Color("#ffb02e"),
		"luz": Color("#ffc76a"), "estela": Color("#ffb02e"), "particulas": &"fuego", "marco": Color("#ffb02e")},
	&"escarcha": {"precio": 150, "cuerpo": Color("#cfe9ff"), "sombra": Color("#2a4a78"), "acento": Color("#e8fbff"),
		"luz": Color("#bfe6ff"), "estela": Color("#9fdcff"), "particulas": &"hielo", "marco": Color("#9fdcff")},
	&"sangre_kernel": {"precio": 200, "cuerpo": Color("#5a1018"), "sombra": Color("#070102"), "acento": Color("#ff3b5c"),
		"luz": Color("#ff5a74"), "estela": Color("#ff3b5c"), "particulas": &"muerte", "marco": Color("#ff3b5c")},
	&"fantasma": {"precio": 400, "cuerpo": Color("#d8e4ff"), "sombra": Color("#3a4670"), "acento": Color("#ffffff"),
		"luz": Color("#dfe8ff"), "estela": Color("#dfe8ff"), "particulas": &"dash", "marco": Color("#dfe8ff"),
		"alfa": 0.55, "estela_duracion": 2.2, "condicion": {"si": "logro", "id": "jefe_sin_dano"}},
	&"oro_root": {"precio": 0, "cuerpo": Color("#d9a92e"), "sombra": Color("#3a2606"), "acento": Color("#fff1a8"),
		"luz": Color("#ffd23c"), "estela": Color("#ffd23c"), "particulas": &"nivel", "marco": Color("#ffd23c"),
		"hdr": 1.9, "solo_juego": true, "condicion": {"si": "final", "final": "b"}},
	&"glitch": {"precio": 380, "cuerpo": Color("#6a74a8"), "sombra": Color("#0c0f24"), "acento": Color("#ff3bd4"),
		"luz": Color("#b47bff"), "estela": Color("#ff3bd4"), "particulas": &"rayo", "marco": Color("#b47bff"),
		"glitch": 1.0, "condicion": {"si": "oleada", "modo": "infinito", "n": 25}},
	&"crt_arcoiris": {"precio": 0, "cuerpo": Color("#ff6f6f"), "sombra": Color("#1a0c24"), "acento": Color("#ffe06f"),
		"luz": Color("#ffffff"), "estela": Color("#ff6fd8"), "particulas": &"nivel", "marco": Color("#ffe06f"),
		"ciclo": 0.08, "solo_juego": true, "condicion": {"si": "logros_todos"}},
}

## Valores por defecto de los efectos de una skin.
const EFECTOS_BASE: Dictionary = {"alfa": 1.0, "hdr": 1.0, "glitch": 0.0, "ciclo": 0.0, "estela_duracion": 1.0}


static func existe(id: StringName) -> bool:
	return SKINS.has(id)


## Fila completa de una skin (con los efectos por defecto). Una desconocida devuelve la de serie.
static func datos(id: StringName) -> Dictionary:
	var fila: Dictionary = EFECTOS_BASE.duplicate()
	fila.merge(SKINS.get(id, SKINS[POR_DEFECTO]), true)
	return fila


## Se vende en el Armario (las de solo juego no).
static func comprable(id: StringName) -> bool:
	return SKINS.has(id) and int(SKINS[id]["precio"]) > 0 and not bool(SKINS[id].get("solo_juego", false))


## Se cumple la condición de juego de la skin (las que no tienen condición, nunca).
static func condicion_cumplida(historia: Dictionary, meta: Dictionary, id: StringName) -> bool:
	if not SKINS.has(id) or not SKINS[id].has("condicion"):
		return false
	var condicion: Dictionary = SKINS[id]["condicion"]
	match String(condicion["si"]):
		"final":
			return String(condicion["final"]) in meta.get("finales", [])
		"logro":
			return String(condicion["id"]) in historia.get("logros", [])
		"oleada":
			return DatosPersonajes.oleada_maxima(meta, String(condicion["modo"])) >= int(condicion["n"])
		"logros_todos":
			var hechos: int = 0
			for logro: StringName in DatosLogros.LOGROS:
				if String(logro) in historia.get("logros", []):
					hechos += 1
			return hechos >= DatosLogros.LOGROS.size()
	return false


static func desbloqueada(historia: Dictionary, meta: Dictionary, id: StringName) -> bool:
	if not SKINS.has(id):
		return false
	# V2.1: en el modo prueba (código secreto) todas las skins están abiertas (sin escribir nada en la historia).
	return id == POR_DEFECTO or DatosCodigos.visible() or String(id) in historia.get("skins", []) or condicion_cumplida(historia, meta, id)


## Compra con datos de la meta (una sola vez; las ya desbloqueadas no se cobran). Devuelve si se compró.
static func comprar(historia: Dictionary, meta: Dictionary, id: StringName) -> bool:
	if not comprable(id) or desbloqueada(historia, meta, id):
		return false
	var precio: int = int(SKINS[id]["precio"])
	if int(meta.get("datos", 0)) < precio:
		return false
	meta["datos"] = int(meta["datos"]) - precio
	historia.get_or_add("skins", []).append(String(id))
	return true


## Equipa la skin para una clase (solo si está desbloqueada).
static func equipar(historia: Dictionary, meta: Dictionary, clase: StringName, id: StringName) -> bool:
	if not DatosClases.CLASES.has(clase) or not desbloqueada(historia, meta, id):
		return false
	var elegidas: Variant = historia.get("skin", {})
	if not elegidas is Dictionary:
		elegidas = {}
		historia["skin"] = elegidas
	(elegidas as Dictionary)[String(clase)] = String(id)
	return true


## Skin equipada de una clase. Un id desconocido, uno que ya no está desbloqueado o un guardado viejo → `serie`.
static func skin_de(historia: Dictionary, clase: StringName, meta: Dictionary = {}) -> StringName:
	var elegidas: Variant = historia.get("skin", {})
	if not elegidas is Dictionary:
		return POR_DEFECTO
	var id: StringName = StringName(str((elegidas as Dictionary).get(String(clase), POR_DEFECTO)))
	if not SKINS.has(id):
		return POR_DEFECTO
	if id != POR_DEFECTO and not DatosCodigos.visible() and not String(id) in historia.get("skins", []) and not condicion_cumplida(historia, meta, id):
		return POR_DEFECTO
	return id


## Deja `historia.skin` solo con clases y skins válidas (al cargar un guardado viejo o tocado a mano).
static func sanear(historia: Dictionary, meta: Dictionary = {}) -> void:
	var elegidas: Variant = historia.get("skin", {})
	var limpias: Dictionary = {}
	if elegidas is Dictionary:
		for clase: Variant in elegidas:
			if DatosClases.CLASES.has(StringName(str(clase))):
				var id: StringName = skin_de(historia, StringName(str(clase)), meta)
				if id != POR_DEFECTO:
					limpias[str(clase)] = String(id)
	historia["skin"] = limpias
	var compradas: Array = []
	for id: Variant in historia.get("skins", []):
		if SKINS.has(StringName(str(id))) and not str(id) in compradas:
			compradas.append(str(id))
	historia["skins"] = compradas


## Color del visor: el elegido en el armario si no es el de base; si no, el acento de la skin.
static func color_visor(historia: Dictionary, clase: StringName, meta: Dictionary = {}) -> Color:
	var propio: String = String(historia.get("cosmeticos", {}).get("visor", "cian"))
	if propio != "cian" and DatosLogros.VISORES.has(propio):
		return DatosLogros.VISORES[propio]
	return datos(skin_de(historia, clase, meta))["acento"]


## Visor elegido en el armario para el shader (transparente si es el de base: entonces manda el acento de la skin).
static func visor_elegido(historia: Dictionary) -> Color:
	var propio: String = String(historia.get("cosmeticos", {}).get("visor", "cian"))
	return DatosLogros.VISORES[propio] if propio != "cian" and DatosLogros.VISORES.has(propio) else Color(0, 0, 0, 0)


## Color de la estela del dash: el elegido en el armario si no es el de base; si no, el de la skin.
static func color_estela(historia: Dictionary, clase: StringName, meta: Dictionary = {}) -> Color:
	var propio: String = String(historia.get("cosmeticos", {}).get("estela", "cian"))
	if propio != "cian" and DatosLogros.ESTELAS.has(propio):
		return DatosLogros.ESTELAS[propio]
	return datos(skin_de(historia, clase, meta))["estela"]


## Color de la luz del jugador (transparente = la de base de DatosArte.LUCES).
static func color_luz(historia: Dictionary, clase: StringName, meta: Dictionary = {}) -> Color:
	var id: StringName = skin_de(historia, clase, meta)
	return Color(0, 0, 0, 0) if id == POR_DEFECTO else datos(id)["luz"]


## Uniformes del shader de entidad para una skin (y el visor elegido). `destellos` = ajuste «Glitch y destellos».
## Con `serie` y el visor de base devuelve skin_activa 0 (el sprite queda como siempre).
static func uniformes(id: StringName, visor: Color, destellos: bool) -> Dictionary:
	var fila: Dictionary = datos(id)
	var cuerpo: bool = id != POR_DEFECTO and SKINS.has(id)
	var acento: Color = visor if visor.a > 0.0 else fila["acento"]
	var activa: bool = cuerpo or not acento.is_equal_approx(SKINS[POR_DEFECTO]["acento"])
	return {
		"skin_activa": 1.0 if activa else 0.0, "skin_cuerpo_activo": 1.0 if cuerpo else 0.0,
		"skin_cuerpo": fila["cuerpo"], "skin_sombra": fila["sombra"], "skin_acento": acento,
		"skin_alfa": float(fila["alfa"]), "skin_hdr": float(fila["hdr"]),
		"skin_glitch": float(fila["glitch"]) if destellos else 0.0, "skin_ciclo": float(fila["ciclo"]),
	}


## Bot y capturas (`--skin=<id>|rotar`): da la skin por desbloqueada en esta historia y la equipa a la clase.
static func forzar(historia: Dictionary, clase: StringName, id: StringName) -> void:
	if not SKINS.has(id):
		return
	var compradas: Array = historia.get_or_add("skins", [])
	if id != POR_DEFECTO and not String(id) in compradas:
		compradas.append(String(id))
	equipar(historia, {}, clase, id)


## Skin de la partida `indice` para `--skin=` (un id o "rotar": todas por turnos). Vacía si no se pidió o no existe.
static func pedida(valor: String, indice: int) -> StringName:
	if valor == "rotar":
		return SKINS.keys()[indice % SKINS.size()]
	return StringName(valor) if SKINS.has(StringName(valor)) else &""


## Skins que se pueden comprar ya y no se habían anunciado (cartel NUEVO del Armario).
static func comprables(historia: Dictionary, meta: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in SKINS:
		if comprable(id) and not desbloqueada(historia, meta, id) and int(meta.get("datos", 0)) >= int(SKINS[id]["precio"]):
			lista.append(id)
	return lista


## Lo comprable (skins y clases) que aún no se anunció con el cartel NUEVO (`historia.comprables_vistos`).
static func novedades(historia: Dictionary, meta: Dictionary) -> Array[String]:
	var vistos: Array = historia.get("comprables_vistos", [])
	var lista: Array[String] = []
	for id: StringName in comprables(historia, meta):
		if not ("skin:" + String(id)) in vistos:
			lista.append("skin:" + String(id))
	for clase: StringName in DatosPersonajes.comprables(historia, meta):
		if not ("clase:" + String(clase)) in vistos:
			lista.append("clase:" + String(clase))
	return lista


## Marca como vistas las novedades de un tipo ("skin" o "clase").
static func marcar_vistas(historia: Dictionary, meta: Dictionary, tipo: String) -> void:
	var vistos: Array = historia.get_or_add("comprables_vistos", [])
	for clave: String in novedades(historia, meta):
		if clave.begins_with(tipo + ":") and not clave in vistos:
			vistos.append(clave)
