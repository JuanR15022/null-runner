extends Jefe

## CERBERO: firewall de tres puertas. F1 conos + embestida + aliento; F2 pierde una cabeza y añade muros de fuego;
## F3 más rápido, espirales y embestidas dobles.
## V2.2 (variedad de ataques): cada patrón es de una cabeza (vigía, colmillo, fuego; DatosJefes.CABEZAS). Una cabeza a la
## que ignoras en su turno se enfada y su siguiente turno es de furia; al pasar a la fase 2 pierde la cabeza a la que más
## daño hiciste y su puerta vacía llama perros-proceso.

## Cabeza perdida en la fase 2 (&"" antes).
var cortada: StringName = &""
var _cabeza_turno: StringName = &""
var _dano_turno: float = 0.0
var _ultimo_turno: Dictionary[StringName, float] = {}
var _dano_total_turnos: float = 0.0
var _turnos: int = 0
var _dano_cabeza: Dictionary[StringName, float] = {}


func _init() -> void:
	id_jefe = &"cerbero"


func _ready() -> void:
	super()
	salud.danado.connect(_al_danar_cabeza)


func carpeta_sprite() -> String:
	return "cerbero_%d" % fase


func _al_danar_cabeza(cantidad: float, _golpe: Golpe) -> void:
	_dano_turno += cantidad
	if _cabeza_turno != &"":
		_dano_cabeza[_cabeza_turno] = float(_dano_cabeza.get(_cabeza_turno, 0.0)) + cantidad


## Cierra el turno de la cabeza anterior y decide el patrón: puerta vacía, furia de una cabeza ignorada o el del ciclo.
func elegir_patron(id: StringName) -> StringName:
	if _cabeza_turno != &"":
		_ultimo_turno[_cabeza_turno] = _dano_turno
		_dano_total_turnos += _dano_turno
		_turnos += 1
	_dano_turno = 0.0
	var cabeza: StringName = DatosJefes.CABEZAS.get(id, &"")
	_cabeza_turno = cabeza
	if cabeza == &"":
		return id
	if cabeza == cortada:
		_cabeza_turno = &""
		return DatosJefes.PUERTA_VACIA
	if ignorada(cabeza):
		_ultimo_turno.erase(cabeza)
		registro["cabezas_enfadadas"] = int(registro.get("cabezas_enfadadas", 0)) + 1
		Efectos.disparar(&"jefe_furia_cabeza", get_parent(), global_position, Vector2.UP, figura)
		return DatosJefes.FURIA_CABEZA[cabeza]
	return id


## ¿La cabeza recibió en su último turno mucho menos daño que la media por turno?
func ignorada(cabeza: StringName) -> bool:
	if _turnos < DatosJefes.CABEZA_TURNOS_MIN or not _ultimo_turno.has(cabeza) or _dano_total_turnos <= 0.0:
		return false
	return _ultimo_turno[cabeza] < DatosJefes.CABEZA_IGNORADA * _dano_total_turnos / _turnos


func al_cambiar_fase() -> void:
	_cargar_tiras()
	Efectos.disparar(&"jefe_cerbero_fuego", get_parent(), global_position, Vector2.UP, figura)
	if fase >= 2 and cortada == &"":
		cortada = &"fuego"
		var mayor: float = -1.0
		for cabeza: StringName in [&"vigia", &"colmillo", &"fuego"]:
			if float(_dano_cabeza.get(cabeza, 0.0)) > mayor:
				mayor = float(_dano_cabeza.get(cabeza, 0.0))
				cortada = cabeza
		registro["cabeza_cortada"] = String(cortada)
	_cabeza_turno = &""
	_dano_turno = 0.0


func cabezas() -> int:
	return 3 if fase == 1 else 2


func dibujar_cuerpo(color: Color) -> void:
	super(color)
	var cantidad: int = cabezas()
	for i: int in range(cantidad):
		var angulo: float = _rumbo_ataque.angle() + (i - (cantidad - 1) * 0.5) * 0.7
		draw_circle(Vector2.from_angle(angulo) * (DatosJefes.RADIO + 3.0), 4.0, color)
