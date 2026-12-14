class_name DatosJefes
extends RefCounted

## Números de los tres jefes (GDD §10). La lógica vive en src/enemigos/jefes/.

const GUIONES: Dictionary[StringName, String] = {
	&"cerbero": "res://src/enemigos/jefes/cerbero.gd",
	&"archivista": "res://src/enemigos/jefes/archivista.gd",
	&"arconte": "res://src/enemigos/jefes/arconte.gd",
}
const UMBRALES: Array[float] = [0.66, 0.33]
const PRESENTACION: float = 3.0
## La presentación ignora la entrada este tiempo para no saltarla sin querer al entrar con E.
const PRESENTACION_BLOQUEO: float = 0.3
## En esta última fracción del aviso la puntería queda fija: así el esquive se premia.
const APUNTE_CONGELADO: float = 0.35
## Tras una embestida el jefe vuelve a este punto (fracción de la arena desde su centro).
const PUESTO_BASE: Vector2 = Vector2.ZERO
## Al morir el jefe, sus invocados reciben un golpe de este múltiplo de su vida máxima (desaparecen).
const DESVANECER_DANO: float = 10.0
const TRANSICION: float = 1.1
const ONDA_RADIO: float = 150.0
const ONDA_EMPUJE: float = 260.0
const RADIO: float = 12.0
const DISTANCIA_PUESTO: float = 6.0
const VIDA_BALA: float = 3.2
## Daño de los invocados (× el del tipo): con Sobrecarga (×1,25) sigue bajo el tope del 25 % de la clase más frágil.
const ESCALA_INVOCADOS: float = 0.8
## Fase 8R (pelea interminable con la Archivista): invocados de un jefe que no hacen de escudo.
## Tope de invocados que un jefe crea en toda la pelea (con eso los patrones de invocar se saltan).
const INVOCACIONES_PELEA: int = 10
## Vida de cada invocado de jefe en golpes del arma de base de la clase (mueren de 1–2 golpes; sin crías).
const INVOCADO_GOLPES: float = 2.0
## Bot: un invocado de jefe cuenta como si estuviera este múltiplo de px más lejos al elegir blanco (prioriza al jefe).
const BOT_INVOCADO_LEJOS: float = 90.0
## Fase 8R: ninguna pelea de jefe del bot puede pasar de este tiempo simulado (lo exigen el simulador y la QA).
const PELEA_MAXIMA: float = 300.0
## Archivista fase 3: cada tanto la sala se archiva de nuevo (zonas seguras nuevas), a la vez que el resto de patrones.
const ARCHIVO_CADA: float = 4.0
## Lluvia: margen lateral y altura de aparición respecto a la arena.
const LLUVIA_MARGEN: float = 8.0
const LLUVIA_ALTURA: float = 2.0
## Barra de vida del jefe en el HUD (ancho en px y marcas de umbral).
const BARRA_ANCHO: float = 520.0
const BARRA_MARCA: Vector2 = Vector2(2, 18)
## Dibujo de las amenazas (PatronJefe): opacidad de la telegrafía y otros ajustes.
const DIBUJO_ALFA_AVISO: float = 0.35
const DIBUJO_ALFA_AVISO_RANGO: float = 0.5
const DIBUJO_ALFA_ZONA: float = 0.5
const DIBUJO_ALFA_ZONA_AVISO: float = 0.08
const DIBUJO_ALFA_ZONA_RANGO: float = 0.2
const DIBUJO_ALFA_SEGURA: float = 0.18
const DIBUJO_ALFA_LASER: float = 0.25
const DIBUJO_ALFA_LASER_AVISO: float = 0.12
const DIBUJO_ALFA_EXPLOSION: float = 0.45
const DIBUJO_ALFA_EXPLOSION_AVISO: float = 0.12
const DIBUJO_RAYO_RADIO: float = 40.0
const DIBUJO_PUNTO_HUECO: float = 3.0
## Pedestales de la Archivista: fracción de la arena desde el centro.
const PEDESTALES: Vector2 = Vector2(0.3, 0.28)
const ARENA_DEFECTO: Vector2 = Vector2(608, 384)
const DATOS: Array[int] = [25, 40, 60]
const QUEMAR_VIDA: float = 0.2
const DECISIONES: Array[StringName] = [&"bit", &"boveda", &"trono"]
const OPCIONES: Dictionary[StringName, Array] = {
	&"bit": [&"liberar", &"absorber"],
	&"boveda": [&"copiar", &"quemar"],
	&"trono": [&"abrir", &"tomar"],
}
## Ritmo de la fase 3 (ventanas más cortas y movimiento más rápido).
const RITMO_F3: Dictionary[StringName, float] = {&"cerbero": 0.75, &"archivista": 0.85, &"arconte": 0.85}
## Fase 8R: ritmo de base de cada jefe en todas sus fases (factor de la pausa entre patrones; < 1 = más presión).
const RITMO: Dictionary[StringName, float] = {&"cerbero": 0.7, &"archivista": 0.7, &"arconte": 0.7}
## Red contra peleas eternas (V2): una «build» de puro control (aturdir + Lag) deja al jefe casi siempre parado y, con poco
## daño, la pelea no acaba nunca. Pasados DESGASTE_DESDE s de pelea el jefe se degrada: recibe +DESGASTE_POR_SEGUNDO de
## daño por cada segundo de más. Una pelea normal (menos de DESGASTE_DESDE s) no lo nota.
const DESGASTE_DESDE: float = 150.0
const DESGASTE_POR_SEGUNDO: float = 0.25
## V2.5 — tope de ritmo («blindaje»): fracción de la vida máxima por segundo que un jefe recibe entera en cada fase; lo que
## pase entra a TOPE_EXCESO. Comprime la brecha de daño entre builds: una build normal no llega al tope y no lo nota; una
## fuerte no tumba al jefe en pocos segundos. TOPE_RESERVA: segundos de cupo acumulable (una ráfaga corta entra entera).
## TOPE_AVISO: segundos que la barra muestra «blindaje» tras un golpe recortado. Crece con el desgaste.
const TOPE_RITMO: Dictionary[StringName, Array] = {&"cerbero": [0.009, 0.009, 0.009], &"archivista": [0.013, 0.013, 0.013],
	&"arconte": [0.008, 0.008, 0.008]}
