class_name Estados
extends RefCounted

signal aplicado(id: StringName)
signal acabado(id: StringName)
signal congelado_nuevo()
## V2.2: la marca de rastreo duró entera sin que la rompieras (quien te marcó llama un refuerzo).
signal marca_cumplida(fuente: int)

var _quemado: Array[float] = []
var _lag: float = 0.0
var _cargas_lag: int = 0
var _congelado: float = 0.0
var _corrupto: float = 0.0
## Acumulaciones de Corrupto (Inyección letal permite más de una).
var _cargas_corrupto: int = 0
var _aturdido: float = 0.0
## Daño de Quemado por segundo y acumulación: el de NULL por defecto; los enemigos ponen el relativo (Enemigo._ready).
var quemado_dano: float = DatosCombate.QUEMADO_DANO

## V2.2 (variedad de ataques): estados nuevos de NULL (DatosEstados). Solo el componente de NULL (`es_jugador`) aplica los
## topes de control (inmunidad tras cada control, cadena máxima), la accesibilidad y los estados que solo tienen sentido en él.
var es_jugador: bool = false
## Accesibilidad (modo asistido o reducir destellos): fracción de la duración de los estados que recibe NULL.
var factor_duracion: float = 1.0
## Accesibilidad: la corrupción (invertir controles) se sustituye por Lag.
var sin_inversion: bool = false
var _invertido: float = 0.0
var _invertido_previo: float = 0.0
var _inmune_inversion: float = 0.0
var _silencio: float = 0.0
var _sobrecarga: float = 0.0
var _marcado: float = 0.0
## Quién aplicó el silencio y la marca (id de instancia): golpearlo los rompe.
var _fuentes: Dictionary[StringName, int] = {}
var _inmune_control: float = 0.0
## Segundos seguidos bajo control (aturdido, congelado o invertido).
var _cadena: float = 0.0


func aplicar(id: StringName, duracion: float = 0.0, maximo: int = 1, fuente: int = 0) -> void:
	var tenia: bool = tiene(id)
	var estaba_congelado: bool = congelado()
	var factor: float = factor_duracion if es_jugador else 1.0
	match id:
		&"quemado":
			if _quemado.size() == DatosCombate.QUEMADO_MAXIMO:
				_quemado.pop_at(_quemado.find(_quemado.min()))
			_quemado.append((duracion if duracion > 0.0 else DatosCombate.QUEMADO_DURACION) * factor)
		&"lag":
			_lag = maxf(_lag, (duracion if duracion > 0.0 else DatosCombate.LAG_DURACION) * factor)
			_cargas_lag += 1
			if _cargas_lag >= DatosCombate.LAG_PARA_CONGELAR:
				var hielo: float = _tope_control(DatosCombate.CONGELADO_DURACION)
				_cargas_lag = 0
				if hielo > 0.0:
					_congelado = maxf(_congelado, hielo)
					_lag = 0.0
					if not estaba_congelado:
						congelado_nuevo.emit()
		&"corrupto":
			_corrupto = maxf(_corrupto, duracion if duracion > 0.0 else DatosCombate.CORRUPTO_DURACION)
			_cargas_corrupto = clampi(_cargas_corrupto + 1, 1, maxi(1, maximo))
		&"aturdido":
			var tiempo: float = _tope_control(duracion if duracion > 0.0 else DatosCombate.ATURDIDO_DURACION)
			if tiempo > 0.0:
				_aturdido = maxf(_aturdido, tiempo)
		&"invertido":
			if not es_jugador:
				return
			if sin_inversion:
				aplicar(&"lag", 0.0, 1, fuente)
				return
			if _invertido > 0.0 or _inmune_inversion > 0.0:
				return
			var tiempo: float = _tope_control(duracion if duracion > 0.0 else DatosEstados.INVERSION_DURACION)
			# Si ya hay otro control en curso, el preaviso también cuenta para la cadena.
			if _cadena > 0.0:
				tiempo = minf(tiempo, DatosEstados.CADENA_MAXIMA - _cadena - DatosEstados.INVERSION_PREAVISO)
			if tiempo > 0.0:
				_invertido_previo = DatosEstados.INVERSION_PREAVISO
				_invertido = tiempo
		&"silencio":
			_silencio = maxf(_silencio, (duracion if duracion > 0.0 else DatosEstados.SILENCIO_DURACION) * factor)
			_fuentes[id] = fuente
		&"sobrecarga":
			if _sobrecarga > 0.0:
				_sobrecarga = 0.0
				acabado.emit(&"sobrecarga")
				aplicar(&"aturdido", DatosEstados.SOBRECARGA_ATURDIDO)
				return
			_sobrecarga = (duracion if duracion > 0.0 else DatosEstados.SOBRECARGA_VENTANA) * factor
		&"marcado":
			if _marcado > 0.0:
				return
			_marcado = (duracion if duracion > 0.0 else DatosEstados.MARCA_DURACION) * factor
			_fuentes[id] = fuente
	if not tenia and tiene(id):
		aplicado.emit(id)


