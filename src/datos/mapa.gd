class_name DatosMapa
extends RefCounted

## Mapa de nodos del sector (GDD §14.1). El carril 0 es la columna vertebral (la antigua fila de 8 salas):
## entrada → combate → combate → tienda → combate → combate → élite → jefe. Los carriles 1 y 2 añaden rutas
## paralelas y los nodos opcionales cuelgan entre dos columnas (desvío: una sala más; atajo: salta una columna).

const COLUMNA_ELITE: int = 6
const COLUMNA_JEFE: int = 7
## Columnas de avance con 2–3 carriles (entre la entrada y la élite).
const COLUMNAS_AVANCE: Array[int] = [1, 2, 3, 4, 5]
const CARRILES_MIN: int = 2
const CARRILES_MAX: int = 3
const SALIDAS_MAX: int = 3
## Probabilidad de una conexión extra hacia el carril vecino.
const PROB_CRUCE: float = 0.45
## Probabilidad de que un carril secundario de las columnas 2–4 sea una tienda.
const PROB_TIENDA_EXTRA: float = 0.2
const CAMINO_MINIMO: int = 8
## El atajo salta una columna de verdad: del padre (columna c) lleva a c + 3, así acorta una sala (revisión X1, B-007).
const ATAJO_SALTO: int = 3
## Versión del generador de mapas: si cambia, una partida guardada se recoloca de forma segura al continuar.
## V2.5: la 3 es la misma topología que la 2, pero cambia el alto de las salas de tres puertas y la fila de la puerta de
## arriba (B4): una sala guardada con objetos en coordenadas antiguas (`usados_sala`, armas del suelo, PROXY) se recoloca.
const VERSION: int = 3

const OPCIONALES: Array[StringName] = [&"desafio", &"evento", &"tesoro", &"memoria", &"boveda", &"atajo"]
const TIPOS: Array[StringName] = [&"entrada", &"combate", &"tienda", &"elite", &"jefe", &"desafio", &"evento", &"tesoro", &"memoria", &"boveda", &"atajo"]
const OPCIONALES_MIN: int = 3
const OPCIONALES_MAX: int = 5
## Tipos opcionales garantizados por sector colgando de la columna vertebral (entre los tres sectores salen los seis).
const GARANTIZADOS_POR_SECTOR: int = 2
## Columnas desde las que puede salir un desvío (lleva a la siguiente) y un atajo (salta a dos más allá).
const DESVIO_DESDE: Array[int] = [0, 1, 2, 3, 4, 5]
const ATAJO_DESDE: Array[int] = [1, 2, 3]
## Probabilidad de que un desvío tenga una segunda salida.
const PROB_SEGUNDA_SALIDA: float = 0.3

## Identificadores: columna vertebral = columna; carril k = k * 10 + columna; opcionales desde 100.
const ID_CARRIL: int = 10
const ID_OPCIONAL: int = 100

## Flujos de azar del mundo (Juego.rng_mundo(zona, flujo)).
const FLUJO_MAPA: int = -1
const FLUJO_GARANTIAS: int = -3
const FLUJO_BOT: int = -7
const FLUJO_SECRETOS: int = 2000
const FLUJO_EVENTO: int = 3000
## Estado del Parche beta de cada sala (revisión X4, P3-6): no gasta el azar de combate al montar la sala.
const FLUJO_PARCHE_BETA: int = 4000

const TESORO_CERRADURA: float = 0.5
const TESORO_TRAMPA: float = 0.2
## V2.5 (B5): cerraduras mínimas por sector (cofres con cerradura y bóvedas): con LLAVES_SECTOR = 1 siempre hay que
## elegir. Si el azar no llega, se añade un cofre cerrado en un desvío (en este orden de tipos), luego se cierra el
## tesoro abierto y, por último, el de trampa (MapaSector._completar_cerraduras).
const CERRADURAS_MIN: int = 2
const CERRADURAS_DESVIOS: Array[StringName] = [&"desafio", &"evento", &"atajo", &"memoria"]
## Estado al salir de un atajo inestable: salas que dura.
const ATAJO_ESTADO: StringName = &"inestable"
const ATAJO_SALAS: int = 2

## Icono (clave de texto) de cada tipo de nodo en el mapa y en las puertas.
const ICONOS: Dictionary[StringName, String] = {
	&"entrada": "NODO_ENTRADA", &"combate": "NODO_COMBATE", &"tienda": "NODO_TIENDA", &"elite": "NODO_ELITE", &"jefe": "NODO_JEFE",
	&"desafio": "NODO_DESAFIO", &"evento": "NODO_EVENTO", &"tesoro": "NODO_TESORO", &"memoria": "NODO_MEMORIA",
	&"boveda": "NODO_BOVEDA", &"atajo": "NODO_ATAJO", &"arena": "NODO_ARENA",
}
const COLORES: Dictionary[StringName, Color] = {
	&"entrada": Color("#8fd3ff"), &"combate": Color("#e8f1ff"), &"tienda": Color("#ffd23c"), &"elite": Color("#ffb02e"),
	&"jefe": Color("#ff3b5c"), &"desafio": Color("#ff6f6f"), &"evento": Color("#c49bff"), &"tesoro": Color("#b6ff3c"),
	&"memoria": Color("#29f0ff"), &"boveda": Color("#ffe08a"), &"atajo": Color("#ff3bd4"),
	&"arena": Color("#ff3b5c"),
}
## Salas tranquilas: sin oleadas, tamaño mínimo.
const TRANQUILAS: Array[StringName] = [&"hub", &"tienda", &"entrada", &"evento", &"tesoro", &"memoria", &"boveda", &"atajo"]

