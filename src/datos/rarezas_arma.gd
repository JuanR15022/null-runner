class_name DatosRarezasArma
extends RefCounted

## V2-3: armas con rareza («firmware»). Un arma encontrada es {"base": id de DatosArmas.ARMAS de la clase,
## "rareza", "modulos": [ids], "legendario": id o ""}. La lógica de los módulos y legendarios vive en
## src/mejoras/gestor_arma.gd; aquí solo los números.

const COMUN: StringName = &"comun"
const RARA: StringName = &"rara"
const EPICA: StringName = &"epica"
const LEGENDARIA: StringName = &"legendaria"
const ORDEN: Array[StringName] = [COMUN, RARA, EPICA, LEGENDARIA]

## Color (tinta, azul, violeta, ámbar), módulos, multiplicador de daño, bits al desmontar y precio en tienda.
## El multiplicador es pequeño a propósito: lo que cambia el juego son los módulos.
const RAREZAS: Dictionary[StringName, Dictionary] = {
	COMUN: {"color": Color("#e8f1ff"), "modulos": 0, "dano": 1.0, "desmontar": 6, "precio": 20},
	RARA: {"color": Color("#4d8dff"), "modulos": 1, "dano": 1.06, "desmontar": 12, "precio": 38},
	EPICA: {"color": Color("#b482ff"), "modulos": 2, "dano": 1.12, "desmontar": 24, "precio": 65},
	LEGENDARIA: {"color": Color("#ffb02e"), "modulos": 1, "dano": 1.18, "desmontar": 50, "precio": 120},
}
## Pesos de rareza por sector (común, rara, épica, legendaria; suman 100).
const PESOS_SECTOR: Array[Array] = [[62, 28, 9, 1], [45, 35, 16, 4], [30, 38, 24, 8]]
## Cada punto de `suerte` pasa este peso de común a los escalones de arriba, repartido así (rara, épica, legendaria).
const SUERTE_PESO: float = 5.0
const SUERTE_REPARTO: Array[float] = [0.0, 0.5, 0.35, 0.15]
## V2.2: TABLA ÚNICA de «de dónde sale cada rareza» (la lee la Armería del Archivo y la usa toda la caída de armas).
## Por fuente: "prob" (de soltar arma), "minima" y "maxima" (la tirada del sector se acota a ese tramo), "legendaria"
## (probabilidad mínima de legendaria, aparte de la tabla; o el peso del sector si es mayor) y "texto" (clave visible).
## - cofre: el de las salas de tesoro (común o rara; su rareza se ve en el cofre antes de abrirlo).
## - cofre_oculto: el de las salas ocultas (rara o épica). cofre_llave: el de cerradura (épica o legendaria).
## - desafio: al cumplir un desafío cae un arma rara o épica. jefe: épica o legendaria, siempre.
## - elite: a veces (rara o mejor). boveda: a veces (hasta legendaria). tienda: hasta épica. comerciante: un escalón más.
const FUENTES: Dictionary[StringName, Dictionary] = {
	&"cofre": {"prob": 1.0, "minima": COMUN, "maxima": RARA, "legendaria": 0.0, "texto": "FUENTE_COFRE"},
	&"cofre_oculto": {"prob": 1.0, "minima": RARA, "maxima": EPICA, "legendaria": 0.0, "texto": "FUENTE_COFRE_OCULTO"},
	&"cofre_llave": {"prob": 1.0, "minima": EPICA, "maxima": LEGENDARIA, "legendaria": 0.12, "texto": "FUENTE_COFRE_LLAVE"},
	&"desafio": {"prob": 1.0, "minima": RARA, "maxima": EPICA, "legendaria": 0.0, "texto": "FUENTE_DESAFIO"},
	&"jefe": {"prob": 1.0, "minima": EPICA, "maxima": LEGENDARIA, "legendaria": 0.15, "texto": "FUENTE_JEFE"},
	&"elite": {"prob": 0.35, "minima": RARA, "maxima": LEGENDARIA, "legendaria": 0.03, "texto": "FUENTE_ELITE"},
	&"boveda": {"prob": 0.40, "minima": COMUN, "maxima": LEGENDARIA, "legendaria": 0.08, "texto": "FUENTE_BOVEDA"},
	&"tienda": {"prob": 1.0, "minima": COMUN, "maxima": EPICA, "legendaria": 0.0, "texto": "FUENTE_TIENDA"},
	&"comerciante": {"prob": 1.0, "minima": RARA, "maxima": EPICA, "legendaria": 0.0, "texto": "FUENTE_COMERCIANTE"},
	# Respaldo de la V2-3 (cofres de antes de la V2.2 en una partida guardada: tesoro y sala oculta).
	&"tesoro": {"prob": 0.40, "minima": COMUN, "maxima": EPICA, "legendaria": 0.0, "texto": "FUENTE_COFRE"},
	&"oculta": {"prob": 0.25, "minima": COMUN, "maxima": EPICA, "legendaria": 0.0, "texto": "FUENTE_COFRE_OCULTO"},
}
## Fuentes que salen en la Armería (en este orden).
const FUENTES_ARCHIVO: Array[StringName] = [&"cofre", &"cofre_oculto", &"desafio", &"cofre_llave", &"elite", &"jefe", &"tienda", &"comerciante"]
## Compatibilidad con la V2-3 (se derivan de FUENTES).
const LEGENDARIA_FUENTE: Dictionary[StringName, float] = {&"jefe": 0.15, &"boveda": 0.08, &"elite": 0.03, &"cofre_llave": 0.12}
const MINIMA_FUENTE: Dictionary[StringName, StringName] = {&"jefe": EPICA}
## Rótulo y brillo de los cofres de arma: la rareza que guarda cada cofre se tira al poblar la sala (rng de mundo propio,
## FLUJO_COFRE) y se ve antes de abrirlo.
const FLUJO_COFRE: int = 3300
## Haz de luz del arma en el suelo (y del cofre de arma) por rareza: alto (px), ancho, partículas por segundo (0 = sin
## partículas) y destello periódico (s; 0 = no). Más alto y vistoso cuanto más rara.
const HAZ: Dictionary[StringName, Dictionary] = {
	COMUN: {"alto": 26.0, "ancho": 3.0, "particulas": 0.0, "destello": 0.0},
	RARA: {"alto": 40.0, "ancho": 4.5, "particulas": 2.0, "destello": 0.0},
	EPICA: {"alto": 58.0, "ancho": 6.0, "particulas": 4.0, "destello": 0.0},
	LEGENDARIA: {"alto": 84.0, "ancho": 7.5, "particulas": 7.0, "destello": 2.4},
}
## Escala de partículas mínima (Ajustes) para las partículas del haz (en el preset bajo, sin ellas).
const HAZ_ESCALA_MINIMA: float = 0.75
## Distancia (px) a la que el arma del suelo enseña su rótulo y su tarjeta.
const RADIO_TARJETA: float = 40.0
## Al equipar otra, la anterior se desmonta sola por esta fracción de sus bits.
const DESMONTAR_SOLA: float = 0.5
## Distancia (casillas) a la que cae el arma desde el jugador o el cofre.
const CAIDA_DESPLAZAMIENTO: Vector2i = Vector2i(2, 1)
## V2.5: segundos que el arma soltada en un intercambio no se puede recoger (una doble pulsación no la devuelve a la mano).
const RECOGER_ESPERA: float = 0.5

