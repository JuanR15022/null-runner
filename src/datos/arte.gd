class_name DatosArte
extends RefCounted

## Números del arte y la luz (fase 4, docs/ESTILO.md). Los sprites y sus animaciones salen de los manifiestos
## (`assets/sprites/manifiesto_*.json`); aquí solo van los ajustes de presentación.

const MANIFIESTOS: Array[String] = [
	# V2.2: los 9 personajes jugables con cuerpo propio (tools/arte/gen_v22_personajes.py). Va PRIMERO: el primero que
	# define un id manda, así sus `null_<clase>` y retratos sustituyen a los de antes sin tocar esos archivos.
	"res://assets/sprites/manifiesto_v22.json",
	"res://assets/sprites/manifiesto_personajes.json",
	"res://assets/sprites/manifiesto_mundo.json",
	"res://assets/sprites/manifiesto_expansion.json",
	"res://assets/sprites/manifiesto_extra.json",
	# V2-pulido: sprite y retrato de PROXY, iconos de módulos y consumibles (tools/arte/gen_pulido.py).
	"res://assets/sprites/manifiesto_pulido.json",
	"res://assets/sprites/manifiesto_mandos.json",
	# V2-4: Daemonista y Phreaker (tools/arte/gen_v24.py).
	"res://assets/sprites/manifiesto_v24.json",
	# V2.2: retratos de gc y TESELA (tools/arte/gen_historia.py).
	"res://assets/sprites/manifiesto_historia.json",
	# V2.2: iconos de las armas de botín (tools/arte/gen_v22_armas.py).
	"res://assets/sprites/manifiesto_v22armas.json",
]
## Categorías de iconos en el orden en que se buscan cuando no se pide una concreta.
const CATEGORIAS_ICONOS: Array[String] = ["exploits", "exploits_clase", "artefactos", "armas", "habilidades", "estados",
	"sinergias", "recompensas", "marcas", "nodos", "contratos", "desafios", "comandos", "eventos", "logros", "lore", "meta", "mandos"]
## Id de la habilidad en el juego → id de su icono.
const ICONOS_HABILIDAD: Dictionary[StringName, String] = {&"grito_guerra": "grito", &"fork": "fork_bomb", &"torreta_desplegable": "torreta"}
## Evento de NPC escondido → sprite del NPC.
const NPC_EVENTO: Dictionary[String, StringName] = {"el_cartero": &"cartero", "abuela_cobol": &"abuela_cobol",
	"cuatro_cero_cuatro": &"cuatro_cero_cuatro", "kernel_panic": &"kernel_panico"}
## Puestos del hub que son objetos → sprite (los NPC usan su propio id).
const PUESTOS_HUB: Dictionary[StringName, StringName] = {&"tablon": &"tablon_contratos", &"buzon": &"buzon",
	&"altar": &"altar_abuela", &"vista": &"telescopio", &"archivo": &"pedestal_lore", &"gato": &"gato",
	&"armario": &"armario", &"sobrecarga": &"sobrecarga"}
## Personajes de diálogo sin retrato propio: se muestra este icono de 32 px [categoría, id] en su lugar.
const RETRATOS_SUSTITUTOS: Dictionary[StringName, Array] = {&"terminal": ["comandos", "ls"], &"archivo": ["lore", "diario"], &"auditor": ["eventos", "auditor"]}
## Personajes sin arte (mantienen el recuadro con color e inicial). Fase 4B: SISTEMA ya tiene retrato (tools/arte/gen_extra.py).
const RETRATOS_SIN_ARTE: Array[StringName] = []
## Arco de entrada de cada zona del hub (atlas extra) y color de los farolillos.
const ARCOS_HUB: Dictionary[StringName, String] = {&"plaza": "arco_plaza", &"taller": "arco_taller", &"archivo": "arco_archivo",
	&"rincon_bit": "arco_rincon_bit", &"sala_espejos": "arco_espejos", &"tablon": "arco_contratos", &"buzon": "arco_buzon",
	&"altar_cobol": "arco_abuela", &"mirador": "arco_mirador"}
const COLOR_FAROLILLO: Color = Color("#ffd28a")
## Muebles del atlas extra del hub por zona: pieza → casilla dentro del rectángulo de la zona (pies abajo).
const MUEBLES_HUB: Dictionary[StringName, Dictionary] = {
	&"taller": {"taller_panel_herramientas": Vector2i(2, 1), "taller_banco": Vector2i(5, 2), "taller_caja_herramientas": Vector2i(12, 2), "taller_bobina": Vector2i(14, 6), "taller_cajas": Vector2i(16, 2), "taller_soldador": Vector2i(3, 7)},
	&"archivo": {"archivo_estanteria_cintas": Vector2i(2, 1), "archivo_vitrina": Vector2i(5, 1), "archivo_fichero": Vector2i(12, 2), "archivo_carrito_cintas": Vector2i(14, 6), "archivo_expedientes": Vector2i(3, 7), "archivo_lampara": Vector2i(16, 1)},
	&"mirador": {"mirador_barandilla": Vector2i(3, 2), "mirador_barandilla_fin": Vector2i(4, 2), "mirador_banco": Vector2i(10, 6), "mirador_prismaticos": Vector2i(14, 2), "mirador_maceta": Vector2i(2, 8)},
}
## Actores de las cinemáticas → sprite (los demás usan su id; NULL usa el de la clase elegida).
const ACTORES_CINE: Dictionary[StringName, StringName] = {&"firewall": &"cortafuegos"}
## Radio de actor de cinemática que corresponde a la escala 1 del sprite.
const RADIO_ACTOR_CINE: float = 8.0
## Icono de categoría de cada logro según su condición ("si") o contador.
const CATEGORIAS_LOGRO: Dictionary[String, String] = {"victoria_clase": "clases", "serie": "lore", "victoria_contratos": "desafio",
	"escondidos": "exploracion", "final": "secreto", "paredes": "exploracion", "bovedas": "exploracion", "gato": "secreto",
	"sala_dev": "secreto", "desafios": "desafio", "eventos": "exploracion"}
const SERIES_FRAGMENTO: Array[StringName] = [&"fragmento_diario", &"fragmento_actas", &"fragmento_recuerdos", &"fragmento_registros"]
## Recogible → sprite del mundo.
const RECOGIBLES: Dictionary[StringName, StringName] = {&"xp": &"xp", &"bits": &"bits", &"datos": &"datos", &"vida": &"vida"}

## Las variantes de suelo usan un azar derivado de rng_mundo con esta sal (no gasta el azar de la sala).
const SEMILLA_TILES: int = 7919
## Sprites: los pies (pivote) quedan este número de píxeles por debajo del centro de colisión.
const PIE_JUGADOR: float = 7.0
const PIE_ENEMIGO: float = 9.0
const PIE_JEFE: float = 24.0
const PIE_NPC: float = 8.0
## V2.1: el óvalo del portal (fotograma de 32 x 32, filas 11-28) queda centrado en su casilla: pies a 12,5 px del centro.
const PIE_PORTAL: float = 12.5
## Los cuerpos de enemigos son grises azulados: ya no se tiñen con el acento de la zona (fase 4B: el tinte los apagaba
## sobre el suelo oscuro). Se separan del fondo con un contorno rojo tenue y sus acentos rojo/naranja emiten (HDR → bloom).
const TINTE_ZONA: float = 0.0
const CONTORNO_ENEMIGO: Color = Color("#ff3b5c")
const CONTORNO_ENEMIGO_ALFA: float = 0.3
## Multiplicador de los píxeles rojos/naranjas saturados del sprite (shader de entidad): > 0 los hace pasar del umbral del glow.
const EMISION_ENEMIGO: float = 1.4
const EMISION_JEFE: float = 1.8
## NULL lleva un contorno cian tenue para no perderse nunca entre enemigos y decoración.
const CONTORNO_JUGADOR: Color = Color("#29f0ff")
const CONTORNO_JUGADOR_ALFA: float = 0.35
## Fase 6: realce por clase (el Rootkit casi no se veía en la zona 3): opacidad del contorno, brillo HDR del sprite y
## una luz propia (tipo de LUCES).
const REALCE_CLASE: Dictionary[StringName, Dictionary] = {&"rootkit": {"contorno": 0.95, "brillo": 1.45, "luz": "jugador_propia"}}
## Avisos, peligros y patrones de jefe se dibujan con self_modulate HDR: lo más brillante de la pantalla junto a las balas.
const AVISO_HDR: float = 1.45
## XP, bits, datos y vida en el suelo: un poco de HDR para que destaquen sin tapar el combate.
const RECOGIBLE_HDR: float = 1.35
## Radio con el que un recogible soltado busca sitio libre (Sala.punto_libre).
const RECOGIBLE_RADIO: float = 3.0
## FX de un uso (tajo, impacto, explosión...): multiplicador HDR de su color.
const FX_HDR: float = 1.4
## Capas de dibujo (fase 4B). La sala ordena por Y: personajes, objetos altos y decoración comparten Z_ENTIDADES y
## lo que está más abajo tapa a lo de arriba; lo plano del suelo (peligros, baldosas, grietas, avisos de jefe) va en Z_SUELO.
## V2-1: regla única (ARQUITECTURA §5b; OrdenDibujo): plano en Z_SUELO, alto y personajes en Z_ENTIDADES por la Y de su base
## (pies o borde inferior de la casilla), lo que va por encima de todos (rótulos, muro de hielo, velo) en Z_ENCIMA,
## balas en Z_BALAS y efectos en Z_FX. Sin números sueltos en src/.
const Z_FONDO: int = -10
const Z_SUELO: int = 0
const Z_ENTIDADES: int = 1
const Z_ENCIMA: int = 2
## Velo de la sala del desarrollador: tapa también los rótulos de dentro hasta romper la pared.
const Z_VELO: int = 3
const Z_BALAS: int = 3
const Z_PARTICULAS: int = 3
const Z_FX: int = 4
const Z_NUMEROS: int = 10
## V2.4: rótulos del mundo siempre por encima de entidades, decoraciones, balas y partículas.
const Z_ROTULOS: int = 12
const Z_CINE: int = 50
## Dentro de la UI (tarjetas de exploit): el marco activo y la tarjeta elegida por encima de las demás.
const Z_UI_BASE: int = 0
const Z_UI_MARCO: int = 1
const Z_UI_TARJETA: int = 2
## Pieza plana del atlas para las marcas del suelo (Tile.MARCA).
const PIEZA_MARCA: String = "deco_cables"
## Rótulos de puerta: encima de la puerta salvo en las filas de arriba, donde los taparía el panel de la HUD (van debajo).
const PUERTA_ROTULO_ALTO: float = 30.4
const PUERTA_ROTULO_FILAS_ARRIBA: int = 6
## Separación vertical entre rótulos del mundo del hub que se solaparían (px).
const ROTULO_SEPARACION: float = 2.0
## V2.4: presentación y separación general de rótulos del mundo (`RotulosMundo`).
const ROTULO_FONDO_ALFA: float = 0.84
const ROTULO_BORDE_ALFA: float = 0.72
const ROTULO_MARGEN: Vector2 = Vector2(5.0, 2.0)
const ROTULO_CONTORNO: int = 4
const ROTULO_PASOS_BUSQUEDA: int = 16
## Tope de carteles grandes simultáneos en la HUD para no bajar hasta los avisos de puerta.
const CARTEL_MAX_SIMULTANEOS: int = 3
## Duración de la animación "atacar" del jugador.
const ATAQUE_ANIMACION: float = 0.2
## V2.2: duración de la animación «habilidad» del jugador (4 cuadros a 10 fps).
const HABILIDAD_ANIMACION: float = 0.4
## V2.2: ciclo de la vista previa del selector (reposo, ataque y habilidad), en segundos.
const SELECTOR_CICLO: float = 3.2
## V2.2: alto del sprite en el escenario del selector (fracción del alto de la vista) y color de las siluetas bloqueadas.
const SELECTOR_ALTO_SPRITE: float = 0.72
const SELECTOR_SILUETA: Color = Color("#3a4660")
## Radio (px) al que el sprite "tajo" (48×48) se ve a escala 1.
const TAJO_RADIO: float = 34.0
## Escalas de referencia de los FX (radio en px al que el sprite se ve a tamaño 1).
const EXPLOSION_RADIO: float = 24.0
const GRITO_RADIO: float = 24.0
const MARTILLO_ONDA_RADIO: float = 24.0
## Distancia de la boca del cañón al centro de NULL.
const BOCA_CANON: float = 8.0
## La animación "danado" dura esto tras recibir un golpe.
const DANADO_DURACION: float = 0.12
## Disolución en píxeles al morir.
const DISOLVER_DURACION: float = 0.5
const DISOLVER_BLOQUE: float = 2.0
## Contorno de élite (dorado, ESTILO).
const CONTORNO_ELITE: Color = Color("#ffd23c")
## Tinte por estado (quemado, lag, corrupto, aturdido) mezclado sobre el sprite.
const TINTES: Dictionary[StringName, Color] = {&"quemado": Color("#ff9a3c"), &"lag": Color("#7cc4ff"), &"corrupto": Color("#c77dff"), &"aturdido": Color("#ffd23c")}
const TINTE_FUERZA: float = 0.45
## Efecto en bucle sobre la figura por estado.
const FX_ESTADOS: Dictionary[StringName, StringName] = {&"quemado": &"fuego", &"lag": &"hielo", &"corrupto": &"corrupcion"}
## Radio (px) al que el sprite "onda" (64×64) se ve a escala 1.
const ONDA_SPRITE_RADIO: float = 32.0
## Camuflaje del Rootkit: opacidad del sprite.
const CAMUFLAJE_ALFA: float = 0.32

