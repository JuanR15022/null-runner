class_name DatosSinergias
extends RefCounted

const COMBOS: Dictionary = {
	&"choque_termico": [&"FUEGO", &"HIELO"], &"fuga_memoria": [&"FUEGO", &"VENENO"],
	&"superconductor": [&"RAYO", &"HIELO"], &"red_en_malla": [&"RAYO", &"INVOC"],
	&"dia_cero": [&"CRIT", &"VENENO"], &"condicion_carrera": [&"DASH", &"CRIT"],
	&"disipador": [&"DEF", &"FUEGO"], &"enjambre": [&"INVOC", &"VENENO"],
}
## Revisión 8Q: daños como múltiplo del daño de referencia (`DatosArmas.dano_relativo`; GDD: 40, 15 y 20 frente a 18).
const CHOQUE_MULTIPLO: float = 2.22
const CHOQUE_RADIO: float = 48.0
const FUGA_FACTOR: float = 2.0
const RED_INTERVALO: float = 3.0
const RED_MULTIPLO: float = 0.83
const RED_ANCHO: float = 9.0
const DIA_CERO_FACTOR: float = 1.5
const DIA_CERO_EXTENSION: float = 2.0
const CARRERA_VENTANA: float = 1.0
const DISIPADOR_MULTIPLO: float = 1.11
const DISIPADOR_RADIO: float = 48.0
const DISIPADOR_RECARGA: float = 3.0

const SALTOS_MAXIMOS: int = 6
