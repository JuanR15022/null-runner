class_name DatosHub
extends RefCounted

## Hub que crece (GDD §14.7): /dev/null como varias zonas unidas por pasillos. Cada zona se abre con el progreso
## (mini-escena y cartel NUEVO la primera vez). Rectángulos en tiles; los pasillos unen cada zona con la Plaza.

const TAMANO: Vector2i = Vector2i(78, 50)
## "rect": interior de la zona. "puerta": casilla del pasillo que la une a su "madre". "puestos": interactuables (tiles).
const ZONAS: Dictionary[StringName, Dictionary] = {
	&"plaza": {"rect": Rect2i(30, 19, 18, 12), "si": "siempre",
		"puestos": {&"eco": Vector2i(34, 22), &"luci": Vector2i(34, 28), &"armario": Vector2i(43, 22), &"portal": Vector2i(45, 25), &"gato": Vector2i(38, 29), &"cartel": Vector2i(39, 21)}},
	&"taller": {"rect": Rect2i(30, 4, 18, 10), "si": "siempre", "madre": &"plaza",
		"puestos": {&"parche": Vector2i(38, 8)}},
	&"archivo": {"rect": Rect2i(54, 4, 18, 10), "si": "fragmento", "madre": &"taller",
		"puestos": {&"archivo": Vector2i(62, 8)}},
	&"rincon_bit": {"rect": Rect2i(6, 19, 18, 12), "si": "bit", "madre": &"plaza",
		"puestos": {&"bit": Vector2i(14, 24)}},
	&"sala_espejos": {"rect": Rect2i(54, 19, 18, 12), "si": "npc:cuatro_cero_cuatro", "madre": &"plaza",
		"puestos": {&"cuatro_cero_cuatro": Vector2i(57, 21)}},
	&"tablon": {"rect": Rect2i(30, 36, 18, 10), "si": "npc:kernel_panico", "madre": &"plaza",
		"puestos": {&"kernel_panico": Vector2i(36, 40), &"tablon": Vector2i(41, 40)}},
	&"buzon": {"rect": Rect2i(6, 36, 18, 10), "si": "npc:cartero", "madre": &"tablon",
		"puestos": {&"cartero": Vector2i(13, 40), &"buzon": Vector2i(17, 40)}},
	&"altar_cobol": {"rect": Rect2i(54, 36, 18, 10), "si": "npc:abuela_cobol", "madre": &"tablon",
		"puestos": {&"abuela_cobol": Vector2i(61, 40), &"altar": Vector2i(65, 40)}},
	&"mirador": {"rect": Rect2i(6, 4, 18, 10), "si": "final", "madre": &"taller",
		"puestos": {&"sobrecarga": Vector2i(12, 8), &"vista": Vector2i(17, 7)}},
}
const ORDEN: Array[StringName] = [&"plaza", &"taller", &"archivo", &"rincon_bit", &"sala_espejos", &"tablon", &"buzon", &"altar_cobol", &"mirador"]
## Sala del desarrollador tras la pared agrietada de la esquina inferior izquierda de la Plaza (siempre existe).
const GRIETA: Vector2i = Vector2i(29, 30)
const SALA_DEV_INTERIOR: Rect2i = Rect2i(25, 29, 4, 6)
## Velo que tapa la sala del desarrollador hasta romper la pared (fase 6).
const VELO_DEV: Color = Color(0.02, 0.02, 0.04, 1.0)
## Posiciones del gato de píxeles: cambia en cada visita al hub (V2-1: la del taller, a 2 casillas de la bobina, que es sólida).
const GATO_SITIOS: Array[Vector2i] = [Vector2i(38, 29), Vector2i(46, 20), Vector2i(31, 20), Vector2i(42, 9), Vector2i(36, 12), Vector2i(31, 29)]
const GATO_CARICIAS: int = 10
## Maniquíes de la Sala de espejos y ventana del medidor de daño por segundo.
const MANIQUIES: Array[Vector2i] = [Vector2i(63, 23), Vector2i(67, 26), Vector2i(63, 28)]
const MANIQUI_VIDA: float = 100000.0
const DPS_VENTANA: float = 3.0
## Carteles según las muertes: umbral → clave.
const CARTELES: Array[Array] = [[0, "CARTEL_0"], [1, "CARTEL_1"], [5, "CARTEL_5"], [10, "CARTEL_10"], [25, "CARTEL_25"]]
## Jardín de píxeles de BIT: una flor por victoria (hasta el máximo).
const JARDIN_MAXIMO: int = 24
## Encargo que el Cartero deja al empezar: una llave del cupo del primer sector.
const CARTERO_LLAVES: int = 1
const RADIO: float = 26.0
## V2.2: distancia a la que una entrada sellada muestra su cartel, y colores del sellado.
const RADIO_SELLADA: float = 44.0
const SELLADA_TINTE: Color = Color(0.42, 0.44, 0.52, 1.0)
const SELLADA_FONDO: Color = Color(0.03, 0.04, 0.07, 0.9)
const SELLADA_METAL: Color = Color("#ffb02e")
## Pasos como mucho para separar un rótulo del mundo de los demás (V2-1).
const ROTULO_INTENTOS: int = 12
const NUEVO_COLOR: Color = Color("#b6ff3c")


