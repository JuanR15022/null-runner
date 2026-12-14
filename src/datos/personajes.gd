class_name DatosPersonajes
extends RefCounted

## V2-4: clases nuevas (Daemonista y Phreaker). Desbloqueo (jugando o con datos), procesos de la Daemonista, pasiva del
## Phreaker y números de sus armas y habilidades. `historia.personajes` guarda las compradas, ganadas o rescatadas (las
## que cumplen la condición también cuentan aunque aún no se hayan guardado).
## V2.2: 9 personajes con RAREZA (común, raro, épico, legendario) y una vía de desbloqueo acorde:
## - común: desde el principio (Rompehielos, Script-Kiddie y Rootkit, que ya eran libres: no se le quita a nadie);
## - raro: jugando (partidas terminadas o vencer a CERBERO) o RESCATÁNDOLO en una partida (evento «proceso en cuarentena»);
## - épico: con datos en el portal (y su condición de juego sigue valiendo; los precios de V2-4 no cambian);
## - legendario: un hito de historia (ver un final).
## Lo ya desbloqueado se conserva: lo comprado o ganado está en `historia.personajes` y las condiciones de V2-4 no cambian.

const COMUN: StringName = &"comun"
const RARO: StringName = &"raro"
const EPICO: StringName = &"epico"
const LEGENDARIO: StringName = &"legendario"
const RAREZAS: Array[StringName] = [COMUN, RARO, EPICO, LEGENDARIO]
## Rareza de personaje → rareza de arma (mismos colores que DatosRarezasArma, con su versión para daltonismo).
const RAREZA_ARMA: Dictionary[StringName, StringName] = {COMUN: &"comun", RARO: &"rara", EPICO: &"epica", LEGENDARIO: &"legendaria"}
const RAREZA: Dictionary[StringName, StringName] = {
	&"rompehielos": COMUN, &"script_kiddie": COMUN, &"rootkit": COMUN,
	&"artillera": RARO, &"ping": RARO,
	&"daemonista": EPICO, &"phreaker": EPICO, &"geometra": EPICO,
	&"overflow": LEGENDARIO,
}

## Clase → condición de juego y precio en datos (0 = no se vende). "si": "victorias" | "oleada" (+ "modo") | "partidas" |
## "logro" (+ "id") | "fragmentos" | "final" (cualquiera). "rescate": true = también se libera en el evento de rescate.
const DESBLOQUEO: Dictionary[StringName, Dictionary] = {
	&"daemonista": {"precio": 350, "si": "victorias", "n": 1},
	&"phreaker": {"precio": 500, "si": "oleada", "modo": "infinito", "n": 15},
	&"artillera": {"precio": 0, "si": "partidas", "n": 3, "rescate": true},
	&"ping": {"precio": 0, "si": "logro", "id": "primer_jefe", "n": 1, "rescate": true},
	&"geometra": {"precio": 650, "si": "fragmentos", "n": 12},
	&"overflow": {"precio": 0, "si": "final", "n": 1},
}
## Evento de rescate (DatosEventos): libera al primer personaje rescatable que siga bloqueado.
const EVENTO_RESCATE: StringName = &"proceso_en_cuarentena"

## Ficha del selector: dificultad (1 fácil … 5 difícil) y escala de las barras de vida y velocidad.
const DIFICULTAD: Dictionary[StringName, int] = {
	&"rompehielos": 1, &"script_kiddie": 2, &"rootkit": 3, &"daemonista": 3, &"phreaker": 3,
	&"artillera": 2, &"ping": 4, &"geometra": 4, &"overflow": 5,
}
const BARRA_VIDA: Vector2 = Vector2(60.0, 150.0)
const BARRA_VELOCIDAD: Vector2 = Vector2(130.0, 210.0)
const BARRA_PASOS: int = 5
## Color propio de cada personaje (marcadores, rayos y FX dibujados por código; el sprite lleva su paleta).
const COLOR: Dictionary[StringName, Color] = {
	&"rompehielos": Color("#29f0ff"), &"script_kiddie": Color("#ff6fb0"), &"rootkit": Color("#8a4bff"),
	&"daemonista": Color("#ff3bd4"), &"phreaker": Color("#ffb02e"), &"artillera": Color("#ff9a3c"),
	&"ping": Color("#ffe84a"), &"geometra": Color("#7dffc8"), &"overflow": Color("#ff3b5c"),
}
## Momentos con frase propia de cada personaje (claves PJ_<ID>_<MOMENTO>).
const MOMENTOS: Array[String] = ["SELECCION", "INICIO", "VICTORIA", "MUERTE"]

