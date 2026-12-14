class_name DatosZonas
extends RefCounted

const ESCALA: Array[float] = [1.0, 1.7, 2.5]
const POR_SALA: float = 0.06
## B-029 (revisión 7B, punto 3): el daño de los enemigos comunes escala aparte de su vida y mucho menos, para que
## ningún golpe común supere al del jefe de su sector ni el 25 % de la vida de la clase más frágil (tests/test_balance.gd).
const ESCALA_DANO: Array[float] = [1.0, 1.1, 1.2]
const POR_SALA_DANO: float = 0.02
const VIDA_ELITE: float = 2.5
const DANO_ELITE: float = 1.15
## V2.5: CERBERO baja de 19000 a 7000: con el tope de ritmo (DatosJefes.TOPE_RITMO) la vida solo frena a las builds
## flojas (la normal tardaba 185 s y la acababa el desgaste); a las fuertes las frena el tope (docs/BALANCE.md, v2.5).
const VIDA_JEFE: Array[float] = [7000.0, 25500.0, 72600.0]
const JEFES: Array[StringName] = [&"cerbero", &"archivista", &"arconte"]
const COSTES: Dictionary = {
	"escaner": 1, "centinela": 2, "cuarentena": 3, "gusano": 3,
	"cortafuegos": 4, "encriptador": 4, "espejo": 4, "daemon": 5, "guardia_kernel": 6, "glitch": 2,
}
const PESOS: Array[Dictionary] = [
	{"escaner": 6, "centinela": 4, "cuarentena": 2, "gusano": 2},
	{"escaner": 3, "centinela": 3, "cuarentena": 2, "gusano": 3, "cortafuegos": 4, "encriptador": 4, "espejo": 2},
	{"escaner": 2, "centinela": 3, "cuarentena": 1, "gusano": 2, "cortafuegos": 2, "encriptador": 2, "espejo": 2, "daemon": 3, "guardia_kernel": 3, "glitch": 4},
]
const PRESUPUESTO_BASE: int = 17
const PRESUPUESTO_ZONA: int = 7
const BITS_BAJA: int = 3
const DATOS_BAJA: int = 1
const BITS_PREMIO: int = 18
const CURA: float = 36.0
const PRECIOS: Dictionary = {&"curar": 12, &"artefacto": 24}
const PRECIOS_RAREZA: Dictionary = {"C": 18, "R": 24, "E": 32}
const EXPLOITS_TIENDA: int = 2
const PUERTAS_BASE: int = 2
const RADIO_PUERTA: float = 24.0
## V2.4: reglas de colocación de puertas en GeneradorSala (separación mínima, holgura sin decoración y bordes).
const PUERTA_SEPARACION_MIN: int = 5
const PUERTA_MARGEN_DECO: int = 2
## Espacio para iconos y previsión de antena a ambos lados de la puerta.
const PUERTA_MARGEN_ROTULO: int = 4
const PUERTA_BORDE_X: int = 3
const PUERTA_BORDE_Y: int = 2
## V2.5 (B4): alto del sprite de la puerta (px del mundo, apoya en el borde de abajo de su casilla).
const PUERTA_ALTO_SPRITE: float = 32.0
## V2.5 (B4): filas entre la puerta de arriba (rótulo y previsión debajo, ~3 casillas) y la del medio (rótulo encima, ~2
## casillas, más su sprite de 2) para que sus rótulos no se pisen (test_solapes_textos).
const PUERTA_SEPARACION_ROTULOS: int = 7


## V2.5 (B4): alto (px lógicos de pantalla, desde arriba) que ocupa el panel de acciones de la HUD con el minimapa fijo
## más alto de Opciones y el margen de los rótulos. No depende de la resolución: con stretch canvas_items + aspect
## expand la altura lógica es siempre la de referencia y lo que sobra es ancho. El minimapa ampliado (R3) es momentáneo:
## si tapa una puerta, la HUD atenúa el panel (Hud.atenuar_paneles).
static func alto_hud_arriba() -> float:
	var minimapa: float = DatosArte.HUD_MINIMAPA.y
	for medida: Vector2 in DatosMapa.MINIMAPA_MEDIDAS.values():
		minimapa = maxf(minimapa, medida.y)
	return DatosArte.HUD_MARGEN + DatosArte.HUD_PANEL_RELLENO_Y + DatosArte.HUD_ACCION + DatosArte.HUD_PANEL_SEPARACION \
		+ minimapa + DatosArte.HUD_MARGEN_ROTULOS


