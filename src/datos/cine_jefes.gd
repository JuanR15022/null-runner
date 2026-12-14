class_name DatosCineJefes
extends RefCounted

## V2.1: cinemáticas de jefe (entrada, cambio de fase, derrota). Todos los números, colores y claves de texto viven aquí;
## la lógica está en src/cine/cine_jefe.gd (CineJefe). Las duraciones son segundos reales (no dependen de Engine.time_scale).

## La entrada larga dura entre ENTRADA_MIN y ENTRADA_MAX; la corta (segundo encuentro, Arcade) no pasa de CORTA_MAX.
const ENTRADA_MIN: float = 3.0
const ENTRADA_MAX: float = 6.0
const CORTA_MAX: float = 1.5
## La entrada ignora los botones este tiempo (no se salta sin querer con la tecla con la que se entró).
const BLOQUEO_SALTO: float = 0.3
## Pelea: segundos de calma del jefe (presentación) tras la entrada antes de su primer patrón.
const GRACIA: float = 0.5
## Capa del CanvasLayer de la cinemática (sobre la HUD, que va en la 3, y bajo los menús, en la 5).
const CAPA: int = 8
## Cámara: zoom sobre el jefe, golpe de zoom al aparecer y desvío para que el cartel quede bajo él.
const ZOOM_JEFE: float = 3.5
const ZOOM_GOLPE: float = 4.0
const CAMARA_DESVIO: Vector2 = Vector2(0.0, 22.0)
## Destello blanco del golpe (s) y su opacidad máxima.
const DESTELLO_DURACION: float = 0.35
const DESTELLO_ALFA: float = 0.85
## Cartel: tamaños de fuente y contornos (Precalentar los rasteriza en el menú para que no haya tirón al salir el cartel).
const TAM_NOMBRE: int = 92
const CONTORNO_NOMBRE: int = 10
const TAM_TITULO: int = 26
const TAM_ETIQUETA: int = 16
const TAM_FASE: int = 46
## Margen lateral (px) del rótulo grande de las cinemáticas: el título se encoge hasta caber en una línea entre ellos.
const ROTULO_MARGEN: float = 40.0
const CONTORNO_CARTEL: int = 6
const ESPACIADO_TITULO: int = 5
const PRECALENTAR: Array[Vector2i] = [Vector2i(TAM_NOMBRE, CONTORNO_NOMBRE), Vector2i(TAM_TITULO, CONTORNO_CARTEL),
	Vector2i(TAM_FASE, CONTORNO_CARTEL), Vector2i(TAM_ETIQUETA, 4)]
## Caracteres que se ven mientras el rótulo se descifra (todos están en el atlas de glifos que precalienta Precalentar).
const GLIFOS_CIFRADO: String = "01%+-/?!"
## Ambiente de la sala durante la cinemática = el original multiplicado por este factor (oscurecer) y luego el tinte.
const OSCURO_FACTOR: float = 0.28

## Etapas de la entrada larga (id, dur) y de la corta. "aparicion" y "cartel" las ajusta cada jefe.
const ENTRADA_ETAPAS: Array[Dictionary] = [
	{"id": &"corte", "dur": 0.35}, {"id": &"viaje", "dur": 0.8}, {"id": &"aparicion", "dur": 1.0},
	{"id": &"golpe", "dur": 0.2}, {"id": &"cartel", "dur": 1.5}, {"id": &"retorno", "dur": 0.6},
]
const CORTA_ETAPAS: Array[Dictionary] = [
	{"id": &"corte", "dur": 0.15}, {"id": &"viaje", "dur": 0.25}, {"id": &"golpe", "dur": 0.15},
	{"id": &"cartel", "dur": 0.55}, {"id": &"retorno", "dur": 0.3},
]
## Cambio de fase (no pausa el juego: el jefe ya está invulnerable DatosJefes.TRANSICION s).
const FASE_ETAPAS: Array[Dictionary] = [{"id": &"impacto", "dur": 0.12}, {"id": &"cartel", "dur": 0.95}]
const FASE_HIT_STOP_MS: float = 90.0
## Derrota: cámara lenta, destello y cartel. La escala y los segundos de la cámara lenta salen de aquí.
const DERROTA_ETAPAS: Array[Dictionary] = [{"id": &"lenta", "dur": 1.5}, {"id": &"brillo", "dur": 0.8}, {"id": &"cartel", "dur": 1.2}]
const LENTA_ESCALA: float = 0.22
const LENTA_SEGUNDOS: float = 1.2
## Estallidos encadenados en la cámara lenta (segundos desde el inicio y radio de dispersión en px).
const ESTALLIDOS: Array[float] = [0.0, 0.18, 0.34, 0.5, 0.68, 0.9]
const ESTALLIDO_RADIO: float = 22.0
const DERROTA_ZOOM: float = 3.4
## La derrota no se salta con el ataque (el jugador sigue peleando): solo con aceptar o pausa.
const DERROTA_BLOQUEO: float = 0.4

