class_name EscenarioCine
extends Node2D

## V2.2: decorado de las cinemáticas de final y del poscréditos, dibujado por código (sin assets). Lo crea Cinematica con
## el paso "escenario" y lo anima con "escenario_animar" (tweens sobre estas propiedades). Tipos:
## - nucleo: la sala del trono (la Malla al fondo con sus luces, compuertas, suelo en perspectiva y el haz; el trono es
##   el sprite «trono», un actor). grieta: la grieta que lo parte (delante del sprite).
## - sotano: el Sótano (farolillos que se encienden o se apagan y suelo cálido).
## - mosaico: la red de TESELA (1.204 teselas; la Malla es una de ellas) y una copia que abre los ojos.
## - gc: la silueta de la presencia que recoge lo borrado (un manto y una sola rendija de luz).
## V2.3 (intro): sala_datos, la sala fría donde NULL borra (columnas de memoria con sus recuerdos encendidos; `mezcla`
## las pone en el tono de alarma), y caida, el hueco de la red por el que cae (vetas que suben y las tres capas de la
## Malla que pasan con su nombre: `presencia` es el avance de la caída, 0..1), y barrera, el firewall que cae entre
## NULL y BIT (`abierto` = cuánto ha bajado).
## Sin pantalla no redibuja; sin «glitch y destellos» no parpadea.

var tipo: StringName = &"nucleo"
var tono: Color = Color("#29f0ff")
## Luz general del decorado (0..1).
var luz: float = 1.0:
	set(valor):
		luz = valor
		queue_redraw()
## Compuertas del Núcleo (0 cerradas, 1 abiertas).
var abierto: float = 0.0:
	set(valor):
		abierto = valor
		queue_redraw()
## Fracción de luces encendidas (la Malla del fondo o los farolillos del Sótano).
var encendidas: float = 0.0:
	set(valor):
		encendidas = valor
		queue_redraw()
## Trono partido (0..1) y haz de luz sobre él (0..1).
var grieta: float = 0.0:
	set(valor):
		grieta = valor
		queue_redraw()
var haz: float = 0.0:
	set(valor):
		haz = valor
		queue_redraw()
## Presencia de gc (alfa de la silueta) o, en el mosaico, la copia que abre los ojos (0..1).
var presencia: float = 0.0:
	set(valor):
		presencia = valor
		queue_redraw()
## Segundo color de la Malla (luces de otro tono mezcladas: final C).
var tono_b: Color = Color("#ffb13c")
var mezcla: float = 0.0:
	set(valor):
		mezcla = valor
		queue_redraw()

var _t: float = 0.0
var _pantalla: bool = true


func _ready() -> void:
	_pantalla = DisplayServer.get_name() != "headless"
	set_process(_pantalla)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Valor pseudoaleatorio estable 0..1 por índice (el mismo dibujo en cada fotograma, sin tocar el azar del juego).
static func azar(i: int) -> float:
	return float(absi(hash(i * 7919 + 13)) % 1000) / 1000.0


## Centro de una tesela del mosaico (coordenadas locales).
static func centro_tesela(indice: int) -> Vector2:
	var paso: float = DatosFinales.MOSAICO_LADO + DatosFinales.MOSAICO_HUECO
	var columnas: int = DatosFinales.MOSAICO_COLUMNAS
	var origen: Vector2 = -Vector2(columnas, DatosFinales.MOSAICO_FILAS) * paso * 0.5
	return origen + Vector2(indice % columnas, floorf(float(indice) / columnas)) * paso + Vector2.ONE * DatosFinales.MOSAICO_LADO * 0.5


func _parpadeo(velocidad: float, fase: float) -> float:
	if not Efectos.destellos():
		return 1.0
	return 0.75 + 0.25 * sin(_t * velocidad + fase)


func _draw() -> void:
	if not _pantalla:
		return
	match tipo:
		&"nucleo":
			_malla(Rect2(-150, -100, 300, 56))
			_compuertas()
			_suelo(Color(tono, 0.14 * luz))
			_haz(Vector2(0, -24))
		&"grieta":
			_grieta()
		&"sotano":
			_suelo(Color("#ffb13c", 0.10 * luz))
			_farolillos()
		&"mosaico":
			_mosaico()
		&"gc":
			_gc()
		&"sala_datos":
			_sala_datos()
		&"caida":
			_caida()
		&"barrera":
			_barrera()


