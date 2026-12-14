class_name Escaner
extends Enemigo


func _init() -> void:
	tipo = &"escaner"


func atacar(direccion: Vector2) -> void:
	atacar_area(direccion, _datos["alcance"], DatosEnemigos.MORDIDA_ARCO)
	Efectos.disparar(&"enemigo_escaner", get_parent(), global_position + direccion * 10.0, direccion, figura)