## V2.5 (B4): fila de la puerta de arriba a la derecha: la primera cuyo sprite entero queda bajo alto_hud_arriba con la
## cámara en su límite de arriba (zoom CAMARA_ZOOM). Antes era PUERTA_BORDE_Y (2) y el panel de acciones la tapaba.
static func fila_puerta_arriba() -> int:
	var alto_mundo: float = alto_hud_arriba() / CAMARA_ZOOM + PUERTA_ALTO_SPRITE
	return maxi(PUERTA_BORDE_Y, ceili(alto_mundo / DatosSala.TILE) - 1)


## V2.5 (B4): alto mínimo de una sala con tres puertas: la de arriba, la del medio a PUERTA_SEPARACION_ROTULOS y la de
## abajo a PUERTA_SEPARACION_MIN de esta, con su borde. Las salas más bajas (SALA_MINIMA) crecen lo justo.
static func alto_minimo_tres_puertas() -> int:
	return fila_puerta_arriba() + PUERTA_SEPARACION_ROTULOS + PUERTA_SEPARACION_MIN + PUERTA_BORDE_Y + 1


# Peligro de baldosa por zona: forma, daño base y estado (el daño escala con la zona).
const PELIGROS: Array[Dictionary] = [
	{"forma": &"laser", "dano": 3.0, "estado": &""},
	{"forma": &"baldosa", "dano": 0.0, "estado": &"lag"},
	# V2.2: en el Núcleo el suelo se calienta y quema (el dash apaga la quemadura).
	{"forma": &"baldosa", "dano": 6.0, "estado": &"quemado"},
]
## V2.2 (variedad de ataques): identidad de cada zona sobre los mismos enemigos (sin sprites nuevos). Por zona y tipo:
## `estado` que lleva uno de cada `cada` ataques («cargado»: su aviso sale con la forma y el color del estado y suena
## distinto), `charco` (estado del charco del Encriptador) y `arco` (lanza arcos eléctricos hacia un compañero cercano).
## Zona 1 Perímetro (vigilancia): marcas de rastreo que, si no rompes, llaman un refuerzo. Zona 2 Bóveda de Datos (los
## recuerdos guardados en frío): escarcha (Lag → congelar) y el Espejo «archiva» tu habilidad (silencio). Zona 3 Núcleo:
## sobrecarga, arcos eléctricos entre enemigos y quemaduras.
const VARIANTES: Array[Dictionary] = [
	{&"escaner": {"estado": &"marcado", "cada": 4}, &"centinela": {"estado": &"marcado", "cada": 3},
		&"cuarentena": {"estado": &"marcado", "cada": 2}},
	{&"escaner": {"estado": &"lag", "cada": 3}, &"gusano": {"estado": &"lag", "cada": 3}, &"centinela": {"estado": &"lag", "cada": 3},
		&"cortafuegos": {"estado": &"lag", "cada": 2}, &"espejo": {"estado": &"silencio", "cada": 2}, &"encriptador": {"charco": &"lag"}},
	{&"escaner": {"estado": &"sobrecarga", "cada": 4}, &"centinela": {"estado": &"sobrecarga", "cada": 3},
		&"cortafuegos": {"estado": &"quemado", "cada": 3}, &"cuarentena": {"estado": &"quemado", "cada": 2},
		&"espejo": {"estado": &"sobrecarga", "cada": 3}, &"encriptador": {"charco": &"quemado"},
		&"glitch": {"estado": &"quemado", "cada": 1}, &"guardia_kernel": {"estado": &"sobrecarga", "cada": 3, "arco": true},
		&"daemon": {"arco": true}},
]
## Desde esta sala (columna) del sector, y con Sobrecarga, los ataques cargados salen uno antes (nunca menos de 1 de cada 1).
const VARIANTE_SALA_DURA: int = 5
## Arcos eléctricos del Núcleo: cada cuánto, a qué distancia máxima de un compañero, aviso, duración, grosor y daño base.
const ARCO_CADA: float = 6.0
const ARCO_DISTANCIA: float = 120.0
const ARCO_AVISO: float = 0.9
const ARCO_DURACION: float = 0.25
const ARCO_ANCHO: float = 3.0
const ARCO_DANO: float = 5.0
const PELIGROS_POR_ZONA: int = 1
const PELIGROS_POR_SALA: float = 0.24

