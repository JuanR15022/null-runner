class_name DatosConsumibles
extends RefCounted

## V2-3: consumibles (1 ranura, hasta CARGAS_MAX cargas del mismo). Se usan con la acción `usar_objeto`
## (ControlFuente.objeto_nuevo). Lógica en src/mejoras/consumibles.gd.

const CARGAS_MAX: int = 2
const IDS: Array[StringName] = [&"parche_rapido", &"bomba_logica", &"congelar_reloj", &"humo"]
## Precio en tienda (bits) y color del FX y de la ranura (el icono: Consumibles.icono).
const CATALOGO: Dictionary[StringName, Dictionary] = {
	&"parche_rapido": {"precio": 22, "color": Color("#b6ff3c")},
	&"bomba_logica": {"precio": 26, "color": Color("#ff9a3c")},
	&"congelar_reloj": {"precio": 24, "color": Color("#7dc8ff")},
	&"humo": {"precio": 20, "color": Color("#c9b8ff")},
}
const PARCHE_CURA: float = 0.30
## Bomba lógica: múltiplo del golpe del arma de base de la clase, radio en px.
const BOMBA_MULTIPLO: float = 6.0
const BOMBA_RADIO: float = 96.0
const RELOJ_DURACION: float = 3.0
## Lag fuerte: se aplica dos veces (un tercero congela) y las balas enemigas van a este factor.
const RELOJ_LAG_VECES: int = 2
const RELOJ_BALAS: float = 0.35
const HUMO_DURACION: float = 2.0
## Probabilidad de que un cofre suelte un consumible.
const PROB_COFRE: float = 0.20
## Bot: cura con vida por debajo de esta fracción; bomba con al menos estos enemigos cerca (radio de la bomba);
## reloj y humo con muchas balas enemigas en el aire.
const BOT_VIDA: float = 0.35
const BOT_BOMBA_ENEMIGOS: int = 4
const BOT_BALAS: int = 6


static func precio(id: StringName) -> int:
	return int(CATALOGO.get(id, {}).get("precio", 0))


static func color(id: StringName) -> Color:
	return CATALOGO.get(id, {}).get("color", Paleta.TINTA)
