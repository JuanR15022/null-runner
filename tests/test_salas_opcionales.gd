extends RefCounted

## Salas opcionales (GDD §14.1): desafío, evento, tesoro (con y sin cerradura), memoria, bóveda y atajo.

func test_desafio_trae_regla_y_combate(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"desafio")
	if flujo == null:
		return "No se encontró un desafío"
	var sala: Sala = flujo.sala
	var correcto: bool = sala.desafio != null and sala.desafio.regla in DatosSecretos.REGLAS and not sala.oleadas.is_empty()
	correcto = correcto and sala.tipo == &"desafio" and sala.desafio.cumpliendo()
	flujo.free()
	return "" if correcto else "El desafío debe tener regla y oleadas"


func test_evento_resuelve_su_encuentro(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"evento")
	if flujo == null:
		return "No se encontró un evento"
	var eventos: Array[Interactuable] = EscenarioExploracion.objetos(flujo, &"evento")
	var correcto: bool = eventos.size() == 1 and DatosEventos.EVENTOS.has(StringName(eventos[0].datos["evento"])) and flujo.sala.oleadas.is_empty()
	correcto = correcto and flujo.exploracion.interactuar(eventos[0]) and eventos[0].usado
	correcto = correcto and Juego.partida["eventos"].size() == 1 and Juego.partida["eventos_vistos"].size() == 1
	flujo.free()
	return "" if correcto else "El nodo evento debe ofrecer un evento y resolverlo"


func test_tesoro_sin_cerradura(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"tesoro", func(nodo: Dictionary) -> bool: return not nodo["cerradura"] and not nodo["trampa"])
	if flujo == null:
		return "No se encontró un tesoro abierto"
	var cofre: Interactuable = EscenarioExploracion.objetos(flujo, &"cofre")[0]
	var bits: int = Juego.partida["bits"]
	var correcto: bool = flujo.exploracion.interactuar(cofre) and cofre.usado
	correcto = correcto and Juego.partida["bits"] == bits + DatosSecretos.COFRE_BITS and not flujo.ofertas.is_empty()
	correcto = correcto and not flujo.exploracion.interactuar(cofre)
	flujo.free()
	return "" if correcto else "El cofre abierto da bits y un exploit una sola vez"


func test_tesoro_con_cerradura(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"tesoro", func(nodo: Dictionary) -> bool: return nodo["cerradura"])
	if flujo == null:
		return "No se encontró un tesoro con cerradura"
	var cofre: Interactuable = EscenarioExploracion.objetos(flujo, &"cofre")[0]
	var correcto: bool = not flujo.exploracion.interactuar(cofre) and not cofre.usado
	flujo.exploracion.sumar_llaves(1)
	var artefactos: int = Juego.partida["artefactos"].size()
	correcto = correcto and flujo.exploracion.interactuar(cofre) and Juego.partida["llaves"] == 0
	correcto = correcto and Juego.partida["artefactos"].size() == artefactos + 1
	flujo.free()
	return "" if correcto else "El cofre con cerradura necesita una llave y da un artefacto"


func test_cofre_trampa_pelea_y_premia(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"tesoro", func(nodo: Dictionary) -> bool: return nodo["trampa"])
	if flujo == null:
		return "No se encontró un cofre trampa"
	await arbol.physics_frame
	await arbol.physics_frame
	var cofre: Interactuable = EscenarioExploracion.objetos(flujo, &"cofre")[0]
	var correcto: bool = flujo.sala.despejada and flujo.exploracion.interactuar(cofre)
	correcto = correcto and not flujo.sala.despejada and flujo.sala.oleadas.back() == [DatosSecretos.TRAMPA_ENEMIGO]
	var artefactos: int = Juego.partida["artefactos"].size()
	var bits: int = Juego.partida["bits"]
	flujo._al_limpiar(true, {})
	correcto = correcto and Juego.partida["artefactos"].size() == artefactos + 1 and Juego.partida["bits"] == bits + DatosSecretos.TRAMPA_BITS
	flujo.free()
	return "" if correcto else "El cofre trampa debe soltar un élite y premiar al vencerlo"