# --- V2.2: vista del mapa del sector y minimapa (VistaMapa, MinimapaSala) ---

## Forma del nodo de cada tipo (dibujada por código bajo el icono): nunca se distinguen solo por el color.
## `desconocido` es un nodo bajo la niebla.
const FORMAS: Dictionary[StringName, StringName] = {
	&"entrada": &"circulo", &"combate": &"cuadrado", &"tienda": &"hexagono", &"elite": &"escudo", &"jefe": &"corona",
	&"desafio": &"triangulo", &"evento": &"rombo", &"tesoro": &"octogono", &"memoria": &"triangulo_inv",
	&"boveda": &"pentagono", &"atajo": &"flecha", &"arena": &"estrella", &"desconocido": &"nube",
}
## Letra de respaldo dentro de la forma si el icono del arte no carga.
const LETRAS: Dictionary[StringName, String] = {
	&"entrada": "»", &"combate": "x", &"tienda": "$", &"elite": "!", &"jefe": "☠", &"desafio": "▲", &"evento": "?",
	&"tesoro": "◆", &"memoria": "M", &"boveda": "B", &"atajo": "»", &"arena": "∞", &"desconocido": "?",
}
## Orden de la leyenda: tipos, marcas y caminos.
const LEYENDA_TIPOS: Array[StringName] = [&"entrada", &"combate", &"elite", &"tienda", &"tesoro", &"evento", &"desafio",
	&"memoria", &"boveda", &"atajo", &"jefe", &"desconocido"]
const LEYENDA_MARCAS: Array[StringName] = [&"m_actual", &"m_visitado", &"m_secreto", &"m_cofre", &"m_llave",
	&"l_visitado", &"l_disponible", &"l_bloqueado"]
## Pantalla completa: tamaño del dibujo del mapa, ancho del panel de detalle y lado de los nodos (px).
const VISTA_TAMANO: Vector2 = Vector2(820, 330)
const VISTA_DETALLE_ANCHO: float = 250.0
const VISTA_NODO: float = 34.0
const VISTA_NODO_MINI: float = 12.0
## Letra del rótulo de los nodos y de «Estás aquí» (px de diseño; Tema la escala y nunca baja de 12).
const VISTA_LETRA: int = 13
const MINI_LETRA: int = 12
## Navegación con cruceta / stick: espera antes de repetir y periodo de repetición (s); un vecino cuenta en una
## dirección si el coseno con ella supera NAV_COSENO.
const NAV_RETARDO: float = 0.38
const NAV_REPETICION: float = 0.14
const NAV_COSENO: float = 0.3
## Ratón: radio (en lados de nodo) en el que pasar por encima enfoca el nodo.
const RATON_RADIO: float = 0.9
## Caminos: punteado de los disponibles (px de trazo y hueco) y velocidad de su animación (px/s).
const TRAZO: float = 7.0
const HUECO: float = 5.0
const TRAZO_VELOCIDAD: float = 18.0
## Niebla: opacidad del velo y número de volutas por nodo oculto.
const NIEBLA_ALFA: float = 0.55
const NIEBLA_VOLUTAS: int = 3
const NIEBLA_COLOR: Color = Color("#3a2f5c")
## Minimapa de la HUD: tamaños (ajuste «minimapa_tamano»; «normal» = DatosArte.HUD_MINIMAPA) y cuándo se ve
## (ajuste «minimapa_visible»: «despejar» = como siempre, solo con la sala despejada; «siempre»).
const MINIMAPA_TAMANOS: Array[String] = ["pequeno", "normal", "grande"]
const MINIMAPA_MEDIDAS: Dictionary[String, Vector2] = {"pequeno": Vector2(168, 68), "normal": Vector2(200, 80), "grande": Vector2(248, 100)}
const MINIMAPA_VISIBLE: Array[String] = ["despejar", "siempre"]
## Modos del minimapa que alterna la acción minimapa (R3): sector, sector ampliado y sala actual.
const MINIMAPA_MODOS: Array[StringName] = [&"sector", &"ampliado", &"sala"]
## Minimapa de la sala: alto (el ancho sale de la proporción de la sala) y colores.
const SALA_SUELO: Color = Color("#2b3442")
const SALA_PARED: Color = Color("#6b7a90")
const SALA_OCULTA: Color = Color("#ff3bd4")
