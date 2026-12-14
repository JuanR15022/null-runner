class_name DatosArcade
extends RefCounted

## V2-5: modo Arcade (GDD §15.4): Infinito («Bucle infinito») y Sprint, con récords. Todos los números del Arcade
## viven aquí; las reglas que cambian con el modo las lee `Modo` (src/mundo/modo.gd) de REGLAS (sin `if modo ==`).

const HISTORIA: StringName = &"historia"
const INFINITO: StringName = &"infinito"
const SPRINT: StringName = &"sprint"
## Modos del Arcade en el orden de sus tarjetas.
const MODOS: Array[StringName] = [INFINITO, SPRINT]

## Reglas de cada modo. estructura: sector (mapa de la historia), arena (oleadas sin fin) o sector_corto (6 salas).
## hueco: clave del guardado donde va la partida en curso (el Arcade no pisa la historia).
## mapa: minimapa, acción de mapa y «Mapa del sector» en la pausa (la arena es una sola sala: no tiene mapa).
const REGLAS: Dictionary[StringName, Dictionary] = {
	&"historia": {"arcade": false, "estructura": &"sector", "hueco": "partida", "exploracion": true, "dialogos": true,
		"finales": true, "extras_historia": true, "tope_golpe": false, "mapa": true},
	&"infinito": {"arcade": true, "estructura": &"arena", "hueco": "partida_arcade", "exploracion": false, "dialogos": false,
		"finales": false, "extras_historia": false, "tope_golpe": true, "mapa": false},
	&"sprint": {"arcade": true, "estructura": &"sector_corto", "hueco": "partida_arcade", "exploracion": false, "dialogos": false,
		"finales": false, "extras_historia": false, "tope_golpe": true, "mapa": true},
}

# --- Infinito: oleadas ---

## La fórmula de oleadas está acotada: más allá de OLEADA_MAX se queda como en OLEADA_MAX.
const OLEADA_MAX: int = 200
## Presupuesto (costes de DatosZonas.COSTES) de la oleada o: BASE + POR_OLEADA · (o − 1).
const PRESUPUESTO_BASE: float = 6.0
const PRESUPUESTO_POR_OLEADA: float = 1.5
## Oleada desde la que entra la mezcla de cada zona (1, 2, 3).
const APERTURA_ZONAS: Array[int] = [1, 7, 14]
## Élites: desde la oleada ELITES_DESDE, 1 más cada ELITES_CADA oleadas, como mucho ELITES_MAX por oleada.
const ELITES_DESDE: int = 5
const ELITES_CADA: int = 10
const ELITES_MAX: int = 4
## Cada JEFE_CADA oleadas, un jefe (CERBERO → ARCHIVISTA → ARCONTE → se repiten).
const JEFE_CADA: int = 10
## Cada COMERCIANTE_CADA oleadas: PROXY durante COMERCIANTE_SEGUNDOS (o hasta cerrar su tienda) y punto de control.
## Una sala de la arena son esas oleadas: al acabarlas llega el comerciante y la siguiente sala sigue en la misma arena.
const COMERCIANTE_CADA: int = 5
const COMERCIANTE_SEGUNDOS: float = 20.0
## Cada EXPLOIT_CADA oleadas se elige un exploit (además de los de subir de nivel).
const EXPLOIT_CADA: int = 3
## La zona visual de la arena cambia cada ZONA_CADA oleadas: 1 → 2 → 3 → 1…
const ZONA_CADA: int = 10
## Respiro entre oleadas (s).
const RESPIRO: float = 4.0
## Escala de vida y daño de los enemigos: +6 % por oleada.
const ESCALA_POR_OLEADA: float = 0.06
## Tope de daño por golpe: fracción de la vida de base de la clase más frágil (nunca más del 35 %).
const TOPE_GOLPE: float = 0.35
## Rendimiento (60 fps): enemigos vivos a la vez (el resto de la oleada entra como refuerzo) y balas enemigas.
const TOPE_VIVOS: int = 45
const TOPE_BALAS: int = 260
## Jefes: vida = la de la historia × JEFE_VIDA × (1 + JEFE_VIDA_CICLO · vuelta); daño × (1 + JEFE_DANO_CICLO · vuelta).
## Una vuelta son 30 oleadas (los tres jefes). Presentación abreviada sin diálogo.
const JEFE_VIDA: float = 0.4
const JEFE_VIDA_CICLO: float = 0.6
const JEFE_DANO_CICLO: float = 0.2
const JEFE_PRESENTACION: float = 1.0
## Al vencer a un jefe se cura esta fracción de la vida máxima (la historia cura del todo).
const JEFE_CURA: float = 0.5

