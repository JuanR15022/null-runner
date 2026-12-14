class_name DatosFinales
extends RefCounted

## V2.2: finales A, B y C (el verdadero, «Punto de restauración»), epílogos por personaje, líneas del hub tras un final,
## la presencia «gc» y el poscréditos (docs/GUION.md §4–§7). Datos y reglas puras: reciben meta, historia y decisiones
## (solo `contexto_actual` mira los autoloads, con el patrón seguro de DatosCodigos). Los guiones viven en GuionesCine
## y el flujo en Partida y PantallaPrincipal.

const FINALES: Array[String] = ["a", "b", "c"]
## Tercera opción del trono (final C). ABRIR es DatosDialogos.REQUIERE_EMPATIA, repetida aquí para que los scripts -s
## (tools/verificar_informe.gd) no compilen DatosDialogos, que usa autoloads.
const RESTAURAR: StringName = &"restaurar"
const ABRIR: StringName = &"abrir"
## Serie de lore que cuenta el origen (6 fragmentos, no los 24).
const SERIE_CLAVE: StringName = &"diario"
## Decisiones de la partida que pide el final C, además de un final visto y la serie clave completa.
const REQUISITOS_PARTIDA: Dictionary[String, String] = {"bit": "liberar", "boveda": "copiar"}
## Orden en que se comprueban las condiciones (la primera que falte da el motivo de la opción tachada).
const CONDICIONES: Array[String] = ["final", "serie", "bit", "boveda"]
const MOTIVOS: Dictionary[String, String] = {"final": "DEC3_C_M_FINAL", "serie": "DEC3_C_M_DIARIO", "bit": "DEC3_C_M_BIT", "boveda": "DEC3_C_M_BOVEDA"}
const OPCION_TEXTO: String = "DEC3_C"
const OPCION_OCULTA: String = "DEC3_C_OCULTA"
## Línea del sistema antes de elegir en el trono cuando la tercera opción está abierta.
const PREVIO_C: String = "DEC3_C_PREVIO"
const TITULOS: Dictionary[String, String] = {"a": "FINAL_A_TITULO", "b": "FINAL_B_TITULO", "c": "FINAL_C_TITULO"}

## Personajes del epílogo, en orden de aparición. ECO, PARCHE y LUCI siempre; BIT si se liberó en la partida;
## los escondidos si ya viven en el Sótano.
const EPILOGO: Array[StringName] = [&"eco", &"parche", &"luci", &"bit", &"cartero", &"abuela_cobol", &"cuatro_cero_cuatro", &"kernel_panico"]
const SIEMPRE: Array[StringName] = [&"eco", &"parche", &"luci"]

## Hub tras un final: las primeras visitas tras el último final visto dicen estas líneas (luego vuelve lo de siempre).
const HUB_TRAS_FINAL: Dictionary[StringName, Dictionary] = {
	&"eco": {"a": ["ECO_FA_1", "ECO_FA_2"], "b": ["ECO_FB_1", "ECO_FB_2"], "c": ["ECO_FC_1"]},
	&"luci": {"a": ["LUCI_FA_1", "LUCI_F_PISTA"], "b": ["LUCI_FB_1", "LUCI_F_PISTA"], "c": ["LUCI_FC_1"]},
	&"parche": {"a": ["PARCHE_FA"], "b": ["PARCHE_FB"], "c": ["PARCHE_FC"]},
	&"bit": {"a": ["BIT_FA"], "b": ["BIT_FB"], "c": ["BIT_FC"]},
	&"cartero": {"a": ["CARTERO_FA"], "b": ["CARTERO_FB"], "c": ["CARTERO_FC"]},
	&"abuela_cobol": {"a": ["ABUELA_FA"], "b": ["ABUELA_FB"], "c": ["ABUELA_FC"]},
	&"cuatro_cero_cuatro": {"a": ["CUATRO_FA"], "b": ["CUATRO_FB"], "c": ["CUATRO_FC"]},
	&"kernel_panico": {"a": ["KERNEL_FA"], "b": ["KERNEL_FB"], "c": ["KERNEL_FC"]},
}

## La presencia «gc»: una línea distinta en la pantalla de muerte solo en estas partidas (número de partida → clave).
const GC_PARTIDAS: Dictionary[int, String] = {2: "GC_1", 3: "GC_2", 5: "GC_3", 8: "GC_4", 13: "GC_5", 21: "GC_6"}
const GC_COLOR: Color = Color("#8a7dff")