## La Malla al fondo: nodos unidos por líneas; los encendidos brillan (con `mezcla`, parte en el segundo tono).
func _malla(zona: Rect2) -> void:
	var columnas: int = 16
	var filas: int = 5
	var paso: Vector2 = Vector2(zona.size.x / (columnas - 1), zona.size.y / (filas - 1))
	for f: int in range(filas):
		for c: int in range(columnas):
			var punto: Vector2 = zona.position + Vector2(c, f) * paso + Vector2(0.0, 3.0 * sin(c * 0.7 + f))
			if c < columnas - 1:
				draw_line(punto, punto + Vector2(paso.x, 0.0), Color(tono, 0.08 * luz), 1.0)
			if f < filas - 1:
				draw_line(punto, punto + Vector2(0.0, paso.y), Color(tono, 0.06 * luz), 1.0)
			var i: int = f * columnas + c
			var encendido: bool = azar(i) < encendidas
			if encendido:
				var color: Color = tono_b if azar(i + 500) < mezcla else tono
				var brillo: float = _parpadeo(3.0 + azar(i) * 4.0, i)
				draw_circle(punto, 3.2, Color(color, 0.18 * brillo * luz))
				draw_circle(punto, 1.4, Color(color.r * 1.6, color.g * 1.6, color.b * 1.6, brillo * luz))
			else:
				draw_circle(punto, 1.0, Color(0.2, 0.22, 0.3, 0.6 * luz))


## Dos hojas que se abren desde el centro; detrás, luz cálida.
func _compuertas() -> void:
	var alto: Rect2 = Rect2(-110, -64, 220, 80)
	var hueco: float = alto.size.x * 0.5 * abierto
	if abierto > 0.0:
		draw_rect(Rect2(-hueco, alto.position.y, hueco * 2.0, alto.size.y), Color(tono_b, 0.12 * abierto * luz))
	var oscuro: Color = Color(0.05, 0.06, 0.09, 0.92)
	var izquierda: Rect2 = Rect2(alto.position.x, alto.position.y, alto.size.x * 0.5 - hueco, alto.size.y)
	var derecha: Rect2 = Rect2(hueco, alto.position.y, alto.size.x * 0.5 - hueco, alto.size.y)
	for hoja: Rect2 in [izquierda, derecha]:
		if hoja.size.x <= 0.5:
			continue
		draw_rect(hoja, oscuro)
		draw_rect(hoja, Color(tono, 0.35 * luz), false, 1.0)
		for k: int in range(1, 4):
			var y: float = hoja.position.y + hoja.size.y * k / 4.0
			draw_line(Vector2(hoja.position.x + 3.0, y), Vector2(hoja.end.x - 3.0, y), Color(tono, 0.12 * luz), 1.0)


## Suelo en perspectiva: líneas horizontales cada vez más separadas y radios hacia el horizonte.
func _suelo(color: Color) -> void:
	var horizonte: float = 16.0
	for k: int in range(9):
		var y: float = horizonte + pow(k / 8.0, 1.8) * 90.0
		draw_line(Vector2(-220, y), Vector2(220, y), color, 1.0)
	for k: int in range(-8, 9):
		draw_line(Vector2(k * 6.0, horizonte), Vector2(k * 40.0, horizonte + 90.0), color, 1.0)


## Haz de luz que cae sobre el trono (el trono es el sprite «trono», un actor; este haz va detrás).
func _haz(base: Vector2) -> void:
	if haz <= 0.0:
		return
	draw_rect(Rect2(base.x - 16.0 * haz, base.y - 140.0, 32.0 * haz, 160.0), Color(tono, 0.10 * haz))
	draw_rect(Rect2(base.x - 3.0 * haz, base.y - 140.0, 6.0 * haz, 160.0), Color(2.0, 1.9, 1.6, 0.7 * haz))


## Grieta que parte el trono (decorado delante del sprite): zigzag de luz y esquirlas.
func _grieta() -> void:
	if grieta <= 0.0:
		return
	var puntos: PackedVector2Array = PackedVector2Array()
	for k: int in range(8):
		puntos.append(Vector2((3.0 if k % 2 == 0 else -3.0) * grieta, -14.0 + k * 4.0))
	draw_polyline(puntos, Color(tono.r * 2.0, tono.g * 2.0, tono.b * 2.0, grieta), 1.5)
	for k: int in range(6):
		var salida: Vector2 = Vector2.from_angle(azar(k + 90) * TAU) * (6.0 + 14.0 * grieta * azar(k + 7))
		draw_rect(Rect2(salida, Vector2(1.5, 1.5)), Color(tono, grieta * 0.8))


