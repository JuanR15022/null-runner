extends RefCounted

const ESCENA: PackedScene = preload("res://src/jugador/jugador.tscn")


func test_dash_distancia_cargas_e_invulnerabilidad(arbol: SceneTree) -> String:
	var jugador: Jugador = ESCENA.instantiate() as Jugador
	jugador.clase = &"rootkit"
	var control: ControlFuente = ControlFuente.new()
	control.movimiento = Vector2.RIGHT
	control.dash_nuevo = true
	jugador.control = control
	arbol.root.add_child(jugador)
	await arbol.physics_frame
	await arbol.physics_frame
	control.dash_nuevo = false
	control.movimiento = Vector2.ZERO
	var proteccion: bool = jugador.salud.recibir(Golpe.new(4.0)) == 0.0
	var cargas: bool = jugador.dash_disponibles == 1 and jugador.dash_recarga > 0.0
	# La comprobación empieza con el primer paso físico del dash.
	for fotograma: int in range(12):
		await arbol.physics_frame
	var trayecto: bool = absf(jugador.position.x - 70.0) < 0.1
	var dano_posterior: bool = jugador.salud.recibir(Golpe.new(4.0)) > 0.0
	jugador.free()
	return "" if cargas and proteccion and trayecto and dano_posterior else "El dash debe recorrer 70 px y proteger solo durante su ejecución"


func test_embestida_acierta_una_vez_y_aturde(arbol: SceneTree) -> String:
	var jugador: Jugador = ESCENA.instantiate() as Jugador
	var control: ControlFuente = ControlFuente.new()
	jugador.control = control
	arbol.root.add_child(jugador)
	var blanco: Escaner = Escaner.new()
	blanco.objetivo = jugador
	blanco.position = Vector2(55, 0)
	blanco.process_mode = Node.PROCESS_MODE_DISABLED
	arbol.root.add_child(blanco)
	blanco.salud.estadisticas.modificar(&"prueba", &"vida_max", 1000.0)
	blanco.salud.vida = 1000.0
	var dano: float = DatosArmas.dano_habilidad(&"embestida")
	control.habilidad_nueva = true
	await arbol.physics_frame
	await arbol.physics_frame
	control.habilidad_nueva = false
	for fotograma: int in range(15):
		await arbol.physics_frame
	var un_impacto: bool = is_equal_approx(blanco.salud.vida, 1000.0 - dano) or is_equal_approx(blanco.salud.vida, 1000.0 - dano * jugador.estadisticas.obtener(&"critico_dano"))
	var aturdido: bool = blanco.salud.estados.factor_velocidad() == 0.0
	var distancia: bool = absf(jugador.position.x - 120.0) < 0.1
	blanco.free()
	jugador.free()
	return "" if un_impacto and aturdido and distancia else "La embestida debe recorrer 120 px, dañar una vez y aturdir"

func test_buffers_y_ventana_de_gracia(arbol: SceneTree) -> String:
	var jugador: Jugador = ESCENA.instantiate() as Jugador
	jugador.clase = &"script_kiddie"
	var control: ControlFuente = ControlFuente.new()
	jugador.control = control
	arbol.root.add_child(jugador)
	jugador.set_physics_process(false)
	jugador._ataque_restante = 0.08
	jugador.habilidad_restante = 0.08
	control.ataque_nuevo = true
	control.habilidad_nueva = true
	jugador._physics_process(0.02)
	control.ataque_nuevo = false
	control.habilidad_nueva = false
	jugador._physics_process(0.07)
	var balas: int = 0
	for hijo: Node in arbol.root.get_children():
		if hijo is Proyectil:
			balas += 1
			hijo.free()
	var golpe: Golpe = Golpe.new(10)
	jugador.salud.recibir(golpe)
	jugador.salud.avanzar(0.59)
	var gracia: bool = jugador.salud.recibir(golpe) == 0
	jugador.salud.avanzar(0.011)
	gracia = gracia and jugador.salud.recibir(golpe) == 10
	jugador.free()
	return "" if gracia and balas == 1 + DatosClases.FORK_CANTIDAD else "Ventana de golpe o búfer de acciones"
