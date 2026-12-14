extends RefCounted

## Paredes agrietadas y salas ocultas (GDD §14.2): generadas y validadas (solo alcanzables tras romper) en 1000 semillas.

func test_salas_ocultas_validas_en_1000_semillas(_arbol: SceneTree) -> String:
	var con_grieta: int = 0
	for semilla: int in range(1000):
		Juego.iniciar_partida(&"rootkit", semilla * 31 + 7)
		var zona: int = semilla % 3 + 1
		var tipo: StringName = [&"combate", &"elite", &"desafio"][semilla % 3]
		var datos: DatosSala = GeneradorSala.generar(tipo, zona, semilla % 7, Juego.rng_mundo(zona, semilla % 7))
		if not datos.valida():
			return "Sala inválida con la semilla %d" % semilla
		if not datos.tiene_oculta():
			continue
		con_grieta += 1
		if not datos.oculta_valida():
			return "Sala oculta inválida con la semilla %d" % semilla
		var antes: PackedByteArray = datos.inundar()
		var secreto: Vector2i = datos.secreto()
		if antes[secreto.y * datos.tamano.x + secreto.x] == 1 or antes[datos.frente_grieta().y * datos.tamano.x + datos.frente_grieta().x] == 0:
			return "La sala oculta se alcanza sin romper o la grieta no se puede golpear (semilla %d)" % semilla
		datos.poner(datos.grieta, DatosSala.Tile.SUELO)
		if not datos.alcanzable(secreto):
			return "Tras romper no se llega a la sala oculta (semilla %d)" % semilla
	# Aproximadamente 1 de cada 4 salas de combate.
	return "" if con_grieta > 150 and con_grieta < 400 else "Proporción de grietas extraña: %d de 1000" % con_grieta


func _sala_con_grieta(arbol: SceneTree) -> Partida:
	for semilla: int in range(1, 300):
		Juego.iniciar_partida(&"rootkit", semilla)
		var datos: DatosSala = GeneradorSala.generar(&"combate", 1, 1, Juego.rng_mundo(1, 1))
		if datos.tiene_oculta():
			var otro: Partida = Partida.new()
			otro.persistir = false
			otro.historia = {"fragmentos": [], "series": [], "escondidos": {}, "escondidos_hub": []}
			arbol.root.add_child(otro)
			var inicio: Dictionary = Juego.datos_iniciales(&"rompehielos", semilla)
			inicio.merge({"sala": 1, "nodo": 1}, true)
			otro.continuar(inicio)
			if otro.sala.datos.tiene_oculta():
				return otro
			otro.free()
	return null


func test_romper_con_tres_golpes_o_una_explosion(arbol: SceneTree) -> String:
	var flujo: Partida = _sala_con_grieta(arbol)
	if flujo == null:
		return "No se encontró una sala con grieta"
	var sala: Sala = flujo.sala
	var grieta: Interactuable = EscenarioExploracion.objetos(flujo, &"grieta")[0]
	var ocultos: int = 0
	for objeto: Interactuable in sala.interactuables:
		ocultos += int(objeto.oculto)
	var correcto: bool = ocultos == 1 and not sala.datos.alcanzable(sala.datos.secreto())
	# Golpes del jugador desde la casilla de enfrente (área de ataque, como el tajo).
	sala.jugador.global_position = sala.datos.centro(sala.datos.frente_grieta())
	for golpe: int in range(DatosSecretos.GRIETA_GOLPES):
		correcto = correcto and not grieta.roto_ya()
		var area: AreaDano = AreaDano.new()
		area.golpe = sala.jugador._crear_golpe(1.0)
		area.radio = 24.0
		area.arco = PI * 0.5
		area.rumbo = sala.jugador.global_position.direction_to(grieta.global_position)
		sala.jugador.add_child(area)
		area.golpear()
		area.free()
	correcto = correcto and grieta.roto_ya() and sala.datos.alcanzable(sala.datos.secreto()) and int(Juego.partida["secretos"]["grietas"]) == 1
	flujo.free()
	flujo = _sala_con_grieta(arbol)
	grieta = EscenarioExploracion.objetos(flujo, &"grieta")[0]
	Interactuable.golpear_grietas(arbol, grieta.global_position, 10.0, true)
	correcto = correcto and grieta.roto_ya() and flujo.sala.datos.alcanzable(flujo.sala.datos.secreto())
	flujo.free()
	return "" if correcto else "La grieta se rompe con 3 golpes o una explosión y abre la sala oculta"


func test_antena_marca_las_grietas(arbol: SceneTree) -> String:
	var flujo: Partida = _sala_con_grieta(arbol)
	var grieta: Interactuable = EscenarioExploracion.objetos(flujo, &"grieta")[0]
	var correcto: bool = not grieta.revelado
	flujo._artefacto(&"antena")
	correcto = correcto and grieta.revelado
	flujo.free()
	return "" if correcto else "La antena debe marcar las grietas"


func test_bot_rompe_la_pared_y_recoge(arbol: SceneTree) -> String:
	var flujo: Partida = _sala_con_grieta(arbol)
	flujo.ruta = &"explorar"
	flujo.sala.oleadas.clear()
	await arbol.physics_frame
	await arbol.physics_frame
	var tarea: Dictionary = flujo.tarea_bot()
	var correcto: bool = tarea.get("accion", &"") == &"atacar"
	EscenarioExploracion.objetos(flujo, &"grieta")[0].golpear(true)
	tarea = flujo.tarea_bot()
	correcto = correcto and tarea.get("accion", &"") == &"usar" and (tarea["objeto"] as Interactuable).tipo != &"grieta"
	flujo.ruta = &"corta"
	correcto = correcto and flujo.tarea_bot().has("puerta")
	flujo.free()
	return "" if correcto else "El bot explorador rompe la grieta y luego va a por lo de dentro; el de ruta corta va a la puerta"
