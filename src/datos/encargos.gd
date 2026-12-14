class_name DatosEncargos
extends RefCounted

## Encargos de El Cartero (GDD §14.4): desafíos de hasta 3 partidas con premio en datos.
## "metrica" se suma al acabar cada partida (Logros.metrica_encargo); al llegar a "objetivo" se cobra el premio.
## Texto: ENCARGO_<ID> (con %d para el objetivo).

const PARTIDAS: int = 3
const OFERTAS: int = 3
const ENCARGOS: Dictionary[StringName, Dictionary] = {
	&"eliminar": {"metrica": "eliminados", "objetivo": 250, "premio": 60},
	&"opcionales": {"metrica": "opcionales", "objetivo": 6, "premio": 50},
	&"paredes": {"metrica": "grietas", "objetivo": 4, "premio": 50},
	&"jefes": {"metrica": "jefes", "objetivo": 4, "premio": 60},
	&"eventos": {"metrica": "eventos", "objetivo": 5, "premio": 45},
	&"datos": {"metrica": "datos", "objetivo": 200, "premio": 55},
	&"cofres": {"metrica": "cofres", "objetivo": 5, "premio": 45},
	&"nucleo": {"metrica": "zona3", "objetivo": 1, "premio": 70},
}
const ORDEN: Array[StringName] = [&"eliminar", &"opcionales", &"paredes", &"jefes", &"eventos", &"datos", &"cofres", &"nucleo"]
