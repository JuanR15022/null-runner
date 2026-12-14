class_name DatosClases
extends RefCounted

const RADIO: float = 7.0
const ACELERACION: float = 1800.0
const FRENADO: float = 2400.0
const BUFFER: float = 0.15
const ATAQUE_RECUPERACION: float = 0.12
const DASH_DURACION: float = 0.2
const DASH_DISTANCIA: float = 70.0
const DASH_RECARGA: float = 0.9
const EMPUJE: float = 106.0
const EMBESTIDA_DISTANCIA: float = 120.0
const EMBESTIDA_DURACION: float = 0.24
const EMBESTIDA_RADIO: float = 19.0
const EMBESTIDA_ATURDIDO: float = 1.0
const BALA_VELOCIDAD: float = 420.0
const FORK_CANTIDAD: int = 12
const FORK_ARCO: float = 95.0
const DAGAS_GOLPES: int = 3
const DAGAS_INTERVALO: float = 0.075
const DAGAS_ESPALDA_FACTOR: float = 2.0
const DAGAS_ESPALDA_UMBRAL: float = 0.55
const CAMUFLAJE_DURACION: float = 2.5
const MINA_RADIO: float = 35.0
const MINA_DISPARADOR: float = 13.0
const MINA_ARMADO: float = 0.25
const MINA_DURACION: float = 8.0
const NIVEL_DANO: float = 0.05
const NIVEL_VIDA: float = 5.0

const SEPARACION_BALAS: float = 0.12

## V2-4: Daemonista y Phreaker se desbloquean jugando o con datos (DatosPersonajes.DESBLOQUEO).
## V2.2: 9 personajes con rareza (DatosPersonajes.RAREZA): Artillera y Ping (raros: jugando o rescate), Geómetra (épica:
## con datos) y Overflow (legendario: un final). Los 5 de antes conservan ids, armas, habilidades y skins.
const ORDEN: Array[StringName] = [&"rompehielos", &"script_kiddie", &"rootkit", &"daemonista", &"phreaker",
	&"artillera", &"ping", &"geometra", &"overflow"]