const TOPE_RESERVA: float = 2.0
const TOPE_EXCESO: float = 0.1
const TOPE_AVISO: float = 0.6
## Tinte de la barra del jefe mientras el blindaje recorta golpes.
const BLINDAJE_TINTE: Color = Color(0.62, 0.72, 1.0)
const BLINDAJE_ALFA_NUMERO: float = 0.55
## Presión: durante PRESION_DURACION s tras un golpe recortado, la pausa entre patrones × PRESION_RITMO y su daño ×
## PRESION_DANO.
const PRESION_DURACION: float = 3.0
## Salta si el exceso sobre el tope acumulado pasa de PRESION_UMBRAL s de tope; se vacía a PRESION_TOLERANCIA × el tope
## por segundo (presión sostenida = más del doble del tope).
const PRESION_UMBRAL: float = 2.0
const PRESION_TOLERANCIA: float = 1.0
const PRESION_RITMO: float = 0.5
const PRESION_DANO: float = 1.6

## --- V2.5: movimiento propio por fase (Jefe._mover) ---
## Antes los tres jefes eran torretas: solo volvían a su puesto (el centro o donde acababa una embestida). Ahora cada fase
## tiene su estilo:
##  · puesto: vuelve a su puesto a «velocidad».
##  · acecho: se queda a «distancia» px del jugador y se desplaza de lado; cambia de sentido cada «cambio» s, al chocar o
##    al llegar al borde.
##  · orbita: rodea el centro de la arena a «radio» × la mitad de su lado menor (en la arena que encoge ARCONTE, también).
##  · persigue: acorta hasta «distancia» px del jugador.
##  · reubica: quieto mientras ataca; al empezar cada ventana elige otro punto (entre la mitad de «salto» y «salto» px; la
##    Archivista, junto a otro pedestal), lo marca «aviso» s (línea, círculo y «sonido») y va a «velocidad_reubica».
##  Con «reubica_tras» cualquier estilo se reubica así, pero solo tras esos patrones (CERBERO F2: tras el muro de fuego o,
##  si perdió esa cabeza, tras la puerta vacía que lo sustituye).
##  ARCONTE F2 rodea el centro cambiando de sentido (con acecho la build FUERTE perdía 4 de 12 peleas contra la copia y la
##  deriva: docs/tareas/v2-5/jefes.md) y en la F3 te acecha dentro de la arena que encoge.
const MOVIMIENTO: Dictionary[StringName, Array] = {
	&"cerbero": [
		{"estilo": &"acecho", "velocidad": 40.0, "distancia": 120.0, "cambio": 2.5},
		{"estilo": &"persigue", "velocidad": 70.0, "distancia": 80.0, "reubica_tras": [&"muro_fuego", &"marca_perro"],
			"velocidad_reubica": 230.0, "salto": 200.0, "aviso": 0.45},
		{"estilo": &"orbita", "velocidad": 75.0, "radio": 0.6, "cambio": 5.0},
	],
	&"archivista": [
		{"estilo": &"reubica", "velocidad_reubica": 210.0, "salto": 220.0, "aviso": 0.4, "sonido": &"teletransporte"},
		{"estilo": &"acecho", "velocidad": 55.0, "distancia": 200.0, "cambio": 3.0},
		{"estilo": &"reubica", "velocidad_reubica": 280.0, "salto": 170.0, "aviso": 0.3, "sonido": &"teletransporte"},
	],
	&"arconte": [
		{"estilo": &"orbita", "velocidad": 35.0, "radio": 0.3},
		{"estilo": &"orbita", "velocidad": 50.0, "radio": 0.45, "cambio": 4.0},
		{"estilo": &"acecho", "velocidad": 45.0, "distancia": 140.0, "cambio": 2.5},
	],
}
## Jefe sin datos de movimiento (no debería haber): vuelve a su puesto como antes.
const MOVIMIENTO_DEFECTO: Dictionary = {"estilo": &"puesto", "velocidad": 65.0}
## Margen (px) entre el cuerpo del jefe y el borde de la arena al moverse.
const MOV_MARGEN: float = 4.0
## Acecho: px de diferencia con la distancia buscada a los que ya se acerca o aleja a toda velocidad.
const MOV_SUAVIZADO: float = 40.0
## Persigue: ya a su distancia, te rodea a esta fracción de su velocidad.
const MOV_RODEO: float = 0.6
## Órbita: el jefe apunta al punto de la órbita que alcanzaría en este tiempo (s).
const MOV_ADELANTO: float = 0.5
## Patrones que salen del cuerpo del jefe (su forma depende de dónde está): en su aviso el jefe va a MOV_FRENO_AVISO de
## su velocidad y al ejecutarse se para. Los que embisten o se desplazan solos (EMISORES_CARGA) lo paran ya en el aviso:
## su línea de aviso sale de él. El resto (muros, rejillas, celdas, lluvia...) no lo frena.
const EMISORES_CUERPO: Array[StringName] = [&"abanico", &"apuntado", &"radial", &"espiral", &"rayo", &"ondas", &"pulso",
	&"carga", &"rebote", &"estela", &"desliz", &"saltos"]