# --- V2.2 · Artillera ---
## Obús: vuela en arco hasta el primer enemigo de la línea de tiro (o MORTERO_ALCANCE) y estalla.
const MORTERO_ALCANCE: float = 150.0
const MORTERO_VELOCIDAD: float = 420.0
const MORTERO_VUELO_MIN: float = 0.06
const MORTERO_CONO: float = 0.22
const MORTERO_RADIO: float = 30.0
const MORTERO_ALTURA: float = 18.0
const MORTERO_ABANICO: float = 0.18
const MORTERO_REBOTE_FACTOR: float = 0.5
const MORTERO_REBOTE_RADIO: float = 80.0
## Pasiva «Asentada»: quieta (velocidad < ASENTADA_UMBRAL) sus obuses hacen +ASENTADA_DANO.
const ASENTADA_UMBRAL: float = 12.0
const ASENTADA_DANO: float = 0.25
## Bombardeo: marca una zona delante y le caen obuses tras un aviso.
const BOMBARDEO_DISTANCIA: float = 110.0
const BOMBARDEO_RADIO: float = 56.0
const BOMBARDEO_AVISO: float = 0.7
const BOMBARDEO_OBUSES: int = 5
const BOMBARDEO_INTERVALO: float = 0.18
const BOMBARDEO_RADIO_OBUS: float = 26.0

# --- V2.2 · Ping ---
## Bujía: golpe corto; corriendo (velocidad > BUJIA_CARRERA) pega +BUJIA_BONO.
const BUJIA_CARRERA: float = 110.0
const BUJIA_BONO: float = 0.4
## Pasiva: el dash deja una estela que daña (múltiplo del daño de referencia por tic).
const ESTELA_MULTIPLO: float = 0.8
const ESTELA_DURACION: float = 1.2
const ESTELA_PASO: float = 0.04
const ESTELA_TICK: float = 0.25
const ESTELA_RADIO: float = 12.0
## Jitter: el primer ataque tras un dash (dentro de JITTER_VENTANA s) pega más.
const JITTER_VENTANA: float = 0.6
## 0 ms: el mundo se ralentiza un instante (Lag a los enemigos cercanos y sus balas más lentas).
const CERO_RADIO: float = 220.0
const CERO_DURACION: float = 2.5
const CERO_BALAS: float = 0.35

# --- V2.2 · Geómetra ---
## Baliza: la bala golpea y además planta un nodo en la línea de tiro; los nodos se enlazan con rayos que dañan.
const BALIZA_DISTANCIA: float = 90.0
const BALIZA_MAXIMO: int = 3
const BALIZA_VIDA: float = 4.0
const BALIZA_TICK: float = 0.3
const BALIZA_ENLACE_MULTIPLO: float = 0.35
const BALIZA_ENLACE_LARGO: float = 140.0
const BALIZA_ENLACE_ANCHO: float = 7.0
## chmod: reescribe un círculo del suelo: Lag y daño a los enemigos de dentro, cura a la Geómetra si está dentro.
const CHMOD_DISTANCIA: float = 80.0
const CHMOD_RADIO: float = 60.0
const CHMOD_DURACION: float = 5.0
const CHMOD_TICK: float = 0.5
const CHMOD_CURA: float = 1.5
const CHMOD_LAG: float = 0.6