## Farolillos del Sótano: los encendidos dan luz cálida; los apagados son un punto gris.
func _farolillos() -> void:
	for k: int in range(11):
		var punto: Vector2 = Vector2(-150.0 + k * 30.0, -60.0 + 6.0 * sin(k * 1.3))
		draw_line(punto + Vector2(0, -30), punto, Color(0.3, 0.25, 0.2, 0.6 * luz), 1.0)
		if azar(k + 40) < encendidas:
			var brillo: float = _parpadeo(2.0 + azar(k), k)
			draw_circle(punto, 9.0, Color(tono, 0.12 * brillo * luz))
			draw_circle(punto, 2.6, Color(tono.r * 1.5, tono.g * 1.5, tono.b * 1.5, brillo * luz))
		else:
			draw_circle(punto, 2.0, Color(0.25, 0.25, 0.3, 0.7 * luz))


## Mosaico de TESELA: 1.204 teselas apagadas o rojas; la de la Malla, cian; una lejana abre un ojo cian (`presencia`).
func _mosaico() -> void:
	var lado: float = DatosFinales.MOSAICO_LADO
	var total: int = DatosFinales.MOSAICO_COLUMNAS * DatosFinales.MOSAICO_FILAS
	for i: int in range(total):
		var centro: Vector2 = centro_tesela(i)
		var rect: Rect2 = Rect2(centro - Vector2.ONE * lado * 0.5, Vector2.ONE * lado)
		if i == DatosFinales.MOSAICO_MALLA:
			draw_rect(rect.grow(1.0), Color(tono, 0.35 * luz))
			draw_rect(rect, Color(tono.r * 1.4, tono.g * 1.4, tono.b * 1.4, luz))
			continue
		var r: float = azar(i)
		var color: Color = Color(0.16, 0.08, 0.22) if r < 0.7 else Color(0.45, 0.06, 0.12)
		if r > 0.93:
			color = color.lerp(Color(0.9, 0.12, 0.2), 0.5 * _parpadeo(1.5 + r, i))
		draw_rect(rect, Color(color, luz))
	if presencia > 0.0:
		var ojo: Vector2 = centro_tesela(DatosFinales.MOSAICO_OJO)
		draw_rect(Rect2(ojo - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), Color(0.02, 0.02, 0.04, 1.0))
		draw_rect(Rect2(ojo - Vector2(2.4, 0.9 * presencia), Vector2(4.8, 1.8 * presencia)), Color(tono.r * 1.8, tono.g * 1.8, tono.b * 1.8, presencia))
		draw_circle(ojo, 5.0 * presencia, Color(tono, 0.15 * presencia))


## gc: un manto alto y oscuro con contorno violeta y una sola rendija de luz a la altura de los ojos.
func _gc() -> void:
	if presencia <= 0.0:
		return
	var alfa: float = presencia * _parpadeo(9.0, 0.0)
	var manto: PackedVector2Array = PackedVector2Array([Vector2(0, -46), Vector2(9, -38), Vector2(13, 10), Vector2(-13, 10), Vector2(-9, -38)])
	draw_colored_polygon(manto, Color(0.03, 0.02, 0.06, 0.9 * alfa))
	draw_polyline(manto + PackedVector2Array([manto[0]]), Color(tono, 0.8 * alfa), 1.0)
	draw_rect(Rect2(-5, -33, 10, 1.6), Color(tono.r * 2.0, tono.g * 2.0, tono.b * 2.0, alfa))
	draw_circle(Vector2(0, -32), 10.0, Color(tono, 0.10 * alfa))


## V2.3: sala de datos de la intro. Al fondo, columnas de memoria: cada celda encendida es algo guardado; se apagan
## según baja `encendidas` (lo que NULL borra) y pasan al segundo tono con `mezcla` (la alarma). Delante, el suelo.
func _sala_datos() -> void:
	var base: float = DatosCineIntro.SALA_HORIZONTE
	for c: int in range(DatosCineIntro.SALA_COLUMNAS):
		var x: float = -DatosCineIntro.SALA_ANCHO * 0.5 + c * DatosCineIntro.SALA_ANCHO / float(DatosCineIntro.SALA_COLUMNAS - 1)
		var alto: float = DatosCineIntro.SALA_ALTO.x + (DatosCineIntro.SALA_ALTO.y - DatosCineIntro.SALA_ALTO.x) * azar(c + 7)
		var cuerpo: Rect2 = Rect2(x - DatosCineIntro.SALA_COLUMNA_ANCHO * 0.5, base - alto, DatosCineIntro.SALA_COLUMNA_ANCHO, alto)
		draw_rect(cuerpo, Color(0.04, 0.06, 0.1, 0.95))
		draw_rect(cuerpo, Color(tono, 0.22 * luz), false, 1.0)
		var celdas: int = floori(alto / DatosCineIntro.SALA_CELDA)
		for k: int in range(celdas):
			var i: int = c * 31 + k
			var celda: Rect2 = Rect2(x - DatosCineIntro.SALA_COLUMNA_ANCHO * 0.5 + 3.0, base - 5.0 - k * DatosCineIntro.SALA_CELDA, DatosCineIntro.SALA_COLUMNA_ANCHO - 6.0, 2.6)
			if azar(i) < encendidas:
				var color: Color = tono_b if azar(i + 500) < mezcla else tono
				var brillo: float = _parpadeo(2.0 + azar(i) * 3.0, i)
				draw_rect(celda.grow(1.5), Color(color, 0.12 * brillo * luz))
				draw_rect(celda, Color(color.r * 1.5, color.g * 1.5, color.b * 1.5, 0.9 * brillo * luz))
			else:
				draw_rect(celda, Color(0.15, 0.17, 0.23, 0.7 * luz))
	_suelo(Color(tono_b if mezcla > 0.5 else tono, 0.14 * luz))


