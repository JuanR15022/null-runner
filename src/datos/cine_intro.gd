class_name DatosCineIntro
extends RefCounted

## V2.3: números de la cinemática inicial (GuionesCine.intro, docs/GUION.md §1): colocación de los actores, planos de
## cámara, duración de cada tramo y medidas de sus decorados (EscenarioCine «sala_datos», «barrera» y «caida»).

# --- Sala de datos (acto 1) ---
## Altura del horizonte del suelo, columnas de memoria al fondo (cuántas, ancho total, alto mínimo y máximo, ancho de
## cada una y alto de una celda).
const SALA_HORIZONTE: float = 16.0
const SALA_COLUMNAS: int = 13
const SALA_ANCHO: float = 380.0
const SALA_ALTO: Vector2 = Vector2(62.0, 92.0)
const SALA_COLUMNA_ANCHO: float = 15.0
const SALA_CELDA: float = 6.5
## Dónde están NULL, los dos procesos viejos, BIT y el firewall que los separa.
const POS_NULL: Vector2 = Vector2(-84.0, 50.0)
const POS_VIEJO_1: Vector2 = Vector2(-44.0, 40.0)
const POS_VIEJO_2: Vector2 = Vector2(-6.0, 58.0)
const POS_BIT: Vector2 = Vector2(46.0, 48.0)
const POS_FIREWALL: Vector2 = Vector2(-70.0, 48.0)
## Firewall que cae entre los dos (EscenarioCine «barrera»): alto, ancho y segundos que tarda en caer.
const BARRERA_ALTO: float = 150.0
const BARRERA_ANCHO: float = 7.0
const BARRERA_CAIDA: float = 0.22
## Plano general, plano de trabajo y primer plano de BIT (posición y zoom).
const PLANO_GENERAL: Vector3 = Vector3(0.0, 4.0, 2.3)
const PLANO_TRABAJO: Vector3 = Vector3(-20.0, 34.0, 3.0)
const PLANO_BIT: Vector3 = Vector3(40.0, 46.0, 5.0)
## Fracción de celdas encendidas al empezar y tras cada borrado.
const ENCENDIDAS: Array[float] = [1.0, 0.86, 0.72]

# --- Caída (acto 3) ---
const CAIDA_ANCHO: float = 460.0
const CAIDA_ALTO: float = 300.0
const CAIDA_VETAS: int = 30
const CAIDA_VELOCIDAD: float = 420.0
const CAIDA_LETRA: int = 10
## Dónde empieza el nombre de cada capa (x; cabe en el plano de la caída). El ancho de la franja es CAIDA_ANCHO.
const CAIDA_ROTULO_X: float = -190.0
## Segundos que dura la caída y vueltas que da NULL.
const CAIDA_DURACION: float = 3.8
const CAIDA_VUELTAS: float = 1.5

# --- Sótano (acto 4) ---
const POS_NULL_SOTANO: Vector2 = Vector2(-22.0, 36.0)
const POS_ECO: Vector2 = Vector2(22.0, 30.0)
const POS_GC: Vector2 = Vector2(118.0, 44.0)
const PLANO_SOTANO: Vector3 = Vector3(0.0, 12.0, 3.2)
const PLANO_ECO: Vector3 = Vector3(10.0, 28.0, 4.2)
## Segundos del cartel final (título y lema).
const ROTULO: float = 4.2