const EMISORES_CARGA: Array[StringName] = [&"carga", &"rebote", &"estela", &"desliz", &"saltos"]
const MOV_FRENO_AVISO: float = 0.35
## El bot se aparta de lado durante el aviso de estos (embisten con el cuerpo).
const EMISORES_EMBISTEN: Array[StringName] = [&"carga", &"rebote", &"estela"]
## Una reubicación que tarda más que esto × lo que debería (un pedestal en medio) se da por acabada donde esté.
const REUBICA_HOLGURA: float = 2.0
## Puntos al azar que prueba una reubicación o un salto antes de quedarse con el último.
const REUBICA_INTENTOS: int = 12
## Sonido de una reubicación sin sonido propio.
const SONIDO_REUBICA: StringName = &"dash"
## Rebote: tramos más cortos que esto (px) no cuentan (el jefe ya estaba en la pared).
const REBOTE_MINIMO: float = 0.5
## Un golpe deja al jefe, como mucho, esto por debajo del umbral de su fase (Salud.suelo): ninguna ráfaga se salta una fase.
const SUELO_MARGEN: float = 0.5
## Sonido del aviso de cada forma de patrón (si el patrón no trae «sonido» ni estado). Todos son sonidos que ya existen.
const SONIDO_AVISO: Dictionary[StringName, StringName] = {
	&"carga": &"habilidad_embestida", &"rebote": &"habilidad_embestida", &"estela": &"fuego", &"desliz": &"dash",
	&"saltos": &"teletransporte", &"muro": &"fuego", &"rejilla": &"laser_carga", &"rayo": &"laser_carga",
	&"invocar": &"invocar", &"ondas": &"onda_choque", &"celdas": &"glitch", &"archivo": &"glitch", &"fila": &"pagina",
	&"marca": &"enemigo_aviso", &"explosion": &"cron", &"cron": &"cron",
}
const DIBUJO_ALFA_REUBICA: float = 0.55
const DIBUJO_DESLIZ_LARGO: float = 26.0

## ARCONTE fase 3: arena que se encoge, 20 s de supervivencia y golpe final.
const SUPERVIVENCIA: float = 20.0
const ARENA_MINIMA: Vector2 = Vector2(256, 176)
const EXPUESTO_DANO: float = 3.0
const BORDE_DANO: float = 10.0
const BORDE_EMPUJE: float = 180.0

## Bot: margen al buscar refugio y horizonte para esquivar patrones.
const BOT_TOLERANCIA: float = 6.0
const BOT_HORIZONTE: float = 0.3
## Cerca del jefe el hueco de una onda es estrecho: el bot se aleja al menos esto.
const BOT_DISTANCIA_ONDA: float = 80.0
## V2.5: el bot se aparta de lado durante el aviso de un abanico apuntado a él solo si su arco (rad) es como mucho este.
const BOT_ARCO_APARTARSE: float = 0.8

## Cada fase: lista de patrones que se repite en orden.
## V2.2 (variedad de ataques): CERBERO turna sus tres cabezas desde la fase 1 (vigía, colmillo, fuego); la ARCHIVISTA
## congela páginas, tira estanterías y lanza ventiscas de fichas; ARCONTE copia tu arma, corrompe casillas y borra suelo.
const CICLOS: Dictionary[StringName, Array] = {
	&"cerbero": [
		[&"conos", &"embestida", &"aliento"],
		[&"conos_dos", &"muro_fuego", &"carrera_ignea", &"embestida"],
		[&"espiral", &"embestida_rebote", &"muro_fuego", &"embestida_doble", &"conos_dos"],
	],
	&"archivista": [
		[&"expedientes", &"invocar_gusanos", &"paginas"],
		[&"rejilla", &"fichas_en_vuelo", &"apuntado", &"estanterias"],
		[&"lluvia", &"reindexar", &"expedientes", &"ventisca", &"apuntado"],
	],
	&"arconte": [
		[&"radial", &"rayo"],
		[&"copia", &"deriva", &"radial", &"invocar_guardia", &"copia_arma"],
		[&"ondas", &"borrado_en_marcha", &"borrar", &"ondas", &"radial"],
	],
}

