class_name Centinela
extends Enemigo


func _init() -> void:
	tipo = &"centinela"


func rumbo_movimiento(distancia: float, ve_objetivo: bool) -> Vector2:
	if not ve_objetivo or distancia > DatosEnemigos.DISTANCIA_CENTINELA + DatosEnemigos.MARGEN_CENTINELA:
		return super.rumbo_movimiento(distancia, ve_objetivo)
	if distancia < DatosEnemigos.DISTANCIA_CENTINELA - DatosEnemigos.MARGEN_CENTINELA:
		var retirada: Vector2 = global_position - frente * DatosEnemigos.DISTANCIA_RODEO
		if AreaDano.visible_entre(self, global_position, retirada):
			return -frente
	return Vector2.ZERO


func atacar(direccion: Vector2) -> void:
	disparar(direccion, DatosEnemigos.VELOCIDAD_BALA)
	if figura != null:
		figura.retroceso(direccion, 2.0, 0.1)
	Efectos.disparar(&"enemigo_centinela", get_parent(), global_position + direccion * 8.0, direccion)

func disparar(direccion: Vector2, rapidez: float) -> void:
	var bala: Proyectil = Proyectil.new()
	bala.configurar(global_position, direccion, rapidez, golpe_base(), false)
	get_parent().add_child(bala)


func preparar_aviso() -> void:
	_marcar_disparo()


func dibujar_aviso(color: Color, progreso: float) -> void:
	draw_line(_rumbo_ataque * 9.0, to_local(_fin_aviso), color, 1.0 + progreso, true)


func dibujar_cuerpo(color: Color) -> void:
	draw_set_transform(Vector2.ZERO, PI * 0.25)
	var caja: Rect2 = Rect2(-5.5, -5.5, 11.0, 11.0)
	draw_rect(caja, Paleta.FONDO)
	draw_rect(caja, color, false, 1.8)
	draw_set_transform(Vector2.ZERO)

func esquiva(pos: Vector2) -> Vector2:
	return esquiva_linea(pos, DatosCombate.PROYECTIL_RADIO)
