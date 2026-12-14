extends RefCounted

const JUGADOR: PackedScene = preload("res://src/jugador/jugador.tscn")


func test_centinela_cumple_intervalo_de_disparo(arbol: SceneTree) -> String:
	var jugador: Jugador = JUGADOR.instantiate() as Jugador
	jugador.control = ControlFuente.new()
	jugador.position = Vector2(110, 0)
	arbol.root.add_child(jugador)
	jugador.salud.invulnerable = true
	var centinela: Centinela = Centinela.new()
	centinela.objetivo = jugador
	arbol.root.add_child(centinela)
	var instantes: Array[int] = []
	var ultima_bala: int = 0
	for fotograma: int in range(140):
		await arbol.physics_frame
		var bala: Node = arbol.get_first_node_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS)
		if bala != null and bala.get_instance_id() != ultima_bala:
			ultima_bala = bala.get_instance_id()
			instantes.append(fotograma)
	for bala: Node in arbol.get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		bala.free()
	centinela.free()
	jugador.free()
	var intervalo: float = float(DatosEnemigos.TIPOS[&"centinela"]["intervalo"])
	if instantes.size() != 2 or absi(instantes[1] - instantes[0] - roundi(intervalo * 60.0)) > 1:
		return "Los disparos deben separarse %.2f s (el intervalo de datos), incluido el tiempo de aviso: %s" % [intervalo, str(instantes)]
	return ""

func _sala(arbol: SceneTree) -> Sala:
	Juego.iniciar_partida(&"script_kiddie", 41)
	var sala: Sala = Sala.new()
	sala.tipo = &"entrada"
	sala.clase = &"script_kiddie"
	sala.control = ControlFuente.new()
	arbol.root.add_child(sala)
	sala.set_physics_process(false)
	sala.jugador.set_physics_process(false)
	sala.jugador.salud.inmortal = true
	return sala

func test_ciclo_aviso_ataque_muerte_y_xp(arbol: SceneTree) -> String:
	for id: StringName in DatosZonas.COSTES:
		var sala: Sala = _sala(arbol)
		var pos: Vector2 = sala.jugador.global_position + Vector2.RIGHT * 14.0
		sala._en_vista = 1
		sala._aparecer(id, pos)
		var rival: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
		var aviso: bool = false
		var frames_aviso: int = 0
		var vida: float = sala.jugador.salud.vida
		var correcto: bool = rival.tipo == id
		for i: int in range(140):
			await arbol.physics_frame
			if is_instance_valid(rival) and rival.aviso_restante > 0:
				aviso = true
				frames_aviso += 1
			if sala.jugador.salud.vida < vida or (id == &"daemon" and sala._en_vista > 0):
				break
		correcto = correcto and aviso and frames_aviso + 1 >= floori(float(DatosEnemigos.TIPOS[id]["aviso"]) * 60)
		correcto = correcto and (sala.jugador.salud.vida < vida or (id == &"daemon" and sala._en_vista == 2))
		if is_instance_valid(rival) and rival.salud.vida > 0:
			rival.salud.recibir(Golpe.new(2000))
		correcto = correcto and sala.eliminados == 1
		if id == &"gusano":
			correcto = correcto and sala._en_vista == 2
		for i: int in range(55):
			await arbol.physics_frame
		if id == &"gusano":
			var hijos: Array[Node] = arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS)
			correcto = correcto and hijos.size() == 2
			for hijo: Enemigo in hijos:
				correcto = correcto and hijo.tipo == &"gusanito" and is_equal_approx(hijo.salud.maxima(), float(DatosEnemigos.TIPOS[&"gusanito"]["vida"]) * DatosEnemigos.INVOCADO_VIDA * DatosZonas.escala(1, int(Juego.partida["sala"])))
		correcto = correcto and int(Juego.partida["xp"]) + (Juego.partida["nivel"] - 1) * DatosPrototipo.XP_BASE >= int(DatosEnemigos.TIPOS[id]["xp"])
		sala.free()
		if not correcto:
			return "Ciclo de %s, aviso de %d fotogramas" % [id, frames_aviso]
	return ""

