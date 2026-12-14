class_name DatosMeta
extends RefCounted

const RAMAS: Dictionary = {
	&"ataque": [&"ataque_dano", &"ataque_critico", &"ataque_exploit_inicial", &"ataque_dano_jefes", &"ataque_enfriamiento", &"ataque_epicos"],
	&"defensa": [&"defensa_vida", &"defensa_armadura", &"defensa_reinicio", &"defensa_curacion_tienda", &"defensa_invulnerable", &"defensa_regenerar_sala"],
	&"utilidad": [&"utilidad_datos", &"utilidad_bits", &"utilidad_retirada", &"utilidad_tienda_extra", &"utilidad_suerte", &"utilidad_mapa"],
}
# El coste de cada rango se redondea al dato entero más cercano.
# B-029 (revisión 7B, punto 5): costes ×2 para completar el árbol en 25–40 partidas (con ×1 salían ~16; lo modela
# tests/test_balance.gd / test_objetivos_de_economia a partir de DATOS_BAJA y ESTADISTICAS.datos).
const COSTES: Dictionary = {
	&"ataque_dano": [30, 46, 60], &"ataque_critico": [120], &"ataque_exploit_inicial": [240],
	&"ataque_dano_jefes": [400], &"ataque_enfriamiento": [640], &"ataque_epicos": [900],
	&"defensa_vida": [30, 46, 60], &"defensa_armadura": [120], &"defensa_reinicio": [240],
	&"defensa_curacion_tienda": [400], &"defensa_invulnerable": [640], &"defensa_regenerar_sala": [900],
	&"utilidad_datos": [30, 46, 60], &"utilidad_bits": [120], &"utilidad_retirada": [240, 240],
	&"utilidad_tienda_extra": [400], &"utilidad_suerte": [640], &"utilidad_mapa": [900],
}
const BONOS: Dictionary = {
	&"ataque_dano": 0.02, &"ataque_critico": 0.03, &"ataque_exploit_inicial": 1.0, &"ataque_dano_jefes": 0.05,
	&"ataque_enfriamiento": -0.10, &"ataque_epicos": 0.05,
	&"defensa_vida": 6.0, &"defensa_armadura": 0.03, &"defensa_reinicio": 0.10, &"defensa_curacion_tienda": 0.50,
	&"defensa_invulnerable": 0.30, &"defensa_regenerar_sala": 0.02,
	&"utilidad_datos": 0.10, &"utilidad_bits": 0.15, &"utilidad_retirada": 1.0, &"utilidad_tienda_extra": 1.0,
	&"utilidad_suerte": 1.0, &"utilidad_mapa": 1.0,
}
const ATRIBUTOS: Dictionary = {
	&"ataque_dano": [&"dano", true], &"ataque_critico": [&"critico", false], &"ataque_enfriamiento": [&"enfriamiento", true],
	&"ataque_epicos": [&"epicos", false], &"defensa_vida": [&"vida_max", false], &"defensa_armadura": [&"armadura", false],
	&"defensa_invulnerable": [&"invulnerabilidad", false], &"utilidad_datos": [&"datos", true], &"utilidad_bits": [&"bits", true],
	&"utilidad_suerte": [&"suerte", false],
}
const SOBRECARGA_COMBATE: float = 1.25
const SOBRECARGA_DATOS: float = 1.5

static func nivel(id: StringName) -> int:
	return clampi(int(Juego.meta.get("nodos", {}).get(id, 0)), 0, COSTES.get(id, []).size())

static func coste(id: StringName) -> int:
	var rangos: Array = COSTES.get(id, [])
	var actual: int = nivel(id)
	return rangos[actual] if actual < rangos.size() else 0

static func desbloqueado(id: StringName) -> bool:
	for rama: Array in RAMAS.values():
		var paso: int = rama.find(id)
		if paso >= 0:
			return paso == 0 or nivel(rama[paso - 1]) == COSTES[rama[paso - 1]].size()
	return false

