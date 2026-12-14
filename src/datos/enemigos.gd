class_name DatosEnemigos
extends RefCounted

const DETECCION: float = 440.0

const TIPOS: Dictionary[StringName, Dictionary] = {
	&"cuarentena": {"vida": 740.0, "dano": 9.0, "velocidad": 78.0, "alcance": 145.0, "aviso": 0.7, "intervalo": 1.76, "xp": 8},
	&"gusano": {"vida": 490.0, "dano": 9.0, "velocidad": 52.0, "alcance": 22.0, "aviso": 0.45, "intervalo": 1.2, "xp": 6},
	&"gusanito": {"vida": 60.0, "dano": 4.0, "velocidad": 122.0, "alcance": 17.0, "aviso": 0.3, "intervalo": 0.8, "xp": 2},
	&"cortafuegos": {"vida": 1080.0, "dano": 9.0, "velocidad": 68.0, "alcance": 30.0, "aviso": 0.65, "intervalo": 1.28, "xp": 10},
	&"encriptador": {"vida": 610.0, "dano": 8.0, "velocidad": 69.0, "alcance": 185.0, "aviso": 0.65, "intervalo": 1.92, "xp": 9},
	&"espejo": {"vida": 540.0, "dano": 9.0, "velocidad": 65.0, "alcance": 220.0, "aviso": 0.8, "intervalo": 1.76, "xp": 10},
	&"daemon": {"vida": 950.0, "dano": 0.0, "velocidad": 88.0, "alcance": 280.0, "aviso": 0.75, "intervalo": 4.8, "xp": 12},
	&"guardia_kernel": {"vida": 1430.0, "dano": 10.0, "velocidad": 52.0, "alcance": 80.0, "aviso": 0.85, "intervalo": 1.92, "xp": 16},
	&"glitch": {"vida": 380.0, "dano": 10.0, "velocidad": 95.0, "alcance": 21.0, "aviso": 0.55, "intervalo": 0.96, "xp": 6},
	&"jefe": {"vida": 900.0, "dano": 14.0, "velocidad": 65.0, "alcance": 185.0, "aviso": 0.8, "intervalo": 2.4, "xp": 32},
	&"escaner": {
		"vida": 185.0, "dano": 6.0, "velocidad": 105.0, "alcance": 19.0,
		"aviso": 0.4, "intervalo": 0.76, "xp": 4,
	},
	&"centinela": {
		"vida": 265.0, "dano": 9.0, "velocidad": 83.0, "alcance": 220.0,
		"aviso": 0.5, "intervalo": 1.6, "xp": 6,
	},
}
const RADIO: float = 7.0
const DISTANCIA_CENTINELA: float = 110.0
const MARGEN_CENTINELA: float = 20.0
const VELOCIDAD_BALA: float = 240.0
const EMPUJE: float = 72.0
const DISTANCIA_RODEO: float = 26.0
## A esta distancia (px) de su presa el enemigo ya está encima y deja de avanzar (B-050). Debe ser mayor que el paso
## más largo de un fotograma (gusanito veloz: 122 x 1,4 / 60 = 2,8 px) para que nadie la sobrepase.
const DISTANCIA_CONTACTO: float = 4.0
const RADIO_SEPARACION: float = 17.0
const MORDIDA_ARCO: float = 1.9

const GUIONES: Dictionary = {
	&"escaner": "res://src/enemigos/tipos/escaner.gd",
	&"centinela": "res://src/enemigos/tipos/centinela.gd",
	&"cuarentena": "res://src/enemigos/tipos/cuarentena.gd",
	&"gusano": "res://src/enemigos/tipos/gusano.gd",
	&"gusanito": "res://src/enemigos/tipos/gusanito.gd",
	&"cortafuegos": "res://src/enemigos/tipos/cortafuegos.gd",
	&"encriptador": "res://src/enemigos/tipos/encriptador.gd",
	&"espejo": "res://src/enemigos/tipos/espejo.gd",
	&"daemon": "res://src/enemigos/tipos/daemon.gd",
	&"guardia_kernel": "res://src/enemigos/tipos/guardia_kernel.gd",
	&"glitch": "res://src/enemigos/tipos/glitch.gd",
	# Solo en el evento espejo_roto: tu sombra con tu build.
	&"sombra": "res://src/enemigos/tipos/sombra.gd",
}

const MODIFICADORES: Array[StringName] = [&"veloz", &"blindado", &"explosivo", &"vampiro"]
const ELITE_VELOCIDAD: float = 1.4
const ELITE_ARMADURA: float = 0.35
const ELITE_DRENAJE: float = 0.5
const EXPLOSION_RADIO: float = 48.0
const EXPLOSION_AVISO: float = 0.65
const EXPLOSION_ELITE: float = 9.0
const CARGA_VELOCIDAD: float = 320.0
const CARGA_ATURDIDO: float = 1.0
const ESCUDO_GIRO: float = 1.1
const ABANICO: Array[float] = [-0.48, -0.24, 0.0, 0.24, 0.48]
const BALA_LENTA: float = 125.0
const CHARCO_RADIO: float = 28.0
const CHARCO_DURACION: float = 3.0
const LASER_ANCHO: float = 5.0
const ONDA_VELOCIDAD: float = 120.0
const INVOCADOS_MAX: int = 4
const CRIAS: int = 2
const SALTO_TIEMPO: float = 0.32
const SALTO_ANGULO: float = 0.65
const DANO_AUTODESTRUCCION: float = 4.0
const LASER_DESTELLO: float = 0.08
const TELETRANSPORTE_INTERVALO: float = 3.0
const SALTO_PAUSA: float = 0.5
const DAEMON_HUIDA: float = 170.0
const DAEMON_GIROS: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]
const INVOCADO_XP: float = 0.25
## Fase 7B: vida de los invocados (Daemon, jefes, crías de gusano) respecto a la del tipo: no deben hacer de esponja.
const INVOCADO_VIDA: float = 0.35