const AVISO_APARICION: float = 0.6
const PAUSA_OLEADA: float = 1.5
const CAMARA_ZOOM: float = 3.0
const CAMARA_ADELANTO: float = 17.0
const CAMARA_SUAVIZADO: float = 9.0

const PASOS: Array[StringName] = [&"entrada", &"combate", &"combate", &"tienda", &"combate", &"combate", &"elite", &"jefe"]
const PREMIOS: Array[StringName] = [&"exploit", &"bits", &"reparacion", &"artefacto"]

const SALA_MINIMA: Vector2i = Vector2i(28, 18)
const SALA_MAXIMA: Vector2i = Vector2i(44, 28)
const SALA_JEFE: Vector2i = Vector2i(40, 26)
const ARQUETIPOS: int = 6
const INTENTOS: int = 20
const DECORACIONES: int = 14
const PELIGROS_BASE: int = 2
const OLEADAS_MIN: int = 4
const OLEADAS_MAX: int = 5
const TRANSICION: float = 0.12
const BOT_VIDA_BAJA: float = 0.6
const BOT_RETIRADA: int = 10
const CACHE_DESTINOS: int = 32
const PESO_PELIGRO: float = 10.0
const FLUJO_PREMIOS: int = 1000

const ACENTOS: Array[Color] = [Color("#29f0ff"), Color("#ff3bd4"), Color("#ffb02e")]
const LUCES: Array[Color] = [Color("#2a6bff"), Color("#8a4bff"), Color("#fff3d6")]
const LASER_TILES: int = 4
const PELIGRO_AVISO: float = 0.85
const PELIGRO_ACTIVO: float = 0.85
const PELIGRO_REPOSO: float = 2.6
# Sala del sector en la que se presenta cada tipo nuevo de la zona: aparece solo en la primera oleada
# y no antes. Los tipos que no están en la tabla ya se conocen de zonas anteriores.
const PRESENTACION: Array[Dictionary] = [
	{1: &"escaner", 2: &"centinela", 4: &"cuarentena", 5: &"gusano"},
	{1: &"cortafuegos", 2: &"encriptador", 4: &"espejo"},
	{1: &"daemon", 2: &"guardia_kernel", 4: &"glitch"},
]
const A_DISTANCIA: Array[StringName] = [&"centinela", &"encriptador", &"espejo", &"daemon"]
# Máximo de tipos a distancia distintos en una misma oleada, por zona.
const MAX_TIPOS_DISTANCIA: Array[int] = [2, 4, 4]

## Escala de la vida de los enemigos en la sala `sala` (columna) de la zona.
static func escala(zona: int, sala: int) -> float:
	return ESCALA[zona - 1] * (1.0 + sala * POR_SALA)

## Escala del daño de los enemigos comunes (B-029: separada de la de vida).
static func escala_dano(zona: int, sala: int) -> float:
	return ESCALA_DANO[zona - 1] * (1.0 + sala * POR_SALA_DANO)

## Tipo de enemigo que se presenta en la sala indicada de la zona (&"" si ninguno).
static func presentado(zona: int, sala: int) -> StringName:
	return PRESENTACION[zona - 1].get(sala, &"")

## Tipos de la zona que aún no se han presentado en esa sala y por tanto no pueden aparecer.
static func pendientes(zona: int, sala: int) -> Array[StringName]:
	var lista: Array[StringName] = []
	# Antes de la primera presentación (sala de entrada) no se restringe nada.
	if sala < PRESENTACION[zona - 1].keys().min():
		return lista
	for indice: int in PRESENTACION[zona - 1]:
		if indice > sala:
			lista.append(PRESENTACION[zona - 1][indice])
	return lista

## V2.2: variante de ataque del tipo en la zona ({} si no tiene). `cada` ya ajustado por sala y Sobrecarga.
static func variante(zona: int, tipo: StringName, sala: int, sobrecarga: bool) -> Dictionary:
	var tabla: Dictionary = VARIANTES[clampi(zona, 1, VARIANTES.size()) - 1]
	if not tabla.has(tipo):
		return {}
	var fila: Dictionary = (tabla[tipo] as Dictionary).duplicate()
	if fila.has("cada"):
		fila["cada"] = maxi(1, int(fila["cada"]) - (1 if sala >= VARIANTE_SALA_DURA or sobrecarga else 0))
	return fila


static func peligros(zona: int, dificultad: int) -> int:
	return PELIGROS_BASE + (zona - 1) * PELIGROS_POR_ZONA + floori(dificultad * PELIGROS_POR_SALA)