## V2.1: pies (píxeles del mundo, borde inferior centrado) de un arco de 32 x 32 que enmarca el hueco de 2 casillas de un
## pasillo en el muro de `rect`. `lado` es la dirección en la que se sale (UP, DOWN, LEFT, RIGHT) y `fila` la primera de las
## dos casillas del hueco a lo largo del muro (columna si el lado es arriba o abajo, fila si es izquierda o derecha). El
## pasillo mide 2 casillas (_pasillo): el arco las cubre justo, centrado en el hueco y no en una arista.
static func pie_arco(rect: Rect2i, lado: Vector2i, fila: int) -> Vector2:
	var tile: float = float(DatosSala.TILE)
	if lado == Vector2i.UP:
		return Vector2(fila + 1, rect.position.y + 1) * tile
	if lado == Vector2i.DOWN:
		return Vector2(fila + 1, rect.end.y + 1) * tile
	if lado == Vector2i.LEFT:
		return Vector2(rect.position.x, fila + 2) * tile
	return Vector2(rect.end.x, fila + 2) * tile


## V2.2: lado del muro de la zona madre por el que sale el pasillo hacia `zona` (mismo criterio que Hub._pasillo).
## ZERO si la zona no tiene madre (la Plaza).
static func lado_entrada(zona: StringName) -> Vector2i:
	var madre: StringName = ZONAS[zona].get("madre", &"")
	if madre == &"":
		return Vector2i.ZERO
	var rect_madre: Rect2i = ZONAS[madre]["rect"]
	var rect: Rect2i = ZONAS[zona]["rect"]
	var a: Vector2i = rect_madre.get_center()
	var b: Vector2i = rect.get_center()
	if a.x == b.x or absi(a.x - b.x) < absi(a.y - b.y):
		return Vector2i.UP if b.y < a.y else Vector2i.DOWN
	return Vector2i.LEFT if b.x < a.x else Vector2i.RIGHT


## V2.2: pies del arco de entrada de una zona: en el muro de su madre, enmarcando el hueco del pasillo que lleva a ella.
## Antes cada zona llevaba el arco en su propio muro de arriba, hubiera pasillo o no: parecían puertas a ninguna parte.
static func pie_entrada(zona: StringName) -> Vector2:
	var lado: Vector2i = lado_entrada(zona)
	var madre: StringName = ZONAS[zona].get("madre", &"")
	var rect_madre: Rect2i = ZONAS[madre]["rect"]
	var centro: Vector2i = rect_madre.get_center()
	return pie_arco(rect_madre, lado, centro.x if lado.x == 0 else centro.y)


