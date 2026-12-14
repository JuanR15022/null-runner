extends RefCounted

const ESCENA: PackedScene = preload("res://src/mundo/sala.tscn")
const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func test_aviso_y_recogida_de_xp(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 2)
	var sala: Sala = ESCENA.instantiate() as Sala
	sala.clase = &"rompehielos"
	sala.control = ControlFuente.new()
	arbol.root.add_child(sala)
	while sala.oleada == 0:
		await arbol.physics_frame
	var aviso: bool = arbol.get_node_count_in_group(DatosCombate.GRUPO_ENEMIGOS) == 0
	var inicio: float = sala.tiempo
	while arbol.get_node_count_in_group(DatosCombate.GRUPO_ENEMIGOS) == 0 and sala.tiempo < inicio + 0.8:
		await arbol.physics_frame
	var espera: bool = sala.tiempo - inicio >= 0.58
	var enemigo: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS) as Enemigo
	if enemigo == null:
		sala.free()
		return "No apareció ningún enemigo"
	enemigo.global_position = sala.jugador.global_position + Vector2(20.0, 0.0)
	enemigo.salud.recibir(Golpe.new(enemigo.salud.maxima() * 2.0))
	for fotograma: int in range(12):
		await arbol.physics_frame
	var recogida: bool = sala.eliminados == 1 and int(Juego.partida["xp"]) > 0
	sala.free()
	return "" if aviso and espera and recogida else "La oleada debe avisar antes de aparecer y la XP debe llegar al jugador"


func test_menu_muerte_y_vuelta_al_hub(arbol: SceneTree) -> String:
	var main: Node = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	var historia: Dictionary = Guardado.historia.duplicate(true)
	var meta: Dictionary = Juego.meta
	Juego.meta = Guardado.nuevo()["meta"]
	Guardado.historia["intro_vista"] = true
	Guardado.historia["bit_en_hub"] = false
	# Fase 6: el menú no tiene título; sin partida guardada el primer botón es "Nueva partida".
	var jugar: Button = main._caja.get_child(0)
	jugar.pressed.emit()
	var hub: Sala = main.flujo.sala
	await arbol.physics_frame
	await arbol.physics_frame
	hub.jugador.global_position = hub.puertas[0].global_position
	var correcto: bool = main.flujo.hub and not main.flujo.usar_puerta(0) and arbol.paused
	var etapas: Array[bool] = [correcto]
	# Portal: clase → arma → habilidad (la primera de cada lista).
	# V2.2: el selector de personaje (SelectorPersonaje) pone cada clase en una fila con su franja: se busca por nombre.
	var clase: Button = main._caja.find_child("Personaje_rompehielos", true, false) as Button
	clase.pressed.emit()
	var arma: Button = main._caja.get_child(1).get_child(0).get_child(0)
	arma.pressed.emit()
	var habilidad: Button = main._caja.get_child(1).get_child(0).get_child(0)
	habilidad.pressed.emit()
	await arbol.process_frame
	var sala: Sala = main.flujo.sala
	correcto = correcto and not main.flujo.hub and sala.tipo != &"hub"
	etapas.append(correcto)
	sala.jugador.salud.recibir(Golpe.new(2000))
	correcto = correcto and main.flujo.acabada and main._caja.get_child(0).text == main.tr("HUD_MUERTE")
	correcto = correcto and main._caja.get_child(1).text == main.tr("MUERTE_SUB")
	etapas.append(correcto)
	var boton: Button = main._caja.get_child(main._caja.get_child_count() - 1)
	boton.pressed.emit()
	correcto = correcto and main.flujo.hub and main.flujo.sala.jugador.salud.vida == 140 and not arbol.paused
	main.free()
	arbol.paused = false
	Guardado.historia.clear()
	Guardado.historia.merge(historia)
	Juego.meta = meta
	return "" if correcto else "Menú, muerte y vuelta al Sótano %s" % str(etapas)


func _sala_vacia(arbol: SceneTree) -> Sala:
	Juego.iniciar_partida(&"rompehielos", 31)
	var sala: Sala = Sala.new()
	sala.tipo = &"entrada"
	sala.clase = &"rompehielos"
	sala.control = ControlFuente.new()
	arbol.root.add_child(sala)
	sala.set_physics_process(false)
	sala.jugador.set_physics_process(false)
	return sala