func test_muerte_glitch_y_escudo_frontal(arbol: SceneTree) -> String:
	var sala: Sala = _sala(arbol)
	var pos: Vector2 = sala.jugador.global_position + Vector2.RIGHT * 18
	sala._aparecer(&"cortafuegos", pos)
	var escudo: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
	escudo.set_physics_process(false)
	var golpe: Golpe = Golpe.new(10)
	golpe.direccion = -escudo.frente
	var correcto: bool = escudo.salud.recibir(golpe) == 0
	golpe.direccion = escudo.frente
	correcto = correcto and escudo.salud.recibir(golpe) == 10
	sala._aparecer(&"glitch", pos)
	var glitch: Enemigo = arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS).back()
	glitch.salud.recibir(Golpe.new(1000))
	var vida: float = sala.jugador.salud.vida
	for i: int in range(25):
		await arbol.physics_frame
	correcto = correcto and sala.jugador.salud.vida == vida and arbol.get_node_count_in_group(&"peligros") == 1
	for i: int in range(30):
		await arbol.physics_frame
	correcto = correcto and sala.jugador.salud.vida < vida
	sala.free()
	return "" if correcto else "Escudo frontal o explosión diferida al morir"

func test_daemon_limita_y_repone(arbol: SceneTree) -> String:
	var sala: Sala = _sala(arbol)
	sala._aparecer(&"daemon", sala.jugador.position + Vector2.RIGHT * 80)
	var daemon: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
	daemon.set_physics_process(false)
	for i: int in range(3):
		daemon.atacar(Vector2.LEFT)
	for frame: int in range(45):
		await arbol.physics_frame
	var correcto: bool = daemon.invocados.size() == 4 and arbol.get_node_count_in_group(DatosCombate.GRUPO_ENEMIGOS) == 5
	var hijo: Enemigo = instance_from_id(daemon.invocados[0])
	hijo.salud.recibir(Golpe.new(2000))
	await arbol.process_frame
	daemon.atacar(Vector2.LEFT)
	for frame: int in range(45):
		await arbol.physics_frame
	correcto = correcto and daemon.invocados.size() == 4 and arbol.get_node_count_in_group(DatosCombate.GRUPO_ENEMIGOS) == 5
	sala.free()
	return "" if correcto else "Cuatro invocados vivos como máximo y reposición de una baja"

func test_deteccion_por_radio_ventilador_y_dano(arbol: SceneTree) -> String:
	var sala: Sala = _sala(arbol)
	var correcto: bool = true
	for caso: int in range(3):
		var rival: Escaner = Escaner.new()
		rival.objetivo = sala.jugador
		rival.position = Vector2(-460, sala.jugador.position.y)
		sala.add_child(rival)
		rival.set_physics_process(false)
		await arbol.physics_frame
		var origen: Vector2 = rival.position
		if caso == 1:
			rival.salud.recibir(Golpe.new(1))
		elif caso == 2:
			sala.jugador.aplicar_artefacto(&"ventilador")
		rival._physics_process(1.0 / 60)
		correcto = correcto and ((rival.position != origen) == (caso != 0))
		rival.free()
	sala.free()
	return "" if correcto else "Detección a través de una pared, por daño o por Ventilador"

func test_carga_frena_en_muro_y_aturdimiento_cancela_aviso(arbol: SceneTree) -> String:
	var sala: Sala = _sala(arbol)
	sala.jugador.position = Vector2(46, 75)
	sala._aparecer(&"cuarentena", Vector2(108, 75))
	var rival: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
	await arbol.physics_frame
	await arbol.physics_frame
	var correcto: bool = rival.aviso_restante > 0
	rival.salud.estados.aplicar(&"aturdido", 0.1)
	await arbol.physics_frame
	correcto = correcto and rival.aviso_restante == 0
	for i: int in range(30):
		await arbol.physics_frame
	# Volvemos a la posición inicial para que la carga apunte al muro de la izquierda.
	correcto = correcto and not rival.salud.estados.tiene(&"aturdido")
	rival.global_position = Vector2(108, 75)
	sala.jugador.position = Vector2(46, 75)
	rival._proximo_ataque = 0.0
	for i: int in range(240):
		await arbol.physics_frame
		if rival.estado == Enemigo.Estado.AVISO:
			break
	sala.jugador.position += Vector2.DOWN * 40
	while rival.aviso_restante > 0:
		await arbol.physics_frame
	for i: int in range(24):
		await arbol.physics_frame
	correcto = correcto and rival.salud.estados.tiene(&"aturdido") and sala.jugador.salud.vida == sala.jugador.salud.maxima()
	sala.free()
	return "" if correcto else "La carga gira tras el aviso o no se aturde al chocar"