const CLASES: Dictionary[StringName, Dictionary] = {
	&"rompehielos": {
		"a_distancia": false, "alcance_habilidad": EMBESTIDA_DISTANCIA,
		"ataque_script": "res://src/jugador/ataque_tajo.gd", "habilidad_script": "res://src/jugador/habilidad_embestida.gd",
		"nombre": &"CLASE_ROMPEHIELOS", "vida": 140.0, "velocidad": 150.0,
		"dano": 29.0, "cadencia": 2.2, "alcance": 34.0, "arco": 110.0,
		"armadura": 0.15, "critico_extra": 0.0, "dash_cargas": 1.0,
		"habilidad": &"HABILIDAD_EMBESTIDA", "enfriamiento": 6.0,
	},
	&"script_kiddie": {
		"a_distancia": true, "alcance_habilidad": DatosPrototipo.BOT_DISTANCIA_TIRO,
		"ataque_script": "res://src/jugador/ataque_disparo.gd", "habilidad_script": "res://src/jugador/habilidad_fork.gd",
		"nombre": &"CLASE_SCRIPT_KIDDIE", "vida": 80.0, "velocidad": 165.0,
		"dano": 10.0, "cadencia": 5.0, "alcance": 0.0, "arco": 0.0,
		"armadura": 0.0, "critico_extra": 0.10, "dash_cargas": 1.0,
		"habilidad": &"HABILIDAD_FORK", "enfriamiento": 8.0,
	},
	&"rootkit": {
		"a_distancia": false, "alcance_habilidad": MINA_RADIO,
		"ataque_script": "res://src/jugador/ataque_dagas.gd", "habilidad_script": "res://src/jugador/habilidad_camuflaje.gd",
		"nombre": &"CLASE_ROOTKIT", "vida": 140.0, "velocidad": 180.0,
		"dano": 14.0, "cadencia": 1.8, "alcance": 30.0, "arco": 100.0,
		"armadura": 0.25, "critico_extra": 0.0, "dash_cargas": 2.0,
		"habilidad": &"HABILIDAD_CAMUFLAJE", "enfriamiento": 9.0,
	},
	# V2-4: invocadora. Pasiva: procesos permanentes que disparan al marcado (DatosPersonajes); cuenta como INVOC.
	&"daemonista": {
		"a_distancia": true, "alcance_habilidad": 160.0,
		"ataque_script": "res://src/jugador/ataque_consola.gd", "habilidad_script": "res://src/jugador/habilidad_cron.gd",
		"nombre": &"CLASE_DAEMONISTA", "vida": 95.0, "velocidad": 160.0,
		"dano": 9.0, "cadencia": 2.2, "alcance": 0.0, "arco": 0.0,
		"armadura": 0.0, "critico_extra": 0.0, "dash_cargas": 1.0,
		"habilidad": &"HABILIDAD_CRON", "enfriamiento": 10.0, "etiquetas": ["INVOC"],
	},
	# V2-4: control de masas. Pasiva: +15 % de daño a aturdidos o con Lag (DatosPersonajes.RESONANCIA).
	&"phreaker": {
		"a_distancia": true, "alcance_habilidad": 70.0,
		"ataque_script": "res://src/jugador/ataque_modem.gd", "habilidad_script": "res://src/jugador/habilidad_tono_2600.gd",
		"nombre": &"CLASE_PHREAKER", "vida": 110.0, "velocidad": 170.0,
		"dano": 15.0, "cadencia": 3.0, "alcance": 0.0, "arco": 0.0,
		"armadura": 0.0, "critico_extra": 0.0, "dash_cargas": 1.0,
		"habilidad": &"HABILIDAD_TONO_2600", "enfriamiento": 9.0,
	},
	# V2.2: artillera. Obús en arco que estalla en área (DatosPersonajes.MORTERO_*); pasiva «Asentada»: +daño quieta.
	&"artillera": {
		"a_distancia": true, "alcance_habilidad": 140.0,
		"ataque_script": "res://src/jugador/ataque_mortero.gd", "habilidad_script": "res://src/jugador/habilidad_bombardeo.gd",
		"nombre": &"CLASE_ARTILLERA", "vida": 120.0, "velocidad": 145.0,
		"dano": 30.0, "cadencia": 0.9, "alcance": 0.0, "arco": 0.0,
		"armadura": 0.10, "critico_extra": 0.0, "dash_cargas": 1.0,
		"habilidad": &"HABILIDAD_BOMBARDEO", "enfriamiento": 11.0,
	},
	# V2.2: velocista. Tres cargas de dash; el dash deja una estela que daña (EstelaPing); pega más corriendo.
	&"ping": {
		"a_distancia": false, "alcance_habilidad": 150.0,
		"ataque_script": "res://src/jugador/ataque_bujia.gd", "habilidad_script": "res://src/jugador/habilidad_cero_ms.gd",
		"nombre": &"CLASE_PING", "vida": 100.0, "velocidad": 205.0,
		"dano": 10.0, "cadencia": 4.5, "alcance": 28.0, "arco": 90.0,
		"armadura": 0.0, "critico_extra": 0.05, "dash_cargas": 3.0,
		"habilidad": &"HABILIDAD_CERO_MS", "enfriamiento": 12.0,
	},
	# V2.2: hacker de terreno. Planta balizas que se enlazan con rayos; chmod reescribe un área (frena, daña y la cura).
	&"geometra": {
		"a_distancia": true, "alcance_habilidad": 120.0,
		"ataque_script": "res://src/jugador/ataque_baliza.gd", "habilidad_script": "res://src/jugador/habilidad_chmod.gd",
		"nombre": &"CLASE_GEOMETRA", "vida": 105.0, "velocidad": 160.0,
		"dano": 13.0, "cadencia": 2.2, "alcance": 0.0, "arco": 0.0,
		"armadura": 0.05, "critico_extra": 0.0, "dash_cargas": 1.0,
		"habilidad": &"HABILIDAD_CHMOD", "enfriamiento": 11.0,
	},
	# V2.2: riesgo. Poca vida y críticos enormes; cuanto menos vida, más daño (DatosPersonajes.RIESGO_*).
	&"overflow": {
		"a_distancia": true, "alcance_habilidad": 140.0,
		"ataque_script": "res://src/jugador/ataque_revolver.gd", "habilidad_script": "res://src/jugador/habilidad_doble_o_nada.gd",
		"nombre": &"CLASE_OVERFLOW", "vida": 80.0, "velocidad": 175.0,
		"dano": 15.0, "cadencia": 2.6, "alcance": 0.0, "arco": 0.0,
		"armadura": 0.0, "critico_extra": 0.15, "dash_cargas": 2.0,
		"habilidad": &"HABILIDAD_DOBLE_O_NADA", "enfriamiento": 14.0,
	},
}

const NIVEL_MAXIMO: int = 15