## --- V2.2: identidad y reacciones de cada jefe ---
## CERBERO: cabeza de cada patrón. Una cabeza ignorada (en su último turno le hiciste menos de CABEZA_IGNORADA × el daño
## medio por turno) se enfada y su siguiente turno usa su patrón de furia. Al pasar a la fase 2 pierde la cabeza a la que
## más daño hiciste: su puerta queda vacía y en sus turnos «llama perros-proceso» (marca que invoca escáneres).
const CABEZAS: Dictionary[StringName, StringName] = {
	&"conos": &"vigia", &"conos_dos": &"vigia", &"espiral": &"vigia", &"conos_furia": &"vigia",
	&"embestida": &"colmillo", &"embestida_doble": &"colmillo", &"mordiscos": &"colmillo",
	&"muro_fuego": &"fuego", &"aliento": &"fuego", &"aliento_furia": &"fuego",
}
const FURIA_CABEZA: Dictionary[StringName, StringName] = {&"vigia": &"conos_furia", &"colmillo": &"mordiscos", &"fuego": &"aliento_furia"}
const CABEZA_IGNORADA: float = 0.25
## Turnos vistos antes de juzgar si una cabeza está ignorada.
const CABEZA_TURNOS_MIN: int = 3
const PUERTA_VACIA: StringName = &"marca_perro"

## Ataques condicionados por cómo juegas (ConductaJugador): `condicion` quieto / cerca / lejos (segundos seguidos),
## dash (dashes en la ventana) o vida (fracción de vida del jefe por debajo); `fase` mínima y `enfriamiento` en segundos.
const CONDICIONADOS: Dictionary[StringName, Array] = {
	&"cerbero": [
		{"patron": &"marca_perros", "condicion": &"quieto", "umbral": 2.5, "fase": 1, "enfriamiento": 20.0},
		# V2.5: desde la F2, quedarse 3 s quieto pegando se paga con una carrera ígnea (dos embestidas hacia ti y charcos).
		{"patron": &"carrera_ignea", "condicion": &"quieto", "umbral": 3.0, "fase": 2, "enfriamiento": 12.0},
		{"patron": &"mordiscos", "condicion": &"dash", "umbral": 4.0, "fase": 2, "enfriamiento": 14.0},
		{"patron": &"aliento_furia", "condicion": &"vida", "umbral": 0.15, "fase": 3, "enfriamiento": 18.0},
	],
	&"archivista": [
		{"patron": &"indice", "condicion": &"cerca", "umbral": 2.5, "fase": 1, "enfriamiento": 14.0},
		{"patron": &"estanterias", "condicion": &"lejos", "umbral": 4.0, "fase": 1, "enfriamiento": 14.0},
		{"patron": &"ventisca", "condicion": &"quieto", "umbral": 2.5, "fase": 2, "enfriamiento": 18.0},
	],
	&"arconte": [
		{"patron": &"corromper", "condicion": &"quieto", "umbral": 2.5, "fase": 1, "enfriamiento": 18.0},
		{"patron": &"copia_arma", "condicion": &"lejos", "umbral": 4.0, "fase": 1, "enfriamiento": 14.0},
		{"patron": &"borrar", "condicion": &"dash", "umbral": 4.0, "fase": 2, "enfriamiento": 14.0},
		{"patron": &"corromper", "condicion": &"vida", "umbral": 0.5, "fase": 2, "enfriamiento": 20.0},
	],
}
## Conducta: distancia «cerca»/«lejos» al jefe, velocidad por debajo de la cual se cuenta como quieto y ventana de dashes.
const CONDUCTA_CERCA: float = 90.0
const CONDUCTA_LEJOS: float = 230.0
const CONDUCTA_QUIETO: float = 12.0
const CONDUCTA_VENTANA: float = 6.0
## Con Sobrecarga o el contrato «furia», los condicionados vuelven antes y la fase 3 suma un patrón.
const DIFICIL_ENFRIAMIENTO: float = 0.75
const DIFICIL_EXTRA: Dictionary[StringName, StringName] = {&"cerbero": &"mordiscos", &"archivista": &"ventisca", &"arconte": &"borrar"}
## Infinito: cada vuelta a los tres jefes, cada jefe repetido suma a todas sus fases el siguiente patrón de esta lista.
const INFINITO: Dictionary[StringName, Array] = {
	&"cerbero": [&"mordiscos", &"aliento_furia", &"marca_perros"],
	&"archivista": [&"paginas", &"ventisca", &"indice"],
	&"arconte": [&"corromper", &"borrar", &"copia_arma"],
}
## ARCONTE reacciona a tus decisiones: patrón que suma (a la fase indicada) y línea que dice la primera vez que lo usa.
## Absorber a BIT le devuelve el código de CERBERO (el firewall que lo encerraba); quemar la Bóveda le deja cenizas que queman.
## Con BIT liberado y la serie del Diario completa (o FRAGMENTOS_DUDA fragmentos) duda: sus ondas dejan más hueco.
const ECOS: Array[Dictionary] = [
	{"decision": "bit", "opcion": "absorber", "patron": &"eco_cerbero", "fase": 2, "linea": "JEFE3_ECO_BIT"},
	{"decision": "boveda", "opcion": "quemar", "patron": &"cenizas", "fase": 1, "linea": "JEFE3_ECO_BOVEDA"},
]
const DUDA_PATRON: StringName = &"duda"
const DUDA_SUSTITUYE: StringName = &"radial"
const DUDA_LINEA: String = "JEFE3_DUDA"
const FRAGMENTOS_DUDA: int = 12
## ARCONTE fase 2: copia tu arma actual (por arma base; si no está, la de abajo).
const COPIA_ARMA_DEFECTO: StringName = &"pistola"
## Armas sin copia propia (las que lleguen después): la copia de su modo de ataque (DatosArmas.ARMAS[arma]["modo"]).
const COPIA_POR_MODO: Dictionary[StringName, StringName] = {&"cuerpo": &"hacha", &"proyectil": &"pistola", &"rayo": &"laser", &"cuchilla": &"cuchillas"}
## Clases sin copia de habilidad propia: la de esta clase.
const COPIA_CLASE_DEFECTO: StringName = &"script_kiddie"
const COPIA_ARMA_LINEA: String = "JEFE3_COPIA_ARMA"