## V2.3: caída por el hueco de la red. Vetas de luz que suben deprisa y, una tras otra, las tres capas de la Malla que
## NULL deja atrás (Núcleo, Bóveda de Datos, Perímetro: las que luego hay que volver a subir), cada una con su color y
## su nombre. `presencia` es el avance (0 = arriba del todo, 1 = ya pasó la última).
func _caida() -> void:
	var medio: float = DatosCineIntro.CAIDA_ALTO * 0.5
	for k: int in range(DatosCineIntro.CAIDA_VETAS):
		var x: float = (azar(k + 90) - 0.5) * DatosCineIntro.CAIDA_ANCHO
		var largo: float = 24.0 + 70.0 * azar(k + 120)
		var y: float = fposmod(azar(k + 150) * DatosCineIntro.CAIDA_ALTO - _t * DatosCineIntro.CAIDA_VELOCIDAD * (0.5 + azar(k + 30)), DatosCineIntro.CAIDA_ALTO) - medio
		draw_line(Vector2(x, y), Vector2(x, y - largo), Color(tono, (0.08 + 0.22 * azar(k)) * luz), 1.0)
	var capas: int = DatosZonas.ACENTOS.size()
	var fuente: Font = Tema.fuente()
	for capa: int in range(capas):
		# La capa `capa` (0 = la más alta) entra por abajo cuando el avance llega a su turno y sale por arriba.
		var y: float = medio - (presencia * float(capas + 1) - float(capa)) * DatosCineIntro.CAIDA_ALTO * 0.5
		if y < -medio - 20.0 or y > medio + 20.0:
			continue
		var zona: int = capas - capa
		var color: Color = DatosZonas.ACENTOS[zona - 1]
		draw_rect(Rect2(-DatosCineIntro.CAIDA_ANCHO * 0.5, y - 12.0, DatosCineIntro.CAIDA_ANCHO, 24.0), Color(color, 0.07 * luz))
		draw_rect(Rect2(-DatosCineIntro.CAIDA_ANCHO * 0.5, y, DatosCineIntro.CAIDA_ANCHO, 2.0), Color(color.r * 1.4, color.g * 1.4, color.b * 1.4, 0.85 * luz))
		if fuente != null:
			draw_string(fuente, Vector2(DatosCineIntro.CAIDA_ROTULO_X, y - 5.0), tr("ZONA_%d" % zona).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, DatosCineIntro.CAIDA_LETRA, Color(color, 0.9 * luz))


## V2.3: firewall de la intro. Un muro de luz que cae desde arriba hasta el suelo (`abierto` 0..1), con vetas que
## parpadean. El origen del decorado es el punto del suelo donde se clava.
func _barrera() -> void:
	if abierto <= 0.0:
		return
	var caja: Rect2 = Rect2(-DatosCineIntro.BARRERA_ANCHO * 0.5, -DatosCineIntro.BARRERA_ALTO + 8.0, DatosCineIntro.BARRERA_ANCHO, DatosCineIntro.BARRERA_ALTO * abierto)
	draw_rect(caja.grow(7.0), Color(tono, 0.08 * luz))
	draw_rect(caja.grow(2.5), Color(tono, 0.18 * luz))
	draw_rect(caja, Color(tono, 0.45 * luz))
	for k: int in range(floori(caja.size.y / 5.0)):
		var y: float = caja.position.y + 2.0 + k * 5.0
		var brillo: float = _parpadeo(6.0 + azar(k + 60) * 6.0, k)
		draw_line(Vector2(caja.position.x, y), Vector2(caja.end.x, y), Color(tono.r * 1.7, tono.g * 1.7, tono.b * 1.7, 0.6 * brillo * luz), 1.0)
	draw_rect(caja, Color(tono.r * 1.5, tono.g * 1.5, tono.b * 1.5, 0.9 * luz), false, 1.0)