## Luz (PointLight2D con textura radial generada por código).
const LUCES_MAX: int = 40
## Sistemas de partículas sueltos (Particulas.lanzar) vivos a la vez.
const PARTICULAS_MAX: int = 32
## Destellos de luz breves vivos a la vez y su prioridad en el reparto de luces (fase 7AF).
const DESTELLOS_MAX: int = 10
const DESTELLO_PRIORIDAD: int = 8
const LUZ_TEXTURA: int = 128
const LUCES_REPASO: float = 0.2
## V2.2: margen (px de mundo) alrededor de la pantalla dentro del que una luz cuenta como visible.
const LUCES_MARGEN_VISTA: float = 48.0
const GRUPO_LUCES: StringName = &"luces"
## Tipo de luz → color, escala de la textura, energía y prioridad (más alta = se apaga la última).
## Fase 4B: la luz del jugador es amplia (cian claro) con un núcleo cálido pequeño; puertas y recompensas son focos.
const LUCES: Dictionary[StringName, Dictionary] = {
	&"jugador": {"color": Color("#5ff4ff"), "escala": 3.2, "energia": 0.75, "prioridad": 10},
	&"jugador_calida": {"color": Color("#ffd9a0"), "escala": 1.0, "energia": 0.55, "prioridad": 10},
	&"jugador_propia": {"color": Color("#c9a8ff"), "escala": 0.9, "energia": 1.0, "prioridad": 10},
	&"jefe": {"color": Color("#ff3b5c"), "escala": 3.2, "energia": 1.0, "prioridad": 9},
	&"puerta": {"color": Color("#b6ff3c"), "escala": 1.6, "energia": 1.1, "prioridad": 6},
	&"puerta_cerrada": {"color": Color("#ff3b5c"), "escala": 1.4, "energia": 1.0, "prioridad": 5},
	&"recompensa": {"color": Color("#ffd23c"), "escala": 1.1, "energia": 1.0, "prioridad": 7},
	&"peligro": {"color": Color("#ff3b5c"), "escala": 0.8, "energia": 0.7, "prioridad": 4},
	&"decoracion": {"color": Color("#29f0ff"), "escala": 1.2, "energia": 0.9, "prioridad": 2},
	&"objeto": {"color": Color("#7dffc8"), "escala": 1.0, "energia": 0.8, "prioridad": 5},
	&"npc": {"color": Color("#e8f1ff"), "escala": 1.3, "energia": 0.75, "prioridad": 3},
}
## Piezas de decoración del atlas que dan luz.
const DECORACION_LUMINOSA: Array[String] = ["deco_terminal", "deco_servidor", "deco_antena", "deco_lampara", "deco_crt",
	"deco_pilon", "deco_cristal", "deco_condensador", "deco_archivador"]
## Ambiente por zona (CanvasModulate). Con HDR 2D el color se aplica en lineal: 0,42 sRGB era ×0,15 y la sala salía negra.
## Fase 4B: casi neutro con el tono de la zona (cian frío / magenta / ámbar) y el hub cálido; la oscuridad la dan los tiles.
const AMBIENTE_ZONAS: Array[Color] = [Color(0.72, 0.8, 0.98), Color(0.86, 0.72, 0.98), Color(0.98, 0.84, 0.66)]
const AMBIENTE_HUB: Color = Color(1.0, 0.88, 0.76)
## Brillo de las piezas del TileSet (TileData.modulate): suelo más apagado que las paredes para que estas destaquen.
const MODULATE_SUELO: float = 0.72
const MODULATE_SUELO_HUB: float = 0.9
const MODULATE_PARED: float = 1.0
## Las balas no llevan luz real: material aditivo con color HDR (brilla con el glow).
const BALA_HDR: float = 3.0
## LightOccluder2D en las paredes: apagado hasta medirlo con `-- --perf --oclusores` (ver docs/PROGRESO.md).
const OCLUSORES: bool = false

## Entorno: glow aditivo por umbral HDR (solo lo que emite: balas, avisos, neón, acentos) y tonemap lineal
## (el fílmico con blanco 6 comprimía el neón a ×0,66). La UI va en capas > 0 y no recibe glow.
const GLOW_INTENSIDAD: float = 0.9
const GLOW_FUERZA: float = 1.0
const GLOW_BLOOM: float = 0.0
const GLOW_UMBRAL: float = 0.9
const GLOW_ESCALA_HDR: float = 2.0
## Peso de cada nivel de glow (1 = el más fino): halo cercano marcado y uno amplio suave.
const GLOW_NIVELES: Array[float] = [0.0, 0.6, 0.8, 0.5, 0.0, 0.0, 0.0]
const TONEMAP_BLANCO: float = 1.0
## Perfiles de calidad de brillo (glow) en Opciones -> Gráficos.
const GLOW_PERFILES: Dictionary[String, Dictionary] = {
	# V2.2: «apagado» (preset Bajo) quita el glow (el paso de glow es lo más caro del 2D a 1080p en gráficas integradas).
	"apagado": {"activo": false, "intensidad": 0.0, "fuerza": GLOW_FUERZA, "niveles": GLOW_NIVELES},
	"bajo": {"activo": true, "intensidad": 0.45, "fuerza": 0.75, "niveles": [0.0, 0.4, 0.3, 0.0, 0.0, 0.0, 0.0]},
	"medio": {"activo": true, "intensidad": 0.7, "fuerza": 0.9, "niveles": [0.0, 0.5, 0.65, 0.3, 0.0, 0.0, 0.0]},
	"alto": {"activo": true, "intensidad": GLOW_INTENSIDAD, "fuerza": GLOW_FUERZA, "niveles": GLOW_NIVELES},
}
const COLOR_AVISO_AMBAR: Color = Color("#ffb02e")

## Efectos de pantalla (shaders). Ninguno marea: el glitch dura como mucho GLITCH_MAX.
const GLITCH_MAX: float = 0.25
const GLITCH_DANO: float = 0.12
const GLITCH_TRANSICION: float = 0.2
const GLITCH_FASE: float = 0.25
const ABERRACION_DURACION: float = 0.12
const ABERRACION_FUERZA: float = 0.004
## Golpes "fuertes" (aberración): críticos letales o daño recibido por encima de este valor.
const IMPACTO_FUERTE: float = 15.0
const VINETA: float = 0.25
const LINEAS: float = 0.06
const ONDA_DURACION: float = 0.45
const ONDA_MIN_REINICIO: float = 0.08
const ONDA_FUERZA: float = 0.035
const ONDA_RADIO: float = 0.35