## "emisor" elige el constructor de Emisor. aviso: telegrafía del jefe; ventana: hueco para pegar.
const PATRONES: Dictionary[StringName, Dictionary] = {
	&"conos": {"emisor": &"abanico", "aviso": 0.75, "ventana": 1.1, "dano": 14.0,
		"rafagas": 3, "cada": 0.3, "direcciones": [0.0, 2.0944, -2.0944], "balas": 5, "arco": 0.42, "velocidad": 130.0},
	&"conos_dos": {"emisor": &"abanico", "aviso": 0.7, "ventana": 1.0, "dano": 14.0,
		"rafagas": 3, "cada": 0.3, "direcciones": [0.35, -0.35], "balas": 5, "arco": 0.42, "velocidad": 140.0},
	&"embestida": {"emisor": &"carga", "aviso": 0.8, "ventana": 1.3, "dano": 16.0,
		"cargas": 1, "distancia": 230.0, "velocidad": 340.0},
	&"embestida_doble": {"emisor": &"carga", "aviso": 0.8, "ventana": 1.2, "dano": 16.0,
		"cargas": 2, "distancia": 200.0, "velocidad": 360.0, "pausa": 0.45},
	&"muro_fuego": {"emisor": &"muro", "aviso": 1.0, "ventana": 0.6, "dano": 15.0,
		"velocidad": 125.0, "hueco": 72.0, "ancho": 6.0},
	&"espiral": {"emisor": &"espiral", "aviso": 0.7, "ventana": 1.0, "dano": 14.0,
		"brazos": 3, "emisiones": 16, "cada": 0.14, "paso": 0.3, "velocidad": 110.0},
	&"expedientes": {"emisor": &"radial", "aviso": 0.7, "ventana": 1.2, "dano": 15.0,
		"rafagas": 1, "cada": 0.0, "balas": 6, "hueco": 0, "velocidad": 95.0, "rebotes": 2, "vida": 4.5},
	&"invocar_gusanos": {"emisor": &"invocar", "aviso": 0.6, "ventana": 0.8, "dano": 0.0,
		"id": &"gusano", "cantidad": 2, "maximo": 4},
	&"rejilla": {"emisor": &"rejilla", "aviso": 0.5, "ventana": 0.9, "dano": 16.0,
		"columnas": 4, "filas": 3, "laser_aviso": 1.0, "laser_duracion": 0.5, "ancho": 4.0, "repeticiones": 2},
	&"apuntado": {"emisor": &"apuntado", "aviso": 0.55, "ventana": 1.0, "dano": 15.0,
		"rafagas": 3, "cada": 0.35, "balas": 3, "arco": 0.3, "velocidad": 165.0},
	&"archivo": {"emisor": &"archivo", "aviso": 0.3, "ventana": 1.2, "dano": 16.0,
		"columnas": 4, "filas": 2, "zona_aviso": 2.0, "zona_duracion": 0.5},
	&"lluvia": {"emisor": &"lluvia", "aviso": 0.6, "ventana": 1.0, "dano": 15.0,
		"balas": 14, "cada": 0.18, "velocidad": 120.0, "separacion": 40.0},
	&"radial": {"emisor": &"radial", "aviso": 0.8, "ventana": 1.0, "dano": 16.0,
		"rafagas": 2, "cada": 0.45, "balas": 16, "hueco": 0, "velocidad": 115.0, "rebotes": 0, "vida": VIDA_BALA},
	## V2.2: el rayo del Núcleo sobrecarga (dos seguidos aturden un instante).
	&"rayo": {"emisor": &"rayo", "aviso": 0.9, "ventana": 1.0, "dano": 16.0, "estado": &"sobrecarga",
		"barrido": 1.6, "duracion": 1.6, "largo": 420.0, "ancho": 4.0},
	&"ondas": {"emisor": &"ondas", "aviso": 0.8, "ventana": 0.6, "dano": 16.0,
		"anillos": 4, "cada": 1.0, "velocidad": 110.0, "grosor": 3.0, "hueco": 0.9, "giro": 0.5, "alcance": 420.0},
	&"invocar_guardia": {"emisor": &"invocar", "aviso": 0.6, "ventana": 0.8, "dano": 0.0,
		"id": &"guardia_kernel", "cantidad": 1, "maximo": 2},
	## ARCONTE fase 2: copia la habilidad de la clase del jugador.
	&"copia": {"emisor": &"copia", "aviso": 0.8, "ventana": 1.2, "dano": 16.0},
	# --- V2.2: CERBERO (tres cabezas) ---
	## Cabeza de fuego: aliento en cono que quema (el dash apaga la quemadura).
	&"aliento": {"emisor": &"abanico", "aviso": 0.8, "ventana": 1.1, "dano": 8.0, "estado": &"quemado",
		"rafagas": 3, "cada": 0.3, "direcciones": [0.0], "balas": 5, "arco": 0.7, "velocidad": 115.0},
	&"aliento_furia": {"emisor": &"abanico", "aviso": 0.85, "ventana": 1.0, "dano": 9.0, "estado": &"quemado",
		"rafagas": 4, "cada": 0.28, "direcciones": [0.5, -0.5], "balas": 4, "arco": 0.5, "velocidad": 120.0},
	## Cabeza vigía enfadada: una ráfaga más.
	&"conos_furia": {"emisor": &"abanico", "aviso": 0.8, "ventana": 1.0, "dano": 14.0,
		"rafagas": 4, "cada": 0.3, "direcciones": [0.0, 2.0944, -2.0944], "balas": 5, "arco": 0.42, "velocidad": 130.0},
	## Cabeza colmillo enfadada (o si abusas del dash): cadena de mordiscos cortos que vuelven a apuntar.
	&"mordiscos": {"emisor": &"carga", "aviso": 0.8, "ventana": 1.1, "dano": 12.0,
		"cargas": 3, "distancia": 110.0, "velocidad": 330.0, "pausa": 0.4},
	## Puerta vacía o si te quedas quieto («IDENTIFICACIÓN»): zona marcada que, al cerrarse, llama perros-proceso.
	&"marca_perros": {"emisor": &"marca", "aviso": 0.6, "ventana": 1.0, "dano": 10.0,
		"radio": 40.0, "explosion_aviso": 1.2, "explosion_duracion": 0.2, "id": &"escaner", "cantidad": 2, "maximo": 4},
	## La puerta vacía (cabeza perdida) llama un solo perro-proceso cada vez.
	&"marca_perro": {"emisor": &"marca", "aviso": 0.6, "ventana": 1.0, "dano": 10.0,
		"radio": 40.0, "explosion_aviso": 1.2, "explosion_duracion": 0.2, "id": &"escaner", "cantidad": 1, "maximo": 2},
	# --- V2.2: LA ARCHIVISTA ---
	## Páginas congeladas: celdas de la sala (siempre la tuya) que se congelan (Lag; la 3.ª carga congela).
	&"paginas": {"emisor": &"celdas", "aviso": 0.5, "ventana": 1.1, "dano": 8.0, "estado": &"lag",
		"columnas": 6, "filas": 4, "celdas": 6, "zona_aviso": 1.2, "zona_duracion": 0.5},
	## Estanterías que caen en fila a tu altura, una tras otra.
	&"estanterias": {"emisor": &"fila", "aviso": 0.5, "ventana": 1.0, "dano": 14.0,
		"tramos": 6, "alto": 36.0, "cada": 0.12, "zona_aviso": 0.9, "zona_duracion": 0.35},
	## Ventisca de fichas: balas que cruzan la sala de lado y dan escarcha.
	&"ventisca": {"emisor": &"ventisca", "aviso": 0.6, "ventana": 1.0, "dano": 10.0, "estado": &"lag",
		"balas": 12, "cada": 0.18, "velocidad": 130.0, "separacion": 40.0},
	## Índice: si te quedas en su índice (cerca) te «archiva» la habilidad. Golpearla rompe el silencio.
	&"indice": {"emisor": &"pulso", "aviso": 0.5, "ventana": 1.0, "dano": 8.0, "estado": &"silencio",
		"radio": 75.0, "explosion_aviso": 0.9, "explosion_duracion": 0.2},
	# --- V2.2: ARCONTE ---
	## Corrompe casillas (siempre la tuya): invierten los controles (con preaviso) o, con la accesibilidad, ralentizan.
	&"corromper": {"emisor": &"celdas", "aviso": 0.5, "ventana": 1.1, "dano": 6.0, "estado": &"invertido",
		"columnas": 8, "filas": 5, "celdas": 8, "zona_aviso": 1.3, "zona_duracion": 0.4},
	## Borra trozos del suelo: casillas que se quedan en blanco (dañan) un buen rato.
	&"borrar": {"emisor": &"celdas", "aviso": 0.5, "ventana": 0.8, "dano": 12.0,
		"columnas": 8, "filas": 5, "celdas": 6, "zona_aviso": 1.2, "zona_duracion": 1.6},
	## Copia tu arma actual (COPIAS_ARMA).
	&"copia_arma": {"emisor": &"copia_arma", "aviso": 0.9, "ventana": 1.1, "dano": 15.0},
	## Ecos de tus decisiones.
	&"eco_cerbero": {"emisor": &"muro", "aviso": 1.0, "ventana": 0.6, "dano": 15.0, "estado": &"quemado",
		"velocidad": 125.0, "hueco": 72.0, "ancho": 6.0},
	&"cenizas": {"emisor": &"lluvia", "aviso": 0.6, "ventana": 1.0, "dano": 12.0, "estado": &"quemado",
		"balas": 12, "cada": 0.2, "velocidad": 115.0, "separacion": 40.0},
	# --- V2.5: patrones nuevos de las fases 2 y 3 que usan el movimiento ---
	## CERBERO F2: carrera ígnea: embiste dos veces hacia ti y deja charcos de fuego que prenden al rato (quema).
	&"carrera_ignea": {"emisor": &"estela", "aviso": 0.85, "ventana": 1.1, "dano": 12.0, "estado": &"quemado",
		"cargas": 2, "distancia": 220.0, "velocidad": 260.0, "pausa": 0.5, "toca": true, "rumbo": &"objetivo",
		"separacion": 36.0, "radio": 20.0, "zona_aviso": 0.7, "zona_duracion": 1.2},
	## CERBERO F3: embestida que rebota en las paredes (la línea de aviso muestra los rebotes).
	&"embestida_rebote": {"emisor": &"rebote", "aviso": 0.95, "ventana": 1.2, "dano": 16.0,
		"distancia": 620.0, "rebotes": 2, "velocidad": 330.0},
	## ARCHIVISTA F2: fichas en vuelo: se desliza de lado disparando fichas hacia ti.
	&"fichas_en_vuelo": {"emisor": &"desliz", "aviso": 0.6, "ventana": 1.0, "dano": 14.0,
		"distancia": 170.0, "velocidad": 120.0, "cada": 0.35, "balas": 3, "arco": 0.35, "velocidad_bala": 150.0},
	## ARCHIVISTA F3: reindexar: salta entre puntos de la sala; donde va a caer se marca y al llegar estalla (escarcha).
	&"reindexar": {"emisor": &"saltos", "aviso": 0.5, "ventana": 1.0, "dano": 12.0, "estado": &"lag",
		"saltos": 3, "velocidad": 520.0, "radio": 46.0, "explosion_aviso": 1.0, "explosion_duracion": 0.2, "pausa": 0.25,
		"minimo": 120.0},
	## ARCONTE F2: deriva: se desliza de lado soltando abanicos anchos.
	&"deriva": {"emisor": &"desliz", "aviso": 0.7, "ventana": 1.0, "dano": 15.0,
		"distancia": 200.0, "velocidad": 110.0, "cada": 0.8, "balas": 4, "arco": 1.1, "velocidad_bala": 115.0},
	## ARCONTE F3: borrado en marcha: cruza la arena de lado borrando el suelo a su paso (no embiste).
	&"borrado_en_marcha": {"emisor": &"estela", "aviso": 0.8, "ventana": 0.8, "dano": 12.0,
		"cargas": 1, "distancia": 240.0, "velocidad": 200.0, "toca": false, "rumbo": &"lateral",
		"separacion": 30.0, "radio": 22.0, "zona_aviso": 0.6, "zona_duracion": 1.6},
	&"duda": {"emisor": &"ondas", "aviso": 0.9, "ventana": 0.8, "dano": 14.0,
		"anillos": 3, "cada": 1.1, "velocidad": 100.0, "grosor": 3.0, "hueco": 1.4, "giro": 0.4, "alcance": 420.0},
}
## V2.2: ARCONTE copia tu arma base de verdad (cada una con un emisor que se le parece).
const COPIAS_ARMA: Dictionary[StringName, Dictionary] = {
	&"hacha": {"emisor": &"carga", "cargas": 1, "distancia": 160.0, "velocidad": 340.0},
	&"martillo": {"emisor": &"explosion", "radio": 48.0, "explosion_aviso": 1.0, "explosion_duracion": 0.2},
	&"guanteletes": {"emisor": &"carga", "cargas": 2, "distancia": 120.0, "velocidad": 340.0, "pausa": 0.4},
	&"pistola": {"emisor": &"abanico", "rafagas": 4, "cada": 0.3, "direcciones": [0.0], "balas": 1, "arco": 0.0, "velocidad": 180.0},
	&"escopeta": {"emisor": &"abanico", "rafagas": 2, "cada": 0.5, "direcciones": [0.0], "balas": 7, "arco": 0.9, "velocidad": 160.0},
	&"laser": {"emisor": &"rayo", "barrido": 1.0, "duracion": 1.2, "largo": 420.0, "ancho": 3.0},
	&"dagas": {"emisor": &"carga", "cargas": 3, "distancia": 80.0, "velocidad": 360.0, "pausa": 0.3},
	&"cuchillas": {"emisor": &"espiral", "brazos": 2, "emisiones": 8, "cada": 0.15, "paso": 0.35, "velocidad": 120.0},
	&"latigo": {"emisor": &"abanico", "rafagas": 1, "cada": 0.0, "direcciones": [0.0], "balas": 9, "arco": 1.2, "velocidad": 150.0},
	&"consola": {"emisor": &"abanico", "rafagas": 3, "cada": 0.35, "direcciones": [0.0], "balas": 2, "arco": 0.2, "velocidad": 165.0},
	&"enjambre": {"emisor": &"cron", "procesos": 3, "radio": 26.0, "separacion": 34.0, "cada": 0.4, "explosion_aviso": 0.9, "explosion_duracion": 0.2},
	&"modem": {"emisor": &"ondas", "anillos": 2, "cada": 0.8, "velocidad": 120.0, "grosor": 3.0, "hueco": 1.1, "giro": 0.6, "alcance": 300.0},
	&"diapason": {"emisor": &"radial", "rafagas": 1, "cada": 0.0, "balas": 12, "hueco": 2, "velocidad": 110.0, "rebotes": 0, "vida": 3.2},
}


