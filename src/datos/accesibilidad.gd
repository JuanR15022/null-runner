class_name DatosAccesibilidad
extends RefCounted

## V2.2 (listo para Steam): números de la sección Accesibilidad de Opciones. Los valores por defecto dejan el juego
## exactamente como estaba (texto 100 %, sin filtro, sin asistencia, velocidad 100 %); la lógica vive en
## src/ui/accesibilidad.gd (Accesibilidad) y en Tema.

## Tamaño del texto de toda la interfaz (%). El tamaño de la letra de serie del tema de Godot es FUENTE_BASE.
const TAMANOS_TEXTO: Array[int] = [100, 115, 130, 150]
const FUENTE_BASE: int = 16
## Ningún texto de la interfaz baja de esto (px reales a 1280x720/1280x800; Steam Deck recomienda 12).
const FUENTE_MINIMA: int = 12
## Un panel que no cabe en la pantalla se encoge hasta caber dejando este margen (fracción del viewport).
const MARGEN_ENCAJE: float = 0.96

## Subtítulos de las líneas habladas (jefes, cinemáticas, diálogos): tamaño (%) y fondo opaco opcional.
const SUBTITULOS_TAMANOS: Array[int] = [100, 125, 150]
const SUBTITULOS_FONDO: Color = Color(0.0, 0.0, 0.0, 0.88)
const SUBTITULOS_MARGEN: float = 6.0

## Daltonismo: paleta alternativa para los colores con significado y filtro de corrección de pantalla (shader propio).
const DALTONISMO_MODOS: Array[String] = ["apagado", "protanopia", "deuteranopia", "tritanopia"]
const FILTRO_SHADER: String = "res://assets/shaders/daltonismo.gdshader"
## Capa del filtro (encima de todo, también de la HUD y los menús).
const FILTRO_CAPA: int = 120
## Índice del modo en el shader (0 = apagado).
const FILTRO_MODO: Dictionary[String, int] = {"apagado": 0, "protanopia": 1, "deuteranopia": 2, "tritanopia": 3}
## Paleta de colores con significado por modo (basada en la de Okabe e Ito, segura para los tres tipos). Lo que no
## está en un modo se queda con su color de serie.
const PALETAS: Dictionary[String, Dictionary] = {
	"protanopia": {&"enemigo": Color("#ff9a1f"), &"peligro": Color("#ffd23c"), &"aliado": Color("#56b4e9"), &"elite": Color("#cc79a7"),
		&"xp": Color("#f0e442"), &"rareza_comun": Color("#e8f1ff"), &"rareza_rara": Color("#56b4e9"), &"rareza_epica": Color("#cc79a7"),
		&"rareza_legendaria": Color("#f0e442")},
	"deuteranopia": {&"enemigo": Color("#ff8c1a"), &"peligro": Color("#ffd23c"), &"aliado": Color("#56b4e9"), &"elite": Color("#cc79a7"),
		&"xp": Color("#f0e442"), &"rareza_comun": Color("#e8f1ff"), &"rareza_rara": Color("#56b4e9"), &"rareza_epica": Color("#cc79a7"),
		&"rareza_legendaria": Color("#f0e442")},
	"tritanopia": {&"enemigo": Color("#ff3b5c"), &"peligro": Color("#ff6fd8"), &"aliado": Color("#29f0ff"), &"elite": Color("#ff9a1f"),
		&"xp": Color("#7dffef"), &"rareza_comun": Color("#e8f1ff"), &"rareza_rara": Color("#29f0ff"), &"rareza_epica": Color("#ff6fd8"),
		&"rareza_legendaria": Color("#ff3b5c")},
}

## Reducir destellos: tope de intensidad del glitch/aberración y de la opacidad de un destello de pantalla completa,
## y frecuencia máxima de un parpadeo (Hz; por debajo de 3 Hz, el umbral habitual de las guías de fotosensibilidad).
const DESTELLO_MAX: float = 0.25
const PARPADEO_MAX_HZ: float = 2.5

## Velocidad de juego (%), combinada con la cámara lenta y el hit-stop de Efectos.
const VELOCIDADES: Array[int] = [70, 80, 90, 100]
## Modo asistido: menos daño recibido (%), invulnerabilidad extra tras un golpe (s) y auto-apuntado.
const ASISTIDO_DANO: Array[int] = [0, 30, 50]
const ASISTIDO_INVULNERABILIDAD: float = 0.5
## Fuente de los modificadores del modo asistido en Estadisticas.
const FUENTE_ASISTIDO: StringName = &"asistido"

## Color con significado (`id`: enemigo, aliado, elite, peligro, xp, rareza_<id>) en la paleta del modo de daltonismo
## elegido; sin modo, `original`. Lee el ajuste del nodo Ajustes por su ruta: los datos se usan también en scripts -s
## (herramientas), donde no hay autoloads, y ahí devuelve siempre `original`.
static func color(id: StringName, original: Color) -> Color:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	var ajustes: Node = arbol.root.get_node_or_null(^"Ajustes") if arbol != null and arbol.root != null else null
	if ajustes == null:
		return original
	var valores: Variant = ajustes.get(&"valores")
	var modo: String = String((valores as Dictionary).get("daltonismo", "apagado")) if valores is Dictionary else "apagado"
	if not PALETAS.has(modo):
		return original
	return PALETAS[modo].get(id, original)


## Contraste alto: grosor del borde de foco y colores.
const CONTRASTE_BORDE: int = 3
const CONTRASTE_FOCO: Color = Color("#ffffff")
const CONTRASTE_FONDO: Color = Color(0.0, 0.0, 0.0, 0.92)
const CONTRASTE_TEXTO: Color = Color("#ffffff")
