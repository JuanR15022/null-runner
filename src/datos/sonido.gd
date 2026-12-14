class_name DatosSonido
extends RefCounted

## Fase 6: mezcla y música por contexto.

## Fundido de la música al cambiar de pista (sale y entra) en segundos.
const FUNDIDO_SALIDA: float = 0.6
const FUNDIDO_ENTRADA: float = 0.8
## Volumen mínimo de un fundido (dB).
const SILENCIO_DB: float = -40.0
## Variación aleatoria de tono (±6 %) en sonidos repetidos/combate (nunca usa Juego.rng).
const TONO_VARIACION: float = 0.06
## Sonidos de interfaz y momentos musicales que mantienen tono fijo salvo repetición rápida.
const TONO_FIJO: Array[StringName] = [&"menu_mover", &"menu_aceptar", &"menu_atras", &"pausa",
	&"dialogo_avanza", &"decision", &"subir_nivel", &"sinergia", &"jefe_aviso", &"jefe_fase", &"jefe_muerte"]
## Tono de voz base de cada NPC del hub al hablar.
const TONO_NPC: Dictionary[StringName, float] = {&"eco": 1.04, &"parche": 0.88, &"luci": 1.22, &"bit": 1.32,
	&"cartero": 0.96, &"abuela_cobol": 0.82, &"cuatro_cero_cuatro": 1.14, &"kernel_panico": 0.78}
## La música baja este tanto (lineal) mientras hay un diálogo o la pausa abierta.
const ATENUACION_MUSICA: float = 0.3
const ATENUACION_SEGUNDOS: float = 0.25
## V2.1: nivel de la música (dB) mientras suena la entrada cinematográfica de un jefe.
const ATENUACION_CINE_DB: float = -28.0
## Efectos muy repetidos: cada repetición dentro de la ventana baja tantos dB (hasta el mínimo) y no suenan más de
## MAX_SIMULTANEOS copias del mismo efecto a la vez.
const REPETICION_VENTANA: float = 0.12
const REPETICION_DB: float = -2.5
const REPETICION_MIN_DB: float = -12.0
const MAX_SIMULTANEOS: int = 5
## V2.4: espera mínima (ms) entre copias del mismo efecto en combate y tope de reproductores reciclados.
const SFX_MIN_MS: int = 35
const POOL_SFX: int = 24
## Efectos que de por sí van más bajos (disparos, golpes y recoger XP suenan decenas de veces por sala).
const BASE_DB: Dictionary[StringName, float] = {&"disparo": -9.0, &"golpe": -8.0, &"recoger_xp": -10.0, &"dialogo_letra": -12.0,
	&"disparo_enemigo": -8.0, &"recoger_bits": -6.0, &"enemigo_aparece": -6.0, &"menu_mover": -6.0,
	&"fuego": -5.0, &"hielo": -5.0, &"corrupcion": -5.0, &"rayo": -4.0, &"golpe_pared": -6.0,
	&"laser_dispara": -5.0, &"tajo": -5.0, &"dagas": -5.0}
## Efecto de prueba de cada deslizador de volumen en Opciones.
const PRUEBA: Dictionary[String, StringName] = {"vol_master": &"menu_aceptar", "vol_musica": &"", "vol_sfx": &"recoger_datos",
	"vol_interfaz": &"menu_mover", "vol_voces": &"dialogo_letra"}
## V2.2 (listo para Steam): buses de audio en orden (el primero es el maestro) y su clave de volumen en Ajustes.
const BUSES: Dictionary[StringName, String] = {&"Master": "vol_master", &"Musica": "vol_musica", &"SFX": "vol_sfx",
	&"Interfaz": "vol_interfaz", &"Voces": "vol_voces"}
const BUS_EFECTOS: StringName = &"SFX"
## Efectos que no van al bus de efectos: los de menús, HUD y avisos van a «Interfaz»; lo que hace de voz (el letra a
## letra de diálogos y cinemáticas, el avance de línea), a «Voces». El resto, a SFX.
const BUS_DE: Dictionary[StringName, StringName] = {
	&"menu_mover": &"Interfaz", &"menu_aceptar": &"Interfaz", &"menu_atras": &"Interfaz", &"pausa": &"Interfaz",
	&"compra": &"Interfaz", &"compra_denegada": &"Interfaz", &"exploit_elegir": &"Interfaz", &"pagina": &"Interfaz",
	&"decision": &"Interfaz", &"subir_nivel": &"Interfaz", &"sinergia": &"Interfaz", &"enemigo_aviso": &"Interfaz",
	&"jefe_aviso": &"Interfaz",
	&"dialogo_letra": &"Voces", &"dialogo_avanza": &"Voces",
}
## V2.2 (accesibilidad): rótulos de sonidos importantes (ajuste «subtitulos», de serie apagado): clave del texto que sale
## como cartel en la HUD y espera mínima (s) entre dos rótulos del mismo efecto.
const ROTULOS: Dictionary[StringName, String] = {&"jefe_aviso": "ROTULO_JEFE", &"elite_aparece": "ROTULO_ELITE",
	&"enemigo_aviso": "ROTULO_ENEMIGOS", &"jugador_muerte": "ROTULO_CAIDA"}
const ROTULO_ESPERA: float = 4.0
## V2.2: con la ventana sin foco (Alt+Tab) el bus maestro se silencia si el ajuste «silenciar_foco» está activo.
const BUS_MAESTRO: StringName = &"Master"
## Música de cada contexto (los ids son archivos de assets/audio/musica).
const MUSICA: Dictionary[StringName, StringName] = {&"menu": &"menu", &"hub": &"hub", &"zona1": &"zona1", &"zona2": &"zona2",
	&"zona3": &"zona3", &"jefe": &"jefe", &"jefe_final": &"jefe_final", &"final_a": &"final_a", &"final_b": &"final_b",
	&"muerte": &"muerte", &"creditos": &"final_a", &"victoria": &"final_a",
	# V2.5 (B-073): la radio pirata (evento) no tenía pista y no cambiaba nada; suena el tema del final B.
	&"radio": &"final_b"}