## Datos por jefe. color = el del jefe; oscuro = ambiente durante la aparición; tinte = ambiente tras el golpe.
## aparicion/cartel = segundos de esas etapas en la entrada larga.
const JEFES: Dictionary[StringName, Dictionary] = {
	&"cerbero": {"color": Color("#ff9a3c"), "oscuro": Color("#1a0c06"), "tinte": Color("#5a2a10"), "aparicion": 1.0, "cartel": 1.5,
		"nombre": "CERBERO", "titulo": "CERBERO_TITULO", "etiqueta": "CINE_CERBERO_ETIQUETA", "terminal": ["CINE_CERBERO_T1"],
		"fases": {2: "CINE_CERBERO_F2", 3: "CINE_CERBERO_F3"}, "derrota": "CINE_CERBERO_DERROTA"},
	&"archivista": {"color": Color("#ff4fd8"), "oscuro": Color("#14051a"), "tinte": Color("#4a1050"), "aparicion": 1.2, "cartel": 1.5,
		"nombre": "ARCHIVISTA", "titulo": "ARCHIVISTA_TITULO", "etiqueta": "CINE_ARCHIVISTA_ETIQUETA", "terminal": ["CINE_ARCHIVISTA_T1"],
		"fases": {2: "CINE_ARCHIVISTA_F2", 3: "CINE_ARCHIVISTA_F3"}, "derrota": "CINE_ARCHIVISTA_DERROTA"},
	&"arconte": {"color": Color("#ffe9a8"), "oscuro": Color("#020204"), "tinte": Color("#3a3018"), "aparicion": 1.6, "cartel": 1.7,
		"nombre": "ARCONTE", "titulo": "ARCONTE_TITULO", "etiqueta": "CINE_ARCONTE_ETIQUETA", "terminal": ["CINE_ARCONTE_T1", "CINE_ARCONTE_T2"],
		"fases": {2: "CINE_ARCONTE_F2", 3: "CINE_ARCONTE_F3"}, "derrota": "CINE_ARCONTE_DERROTA"},
}
## Claves comunes.
const CLAVE_FASE: String = "CINE_FASE"


static func datos(id: StringName) -> Dictionary:
	return JEFES.get(id, JEFES[&"cerbero"])


## Etapas [{id, dur}] de la entrada del jefe (la corta no lleva aparición propia).
static func etapas(id: StringName, corta: bool) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var propios: Dictionary = datos(id)
	for base: Dictionary in (CORTA_ETAPAS if corta else ENTRADA_ETAPAS):
		var fila: Dictionary = base.duplicate()
		if not corta and propios.has(String(fila["id"])):
			fila["dur"] = float(propios[String(fila["id"])])
		lista.append(fila)
	return lista


static func duracion(lista: Array[Dictionary]) -> float:
	var total: float = 0.0
	for fila: Dictionary in lista:
		total += float(fila["dur"])
	return total


## Todas las claves de texto que usa un jefe (las pruebas comprueban es/en de cada una).
static func claves(id: StringName) -> Array[String]:
	var propios: Dictionary = datos(id)
	var lista: Array[String] = [String(propios["nombre"]), String(propios["titulo"]), String(propios["etiqueta"]), String(propios["derrota"])]
	for clave: String in propios["terminal"]:
		lista.append(clave)
	for fase: int in propios["fases"]:
		lista.append(String(propios["fases"][fase]))
	return lista
