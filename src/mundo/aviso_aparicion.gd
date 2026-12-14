class_name AvisoAparicion
extends Node2D

signal terminado(tipo: StringName, pos: Vector2)

var tipo: StringName
## Fase 6 (tirones): como mucho DatosArte.APARICIONES_POR_FOTOGRAMA enemigos nacen en el mismo fotograma de física;
## los demás esperan al siguiente (antes toda la oleada se creaba de golpe).
static var _fotograma: int = -1
static var _nacidos: int = 0
var _restante: float = DatosZonas.AVISO_APARICION
var _figura: Figura


func _ready() -> void:
	z_index = DatosArte.Z_SUELO
	self_modulate = DatosArte.hdr(DatosArte.AVISO_HDR)
	_figura = Figura.crear(self, &"aviso", 0.0)
	if _figura != null:
		_figura.position = Vector2.ZERO
		_figura.sprite.centered = true
		_figura.sprite.offset = Vector2.ZERO
	if Efectos.activados():
		Luces.crear(self, &"peligro")


func _physics_process(delta: float) -> void:
	_restante -= delta
	if _restante <= 0.0:
		var ahora: int = Engine.get_physics_frames()
		if ahora != _fotograma:
			_fotograma = ahora
			_nacidos = 0
		if _nacidos >= DatosArte.APARICIONES_POR_FOTOGRAMA:
			return
		_nacidos += 1
		Fx.lanzar(get_parent(), &"teleport", global_position, Vector2.RIGHT, 1.0, Color(Paleta.ENEMIGO, 1.0))
		Efectos.particulas(&"aparicion", global_position)
		terminado.emit(tipo, global_position)
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var progreso: float = 1.0 - _restante / DatosZonas.AVISO_APARICION
	var color: Color = Color(Paleta.ENEMIGO, 0.3 + progreso * 0.65)
	draw_circle(Vector2.ZERO, 13.0, color * Color(1.0, 1.0, 1.0, 0.22))
	draw_arc(Vector2.ZERO, 13.0, -PI * 0.5, -PI * 0.5 + TAU * progreso, 28, color, 1.7, true)
	draw_line(Vector2(-4, 0), Vector2(4, 0), color, 1.3)
	draw_line(Vector2(0, -4), Vector2(0, 4), color, 1.3)