## V2.2: primera casilla del pasillo al otro lado del muro de la madre (suelo si la zona está abierta, muro si no).
static func casilla_tras_entrada(zona: StringName) -> Vector2i:
	var lado: Vector2i = lado_entrada(zona)
	var madre: StringName = ZONAS[zona].get("madre", &"")
	var rect_madre: Rect2i = ZONAS[madre]["rect"]
	var centro: Vector2i = rect_madre.get_center()
	if lado == Vector2i.UP:
		return Vector2i(centro.x, rect_madre.position.y - 1)
	if lado == Vector2i.DOWN:
		return Vector2i(centro.x, rect_madre.end.y)
	if lado == Vector2i.LEFT:
		return Vector2i(rect_madre.position.x - 1, centro.y)
	return Vector2i(rect_madre.end.x, centro.y)


## V2.2: todas las entradas que se ven en el hub: una por zona cuya madre está abierta. "abierta" dice si el pasillo existe;
## si no, la entrada se dibuja sellada (candado y cartel con lo que la abre).
static func entradas(historia: Dictionary, meta: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for id: StringName in ORDEN:
		var madre: StringName = ZONAS[id].get("madre", &"")
		if madre == &"" or not abierta(madre, historia, meta):
			continue
		lista.append({"zona": id, "madre": madre, "lado": lado_entrada(id), "pie": pie_entrada(id),
			"tras": casilla_tras_entrada(id), "abierta": abierta(id, historia, meta)})
	return lista


## V2.2: clave del texto que dice qué abre una entrada sellada (según la condición de la zona).
static func motivo_sellada(zona: StringName) -> String:
	var condicion: String = ZONAS[zona]["si"]
	return "HUB_SELLADA_" + condicion.get_slice(":", 0).to_upper()


## Zonas abiertas según el progreso guardado.
static func abiertas(historia: Dictionary, meta: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in ORDEN:
		if abierta(id, historia, meta):
			lista.append(id)
	return lista


static func abierta(id: StringName, historia: Dictionary, meta: Dictionary) -> bool:
	# V2.1: en el modo prueba (código secreto) el Sótano está abierto entero.
	if DatosCodigos.visible():
		return true
	var condicion: String = ZONAS[id]["si"]
	var madre: StringName = ZONAS[id].get("madre", &"")
	if madre != &"" and not abierta(madre, historia, meta):
		return false
	match condicion:
		"siempre":
			return true
		"fragmento":
			return not historia.get("fragmentos", []).is_empty()
		"bit":
			return historia.get("bit_en_hub", false)
		"final":
			return not meta.get("finales", []).is_empty()
	if condicion.begins_with("npc:"):
		return condicion.get_slice(":", 1) in historia.get("escondidos_hub", [])
	return false


## Zonas que se abrieron desde la última visita (y se marcan como vistas). Las de base no cuentan como nuevas.
static func nuevas(historia: Dictionary, meta: Dictionary) -> Array[StringName]:
	var vistas: Array = historia.get_or_add("hub_abiertas", [])
	var lista: Array[StringName] = []
	for id: StringName in abiertas(historia, meta):
		if not String(id) in vistas:
			vistas.append(String(id))
			if ZONAS[id]["si"] != "siempre":
				lista.append(id)
				historia.get_or_add("hub_nuevas", []).append(String(id))
	return lista


## Mini-escena de cada zona nueva (GDD §14.7): cartel con su nombre (HUB_ZONA_<ID>) y una línea de ECO que avanza sola.
static func pasos_apertura(zonas: Array[StringName]) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = []
	for zona: StringName in zonas:
		pasos.append({"quien": &"eco", "texto": "HUB_ECO_" + String(zona).to_upper()})
	return pasos


static func cartel_muertes(meta: Dictionary) -> String:
	var muertes: int = int(meta.get("partidas", 0)) - int(meta.get("victorias", 0))
	var clave: String = CARTELES[0][1]
	for fila: Array in CARTELES:
		if muertes >= int(fila[0]):
			clave = fila[1]
	return clave


static func sitio_gato(historia: Dictionary) -> Vector2i:
	return GATO_SITIOS[int(historia.get("visitas_hub", 0)) % GATO_SITIOS.size()]