## Género y número del nombre de cada arma (para «Hacha épica», «Martillo épico», «Dagas épicas»...).
const GENERO: Dictionary[StringName, String] = {&"hacha": "F", &"martillo": "M", &"guanteletes": "MP", &"pistola": "F",
	&"escopeta": "F", &"laser": "M", &"dagas": "FP", &"cuchillas": "FP", &"latigo": "M",
	&"consola": "F", &"enjambre": "M", &"modem": "M", &"diapason": "M",
	# V2.2: armas de botín (DatosArmasBotin) e iniciales de los personajes nuevos.
	&"lanzagranadas": "M", &"lanzadrones": "M", &"riel": "M", &"mortero": "M", &"bujia": "F", &"baliza": "F", &"revolver": "M"}

# --- Módulos (10) ---
const MODULOS: Array[StringName] = [&"eco", &"fragmentacion", &"sobretension", &"iman", &"desfase", &"centinela",
	&"parasito", &"carga", &"minero", &"polaridad"]
## Color HDR del FX de cada módulo y del rótulo.
const COLOR_MODULO: Dictionary[StringName, Color] = {
	&"eco": Color("#29f0ff"), &"fragmentacion": Color("#ff9a3c"), &"sobretension": Color("#fff36b"), &"iman": Color("#8a4bff"),
	&"desfase": Color("#7dffef"), &"centinela": Color("#b6ff3c"), &"parasito": Color("#ff3b8a"), &"carga": Color("#ffd23c"),
	&"minero": Color("#ffd23c"), &"polaridad": Color("#ff6b3c"),
}
const ECO_CADA: int = 4
const ECO_RETARDO: float = 0.2
const ECO_FACTOR: float = 0.6
const FRAGMENTOS: int = 6
const FRAGMENTO_FACTOR: float = 0.3
const FRAGMENTO_VELOCIDAD: float = 260.0
const FRAGMENTO_DURACION: float = 0.35
## Balance (tope +35 % del DPS esperado, tests/test_armas.gd): el pedido decía +8 % hasta +40 %; queda +5 % hasta +25 %.
const SOBRETENSION_PASO: float = 0.05
const SOBRETENSION_MAXIMO: float = 0.25
const SOBRETENSION_VENTANA: float = 2.0
const IMAN_RADIO: float = 64.0
const IMAN_TIRON: float = 40.0
const DESFASE_ATAQUES: int = 3
const DESFASE_CADENCIA: float = 0.30
const CENTINELA_QUIETO: float = 0.8
## Balance: el pedido decía +30 % de daño; queda +20 % (el alcance sigue +25 %).
const CENTINELA_DANO: float = 0.20
const CENTINELA_ALCANCE: float = 0.25
const CENTINELA_VELOCIDAD_MINIMA: float = 5.0
const PARASITO_GOLPES: int = 10
const PARASITO_CURA: float = 0.02
const CARGA_CADA: int = 6
const CARGA_FACTOR: float = 2.2
const CARGA_EMPUJE: float = 3.0
const MINERO_BITS: int = 1
const MINERO_LLAVE: float = 0.06
const POLARIDAD_PERIODO: float = 5.0
const POLARIDAD_PROB: float = 0.25

