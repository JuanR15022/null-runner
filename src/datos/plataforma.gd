class_name DatosPlataforma
extends RefCounted

## V2.2 (listo para Steam): datos de la capa de plataforma (src/plataforma/), del registro de errores y de la pantalla de
## créditos. La tabla de logros traduce cada id del juego (DatosLogros.LOGROS) al «API name» que hay que crear en
## Steamworks; store/logros.csv es la misma tabla lista para copiar (tools/gen_logros_steam.gd la regenera).

## Prefijo del API name de un logro que no esté en la tabla (logros nuevos): ACH_<ID EN MAYÚSCULAS>.
const PREFIJO_LOGRO: String = "ACH_"
## API name de Steam de cada logro (hay que crearlos con este nombre exacto en Steamworks > Logros).
const STEAM_LOGROS: Dictionary[StringName, String] = {
	&"victoria_rompehielos": "ACH_VICTORIA_ROMPEHIELOS",
	&"victoria_script_kiddie": "ACH_VICTORIA_SCRIPT_KIDDIE",
	&"victoria_rootkit": "ACH_VICTORIA_ROOTKIT",
	&"primera_victoria": "ACH_PRIMERA_VICTORIA",
	&"sin_comprar": "ACH_SIN_COMPRAR",
	&"sinergias_4": "ACH_SINERGIAS_4",
	&"paredes_20": "ACH_PAREDES_20",
	&"jefe_sin_dano": "ACH_JEFE_SIN_DANO",
	&"nivel_15": "ACH_NIVEL_15",
	&"serie_diario": "ACH_SERIE_DIARIO",
	&"serie_actas": "ACH_SERIE_ACTAS",
	&"serie_recuerdos": "ACH_SERIE_RECUERDOS",
	&"serie_registros": "ACH_SERIE_REGISTROS",
	&"tres_contratos": "ACH_TRES_CONTRATOS",
	&"cuatro_escondidos": "ACH_CUATRO_ESCONDIDOS",
	&"bovedas_10": "ACH_BOVEDAS_10",
	&"victoria_rapida": "ACH_VICTORIA_RAPIDA",
	&"morir_10": "ACH_MORIR_10",
	&"final_a": "ACH_FINAL_A",
	&"final_b": "ACH_FINAL_B",
	&"final_c": "ACH_FINAL_C",
	&"gato_10": "ACH_GATO_10",
	&"sala_desarrollador": "ACH_SALA_DESARROLLADOR",
	&"todos_fragmentos": "ACH_TODOS_FRAGMENTOS",
	&"eventos_10": "ACH_EVENTOS_10",
	&"desafios_5": "ACH_DESAFIOS_5",
	&"artefactos_6": "ACH_ARTEFACTOS_6",
	&"victoria_sobrecarga": "ACH_VICTORIA_SOBRECARGA",
	&"encargos_3": "ACH_ENCARGOS_3",
	&"primer_jefe": "ACH_PRIMER_JEFE",
	&"eliminados_1000": "ACH_ELIMINADOS_1000",
	&"arcade_oleada_10": "ACH_ARCADE_OLEADA_10",
	&"arcade_oleada_25": "ACH_ARCADE_OLEADA_25",
	&"arcade_oleada_50": "ACH_ARCADE_OLEADA_50",
	&"sprint_10_min": "ACH_SPRINT_10_MIN",
	&"sprint_jefe_sin_dano": "ACH_SPRINT_JEFE_SIN_DANO",
	&"arcade_puntos_100000": "ACH_ARCADE_PUNTOS_100000",
}
## Logros ocultos en Steam (destripan la historia o un secreto): Steam enseña «Logro oculto» hasta conseguirlos.
const LOGROS_OCULTOS: Array[StringName] = [&"final_a", &"final_b", &"final_c", &"sala_desarrollador", &"gato_10", &"todos_fragmentos"]
## Estadísticas que se envían si existen en Steamworks (nombre de API → clave de Juego.meta).
const STEAM_ESTADISTICAS: Dictionary[String, String] = {"STAT_PARTIDAS": "partidas", "STAT_VICTORIAS": "victorias"}
## Nombre del singleton de GodotSteam (GDExtension o módulo).
const STEAM_SINGLETON: String = "Steam"

## Registro de errores: archivo, tamaño máximo antes de rotar (bytes) y copias rotadas que se conservan.
const REGISTRO_RUTA: String = "user://logs/errores.log"
const REGISTRO_MAX_BYTES: int = 200 * 1024
## Segundos entre reintentos de un guardado que falló (disco lleno, bloqueado).
const REINTENTO_GUARDADO: float = 20.0
## Segundos que se ve un aviso de error (guardado no escrito, mando desconectado) en la esquina.
const AVISO_SEGUNDOS: float = 6.0

## Créditos: tamaño de la lista desplazable y hueco de la versión en el menú (px).
const CREDITOS_LISTA: Vector2 = Vector2(680, 400)
const CREDITOS_VERSION: Vector2 = Vector2(220, 28)


## API name de Steam de un logro del juego.
static func api_logro(id: StringName) -> String:
	return STEAM_LOGROS.get(id, PREFIJO_LOGRO + String(id).to_upper())
