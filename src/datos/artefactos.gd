class_name DatosArtefactos
extends RefCounted

const CATALOGO: Array[StringName] = [&"llave_maestra", &"disco_rayado", &"ventilador", &"bateria", &"parche_beta",
	&"cable_rojo", &"antena", &"copia_seguridad", &"cursor_dorado", &"nucleo_frio", &"script_auto", &"semilla_rota"]
const DESCUENTO: float = 0.30
const REPETICION: float = 0.15
const VELOCIDAD: float = 0.20
const DETECCION: float = 1.35
const DANO: float = 0.40
const VIDA: float = 0.75
const ESTADOS: Array[StringName] = [&"quemado", &"lag", &"corrupto", &"aturdido"]
const RECARGA: float = 1.0
const COPIA_CURA: float = 0.15
const BITS: float = 1.0
const DANO_RECIBIDO: float = 0.15
const AUTO_INTERVALO: float = 1.5
const AUTO_DANO: float = 0.5

static func tiene(id: StringName) -> bool:
	return id in Juego.partida.get("artefactos", [])

static func disponibles() -> Array[StringName]:
	var ids: Array[StringName] = CATALOGO.duplicate()
	for id: StringName in Juego.partida["artefactos"]:
		ids.erase(id)
	return ids
