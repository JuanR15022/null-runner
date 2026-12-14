extends RefCounted

## B-050: un enemigo que llegaba a menos de un paso de su presa la sobrepasaba en cada fotograma y oscilaba encima de
## ella. El Cortafuegos (escudo que gira despacio) veía a su presa cambiar de lado 180° por fotograma, no llegaba a
## encararla y no atacaba nunca; y el bot (que apunta cada dos fotogramas) golpeaba siempre al lado vacío.

const JUGADOR: PackedScene = preload("res://src/jugador/jugador.tscn")
const SEGUNDOS: float = 6.0


func test_escudo_se_redibuja_al_girar(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"script_kiddie", 50)
	var jugador: Jugador = JUGADOR.instantiate() as Jugador
	jugador.control = ControlFuente.new()
	arbol.root.add_child(jugador)
	var escudo: Enemigo = _cortafuegos_encima(jugador, arbol.root)
	escudo.set_physics_process(false)
	await arbol.process_frame
	var dibujos: Array[int] = [0]
	escudo.draw.connect(func() -> void: dibujos[0] += 1)
	var anterior: Vector2 = escudo.frente
	escudo.orientarse(Vector2.UP, 0.2)
	await arbol.process_frame
	await arbol.process_frame
	var correcto: bool = escudo.frente != anterior and dibujos[0] > 0
	escudo.free()
	jugador.free()
	return "" if correcto else "El escudo no se redibuja al girar"


func _cortafuegos_encima(jugador: Jugador, padre: Node) -> Enemigo:
	var escudo: Enemigo = (load(DatosEnemigos.GUIONES[&"cortafuegos"]) as GDScript).new()
	escudo.objetivo = jugador
	padre.add_child(escudo)
	# Como en la partida atascada: a medio paso del jugador y con el escudo de lado.
	escudo.global_position = jugador.global_position + Vector2(-0.62, -0.12)
	escudo.frente = Vector2(-0.336, 0.942).normalized()
	escudo._detectado = true
	return escudo


func test_enemigo_encima_de_su_presa_no_la_sobrepasa_y_ataca(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"script_kiddie", 50)
	var jugador: Jugador = JUGADOR.instantiate() as Jugador
	jugador.control = ControlFuente.new()
	jugador.position = Vector2(400, 120)
	arbol.root.add_child(jugador)
	jugador.salud.inmortal = true
	var escudo: Enemigo = _cortafuegos_encima(jugador, arbol.root)
	var cruces: int = 0
	var avisos: int = 0
	var lado: float = signf((escudo.global_position - jugador.global_position).x)
	for fotograma: int in range(roundi(SEGUNDOS * 60.0)):
		await arbol.physics_frame
		var ahora: float = signf((escudo.global_position - jugador.global_position).x)
		if ahora != 0.0 and ahora != lado:
			cruces += 1
			lado = ahora
		if escudo.estado == Enemigo.Estado.AVISO:
			avisos += 1
	escudo.free()
	jugador.free()
	if cruces > 1:
		return "El Cortafuegos cruzó %d veces por encima de un jugador quieto (oscila sin llegar)" % cruces
	if avisos == 0:
		return "El Cortafuegos encima del jugador no llegó a atacar en %.0f s" % SEGUNDOS
	return ""
