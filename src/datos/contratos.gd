class_name DatosContratos
extends RefCounted

## Contratos (GDD §14.5): modificadores de partida que se aceptan en el tablón de Kernel Pánico (hasta 3 a la vez).
## Cada uno da un bonus de datos al acabar la partida. Ganar con 3 cambia el texto de los créditos.
## Los marcados "bloqueado" se desbloquean con la serie de lore Actas de OBELISCO o con un logro.

const MAXIMO: int = 3
const CONTRATOS: Dictionary[StringName, Dictionary] = {
	&"veloces": {"bonus": 0.15},
	&"sin_tiendas": {"bonus": 0.20},
	&"elites_dobles": {"bonus": 0.25},
	&"una_vida": {"bonus": 0.20},
	&"furia": {"bonus": 0.25},
	&"ciegos": {"bonus": 0.15},
	&"niebla": {"bonus": 0.15},
	&"reloj": {"bonus": 0.30, "bloqueado": true},
	&"inflacion": {"bonus": 0.20},
	&"fragil": {"bonus": 0.30, "bloqueado": true},
}

## Números de cada regla.
const VELOCIDAD_ENEMIGOS: float = 1.3
const ELITES_EXTRA: int = 1
const FURIA_UMBRAL: float = 0.15
## Revisión 8Q (P2-5): multiplica la pausa entre patrones del jefe; < 1 = más rápido (como RITMO_F3).
const FURIA_RITMO: float = 0.75
const FURIA_DANO: float = 1.25
## B-029 (punto 6): 45 min; la partida ganada a 0,7 dura 25–40 min (`DatosBalance.PARTIDA_GANADA`) y explorar suma más.
const RELOJ_LIMITE: float = 2700.0
const INFLACION: float = 1.5
const FRAGIL_VIDA: float = -0.4
## Parejas que no se pueden aceptar juntas (B-015): sin tiendas no hay compras que encarecer.
const INCOMPATIBLES: Array[Array] = [[&"inflacion", &"sin_tiendas"]]
## Contrato que se desbloquea con la serie de lore Actas (premio "contrato_nuevo") y con el logro de ganar con 3.
const POR_SERIE: StringName = &"reloj"
const POR_LOGRO: StringName = &"fragil"