# --- V2.2 · Overflow ---
## Pasiva «Desbordamiento»: hasta +RIESGO_MAXIMO de daño según la vida que le falte; el crítico de sus golpes pega más.
const RIESGO_MAXIMO: float = 0.6
const RIESGO_CRITICO_DANO: float = 0.5
## All-in: con menos de ALL_IN_UMBRAL de vida, críticos aún más fuertes.
const ALL_IN_UMBRAL: float = 0.5
## Doble o nada: paga una fracción de la vida actual y lanza una moneda.
const DOBLE_COSTE: float = 0.2
const DOBLE_PROBABILIDAD: float = 0.55
const DOBLE_DURACION: float = 6.0
const DOBLE_GANA_DANO: float = 1.0
const DOBLE_GANA_CRITICO: float = 0.5
const DOBLE_PIERDE_DANO: float = 0.15

# --- Daemonista: procesos (drones) permanentes ---
const PROCESOS_BASE: int = 2
## Daño por disparo como múltiplo del daño de referencia de la clase (`DatosArmas.dano_relativo`).
const PROCESO_MULTIPLO: float = 0.9
const PROCESO_INTERVALO: float = 0.5
const PROCESO_RADIO: float = 200.0
const PROCESO_ORBITA: float = 16.0
const PROCESO_RITMO: float = 2.4
## Los procesos concentran el fuego en el marcado: +50 % de su daño.
const MARCA_FACTOR: float = 1.5
const MARCA_DURACION: float = 3.0
const COLOR_MARCA: Color = Color("#ff3bd4")
# Enjambre: los procesos giran como sierra mientras se ataca.
const SIERRA_DURACION: float = 0.35
const SIERRA_RITMO: float = 9.0
const SIERRA_MINIMO: float = 0.5
# Cron: procesos kamikaze.
const CRON_PROCESOS: int = 3
const CRON_VELOCIDAD: float = 210.0
const CRON_BUSQUEDA: float = 240.0
const CRON_RADIO: float = 30.0
const CRON_DETONAR: float = 10.0
const CRON_VIDA: float = 3.0
const CRON_ABANICO: float = 0.7
# sudo kill: sacrifica un proceso (vuelve a los SUDO_REGRESO s).
const SUDO_ALCANCE: float = 160.0
const SUDO_DISTANCIA: float = 48.0
const SUDO_RADIO: float = 62.0
const SUDO_REGRESO: float = 6.0
const SUDO_REEMBOLSO: float = 0.5

# --- Phreaker ---
## Pasiva: los aturdidos o con Lag reciben +15 % de tu daño.
const RESONANCIA: float = 0.15
# Módem: onda en cono que atraviesa y empuja; cada MODEM_CADA ondas aturde.
const MODEM_ALCANCE: float = 58.0
const MODEM_ARCO: float = 70.0
const MODEM_BLANCOS: int = 3
const MODEM_EMPUJE: float = 2.2
const MODEM_CADA: int = 5
const MODEM_ATURDIDO: float = 0.4
const MODEM_SEPARACION: float = 0.45
const MODEM_REBOTE_FACTOR: float = 0.5
const MODEM_REBOTE_RADIO: float = 90.0
const MODEM_VISIBLE: float = 0.12
# Diapasón: proyectil lento que rebota en paredes y deja un anillo al parar.
const DIAPASON_VELOCIDAD: float = 250.0
const DIAPASON_DURACION: float = 1.6
const DIAPASON_REBOTES: int = 2
const DIAPASON_ANILLO_RADIO: float = 30.0
const DIAPASON_ANILLO_FACTOR: float = 0.6
# Tono 2600: pulso que aturde y devuelve las balas.
const TONO_RADIO: float = 72.0
const TONO_ATURDIDO: float = 1.2
const TONO_REFLEJO: float = 1.0
## Radio que dibuja el sprite `tono_2600` a escala 1 (se escala al radio real).
const FX_TONO_RADIO: float = 32.0
# Ruido blanco: zona con Lag donde las balas enemigas se desvían.
const RUIDO_RADIO: float = 64.0
const RUIDO_DURACION: float = 4.0
const RUIDO_TICK: float = 0.5
const RUIDO_DISTANCIA: float = 30.0
const RUIDO_DESVIO_MIN: float = 0.35
const RUIDO_DESVIO_MAX: float = 0.75
# Exclusivo Blue box: aturdido de los ataques.
const BLUE_BOX_ATURDIDO: float = 0.4

const GRUPO_KAMIKAZES: StringName = &"procesos_kamikaze"


