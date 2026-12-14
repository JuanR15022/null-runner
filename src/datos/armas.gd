class_name DatosArmas
extends RefCounted

## Armas y habilidades por clase (GDD §14.6). La primera de cada lista viene desbloqueada;
## el resto se compra a Abuela COBOL (con datos) o llega con logros.
##
## Qué hace cada exploit de ataque con cada arma (lo prueba tests/test_armas.gd):
## - Todo daño de arma pasa por Jugador._crear_golpe con la etiqueta "ataque": daño, crítico, berserker,
##   estados (sobrecalentar, ping_alto, troyano), arco voltaico, kill -9, congelar_proceso y sinergias valen igual.
## - "proyectil" (pistola, escopeta, torreta): multihilo = +1/2/3 proyectiles; perforar = atraviesan +1/2/3; rebote = rebotan 1/2/3.
## - "rayo" (láser): multihilo = +1/2/3 rayos en abanico; perforar = el rayo atraviesa +1/2/3 enemigos;
##   rebote = el rayo salta a 1/2/3 enemigos cercanos (50 % del daño). La cadencia sube los pulsos por segundo.
## - "cuchilla" (cuchillas): multihilo = +1/2/3 cuchillas; perforar = +15/30/45 % de distancia (ya atraviesan);
##   rebote = antes de volver saltan a 1/2/3 enemigos cercanos.
## - "cuerpo" (hacha, martillo, guanteletes, dagas, látigo, enjambre): multihilo = +20/40/60° de arco; perforar = +15/30/45 % de alcance;
##   rebote = devuelve el 30/60/90 % de las balas que golpea.
## - V2-4: consola y diapasón son "proyectil" (el diapasón suma sus 2 rebotes de pared a los de rebote); el módem es "rayo":
##   multihilo = +1/2/3 conos en abanico; perforar = cada cono alcanza +1/2/3 enemigos más; rebote = la onda salta a 1/2/3
##   enemigos cercanos (50 %).

