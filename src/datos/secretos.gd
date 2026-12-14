class_name DatosSecretos
extends RefCounted

## Números de los secretos (GDD §14.2), las salas opcionales (§14.1) y los desafíos (§14.5).

# --- Llaves ---
## V2.5 (B5): llaves en mano como mucho (antes 3). Un guardado anterior con más las conserva hasta gastarlas
## (LLAVES_MAX_LEGADO es lo que acepta Guardado.partida_valida); mientras pase del tope no se gana ninguna.
const LLAVES_MAX: int = 2
const LLAVES_MAX_LEGADO: int = 3
## Llaves que se pueden conseguir por sector (Cartero, tienda, PROXY, sala oculta y firmware minero). Antes 4, y la
## élite y el desafío daban una cada uno (ya no dan ninguna).
const LLAVES_SECTOR: int = 1
## Fuentes que solo respetan el tope en mano: llaves que se pagan con una decisión (pactos y opciones de eventos).
const LLAVES_FUERA_DE_CUPO: Array[String] = ["sucesos"]
## Abrir una cerradura sin llave: forzarla con bits o romperla a costa de vida máxima (fracción, para el resto de la
## partida). La cerradura enseña las tres opciones con su coste.
const FORZAR_BITS: int = 80
const ROMPER_VIDA_MAX: float = 0.1

# --- Paredes agrietadas y salas ocultas ---
## Probabilidad de que una sala de combate tenga una pared agrietada con sala oculta.
const PROB_GRIETA: float = 0.25
const GRIETA_GOLPES: int = 3
## Interior de la sala oculta (tiles) y margen de muro alrededor.
const OCULTA_TAMANO: Vector2i = Vector2i(5, 3)
## Contenido de la sala oculta: cofre de bits, fragmento, llave o altar.
const CONTENIDO_OCULTA: Array[StringName] = [&"cofre", &"fragmento", &"llave", &"altar"]

# --- Objetos de sala ---
const PROB_TERMINAL: float = 0.33
const PROB_ALTAR: float = 0.06
## Evento sorpresa tras despejar un combate.
const PROB_EVENTO_COMBATE: float = 0.08
## Cámara de memoria con NPC escondido.
const PROB_NPC_MEMORIA: float = 0.35
const RADIO_USO: float = 22.0

# --- Cofres ---
const COFRE_BITS: int = 30
const COFRE_CERRADO_BITS: int = 20
## Probabilidad de que el cofre de una sala oculta sea trampa (el de un tesoro abierto usa DatosMapa.TESORO_TRAMPA).
const PROB_TRAMPA_OCULTA: float = 0.1
const TRAMPA_ENEMIGO: StringName = &"glitch"
const TRAMPA_BITS: int = 45
## Bóveda sellada: artefactos entre los que elegir.
const BOVEDA_OPCIONES: int = 3
const BOVEDA_SIN_ARTEFACTOS_BITS: int = 60

# --- Terminales ---
const COMANDOS: Array[StringName] = [&"ls", &"sudo", &"rm", &"cat", &"make"]
const TERMINAL_OPCIONES: int = 3
const HACKEO_DURACION: float = 6.0
const HACKEO_OLEADAS_MIN: int = 1
const HACKEO_OLEADAS_MAX: int = 2
## Presupuesto de cada oleada extra del hackeo (fracción del de la sala).
const HACKEO_PRESUPUESTO: float = 0.5
const MAKE_SIN_EXPLOITS_BITS: int = 25

# --- Altares corruptos: poder ahora, maldición después ---
## Cada pacto: "poder" y "maldicion" (efectos de Sucesos). Las maldiciones con "salas" son temporales.
const PACTOS: Dictionary[StringName, Dictionary] = {
	&"furia": {"poder": [{"t": "dano", "f": 0.35}], "maldicion": [{"t": "vida_max", "n": -0.3, "relativa": true}]},
	&"epico_gratis": {"poder": [{"t": "exploit_epico"}], "maldicion": [{"t": "pacto", "id": "inflacion"}]},
	&"curacion_total": {"poder": [{"t": "curar", "f": 1.0}], "maldicion": [{"t": "temporal", "id": "sin_curacion", "salas": 3}]},
	&"prisa": {"poder": [{"t": "pacto", "id": "prisa"}], "maldicion": [{"t": "pacto", "id": "fragil"}]},
	&"botin": {"poder": [{"t": "bits", "n": 60}], "maldicion": [{"t": "temporal", "id": "sin_bits", "salas": 3}]},
	&"cerrajero": {"poder": [{"t": "llaves", "n": 2}], "maldicion": [{"t": "pacto", "id": "dash_menos"}]},
	&"ciclo": {"poder": [{"t": "nivel", "n": 1}], "maldicion": [{"t": "temporal", "id": "enemigos_duros", "salas": 3}]},
}
## Valores de los pactos y estados persistentes de la partida.
const PRISA_VELOCIDAD: float = 0.25
const FRAGIL_DANO_RECIBIDO: float = 0.2
const INFLACION: float = 2.0
const DASH_MENOS: float = -1.0
const ENEMIGOS_DUROS: float = 1.15
const INESTABLE_DANO_RECIBIDO: float = 0.25