func test_memoria_da_fragmento(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"memoria")
	if flujo == null:
		return "No se encontró una cámara de memoria"
	var fragmento: Interactuable = EscenarioExploracion.objetos(flujo, &"fragmento")[0]
	var correcto: bool = flujo.exploracion.interactuar(fragmento) and flujo.historia["fragmentos"].size() == 1
	flujo.free()
	return "" if correcto else "La cámara de memoria debe dar un fragmento"


func test_boveda_con_y_sin_llave(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"boveda")
	if flujo == null:
		return "No se encontró una bóveda"
	var boveda: Interactuable = EscenarioExploracion.objetos(flujo, &"boveda")[0]
	var correcto: bool = not flujo.exploracion.interactuar(boveda) and not boveda.usado
	flujo.exploracion.sumar_llaves(1)
	var artefactos: int = Juego.partida["artefactos"].size()
	correcto = correcto and flujo.exploracion.interactuar(boveda) and Juego.partida["llaves"] == 0
	correcto = correcto and Juego.partida["artefactos"].size() == artefactos + 1
	flujo.free()
	return "" if correcto else "La bóveda pide una llave y deja elegir un artefacto"


func test_boveda_ofrece_tres_y_respeta_la_eleccion(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"boveda")
	if flujo == null:
		return "No se encontró una bóveda"
	flujo.decision_manual = true
	var preguntas: Array = []
	flujo.pregunta.connect(func(pasos: Array[Dictionary]) -> void: preguntas.append(pasos))
	Juego.partida["sudo"] = true
	var boveda: Interactuable = EscenarioExploracion.objetos(flujo, &"boveda")[0]
	# V2.5 (B5): primero la cerradura pregunta cómo abrirla (con el sudo) y luego la bóveda ofrece sus artefactos.
	var correcto: bool = flujo.exploracion.interactuar(boveda) and preguntas.size() == 1 and Juego.partida["sudo"]
	flujo.responder(&"sudo")
	correcto = correcto and not Juego.partida["sudo"] and preguntas.size() == 2
	var opciones: Array = preguntas[1].back()["opciones"] if correcto else []
	correcto = correcto and opciones.size() == DatosSecretos.BOVEDA_OPCIONES
	if correcto:
		flujo.responder(opciones[2]["id"])
		correcto = opciones[2]["id"] in Juego.partida["artefactos"] and not opciones[0]["id"] in Juego.partida["artefactos"]
	flujo.free()
	return "" if correcto else "La bóveda abierta con sudo ofrece 3 artefactos y da el elegido"


func test_atajo_salta_y_deja_inestable(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"atajo")
	if flujo == null:
		return "No se encontró un atajo"
	var nodo: Dictionary = flujo.nodo_actual()
	var correcto: bool = flujo.sala.oleadas.is_empty()
	for salida: int in nodo["salidas"]:
		correcto = correcto and MapaSector.buscar(flujo.mapa_sector(), salida)["col"] == nodo["col"] + DatosMapa.ATAJO_SALTO
	await arbol.physics_frame
	await arbol.physics_frame
	flujo.sala.jugador.global_position = flujo.sala.puertas[0].global_position
	correcto = correcto and flujo.usar_puerta(0)
	await arbol.process_frame
	correcto = correcto and Modificadores.activo(DatosMapa.ATAJO_ESTADO) and int(Juego.partida["efectos"]["inestable"]) == DatosMapa.ATAJO_SALAS
	correcto = correcto and Juego.partida["sala"] == nodo["col"] + DatosMapa.ATAJO_SALTO
	var recibido: float = flujo.sala.jugador.estadisticas.obtener(&"dano_recibido")
	correcto = correcto and is_equal_approx(recibido, 1.0 + DatosSecretos.INESTABLE_DANO_RECIBIDO)
	# Dos salas con el estado: la de llegada (ya en curso) y la siguiente.
	Modificadores.avanzar_sala()
	correcto = correcto and Modificadores.activo(DatosMapa.ATAJO_ESTADO)
	Modificadores.entrar_sala()
	Modificadores.avanzar_sala()
	correcto = correcto and not Modificadores.activo(DatosMapa.ATAJO_ESTADO)
	flujo.free()
	return "" if correcto else "El atajo salta una columna y deja el estado inestable 2 salas"
