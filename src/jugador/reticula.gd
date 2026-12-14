class_name Reticula
extends Node2D

## V2.1 · retícula de apuntado: un aro neón con marcas, a DatosControles.RETICULA_DISTANCIA del personaje en la dirección
## de apuntado. Solo se ve cuando se juega con mando (con ratón ya está el cursor): nítida con el stick derecho inclinado
## y tenue cuando está suelto (entonces marca hacia dónde se ataca solo). Sin pantalla no dibuja nada.

var jugador: Jugador
var _giro: float = 0.0
var _alfa: float = 0.0


static func crear(dueno: Jugador) -> Reticula:
	var r: Reticula = Reticula.new()
	r.jugador = dueno
	r.name = "Reticula"
	r.z_as_relative = false
	r.z_index = DatosArte.Z_ENCIMA
	r.visible = false
	dueno.add_child(r)
	return r


## ¿Hay que enseñarla? Con mando, con el jugador vivo y con un control humano.
func debe_verse() -> bool:
	if jugador == null or not is_instance_valid(jugador) or jugador.salud == null or jugador.salud.vida <= 0.0:
		return false
	return jugador.control is ControlHumano and ControlHumano.mando_activo


## Opacidad objetivo: llena con el stick inclinado, tenue si está suelto.
func alfa_objetivo() -> float:
	var humano: ControlHumano = jugador.control as ControlHumano
	if humano != null and humano.apuntando_stick:
		return DatosControles.RETICULA_ALFA_ACTIVA
	return DatosControles.RETICULA_ALFA_SUELTA


func _process(delta: float) -> void:
	visible = debe_verse()
	if not visible:
		_alfa = 0.0
		return
	position = jugador.frente * DatosControles.RETICULA_DISTANCIA
	_alfa = lerpf(_alfa, alfa_objetivo(), 1.0 - exp(-14.0 * delta))
	_giro += DatosControles.RETICULA_GIRO * delta
	queue_redraw()


func _draw() -> void:
	if not visible or DisplayServer.get_name() == "headless":
		return
	var color: Color = Color(DatosControles.RETICULA_COLOR, _alfa)
	var radio: float = DatosControles.RETICULA_RADIO
	var grosor: float = DatosControles.RETICULA_GROSOR
	draw_arc(Vector2.ZERO, radio, 0.0, TAU, 28, Color(0.0, 0.0, 0.0, _alfa * 0.5), grosor + 1.6, true)
	draw_arc(Vector2.ZERO, radio, 0.0, TAU, 28, color, grosor, true)
	for i: int in range(4):
		var dir: Vector2 = Vector2.from_angle(_giro + float(i) * TAU * 0.25)
		draw_line(dir * (radio + 1.5), dir * (radio + 5.0), color, grosor, true)
	draw_circle(Vector2.ZERO, 1.4, color)
