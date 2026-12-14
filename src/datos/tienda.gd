class_name DatosTienda
extends RefCounted

## V2-3: tienda ampliada y comerciante ambulante PROXY (precios en bits). Los de curar, exploits y artefacto siguen en
## DatosZonas.PRECIOS / PRECIOS_RAREZA; las armas por rareza en DatosRarezasArma.RAREZAS["precio"].

const LLAVE: int = 45
const REFORJAR: int = 25
const REFORJAR_SUBIDA: int = 10
## Subir un escalón la rareza del arma equipada: a rara, a épica (tienda) y a legendaria (solo el comerciante del jefe).
const MEJORAR: Dictionary[StringName, int] = {&"rara": 45, &"epica": 90, &"legendaria": 160}
const RESURTIR: int = 10
const RESURTIR_SUBIDA: int = 10
const ARMAS_TIENDA: int = 2
## Categorías de la rejilla de la tienda (orden) y la de cada ranura.
const CATEGORIAS: Array[StringName] = [&"cat_cura", &"cat_exploits", &"cat_armas", &"cat_objetos", &"cat_taller"]

# --- Comerciante ambulante PROXY ---
const COMERCIANTE_PROB: float = 0.22
const COMERCIANTE_MAX_SECTOR: int = 2
## Artículos de su surtido (además de comprar artefactos) y probabilidad de un arma legendaria y su precio.
const COMERCIANTE_ARTICULOS: Vector2i = Vector2i(3, 4)
const COMERCIANTE_LEGENDARIA: float = 0.12
const COMERCIANTE_LEGENDARIA_PRECIO: int = 150
const COMERCIANTE_COMPRA_ARTEFACTO: int = 15
## Dónde se pone respecto a la entrada de la sala (casillas).
const COMERCIANTE_DESPLAZAMIENTO: Vector2i = Vector2i(3, -2)
## Flujo del azar de mundo para armas, comerciante y tienda nueva (no mueven el de los premios ni el de la sala).
const FLUJO_ARMAS: int = 3000
const FLUJO_COMERCIANTE: int = 3100
const FLUJO_TIENDA: int = 3200

# --- Economía (tests/test_balance.gd) ---
## Bits medios por sector de una partida media: bajas por sector (DatosBalance.DATOS_BRUTOS_PARTIDA.x / 3) × BITS_BAJA.
## Una partida media debe poder comprar ~2–3 cosas más que antes en la tienda, no todo.
const COSAS_MAS: Vector2i = Vector2i(2, 3)
## Bot: reforja si le sobran estos bits tras comprar.
const BOT_RESERVA_REFORJA: int = 60
