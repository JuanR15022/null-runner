class_name DatosArmasBotin
extends RefCounted

## V2.2 (pedido 8 de Juan): armas de botín y tipos de arma.
## - Armas de botín: no son de ninguna clase (no salen en el portal); caen de cofres, élites, jefes y tienda y las puede
##   llevar CUALQUIER personaje. Tienen el mismo formato que DatosArmas.ARMAS ("script", "modo", "dano", "cadencia",
##   "alcance", "arco") más "tipo". El arma inicial y las habilidades siguen siendo de la clase.
## - Tipos (familias): cada arma tiene uno (`tipo_de`); la tarjeta lo enseña con su icono y define cómo se siente
##   (retroceso, sacudida) y la afinidad: un arma de botín de un tipo afín a tu clase pega un AFINIDAD_FACTOR más.
## - Las armas de otra clase también pueden caer (AJENAS_PROB; solo las de la lista AJENAS).

const ARMAS: Dictionary[StringName, Dictionary] = {
	# Explosiva: granada que vuela hasta el punto apuntado (o el primer enemigo) y estalla en área; nunca te daña.
	&"lanzagranadas": {"clase": &"", "script": "res://src/jugador/ataque_granada.gd", "modo": &"proyectil", "tipo": &"explosiva",
		"dano": 40.0, "cadencia": 1.1, "alcance": 0.0, "arco": 0.0, "distancia_bot": 100.0},
	# Invocadora: cada ataque despliega un dron que dispara solo (máx. DRON_MAXIMO a la vez).
	&"lanzadrones": {"clase": &"", "script": "res://src/jugador/ataque_lanzadrones.gd", "modo": &"proyectil", "tipo": &"invocadora",
		"dano": 11.0, "cadencia": 0.7, "alcance": 0.0, "arco": 0.0, "distancia_bot": 110.0},
	# Carga: mantén el ataque para cargar; al soltar (o al llegar al máximo) dispara un rayo que atraviesa a todos.
	&"riel": {"clase": &"", "script": "res://src/jugador/ataque_riel.gd", "modo": &"rayo", "tipo": &"carga",
		"dano": 50.0, "cadencia": 1.1, "alcance": 0.0, "arco": 0.0, "distancia_bot": 120.0},
}

# --- Tipos de arma ---
const TIPOS: Array[StringName] = [&"cuerpo", &"latigo", &"pistola", &"escopeta", &"laser", &"onda", &"arrojadiza",
	&"explosiva", &"invocadora", &"carga"]
## Tipo de cada arma de clase (las de botín lo llevan en su fila). Un arma nueva sin fila aquí toma el de su modo.
const TIPO_ARMA: Dictionary[StringName, StringName] = {
	&"hacha": &"cuerpo", &"martillo": &"cuerpo", &"guanteletes": &"cuerpo", &"dagas": &"cuerpo", &"latigo": &"latigo",
	&"pistola": &"pistola", &"consola": &"pistola", &"escopeta": &"escopeta", &"laser": &"laser", &"modem": &"onda",
	&"cuchillas": &"arrojadiza", &"diapason": &"arrojadiza", &"enjambre": &"invocadora",
	# V2.2: armas iniciales de los personajes nuevos (las que no estén aquí toman el tipo de su modo).
	&"mortero": &"explosiva", &"bujia": &"cuerpo", &"revolver": &"pistola",
}
const TIPO_POR_MODO: Dictionary[StringName, StringName] = {&"cuerpo": &"cuerpo", &"proyectil": &"pistola", &"rayo": &"laser",
	&"cuchilla": &"arrojadiza"}