## Poscréditos: red de TESELA (1.204 teselas = 43 × 28) y la de la Malla (la 977).
const MOSAICO_COLUMNAS: int = 43
const MOSAICO_FILAS: int = 28
const MOSAICO_MALLA: int = 977
## Tesela donde «una copia abre los ojos» (la secuela).
const MOSAICO_OJO: int = 128
const MOSAICO_LADO: float = 6.0
const MOSAICO_HUECO: float = 1.0

## Archivo: la página «???» (pista del final C).
const ARCHIVO_TITULO: String = "ARCHIVO_OCULTO_TITULO"


static func clave_epilogo(npc: StringName, final: String) -> String:
	return "EPI_%s_%s" % [final.to_upper(), String(npc).to_upper()]


## Final que corresponde a las decisiones: C si se restauró a ARCONTE; A con la Malla abierta y Empatía ≥ 1; si no, B.
static func final_de(decisiones: Dictionary, empatia: int) -> String:
	var trono: String = String(decisiones.get("trono", ""))
	if trono == String(RESTAURAR):
		return "c"
	return "a" if trono == String(ABRIR) and empatia > 0 else "b"


## Opciones válidas de una decisión (el trono suma la tercera, que solo se puede elegir si `estado` la abre).
static func opciones(id: StringName) -> Array:
	var lista: Array = DatosJefes.OPCIONES.get(id, []).duplicate()
	if id == &"trono":
		lista.append(RESTAURAR)
	return lista


static func fragmentos_clave(historia: Dictionary) -> int:
	var tenidos: int = 0
	for id: StringName in DatosLore.SERIES[SERIE_CLAVE]:
		tenidos += int(String(id) in historia.get("fragmentos", []))
	return tenidos


## Condiciones del final C: {"disponible", "falta" (primera condición que falta o ""), "serie" (tenidos), "total"}.
static func estado(meta: Dictionary, historia: Dictionary, decisiones: Dictionary) -> Dictionary:
	var total: int = DatosLore.SERIES[SERIE_CLAVE].size()
	var tenidos: int = fragmentos_clave(historia)
	var cumple: Dictionary = {
		"final": not meta.get("finales", []).is_empty(),
		"serie": tenidos >= total,
		"bit": String(decisiones.get("bit", "")) == REQUISITOS_PARTIDA["bit"],
		"boveda": String(decisiones.get("boveda", "")) == REQUISITOS_PARTIDA["boveda"],
	}
	var falta: String = ""
	for condicion: String in CONDICIONES:
		if not cumple[condicion]:
			falta = condicion
			break
	return {"disponible": falta == "", "falta": falta, "serie": tenidos, "total": total, "cumple": cumple}


## Fila de opción del trono para el diálogo: abierta o «???» tachada con su motivo críptico.
static func fila_opcion(estado_c: Dictionary) -> Dictionary:
	if estado_c.get("disponible", false):
		return {"id": RESTAURAR, "texto": OPCION_TEXTO}
	var falta: String = String(estado_c.get("falta", "final"))
	var fila: Dictionary = {"id": RESTAURAR, "texto": OPCION_OCULTA, "bloqueo": MOTIVOS.get(falta, MOTIVOS["final"])}
	if falta == "serie":
		fila["bloqueo_args"] = [int(estado_c.get("serie", 0)), int(estado_c.get("total", 6))]
	return fila


## Último final visto: el que se guardó al acabar (`historia.ultimo_final`) o, en guardados de antes, el último de la meta.
static func ultimo(historia: Dictionary, meta: Dictionary) -> String:
	var guardado: String = String(historia.get("ultimo_final", ""))
	if guardado in FINALES:
		return guardado
	var vistos: Array = meta.get("finales", [])
	for i: int in range(vistos.size() - 1, -1, -1):
		if String(vistos[i]) in FINALES:
			return String(vistos[i])
	return ""


static func visto_alguno(meta: Dictionary) -> bool:
	for final: Variant in meta.get("finales", []):
		if String(final) in FINALES:
			return true
	return false


## ¿Mira el Mirador (y el hub) una Malla viva? Con A o con C.
static func malla_viva(finales: Array) -> bool:
	return "a" in finales or "c" in finales


## Personajes del epílogo de esta partida.
static func presentes(historia: Dictionary, decisiones: Dictionary, final: String) -> Array[StringName]:
	var lista: Array[StringName] = []
	for npc: StringName in EPILOGO:
		if npc in SIEMPRE:
			lista.append(npc)
		elif npc == &"bit":
			if final == "c" or String(decisiones.get("bit", "")) == "liberar":
				lista.append(npc)
		elif DatosLore.en_hub(historia, npc):
			lista.append(npc)
	return lista


