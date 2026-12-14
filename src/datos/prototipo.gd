class_name DatosPrototipo
extends RefCounted

const XP_BASE: int = 10
const XP_POR_NIVEL: int = 6
const RECOGIDA_VELOCIDAD: float = 265.0
const RECOGIDA_RADIO: float = 8.0
const BOT_TIEMPO_MAXIMO: float = 180.0
## Cambio mínimo de progreso (en vidas de enemigo) que reinicia el vigilante: solo filtra el ruido de coma flotante;
## un tick de quemado (0,33) a Arconte (72.600 de vida) ya vale ~5e-6.
const BOT_PROGRESO_MINIMO: float = 1e-9
const BOT_ACELERACION: float = 4.0
const BOT_FRECUENCIA: int = 240
const BOT_DISTANCIA_TIRO: float = 135.0
const BOT_DISTANCIA_PELIGRO: float = 33.0
const BOT_HORIZONTE_BALA: float = 0.27
const BOT_REACCION: float = 0.46

const BOT_BONO_PRIORIDAD: int = 1
## Fase 7B: gusto al azar del bot al elegir exploit (puntos; completar una sinergia vale BOT_BONO_SINERGIA).
const BOT_GUSTO_EXPLOIT: float = 3.0
const BOT_BONO_SINERGIA: int = 10
const BOT_ALCANCE: float = 0.8
## Distancia a la que el bot considera que llegó a una tarea fuera de combate.
const BOT_TAREA_RADIO: float = 6.0
const BOT_HABILIDAD: float = 0.7
## `--aprende`: anticipación ante los patrones de un jefe en el primer intento y lo que gana con cada intento más.
const BOT_APRENDE_BASE: float = 0.4
const BOT_APRENDE_PASO: float = 0.2