const ARMAS: Dictionary[StringName, Dictionary] = {
	&"hacha": {"clase": &"rompehielos", "script": "res://src/jugador/ataque_tajo.gd", "modo": &"cuerpo",
		"dano": 29.0, "cadencia": 2.2, "alcance": 34.0, "arco": 110.0},
	&"martillo": {"clase": &"rompehielos", "script": "res://src/jugador/ataque_martillo.gd", "modo": &"cuerpo",
		"dano": 50.0, "cadencia": 0.9, "alcance": 30.0, "arco": 140.0},
	&"guanteletes": {"clase": &"rompehielos", "script": "res://src/jugador/ataque_guanteletes.gd", "modo": &"cuerpo",
		"dano": 11.0, "cadencia": 5.0, "alcance": 24.0, "arco": 80.0},
	&"pistola": {"clase": &"script_kiddie", "script": "res://src/jugador/ataque_disparo.gd", "modo": &"proyectil",
		"dano": 10.0, "cadencia": 5.0, "alcance": 0.0, "arco": 0.0},
	&"escopeta": {"clase": &"script_kiddie", "script": "res://src/jugador/ataque_escopeta.gd", "modo": &"proyectil",
		"dano": 8.0, "cadencia": 1.6, "alcance": 0.0, "arco": 0.0, "distancia_bot": 70.0},
	&"laser": {"clase": &"script_kiddie", "script": "res://src/jugador/ataque_laser.gd", "modo": &"rayo",
		"dano": 33.0, "cadencia": 5.0, "alcance": 0.0, "arco": 0.0},
	&"dagas": {"clase": &"rootkit", "script": "res://src/jugador/ataque_dagas.gd", "modo": &"cuerpo",
		"dano": 14.0, "cadencia": 1.8, "alcance": 30.0, "arco": 100.0},
	&"cuchillas": {"clase": &"rootkit", "script": "res://src/jugador/ataque_cuchillas.gd", "modo": &"cuchilla",
		"dano": 22.0, "cadencia": 1.4, "alcance": 0.0, "arco": 0.0},
	&"latigo": {"clase": &"rootkit", "script": "res://src/jugador/ataque_latigo.gd", "modo": &"cuerpo",
		"dano": 38.0, "cadencia": 1.6, "alcance": 46.0, "arco": 150.0},
	# V2-4: Daemonista (consola marca; enjambre = los procesos como sierra) y Phreaker (módem en cono; diapasón que rebota).
	&"consola": {"clase": &"daemonista", "script": "res://src/jugador/ataque_consola.gd", "modo": &"proyectil",
		"dano": 9.0, "cadencia": 2.2, "alcance": 0.0, "arco": 0.0},
	&"enjambre": {"clase": &"daemonista", "script": "res://src/jugador/ataque_enjambre.gd", "modo": &"cuerpo",
		"dano": 12.0, "cadencia": 4.0, "alcance": 26.0, "arco": 300.0},
	&"modem": {"clase": &"phreaker", "script": "res://src/jugador/ataque_modem.gd", "modo": &"rayo",
		"dano": 15.0, "cadencia": 3.0, "alcance": 0.0, "arco": 0.0, "distancia_bot": 46.0},
	&"diapason": {"clase": &"phreaker", "script": "res://src/jugador/ataque_diapason.gd", "modo": &"proyectil",
		"dano": 20.0, "cadencia": 1.5, "alcance": 0.0, "arco": 0.0},
	# V2.2: armas iniciales de los personajes nuevos (números propios en DatosPersonajes). Mortero y baliza son "proyectil":
	# multihilo = más obuses/balizas; perforar = +15 % de radio de explosión (mortero) o atraviesan (baliza); rebote = la
	# explosión salta a 1/2/3 enemigos cercanos (mortero) o rebota (baliza). Bujía es "cuerpo"; revólver, "proyectil".
	&"mortero": {"clase": &"artillera", "script": "res://src/jugador/ataque_mortero.gd", "modo": &"proyectil",
		"dano": 40.0, "cadencia": 0.9, "alcance": 0.0, "arco": 0.0, "distancia_bot": 110.0},
	&"bujia": {"clase": &"ping", "script": "res://src/jugador/ataque_bujia.gd", "modo": &"cuerpo",
		"dano": 10.0, "cadencia": 4.5, "alcance": 28.0, "arco": 90.0},
	&"baliza": {"clase": &"geometra", "script": "res://src/jugador/ataque_baliza.gd", "modo": &"proyectil",
		"dano": 13.0, "cadencia": 2.2, "alcance": 0.0, "arco": 0.0, "distancia_bot": 90.0},
	&"revolver": {"clase": &"overflow", "script": "res://src/jugador/ataque_revolver.gd", "modo": &"proyectil",
		"dano": 15.0, "cadencia": 2.6, "alcance": 0.0, "arco": 0.0},
}

