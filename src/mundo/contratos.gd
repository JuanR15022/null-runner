class_name Contratos
extends RefCounted

## Reglas de los contratos activos en la partida (Juego.partida["contratos"]); datos en DatosContratos.


static func activo(id: StringName) -> bool:
	return String(id) in Juego.partida.get("contratos", [])


static func activos() -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: Variant in Juego.partida.get("contratos", []):
		if DatosContratos.CONTRATOS.has(StringName(id)):
			lista.append(StringName(id))
	return lista


static func desbloqueado(historia: Dictionary, id: StringName) -> bool:
	return DatosContratos.CONTRATOS.has(id) and (not DatosContratos.CONTRATOS[id].get("bloqueado", false) or ModoPrueba.visible() or String(id) in historia.get("contratos_desbloqueados", []))


static func desbloquear(historia: Dictionary, id: StringName) -> bool:
	if desbloqueado(historia, id):
		return false
	historia.get_or_add("contratos_desbloqueados", []).append(String(id))
	return true


static func disponibles(historia: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in DatosContratos.CONTRATOS:
		if desbloqueado(historia, id):
			lista.append(id)
	return lista


## Elige (o suelta) un contrato en la lista del tablón; como mucho MAXIMO. Devuelve si cambió.
static func alternar(seleccion: Array, id: StringName, historia: Dictionary) -> bool:
	if String(id) in seleccion:
		seleccion.erase(String(id))
		return true
	if seleccion.size() >= DatosContratos.MAXIMO or not desbloqueado(historia, id) or not compatible(seleccion, id):
		return false
	seleccion.append(String(id))
	return true


## Se puede añadir `id` a la lista sin juntar una pareja incompatible (B-015).
static func compatible(lista: Array, id: StringName) -> bool:
	for pareja: Array in DatosContratos.INCOMPATIBLES:
		if id in pareja:
			for otro: StringName in pareja:
				if otro != id and String(otro) in lista:
					return false
	return true


## Lista de contratos válida: conocidos, sin repetir, sin parejas incompatibles y como mucho MAXIMO (al elegir y al cargar).
static func depurar(pedidos: Array, historia: Dictionary = {}, todos: bool = true) -> Array:
	var lista: Array = []
	for id: Variant in pedidos:
		var clave: StringName = StringName(id)
		if lista.size() < DatosContratos.MAXIMO and DatosContratos.CONTRATOS.has(clave) and not String(clave) in lista and compatible(lista, clave) and (todos or desbloqueado(historia, clave)):
			lista.append(String(clave))
	return lista


## Suma de bonus de datos de los contratos activos.
static func bonus() -> float:
	var total: float = 0.0
	for id: StringName in activos():
		total += float(DatosContratos.CONTRATOS[id]["bonus"])
	return total


static func velocidad_enemigos() -> float:
	return DatosContratos.VELOCIDAD_ENEMIGOS if activo(&"veloces") else 1.0


static func elites_extra() -> int:
	return DatosContratos.ELITES_EXTRA if activo(&"elites_dobles") else 0


static func factor_precios() -> float:
	return DatosContratos.INFLACION if activo(&"inflacion") else 1.0


static func sin_tiendas() -> bool:
	return activo(&"sin_tiendas")


static func permite_revivir() -> bool:
	return not activo(&"una_vida")


static func ciegos() -> bool:
	return activo(&"ciegos")


static func niebla() -> bool:
	return activo(&"niebla")


static func furia() -> bool:
	return activo(&"furia")


## Partida que se pasa del reloj (30 min de tiempo jugado).
static func reloj_agotado(tiempo: float) -> bool:
	return activo(&"reloj") and tiempo >= DatosContratos.RELOJ_LIMITE


static func aplicar(jugador: Jugador) -> void:
	if activo(&"fragil"):
		jugador.estadisticas.modificar(&"contrato_fragil", &"vida_max", 0.0, 1.0, DatosContratos.FRAGIL_VIDA)