func test_abanico_charco_y_salto_del_espejo(arbol: SceneTree) -> String:
	var sala: Sala = _sala(arbol)
	var origen: Vector2 = sala.jugador.position + Vector2.RIGHT * 100
	sala._aparecer(&"encriptador", origen)
	var rival: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
	rival.set_physics_process(false)
	rival.atacar(Vector2.LEFT)
	var balas: Array[Node] = arbol.get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS)
	var correcto: bool = balas.size() == 5
	for i: int in range(balas.size()):
		var bala: Proyectil = balas[i]
		correcto = correcto and bala.rumbo.is_equal_approx(Vector2.LEFT.rotated(DatosEnemigos.ABANICO[i])) and bala.rapidez == DatosEnemigos.BALA_LENTA
		bala.free()
	var charco: Peligro = arbol.get_first_node_in_group(&"peligros")
	correcto = correcto and charco.aviso > 0 and not sala.jugador.salud.estados.tiene(&"lag")
	charco._physics_process(charco.aviso)
	correcto = correcto and sala.jugador.salud.estados.tiene(&"lag")
	rival.free()
	sala._aparecer(&"espejo", origen)
	var espejo: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
	espejo.set_physics_process(false)
	await arbol.physics_frame
	espejo._physics_process(DatosEnemigos.TELETRANSPORTE_INTERVALO)
	correcto = correcto and espejo.global_position.distance_to(origen) > DatosSala.TILE and espejo.estado == Enemigo.Estado.AVISO
	sala.free()
	return "" if correcto else "Abanico, Lag o teletransporte sin aviso de láser"


func test_daemon_huye_del_jugador(arbol: SceneTree) -> String:
	var sala: Sala = _sala(arbol)
	sala._aparecer(&"daemon", sala.jugador.position + Vector2.RIGHT * 60)
	var daemon: Enemigo = arbol.get_first_node_in_group(DatosCombate.GRUPO_ENEMIGOS)
	daemon.set_physics_process(false)
	var correcto: bool = true
	for desplazamiento: Vector2 in [Vector2(60, 0), Vector2(50, 40), Vector2(40, -50)]:
		daemon.global_position = sala.jugador.global_position + desplazamiento
		var rumbo: Vector2 = daemon.rumbo_movimiento(desplazamiento.length(), true)
		var alejarse: Vector2 = sala.jugador.global_position.direction_to(daemon.global_position)
		correcto = correcto and rumbo != Vector2.ZERO and rumbo.dot(alejarse) > 0.3
	# Lejos y con visión no se acerca; sin visión sí busca al jugador.
	correcto = correcto and daemon.rumbo_movimiento(DatosEnemigos.DAEMON_HUIDA + 10.0, true) == Vector2.ZERO
	daemon.global_position = sala.jugador.global_position + Vector2(200, 0)
	correcto = correcto and daemon.rumbo_movimiento(200.0, false).dot(Vector2.LEFT) > 0.0
	sala.free()
	return "" if correcto else "El Daemon debe huir del jugador, no orbitarlo"


func test_detectar_despierta_a_toda_la_oleada(arbol: SceneTree) -> String:
	var sala: Sala = _sala(arbol)
	var cerca: Escaner = Escaner.new()
	cerca.objetivo = sala.jugador
	cerca.position = sala.jugador.position + Vector2.RIGHT * 30
	var lejos: Escaner = Escaner.new()
	lejos.objetivo = sala.jugador
	lejos.position = Vector2(-460, sala.jugador.position.y)
	sala.add_child(cerca)
	sala.add_child(lejos)
	var lista: Array[Enemigo] = [cerca, lejos]
	cerca.companeros = lista
	lejos.companeros = lista
	cerca.set_physics_process(false)
	lejos.set_physics_process(false)
	await arbol.physics_frame
	var origen: Vector2 = lejos.position
	lejos._physics_process(1.0 / 60)
	var correcto: bool = lejos.position == origen
	cerca._physics_process(1.0 / 60)
	lejos._physics_process(1.0 / 60)
	correcto = correcto and lejos.position != origen
	sala.free()
	return "" if correcto else "Cuando uno detecta al jugador, toda la oleada debe perseguirlo"
