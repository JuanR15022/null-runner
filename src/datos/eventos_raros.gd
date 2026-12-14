class_name DatosEventos
extends RefCounted

## Eventos raros (GDD §14.3) como datos. Cada evento: "quien" (personaje que habla), "intro" (claves de texto),
## "npc" (si es un encuentro con un NPC escondido; "intro_2" para el segundo encuentro) y "opciones".
## Cada opción: "id", "texto" (con un %d por resultado si hay azar: la probabilidad se ve en pantalla),
## "condicion" (ver Sucesos.cumple) y "resultados": [{"prob", "efectos", "texto"}]. Los efectos los aplica Sucesos.

const EVENTOS: Dictionary[StringName, Dictionary] = {
	&"mercado_negro": {
		"quien": &"sistema", "intro": ["EVT_MERCADO_1", "EVT_MERCADO_2"],
		"opciones": [
			{"id": &"cambiar", "texto": "EVT_MERCADO_A", "condicion": {"vida_max_min": 60.0, "artefactos": true},
				"resultados": [{"prob": 1.0, "efectos": [{"t": "vida_max", "n": -20.0}, {"t": "artefacto"}], "texto": "EVT_MERCADO_A_R"}]},
			{"id": &"seguir", "texto": "EVT_MERCADO_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_MERCADO_B_R"}]},
		],
	},
	&"proceso_huerfano": {
		"quien": &"sistema", "intro": ["EVT_HUERFANO_1", "EVT_HUERFANO_2"],
		"opciones": [
			{"id": &"escoltar", "texto": "EVT_HUERFANO_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "escolta"}], "texto": "EVT_HUERFANO_A_R"}]},
			{"id": &"absorber", "texto": "EVT_HUERFANO_B",
				"resultados": [{"prob": 1.0, "efectos": [{"t": "dano", "f": 0.1}, {"t": "empatia", "n": -1}, {"t": "control", "n": 1}], "texto": "EVT_HUERFANO_B_R"}]},
			{"id": &"ignorar", "texto": "EVT_HUERFANO_C", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_HUERFANO_C_R"}]},
		],
	},
	&"fuente_entropia": {
		"quien": &"sistema", "intro": ["EVT_FUENTE_1"],
		"opciones": [
			{"id": &"apostar", "texto": "EVT_FUENTE_A", "condicion": {"bits_min": 10},
				"resultados": [
					{"prob": 0.55, "efectos": [{"t": "apuesta", "x": 0}], "texto": "EVT_FUENTE_X0"},
					{"prob": 0.35, "efectos": [{"t": "apuesta", "x": 2}], "texto": "EVT_FUENTE_X2"},
					{"prob": 0.10, "efectos": [{"t": "apuesta", "x": 3}], "texto": "EVT_FUENTE_X3"},
				]},
			{"id": &"irse", "texto": "EVT_FUENTE_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_FUENTE_B_R"}]},
		],
	},
	&"actualizacion_forzosa": {
		"quien": &"sistema", "intro": ["EVT_ACTUALIZACION_1", "EVT_ACTUALIZACION_2"],
		"opciones": [
			{"id": &"aceptar", "texto": "EVT_ACTUALIZACION_A", "condicion": {"exploits_min": 1},
				"resultados": [{"prob": 1.0, "efectos": [{"t": "retirar_exploits"}], "texto": "EVT_ACTUALIZACION_A_R"}]},
			{"id": &"posponer", "texto": "EVT_ACTUALIZACION_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_ACTUALIZACION_B_R"}]},
		],
	},
	&"copia_pirata": {
		"quien": &"sistema", "intro": ["EVT_COPIA_1"],
		"opciones": [
			{"id": &"copiar", "texto": "EVT_COPIA_A", "condicion": {"exploits_min": 1},
				"resultados": [
					{"prob": 0.7, "efectos": [{"t": "exploit_mas"}], "texto": "EVT_COPIA_BIEN"},
					{"prob": 0.3, "efectos": [{"t": "exploit_menos"}], "texto": "EVT_COPIA_CORRUPTA"},
				]},
			{"id": &"no", "texto": "EVT_COPIA_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_COPIA_B_R"}]},
		],
	},
	&"auditor": {
		"quien": &"auditor", "intro": ["EVT_AUDITOR_1", "EVT_AUDITOR_2"],
		"opciones": [
			{"id": &"pagar", "texto": "EVT_AUDITOR_A", "condicion": {"bits_min": 30},
				"resultados": [{"prob": 1.0, "efectos": [{"t": "bits", "n": -30}], "texto": "EVT_AUDITOR_A_R"}]},
			{"id": &"convencer", "texto": "EVT_AUDITOR_C", "condicion": {"empatia_min": 1},
				"resultados": [{"prob": 1.0, "efectos": [{"t": "llaves", "n": 1}], "texto": "EVT_AUDITOR_C_R"}]},
			{"id": &"pelear", "texto": "EVT_AUDITOR_B",
				"resultados": [{"prob": 1.0, "efectos": [{"t": "pelea", "oleadas": [["cortafuegos", "centinela"]], "elites": 2,
					"premio": [{"t": "artefacto"}, {"t": "bits", "n": 30}]}], "texto": "EVT_AUDITOR_B_R"}]},
		],
	},
	&"espejo_roto": {
		"quien": &"sistema", "intro": ["EVT_ESPEJO_1", "EVT_ESPEJO_2"],
		"opciones": [
			{"id": &"pelear", "texto": "EVT_ESPEJO_A",
				"resultados": [{"prob": 1.0, "efectos": [{"t": "pelea", "oleadas": [["sombra"]], "elites": 0, "premio": [{"t": "exploit_epico"}]}], "texto": "EVT_ESPEJO_A_R"}]},
			{"id": &"romper", "texto": "EVT_ESPEJO_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_ESPEJO_B_R"}]},
		],
	},
	&"cuello_de_botella": {
		"quien": &"sistema", "intro": ["EVT_CUELLO_1"],
		"opciones": [
			{"id": &"aceptar", "texto": "EVT_CUELLO_A",
				"resultados": [{"prob": 1.0, "efectos": [{"t": "temporal", "id": "sin_dash", "salas": 2}, {"t": "llaves", "n": 2}], "texto": "EVT_CUELLO_A_R"}]},
			{"id": &"rechazar", "texto": "EVT_CUELLO_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_CUELLO_B_R"}]},
		],
	},
	&"huevo_de_pascua": {
		"quien": &"luci", "intro": ["EVT_HUEVO_1", "EVT_HUEVO_2"],
		"opciones": [
			{"id": &"jugar", "texto": "EVT_HUEVO_A",
				"resultados": [{"prob": 1.0, "efectos": [{"t": "minijuego", "premio": [{"t": "artefacto"}, {"t": "bits", "n": 20}]}], "texto": "EVT_HUEVO_A_R"}]},
			{"id": &"no", "texto": "EVT_HUEVO_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_HUEVO_B_R"}]},
		],
	},
	&"banco_de_datos": {
		"quien": &"sistema", "intro": ["EVT_BANCO_1", "EVT_BANCO_2"],
		"opciones": [
			{"id": &"depositar", "texto": "EVT_BANCO_A", "condicion": {"datos_min": 1},
				"resultados": [{"prob": 1.0, "efectos": [{"t": "banco"}], "texto": "EVT_BANCO_A_R"}]},
			{"id": &"no", "texto": "EVT_BANCO_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_BANCO_B_R"}]},
		],
	},
	# V2.2: un personaje raro encerrado en cuarentena; al liberarlo queda desbloqueado (DatosPersonajes.rescatar). Solo sale
	# si queda alguno por rescatar (Sucesos.elegir).
	&"proceso_en_cuarentena": {
		"quien": &"sistema", "intro": ["EVT_CUARENTENA_1", "EVT_CUARENTENA_2"],
		"opciones": [
			{"id": &"liberar", "texto": "EVT_CUARENTENA_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "rescate"}], "texto": "EVT_CUARENTENA_A_R"}]},
			{"id": &"dejar", "texto": "EVT_CUARENTENA_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_CUARENTENA_B_R"}]},
		],
	},
	&"radio_pirata": {
		"quien": &"luci", "intro": ["EVT_RADIO_1"],
		"opciones": [
			{"id": &"sintonizar", "texto": "EVT_RADIO_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "radio"}], "texto": "EVT_RADIO_A_R"}]},
			{"id": &"apagar", "texto": "EVT_RADIO_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_RADIO_B_R"}]},
		],
	},
	&"cementerio_de_versiones": {
		"quien": &"sistema", "intro": ["EVT_CEMENTERIO_1", "EVT_CEMENTERIO_2"],
		"opciones": [
			{"id": &"rompehielos", "texto": "EVT_CEMENTERIO_ROMPEHIELOS", "condicion": {"otra_clase": "rompehielos"},
				"resultados": [{"prob": 1.0, "efectos": [{"t": "prestar", "clase": "rompehielos"}], "texto": "EVT_CEMENTERIO_R"}]},
			{"id": &"script_kiddie", "texto": "EVT_CEMENTERIO_SCRIPT_KIDDIE", "condicion": {"otra_clase": "script_kiddie"},
				"resultados": [{"prob": 1.0, "efectos": [{"t": "prestar", "clase": "script_kiddie"}], "texto": "EVT_CEMENTERIO_R"}]},
			{"id": &"rootkit", "texto": "EVT_CEMENTERIO_ROOTKIT", "condicion": {"otra_clase": "rootkit"},
				"resultados": [{"prob": 1.0, "efectos": [{"t": "prestar", "clase": "rootkit"}], "texto": "EVT_CEMENTERIO_R"}]},
			{"id": &"irse", "texto": "EVT_CEMENTERIO_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_CEMENTERIO_B_R"}]},
		],
	},
	&"cron_job": {
		"quien": &"terminal", "intro": ["EVT_CRON_1", "EVT_CRON_2"],
		"opciones": [
			{"id": &"aceptar", "texto": "EVT_CRON_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "cron"}], "texto": "EVT_CRON_A_R"}]},
			{"id": &"rechazar", "texto": "EVT_CRON_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_CRON_B_R"}]},
		],
	},
	&"fork": {
		"quien": &"sistema", "intro": ["EVT_FORK_1"],
		"opciones": [
			{"id": &"dividirse", "texto": "EVT_FORK_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "fork"}], "texto": "EVT_FORK_A_R"}]},
			{"id": &"no", "texto": "EVT_FORK_B", "resultados": [{"prob": 1.0, "efectos": [], "texto": "EVT_FORK_B_R"}]},
		],
	},
	&"el_cartero": {
		"quien": &"cartero", "npc": &"cartero", "intro": ["EVT_CARTERO_1", "EVT_CARTERO_2"], "intro_2": ["EVT_CARTERO_3", "EVT_CARTERO_4"],
		"opciones": [
			{"id": &"firmar", "texto": "EVT_CARTERO_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "npc"}, {"t": "llaves", "n": 1}], "texto": "EVT_CARTERO_A_R"}]},
			{"id": &"no", "texto": "EVT_CARTERO_B", "resultados": [{"prob": 1.0, "efectos": [{"t": "npc"}], "texto": "EVT_CARTERO_B_R"}]},
		],
	},
	&"abuela_cobol": {
		"quien": &"abuela_cobol", "npc": &"abuela_cobol", "intro": ["EVT_ABUELA_1", "EVT_ABUELA_2"], "intro_2": ["EVT_ABUELA_3", "EVT_ABUELA_4"],
		"opciones": [
			{"id": &"escuchar", "texto": "EVT_ABUELA_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "npc"}, {"t": "datos", "n": 10}], "texto": "EVT_ABUELA_A_R"}]},
			{"id": &"prisa", "texto": "EVT_ABUELA_B", "resultados": [{"prob": 1.0, "efectos": [{"t": "npc"}], "texto": "EVT_ABUELA_B_R"}]},
		],
	},
	&"cuatro_cero_cuatro": {
		"quien": &"cuatro_cero_cuatro", "npc": &"cuatro_cero_cuatro", "intro": ["EVT_404_1"], "intro_2": ["EVT_404_2"],
		"opciones": [
			{"id": &"saludar", "texto": "EVT_404_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "npc"}, {"t": "bits", "n": 15}], "texto": "EVT_404_A_R"}]},
			{"id": &"no", "texto": "EVT_404_B", "resultados": [{"prob": 1.0, "efectos": [{"t": "npc"}], "texto": "EVT_404_B_R"}]},
		],
	},
	&"kernel_panic": {
		"quien": &"kernel_panico", "npc": &"kernel_panico", "intro": ["EVT_KERNEL_1", "EVT_KERNEL_2"], "intro_2": ["EVT_KERNEL_3", "EVT_KERNEL_4"],
		"opciones": [
			{"id": &"saludo", "texto": "EVT_KERNEL_A", "resultados": [{"prob": 1.0, "efectos": [{"t": "npc"}, {"t": "curar", "f": 0.3}], "texto": "EVT_KERNEL_A_R"}]},
			{"id": &"no", "texto": "EVT_KERNEL_B", "resultados": [{"prob": 1.0, "efectos": [{"t": "npc"}], "texto": "EVT_KERNEL_B_R"}]},
		],
	},
}

## Texto de bloqueo de cada condición (con %d o %s si lleva valor).
const BLOQUEOS: Dictionary[String, String] = {
	"bits_min": "BLOQ_BITS", "datos_min": "BLOQ_DATOS", "exploits_min": "BLOQ_EXPLOITS", "vida_max_min": "BLOQ_VIDA",
	"artefactos": "BLOQ_ARTEFACTOS", "llaves_min": "BLOQ_LLAVES", "empatia_min": "BLOQ_EMPATIA", "otra_clase": "BLOQ_CLASE",
}
const MUDANZA: String = "NPC_MUDANZA"

## Números de los efectos.
const RADIO_VELOCIDAD: float = 0.1
const FORK_DANO: float = 0.3
const FORK_INTERVALO: float = 0.8
const FORK_RADIO: float = 120.0
const FORK_DESPLAZAMIENTO: Vector2 = Vector2(-14, -10)
const PRESTAR_SALAS: int = 3
const ESCOLTA_SALAS: int = 1
const ESCOLTA_PREMIO: Array[Dictionary] = [{"t": "bits", "n": 25}, {"t": "llaves", "n": 1}]
## Sin margen: hay que llegar al jefe por el camino más corto (o un atajo).
const CRON_MARGEN: int = 0
const CRON_PREMIO: Array[Dictionary] = [{"t": "artefacto"}, {"t": "datos", "n": 15}]
const BANCO_INTERES: float = 0.5
## Fuente de entropía: fracción de los bits que se apuesta (valor esperado 0,55·0 + 0,35·2 + 0,10·3 = 1: sin ganancia media).
const APUESTA_FRACCION: float = 0.5
const MINIJUEGO_BALDOSAS: int = 5
const MINIJUEGO_TIEMPO: float = 10.0
## Baldosas del minijuego en elipse alrededor del centro (radios en tiles) con un poco de desorden angular.
const MINIJUEGO_RADIOS: Vector2 = Vector2(6, 4)
const MINIJUEGO_DESORDEN: float = 0.3
const MINIJUEGO_PISAR: float = 0.6
## Proceso huérfano: vida de la escolta (si muere, se pierde el premio).
const ESCOLTA_VIDA: float = 40.0
const ESCOLTA_DESPLAZAMIENTO: Vector2 = Vector2(14, 10)
## Sombra de espejo_roto: vida respecto a la vida máxima de NULL.
const SOMBRA_VIDA: float = 1.5
## B-029: tope del multiplicador de daño que la sombra copia de NULL (ningún golpe común por encima del jefe).
const SOMBRA_DANO_MAX: float = 1.2
## Peso extra de los encuentros con NPC escondidos al sortear un evento.
const PESO_NPC: int = 2