# --- Efectos legendarios (6; uno por arma legendaria) ---
## "modos": modos de arma compatibles (vacío = todos).
const LEGENDARIOS: Dictionary[StringName, Dictionary] = {
	&"segfault": {"color": Color("#ff3b5c"), "modos": []},
	&"fork_fantasma": {"color": Color("#c9b8ff"), "modos": [&"cuerpo", &"proyectil", &"cuchilla"]},
	&"kernel_panic": {"color": Color("#7dc8ff"), "modos": []},
	&"desbordamiento": {"color": Color("#ffb02e"), "modos": []},
	&"dia_cero": {"color": Color("#b6ff3c"), "modos": []},
	&"ttl": {"color": Color("#ff6bd5"), "modos": []},
}
const SEGFAULT_DURACION: float = 2.0
const SEGFAULT_FACTOR: float = 0.4
const SEGFAULT_RADIO: float = 28.0
const SEGFAULT_MAXIMO: int = 3
const SEGFAULT_TICK: float = 0.25
const FANTASMA_FACTOR: float = 0.4
const PANICO_BAJAS: int = 20
const PANICO_CONGELA: float = 1.5
const DESBORDAMIENTO_SALTOS: int = 2
const DESBORDAMIENTO_RADIO: float = 120.0
const TTL_RETARDO: float = 1.0
## Balance: el pedido decía 50 %; queda 25 % (con 50 % la legendaria pasaba de +40 % de DPS esperado).
const TTL_FACTOR: float = 0.25
## Balance (tests/test_armas.gd): DPS efectivo de un arma épica o legendaria frente a la común, como mucho.
const DPS_TOPE: float = 1.35


static func pesos(zona: int, suerte: float = 0.0, escalon: int = 0) -> Array[float]:
	var fila: Array = PESOS_SECTOR[clampi(zona, 1, PESOS_SECTOR.size()) - 1]
	var lista: Array[float] = []
	for peso: Variant in fila:
		lista.append(float(peso))
	var pasa: float = minf(lista[0], maxf(0.0, suerte) * SUERTE_PESO)
	lista[0] -= pasa
	for i: int in range(1, lista.size()):
		lista[i] += pasa * SUERTE_REPARTO[i]
	# Escalón extra (comerciante): cada peso sube un puesto.
	for _vez: int in range(escalon):
		var subida: Array[float] = [0.0, lista[0], lista[1], lista[2] + lista[3]]
		lista = subida
	return lista


