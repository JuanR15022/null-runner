class_name ConductaJugador
extends RefCounted

## V2.2 (variedad de ataques): lo que un jefe nota de cómo juegas, para sus ataques condicionados (DatosJefes.CONDICIONADOS):
## segundos seguidos quieto, cerca o lejos de él y dashes dentro de una ventana de DatosJefes.CONDUCTA_VENTANA segundos.

var quieto: float = 0.0
var cerca: float = 0.0
var lejos: float = 0.0
var _reloj: float = 0.0
var _dashes: Array[float] = []
var _dashes_vistos: int = -1
var _ultima: Vector2 = Vector2.INF


func avanzar(delta: float, jugador: Vector2, jefe: Vector2, dashes_hechos: int) -> void:
	_reloj += delta
	if delta <= 0.0:
		return
	var movido: bool = _ultima != Vector2.INF and jugador.distance_to(_ultima) > DatosJefes.CONDUCTA_QUIETO * delta
	_ultima = jugador
	quieto = 0.0 if movido else quieto + delta
	var distancia: float = jugador.distance_to(jefe)
	cerca = cerca + delta if distancia <= DatosJefes.CONDUCTA_CERCA else 0.0
	lejos = lejos + delta if distancia >= DatosJefes.CONDUCTA_LEJOS else 0.0
	if _dashes_vistos < 0:
		_dashes_vistos = dashes_hechos
	while _dashes_vistos < dashes_hechos:
		_dashes_vistos += 1
		_dashes.append(_reloj)
	while not _dashes.is_empty() and _reloj - _dashes[0] > DatosJefes.CONDUCTA_VENTANA:
		_dashes.pop_front()


func dashes() -> int:
	return _dashes.size()


func cumple(condicion: StringName, umbral: float) -> bool:
	match condicion:
		&"quieto": return quieto >= umbral
		&"cerca": return cerca >= umbral
		&"lejos": return lejos >= umbral
		&"dash": return dashes() >= int(umbral)
	return false


## Tras usar el ataque, la condición vuelve a contar desde cero (no se encadena).
func reiniciar(condicion: StringName) -> void:
	match condicion:
		&"quieto": quieto = 0.0
		&"cerca": cerca = 0.0
		&"lejos": lejos = 0.0
		&"dash": _dashes.clear()