## La clase lleva procesos permanentes (Daemonista).
static func tiene_procesos(clase: StringName) -> bool:
	return clase == &"daemonista"


## Bono de la pasiva del Phreaker contra aturdidos o con Lag (0 en las demás clases).
static func resonancia(clase: StringName) -> float:
	return RESONANCIA if clase == &"phreaker" else 0.0


## DPS nominal de los procesos de base contra un blanco (marcado o no): lo usa `DatosArmas.dps_efectivo` de la consola.
static func dps_procesos(marcado: bool) -> float:
	var golpe: float = DatosArmas.dano_relativo(PROCESO_MULTIPLO, &"daemonista") * (MARCA_FACTOR if marcado else 1.0)
	return PROCESOS_BASE * golpe / PROCESO_INTERVALO


## Mejor oleada alcanzada en un modo arcade: la guardada aparte del top 10 (`meta.records_arcade["<modo>_mejor_oleada"]`)
## o, en guardados de antes, la mejor de su lista de récords (clave "oleada").
static func oleada_maxima(meta: Dictionary, modo: String) -> int:
	var records: Variant = meta.get("records_arcade", {})
	if not records is Dictionary:
		return 0
	var lista: Variant = (records as Dictionary).get(modo, [])
	var mejor: int = int((records as Dictionary).get(modo + "_mejor_oleada", 0))
	if lista is Array:
		for record: Variant in lista:
			if record is Dictionary:
				mejor = maxi(mejor, int((record as Dictionary).get("oleada", 0)))
	return mejor


static func bloqueable(clase: StringName) -> bool:
	return DESBLOQUEO.has(clase)


static func rareza(clase: StringName) -> StringName:
	return RAREZA.get(clase, COMUN)


## Color de la rareza (el de las armas, con su versión para daltonismo).
static func color_rareza(clase: StringName) -> Color:
	return DatosRarezasArma.color(RAREZA_ARMA[rareza(clase)])


static func precio(clase: StringName) -> int:
	return int(DESBLOQUEO.get(clase, {}).get("precio", 0))


static func rescatable(clase: StringName) -> bool:
	return bool(DESBLOQUEO.get(clase, {}).get("rescate", false))


## Progreso de la condición de juego: x = lo que llevas, y = lo que hace falta.
static func progreso(historia: Dictionary, meta: Dictionary, clase: StringName) -> Vector2i:
	if not DESBLOQUEO.has(clase):
		return Vector2i(1, 1)
	var fila: Dictionary = DESBLOQUEO[clase]
	var objetivo: int = int(fila.get("n", 1))
	var actual: int = 0
	match String(fila["si"]):
		"victorias":
			actual = int(meta.get("victorias", 0))
		"oleada":
			actual = oleada_maxima(meta, String(fila["modo"]))
		"partidas":
			actual = int(meta.get("partidas", 0))
		"logro":
			actual = 1 if String(fila["id"]) in historia.get("logros", []) else 0
		"fragmentos":
			var fragmentos: Variant = historia.get("fragmentos", [])
			actual = (fragmentos as Array).size() if fragmentos is Array else 0
		"final":
			var finales: Variant = meta.get("finales", [])
			actual = (finales as Array).size() if finales is Array else 0
	return Vector2i(mini(actual, objetivo), objetivo)


## Se cumple la condición de juego de la clase.
static func condicion_cumplida(meta: Dictionary, clase: StringName, historia: Dictionary = {}) -> bool:
	if not DESBLOQUEO.has(clase):
		return true
	var hecho: Vector2i = progreso(historia, meta, clase)
	return hecho.x >= hecho.y


static func desbloqueada(historia: Dictionary, meta: Dictionary, clase: StringName) -> bool:
	if not DatosClases.CLASES.has(clase):
		return false
	# V2.1: en el modo prueba (código secreto) todas las clases están abiertas.
	if DatosCodigos.visible():
		return true
	return not DESBLOQUEO.has(clase) or String(clase) in historia.get("personajes", []) or condicion_cumplida(meta, clase, historia)


