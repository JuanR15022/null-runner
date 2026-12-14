class_name MarcadorArcade
extends RefCounted

## V2-5: marcador del Arcade guardado en `Juego.partida["arcade"]` (va con el punto de control: continuar conserva
## puntos y racha). Infinito: oleadas × 100 + bajas × 2 + élites × 25 + jefes × 500, cada suma por el multiplicador de
## racha (×1,0–×2,0: sube matando sin recibir daño y cae al recibirlo). Sprint: tiempo con bonus (ver `puntos_sprint`).


## Estado inicial del marcador.
static func nuevo(modo: StringName) -> Dictionary:
	return {"modo": String(modo), "oleada": 0, "puntos": 0, "racha": DatosArcade.RACHA_MIN, "racha_max": DatosArcade.RACHA_MIN,
		"bajas": 0, "elites": 0, "jefes": 0, "compras_comerciante": 0, "salas_perfectas": 0, "dano_jefe": -1.0, "salas": 0}


## Suma `base` puntos con el multiplicador de racha actual. Devuelve lo sumado.
static func sumar(estado: Dictionary, base: int) -> int:
	var ganado: int = roundi(base * float(estado.get("racha", DatosArcade.RACHA_MIN)))
	estado["puntos"] = int(estado.get("puntos", 0)) + ganado
	return ganado


## Una baja (élite o jefe cuentan aparte) y la racha sube.
static func baja(estado: Dictionary, elite: bool = false, jefe: bool = false) -> int:
	var base: int = DatosArcade.PUNTOS_BAJA
	if jefe:
		base = DatosArcade.PUNTOS_JEFE
		estado["jefes"] = int(estado.get("jefes", 0)) + 1
	else:
		estado["bajas"] = int(estado.get("bajas", 0)) + 1
		if elite:
			base += DatosArcade.PUNTOS_ELITE
			estado["elites"] = int(estado.get("elites", 0)) + 1
	var ganado: int = sumar(estado, base)
	var racha: float = minf(DatosArcade.RACHA_MAX, float(estado.get("racha", DatosArcade.RACHA_MIN)) + DatosArcade.RACHA_POR_BAJA)
	estado["racha"] = racha
	estado["racha_max"] = maxf(float(estado.get("racha_max", DatosArcade.RACHA_MIN)), racha)
	return ganado


## Daño recibido: la racha cae.
static func dano(estado: Dictionary) -> void:
	estado["racha"] = maxf(DatosArcade.RACHA_MIN, float(estado.get("racha", DatosArcade.RACHA_MIN)) - DatosArcade.RACHA_CAIDA)


## Oleada superada (Infinito).
static func oleada(estado: Dictionary, numero: int) -> int:
	estado["oleada"] = maxi(int(estado.get("oleada", 0)), numero)
	return sumar(estado, DatosArcade.PUNTOS_OLEADA)


## Puntos del Sprint: menos tiempo es mejor; bonus si no hubo daño y por cada sala perfecta. Nunca negativo.
static func puntos_sprint(segundos: float, salas_perfectas: int, sin_dano: bool) -> int:
	var puntos: int = DatosArcade.SPRINT_PUNTOS_BASE - roundi(segundos * DatosArcade.SPRINT_PUNTOS_SEGUNDO)
	puntos += salas_perfectas * DatosArcade.SPRINT_BONUS_PERFECTA
	if sin_dano:
		puntos += DatosArcade.SPRINT_BONUS_SIN_DANO
	return maxi(0, puntos)