## V2.2: todos los patrones que un jefe puede usar en una fase (ciclo, condicionados, cabezas, dificultad, Infinito y
## ecos). Lo usa la prueba de justicia: todo lo que se puede jugar se prueba.
static func posibles(id: StringName, fase: int) -> Array[StringName]:
	var lista: Array[StringName] = []
	for patron: StringName in CICLOS[id][fase - 1]:
		_sumar(lista, patron)
	for condicion: Dictionary in CONDICIONADOS.get(id, []):
		if fase >= int(condicion["fase"]):
			_sumar(lista, condicion["patron"])
	if id == &"cerbero":
		for cabeza: StringName in FURIA_CABEZA:
			_sumar(lista, FURIA_CABEZA[cabeza])
		if fase >= 2:
			_sumar(lista, PUERTA_VACIA)
	if fase >= 3:
		_sumar(lista, DIFICIL_EXTRA[id])
	for patron: StringName in INFINITO.get(id, []):
		_sumar(lista, patron)
	if id == &"arconte":
		for eco: Dictionary in ECOS:
			if fase == int(eco["fase"]):
				_sumar(lista, eco["patron"])
		if fase >= 3:
			_sumar(lista, DUDA_PATRON)
	return lista


static func _sumar(lista: Array[StringName], patron: StringName) -> void:
	if not patron in lista:
		lista.append(patron)
