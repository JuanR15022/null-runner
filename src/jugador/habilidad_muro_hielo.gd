extends AccionClase

## Muro de hielo (Rompehielos): muro delante de NULL durante 3 s que borra las balas enemigas que lo tocan;
## al romperse aplica Lag (y un poco de daño) a lo que tenga cerca.

func ejecutar(jugador: Jugador) -> void:
	var muro: MuroHielo = MuroHielo.new()
	muro.normal = jugador.frente
	muro.golpe = jugador._crear_golpe(DatosArmas.dano_habilidad(&"muro_hielo"))
	muro.golpe.agregar_estado(&"lag")
	jugador.get_parent().add_child(muro)
	muro.global_position = jugador.global_position + jugador.frente * DatosArmas.MURO_DISTANCIA
	Efectos.disparar(&"hab_muro_hielo", jugador.get_parent(), muro.global_position, jugador.frente, jugador.figura)


class MuroHielo extends Node2D:
	var normal: Vector2 = Vector2.RIGHT
	var golpe: Golpe
	var restante: float = DatosArmas.MURO_DURACION
	var bloqueadas: int = 0
	var _bloques: Array[Figura] = []

	func _ready() -> void:
		z_index = DatosArte.Z_ENCIMA
		# Bloques de hielo de 16 px a lo largo del muro (sprite vertical con los pies en la línea).
		var direccion: Vector2 = normal.orthogonal()
		var cuantos: int = maxi(1, ceili(DatosArmas.MURO_LARGO / DatosSala.TILE))
		for indice: int in range(cuantos):
			var bloque: Figura = Figura.crear(self, &"muro_hielo", DatosSala.TILE * 0.5)
			if bloque == null:
				break
			bloque.position += direccion * (indice + 0.5 - cuantos * 0.5) * DatosSala.TILE
			bloque.secuencia(&"aparecer", &"activo")
			_bloques.append(bloque)
		Luces.crear(self, &"objeto", Vector2.ZERO, Color("#7cc4ff"))

	func extremos() -> PackedVector2Array:
		var lado: Vector2 = normal.orthogonal() * DatosArmas.MURO_LARGO * 0.5
		return PackedVector2Array([global_position - lado, global_position + lado])

	func _physics_process(delta: float) -> void:
		restante -= delta
		var puntos: PackedVector2Array = extremos()
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
			var bala: Proyectil = nodo as Proyectil
			var cerca: Vector2 = GestorCombate.punto_segmento(bala.global_position, puntos[0], puntos[1])
			if bala.global_position.distance_to(cerca) <= DatosArmas.MURO_GROSOR:
				Efectos.disparar(&"proyectil_rebote", get_parent(), bala.global_position, normal, null, 1.25)
				bala.retirar()
				bloqueadas += 1
		if restante <= 0.0:
			romper()

	func romper() -> void:
		if is_queued_for_deletion():
			return
		var onda: AreaDano = AreaDano.new()
		onda.golpe = golpe
		onda.radio = DatosArmas.MURO_RADIO_LAG
		add_child(onda)
		onda.golpear()
		Efectos.disparar(&"hab_muro_rompe", get_parent(), global_position)
		for bloque: Figura in _bloques:
			Fx.lanzar(get_parent(), &"hielo", bloque.global_position)
		queue_free()

	func _draw() -> void:
		if not _bloques.is_empty():
			return
		var lado: Vector2 = normal.orthogonal() * DatosArmas.MURO_LARGO * 0.5
		draw_line(-lado, lado, Color("#9fe8ff"), DatosArmas.MURO_GROSOR)
		draw_line(-lado, lado, Paleta.TINTA, 1.0)
