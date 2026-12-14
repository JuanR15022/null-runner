extends AccionClase

## V2.2 · chmod (Geómetra): reescribe los permisos de un círculo del suelo durante CHMOD_DURACION s. Dentro, los enemigos
## tienen Lag y reciben daño cada CHMOD_TICK s (Salud.recibir) y la Geómetra se cura CHMOD_CURA por tic. Permisos 777
## agranda el radio.

func ejecutar(jugador: Jugador) -> void:
	var zona: ZonaChmod = ZonaChmod.new()
	zona.jugador = jugador
	zona.radio = DatosPersonajes.CHMOD_RADIO * jugador.estadisticas.obtener(&"area") * (1.0 + jugador.gestor.valor(&"permisos_777"))
	zona.dano = DatosArmas.dano_habilidad(&"chmod") * jugador.estadisticas.obtener(&"dano")
	var centro: Vector2 = Obus.apuntar(jugador, jugador.frente, DatosPersonajes.CHMOD_DISTANCIA, PI / 4.0)
	jugador.get_parent().add_child(zona)
	zona.global_position = centro
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(1.15, 0.88), 0.14)
	Efectos.disparar(&"hab_chmod", jugador.get_parent(), centro, Vector2.UP, jugador.figura)


class ZonaChmod extends Node2D:
	var jugador: Jugador
	var radio: float = DatosPersonajes.CHMOD_RADIO
	var dano: float = 0.0
	var restante: float = DatosPersonajes.CHMOD_DURACION
	var tics: int = 0
	var curado: float = 0.0
	var _tic: float = 0.0

	func _ready() -> void:
		z_index = DatosArte.Z_SUELO

	func _physics_process(delta: float) -> void:
		avanzar(delta)

	func avanzar(delta: float) -> void:
		restante -= delta
		_tic -= delta
		if _tic <= 0.0:
			_tic = DatosPersonajes.CHMOD_TICK
			aplicar()
		queue_redraw()
		if restante <= 0.0:
			queue_free()

	## Un tic de la zona: Lag y daño a los de dentro; cura a la Geómetra si está dentro.
	func aplicar() -> void:
		tics += 1
		var limite: float = radio * radio
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
			var enemigo: Node2D = nodo as Node2D
			if enemigo.global_position.distance_squared_to(global_position) > limite:
				continue
			var golpe: Golpe = Golpe.new(dano, jugador)
			golpe.etiquetas.append(&"chmod")
			golpe.agregar_estado(&"lag", DatosPersonajes.CHMOD_LAG)
			var salud: Salud = enemigo.get("salud") as Salud
			if salud != null:
				salud.recibir(golpe)
		if is_instance_valid(jugador) and jugador.global_position.distance_squared_to(global_position) <= limite:
			var antes: float = jugador.salud.vida
			jugador.salud.curar(DatosPersonajes.CHMOD_CURA)
			curado += jugador.salud.vida - antes

	func _draw() -> void:
		var color: Color = DatosPersonajes.COLOR[&"geometra"]
		var alfa: float = clampf(restante / 0.4, 0.0, 1.0)
		var paso: float = 12.0
		var n: int = ceili(radio / paso)
		for i: int in range(-n, n + 1):
			for j: int in range(-n, n + 1):
				var celda: Vector2 = Vector2(i, j) * paso
				if celda.length() + paso * 0.5 > radio:
					continue
				var fase: float = 0.18 + 0.12 * float((i + j + tics) % 2)
				draw_rect(Rect2(celda - Vector2.ONE * (paso * 0.5 - 1.0), Vector2.ONE * (paso - 2.0)), Color(color, fase * alfa))
		draw_arc(Vector2.ZERO, radio, 0.0, TAU, 32, Color(color, 0.8 * alfa), 1.5)