# --- Arena (tipo de sala `arena`) ---

const ARENA_TAMANO: Vector2i = Vector2i(44, 28)
## Arquetipos del generador con cobertura (pilares, bloques, muro central con pasos). Sin el foso central (2): el centro
## de la arena (DatosJefes.ARENA_MINIMA) queda siempre despejado para la fase 3 de ARCONTE y el puesto de los jefes.
const ARENA_ARQUETIPOS: Array[int] = [0, 1, 5]
const ARENA_DECORACIONES: int = 22
const ARENA_PELIGROS: int = 4
## Puntos de aparición extra (fracciones de la sala) además de las cuatro esquinas.
const ARENA_APARICIONES: Array[Vector2] = [Vector2(0.5, 0.12), Vector2(0.5, 0.88), Vector2(0.1, 0.5), Vector2(0.9, 0.5)]

# --- Puntuación (Infinito) y racha ---

const PUNTOS_OLEADA: int = 100
const PUNTOS_BAJA: int = 2
const PUNTOS_ELITE: int = 25
const PUNTOS_JEFE: int = 500
## Multiplicador de racha ×1,0–×2,0: sube con cada baja sin recibir daño y cae al recibirlo.
const RACHA_MIN: float = 1.0
const RACHA_MAX: float = 2.0
const RACHA_POR_BAJA: float = 0.02
const RACHA_CAIDA: float = 0.5

# --- Sprint ---

## Salas del Sprint (una columna cada una; dos carriles = dos puertas con su premio).
const SPRINT_SALAS: Array[Dictionary] = [
	{"tipo": &"combate", "carriles": 1},
	{"tipo": &"combate", "carriles": 2},
	{"tipo": &"tienda", "carriles": 1},
	{"tipo": &"elite", "carriles": 1},
	{"tipo": &"combate", "carriles": 2, "comerciante": true},
	{"tipo": &"jefe", "carriles": 1},
]
const SPRINT_NIVEL: int = 3
const SPRINT_EXPLOITS: int = 2
const SPRINT_RAREZA: StringName = &"rara"
## Vida del jefe del Sprint (cualquiera de los tres) ajustada a nivel bajo.
const SPRINT_JEFE_VIDA: float = 7600.0
## Escala de los enemigos del Sprint: la de la zona 1 en su columna (la zona del jefe solo cambia la mezcla y el aspecto).
const SPRINT_ZONA_ESCALA: int = 1
## Puntuación: BASE − segundos · POR_SEGUNDO (mínimo 0) + bonus sin daño + bonus por sala perfecta (sin daño).
const SPRINT_PUNTOS_BASE: int = 30000
const SPRINT_PUNTOS_SEGUNDO: int = 20
const SPRINT_BONUS_SIN_DANO: int = 5000
const SPRINT_BONUS_PERFECTA: int = 600

# --- Récords y recompensas ---

const RECORDS_MAX: int = 10
## El Arcade paga en datos permanentes esta fracción de lo recogido (la mitad de lo que daría la historia).
const DATOS_FACTOR: float = 0.5
## Skin que se apunta en el récord si la clase no tiene otra elegida (V2-4).
const SKIN_DEFECTO: String = "serie"

# --- Flujos de azar (Juego.rng_mundo(zona, flujo)) ---

const FLUJO_OLEADAS: int = 5000
## Paso del azar del mundo por sala de la arena (Modo.nodo_azar): el nodo de la arena es el tramo de 10 oleadas y se
## repetiría en sus dos salas; premios, armas y PROXY suman la oleada de inicio de la sala por este paso.
const FLUJO_SALA_ARENA: int = 100000
const FLUJO_SPRINT: int = -11
const FLUJO_SPRINT_ARMA: int = -13
