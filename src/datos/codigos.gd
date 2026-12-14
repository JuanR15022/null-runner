class_name DatosCodigos
extends RefCounted

## V2.1: códigos secretos (Opciones → Código). Del código solo se guarda su hash SHA-256 (no el texto en claro) y la
## comparación es exacta: no se recorta ni se pasa a minúsculas (una variante con mayúsculas o espacios no vale). Todos los números
## del modo prueba y de su cinemática viven aquí.

## SHA-256 del código del modo prueba.
const HASH_PRUEBA: String = "a66860061e75259f73dfaf998582c4e7f91152a37231ee693652f9f6ece01322"
## Clave (en `historia`, aditiva: no sube la versión del guardado) de «el próximo juego será de prueba».
const CLAVE_PENDIENTE: String = "modo_prueba_pendiente"
## Largo máximo del campo (el código tiene 8).
const LARGO_MAX: int = 24

# --- Modo prueba: lo que recibe la partida ---
const BITS: int = 9999
const DATOS: int = 9999
const NIVEL_EXPLOITS: int = 3
## Cargas del consumible de partida.
const CONSUMIBLE: StringName = &"parche_rapido"

# --- HUD ---
## Altura (px) que baja el centro de la HUD para que el rótulo «MODO PRUEBA» no se pise con la ubicación ni con el Arcade.
const HUD_DESPLAZAMIENTO: float = 30.0
## Margen superior (px) y tamaño de letra del rótulo «MODO PRUEBA».
const HUD_ROTULO_ALTO: float = 6.0
const HUD_ROTULO_LETRA: int = 16
const HUD_COLOR: Color = Color("#ffb02e")
## V2.2: opacidad del rótulo «PARTIDA DE PRUEBA (no cuenta)» (modo prueba apagado en una partida marcada).
const HUD_DISCRETO_ALFA: float = 0.62

# --- Teclado en pantalla ---
## Filas de teclas (la última lleva además «borrar» y «aceptar»).
const TECLAS: Array[String] = ["abcdefghij", "klmnopqrst", "uvwxyz0123", "456789"]
const TECLA_TAMANO: Vector2 = Vector2(44, 40)

# --- V2.2: código en vivo (pausa → «Código») ---
## Claves de `Juego.partida` (aditivas, no suben la versión): el modo prueba está encendido ahora y la foto de antes de
## encenderlo (para apagarlo). `modo_prueba` (la marca de partida de prueba) no vuelve atrás nunca.
const CLAVE_ACTIVA: String = "prueba_activa"
const CLAVE_FOTO: String = "prueba_foto"
## Lo que la foto guarda de la partida y restaura al apagar (el poder de NULL: lo que da el código y lo que se gana o se
## pierde jugando con él). El resto (sala, mapa, decisiones, eventos, tiempo, contadores del informe) es el avance de la
## partida y no vuelve atrás.
const FOTO_CLAVES: Array[String] = ["exploits", "artefactos", "arma", "arma_rareza", "arma_modulos", "arma_legendario",
	"llaves", "bits", "datos", "consumible", "consumible_cargas", "meta_nodos", "nivel", "xp", "vida", "firewall_restante",
	"resto_bits", "resto_datos", "segunda_vida_usada", "reinicio_usado", "retiradas",
	# V2.2: la segunda ranura de arma.
	"arma_2"]