static func comprable(id: StringName) -> bool:
	return desbloqueado(id) and coste(id) > 0 and int(Juego.meta.get("datos", 0)) >= coste(id)

static func comprar(id: StringName, ruta: String = Guardado.RUTA, persistir: bool = true) -> bool:
	if not comprable(id):
		return false
	var anterior: Dictionary = Juego.meta.duplicate(true)
	Juego.meta["datos"] -= coste(id)
	Juego.meta["nodos"][id] = nivel(id) + 1
	if persistir and Guardado.guardar_meta(ruta) != OK:
		Juego.meta = anterior
		return false
	return true

static func sobrecarga_disponible() -> bool:
	# V2.1: en el modo prueba (código secreto) la Sobrecarga se puede activar (queda apagada hasta que se active).
	return DatosCodigos.visible() or sobrecarga_ganada()


## La Sobrecarga ganada de verdad (sin contar el modo prueba): con un final o una victoria.
static func sobrecarga_ganada() -> bool:
	return not Juego.meta.get("finales", []).is_empty() or int(Juego.meta.get("victorias", 0)) > 0

static func alternar_sobrecarga(ruta: String = Guardado.RUTA, persistir: bool = true) -> bool:
	if not sobrecarga_disponible():
		return false
	var anterior: bool = Juego.meta["sobrecarga"]
	Juego.meta["sobrecarga"] = not anterior
	if persistir and Guardado.guardar_meta(ruta) != OK:
		Juego.meta["sobrecarga"] = anterior
		return false
	return true

## Coste de todo el árbol (todos los rangos de todos los nodos).
static func coste_total() -> int:
	var total: int = 0
	for id: StringName in COSTES:
		for precio: int in COSTES[id]:
			total += precio
	return total


## Datos gastados en un juego de nodos {id: rango}.
static func gastado(nodos: Dictionary) -> int:
	var total: int = 0
	for id: Variant in nodos:
		var rangos: Array = COSTES.get(StringName(id), [])
		for rango: int in range(clampi(int(nodos[id]), 0, rangos.size())):
			total += int(rangos[rango])
	return total


## Árbol comprado con `fraccion` (0..1) del coste total, siempre el rango más barato que se pueda comprar
## (respetando el orden de cada rama). Simulador de balance: "sin meta" = 0, "a la mitad" = 0,5, completo = 1.
static func arbol_parcial(fraccion: float) -> Dictionary:
	var nodos: Dictionary = {}
	var presupuesto: float = coste_total() * clampf(fraccion, 0.0, 1.0)
	var gasto: int = 0
	while true:
		var mejor: StringName = &""
		var precio: int = 0
		for rama: Array in RAMAS.values():
			for paso: int in range(rama.size()):
				var id: StringName = rama[paso]
				var actual: int = int(nodos.get(id, 0))
				var abierto: bool = paso == 0 or int(nodos.get(rama[paso - 1], 0)) == COSTES[rama[paso - 1]].size()
				if abierto and actual < COSTES[id].size():
					if mejor == &"" or int(COSTES[id][actual]) < precio:
						mejor = id
						precio = int(COSTES[id][actual])
					break
		if mejor == &"" or gasto + precio > presupuesto + 0.001:
			break
		gasto += precio
		nodos[mejor] = int(nodos.get(mejor, 0)) + 1
	return nodos


static func bono(id: StringName) -> float:
	return int(Juego.partida.get("meta_nodos", {}).get(id, 0)) * float(BONOS.get(id, 0.0))

static func aplicar(estadisticas: Estadisticas) -> void:
	for id: StringName in ATRIBUTOS:
		var ajuste: Array = ATRIBUTOS[id]
		var aumento: float = bono(id)
		if aumento != 0.0:
			estadisticas.modificar(id, ajuste[0], 0.0 if ajuste[1] else aumento, 1.0, aumento if ajuste[1] else 0.0)
	if Juego.partida.get("sobrecarga", false):
		estadisticas.modificar(&"sobrecarga", &"datos", 0, SOBRECARGA_DATOS)