# --- Desafíos (GDD §14.5) ---
const REGLAS: Array[StringName] = [&"sin_dano", &"contrarreloj", &"horda", &"sin_dash", &"oscuras", &"suelo_borra", &"solo_habilidad", &"proteger"]
## Fase 7B: con los combates de ~60 s (antes 18 s) los tiempos se alargan y "sin daño" admite un roce
## (fracción de la vida máxima); las peleas son tres veces más largas.
const CONTRARRELOJ: float = 80.0
## B-029 (punto 1): la horda suma estas oleadas a las de la sala (antes se pedía un total que ya tenía cualquier sala).
const HORDA_EXTRA: int = 2
const HORDA_TIEMPO: float = 150.0
## B-029 (punto 10): «sin daño» tolera exactamente un impacto (el texto dice «máx. 1 golpe»).
const SIN_DANO_IMPACTOS: int = 1
## B-029 (punto 2): en «solo habilidad» las habilidades se recargan a este ritmo (factor del enfriamiento), y las que
## no hacen daño no lo sortean: el mapa pone esta regla en su lugar.
const SOLO_HABILIDAD_ENFRIAMIENTO: float = 0.35
const SOLO_HABILIDAD_SUSTITUTA: StringName = &"sin_dash"
## Con la recarga del desafío, el daño por segundo nominal de cada habilidad con daño es al menos esta fracción del
## del arma de base de su clase (tests/test_desafios.gd).
const SOLO_HABILIDAD_MINIMO: float = 0.4
## A oscuras: se cumple sin perder más de esta fracción de la vida máxima.
const OSCURAS_DANO: float = 0.25
const OSCURAS_LUZ: Color = Color(0.18, 0.18, 0.24)
## Escala de la luz de NULL en el desafío a oscuras.
const OSCURAS_RADIO: float = 1.2
const BORRADO_INTERVALO: float = 2.2
const BORRADO_AVISO: float = 0.9
const BORRADO_DANO: float = 6.0
const PROTEGER_VIDA: float = 100.0
const PROTEGER_RADIO: float = 44.0
const PROTEGER_DANO: float = 5.0
const PROTEGER_INTERVALO: float = 0.5
## Premio de desafío: cumplir da una oferta de exploit raro o épico y datos;
## fallar deja solo el premio normal de la sala.
const DESAFIO_DATOS: int = 12
## Fase 8R: presupuesto de enemigos de una sala de desafío respecto al de una de combate (13/17: el de antes de subirlo).
const DESAFIO_PRESUPUESTO: float = 0.75
const DESAFIO_RAREZA_MINIMA: String = "R"

# --- Economía de exploración por sector (revisión X1, punto 11) ---
## Artefactos de fuentes opcionales (cofres, bóvedas, eventos) por sector.
const ARTEFACTOS_OPCIONALES_SECTOR: int = 2
## Bits que se dan en lugar de un artefacto opcional por encima del tope.
const ARTEFACTO_TOPE_BITS: int = 40

# --- Colocación de objetos en la sala (desplazamientos en tiles desde el centro) ---
const DESPLAZAMIENTO_NPC: Vector2i = Vector2i(4, 0)
const DESPLAZAMIENTO_TERMINAL: Vector2i = Vector2i(-5, 3)
const DESPLAZAMIENTO_ALTAR: Vector2i = Vector2i(5, -3)
## El hackeo avanza si NULL está a menos de RADIO_USO × este factor de la terminal.
const HACKEO_RADIO_FACTOR: float = 2.0

# --- Recompensas varias ---
const JEFE_FRAGMENTO: bool = true
const SERIE_COMPLETA_DATOS: int = 50
const FRAGMENTO_REPETIDO_DATOS: int = 5