# --- Cinemática de activación (cine_root.gd): línea de tiempo en segundos desde el inicio ---
## Dura 4,5-5,5 s y se salta tras CINE_GRACIA. Fases: corte (el mundo se oscurece y NULL se eleva con su aura), torrente
## (columnas de glifos caen y convergen en él), espiral (los iconos reales entran en espiral logarítmica), clímax
## (implosión, estallido, onda, rayos), texto (ROOT ACCESS GRANTED se descifra) y bajada (NULL baja y vuelve el juego).
const CINE_DURACION: float = 5.0
const CINE_GRACIA: float = 0.4
const CINE_FASES: Dictionary[StringName, Vector2] = {
	&"corte": Vector2(0.0, 0.55), &"torrente": Vector2(0.3, 2.5), &"espiral": Vector2(0.95, 3.25),
	&"climax": Vector2(3.25, 3.85), &"texto": Vector2(3.4, 4.55), &"bajada": Vector2(4.4, 5.0),
}
## Desactivación (en reversa, 1,6-2 s): glitch, los iconos salen despedidos en espiral, el aura se apaga y «REVOKED».
const CINE_FUERA_DURACION: float = 1.8
const CINE_FUERA_FASES: Dictionary[StringName, Vector2] = {
	&"corte": Vector2(0.0, 0.25), &"expulsion": Vector2(0.1, 1.15), &"texto": Vector2(0.3, 1.55), &"bajada": Vector2(1.3, 1.8),
}
const CINE_ICONOS: int = 40
const CINE_ICONOS_FUERA: int = 24
## Iconos por tanda de absorción (destello + tic que sube de tono y se acelera).
const CINE_TANDA: int = 5
## Gotas de glifos del torrente, largo de su estela y vueltas de la espiral.
const CINE_GOTAS: int = 90
const CINE_ESTELA: int = 9
const CINE_VUELTAS: float = 2.25
## Píxeles (del mundo) que NULL se eleva; escala del retrato cuando no hay NULL en pantalla (Opciones).
const CINE_ELEVACION: float = 12.0
const CINE_RETRATO_ESCALA: float = 2.4
const CINE_OSCURIDAD: float = 0.82
## Texto de la cinemática: centro vertical del título (fracción del alto de la pantalla) y margen lateral mínimo (px).
const CINE_TITULO_ALTO: float = 0.42
const CINE_TEXTO_MARGEN: float = 48.0
const CINE_RAYOS: int = 18
const CINE_GLIFOS: String = "01{}[]<>/\\#$%&*+=;:ABCDEF0123456789@!?"
const CINE_COLOR: Color = Color("#b6ff3c")
const CINE_COLOR_2: Color = Color("#38f2ff")
const CINE_COLOR_FUERA: Color = Color("#ff5a3c")
## Categorías de iconos (Arte.icono) que entran en espiral hacia NULL.
const CINE_CATEGORIAS: Array[String] = ["armas", "exploits", "artefactos", "habilidades", "sinergias", "meta"]


## Duración total de la cinemática (activación o reversa).
static func cine_duracion(reversa: bool) -> float:
	return CINE_FUERA_DURACION if reversa else CINE_DURACION


## Avance 0..1 de una fase de la línea de tiempo en el instante `t`.
static func cine_avance(fase: StringName, t: float, reversa: bool = false) -> float:
	var tramo: Vector2 = (CINE_FUERA_FASES if reversa else CINE_FASES).get(fase, Vector2.ZERO)
	return clampf((t - tramo.x) / maxf(0.001, tramo.y - tramo.x), 0.0, 1.0)


## ¿El texto es exactamente el código del modo prueba?
static func es_prueba(texto: String) -> bool:
	return texto.sha256_text() == HASH_PRUEBA


## ¿Se muestran abiertos los desbloqueos? (hay una partida de prueba o un código pendiente). Sin depender de los autoloads en
## tiempo de compilación: los datos que lo consultan también se cargan desde scripts de `-s` (tools/verificar_informe.gd),
## que no tienen autoloads; ahí responde false.
static func visible() -> bool:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null or arbol.root == null:
		return false
	var juego: Node = arbol.root.get_node_or_null(^"Juego")
	if juego != null and bool(juego.get(&"prueba")):
		return true
	var guardado: Node = arbol.root.get_node_or_null(^"Guardado")
	var historia: Variant = guardado.get(&"historia") if guardado != null else null
	return historia is Dictionary and bool((historia as Dictionary).get(CLAVE_PENDIENTE, false))
