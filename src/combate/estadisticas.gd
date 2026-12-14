class_name Estadisticas
extends RefCounted

signal cambiado(id: StringName, anterior: float, actual: float)

## B-029 (punto 7): suelos de DatosCombate.SUELOS_BASE (los de NULL; los enemigos pueden quedarse a 1 de vida).
var con_suelos: bool = false
var _base: Dictionary[StringName, float] = {}
var _modificadores: Dictionary[StringName, Dictionary] = {}


func _init(base: Dictionary = {}) -> void:
	_base.assign(DatosCombate.ESTADISTICAS)
	for id: StringName in base:
		_base[id] = float(base[id])


func modificar(fuente: StringName, id: StringName, suma: float = 0.0, factor: float = 1.0, porcentaje: float = 0.0) -> void:
	var anterior: float = obtener(id)
	if not _modificadores.has(fuente):
		_modificadores[fuente] = {}
	_modificadores[fuente][id] = Vector3(suma, factor, porcentaje)
	cambiado.emit(id, anterior, obtener(id))


## V2-3: cambia el valor base de una estadística (cambiar de arma en plena partida: alcance y arco).
func fijar_base(id: StringName, valor: float) -> void:
	var anterior: float = obtener(id)
	_base[id] = valor
	cambiado.emit(id, anterior, obtener(id))


func quitar(fuente: StringName) -> void:
	for id: StringName in _modificadores.get(fuente, {}).keys():
		var anterior: float = obtener(id)
		_modificadores[fuente].erase(id)
		cambiado.emit(id, anterior, obtener(id))
	_modificadores.erase(fuente)


func obtener(id: StringName) -> float:
	var valor: float = _base.get(id, 0.0)
	var porcentaje: float = 0.0
	var factor: float = 1.0
	for modificadores: Dictionary in _modificadores.values():
		var ajuste: Vector3 = modificadores.get(id, Vector3(0.0, 1.0, 0.0))
		valor += ajuste.x
		factor *= ajuste.y
		porcentaje += ajuste.z
	var suelo: float = float(_base.get(id, 0.0)) * float(DatosCombate.SUELOS_BASE.get(id, 0.0)) if con_suelos else 0.0
	if id == &"vida_max":
		suelo = maxf(suelo, DatosCombate.SUELO_VIDA)
	# Revisión 8Q (P3-9): cada término acotado a 0 antes de multiplicar (dos negativos no dan un positivo).
	return clampf(maxf(0.0, valor) * maxf(0.0, 1.0 + porcentaje) * maxf(0.0, factor), suelo, maxf(suelo, DatosCombate.TOPES.get(id, INF)))