## Clases elegibles en este guardado (en el orden del portal).
static func disponibles(historia: Dictionary, meta: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	for clase: StringName in DatosClases.ORDEN:
		if desbloqueada(historia, meta, clase):
			lista.append(clase)
	return lista


## Apunta en `historia.personajes` las que ya cumplen su condición. Devuelve las nuevas.
static func actualizar(historia: Dictionary, meta: Dictionary) -> Array[StringName]:
	var nuevas: Array[StringName] = []
	var lista: Array = historia.get_or_add("personajes", [])
	for clase: StringName in DESBLOQUEO:
		if not String(clase) in lista and condicion_cumplida(meta, clase, historia):
			lista.append(String(clase))
			nuevas.append(clase)
	return nuevas


## Compra una clase con datos (una sola vez; las que no se venden, nunca). Devuelve si se desbloqueó.
static func comprar(historia: Dictionary, meta: Dictionary, clase: StringName) -> bool:
	if precio(clase) <= 0 or desbloqueada(historia, meta, clase):
		return false
	if int(meta.get("datos", 0)) < precio(clase):
		return false
	meta["datos"] = int(meta["datos"]) - precio(clase)
	historia.get_or_add("personajes", []).append(String(clase))
	return true


## Clases bloqueadas que ya se pueden comprar (para el cartel NUEVO del portal).
static func comprables(historia: Dictionary, meta: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	for clase: StringName in DESBLOQUEO:
		if precio(clase) > 0 and not desbloqueada(historia, meta, clase) and int(meta.get("datos", 0)) >= precio(clase):
			lista.append(clase)
	return lista


## Primer personaje que se puede rescatar en una partida (bloqueado y con "rescate"); vacío si no queda ninguno.
static func por_rescatar(historia: Dictionary, meta: Dictionary) -> StringName:
	if DatosCodigos.visible():
		return &""
	for clase: StringName in DatosClases.ORDEN:
		if rescatable(clase) and not desbloqueada(historia, meta, clase):
			return clase
	return &""


## Libera al personaje del rescate (queda en `historia.personajes`). Devuelve el liberado (vacío si no había).
static func rescatar(historia: Dictionary, meta: Dictionary) -> StringName:
	var clase: StringName = por_rescatar(historia, meta)
	if clase != &"":
		historia.get_or_add("personajes", []).append(String(clase))
	return clase


## V2.2: pasiva de Overflow («Desbordamiento»): [factor de daño, daño de crítico extra] según la vida que le falta.
## All-in suma daño de crítico por debajo de ALL_IN_UMBRAL de vida. Las demás clases: [1, 0].
static func riesgo(clase: StringName, fraccion_vida: float, all_in: float = 0.0) -> Vector2:
	if clase != &"overflow":
		return Vector2(1.0, 0.0)
	var faltante: float = clampf(1.0 - fraccion_vida, 0.0, 1.0)
	var critico: float = RIESGO_CRITICO_DANO + (all_in if fraccion_vida < ALL_IN_UMBRAL else 0.0)
	return Vector2(1.0 + faltante * RIESGO_MAXIMO, critico)


## Clave de un texto del personaje: "SELECCION", "INICIO", "VICTORIA", "MUERTE", "MOTE", "ESTILO" o "RESCATE".
static func frase(clase: StringName, momento: String) -> String:
	return "PJ_%s_%s" % [String(clase).to_upper(), momento]


## Barra de 1..BARRA_PASOS para la ficha ("vida", "velocidad" o "dificultad").
static func barra(clase: StringName, tipo: String) -> int:
	var fila: Dictionary = DatosClases.CLASES[clase]
	match tipo:
		"vida":
			return clampi(1 + roundi(inverse_lerp(BARRA_VIDA.x, BARRA_VIDA.y, float(fila["vida"])) * (BARRA_PASOS - 1)), 1, BARRA_PASOS)
		"velocidad":
			return clampi(1 + roundi(inverse_lerp(BARRA_VELOCIDAD.x, BARRA_VELOCIDAD.y, float(fila["velocidad"])) * (BARRA_PASOS - 1)), 1, BARRA_PASOS)
	return clampi(int(DIFICULTAD.get(clase, 3)), 1, BARRA_PASOS)