## Rareza al azar con los pesos del sector y la suerte (incluye legendaria con su peso de la tabla).
static func tirar(zona: int, suerte: float, rng: RandomNumberGenerator, escalon: int = 0, con_legendaria: bool = true) -> StringName:
	var lista: Array[float] = pesos(zona, suerte, escalon)
	if not con_legendaria:
		lista[2] += lista[3]
		lista[3] = 0.0
	var total: float = 0.0
	for peso: float in lista:
		total += peso
	var tirada: float = rng.randf() * total
	for i: int in range(lista.size()):
		tirada -= lista[i]
		if tirada < 0.0:
			return ORDEN[i]
	return ORDEN[0]


## Rareza de un arma de la fuente `fuente` (elite, jefe, boveda, tesoro, oculta, tienda, comerciante).
static func rareza_fuente(fuente: StringName, zona: int, suerte: float, rng: RandomNumberGenerator) -> StringName:
	# V2.2: con la tabla única FUENTES (mínima, máxima y legendaria aparte).
	var fila: Dictionary = FUENTES.get(fuente, FUENTES[&"tienda"])
	var escalon: int = 1 if fuente == &"comerciante" else 0
	var legendaria: float = 0.0
	if float(fila["legendaria"]) > 0.0:
		legendaria = maxf(float(fila["legendaria"]), pesos(zona, suerte)[3] / 100.0)
	if legendaria > 0.0 and rng.randf() < legendaria:
		return LEGENDARIA
	var rareza: StringName = tirar(zona, suerte, rng, escalon, false)
	return ORDEN[clampi(ORDEN.find(rareza), ORDEN.find(StringName(fila["minima"])), mini(ORDEN.find(StringName(fila["maxima"])), ORDEN.find(EPICA)))]


## V2.2: probabilidad de que la fuente suelte un arma (FUENTES).
static func prob_fuente(fuente: StringName) -> float:
	return float(FUENTES.get(fuente, {}).get("prob", 0.0))


## V2.2: datos del haz de una rareza (HAZ).
static func haz(rareza: StringName) -> Dictionary:
	return HAZ.get(rareza, HAZ[COMUN])


## V2.2: nombre visible de la rareza con su género (para «Cofre épico» y la tarjeta).
static func texto_rareza(rareza: StringName, genero: String = "M") -> String:
	return TranslationServer.translate("RAREZA_%s_%s" % [String(rareza).to_upper(), genero])


static func orden(rareza: StringName) -> int:
	return maxi(0, ORDEN.find(rareza))


static func color(rareza: StringName) -> Color:
	# V2.2: con un modo de daltonismo, la paleta alternativa (el nombre de la rareza también va siempre en el texto).
	return DatosAccesibilidad.color(StringName("rareza_" + String(rareza)), RAREZAS.get(rareza, RAREZAS[COMUN])["color"])


static func multiplicador(rareza: StringName) -> float:
	return float(RAREZAS.get(rareza, RAREZAS[COMUN])["dano"])


static func modulos_de(rareza: StringName) -> int:
	return int(RAREZAS.get(rareza, RAREZAS[COMUN])["modulos"])


static func bits_desmontar(rareza: StringName) -> int:
	return int(RAREZAS.get(rareza, RAREZAS[COMUN])["desmontar"])


## Legendarios compatibles con el modo de un arma base.
static func legendarios_para(base: StringName) -> Array[StringName]:
	var modo: StringName = StringName(DatosArmasBotin.fila(base).get("modo", &"cuerpo"))
	var lista: Array[StringName] = []
	for id: StringName in LEGENDARIOS:
		var modos: Array = LEGENDARIOS[id]["modos"]
		if modos.is_empty() or modo in modos:
			lista.append(id)
	return lista


## Módulos al azar (distintos) para una rareza; `evitar` no sale si hay alternativas (reforjar cambia de verdad).
static func sortear_modulos(rareza: StringName, rng: RandomNumberGenerator, evitar: Array = []) -> Array[String]:
	var bolsa: Array[StringName] = []
	for id: StringName in MODULOS:
		if not String(id) in evitar:
			bolsa.append(id)
	var cantidad: int = modulos_de(rareza)
	if bolsa.size() < cantidad:
		bolsa.assign(MODULOS)
	var elegidos: Array[String] = []
	while elegidos.size() < cantidad and not bolsa.is_empty():
		elegidos.append(String(bolsa.pop_at(rng.randi_range(0, bolsa.size() - 1))))
	return elegidos


