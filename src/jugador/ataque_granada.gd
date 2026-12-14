extends AccionClase

## V2.2 · Lanzagranadas (arma de botín, tipo explosiva): la granada vuela en arco hasta GRANADA_DISTANCIA, la primera
## pared o el primer enemigo, y estalla en área (nunca daña a NULL: es un golpe del bando del jugador). Multihilo = más
## granadas en abanico; perforar = +15 % de radio por nivel; rebote = rebota en la pared en vez de estallar.

func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	var radio: float = DatosArmasBotin.GRANADA_RADIO * jugador.estadisticas.obtener(&"area") * (1.0 + 0.15 * jugador.gestor.nivel(&"perforar"))
	for indice: int in range(cantidad):
		var desvio: float = (indice - (cantidad - 1) * 0.5) * DatosClases.SEPARACION_BALAS
		var granada: Granada = Granada.new()
		granada.jugador = jugador
		granada.golpe = jugador._crear_golpe(float(jugador.datos_combate()["dano"]))
		granada.golpe.empuje *= DatosArmasBotin.GRANADA_EMPUJE
		granada.radio = radio
		granada.rumbo = jugador.frente.rotated(desvio)
		granada.rebotes = jugador.gestor.nivel(&"rebote")
		jugador.get_parent().add_child(granada)
		granada.global_position = jugador.global_position + jugador.frente * DatosArte.BOCA_CANON
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 2.5, 0.12)
	Efectos.disparar(&"granada_lanza", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)


class Granada extends Node2D:
	var jugador: Jugador
	var golpe: Golpe
	var radio: float = DatosArmasBotin.GRANADA_RADIO
	var rumbo: Vector2 = Vector2.RIGHT
	var rebotes: int = 0
	var recorrido: float = 0.0
	var estallada: bool = false

	func _physics_process(delta: float) -> void:
		if estallada:
			return
		var paso: float = DatosArmasBotin.GRANADA_VELOCIDAD * delta
		var desde: Vector2 = global_position
		var hasta: Vector2 = desde + rumbo * paso
		var rayo: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(desde, hasta, DatosCombate.MUNDO)
		var choque: Dictionary = get_world_2d().direct_space_state.intersect_ray(rayo)
		if not choque.is_empty():
			if rebotes > 0:
				rebotes -= 1
				rumbo = rumbo.bounce(Vector2(choque["normal"]).normalized())
				return
			global_position = choque["position"]
			estallar()
			return
		global_position = hasta
		recorrido += paso
		queue_redraw()
		if recorrido >= DatosArmasBotin.GRANADA_DISTANCIA or _toca_enemigo():
			estallar()

	func _toca_enemigo() -> bool:
		if not is_instance_valid(jugador):
			return false
		return jugador.mejoras.cercano(global_position, DatosArmasBotin.GRANADA_CHOQUE + DatosEnemigos.RADIO) != null

	## Estalla en área: todos los enemigos del radio y las grietas (de una vez, como toda explosión).
	func estallar() -> int:
		if estallada:
			return 0
		estallada = true
		var onda: AreaDano = AreaDano.new()
		onda.golpe = golpe
		onda.radio = radio
		add_child(onda)
		var impactos: int = onda.golpear()
		Interactuable.golpear_grietas(get_tree(), global_position, radio, true)
		Fx.lanzar(get_parent(), &"explosion", global_position, Vector2.RIGHT, radio / DatosArte.EXPLOSION_RADIO)
		Efectos.disparar(&"granada_explota", get_parent(), global_position)
		queue_free()
		return impactos

	func _draw() -> void:
		# Arco de vuelo: la granada sube y baja (solo el dibujo; la posición es la del suelo).
		var t: float = clampf(recorrido / DatosArmasBotin.GRANADA_DISTANCIA, 0.0, 1.0)
		var alto: float = sin(t * PI) * DatosArmasBotin.GRANADA_ALTURA
		draw_circle(Vector2.ZERO, 2.0, Color(Paleta.FONDO, 0.5))
		draw_circle(Vector2(0, -alto), 3.0, Color("#ff9a3c"))
		draw_circle(Vector2(0, -alto), 3.0, Paleta.TINTA, false, 1.0)