const HABILIDADES: Dictionary[StringName, Dictionary] = {
	&"embestida": {"clase": &"rompehielos", "script": "res://src/jugador/habilidad_embestida.gd", "enfriamiento": 6.0, "alcance_bot": 120.0},
	&"muro_hielo": {"clase": &"rompehielos", "script": "res://src/jugador/habilidad_muro_hielo.gd", "enfriamiento": 10.0, "alcance_bot": 90.0},
	&"grito_guerra": {"clase": &"rompehielos", "script": "res://src/jugador/habilidad_grito_guerra.gd", "enfriamiento": 12.0, "alcance_bot": 60.0},
	&"fork": {"clase": &"script_kiddie", "script": "res://src/jugador/habilidad_fork.gd", "enfriamiento": 8.0, "alcance_bot": 135.0},
	&"torreta_desplegable": {"clase": &"script_kiddie", "script": "res://src/jugador/habilidad_torreta.gd", "enfriamiento": 12.0, "alcance_bot": 135.0},
	&"ssh": {"clase": &"script_kiddie", "script": "res://src/jugador/habilidad_ssh.gd", "enfriamiento": 7.0, "alcance_bot": 60.0},
	&"camuflaje": {"clase": &"rootkit", "script": "res://src/jugador/habilidad_camuflaje.gd", "enfriamiento": 9.0, "alcance_bot": 35.0},
	&"senuelo": {"clase": &"rootkit", "script": "res://src/jugador/habilidad_senuelo.gd", "enfriamiento": 10.0, "alcance_bot": 60.0},
	&"cadena_minas": {"clase": &"rootkit", "script": "res://src/jugador/habilidad_cadena_minas.gd", "enfriamiento": 8.0, "alcance_bot": 50.0},
	# V2-4
	&"cron": {"clase": &"daemonista", "script": "res://src/jugador/habilidad_cron.gd", "enfriamiento": 10.0, "alcance_bot": 160.0, "alcance_estricto": true},
	&"sudo_kill": {"clase": &"daemonista", "script": "res://src/jugador/habilidad_sudo_kill.gd", "enfriamiento": 14.0, "alcance_bot": 140.0, "alcance_estricto": true},
	&"tono_2600": {"clase": &"phreaker", "script": "res://src/jugador/habilidad_tono_2600.gd", "enfriamiento": 9.0, "alcance_bot": 70.0, "alcance_estricto": true},
	&"ruido_blanco": {"clase": &"phreaker", "script": "res://src/jugador/habilidad_ruido_blanco.gd", "enfriamiento": 12.0, "alcance_bot": 90.0, "alcance_estricto": true},
	# V2.2 ("vida_minima_bot": el bot no se la juega por debajo de esa fracción de vida).
	&"bombardeo": {"clase": &"artillera", "script": "res://src/jugador/habilidad_bombardeo.gd", "enfriamiento": 11.0, "alcance_bot": 140.0, "alcance_estricto": true},
	&"cero_ms": {"clase": &"ping", "script": "res://src/jugador/habilidad_cero_ms.gd", "enfriamiento": 12.0, "alcance_bot": 150.0},
	&"chmod": {"clase": &"geometra", "script": "res://src/jugador/habilidad_chmod.gd", "enfriamiento": 11.0, "alcance_bot": 120.0, "alcance_estricto": true},
	&"doble_o_nada": {"clase": &"overflow", "script": "res://src/jugador/habilidad_doble_o_nada.gd", "enfriamiento": 14.0, "alcance_bot": 140.0, "alcance_estricto": true, "vida_minima_bot": 0.5},
}

## B-029 (revisión 7B, punto 4): golpes efectivos por ataque contra un solo objetivo (dagas: 3 golpes; cuchillas:
## ida y vuelta; escopeta: todos los perdigones; guanteletes: cada cuarto golpe dobla). El láser usa su `dano` como daño
## por segundo y sube hasta LASER_DANO_MAXIMO: cuenta la media de la rampa. Cada arma queda a ± DPS_MARGEN del DPS
## efectivo medio de su clase (tests/test_armas.gd).
## Martillo: el golpe más la onda (MARTILLO_ONDA_FACTOR del daño) al mismo blanco (revisión 8Q, P3-10).
const GOLPES_POR_ATAQUE: Dictionary[StringName, float] = {
	&"guanteletes": (GUANTES_CUARTO - 1 + GUANTES_FACTOR) / GUANTES_CUARTO, &"escopeta": ESCOPETA_IMPACTOS,
	&"martillo": 1.0 + MARTILLO_ONDA_FACTOR,
	&"dagas": DatosClases.DAGAS_GOLPES * 1.0, &"cuchillas": 2.0,
	# V2-4: el diapasón golpea y su anillo vuelve a dar al mismo blanco.
	&"diapason": 1.0 + DatosPersonajes.DIAPASON_ANILLO_FACTOR,
}
const DPS_MARGEN: float = 0.25


## Daño por segundo efectivo (nominal, un objetivo, sin exploits) de un arma.
static func dps_efectivo(id: StringName) -> float:
	var arma: Dictionary = ARMAS[id]
	if id == &"laser":
		return (float(arma["dano"]) + LASER_DANO_MAXIMO) * 0.5
	var propio: float = float(arma["dano"]) * float(arma["cadencia"]) * float(GOLPES_POR_ATAQUE.get(id, 1.0))
	# V2-4: los procesos de la Daemonista son su pasiva (disparan con cualquier arma), pero con el enjambre hacen de sierra y
	# dejan de disparar: el DPS neto del enjambre descuenta el de los procesos (el de la consola es solo el suyo).
	if id == &"enjambre":
		propio -= DatosPersonajes.dps_procesos(false)
	return propio