func _botin(arbol: SceneTree) -> Dictionary:
	var botin: Dictionary = {}
	for memoria: Recogible in arbol.get_nodes_in_group(&"xp_sala"):
		botin[memoria.tipo] = int(botin.get(memoria.tipo, 0)) + memoria.cantidad
		memoria.free()
	return botin


func test_invocados_no_sueltan_datos_ni_bits(arbol: SceneTree) -> String:
	var sala: Sala = _sala_vacia(arbol)
	var lejos: Vector2 = sala.jugador.global_position + Vector2(300, 0)
	sala._aparecer(&"daemon", lejos)
	var daemon: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
	daemon.set_physics_process(false)
	sala._aparecer(&"escaner", lejos + Vector2(0, 30), daemon.get_instance_id())
	var hijo: Enemigo = instance_from_id(daemon.invocados[0])
	hijo.set_physics_process(false)
	sala._aparecer(&"escaner", lejos + Vector2(0, -30))
	var normal: Enemigo = arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS).back()
	normal.set_physics_process(false)
	var correcto: bool = hijo.invocado and not normal.invocado and not daemon.invocado
	hijo.salud.recibir(Golpe.new(2000))
	await arbol.process_frame
	await arbol.process_frame
	var botin: Dictionary = _botin(arbol)
	var xp_hijo: int = maxi(1, roundi(DatosEnemigos.TIPOS[&"escaner"]["xp"] * DatosEnemigos.INVOCADO_XP))
	correcto = correcto and botin == {&"xp": xp_hijo} and xp_hijo < DatosEnemigos.TIPOS[&"escaner"]["xp"]
	normal.salud.recibir(Golpe.new(2000))
	await arbol.process_frame
	await arbol.process_frame
	botin = _botin(arbol)
	correcto = correcto and botin.get(&"xp", 0) == DatosEnemigos.TIPOS[&"escaner"]["xp"] and botin.get(&"bits", 0) > 0 and botin.get(&"datos", 0) > 0
	sala.free()
	return "" if correcto else "Los invocados no deben soltar bits ni datos y dan XP reducida; los normales sí"


func test_gusanitos_de_gusano_no_sueltan_botin(arbol: SceneTree) -> String:
	var sala: Sala = _sala_vacia(arbol)
	var lejos: Vector2 = sala.jugador.global_position + Vector2(300, 0)
	sala._aparecer(&"gusano", lejos)
	var gusano: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
	gusano.set_physics_process(false)
	gusano.salud.recibir(Golpe.new(2000))
	for fotograma: int in range(50):
		await arbol.physics_frame
	_botin(arbol)
	var crias: Array[Enemigo] = []
	for nodo: Node in arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		crias.append(nodo as Enemigo)
	var correcto: bool = crias.size() == DatosEnemigos.CRIAS
	for cria: Enemigo in crias:
		correcto = correcto and cria.invocado and cria.tipo == &"gusanito"
		cria.set_physics_process(false)
		cria.salud.recibir(Golpe.new(2000))
	await arbol.process_frame
	await arbol.process_frame
	var botin: Dictionary = _botin(arbol)
	correcto = correcto and not botin.has(&"bits") and not botin.has(&"datos")
	sala.free()
	return "" if correcto else "Los gusanitos no deben dar bits ni datos"


func test_companeros_en_cache_y_alerta_de_oleada(arbol: SceneTree) -> String:
	var sala: Sala = _sala_vacia(arbol)
	var lejos: Vector2 = sala.jugador.global_position + Vector2(300, 0)
	for i: int in range(3):
		sala._aparecer(&"escaner", lejos + Vector2(4 * i, 0))
	var grupo: Array[Node] = arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS)
	var correcto: bool = sala._enemigos.size() == 3
	for nodo: Node in grupo:
		(nodo as Enemigo).set_physics_process(false)
		correcto = correcto and (nodo as Enemigo).companeros == sala._enemigos
	var primero: Enemigo = grupo[0] as Enemigo
	correcto = correcto and primero._separacion() != Vector2.ZERO
	primero.alertar()
	for nodo: Node in grupo:
		correcto = correcto and (nodo as Enemigo)._detectado
	primero.salud.recibir(Golpe.new(2000))
	await arbol.process_frame
	correcto = correcto and sala._enemigos.size() == 2
	sala.free()
	return "" if correcto else "La sala debe compartir su lista de enemigos, separarlos y alertarlos a todos"
