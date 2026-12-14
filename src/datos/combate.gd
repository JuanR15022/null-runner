class_name DatosCombate
extends RefCounted

const ESTADISTICAS: Dictionary[StringName, float] = {
	&"vida_max": 100.0, &"dano": 1.0, &"cadencia": 1.0, &"velocidad": 1.0,
	&"critico": 0.05, &"critico_dano": 1.75, &"armadura": 0.0, &"enfriamiento": 1.0,
	&"dash_recarga": 1.0, &"deteccion": 1.0, &"dano_recibido": 1.0, &"datos": 0.7,
	&"dash_cargas": 1.0, &"robo_vida": 0.0, &"suerte": 0.0, &"alcance_recoger": 46.0,
}
const ARMADURA_MAXIMA: float = 0.6
## Quemado sobre NULL (daño enemigo, escala de la vida de NULL): por segundo y acumulación.
const QUEMADO_DANO: float = 4.0
## Revisión 8Q: Quemado sobre enemigos, por segundo y acumulación, como múltiplo del daño de referencia
## (`DatosArmas.dano_relativo`; GDD: 4/s frente al golpe de 18).
const QUEMADO_MULTIPLO: float = 0.22
## Revisión 8Q (P2-4): tope de curación proporcional al daño (robo de vida, Corazón frío): fracción de la vida máxima
## por segundo (cubo que se rellena a este ritmo y guarda como mucho un segundo).
const ROBO_TOPE: float = 0.02
const QUEMADO_DURACION: float = 3.0
const QUEMADO_MAXIMO: int = 5
const LAG_DURACION: float = 2.0
const LAG_FACTOR: float = 0.6
const LAG_PARA_CONGELAR: int = 3
const CONGELADO_DURACION: float = 1.0
const CORRUPTO_DURACION: float = 4.0
const CORRUPTO_FACTOR: float = 1.2
const ATURDIDO_DURACION: float = 1.0
const PROYECTIL_RADIO: float = 2.0
const PROYECTIL_DURACION: float = 1.4
const INVULNERABILIDAD_JUGADOR: float = 0.6
const EMPUJE_FRENADO: float = 920.0
const HIT_STOP_MS: float = 50.0
const HIT_STOP_FUERTE_MS: float = 90.0
const HIT_STOP_TOPE_MS: float = 95.0
const HIT_STOP_ENFRIAMIENTO_MS: int = 160
const SACUDIDA_DURACION: float = 0.15
const SACUDIDA_POR_DANO: float = 0.08
const SACUDIDA_MAXIMA: float = 4.0

const MUNDO: int = 1 << 0
const JUGADOR: int = 1 << 1
const ENEMIGOS: int = 1 << 2
const GOLPES_JUGADOR: int = 1 << 3
const GOLPES_ENEMIGOS: int = 1 << 4
const RECOGIBLES: int = 1 << 5
const GRUPO_JUGADOR: StringName = &"jugador"
const GRUPO_ENEMIGOS: StringName = &"enemigos"
const GRUPO_PROYECTILES_ENEMIGOS: StringName = &"proyectiles_enemigos"

const TOPES: Dictionary = {&"armadura": ARMADURA_MAXIMA, &"critico": 1.0}
## B-029 (revisión 7B, punto 7): suelos como fracción de la base (vida_max nunca por debajo del 25 % de la vida base de
## la clase, por mucho que se acumulen pactos, contratos y artefactos que la recortan) y suelo absoluto de 1.
const SUELOS_BASE: Dictionary = {&"vida_max": 0.25, &"cadencia": 0.1, &"velocidad": 0.1, &"enfriamiento": 0.1, &"dash_recarga": 0.1, &"dano": 0.1}
const SUELO_VIDA: float = 1.0