## Icono de cada tipo (el de un arma que lo representa; categoría "armas").
const TIPO_ICONO: Dictionary[StringName, StringName] = {
	&"cuerpo": &"hacha", &"latigo": &"latigo", &"pistola": &"pistola", &"escopeta": &"escopeta", &"laser": &"laser",
	&"onda": &"modem", &"arrojadiza": &"cuchillas", &"explosiva": &"lanzagranadas", &"invocadora": &"lanzadrones", &"carga": &"riel",
}
## Cómo se siente cada tipo al disparar: retroceso (empuje hacia atrás, px/s) y sacudida de cámara (0 = nada).
## Lo propio de cada arma (onda del martillo, perdigones...) sigue en su componente ataque_*.gd.
const SENSACION: Dictionary[StringName, Dictionary] = {
	&"pistola": {"retroceso": 14.0, "sacudida": 0.0},
	&"escopeta": {"retroceso": 70.0, "sacudida": 1.4},
	&"explosiva": {"retroceso": 40.0, "sacudida": 0.6},
	&"arrojadiza": {"retroceso": 10.0, "sacudida": 0.0},
	&"onda": {"retroceso": 24.0, "sacudida": 0.5},
}
const SACUDIDA_DURACION: float = 0.08

# --- Afinidad y armas ajenas ---
## Tipos afines a cada clase: un arma de BOTÍN de ese tipo pega AFINIDAD_FACTOR (las de la clase ya están calibradas).
const AFINIDAD: Dictionary[StringName, Array] = {
	&"rompehielos": [&"cuerpo", &"explosiva"], &"script_kiddie": [&"pistola", &"escopeta", &"laser", &"carga"],
	&"rootkit": [&"arrojadiza", &"latigo", &"explosiva"], &"daemonista": [&"invocadora", &"pistola"],
	&"phreaker": [&"onda", &"carga", &"arrojadiza"],
}
const AFINIDAD_FACTOR: float = 1.10
## Al crear un arma para una clase: probabilidad de que sea de botín y de que sea de otra clase (el resto, de la tuya).
const BOTIN_PROB: float = 0.30
const AJENAS_PROB: float = 0.15
## Armas de clase que pueden caer para OTRAS clases (no dependen de la pasiva de su clase: el enjambre, que usa los
## procesos de la Daemonista, no está; las armas iniciales de los personajes nuevos tampoco, son su seña).
const AJENAS: Array[StringName] = [&"hacha", &"martillo", &"guanteletes", &"pistola", &"escopeta", &"laser", &"dagas",
	&"cuchillas", &"latigo", &"consola", &"modem", &"diapason"]

# --- Dos ranuras ---
## Segundos sin poder atacar tras cambiar de arma (el cambio se nota, no se abusa).
const CAMBIO_TIEMPO: float = 0.22

# --- Lanzagranadas ---
const GRANADA_RADIO: float = 40.0
const GRANADA_VELOCIDAD: float = 300.0
const GRANADA_DISTANCIA: float = 140.0
const GRANADA_ALTURA: float = 18.0
const GRANADA_EMPUJE: float = 2.0
## Radio con el que la granada choca con un enemigo en vuelo.
const GRANADA_CHOQUE: float = 10.0

# --- Lanzadrones ---
const DRON_MAXIMO: int = 2
const DRON_DURACION: float = 6.0
const DRON_INTERVALO: float = 0.5
const DRON_RADIO: float = 150.0
const DRON_DISTANCIA: float = 26.0
const DRON_BALA: float = 360.0
## Pulso al desplegarse (fracción del daño, en área pequeña).
const DRON_PULSO_FACTOR: float = 1.0
const DRON_PULSO_RADIO: float = 22.0

# --- Cañón de riel ---
const RIEL_CARGA: float = 0.85
## Daño al soltar sin cargar (fracción del máximo).
const RIEL_MINIMO: float = 0.35
const RIEL_ALCANCE: float = 220.0
const RIEL_ANCHO: float = 7.0
const RIEL_RETROCESO: float = 110.0
const RIEL_SACUDIDA: float = 2.4
const RIEL_VISIBLE: float = 0.14

## Alcance mostrado en la tarjeta (px) para las armas sin "alcance" cuerpo a cuerpo.
const ALCANCE_VISIBLE: Dictionary[StringName, float] = {
	&"laser": DatosArmas.LASER_ALCANCE, &"cuchillas": DatosArmas.CUCHILLA_DISTANCIA, &"modem": DatosPersonajes.MODEM_ALCANCE,
	&"escopeta": DatosArmas.ESCOPETA_VELOCIDAD * DatosArmas.ESCOPETA_DURACION,
	&"lanzagranadas": GRANADA_DISTANCIA, &"lanzadrones": DRON_RADIO, &"riel": RIEL_ALCANCE,
}


