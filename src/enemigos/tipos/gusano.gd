extends Escaner

func _init() -> void:
	tipo = &"gusano"

func atacar(direccion: Vector2) -> void:
	atacar_area(direccion, _datos["alcance"], DatosEnemigos.MORDIDA_ARCO)
	Efectos.disparar(&"enemigo_escaner", get_parent(), global_position + direccion * 10.0, direccion, figura, 0.85)


func _al_morir(golpe: Golpe) -> void:
	# Fase 8R: los gusanos de un jefe no se dividen (el tope de invocaciones de la pelea no se salta con crías).
	if not desvanecido and not de_jefe():
		Efectos.disparar(&"enemigo_gusano_divide", get_parent(), global_position)
		for indice: int in range(DatosEnemigos.CRIAS):
			pedir_refuerzo(&"gusanito", indice)
	super(golpe)