## Duración efectiva de un control sobre NULL: con accesibilidad, con tope por control y sin pasar de la cadena
## máxima; 0 si está inmune. Sobre los enemigos, la de siempre.
func _tope_control(duracion: float) -> float:
	if not es_jugador:
		return duracion
	if _inmune_control > 0.0 or _cadena >= DatosEstados.CADENA_MAXIMA:
		return 0.0
	return clampf(minf(duracion * factor_duracion, DatosEstados.CONTROL_MAXIMO), 0.0, DatosEstados.CADENA_MAXIMA - _cadena)


## V2-3 (kernel_panic): congela al momento `duracion` segundos (sin pasar por las cargas de Lag).
func congelar(duracion: float) -> void:
	var tenia: bool = tiene(&"lag")
	var estaba: bool = congelado()
	_congelado = maxf(_congelado, _tope_control(duracion))
	if not estaba and congelado():
		congelado_nuevo.emit()
	if not tenia and tiene(&"lag"):
		aplicado.emit(&"lag")


func tiene(id: StringName) -> bool:
	match id:
		&"quemado": return not _quemado.is_empty()
		&"lag": return _lag > 0.0 or _congelado > 0.0
		&"corrupto": return _corrupto > 0.0
		&"aturdido": return _aturdido > 0.0
		&"invertido": return _invertido > 0.0
		&"silencio": return _silencio > 0.0
		&"sobrecarga": return _sobrecarga > 0.0
		&"marcado": return _marcado > 0.0
		&"congelado": return _congelado > 0.0
	return false

func duracion_corrupto() -> float:
	return _corrupto

func cargas_corrupto() -> int:
	return _cargas_corrupto if _corrupto > 0.0 else 0

func congelado() -> bool:
	return _congelado > 0.0


## V2.2: ¿el movimiento va al revés ahora? (pasado el preaviso).
func invertido() -> bool:
	return _invertido > 0.0 and _invertido_previo <= 0.0


## V2.2: preaviso de la corrupción (aún no invierte).
func previo_inversion() -> bool:
	return _invertido > 0.0 and _invertido_previo > 0.0


## V2.2: habilidad bloqueada.
func silenciado() -> bool:
	return _silencio > 0.0


## V2.2: segundos que le quedan a un estado (para la HUD).
func restante(id: StringName) -> float:
	match id:
		&"quemado": return _quemado.max() if not _quemado.is_empty() else 0.0
		&"lag": return _lag
		&"congelado": return _congelado
		&"corrupto": return _corrupto
		&"aturdido": return _aturdido
		&"invertido": return _invertido + _invertido_previo
		&"silencio": return _silencio
		&"sobrecarga": return _sobrecarga
		&"marcado": return _marcado
	return 0.0


## V2.2: estados activos en el orden de la HUD (congelado sustituye a Lag mientras dura).
func activos() -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in DatosEstados.VISIBLES:
		if id == &"lag" and congelado():
			lista.append(&"congelado")
		elif tiene(id):
			lista.append(id)
	return lista


## V2.2: id de instancia de quien puso el silencio o la marca activos (0 si no hay).
func fuente_de(id: StringName) -> int:
	return int(_fuentes.get(id, 0)) if tiene(id) else 0


## V2.2: segundos de inmunidad a controles que quedan (pruebas y HUD).
func inmunidad_control() -> float:
	return _inmune_control


## Contramedida de la escarcha: moverse estando congelado rompe el hielo antes.
func forcejear(delta: float) -> void:
	if _congelado > 0.0:
		_congelado = maxf(0.0, _congelado - delta * (DatosEstados.FORCEJEO - 1.0))


## Contramedida de la corrupción: quieto, se gasta antes.
func calmar(delta: float) -> void:
	if invertido():
		_invertido = maxf(0.0, _invertido - delta * (DatosEstados.INVERSION_QUIETO - 1.0))


## Contramedida del Quemado: el dash lo apaga.
func apagar_quemado() -> void:
	if not _quemado.is_empty():
		_quemado.clear()
		acabado.emit(&"quemado")