## Arma nueva de una rareza: base al azar (V2.2: de la clase, de botín o, menos, de otra clase; DatosArmasBotin),
## módulos y (legendaria) un efecto compatible. Con `base` dada, esa (si existe).
static func crear(clase: StringName, rareza: StringName, rng: RandomNumberGenerator, base: StringName = &"") -> Dictionary:
	if base == &"" or not DatosArmasBotin.existe(base):
		base = DatosArmasBotin.elegir_base(clase, rng)
	var arma: Dictionary = {"base": String(base), "rareza": String(rareza), "modulos": sortear_modulos(rareza, rng), "legendario": ""}
	if rareza == LEGENDARIA:
		var opciones: Array[StringName] = legendarios_para(base)
		arma["legendario"] = String(opciones[rng.randi_range(0, opciones.size() - 1)])
	return arma


## Arma válida (o la común de base de la clase si algo no cuadra).
static func normalizar(clase: StringName, arma: Dictionary) -> Dictionary:
	var base: StringName = DatosArmas.arma_usable(clase, StringName(arma.get("base", "")))
	var rareza: StringName = StringName(arma.get("rareza", ""))
	if not RAREZAS.has(rareza):
		rareza = COMUN
	var modulos: Array[String] = []
	for id: Variant in arma.get("modulos", []):
		if StringName(str(id)) in MODULOS and not str(id) in modulos and modulos.size() < modulos_de(rareza):
			modulos.append(str(id))
	var legendario: String = str(arma.get("legendario", ""))
	if rareza != LEGENDARIA or not LEGENDARIOS.has(StringName(legendario)):
		legendario = ""
	return {"base": String(base), "rareza": String(rareza), "modulos": modulos, "legendario": legendario}


## Arma equipada en la partida (claves de Juego.partida: arma, arma_rareza, arma_modulos, arma_legendario).
static func equipada(partida: Dictionary) -> Dictionary:
	return {"base": String(partida.get("arma", "")), "rareza": String(partida.get("arma_rareza", COMUN)),
		"modulos": partida.get("arma_modulos", []).duplicate(), "legendario": String(partida.get("arma_legendario", ""))}


## Nombre visible: «Hacha épica · Eco + Imán» (traducido).
static func nombre(arma: Dictionary) -> String:
	var base: String = String(arma.get("base", ""))
	var texto: String = TranslationServer.translate("FIRMWARE_NOMBRE").format({
		"arma": TranslationServer.translate("ARMA_" + base.to_upper()),
		"rareza": TranslationServer.translate("RAREZA_%s_%s" % [String(arma.get("rareza", COMUN)).to_upper(), GENERO.get(StringName(base), "F")])})
	var partes: Array[String] = []
	for id: Variant in arma.get("modulos", []):
		partes.append(TranslationServer.translate("MOD_" + str(id).to_upper()))
	if str(arma.get("legendario", "")) != "":
		partes.append(TranslationServer.translate("LEG_" + str(arma["legendario"]).to_upper()))
	if not partes.is_empty():
		texto += " · " + " + ".join(partes)
	return texto


## V2.2: daño por segundo nominal del arma (base × rareza × afinidad con la clase; un blanco, sin módulos ni exploits).
static func dps(arma: Dictionary, clase: StringName = &"") -> float:
	var base: StringName = StringName(arma.get("base", ""))
	return DatosArmasBotin.dps_base(base) * multiplicador(StringName(arma.get("rareza", COMUN))) * DatosArmasBotin.factor_afinidad(clase, base)


## V2.2: valor para el bot (recoge la mejor): DPS con un plus por módulo y por legendario, y la rareza de desempate.
const VALOR_MODULO: float = 0.08
const VALOR_LEGENDARIO: float = 0.15


static func valor(arma: Dictionary, clase: StringName = &"") -> float:
	var extra: float = 1.0 + arma.get("modulos", []).size() * VALOR_MODULO + (VALOR_LEGENDARIO if str(arma.get("legendario", "")) != "" else 0.0)
	return dps(arma, clase) * extra + orden(StringName(arma.get("rareza", COMUN))) * 0.01


## Puntos para comparar armas (el bot coge la de más rareza o con más módulos).
static func puntos(arma: Dictionary) -> int:
	return orden(StringName(arma.get("rareza", COMUN))) * 10 + arma.get("modulos", []).size() * 2 + int(str(arma.get("legendario", "")) != "") * 5