## Contexto de los guiones de final y poscréditos (puro: las pruebas lo arman a mano).
static func contexto(historia: Dictionary, meta: Dictionary, decisiones: Dictionary, final: String) -> Dictionary:
	return {
		"presentes": presentes(historia, decisiones, final),
		"todos_fragmentos": historia.get("fragmentos", []).size() >= DatosLore.todos().size(),
		"cartero": DatosLore.en_hub(historia, &"cartero"),
		"copias": maxi(1, int(meta.get("partidas", 1))),
	}


## Línea de «gc» en la pantalla de muerte de la partida número `partidas` ("" si esa partida no le toca).
static func linea_gc(partidas: int) -> String:
	return GC_PARTIDAS.get(partidas, "")


## Clave de la siguiente línea del hub tras el último final para `npc` ("" si no queda ninguna). No registra la visita.
static func linea_hub(npc: StringName, historia: Dictionary, meta: Dictionary) -> String:
	var final: String = ultimo(historia, meta)
	if final == "" or not HUB_TRAS_FINAL.has(npc):
		return ""
	var lineas: Array = HUB_TRAS_FINAL[npc].get(final, [])
	var vistas: int = int(historia.get("dialogos_final", {}).get("%s_%s" % [npc, final], 0))
	return lineas[vistas] if vistas < lineas.size() else ""


static func registrar_linea_hub(npc: StringName, historia: Dictionary, meta: Dictionary) -> void:
	var final: String = ultimo(historia, meta)
	var vistas: Dictionary = historia.get_or_add("dialogos_final", {})
	var clave: String = "%s_%s" % [npc, final]
	vistas[clave] = int(vistas.get(clave, 0)) + 1


## Bot `--decisiones=verdadero`: deja listas las condiciones que no son de la partida (un final visto y el diario).
static func preparar_verdadero(meta: Dictionary, historia: Dictionary) -> void:
	var finales: Array = meta.get_or_add("finales", [])
	if not visto_alguno(meta):
		finales.append("a")
	for id: StringName in DatosLore.SERIES[SERIE_CLAVE]:
		DatosLore.obtener(historia, id)


## Página «???» del Archivo (pestaña Lore): vacía antes del primer final; con las pistas después; firmada tras el C.
static func lineas_archivo(historia: Dictionary, meta: Dictionary) -> Array[Dictionary]:
	var lineas: Array[Dictionary] = [{"texto": ARCHIVO_TITULO, "titulo": true, "oculto": true}]
	var finales: Array = meta.get("finales", [])
	if "c" in finales:
		lineas.append({"texto": "ARCHIVO_OCULTO_HECHO"})
		return lineas
	if not visto_alguno(meta):
		lineas.append({"texto": "ARCHIVO_OCULTO_VACIA"})
		return lineas
	var tenidos: int = fragmentos_clave(historia)
	var total: int = DatosLore.SERIES[SERIE_CLAVE].size()
	lineas.append({"texto": "ARCHIVO_OCULTO_PISTA"})
	lineas.append({"texto": "ARCHIVO_OCULTO_FINAL", "args": ["x"]})
	lineas.append({"texto": "ARCHIVO_OCULTO_DIARIO", "args": ["x" if tenidos >= total else " ", tenidos, total]})
	lineas.append({"texto": "ARCHIVO_OCULTO_BIT"})
	lineas.append({"texto": "ARCHIVO_OCULTO_BOVEDA"})
	return lineas


## Todas las claves de texto propias (para la prueba de textos).
static func claves() -> Array[String]:
	var lista: Array[String] = [OPCION_TEXTO, OPCION_OCULTA, PREVIO_C, ARCHIVO_TITULO, "ARCHIVO_OCULTO_HECHO", "ARCHIVO_OCULTO_VACIA",
		"ARCHIVO_OCULTO_PISTA", "ARCHIVO_OCULTO_FINAL", "ARCHIVO_OCULTO_DIARIO", "ARCHIVO_OCULTO_BIT", "ARCHIVO_OCULTO_BOVEDA",
		"MIRADOR_C", "LOGRO_FINAL_C", "DESC_LOGRO_FINAL_C"]
	lista.append_array(MOTIVOS.values())
	lista.append_array(TITULOS.values())
	for npc: StringName in HUB_TRAS_FINAL:
		for final: String in HUB_TRAS_FINAL[npc]:
			for clave: String in HUB_TRAS_FINAL[npc][final]:
				if not clave in lista:
					lista.append(clave)
	for npc: StringName in EPILOGO:
		for final: String in FINALES:
			lista.append(clave_epilogo(npc, final))
	lista.append_array(GC_PARTIDAS.values())
	return lista