## Contramedida de la sobrecarga: golpear a un enemigo descarga a tierra.
func descargar() -> void:
	if _sobrecarga > 0.0:
		_sobrecarga = 0.0
		acabado.emit(&"sobrecarga")


## Contramedida del silencio y de la marca: golpear a quien los puso los rompe.
func romper_fuente(fuente: int) -> void:
	if fuente == 0:
		return
	if _silencio > 0.0 and _fuentes.get(&"silencio", 0) == fuente:
		_silencio = 0.0
		acabado.emit(&"silencio")
	if _marcado > 0.0 and _fuentes.get(&"marcado", 0) == fuente:
		_marcado = 0.0
		acabado.emit(&"marcado")


func limpiar_termicos() -> void:
	var tenia_quemado: bool = not _quemado.is_empty()
	var tenia_lag: bool = _lag > 0.0 or _congelado > 0.0
	_quemado.clear()
	_lag = 0.0
	_congelado = 0.0
	_cargas_lag = 0
	if tenia_quemado:
		acabado.emit(&"quemado")
	if tenia_lag:
		acabado.emit(&"lag")

func avanzar(delta: float) -> float:
	var tenia_quemado: bool = not _quemado.is_empty()
	var tenia_lag: bool = _lag > 0.0 or _congelado > 0.0
	var tenia_corrupto: bool = _corrupto > 0.0
	var tenia_aturdido: bool = _aturdido > 0.0
	var dano: float = 0.0
	for indice: int in range(_quemado.size() - 1, -1, -1):
		dano += minf(delta, _quemado[indice]) * quemado_dano
		_quemado[indice] -= delta
		if _quemado[indice] <= 0.0:
			_quemado.remove_at(indice)
	_lag = maxf(0.0, _lag - delta)
	if _lag == 0.0:
		_cargas_lag = 0
	_congelado = maxf(0.0, _congelado - delta)
	_corrupto = maxf(0.0, _corrupto - delta)
	if _corrupto == 0.0:
		_cargas_corrupto = 0
	_aturdido = maxf(0.0, _aturdido - delta)
	if tenia_quemado and _quemado.is_empty():
		acabado.emit(&"quemado")
	if tenia_lag and _lag <= 0.0 and _congelado <= 0.0:
		acabado.emit(&"lag")
	if tenia_corrupto and _corrupto <= 0.0:
		acabado.emit(&"corrupto")
	if tenia_aturdido and _aturdido <= 0.0:
		acabado.emit(&"aturdido")
	_avanzar_nuevos(delta)
	return dano


## V2.2: relojes de los estados nuevos, la inmunidad y la cadena de control.
func _avanzar_nuevos(delta: float) -> void:
	_inmune_control = maxf(0.0, _inmune_control - delta)
	_inmune_inversion = maxf(0.0, _inmune_inversion - delta)
	if _invertido > 0.0:
		if _invertido_previo > 0.0:
			_invertido_previo = maxf(0.0, _invertido_previo - delta)
		else:
			_invertido = maxf(0.0, _invertido - delta)
			if _invertido <= 0.0:
				_inmune_inversion = DatosEstados.INVERSION_INMUNIDAD
				acabado.emit(&"invertido")
	if _silencio > 0.0:
		_silencio = maxf(0.0, _silencio - delta)
		if _silencio <= 0.0:
			acabado.emit(&"silencio")
	if _sobrecarga > 0.0:
		_sobrecarga = maxf(0.0, _sobrecarga - delta)
		if _sobrecarga <= 0.0:
			acabado.emit(&"sobrecarga")
	if _marcado > 0.0:
		_marcado = maxf(0.0, _marcado - delta)
		if _marcado <= 0.0:
			acabado.emit(&"marcado")
			marca_cumplida.emit(int(_fuentes.get(&"marcado", 0)))
	if not es_jugador:
		return
	var controlado: bool = _congelado > 0.0 or _aturdido > 0.0 or invertido()
	if controlado:
		_cadena += delta
	elif _cadena > 0.0:
		_cadena = 0.0
		_inmune_control = DatosEstados.INMUNIDAD_CONTROL


func factor_velocidad() -> float:
	if _congelado > 0.0 or _aturdido > 0.0:
		return 0.0
	return DatosCombate.LAG_FACTOR if _lag > 0.0 else 1.0


func factor_dano_recibido() -> float:
	return 1.0 + (DatosCombate.CORRUPTO_FACTOR - 1.0) * cargas_corrupto()
