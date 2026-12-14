extends Escaner

func _init() -> void:
	tipo = &"gusanito"


func atacar(direccion: Vector2) -> void:
	atacar_area(direccion, _datos["alcance"], DatosEnemigos.MORDIDA_ARCO)
	Efectos.disparar(&"enemigo_escaner", get_parent(), global_position + direccion * 7.0, direccion, figura, 1.25)


