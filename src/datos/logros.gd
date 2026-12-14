class_name DatosLogros
extends RefCounted

## Logros (GDD §14.5): 30, cada uno con su premio (se paga una sola vez). El texto es LOGRO_<ID> y DESC_LOGRO_<ID>.
## Premios: {"t": "datos", "n"} · {"t": "visor"/"estela", "id"} (colores de NULL) · {"t": "arma"/"habilidad", "id"}
## · {"t": "contrato", "id"} · {"t": "fragmento"} (el siguiente fragmento de lore que falte).
## La condición la comprueba Logros (src/mundo/logros.gd) con la clave "si".

const LOGROS: Dictionary[StringName, Dictionary] = {
	&"victoria_rompehielos": {"si": "victoria_clase", "clase": "rompehielos", "premio": {"t": "visor", "id": "verde"}},
	&"victoria_script_kiddie": {"si": "victoria_clase", "clase": "script_kiddie", "premio": {"t": "estela", "id": "lima"}},
	&"victoria_rootkit": {"si": "victoria_clase", "clase": "rootkit", "premio": {"t": "visor", "id": "magenta"}},
	&"primera_victoria": {"si": "victoria", "premio": {"t": "datos", "n": 50}},
	&"sin_comprar": {"si": "victoria_sin_compras", "premio": {"t": "arma", "id": "guanteletes"}},
	&"sinergias_4": {"si": "sinergias", "n": 4, "premio": {"t": "habilidad", "id": "grito_guerra"}},
	&"paredes_20": {"si": "contador", "clave": "paredes", "n": 20, "premio": {"t": "datos", "n": 40}},
	&"jefe_sin_dano": {"si": "jefe_sin_dano", "premio": {"t": "estela", "id": "oro"}},
	&"nivel_15": {"si": "nivel", "n": 15, "premio": {"t": "arma", "id": "laser"}},
	&"serie_diario": {"si": "serie", "serie": "diario", "premio": {"t": "datos", "n": 30}},
	&"serie_actas": {"si": "serie", "serie": "actas", "premio": {"t": "datos", "n": 30}},
	&"serie_recuerdos": {"si": "serie", "serie": "recuerdos", "premio": {"t": "datos", "n": 30}},
	&"serie_registros": {"si": "serie", "serie": "registros", "premio": {"t": "datos", "n": 30}},
	&"tres_contratos": {"si": "victoria_contratos", "n": 3, "premio": {"t": "contrato", "id": "fragil"}},
	&"cuatro_escondidos": {"si": "escondidos", "n": 4, "premio": {"t": "visor", "id": "ambar"}},
	&"bovedas_10": {"si": "contador", "clave": "bovedas", "n": 10, "premio": {"t": "habilidad", "id": "cadena_minas"}},
	&"victoria_rapida": {"si": "victoria_tiempo", "s": 1500.0, "premio": {"t": "estela", "id": "violeta"}},
	&"morir_10": {"si": "contador", "clave": "muertes", "n": 10, "premio": {"t": "datos", "n": 25}},
	&"final_a": {"si": "final", "final": "a", "premio": {"t": "visor", "id": "blanco"}},
	&"final_b": {"si": "final", "final": "b", "premio": {"t": "visor", "id": "rojo"}},
	# V2.2: el final verdadero («Punto de restauración»).
	&"final_c": {"si": "final", "final": "c", "premio": {"t": "datos", "n": 150}},
	&"gato_10": {"si": "contador", "clave": "gato", "n": 10, "premio": {"t": "estela", "id": "rosa"}},
	&"sala_desarrollador": {"si": "contador", "clave": "sala_dev", "n": 1, "premio": {"t": "fragmento"}},
	&"todos_fragmentos": {"si": "fragmentos", "n": 24, "premio": {"t": "datos", "n": 100}},
	&"eventos_10": {"si": "eventos_distintos", "n": 10, "premio": {"t": "arma", "id": "latigo"}},
	&"desafios_5": {"si": "contador", "clave": "desafios", "n": 5, "premio": {"t": "habilidad", "id": "ssh"}},
	&"artefactos_6": {"si": "artefactos", "n": 6, "premio": {"t": "datos", "n": 40}},
	&"victoria_sobrecarga": {"si": "victoria_sobrecarga", "premio": {"t": "datos", "n": 80}},
	&"encargos_3": {"si": "contador", "clave": "encargos", "n": 3, "premio": {"t": "habilidad", "id": "senuelo"}},
	&"primer_jefe": {"si": "jefe", "jefe": "cerbero", "premio": {"t": "datos", "n": 20}},
	&"eliminados_1000": {"si": "contador", "clave": "eliminados", "n": 1000, "premio": {"t": "arma", "id": "escopeta"}},
	# V2-5: logros del Arcade ("arcade": true; los comprueba Logros.comprobar_arcade al jugar el Arcade).
	&"arcade_oleada_10": {"si": "arcade_oleada", "n": 10, "arcade": true, "premio": {"t": "datos", "n": 30}},
	# La skin `glitch` se gana por su condición (récord de la oleada 25, DatosSkins); este logro paga datos.
	&"arcade_oleada_25": {"si": "arcade_oleada", "n": 25, "arcade": true, "premio": {"t": "datos", "n": 60}},
	&"arcade_oleada_50": {"si": "arcade_oleada", "n": 50, "arcade": true, "premio": {"t": "datos", "n": 150}},
	&"sprint_10_min": {"si": "sprint_tiempo", "s": 600.0, "arcade": true, "premio": {"t": "datos", "n": 50}},
	&"sprint_jefe_sin_dano": {"si": "sprint_jefe_sin_dano", "arcade": true, "premio": {"t": "datos", "n": 40}},
	&"arcade_puntos_100000": {"si": "arcade_puntos", "n": 100000, "arcade": true, "premio": {"t": "datos", "n": 100}},
}

## Colores de NULL que se eligen en el armario de la Plaza. El primero de cada lista es el de base.
const VISORES: Dictionary[String, Color] = {
	"cian": Color("#29f0ff"), "verde": Color("#5dff8a"), "magenta": Color("#ff3bd4"), "ambar": Color("#ffb02e"),
	"blanco": Color("#fff3d6"), "rojo": Color("#ff3b5c"), "oro": Color("#ffd23c"),
}
const ESTELAS: Dictionary[String, Color] = {
	"cian": Color("#29f0ff"), "lima": Color("#b6ff3c"), "oro": Color("#ffd23c"), "violeta": Color("#8a4bff"), "rosa": Color("#ff6fd8"),
}
## Color de visor que da la serie Recuerdos devueltos (premio "color_visor").
const VISOR_SERIE: String = "oro"


static func color_visor(historia: Dictionary) -> Color:
	var id: String = String(historia.get("cosmeticos", {}).get("visor", "cian"))
	return VISORES.get(id, VISORES["cian"])


static func color_estela(historia: Dictionary) -> Color:
	var id: String = String(historia.get("cosmeticos", {}).get("estela", "cian"))
	return ESTELAS.get(id, ESTELAS["cian"])


static func color_desbloqueado(historia: Dictionary, tipo: String, id: String) -> bool:
	return id == "cian" or ("%s:%s" % [tipo, id]) in historia.get("colores", [])


## Elige un color desbloqueado para el visor o la estela.
static func elegir_color(historia: Dictionary, tipo: String, id: String) -> bool:
	var catalogo: Dictionary = VISORES if tipo == "visor" else ESTELAS
	if not catalogo.has(id) or not color_desbloqueado(historia, tipo, id):
		return false
	historia.get_or_add("cosmeticos", {})[tipo] = id
	return true