const COPIAS: Dictionary[StringName, Dictionary] = {
	&"rompehielos": {"emisor": &"carga", "cargas": 1, "distancia": 220.0, "velocidad": 360.0},
	&"script_kiddie": {"emisor": &"abanico", "rafagas": 1, "cada": 0.0, "direcciones": [0.0], "balas": 12, "arco": 1.66, "velocidad": 170.0},
	&"rootkit": {"emisor": &"explosion", "radio": 44.0, "explosion_aviso": 1.0, "explosion_duracion": 0.2},
	# V2-4: su `cron` (3 procesos kamikaze que estallan por turnos, con aviso, donde estabas) y su `tono_2600` (dos pulsos
	# sónicos con hueco hacia ti).
	&"daemonista": {"emisor": &"cron", "procesos": 3, "radio": 30.0, "separacion": 36.0, "cada": 0.45,
		"explosion_aviso": 0.9, "explosion_duracion": 0.2},
	&"phreaker": {"emisor": &"ondas", "anillos": 2, "cada": 0.7, "velocidad": 120.0, "grosor": 3.0, "hueco": 1.1, "giro": 0.9,
		"alcance": 300.0},
}


## Multiplicador del daño que recibe un jefe según lo que lleva de pelea (1 hasta DESGASTE_DESDE).
static func desgaste(duracion: float) -> float:
	return 1.0 + maxf(0.0, duracion - DESGASTE_DESDE) * DESGASTE_POR_SEGUNDO