## B-029 (revisión 7B, punto 2): daño de cada habilidad como múltiplo del daño del arma de base de su clase
## (`DatosClases.CLASES[clase]["dano"]`), reescalado a las vidas de enemigo de la fase 7B. Por golpe: fork y torreta
## por proyectil; camuflaje y cadena_minas por mina. grito_guerra no hace daño (armadura y aturdir).
const HABILIDAD_DANO: Dictionary[StringName, float] = {
	&"embestida": 4.0, &"muro_hielo": 5.0, &"grito_guerra": 0.0,
	&"fork": 3.0, &"torreta_desplegable": 1.5, &"ssh": 15.0,
	&"camuflaje": 8.0, &"senuelo": 9.0, &"cadena_minas": 5.0,
	# V2-4: cron por proceso kamikaze; sudo_kill la explosión; tono_2600 y ruido_blanco no dañan (aturden, devuelven balas,
	# Lag y desvío): no sale con ellas el desafío «solo habilidad».
	&"cron": 3.0, &"sudo_kill": 10.0, &"tono_2600": 0.0, &"ruido_blanco": 0.0,
	# V2.2: bombardeo por obús; chmod por tic de la zona; cero_ms y doble_o_nada no dañan.
	&"bombardeo": 1.0, &"chmod": 0.4, &"cero_ms": 0.0, &"doble_o_nada": 0.0,
}
## Golpes que puede dar cada uso (para comparar con el arma): proyectiles del fork, disparos de la torreta, minas.
const HABILIDAD_GOLPES: Dictionary[StringName, float] = {
	&"fork": DatosClases.FORK_CANTIDAD * 1.0, &"torreta_desplegable": TORRETA_DURACION / TORRETA_INTERVALO, &"cadena_minas": CADENA_MINAS * 1.0,
	&"cron": DatosPersonajes.CRON_PROCESOS * 1.0,
	&"bombardeo": DatosPersonajes.BOMBARDEO_OBUSES * 1.0, &"chmod": DatosPersonajes.CHMOD_DURACION / DatosPersonajes.CHMOD_TICK,
}


## Daño por golpe de una habilidad: múltiplo del arma de base de SU clase (revisión 8Q, P3-10: una habilidad
## prestada en cementerio_de_versiones pega lo mismo que en su dueño).
static func dano_habilidad(id: StringName) -> float:
	return dano_relativo(float(HABILIDAD_DANO.get(id, 0.0)), HABILIDADES[id]["clase"] if HABILIDADES.has(id) else &"")


## Revisión 8Q: daño de referencia de una clase = daño por golpe de su arma de base.
static func dano_referencia(clase: StringName) -> float:
	return float(ARMAS[base_arma(clase if POR_CLASE.has(clase) else DatosClases.ORDEN[0])]["dano"])


## Revisión 8Q: ÚNICA función que convierte en daño los múltiplos de datos (estados, exploits, sinergias, artefactos,
## invocaciones y habilidades). Sin clase usa la de la partida en curso.
static func dano_relativo(multiplo: float, clase: StringName = &"") -> float:
	if clase == &"":
		clase = clase_en_curso()
	return multiplo * dano_referencia(clase)


## Clase de la partida en curso sin depender del autoload en tiempo de compilación (los scripts de `-s`, como
## tools/verificar_informe.gd, no tienen autoloads): la primera clase si no hay partida.
static func clase_en_curso() -> StringName:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	var juego: Node = arbol.root.get_node_or_null(^"Juego") if arbol != null and arbol.root != null else null
	var partida: Variant = juego.get(&"partida") if juego != null else null
	var clase: StringName = StringName((partida as Dictionary).get("clase", "")) if partida is Dictionary else &""
	return clase if DatosClases.CLASES.has(clase) else DatosClases.ORDEN[0]


## La habilidad hace daño (el desafío «solo habilidad» solo sale con estas).
static func hace_dano(id: StringName) -> bool:
	return float(HABILIDAD_DANO.get(id, 0.0)) > 0.0