## Partículas: id → cantidad, vida, velocidad mín./máx., color, textura (0 cuadrado, 1 chispa, 2 bit), gravedad y escala.
const PARTICULAS: Dictionary[StringName, Dictionary] = {
	&"impacto": {"cantidad": 8, "vida": 0.3, "vel": Vector2(30, 90), "color": Color("#e8f1ff"), "textura": 1, "escala": 1.0},
	&"golpe": {"cantidad": 8, "vida": 0.3, "vel": Vector2(30, 90), "color": Color("#e8f1ff"), "textura": 1, "escala": 1.0},
	&"critico": {"cantidad": 16, "vida": 0.4, "vel": Vector2(60, 150), "color": Color("#b6ff3c"), "textura": 1, "escala": 1.3},
	&"muerte": {"cantidad": 22, "vida": 0.5, "vel": Vector2(20, 110), "color": Color("#ff3b5c"), "textura": 2, "escala": 1.2},
	&"dash": {"cantidad": 14, "vida": 0.35, "vel": Vector2(5, 25), "color": Color("#29f0ff"), "textura": 0, "escala": 1.0},
	&"recoger": {"cantidad": 6, "vida": 0.3, "vel": Vector2(20, 60), "color": Color("#b6ff3c"), "textura": 2, "escala": 0.9},
	&"nivel": {"cantidad": 30, "vida": 0.8, "vel": Vector2(40, 120), "color": Color("#b6ff3c"), "textura": 1, "escala": 1.4, "gravedad": Vector2(0, -60)},
	&"aparicion": {"cantidad": 12, "vida": 0.45, "vel": Vector2(10, 50), "color": Color("#ff9a3c"), "textura": 2, "escala": 1.0},
	&"puerta": {"cantidad": 18, "vida": 0.6, "vel": Vector2(15, 60), "color": Color("#b6ff3c"), "textura": 0, "escala": 1.0, "gravedad": Vector2(0, -30)},
	&"fuego": {"cantidad": 12, "vida": 0.45, "vel": Vector2(15, 55), "color": Color("#ff9a3c"), "textura": 1, "escala": 1.1, "gravedad": Vector2(0, -50)},
	&"hielo": {"cantidad": 12, "vida": 0.45, "vel": Vector2(18, 65), "color": Color("#7cc4ff"), "textura": 0, "escala": 1.0},
	&"corrupcion": {"cantidad": 12, "vida": 0.5, "vel": Vector2(15, 55), "color": Color("#c77dff"), "textura": 2, "escala": 1.1},
	&"rayo": {"cantidad": 14, "vida": 0.35, "vel": Vector2(40, 120), "color": Color("#64f4ff"), "textura": 1, "escala": 1.2},
	&"escudo": {"cantidad": 14, "vida": 0.4, "vel": Vector2(30, 95), "color": Color("#29f0ff"), "textura": 0, "escala": 1.1},
	&"curar": {"cantidad": 12, "vida": 0.55, "vel": Vector2(12, 45), "color": Color("#5dff8a"), "textura": 2, "escala": 1.0, "gravedad": Vector2(0, -45)},
	&"cofre": {"cantidad": 18, "vida": 0.6, "vel": Vector2(25, 85), "color": Color("#ffd23c"), "textura": 1, "escala": 1.2, "gravedad": Vector2(0, -40)},
	&"escombros": {"cantidad": 16, "vida": 0.5, "vel": Vector2(35, 110), "color": Color("#c4b090"), "textura": 0, "escala": 1.1, "gravedad": Vector2(0, 120)},
	&"terminal": {"cantidad": 10, "vida": 0.45, "vel": Vector2(12, 45), "color": Color("#5dff8a"), "textura": 2, "escala": 0.9, "gravedad": Vector2(0, -30)},
	&"fogonazo": {"cantidad": 6, "vida": 0.2, "vel": Vector2(30, 75), "color": Color("#aefaff"), "textura": 1, "escala": 0.9},
	&"escopeta": {"cantidad": 12, "vida": 0.28, "vel": Vector2(45, 115), "color": Color("#ffcf70"), "textura": 1, "escala": 1.1},
	&"fogonazo_enemigo": {"cantidad": 8, "vida": 0.24, "vel": Vector2(25, 70), "color": Color("#ff3b5c"), "textura": 1, "escala": 0.9},
	&"dash_enemigo": {"cantidad": 12, "vida": 0.35, "vel": Vector2(10, 40), "color": Color("#ff6b4a"), "textura": 0, "escala": 1.0},
	&"chispas_cian": {"cantidad": 8, "vida": 0.3, "vel": Vector2(20, 65), "color": Color("#29f0ff"), "textura": 1, "escala": 0.9},
	&"aparicion_aliada": {"cantidad": 12, "vida": 0.45, "vel": Vector2(15, 55), "color": Color("#29f0ff"), "textura": 2, "escala": 1.0},
	&"camuflaje": {"cantidad": 12, "vida": 0.45, "vel": Vector2(10, 40), "color": Color("#8a7dff"), "textura": 2, "escala": 1.0},
	&"aturdido": {"cantidad": 8, "vida": 0.45, "vel": Vector2(15, 45), "color": Color("#ffd23c"), "textura": 1, "escala": 1.0, "gravedad": Vector2(0, -35)},
	&"explosion": {"cantidad": 22, "vida": 0.5, "vel": Vector2(45, 145), "color": Color("#ff6a3c"), "textura": 1, "escala": 1.4},
	&"grito": {"cantidad": 16, "vida": 0.4, "vel": Vector2(40, 110), "color": Color("#b8e8ff"), "textura": 1, "escala": 1.2},
	&"gato": {"cantidad": 8, "vida": 0.55, "vel": Vector2(10, 35), "color": Color("#ff9ed2"), "textura": 1, "escala": 1.0, "gravedad": Vector2(0, -40)},
	&"bits": {"cantidad": 8, "vida": 0.35, "vel": Vector2(20, 65), "color": Color("#7cc4ff"), "textura": 2, "escala": 0.95},
	&"datos": {"cantidad": 12, "vida": 0.45, "vel": Vector2(25, 75), "color": Color("#ffd23c"), "textura": 2, "escala": 1.05, "gravedad": Vector2(0, -30)},
	&"xp": {"cantidad": 6, "vida": 0.3, "vel": Vector2(18, 55), "color": Color("#b6ff3c"), "textura": 2, "escala": 0.9},
	&"humo": {"cantidad": 10, "vida": 0.55, "vel": Vector2(10, 35), "color": Color("#8b9bb4"), "textura": 0, "escala": 1.1, "gravedad": Vector2(0, -25)},
}
## Vibración extra del mando para acciones de combate y mundo (complementa DatosControles.VIBRACION).
const VIBRACION_EXTRA: Dictionary[StringName, Array] = {
	&"dash": [0.15, 0.0, 0.06],
	&"habilidad": [0.25, 0.35, 0.12],
	&"golpe_pesado": [0.35, 0.55, 0.14],
	&"disparo_fuerte": [0.2, 0.35, 0.09],
	&"recompensa": [0.2, 0.25, 0.12],
}
## Catálogo completo de recetas de presentación (animación/partículas/luz/sonido/sacudida/vibración) para cada acción.
const CATALOGO_EFECTOS: Dictionary[StringName, Dictionary] = {
	# --- 9 Armas ---
	&"arma_hacha": {"particulas": &"chispas_cian", "luz_color": Color("#29f0ff"), "luz_escala": 1.1, "luz_energia": 0.9, "luz_dur": 0.12},
	&"arma_martillo": {"particulas": &"escombros", "luz_color": Color("#ffb02e"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.2, "sonido": &"onda_choque", "tono": 0.85, "sacudida": 3.5, "sacudida_dur": 0.16, "vibracion": &"golpe_pesado", "onda": true},
	&"arma_guanteletes": {"particulas": &"chispas_cian", "luz_color": Color("#29f0ff"), "luz_escala": 0.9, "luz_energia": 0.8, "luz_dur": 0.1, "pulso": Vector2(1.16, 0.86)},
	&"arma_guanteletes_fuerte": {"particulas": &"critico", "luz_color": Color("#b6ff3c"), "luz_escala": 1.5, "luz_energia": 1.4, "luz_dur": 0.16, "sonido": &"golpe_critico", "sacudida": 2.6, "sacudida_dur": 0.12, "vibracion": &"golpe_pesado", "pulso": Vector2(1.28, 0.76)},
	&"arma_pistola": {"particulas": &"fogonazo", "luz_color": Color("#29f0ff"), "luz_escala": 0.95, "luz_energia": 0.85, "luz_dur": 0.08, "sonido": &"disparo"},
	&"arma_escopeta": {"particulas": &"escopeta", "luz_color": Color("#ffd28a"), "luz_escala": 1.5, "luz_energia": 1.3, "luz_dur": 0.14, "sonido": &"disparo", "tono": 0.78, "sacudida": 2.2, "sacudida_dur": 0.1, "vibracion": &"disparo_fuerte"},
	&"arma_laser": {"particulas": &"rayo", "luz_color": Color("#29f0ff"), "luz_escala": 1.2, "luz_energia": 1.1, "luz_dur": 0.1, "sonido": &"laser_dispara"},
	&"arma_dagas": {"particulas": &"chispas_cian", "luz_color": Color("#29f0ff"), "luz_escala": 0.85, "luz_energia": 0.75, "luz_dur": 0.09, "pulso": Vector2(1.18, 0.85)},
	&"arma_cuchillas": {"particulas": &"chispas_cian", "luz_color": Color("#29f0ff"), "luz_escala": 1.0, "luz_energia": 0.9, "luz_dur": 0.12, "sonido": &"dagas", "tono": 1.15, "pulso": Vector2(1.15, 0.86)},
	&"arma_latigo": {"particulas": &"corrupcion", "luz_color": Color("#c77dff"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.15, "pulso": Vector2(1.22, 0.82)},
	# --- 9 Habilidades + Mina ---
	&"hab_embestida": {"particulas": &"dash", "fx": &"onda", "fx_color": Color("#29f0ff"), "fx_escala": 0.65, "luz_color": Color("#29f0ff"), "luz_escala": 1.6, "luz_energia": 1.4, "luz_dur": 0.22, "sonido": &"habilidad_embestida", "sacudida": 2.5, "sacudida_dur": 0.15, "vibracion": &"habilidad", "pulso": Vector2(1.3, 0.75)},
	&"hab_muro_hielo": {"particulas": &"hielo", "fx": &"hielo", "fx_color": Color("#7cc4ff"), "fx_escala": 1.3, "luz_color": Color("#7cc4ff"), "luz_escala": 1.5, "luz_energia": 1.3, "luz_dur": 0.2, "sonido": &"hielo", "vibracion": &"habilidad", "pulso": Vector2(1.18, 0.84)},
	&"hab_muro_rompe": {"particulas": &"hielo", "fx": &"onda", "fx_color": Color("#7cc4ff"), "fx_escala": 0.9, "luz_color": Color("#7cc4ff"), "luz_escala": 1.6, "luz_energia": 1.4, "luz_dur": 0.2, "sonido": &"escudo_roto", "sacudida": 2.2, "sacudida_dur": 0.14, "onda": true},
	&"hab_grito_guerra": {"particulas": &"grito", "luz_color": Color("#7cc4ff"), "luz_escala": 2.0, "luz_energia": 1.5, "luz_dur": 0.24, "sonido": &"onda_choque", "tono": 1.15, "sacudida": 3.0, "sacudida_dur": 0.18, "vibracion": &"habilidad", "onda": true, "pulso": Vector2(1.26, 0.78)},
	&"hab_fork": {"particulas": &"escopeta", "luz_color": Color("#29f0ff"), "luz_escala": 1.6, "luz_energia": 1.4, "luz_dur": 0.18, "sonido": &"habilidad_forkbomb", "sacudida": 2.5, "sacudida_dur": 0.14, "vibracion": &"habilidad"},
	&"hab_torreta": {"particulas": &"aparicion_aliada", "fx": &"teleport", "fx_color": Color("#29f0ff"), "fx_escala": 0.9, "luz_color": Color("#29f0ff"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.18, "sonido": &"invocar", "tono": 1.2, "vibracion": &"habilidad", "pulso": Vector2(0.86, 1.18)},
	&"hab_torreta_disparo": {"particulas": &"fogonazo", "luz_color": Color("#29f0ff"), "luz_escala": 0.85, "luz_energia": 0.85, "luz_dur": 0.08, "sonido": &"disparo", "tono": 1.22},
	&"hab_ssh": {"particulas": &"dash", "fx": &"teleport", "fx_color": Color("#29f0ff"), "fx_escala": 1.1, "luz_color": Color("#29f0ff"), "luz_escala": 1.6, "luz_energia": 1.4, "luz_dur": 0.2, "sonido": &"teletransporte", "vibracion": &"habilidad"},
	&"hab_ssh_explota": {"particulas": &"explosion", "luz_color": Color("#29f0ff"), "luz_escala": 2.0, "luz_energia": 1.6, "luz_dur": 0.22, "sonido": &"mina_explota", "sacudida": 3.2, "sacudida_dur": 0.16, "vibracion": &"golpe_pesado", "onda": true},
	&"hab_camuflaje": {"particulas": &"camuflaje", "fx": &"teleport", "fx_color": Color("#8a7dff"), "fx_escala": 0.85, "luz_color": Color("#8a7dff"), "luz_escala": 1.4, "luz_energia": 1.1, "luz_dur": 0.2, "sonido": &"habilidad_camuflaje", "vibracion": &"habilidad", "pulso": Vector2(0.82, 1.2)},
	&"hab_senuelo": {"particulas": &"aparicion_aliada", "fx": &"teleport", "fx_color": Color("#29f0ff"), "fx_escala": 0.85, "luz_color": Color("#29f0ff"), "luz_escala": 1.3, "luz_energia": 1.1, "luz_dur": 0.16, "sonido": &"habilidad_camuflaje", "tono": 1.12, "vibracion": &"habilidad", "pulso": Vector2(0.86, 1.16)},
	&"hab_senuelo_explota": {"particulas": &"explosion", "luz_color": Color("#29f0ff"), "luz_escala": 1.9, "luz_energia": 1.5, "luz_dur": 0.2, "sonido": &"mina_explota", "sacudida": 3.0, "sacudida_dur": 0.15, "vibracion": &"golpe_pesado", "onda": true},
	&"hab_cadena_minas": {"particulas": &"chispas_cian", "luz_color": Color("#29f0ff"), "luz_escala": 1.2, "luz_energia": 1.0, "luz_dur": 0.14, "sonido": &"habilidad_camuflaje", "tono": 1.25, "vibracion": &"habilidad", "pulso": Vector2(1.16, 0.86)},
	&"hab_mina_explota": {"particulas": &"explosion", "luz_color": Color("#ff9a3c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.2, "sonido": &"mina_explota", "sacudida": 2.8, "sacudida_dur": 0.15, "vibracion": &"golpe_pesado", "onda": true},
	# --- Acciones del jugador ---
	&"jugador_dash": {"particulas": &"dash", "luz_color": Color("#29f0ff"), "luz_escala": 1.3, "luz_energia": 1.1, "luz_dur": 0.14, "sonido": &"dash", "vibracion": &"dash", "pulso": Vector2(1.26, 0.78)},
	&"jugador_curar": {"particulas": &"curar", "luz_color": Color("#5dff8a"), "luz_escala": 1.3, "luz_energia": 1.1, "luz_dur": 0.2, "sonido": &"recoger_vida", "pulso": Vector2(0.9, 1.15)},
	&"escudo_roto": {"particulas": &"escudo", "fx": &"onda", "fx_color": Color("#29f0ff"), "fx_escala": 0.65, "luz_color": Color("#29f0ff"), "luz_escala": 1.6, "luz_energia": 1.5, "luz_dur": 0.2, "sonido": &"escudo_roto", "sacudida": 2.6, "sacudida_dur": 0.14, "hit_stop": 45.0, "vibracion": &"golpe", "pulso": Vector2(1.22, 0.8)},
	&"escudo_recarga": {"particulas": &"escudo", "luz_color": Color("#29f0ff"), "luz_escala": 1.1, "luz_energia": 0.9, "luz_dur": 0.16, "sonido": &"recoger_bits", "tono": 1.35, "pulso": Vector2(0.9, 1.14)},
	&"jugador_muerte": {"particulas": &"muerte", "fx": &"muerte", "fx_color": Color("#ff3b5c"), "fx_escala": 1.3, "luz_color": Color("#ff3b5c"), "luz_escala": 2.4, "luz_energia": 1.8, "luz_dur": 0.35, "sonido": &"jugador_muerte", "sacudida": 4.0, "sacudida_dur": 0.3, "hit_stop": 90.0, "vibracion": &"jefe", "glitch": 0.25, "aberracion": true, "onda": true},
	&"jugador_revivir": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 1.0, "luz_color": Color("#b6ff3c"), "luz_escala": 2.2, "luz_energia": 1.7, "luz_dur": 0.3, "sonido": &"sinergia", "sacudida": 3.0, "sacudida_dur": 0.2, "vibracion": &"jefe", "onda": true, "pulso": Vector2(0.8, 1.3)},
	&"nivel_subido": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 0.85, "luz_color": Color("#b6ff3c"), "luz_escala": 2.0, "luz_energia": 1.5, "luz_dur": 0.26, "sonido": &"subir_nivel", "vibracion": &"recompensa", "pulso": Vector2(0.85, 1.24)},
	# --- Proyectiles y bloqueos ---
	&"proyectil_pared": {"particulas": &"impacto", "luz_color": Color("#29f0ff"), "luz_escala": 0.65, "luz_energia": 0.7, "luz_dur": 0.08, "sonido": &"golpe_pared"},
	&"proyectil_rebote": {"particulas": &"chispas_cian", "luz_color": Color("#29f0ff"), "luz_escala": 0.8, "luz_energia": 0.9, "luz_dur": 0.1, "sonido": &"golpe_pared", "tono": 1.3},
	&"proyectil_reflejo": {"particulas": &"critico", "fx": &"impacto", "fx_color": Color("#29f0ff"), "fx_escala": 1.0, "luz_color": Color("#29f0ff"), "luz_escala": 1.1, "luz_energia": 1.1, "luz_dur": 0.12, "sonido": &"escudo_roto", "tono": 1.4},
	&"escudo_bloquea": {"particulas": &"escudo", "fx": &"impacto", "fx_color": Color("#ff9a3c"), "fx_escala": 1.0, "luz_color": Color("#ff9a3c"), "luz_escala": 1.1, "luz_energia": 1.0, "luz_dur": 0.12, "sonido": &"golpe_pared", "tono": 1.2},
	# --- Enemigos y élites ---
	&"enemigo_aparece": {"particulas": &"aparicion", "fx": &"teleport", "fx_color": Color("#ff3b5c"), "fx_escala": 1.0, "luz_color": Color("#ff3b5c"), "luz_escala": 1.2, "luz_energia": 1.1, "luz_dur": 0.16, "sonido": &"enemigo_aparece"},
	&"elite_aparece": {"particulas": &"cofre", "fx": &"onda", "fx_color": Color("#ffd23c"), "fx_escala": 0.7, "luz_color": Color("#ffd23c"), "luz_escala": 2.0, "luz_energia": 1.6, "luz_dur": 0.25, "sonido": &"elite_aparece", "sacudida": 2.5, "sacudida_dur": 0.16, "pulso": Vector2(0.8, 1.28)},
	&"enemigo_muerte": {"particulas": &"muerte", "luz_color": Color("#ff3b5c"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.18, "sonido": &"enemigo_muerte"},
	&"enemigo_escaner": {"particulas": &"fogonazo_enemigo", "fx": &"impacto", "fx_color": Color("#ff3b5c"), "fx_escala": 0.9, "luz_color": Color("#ff3b5c"), "luz_escala": 0.9, "luz_energia": 0.85, "luz_dur": 0.1, "sonido": &"tajo", "tono": 1.35, "pulso": Vector2(1.24, 0.8)},
	&"enemigo_centinela": {"particulas": &"fogonazo_enemigo", "luz_color": Color("#ff3b5c"), "luz_escala": 1.0, "luz_energia": 0.95, "luz_dur": 0.1, "sonido": &"disparo_enemigo"},
	&"enemigo_cuarentena_carga": {"particulas": &"dash_enemigo", "luz_color": Color("#ff6b4a"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.18, "sonido": &"habilidad_embestida", "tono": 1.2, "pulso": Vector2(1.3, 0.74)},
	&"enemigo_cuarentena_choque": {"particulas": &"escombros", "fx": &"impacto", "fx_color": Color("#ffd23c"), "fx_escala": 1.3, "luz_color": Color("#ffd23c"), "luz_escala": 1.4, "luz_dur": 0.16, "sonido": &"golpe_pared", "tono": 0.8, "sacudida": 2.2, "sacudida_dur": 0.12, "pulso": Vector2(0.76, 1.28)},
	&"enemigo_gusano_divide": {"particulas": &"aparicion", "fx": &"muerte", "fx_color": Color("#ff9a3c"), "fx_escala": 0.85, "luz_color": Color("#ff9a3c"), "luz_escala": 1.2, "luz_energia": 1.0, "luz_dur": 0.14, "sonido": &"invocar", "tono": 1.35},
	&"enemigo_cortafuegos": {"particulas": &"escombros", "fx": &"onda_martillo", "fx_color": Color("#ff9a3c"), "fx_escala": 0.85, "luz_color": Color("#ff9a3c"), "luz_escala": 1.3, "luz_energia": 1.1, "luz_dur": 0.14, "sonido": &"golpe", "tono": 0.8, "pulso": Vector2(1.22, 0.82)},
	&"enemigo_encriptador": {"particulas": &"fogonazo_enemigo", "luz_color": Color("#ff3bd4"), "luz_escala": 1.3, "luz_energia": 1.1, "luz_dur": 0.14, "sonido": &"disparo_enemigo", "tono": 0.88, "pulso": Vector2(1.18, 0.85)},
	&"enemigo_encriptador_charco": {"particulas": &"hielo", "fx": &"hielo", "fx_color": Color("#7cc4ff"), "fx_escala": 1.2, "luz_color": Color("#7cc4ff"), "luz_escala": 1.2, "luz_energia": 1.0, "luz_dur": 0.16, "sonido": &"hielo", "tono": 0.9},
	&"enemigo_espejo_tp": {"particulas": &"corrupcion", "fx": &"teleport", "fx_color": Color("#ff3bd4"), "fx_escala": 0.95, "luz_color": Color("#ff3bd4"), "luz_escala": 1.3, "luz_energia": 1.1, "luz_dur": 0.15, "sonido": &"teletransporte"},
	&"enemigo_espejo_laser": {"particulas": &"fogonazo_enemigo", "luz_color": Color("#ff3b5c"), "luz_escala": 1.5, "luz_energia": 1.3, "luz_dur": 0.14, "sonido": &"laser_dispara", "pulso": Vector2(1.2, 0.82)},
	&"enemigo_daemon": {"particulas": &"aparicion", "fx": &"teleport", "fx_color": Color("#ffb02e"), "fx_escala": 1.0, "luz_color": Color("#ffb02e"), "luz_escala": 1.5, "luz_energia": 1.2, "luz_dur": 0.2, "sonido": &"invocar", "pulso": Vector2(0.84, 1.2)},
	&"enemigo_guardia": {"particulas": &"escombros", "fx": &"onda", "fx_color": Color("#ff3b5c"), "fx_escala": 1.0, "luz_color": Color("#ff3b5c"), "luz_escala": 1.8, "luz_energia": 1.4, "luz_dur": 0.2, "sonido": &"onda_choque", "sacudida": 3.0, "sacudida_dur": 0.16, "onda": true, "pulso": Vector2(1.28, 0.74)},
	&"enemigo_glitch_salto": {"particulas": &"corrupcion", "luz_color": Color("#ff3b5c"), "luz_escala": 0.85, "luz_energia": 0.8, "luz_dur": 0.1, "sonido": &"glitch", "tono": 1.25},
	&"enemigo_glitch_explota": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color("#ff3b5c"), "fx_escala": 1.0, "luz_color": Color("#ff3b5c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.22, "sonido": &"explosion", "sacudida": 3.0, "sacudida_dur": 0.18, "onda": true},
	&"elite_vampiro": {"particulas": &"curar", "luz_color": Color("#ff3b5c"), "luz_escala": 1.2, "luz_energia": 1.0, "luz_dur": 0.15, "sonido": &"recoger_vida", "tono": 0.72, "pulso": Vector2(0.9, 1.15)},
	# --- 3 Jefes ---
	&"jefe_presentacion": {"particulas": &"aparicion", "fx": &"onda", "fx_color": Color("#ff3b5c"), "fx_escala": 1.4, "luz_color": Color("#ff3b5c"), "luz_escala": 2.6, "luz_energia": 1.8, "luz_dur": 0.3, "sonido": &"jefe_aviso", "sacudida": 3.5, "sacudida_dur": 0.25, "vibracion": &"jefe", "onda": true, "pulso": Vector2(0.84, 1.2)},
	&"jefe_fase": {"particulas": &"explosion", "fx": &"onda", "fx_color": Color("#e8f1ff"), "fx_escala": 1.8, "luz_color": Color("#ff9a3c"), "luz_escala": 2.8, "luz_energia": 1.9, "luz_dur": 0.35, "sonido": &"jefe_fase", "sacudida": 4.0, "sacudida_dur": 0.4, "vibracion": &"jefe_fase", "glitch": 0.25, "onda": true, "pulso": Vector2(0.8, 1.25)},
	&"jefe_furia": {"particulas": &"fuego", "fx": &"onda", "fx_color": Color("#ff3b5c"), "fx_escala": 1.6, "luz_color": Color("#ff3b5c"), "luz_escala": 2.4, "luz_energia": 1.7, "luz_dur": 0.3, "sonido": &"jefe_fase", "tono": 1.15, "sacudida": 4.0, "sacudida_dur": 0.35, "vibracion": &"jefe_fase", "glitch": 0.2},
	&"jefe_muerte": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color("#ffd23c"), "fx_escala": 2.0, "luz_color": Color("#ffd23c"), "luz_escala": 3.2, "luz_energia": 2.0, "luz_dur": 0.45, "sonido": &"jefe_muerte", "sacudida": 4.0, "sacudida_dur": 0.6, "hit_stop": 90.0, "vibracion": &"jefe", "glitch": 0.25, "aberracion": true, "onda": true},
	&"jefe_cerbero_fuego": {"particulas": &"fuego", "fx": &"fuego", "fx_color": Color("#ff9a3c"), "fx_escala": 1.5, "luz_color": Color("#ff9a3c"), "luz_escala": 1.8, "luz_energia": 1.4, "luz_dur": 0.2, "sonido": &"fuego", "tono": 0.85, "pulso": Vector2(1.18, 0.86)},
	&"jefe_cerbero_carga": {"particulas": &"dash_enemigo", "luz_color": Color("#ff9a3c"), "luz_escala": 1.8, "luz_energia": 1.4, "luz_dur": 0.22, "sonido": &"habilidad_embestida", "tono": 0.82, "sacudida": 2.5, "sacudida_dur": 0.14, "pulso": Vector2(1.26, 0.76)},
	&"jefe_archivista_tp": {"particulas": &"corrupcion", "fx": &"teleport", "fx_color": Color("#c49bff"), "fx_escala": 1.4, "luz_color": Color("#c49bff"), "luz_escala": 1.8, "luz_energia": 1.4, "luz_dur": 0.22, "sonido": &"teletransporte", "tono": 0.92},
	&"jefe_archivista_laser": {"particulas": &"fogonazo_enemigo", "luz_color": Color("#c49bff"), "luz_escala": 1.6, "luz_energia": 1.3, "luz_dur": 0.18, "sonido": &"laser_dispara", "tono": 0.9},
	&"jefe_arconte_onda": {"particulas": &"rayo", "fx": &"onda", "fx_color": Color("#ff3b5c"), "fx_escala": 1.3, "luz_color": Color("#ff3b5c"), "luz_escala": 2.0, "luz_energia": 1.5, "luz_dur": 0.22, "sonido": &"onda_choque", "tono": 0.9, "onda": true},
	&"jefe_arconte_expuesto": {"particulas": &"escudo", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 1.5, "luz_color": Color("#b6ff3c"), "luz_escala": 2.4, "luz_energia": 1.7, "luz_dur": 0.3, "sonido": &"escudo_roto", "tono": 0.8, "sacudida": 3.5, "sacudida_dur": 0.25, "glitch": 0.25, "onda": true},
	&"jefe_invocar": {"particulas": &"aparicion", "fx": &"teleport", "fx_color": Color("#ff3b5c"), "fx_escala": 1.3, "luz_color": Color("#ff3b5c"), "luz_escala": 1.8, "luz_energia": 1.4, "luz_dur": 0.22, "sonido": &"invocar", "tono": 0.88},
	# --- 4 Estados (aplicar y acabar) ---
	&"estado_quemado": {"particulas": &"fuego", "fx": &"fuego", "fx_color": Color("#ff9a3c"), "fx_escala": 1.0, "luz_color": Color("#ff9a3c"), "luz_escala": 1.1, "luz_energia": 1.0, "luz_dur": 0.14, "sonido": &"fuego"},
	&"estado_lag": {"particulas": &"hielo", "fx": &"hielo", "fx_color": Color("#7cc4ff"), "fx_escala": 1.0, "luz_color": Color("#7cc4ff"), "luz_escala": 1.1, "luz_energia": 1.0, "luz_dur": 0.14, "sonido": &"hielo"},
	&"estado_congelado": {"particulas": &"hielo", "fx": &"hielo", "fx_color": Color("#aee2ff"), "fx_escala": 1.35, "luz_color": Color("#aee2ff"), "luz_escala": 1.5, "luz_energia": 1.3, "luz_dur": 0.22, "sonido": &"escudo_roto", "tono": 1.35, "pulso": Vector2(0.84, 1.18)},
	&"estado_corrupto": {"particulas": &"corrupcion", "fx": &"corrupcion", "fx_color": Color("#c77dff"), "fx_escala": 1.0, "luz_color": Color("#c77dff"), "luz_escala": 1.1, "luz_energia": 1.0, "luz_dur": 0.14, "sonido": &"corrupcion"},
	&"estado_aturdido": {"particulas": &"aturdido", "fx": &"impacto", "fx_color": Color("#ffd23c"), "fx_escala": 1.1, "luz_color": Color("#ffd23c"), "luz_escala": 1.1, "luz_energia": 1.1, "luz_dur": 0.14, "sonido": &"golpe_critico", "tono": 1.2, "pulso": Vector2(1.22, 0.78)},
	&"estado_quemado_fin": {"particulas": &"humo", "sonido": &"fuego", "tono": 1.3},
	&"estado_lag_fin": {"particulas": &"hielo", "sonido": &"hielo", "tono": 1.25},
	&"estado_corrupto_fin": {"particulas": &"humo", "sonido": &"corrupcion", "tono": 1.3},
	&"estado_aturdido_fin": {"particulas": &"chispas_cian", "pulso": Vector2(0.92, 1.1)},
	# --- Exploits visibles y 8 Sinergias ---
	&"exploit_arco": {"particulas": &"rayo", "luz_color": Color("#64f4ff"), "luz_escala": 1.2, "luz_energia": 1.2, "luz_dur": 0.12, "sonido": &"rayo"},
	&"exploit_tormenta": {"particulas": &"rayo", "fx": &"rayo", "fx_color": Color("#64f4ff"), "fx_escala": 1.15, "luz_color": Color("#64f4ff"), "luz_escala": 1.7, "luz_energia": 1.5, "luz_dur": 0.18, "sonido": &"rayo", "sacudida": 1.8, "sacudida_dur": 0.1},
	&"exploit_dron": {"particulas": &"aparicion_aliada", "fx": &"teleport", "fx_color": Color("#29f0ff"), "fx_escala": 0.7, "luz_color": Color("#29f0ff"), "luz_escala": 1.0, "luz_energia": 0.9, "luz_dur": 0.14, "sonido": &"invocar", "tono": 1.35},
	&"exploit_torreta": {"particulas": &"aparicion_aliada", "fx": &"teleport", "fx_color": Color("#29f0ff"), "fx_escala": 0.8, "luz_color": Color("#29f0ff"), "luz_escala": 1.1, "luz_energia": 1.0, "luz_dur": 0.15, "sonido": &"invocar", "tono": 1.18},
	&"exploit_estela": {"particulas": &"fuego", "luz_color": Color("#ff9a3c"), "luz_escala": 1.2, "luz_energia": 1.0, "luz_dur": 0.14, "sonido": &"fuego", "tono": 1.15},
	&"exploit_dash_golpe": {"particulas": &"impacto", "fx": &"impacto", "fx_color": Color("#29f0ff"), "fx_escala": 1.1, "luz_color": Color("#29f0ff"), "luz_escala": 1.1, "luz_energia": 1.0, "luz_dur": 0.1, "sonido": &"golpe", "tono": 1.18},
	&"exploit_dash_onda": {"particulas": &"rayo", "fx": &"onda", "fx_color": Color("#29f0ff"), "fx_escala": 0.8, "luz_color": Color("#29f0ff"), "luz_escala": 1.6, "luz_energia": 1.3, "luz_dur": 0.18, "sonido": &"onda_choque", "tono": 1.2, "onda": true},
	&"exploit_combustion": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color("#ff9a3c"), "fx_escala": 1.0, "luz_color": Color("#ff9a3c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.2, "sonido": &"explosion", "sacudida": 2.2, "sacudida_dur": 0.12, "onda": true},
	&"exploit_virus": {"particulas": &"corrupcion", "fx": &"onda", "fx_color": Color("#c77dff"), "fx_escala": 0.9, "luz_color": Color("#c77dff"), "luz_escala": 1.5, "luz_energia": 1.2, "luz_dur": 0.18, "sonido": &"corrupcion", "tono": 1.12},
	&"exploit_espinas": {"particulas": &"corrupcion", "fx": &"impacto", "fx_color": Color("#c77dff"), "fx_escala": 1.1, "luz_color": Color("#c77dff"), "luz_escala": 1.1, "luz_energia": 1.0, "luz_dur": 0.12, "sonido": &"corrupcion", "tono": 1.22},
	&"exploit_avalancha": {"particulas": &"hielo", "fx": &"onda_martillo", "fx_color": Color("#7cc4ff"), "fx_escala": 1.05, "luz_color": Color("#7cc4ff"), "luz_escala": 1.5, "luz_energia": 1.3, "luz_dur": 0.16, "sonido": &"onda_choque", "tono": 1.1, "onda": true},
	&"exploit_ejecutar": {"particulas": &"critico", "fx": &"impacto", "fx_color": Color("#ff3b5c"), "fx_escala": 1.4, "luz_color": Color("#ff3b5c"), "luz_escala": 1.6, "luz_energia": 1.5, "luz_dur": 0.16, "sonido": &"golpe_critico", "hit_stop": 70.0, "aberracion": true},
	&"exploit_corazon_frio": {"particulas": &"hielo", "fx": &"onda", "fx_color": Color("#7cc4ff"), "fx_escala": 0.7, "luz_color": Color("#7cc4ff"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.2, "sonido": &"hielo", "tono": 0.88, "pulso": Vector2(0.88, 1.14)},
	&"sinergia_activar": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 0.95, "luz_color": Color("#b6ff3c"), "luz_escala": 2.0, "luz_energia": 1.5, "luz_dur": 0.25, "vibracion": &"recompensa", "pulso": Vector2(0.85, 1.2)},
	&"sinergia_choque_termico": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color("#7cc4ff"), "fx_escala": 1.0, "luz_color": Color("#b6ff3c"), "luz_escala": 1.9, "luz_energia": 1.6, "luz_dur": 0.22, "sonido": &"explosion", "tono": 1.15, "sacudida": 2.6, "sacudida_dur": 0.14, "onda": true},
	&"sinergia_fuga_memoria": {"particulas": &"corrupcion", "fx": &"fuego", "fx_color": Color("#ff9a3c"), "fx_escala": 0.85, "luz_color": Color("#ff9a3c"), "luz_escala": 1.0, "luz_energia": 0.9, "luz_dur": 0.12},
	&"sinergia_superconductor": {"particulas": &"rayo", "luz_color": Color("#7cc4ff"), "luz_escala": 1.4, "luz_energia": 1.4, "luz_dur": 0.14, "sonido": &"rayo", "tono": 1.15},
	&"sinergia_red_malla": {"particulas": &"rayo", "luz_color": Color("#29f0ff"), "luz_escala": 1.3, "luz_energia": 1.2, "luz_dur": 0.14, "sonido": &"rayo", "tono": 1.25},
	&"sinergia_dia_cero": {"particulas": &"corrupcion", "fx": &"impacto", "fx_color": Color("#c77dff"), "fx_escala": 1.3, "luz_color": Color("#c77dff"), "luz_escala": 1.4, "luz_energia": 1.3, "luz_dur": 0.14, "sonido": &"corrupcion", "tono": 1.25},
	&"sinergia_carrera": {"particulas": &"critico", "luz_color": Color("#b6ff3c"), "luz_escala": 1.2, "luz_energia": 1.1, "luz_dur": 0.14, "sonido": &"exploit_elegir", "tono": 1.25, "pulso": Vector2(0.9, 1.12)},
	&"sinergia_disipador": {"particulas": &"fuego", "fx": &"onda", "fx_color": Color("#ff9a3c"), "fx_escala": 0.75, "luz_color": Color("#ff9a3c"), "luz_escala": 1.6, "luz_energia": 1.3, "luz_dur": 0.18, "sonido": &"fuego", "onda": true},
	&"sinergia_enjambre": {"particulas": &"corrupcion", "luz_color": Color("#c77dff"), "luz_escala": 0.9, "luz_energia": 0.8, "luz_dur": 0.1, "sonido": &"corrupcion", "tono": 1.35},
	# --- Recogibles y mundo ---
	&"recoger_xp": {"particulas": &"xp", "luz_color": Color("#b6ff3c"), "luz_escala": 0.8, "luz_energia": 0.7, "luz_dur": 0.09, "sonido": &"recoger_xp"},
	&"recoger_bits": {"particulas": &"bits", "luz_color": Color("#7cc4ff"), "luz_escala": 0.9, "luz_energia": 0.85, "luz_dur": 0.1, "sonido": &"recoger_bits"},
	&"recoger_datos": {"particulas": &"datos", "luz_color": Color("#ffd23c"), "luz_escala": 1.15, "luz_energia": 1.1, "luz_dur": 0.14, "sonido": &"recoger_datos"},
	&"recoger_vida": {"particulas": &"curar", "luz_color": Color("#5dff8a"), "luz_escala": 1.2, "luz_energia": 1.1, "luz_dur": 0.16, "sonido": &"recoger_vida"},
	&"recoger_artefacto": {"particulas": &"cofre", "fx": &"onda", "fx_color": Color("#ffd23c"), "fx_escala": 0.85, "luz_color": Color("#ffd23c"), "luz_escala": 1.9, "luz_energia": 1.5, "luz_dur": 0.25, "sonido": &"recoger_artefacto", "vibracion": &"recompensa"},
	&"recoger_llave": {"particulas": &"cofre", "luz_color": Color("#ffd23c"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.18, "sonido": &"recoger_llave", "vibracion": &"recompensa"},
	&"recoger_fragmento": {"particulas": &"datos", "fx": &"onda", "fx_color": Color("#29f0ff"), "fx_escala": 0.7, "luz_color": Color("#29f0ff"), "luz_escala": 1.6, "luz_energia": 1.3, "luz_dur": 0.2, "sonido": &"recoger_datos", "vibracion": &"recompensa"},
	&"cofre_abrir": {"particulas": &"cofre", "fx": &"onda", "fx_color": Color("#ffd23c"), "fx_escala": 0.75, "luz_color": Color("#ffd23c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.24, "sonido": &"cofre_abre", "vibracion": &"recompensa"},
	&"cofre_cerrado": {"particulas": &"humo", "luz_color": Color("#ff3b5c"), "luz_escala": 1.0, "luz_energia": 0.9, "luz_dur": 0.14, "sonido": &"compra_denegada"},
	&"cofre_trampa": {"particulas": &"explosion", "fx": &"explosion", "fx_color": Color("#ff3b5c"), "fx_escala": 0.9, "luz_color": Color("#ff3b5c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.24, "sonido": &"elite_aparece", "sacudida": 3.0, "sacudida_dur": 0.2, "glitch": 0.18, "vibracion": &"golpe"},
	&"boveda_abrir": {"particulas": &"cofre", "fx": &"onda", "fx_color": Color("#ffd23c"), "fx_escala": 1.0, "luz_color": Color("#ffd23c"), "luz_escala": 2.2, "luz_energia": 1.6, "luz_dur": 0.28, "sonido": &"cofre_abre", "tono": 0.8, "sacudida": 2.2, "sacudida_dur": 0.18, "vibracion": &"recompensa"},
	&"terminal_abrir": {"particulas": &"terminal", "luz_color": Color("#5dff8a"), "luz_escala": 1.4, "luz_energia": 1.1, "luz_dur": 0.18, "sonido": &"menu_aceptar"},
	&"terminal_pulso": {"particulas": &"terminal", "luz_color": Color("#5dff8a"), "luz_escala": 1.2, "luz_energia": 1.0, "luz_dur": 0.15, "sonido": &"dialogo_letra"},
	&"cmd_ls": {"particulas": &"terminal", "fx": &"onda", "fx_color": Color("#5dff8a"), "fx_escala": 1.0, "luz_color": Color("#5dff8a"), "luz_escala": 1.8, "luz_energia": 1.4, "luz_dur": 0.22, "sonido": &"sinergia"},
	&"cmd_sudo": {"particulas": &"cofre", "fx": &"onda", "fx_color": Color("#ffd23c"), "fx_escala": 0.9, "luz_color": Color("#ffd23c"), "luz_escala": 1.7, "luz_energia": 1.4, "luz_dur": 0.22, "sonido": &"recoger_artefacto"},
	&"cmd_rm": {"particulas": &"muerte", "fx": &"impacto", "fx_color": Color("#ff3b5c"), "fx_escala": 1.4, "luz_color": Color("#ff3b5c"), "luz_escala": 1.7, "luz_energia": 1.4, "luz_dur": 0.22, "sonido": &"glitch", "glitch": 0.15},
	&"cmd_cat": {"particulas": &"datos", "fx": &"onda", "fx_color": Color("#29f0ff"), "fx_escala": 0.85, "luz_color": Color("#29f0ff"), "luz_escala": 1.6, "luz_energia": 1.3, "luz_dur": 0.2, "sonido": &"recoger_datos"},
	&"cmd_make": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 0.9, "luz_color": Color("#b6ff3c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.24, "sonido": &"exploit_elegir"},
	&"altar_aceptar": {"particulas": &"corrupcion", "fx": &"onda", "fx_color": Color("#ff3b5c"), "fx_escala": 1.0, "luz_color": Color("#ff3b5c"), "luz_escala": 2.0, "luz_energia": 1.6, "luz_dur": 0.28, "sonido": &"glitch", "sacudida": 3.0, "sacudida_dur": 0.2, "glitch": 0.2, "vibracion": &"golpe"},
	&"altar_rechazar": {"particulas": &"humo", "luz_color": Color("#8b9bb4"), "luz_escala": 1.1, "luz_energia": 0.8, "luz_dur": 0.15, "sonido": &"menu_atras"},
	&"grieta_golpe": {"particulas": &"escombros", "fx": &"impacto", "fx_color": Color("#ffd23c"), "fx_escala": 1.0, "luz_color": Color("#ffd23c"), "luz_escala": 1.2, "luz_energia": 1.0, "luz_dur": 0.12, "sonido": &"golpe_pared", "sacudida": 1.5, "sacudida_dur": 0.08},
	&"grieta_rompe": {"particulas": &"escombros", "fx": &"explosion", "fx_color": Color("#b6ff3c"), "fx_escala": 0.95, "luz_color": Color("#b6ff3c"), "luz_escala": 2.2, "luz_energia": 1.6, "luz_dur": 0.28, "sonido": &"explosion", "sacudida": 3.2, "sacudida_dur": 0.2, "vibracion": &"golpe_pesado", "onda": true},
	&"puerta_abrir": {"particulas": &"puerta", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 0.85, "luz_color": Color("#b6ff3c"), "luz_escala": 1.8, "luz_energia": 1.4, "luz_dur": 0.24, "sonido": &"puerta_abre", "pulso": Vector2(1.16, 0.86)},
	&"puerta_entrar": {"particulas": &"dash", "fx": &"teleport", "fx_color": Color("#29f0ff"), "fx_escala": 1.2, "luz_color": Color("#29f0ff"), "luz_escala": 2.0, "luz_energia": 1.5, "luz_dur": 0.22, "pulso": Vector2(0.75, 1.3)},
	&"tienda_comprar": {"particulas": &"cofre", "luz_color": Color("#ffd23c"), "luz_escala": 1.6, "luz_energia": 1.3, "luz_dur": 0.2, "vibracion": &"recompensa", "pulso": Vector2(0.88, 1.15)},
	&"tienda_sin_bits": {"particulas": &"humo", "sonido": &"compra_denegada"},
	&"peligro_fuego": {"particulas": &"fuego", "fx": &"fuego", "fx_color": Color("#ff9a3c"), "fx_escala": 1.0, "luz_color": Color("#ff9a3c"), "luz_escala": 1.1, "luz_energia": 0.95, "luz_dur": 0.14, "sonido": &"fuego"},
	&"peligro_hielo": {"particulas": &"hielo", "fx": &"hielo", "fx_color": Color("#7cc4ff"), "fx_escala": 1.0, "luz_color": Color("#7cc4ff"), "luz_escala": 1.1, "luz_energia": 0.95, "luz_dur": 0.14, "sonido": &"hielo"},
	&"peligro_laser": {"particulas": &"fogonazo_enemigo", "luz_color": Color("#ff3b5c"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.14, "sonido": &"laser_dispara"},
	&"peligro_explosion": {"particulas": &"explosion", "luz_color": Color("#ff6a3c"), "luz_escala": 1.9, "luz_energia": 1.5, "luz_dur": 0.22, "sonido": &"explosion", "sacudida": 3.0, "sacudida_dur": 0.18, "onda": true},
	&"desafio_inicio": {"particulas": &"aparicion", "fx": &"onda", "fx_color": Color("#ff9a3c"), "fx_escala": 0.9, "luz_color": Color("#ff9a3c"), "luz_escala": 1.8, "luz_energia": 1.4, "luz_dur": 0.22, "sonido": &"jefe_aviso", "tono": 1.25},
	&"desafio_cumplido": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 1.0, "luz_color": Color("#b6ff3c"), "luz_escala": 2.0, "luz_energia": 1.5, "luz_dur": 0.26, "sonido": &"sinergia", "vibracion": &"recompensa"},
	&"desafio_fallado": {"particulas": &"humo", "luz_color": Color("#ff3b5c"), "luz_escala": 1.5, "luz_energia": 1.2, "luz_dur": 0.2, "sonido": &"compra_denegada", "tono": 0.82, "glitch": 0.14},
	&"nodo_golpeado": {"particulas": &"impacto", "fx": &"impacto", "fx_color": Color("#ff3b5c"), "fx_escala": 1.1, "luz_color": Color("#ff3b5c"), "luz_escala": 1.2, "luz_energia": 1.1, "luz_dur": 0.12, "sonido": &"golpe", "pulso": Vector2(1.2, 0.82)},
	&"sala_despejada": {"particulas": &"puerta", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 1.1, "luz_color": Color("#b6ff3c"), "luz_escala": 2.0, "luz_energia": 1.4, "luz_dur": 0.24, "sonido": &"sinergia", "tono": 1.15, "pulso": Vector2(0.9, 1.14)},
	&"evento_abrir": {"particulas": &"datos", "luz_color": Color("#29f0ff"), "luz_escala": 1.4, "luz_energia": 1.2, "luz_dur": 0.18, "sonido": &"dialogo_avanza"},
	&"baldosa_pisar": {"particulas": &"xp", "luz_color": Color("#b6ff3c"), "luz_escala": 1.2, "luz_energia": 1.1, "luz_dur": 0.14, "sonido": &"menu_mover"},
	&"minijuego_exito": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 1.0, "luz_color": Color("#b6ff3c"), "luz_escala": 2.0, "luz_energia": 1.5, "luz_dur": 0.26, "sonido": &"subir_nivel", "vibracion": &"recompensa"},
	&"minijuego_fallo": {"particulas": &"humo", "luz_color": Color("#ff3b5c"), "luz_escala": 1.4, "luz_energia": 1.1, "luz_dur": 0.18, "sonido": &"compra_denegada"},
	# --- Hub ---
	&"hub_hablar": {"particulas": &"chispas_cian", "luz_color": Color("#8fd3ff"), "luz_escala": 1.3, "luz_energia": 1.0, "luz_dur": 0.16, "sonido": &"dialogo_avanza", "pulso": Vector2(1.14, 0.88)},
	&"hub_servicio": {"particulas": &"datos", "luz_color": Color("#ffd23c"), "luz_escala": 1.4, "luz_energia": 1.1, "luz_dur": 0.18, "sonido": &"menu_aceptar", "pulso": Vector2(1.14, 0.88)},
	&"hub_zona_nueva": {"particulas": &"nivel", "fx": &"onda", "fx_color": Color("#b6ff3c"), "fx_escala": 1.2, "luz_color": Color("#b6ff3c"), "luz_escala": 2.2, "luz_energia": 1.5, "luz_dur": 0.28, "sonido": &"sinergia"},
	&"hub_gato": {"particulas": &"gato", "luz_color": Color("#ff9ed2"), "luz_escala": 1.2, "luz_energia": 1.0, "luz_dur": 0.18, "sonido": &"recoger_vida", "tono": 1.45, "pulso": Vector2(1.24, 0.78)},
	&"hub_sobrecarga_on": {"particulas": &"fuego", "fx": &"onda", "fx_color": Color("#ff3b5c"), "fx_escala": 0.9, "luz_color": Color("#ff3b5c"), "luz_escala": 1.8, "luz_energia": 1.5, "luz_dur": 0.24, "sonido": &"jefe_aviso", "tono": 1.2, "sacudida": 2.5, "sacudida_dur": 0.16, "glitch": 0.15, "pulso": Vector2(0.86, 1.18)},
	&"hub_sobrecarga_off": {"particulas": &"humo", "luz_color": Color("#7cc4ff"), "luz_escala": 1.2, "luz_energia": 0.9, "luz_dur": 0.16, "sonido": &"menu_atras", "pulso": Vector2(1.12, 0.9)},
	&"hub_sala_dev": {"particulas": &"nivel", "fx": &"explosion", "fx_color": Color("#b6ff3c"), "fx_escala": 1.0, "luz_color": Color("#b6ff3c"), "luz_escala": 2.2, "luz_energia": 1.6, "luz_dur": 0.3, "sonido": &"sinergia", "sacudida": 3.0, "sacudida_dur": 0.2, "onda": true},
}
## Chispas que suben alrededor de los jefes (persistentes).
const AURA_JEFE_RADIO: float = 26.0
const AURA_JEFE_CANTIDAD: int = 24
const AURA_JEFE_VIDA: float = 1.4
## Radio del aura dorada de los élites (fase 7A1).
const AURA_ELITE_RADIO: float = 10.0
## Precalentado de cada sala (src/arte/precalentar.gd, fase 6): fotogramas que se dibuja la muestra de verdad bajo su
## velo negro (capa por encima de todo), fundido del velo al acabar, figuras con el material de entidad y, la primera
## vez, glifos de la fuente en estos tamaños y contornos.
const PRECALENTAR_FOTOGRAMAS: int = 4
const PRECALENTAR_CAPA: int = 120
const PRECALENTAR_FUNDIDO: float = 0.12
const PRECALENTAR_FIGURAS: Array[StringName] = [&"escaner", &"centinela", &"cuarentena", &"gusano", &"gusanito", &"cortafuegos",
	&"encriptador", &"espejo", &"daemon", &"guardia_kernel", &"glitch", &"cerbero_1", &"archivista", &"arconte",
	&"null_rompehielos", &"null_script_kiddie", &"null_rootkit", &"null_artillera", &"null_ping", &"null_geometra", &"null_overflow",
	&"null_daemonista", &"null_daemonista_enjambre", &"null_phreaker", &"null_phreaker_diapason", &"proceso", &"proceso_kamikaze", &"proxy"]
const PRECALENTAR_TAMANOS: Array[int] = [9, 12, 13, 14, 15, 16, 17, 22, 24, 34]
const PRECALENTAR_CONTORNOS: Array[int] = [0, 2, 4, 5]
const PRECALENTAR_GLIFOS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 áéíóúüñÁÉÍÓÚÜÑ¿¡.,:;!?%+-·/()[]'\"…→←↑↓×"
const PRECALENTAR_FX: Array[StringName] = [&"impacto", &"explosion", &"muerte", &"tajo", &"dagas", &"teleport", &"aviso", &"onda",
	&"rayo", &"fuego", &"hielo", &"corrupcion", &"onda_martillo", &"golpe_guantelete", &"golpe_guantelete_fuerte",
	&"fogonazo_escopeta", &"latigo", &"grito", &"marca_ssh",
	&"onda_modem", &"tono_2600", &"anillo_diapason", &"explosion_proceso", &"marca_daemon", &"sierra_procesos"]
## Bits que flotan por la sala (uno por cada AMBIENTE_TILES casillas, como mucho AMBIENTE_MAX).
const AMBIENTE_TILES: int = 24
const AMBIENTE_MAX: int = 48
const AMBIENTE_VIDA: float = 4.0
## Estela del dash: copias del sprite que se desvanecen.
const ESTELA_COPIAS: int = 3
const ESTELA_DURACION: float = 0.18

## Interfaz.
const FUENTES_MONO: PackedStringArray = ["Cascadia Mono", "Consolas", "DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"]
const UI_ESCALA: int = 3
const ICONO_HUD: int = 32
const ICONO_TECLA: int = 32
const RETICULA_ESCALA: int = 2
## Iconos de control por acción: teclado/ratón y mando ("tecla:CLAVE" = tecla vacía con el texto de CLAVE encima).
const CONTROLES: Dictionary[StringName, Dictionary] = {
	&"atacar": {"teclado": "raton_izq", "mando": "mando_rt", "texto": "TECLA_ATACAR"},
	&"habilidad": {"teclado": "raton_der", "mando": "mando_lt", "texto": "TECLA_HABILIDAD"},
	&"dash": {"teclado": "tecla:TECLA_LETRA_ESPACIO", "mando": "mando_a", "texto": "TECLA_DASH"},
	&"interactuar": {"teclado": "tecla:TECLA_LETRA_E", "mando": "mando_x", "texto": "TECLA_USAR"},
	&"mapa": {"teclado": "tecla:TECLA_LETRA_TAB", "mando": "tecla:TECLA_LETRA_SELECT", "texto": "TECLA_MAPA"},
	&"pausa": {"teclado": "tecla:TECLA_LETRA_ESC", "mando": "mando_start", "texto": "TECLA_PAUSA"},
}
## Tamaños de las barras de la HUD (múltiplos del arte: vida 64×8, XP 128×6, jefe 168×14).
const BARRA_VIDA: Vector2 = Vector2(256, 32)
const BARRA_XP: Vector2 = Vector2(256, 12)
const BARRA_JEFE: Vector2 = Vector2(504, 42)
## HUD en paneles (fase 4B): margen a los bordes, escala del 9-patch, opacidad del panel, ancho de la columna central,
## lado de los iconos de habilidad/dash, tamaño del minimapa y barra de XP junto al nivel.
const HUD_MARGEN: int = 16
const HUD_PANEL_ESCALA: int = 2
const HUD_PANEL_ALFA: float = 0.88
const HUD_CENTRO_ANCHO: float = 560.0
const HUD_ACCION: float = 48.0
## Tecla o botón en la esquina del icono de habilidad/dash (fase 6) y carteles apilados (arriba y alto de cada uno).
const HUD_TECLA_ACCION: float = 24.0
const CARTEL_ARRIBA: float = 150.0
const CARTEL_ALTO: float = 48.0
const HUD_MINIMAPA: Vector2 = Vector2(200, 80)
const HUD_MINIMAPA_AMPLIADO: Vector2 = Vector2(360, 150)
const HUD_OLEADA_ALFA: float = 0.75
const BARRA_XP_HUD: Vector2 = Vector2(186, 12)
## Ayuda de teclas: solo en el hub y en la primera sala; se desvanece al despejarla o pasados estos segundos.
const AYUDA_SEGUNDOS: float = 25.0
const AYUDA_FUNDIDO: float = 0.6
## Paneles de menú (fase 4B): título más grande, aire entre filas y ancho fijo de tarjetas de exploit y tienda.
const PANEL_TITULO: int = 24
const PANEL_SEPARACION: int = 8
## Pulido v2.2: pestaña activa de una fila de pestañas (Archivo): relleno claro con tinta oscura y esquinas. El foco es
## solo el marco cian del botón, así que la activa se distingue siempre de la enfocada.
const PESTANA_ACTIVA_FONDO: Color = Color("#29f0ff")
const PESTANA_ACTIVA_TINTA: Color = Color("#0c1018")
const PESTANA_ACTIVA_RADIO: int = 4
const PESTANA_ACTIVA_MARGEN: float = 6.0
const TARJETA_ANCHO: float = 640.0
## Fase 6: los 9-patch se dibujan a esta escala entera (antes a 1:1: un hilo fino). Las piezas con dibujo en el centro
## se repiten en vez de estirarse: id → (horizontal, vertical), 1 = mosaico.
const UI_PIXEL: int = 2
const NINE_PATCH_MOSAICO: Dictionary[StringName, Vector2i] = {&"panel_mapa": Vector2i(1, 1), &"marco_pagina_archivo": Vector2i(0, 1)}
## Tarjetas de exploit verticales: el arte (64×88) a esta escala, ancho fijo (nunca se estira a lo ancho), solo se estira
## la franja lisa del cuerpo (filas TARJETA_FRANJA.x..y-1, iguales en las tres rarezas) y margen interior en píxeles del arte.
const TARJETA_ESCALA: int = 3
const TARJETA_FRANJA: Vector2i = Vector2i(48, 78)
const TARJETA_MARGEN: float = 6.0
## Icono de la tarjeta (32 px) a esta escala, centrado en su hueco; separación entre tarjetas y animación de entrada.
const TARJETA_ICONO_ESCALA: int = 2
const TARJETA_SEPARACION: int = 20
const TARJETA_ENTRADA: float = 0.28
const TARJETA_ENTRADA_RETARDO: float = 0.07
const TARJETA_FOCO_ESCALA: float = 1.06
## Menú principal (fase 6): columna de botones abajo a la izquierda (margen desde el borde), ancho, entrada, brillo de la
## portada (multiplicador HDR: la imagen es muy oscura), logo arriba a la izquierda y duración del aviso de guardado.
const MENU_MARGEN: Vector2i = Vector2i(64, 56)
const MENU_ANCHO: float = 300.0
const MENU_ENTRADA: float = 0.35
const PORTADA_BRILLO: float = 2.4
const LOGO_ESCALA: float = 1.5
const LOGO_ARRIBA: float = 40.0
const AVISO_GUARDADO: float = 1.2
## Opciones: ancho de la columna de nombres y de los controles, y alto de la lista de teclas (con desplazamiento).
const OPCIONES_NOMBRE: float = 300.0
const OPCIONES_CONTROL: float = 280.0
const OPCIONES_LISTA: Vector2 = Vector2(640, 420)
## V2-5: alto fijo (con desplazamiento) de la tabla de récords del Arcade en su pantalla y en la de fin: con el top 10
## lleno, el «¡NUEVO RÉCORD!» y varios logros, los botones siguen dentro de 1280×720.
const ARCADE_TABLA: Vector2 = Vector2(640, 170)
const ARCADE_TABLA_FIN: Vector2 = Vector2(640, 150)
## Retrato: alterna la variante "habla" mientras se escribe la línea.
const RETRATO_HABLA: float = 0.14
## Interfaz y ambiente (fase 7A2): entradas/salidas de menús, HUD vivo, transiciones y cartel de zona.
const PANEL_ENTRADA: float = 0.22
const PANEL_SALIDA: float = 0.14
const VIDA_BAJA_UMBRAL: float = 0.30
const BARRA_RASTRO_ESPERA: float = 0.18
const BARRA_RASTRO_VEL: float = 1.8
const CARTEL_ZONA_DUR: float = 2.0
const TARJETA_ELEGIDA_DUR: float = 0.24
const MAPA_REVELADO_DUR: float = 0.55
const MUERTE_TECLEO: float = 0.045

## Modo de rendimiento (`-- --perf`).
const PERF_SEGUNDOS: float = 60.0
const PERF_SEGUNDOS_HEADLESS: float = 2.0
const PERF_RUTA: String = "res://logs/perf.json"
## Fotogramas tras entrar en una sala que se cuentan como carga (tapados por el fundido), no para el 1 %.
## Nunca menos que PRECALENTAR_FOTOGRAMAS (B-026: el último fotograma del precalentado ensuciaba el 1 %).
const PERF_FOTOGRAMAS_CARGA: int = PRECALENTAR_FOTOGRAMAS
## Fase 6: cuántos peores fotogramas van al informe y cada cuánto (s) recalcula el bot su tarea durante la medida.
const PERF_PEORES: int = 10
## Enemigos que pueden nacer en un mismo fotograma de física (el resto de la oleada espera al siguiente).
const APARICIONES_POR_FOTOGRAMA: int = 2
const PERF_REPLANIFICAR: float = 0.25

## Modo de capturas (fase 4B, `-- --perf --escena=...`; tools/capturas.sh las saca todas).
const ESCENAS_CAPTURA: Array[String] = ["menu", "hub", "sala", "jefe", "mapa", "exploit", "tienda", "dialogo", "pausa",
	"muerte", "arbol", "archivo", "selector", "cinematica_intro", "final_a", "final_b", "opciones", "teclas", "victoria", "creditos",
	# V2-5: la arena del Infinito (con --oleada=N).
	"arcade",
	# V2.2: Opciones > Gráficos y Opciones > Pantalla (brillo, gamma y patrón de referencia).
	"graficos", "pantalla_opciones",
	# V2.1: apartado «Código» de Opciones, cinemática de activación y sala con mando (retícula del stick derecho).
	"codigo", "cine_root", "mando",
	# V2.2: desactivación del código en vivo (animación en reversa).
	"cine_root_fuera",
	# V2.2: final verdadero (con todos los personajes y la variante de los 24 fragmentos) y su poscréditos.
	"final_c", "poscreditos",
	# V2.2: pantalla de créditos del menú principal (desplazable, con Licencias y versión).
	"creditos_menu",
	# V2.3: pantalla de selección de partida (ranuras de guardado) con ranuras de muestra.
	"ranuras",
	# V2.2: minimapa de la HUD a la vista en una sala de combate.
	"minimapa",
	# V2.4: escenario de estrés de dash seguido durante 60 s con 20-40 enemigos.
	"estres_dash"]
## V2.4: parámetros de la prueba de estrés de dash (`--escena=estres_dash`).
const ESTRES_DURACION: float = 60.0
const ESTRES_ENEMIGOS: int = 30
const ESTRES_DASH_CADA: float = 0.28
const ESTRES_TIRONES_MS: float = 33.33
## V2.1: inclinación del stick derecho en la escena de captura «mando».
const CAPTURA_STICK: Vector2 = Vector2(0.8, -0.55)
const CAPTURA_SEGUNDOS: float = 8.0
const CAPTURA_PRIMERA: float = 1.5
const CAPTURA_CADA_MIN: float = 0.05
## Ofertas de la escena "exploit" si la partida no generó ninguna.
const CAPTURA_EXPLOITS: Array[StringName] = [&"overclock", &"ojo_critico", &"firewall_personal"]

# --- V2-pulido ---
## Lado (px de pantalla) de los iconos de módulo en el rótulo del arma de la HUD.
const HUD_ICONO_MODULO: int = 14
## Margen (px de pantalla) que todo rótulo del mundo deja alrededor de los paneles de la HUD.
const HUD_MARGEN_ROTULOS: float = 8.0
## V2.5 (B4): separación entre filas de un panel de la HUD y relleno vertical (arriba + abajo) del 9-patch del panel;
## con ellos DatosZonas.alto_hud_arriba calcula lo que ocupa el panel de acciones (test_puertas_hud lo contrasta).
const HUD_PANEL_SEPARACION: int = 4
const HUD_PANEL_RELLENO_Y: float = 16.0
## V2.5 (B4): opacidad de un panel de la HUD con una puerta abierta o el jugador debajo, y velocidad del fundido.
const HUD_ATENUADO_ALFA: float = 0.2
const HUD_ATENUADO_VELOCIDAD: float = 5.0
## Caja del jugador (px del mundo, con el pie en su posición) que no debe quedar bajo un panel de la HUD.
const HUD_CAJA_JUGADOR: Vector2 = Vector2(16, 24)
## Velocidad (alfa por segundo) del fundido del rótulo de una puerta que queda bajo la HUD por los dos lados.
const ROTULO_FUNDIDO: float = 6.0
## Cartel de bienvenida del Sótano: ancho máximo (px del mundo, ya con su escala) antes de partir líneas y holgura
## con el tablero y los interactuables cercanos.
## Pulido v2.2: 96 (antes 112) para que quepa centrado bajo el tablero, entre ECO y el Armario; con 112 rozaba el
## Armario, saltaba encima del tablero y quedaba pegado al rótulo de zona de la HUD y sobre el arco de la entrada.
const CARTEL_HUB_ANCHO: float = 96.0
## Ancho máximo del aviso de una entrada sellada del Sótano (px del mundo): el de siempre.
const CARTEL_SELLADA_ANCHO: float = 112.0
const CARTEL_HUB_HOLGURA: float = 3.0
## Panel de comparación de armas (pantalla): ancho, borde de arriba, separación entre columnas e icono de módulo.
const COMPARACION_ANCHO: float = 900.0
const COMPARACION_ARRIBA: float = 40.0
const COMPARACION_SEPARACION: int = 28
const COMPARACION_ICONO: int = 32



static func categoria_logro(logro: Dictionary) -> String:
	var condicion: String = String(logro.get("si", ""))
	if condicion == "contador":
		condicion = String(logro.get("clave", ""))
	return CATEGORIAS_LOGRO.get(condicion, "combate")


## Color HDR para self_modulate (avisos, peligros): multiplica el RGB y deja el alfa.
static func hdr(factor: float) -> Color:
	return Color(factor, factor, factor, 1.0)
