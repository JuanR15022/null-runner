class_name DatosVoces
extends RefCounted

## V2.6: voces habladas pregrabadas. Una línea con clave de texto (CINE_INTRO_..., JEFE1_..., FINAL_A_..., ECO_1) suena
## con voz si existe res://assets/voces/<idioma>/<clave en minúsculas>.ogg; sin archivo, el juego va exactamente igual.
## Aquí viven los números (ducking, rampas, ritmo del letra a letra) y las reglas puras; la lógica está en Sonido
## (reproducir_voz), Dialogo y Cinematica. docs/VOCES.md lo explica.

## Carpeta base y extensión de los archivos. El idioma es el de la interfaz (es, en): res://assets/voces/es/eco_1.ogg.
const RUTA_BASE: String = "res://assets/voces"
const EXTENSION: String = ".ogg"
const IDIOMA_DEFECTO: String = "es"
## Bus de la voz (volumen de usuario: ajuste «vol_voces») y ajuste que las silencia.
const BUS: StringName = &"Voces"
const AJUSTE: String = "voces_habladas"
## Volumen base del reproductor de la voz (dB); el usuario lo ajusta con el bus.
const VOLUMEN_DB: float = 0.0
## Ducking mientras suena una voz: cuánto bajan la música y el bus de efectos (dB; negativo) y en cuántos segundos
## bajan y suben. La música usa el más fuerte entre esto y la atenuación de diálogo, pausa o cine de jefe (no se suman).
const DUCKING_MUSICA_DB: float = -9.0
const DUCKING_SFX_DB: float = -6.0
const RAMPA_BAJADA: float = 0.12
const RAMPA_SUBIDA: float = 0.35
## Una línea nueva corta la anterior con este fundido de salida (s) hasta este nivel (dB): sin chasquido.
const FUNDIDO_CORTE: float = 0.04
const SILENCIO_DB: float = -60.0
## Tras acabar la voz, la línea o el plano esperan esta cola (s) antes de avanzar solos.
const COLA: float = 0.35
## El letra a letra acaba este tiempo (s) antes que el audio y su ritmo (s por carácter) queda acotado.
const ANTICIPO: float = 0.35
const LETRA_MIN: float = 0.012
const LETRA_MAX: float = 0.08
## Tipos de paso de cinemática con voz (los de diálogo no llevan «t»; el resto son carteles, títulos o créditos).
const TIPOS_HABLADOS: Array[String] = ["linea", "terminal", "susurro"]
## Formato dentro del texto: %d, %s, %.2f... o {plantillas}: esas líneas se componen con datos y nunca tienen archivo.
const PATRON_FORMATO: String = "%[-+0-9.]*[sdifxXc]|\\{[a-z_0-9]+\\}"

static var _regex_formato: RegEx


## Carpeta de idioma de los archivos de voz para un locale («es_ES» → «es»).
static func idioma(locale: String) -> String:
	var corto: String = locale.substr(0, 2).to_lower()
	return corto if corto != "" else IDIOMA_DEFECTO


## Ruta del archivo de voz de una clave en un idioma.
static func ruta(clave: String, locale: String = "es") -> String:
	return "%s/%s/%s%s" % [RUTA_BASE, idioma(locale), clave.to_lower(), EXTENSION]


## ¿Lleva el texto formato (%d, %s, {n})? Esas líneas se componen en el juego y no tienen voz.
static func tiene_formato(texto: String) -> bool:
	if _regex_formato == null:
		_regex_formato = RegEx.new()
		_regex_formato.compile(PATRON_FORMATO)
	return _regex_formato.search(texto) != null


## Clave de voz de un paso de diálogo o de cinemática, o "" si no se habla. `texto` es el texto sin formatear de esa
## clave (tr en el juego, la columna es del csv en el inventario). ÚNICA regla: la usan el juego y el inventario.
static func clave_de_paso(paso: Dictionary, texto: String) -> String:
	if not String(paso.get("t", "linea")) in TIPOS_HABLADOS:
		return ""
	if paso.has("args") or not bool(paso.get("voz", true)) or not paso.has("texto"):
		return ""
	var clave: String = String(paso["texto"])
	if clave == "" or tiene_formato(texto):
		return ""
	return clave


## Segundos por carácter del letra a letra para acabar `ANTICIPO` antes que una voz de `duracion` s (acotado).
static func ritmo_letra(duracion: float, caracteres: int) -> float:
	if caracteres <= 0:
		return LETRA_MIN
	return clampf(maxf(duracion - ANTICIPO, duracion * 0.5) / float(caracteres), LETRA_MIN, LETRA_MAX)


## Duración (s) de un letra a letra repartido para una voz.
static func duracion_tecleo(duracion: float, caracteres: int) -> float:
	return ritmo_letra(duracion, caracteres) * float(maxi(caracteres, 0))


## Duración de una línea o plano con voz: la prevista, o la voz más su cola si es más larga (nunca se acorta).
static func duracion_con_voz(prevista: float, voz: float) -> float:
	return maxf(prevista, voz + COLA)