static func es_botin(id: StringName) -> bool:
	return ARMAS.has(id)


## Fila de datos de cualquier arma (de clase o de botín); vacía si no existe.
static func fila(id: StringName) -> Dictionary:
	if DatosArmas.ARMAS.has(id):
		return DatosArmas.ARMAS[id]
	return ARMAS.get(id, {})


static func existe(id: StringName) -> bool:
	return not fila(id).is_empty()


## Todas las armas que se pueden encontrar: las de clase (en su orden) y las de botín.
static func todas() -> Array[StringName]:
	var lista: Array[StringName] = []
	lista.assign(DatosArmas.ARMAS.keys())
	for id: StringName in ARMAS:
		lista.append(id)
	return lista


static func tipo_de(id: StringName) -> StringName:
	var datos: Dictionary = fila(id)
	if datos.has("tipo"):
		return datos["tipo"]
	if TIPO_ARMA.has(id):
		return TIPO_ARMA[id]
	return TIPO_POR_MODO.get(StringName(datos.get("modo", &"cuerpo")), &"cuerpo")


## Clase dueña del arma (vacía en las de botín).
static func clase_de(id: StringName) -> StringName:
	return StringName(fila(id).get("clase", &""))


static func afin(clase: StringName, id: StringName) -> bool:
	return es_botin(id) and tipo_de(id) in AFINIDAD.get(clase, [])


## Multiplicador de daño por afinidad (solo armas de botín de un tipo afín a la clase).
static func factor_afinidad(clase: StringName, id: StringName) -> float:
	return AFINIDAD_FACTOR if afin(clase, id) else 1.0


## Armas de otra clase que pueden caer para `clase` (las de las 5 clases conocidas, sin las excluidas).
static func ajenas(clase: StringName) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in AJENAS:
		if DatosArmas.ARMAS.has(id) and clase_de(id) != clase:
			lista.append(id)
	return lista


## Base de un arma nueva para `clase`: de su clase, de botín o (menos) de otra clase. Siempre gasta dos números del
## azar para que el resto de la tirada no dependa de la rama.
static func elegir_base(clase: StringName, rng: RandomNumberGenerator) -> StringName:
	var tirada: float = rng.randf()
	var indice: int = rng.randi()
	var lista: Array = []
	if tirada < BOTIN_PROB:
		lista = ARMAS.keys()
	elif tirada < BOTIN_PROB + AJENAS_PROB:
		lista = ajenas(clase)
	if lista.is_empty():
		lista = DatosArmas.POR_CLASE[clase]["armas"] if DatosArmas.POR_CLASE.has(clase) else DatosArmas.ARMAS.keys()
	return StringName(lista[indice % lista.size()])


## Golpes efectivos por ataque contra un blanco (como DatosArmas.GOLPES_POR_ATAQUE).
static func golpes_por_ataque(id: StringName) -> float:
	match id:
		&"lanzadrones":
			# Pulso + los disparos de su dron durante su vida, repartidos por despliegue.
			return DRON_PULSO_FACTOR + minf(DRON_DURACION, DRON_MAXIMO / float(ARMAS[id]["cadencia"])) / DRON_INTERVALO
	return float(DatosArmas.GOLPES_POR_ATAQUE.get(id, 1.0))


## Daño por segundo nominal (un blanco, sin exploits) de la base.
static func dps_base(id: StringName) -> float:
	if DatosArmas.ARMAS.has(id):
		return DatosArmas.dps_efectivo(id)
	var datos: Dictionary = ARMAS.get(id, {})
	if datos.is_empty():
		return 0.0
	if id == &"riel":
		return float(datos["dano"]) / RIEL_CARGA
	return float(datos["dano"]) * float(datos["cadencia"]) * golpes_por_ataque(id)


## Alcance de la tarjeta en px.
static func alcance(id: StringName) -> float:
	var datos: Dictionary = fila(id)
	if float(datos.get("alcance", 0.0)) > 0.0:
		return float(datos["alcance"])
	return float(ALCANCE_VISIBLE.get(id, DatosClases.BALA_VELOCIDAD * DatosCombate.PROYECTIL_DURACION))