const POR_CLASE: Dictionary[StringName, Dictionary] = {
	&"rompehielos": {"armas": [&"hacha", &"martillo", &"guanteletes"], "habilidades": [&"embestida", &"muro_hielo", &"grito_guerra"]},
	&"script_kiddie": {"armas": [&"pistola", &"escopeta", &"laser"], "habilidades": [&"fork", &"torreta_desplegable", &"ssh"]},
	&"rootkit": {"armas": [&"dagas", &"cuchillas", &"latigo"], "habilidades": [&"camuflaje", &"senuelo", &"cadena_minas"]},
	# V2-4: dos armas y dos habilidades por clase nueva.
	&"daemonista": {"armas": [&"consola", &"enjambre"], "habilidades": [&"cron", &"sudo_kill"]},
	&"phreaker": {"armas": [&"modem", &"diapason"], "habilidades": [&"tono_2600", &"ruido_blanco"]},
	# V2.2: un arma inicial y una habilidad activa propias por personaje nuevo.
	&"artillera": {"armas": [&"mortero"], "habilidades": [&"bombardeo"]},
	&"ping": {"armas": [&"bujia"], "habilidades": [&"cero_ms"]},
	&"geometra": {"armas": [&"baliza"], "habilidades": [&"chmod"]},
	&"overflow": {"armas": [&"revolver"], "habilidades": [&"doble_o_nada"]},
}

## Precio en datos de cada variante en el altar de Abuela COBOL (las de base no se compran).
const PRECIOS: Dictionary[StringName, int] = {
	&"martillo": 60, &"guanteletes": 90, &"escopeta": 60, &"laser": 90, &"cuchillas": 60, &"latigo": 90,
	&"muro_hielo": 70, &"grito_guerra": 100, &"torreta_desplegable": 70, &"ssh": 100, &"senuelo": 70, &"cadena_minas": 100,
	&"enjambre": 80, &"diapason": 80, &"sudo_kill": 90, &"ruido_blanco": 90,
}

# --- Números de cada arma ---
const MARTILLO_ONDA_RADIO: float = 46.0
const MARTILLO_ONDA_FACTOR: float = 0.5
const MARTILLO_ATURDIDO: float = 0.4
const GUANTES_CUARTO: int = 4
const GUANTES_FACTOR: float = 2.0
const GUANTES_EMPUJE: float = 2.5
const ESCOPETA_PERDIGONES: int = 6
## Revisión 8Q (P2-6): abanico más cerrado y algo más de alcance; se usa de cerca ("distancia_bot" del arma) y a esa
## distancia impactan ESCOPETA_IMPACTOS perdigones en un blanco (lo mide tests/test_revision_8q.gd).
const ESCOPETA_ABANICO: float = 24.0
const ESCOPETA_VELOCIDAD: float = 380.0
const ESCOPETA_DURACION: float = 0.4
const ESCOPETA_IMPACTOS: float = 4.0
const LASER_DANO_MAXIMO: float = 74.0
const LASER_RAMPA: float = 1.5
const LASER_ALCANCE: float = 150.0
const LASER_ANCHO: float = 6.0
const LASER_SEPARACION: float = 0.17
const LASER_REBOTE_FACTOR: float = 0.5
const LASER_REBOTE_RADIO: float = 100.0
const LASER_VISIBLE: float = 0.08
const CUCHILLA_DISTANCIA: float = 110.0
const CUCHILLA_VELOCIDAD: float = 300.0
const CUCHILLA_RADIO: float = 8.0
const CUCHILLA_ABANICO: float = 0.25
const LATIGO_CORRUPTO: float = 4.0

# --- Números de cada habilidad ---
const MURO_LARGO: float = 48.0
const MURO_DISTANCIA: float = 24.0
const MURO_DURACION: float = 3.0
const MURO_GROSOR: float = 6.0
const MURO_RADIO_LAG: float = 60.0
const GRITO_ARMADURA: float = 0.30
const GRITO_DURACION: float = 4.0
const GRITO_RADIO: float = 70.0
const TORRETA_DURACION: float = 8.0
const TORRETA_INTERVALO: float = 1.0 / 3.0
const TORRETA_RADIO: float = 160.0
const SSH_DISTANCIA: float = 110.0
const SSH_BOMBA_RADIO: float = 40.0
const SSH_BOMBA_RETARDO: float = 0.8
const SENUELO_DURACION: float = 2.5
const SENUELO_RADIO: float = 40.0
const SENUELO_ATRAER: float = 160.0
const SENUELO_DISTANCIA: float = 20.0
const CADENA_MINAS: int = 3
const CADENA_SEPARACION: float = 22.0
const CADENA_ALCANCE: float = 40.0

