extends RefCounted

func test_proyectil_dana_una_vez(arbol: SceneTree) -> String:
	var enemigo: Escaner = Escaner.new()
	enemigo.position = Vector2(70, 0)
	enemigo.process_mode = Node.PROCESS_MODE_DISABLED
	enemigo.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	arbol.root.add_child(enemigo)
	var bala: Proyectil = Proyectil.new()
	bala.configurar(Vector2.ZERO, Vector2.RIGHT, 420.0, Golpe.new(10.0), true)
	arbol.root.add_child(bala)
	for fotograma: int in range(18):
		await arbol.physics_frame
	var correcto: bool = is_equal_approx(enemigo.salud.vida, float(DatosEnemigos.TIPOS[&"escaner"]["vida"]) - 10.0) and not is_instance_valid(bala)
	enemigo.free()
	return "" if correcto else "La bala debe aplicar un solo impacto y retirarse"


func test_area_respeta_arco_y_espalda(arbol: SceneTree) -> String:
	var adelante: Escaner = Escaner.new()
	adelante.position = Vector2(20, 1)
	adelante.frente = Vector2.RIGHT
	adelante.process_mode = Node.PROCESS_MODE_DISABLED
	arbol.root.add_child(adelante)
	var atras: Escaner = Escaner.new()
	atras.position = Vector2(-20, 1)
	atras.process_mode = Node.PROCESS_MODE_DISABLED
	arbol.root.add_child(atras)
	var tajo: AreaDano = AreaDano.new()
	tajo.golpe = Golpe.new(9.0)
	tajo.radio = 26.0
	tajo.arco = deg_to_rad(100.0)
	tajo.usa_espalda = true
	arbol.root.add_child(tajo)
	tajo.golpear()
	tajo.golpear()
	var vida: float = DatosEnemigos.TIPOS[&"escaner"]["vida"]
	var correcto: bool = is_equal_approx(adelante.salud.vida, vida - 18.0) and is_equal_approx(atras.salud.vida, vida)
	tajo.free()
	adelante.free()
	atras.free()
	return "" if correcto else "El tajo debe respetar el arco y duplicar solo el daño de espalda"

func test_origen_global_y_bala_pasa_dash(arbol: SceneTree) -> String:
	var mundo: Node2D = Node2D.new()
	mundo.position = Vector2(220, 340)
	arbol.root.add_child(mundo)
	var actor: Jugador = Jugador.new()
	actor.clase = &"rootkit"
	actor.control = ControlFuente.new()
	mundo.add_child(actor)
	actor._usar_habilidad()
	var mina: Mina = mundo.get_child(1) as Mina
	var bala: Proyectil = Proyectil.new()
	bala.configurar(actor.global_position, Vector2.RIGHT, 250, Golpe.new(9), false)
	mundo.add_child(bala)
	var correcto: bool = mina.global_position == actor.global_position and bala.global_position == actor.global_position
	actor.salud.invulnerable = true
	bala._impactar(actor)
	correcto = correcto and not bala.is_queued_for_deletion() and actor.salud.vida == actor.salud.maxima()
	actor.salud.invulnerable = false
	bala._impactar(actor)
	correcto = correcto and bala.is_queued_for_deletion() and actor.salud.vida < actor.salud.maxima()
	mundo.free()
	return "" if correcto else "Origen global o colisión con jugador en dash"