const GRUPO_SENUELOS: StringName = &"senuelos"


static func base_arma(clase: StringName) -> StringName:
	return POR_CLASE[clase]["armas"][0]


static func base_habilidad(clase: StringName) -> StringName:
	return POR_CLASE[clase]["habilidades"][0]


static func arma_valida(clase: StringName, id: StringName) -> StringName:
	return id if ARMAS.has(id) and ARMAS[id]["clase"] == clase else base_arma(clase)


static func habilidad_valida(clase: StringName, id: StringName) -> StringName:
	return id if HABILIDADES.has(id) and HABILIDADES[id]["clase"] == clase else base_habilidad(clase)


static func a_distancia(arma: StringName) -> bool:
	return ARMAS.has(arma) and ARMAS[arma]["modo"] != &"cuerpo"


## V2.2: arma que se puede llevar en plena partida: cualquiera encontrada (de cualquier clase o de botín,
## DatosArmasBotin); si no existe, la de base de la clase. El portal sigue usando `arma_valida` (solo las de la clase).
static func arma_usable(clase: StringName, id: StringName) -> StringName:
	return id if ARMAS.has(id) or DatosArmasBotin.ARMAS.has(id) else base_arma(clase)


## Datos de combate efectivos: los de la clase con los del arma y la habilidad encima.
static func combinar(clase: StringName, arma: StringName, habilidad: StringName) -> Dictionary:
	var datos: Dictionary = DatosClases.CLASES[clase].duplicate()
	var fila: Dictionary = DatosArmasBotin.fila(arma_usable(clase, arma))
	var poder: Dictionary = HABILIDADES[habilidad_valida(clase, habilidad)]
	for clave: String in ["dano", "cadencia", "alcance", "arco"]:
		datos[clave] = fila[clave]
	# Distancia a la que el bot usa el arma (la escopeta, de cerca); las demás, la de tiro de la clase.
	datos["distancia_bot"] = float(fila.get("distancia_bot", DatosPrototipo.BOT_DISTANCIA_TIRO))
	datos["arma"] = arma_usable(clase, arma)
	datos["habilidad_id"] = habilidad_valida(clase, habilidad)
	datos["ataque_script"] = fila["script"]
	datos["habilidad_script"] = poder["script"]
	datos["modo"] = fila["modo"]
	datos["a_distancia"] = fila["modo"] != &"cuerpo"
	datos["enfriamiento"] = poder["enfriamiento"]
	datos["alcance_habilidad"] = poder["alcance_bot"]
	datos["alcance_estricto"] = bool(poder.get("alcance_estricto", false))
	datos["vida_minima_bot"] = float(poder.get("vida_minima_bot", 0.0))
	datos["habilidad"] = "HAB_" + String(datos["habilidad_id"]).to_upper()
	return datos


## Variantes desbloqueadas (persistidas en la historia: "armas" y "habilidades"; las de base siempre).
static func desbloqueada(historia: Dictionary, id: StringName) -> bool:
	# V2.1: en el modo prueba (código secreto) todas las armas y habilidades están abiertas.
	if (ARMAS.has(id) or HABILIDADES.has(id)) and DatosCodigos.visible():
		return true
	if ARMAS.has(id):
		return id == base_arma(ARMAS[id]["clase"]) or String(id) in historia.get("armas", [])
	if HABILIDADES.has(id):
		return id == base_habilidad(HABILIDADES[id]["clase"]) or String(id) in historia.get("habilidades", [])
	return false


static func desbloquear(historia: Dictionary, id: StringName) -> bool:
	if desbloqueada(historia, id):
		return false
	var lista: Array = historia.get_or_add("armas" if ARMAS.has(id) else "habilidades", [])
	lista.append(String(id))
	return true


static func disponibles(historia: Dictionary, clase: StringName, tipo: String) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in POR_CLASE[clase][tipo]:
		if desbloqueada(historia, id):
			lista.append(id)
	return lista


static func todas_armas() -> Array[StringName]:
	var lista: Array[StringName] = []
	lista.assign(ARMAS.keys())
	return lista


static func todas_habilidades() -> Array[StringName]:
	var lista: Array[StringName] = []
	lista.assign(HABILIDADES.keys())
	return lista
