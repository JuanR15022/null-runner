extends RefCounted


func _flujo(arbol: SceneTree, zona: int = 1, sala: int = 1) -> Partida:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.bot = true
	flujo.historia = {}
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", 900 + zona)
	datos.merge({"zona": zona, "sala": sala}, true)
	flujo.continuar(datos)
	return flujo


func test_efectos_de_cada_decision(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var dano: float = flujo.sala.jugador.estadisticas.obtener(&"dano")
	var correcto: bool = flujo.decidir(&"bit", &"absorber") and not flujo.decidir(&"bit", &"liberar")
	correcto = correcto and int(Juego.partida["control"]) == 1 and int(Juego.partida["empatia"]) == 0
	correcto = correcto and is_equal_approx(flujo.sala.jugador.estadisticas.obtener(&"dano"), dano * (1.0 + DatosDialogos.ABSORBER_DANO))
	correcto = correcto and not flujo.historia.get("bit_en_hub", false)
	flujo._entrar()
	correcto = correcto and is_equal_approx(flujo.sala.jugador.estadisticas.obtener(&"dano"), dano * (1.0 + DatosDialogos.ABSORBER_DANO))
	if not correcto:
		flujo.free()
		return "Absorber a BIT: +20 % de daño persistente y +1 Control"
	var vida: float = Jefe.vida_base(&"arconte")
	correcto = flujo.decidir(&"boveda", &"quemar") and int(Juego.partida["control"]) == 2
	correcto = correcto and is_equal_approx(Jefe.vida_base(&"arconte"), vida * (1.0 - DatosJefes.QUEMAR_VIDA))
	flujo.free()
	if not correcto:
		return "Quemar la Bóveda: ARCONTE −20 % y +1 Control"
	flujo = _flujo(arbol)
	correcto = flujo.decidir(&"bit", &"liberar") and flujo.decidir(&"boveda", &"copiar")
	correcto = correcto and int(Juego.partida["empatia"]) == 2 and int(Juego.partida["control"]) == 0
	correcto = correcto and flujo.historia.get("bit_en_hub", false) and is_equal_approx(Jefe.vida_base(&"arconte"), DatosZonas.VIDA_JEFE[2])
	correcto = correcto and is_equal_approx(flujo.sala.jugador.estadisticas.obtener(&"dano"), dano)
	correcto = correcto and not flujo.decidir(&"bit", &"inventada")
	flujo.free()
	return "" if correcto else "Liberar a BIT y copiar recuerdos: +1 Empatía cada una y BIT en el hub"


func test_condicion_de_cada_final(arbol: SceneTree) -> String:
	var casos: Array[Array] = [
		[&"liberar", &"copiar", &"abrir", "a"], [&"liberar", &"quemar", &"abrir", "a"], [&"absorber", &"copiar", &"abrir", "a"],
		[&"liberar", &"copiar", &"tomar", "b"], [&"absorber", &"quemar", &"tomar", "b"],
	]
	for caso: Array in casos:
		var flujo: Partida = _flujo(arbol, 3, Sector.PASOS.size() - 1)
		var correcto: bool = flujo.decidir(&"bit", caso[0]) and flujo.decidir(&"boveda", caso[1]) and flujo.decidir(&"trono", caso[2])
		correcto = correcto and Partida.final_actual() == caso[3]
		flujo.free()
		if not correcto:
			return "Final incorrecto con %s" % str(caso)
	var bloqueado: Partida = _flujo(arbol, 3, Sector.PASOS.size() - 1)
	var bien: bool = bloqueado.decidir(&"bit", &"absorber") and bloqueado.decidir(&"boveda", &"quemar")
	bien = bien and not Partida.opcion_disponible(&"trono", &"abrir") and not bloqueado.decidir(&"trono", &"abrir")
	bien = bien and DatosDialogos.pasos_decision(&"trono", 0).back()["opciones"][0].has("bloqueo")
	bien = bien and not DatosDialogos.pasos_decision(&"trono", 1).back()["opciones"][0].has("bloqueo")
	bien = bien and bloqueado.opcion_automatica(&"trono") == &"tomar" and bloqueado.decidir(&"trono", &"tomar")
	bien = bien and Partida.final_actual() == "b"
	bloqueado.free()
	return "" if bien else "Con Empatía 0 la opción A debe quedar bloqueada y llevar al final B"


func test_final_registra_meta_y_sobrecarga(arbol: SceneTree) -> String:
	var meta: Dictionary = Juego.meta.duplicate(true)
	Juego.meta["finales"] = []
	Juego.meta["victorias"] = 0
	var flujo: Partida = _flujo(arbol, 3, Sector.PASOS.size() - 1)
	var resumenes: Array[Dictionary] = []
	flujo.terminada.connect(func(_victoria: bool, resumen: Dictionary) -> void: resumenes.append(resumen))
	var correcto: bool = not DatosMeta.sobrecarga_disponible()
	correcto = correcto and flujo.decidir(&"bit", &"liberar") and flujo.decidir(&"boveda", &"copiar") and flujo.decidir(&"trono", &"abrir")
	await arbol.process_frame
	correcto = correcto and flujo.acabada and resumenes.size() == 1 and resumenes[0]["victoria"] and resumenes[0]["final"] == "a"
	correcto = correcto and resumenes[0]["sobrecarga_nueva"] and Juego.meta["finales"] == ["a"] and DatosMeta.sobrecarga_disponible()
	flujo.free()
	Juego.meta = meta
	return "" if correcto else "El final debe terminar la partida, quedar en meta.finales y desbloquear Sobrecarga"


func test_politicas_del_bot(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var correcto: bool = flujo.opcion_automatica(&"bit") == &"liberar" and flujo.opcion_automatica(&"trono") == &"tomar"
	flujo.politica = &"control"
	correcto = correcto and flujo.opcion_automatica(&"bit") == &"absorber" and flujo.opcion_automatica(&"boveda") == &"quemar"
	flujo.politica = &"azar"
	for i: int in range(20):
		correcto = correcto and flujo.opcion_automatica(&"bit") in DatosJefes.OPCIONES[&"bit"]
		correcto = correcto and flujo.opcion_automatica(&"trono") == &"tomar"
	flujo.free()
	return "" if correcto else "Políticas empatia/control/azar del bot"


func test_hub_puestos_portal_y_regalo_de_bit(arbol: SceneTree) -> String:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.portal_manual = true
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.empezar(&"rootkit", 77)
	var hub: Hub = flujo.hub_nodo
	var correcto: bool = flujo.hub and is_instance_valid(hub) and hub.puestos.has(&"eco") and hub.puestos.has(&"parche") and hub.puestos.has(&"luci")
	correcto = correcto and not hub.puestos.has(&"bit") and flujo.sala.datos.valida()
	var hablados: Array[StringName] = []
	var portal: Array[int] = [0]
	flujo.npc_hablar.connect(func(id: StringName) -> void: hablados.append(id))
	flujo.portal_pedido.connect(func() -> void: portal[0] += 1)
	var control: ControlFuente = ControlFuente.new()
	flujo.sala.jugador.control = control
	flujo.sala.jugador.global_position = hub.puestos[&"eco"].global_position + Vector2(8, 0)
	control.interaccion = true
	for i: int in range(3):
		await arbol.physics_frame
	correcto = correcto and hub.cercano() == &"eco" and hablados.size() == 1 and hablados[0] == &"eco"
	control.interaccion = false
	for i: int in range(3):
		await arbol.physics_frame
	flujo.sala.jugador.global_position = flujo.sala.puertas[0].global_position
	await arbol.physics_frame
	correcto = correcto and not flujo.usar_puerta(0) and portal[0] == 1 and flujo.hub
	flujo.free()
	if not correcto:
		return "Hub: puestos, diálogo con ECO o portal con selector"
	var regalos: Array[String] = []
	for vez: int in range(2):
		var otro: Partida = Partida.new()
		otro.persistir = false
		otro.historia = {"bit_en_hub": true}
		arbol.root.add_child(otro)
		otro.empezar(&"rootkit", 78, false)
		correcto = correcto and not otro.hub and otro.hub_nodo == null and Juego.partida["artefactos"].size() == 1
		regalos.append(String(Juego.partida.get("regalo_bit", "")))
		correcto = correcto and StringName(regalos.back()) in DatosDialogos.REGALOS_BIT and DatosArtefactos.tiene(StringName(regalos.back()))
		otro.free()
	var con_bit: Partida = Partida.new()
	con_bit.persistir = false
	con_bit.historia = {"bit_en_hub": true}
	arbol.root.add_child(con_bit)
	con_bit.empezar(&"rootkit", 78)
	correcto = correcto and con_bit.hub_nodo.puestos.has(&"bit")
	con_bit.free()
	return "" if correcto and regalos[0] == regalos[1] else "BIT en el hub y su artefacto común gratis por partida"


func _esperar(arbol: SceneTree, cuadros: int = 3) -> void:
	for i: int in range(cuadros):
		await arbol.process_frame


func test_pantalla_hub_decisiones_final_y_creditos(arbol: SceneTree) -> String:
	var meta: Dictionary = Juego.meta.duplicate(true)
	var historia: Dictionary = Guardado.historia.duplicate(true)
	var main: PantallaPrincipal = load("res://src/main.tscn").instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	main._volver_hub()
	var vistos: int = int(Guardado.historia["dialogos_vistos"].get("eco", 0))
	main._hablar(&"eco")
	var correcto: bool = main._dialogo.abierto() and arbol.paused
	main._dialogo.saltar()
	await _esperar(arbol)
	correcto = correcto and not arbol.paused and int(Guardado.historia["dialogos_vistos"]["eco"]) == vistos + 1
	main._hablar(&"parche")
	main._dialogo.saltar()
	await _esperar(arbol)
	correcto = correcto and arbol.paused and is_instance_valid(main._panel) and main._atras_panel == main._salir_meta
	main._salir_meta()
	main.flujo.portal_pedido.emit()
	correcto = correcto and arbol.paused and is_instance_valid(main._panel)
	main._reanudar_hub()
	if not correcto:
		main.free()
		arbol.paused = false
		Guardado.historia = historia
		Juego.meta = meta
		return "Hub: diálogo de ECO, árbol de PARCHE o portal"
	main._nuevo_flujo()
	main.flujo.historia = {}
	var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 990)
	datos.merge({"zona": 3, "sala": Sector.PASOS.size() - 1}, true)
	main.flujo.continuar(datos)
	for paso: Array in [[&"bit", &"absorber"], [&"boveda", &"quemar"]]:
		main._decision(paso[0])
		main._dialogo.saltar()
		correcto = correcto and main._dialogo.elegir(paso[1])
		await _esperar(arbol)
		main._dialogo.saltar()
		await _esperar(arbol)
		correcto = correcto and not arbol.paused and Juego.partida["decisiones"].get(String(paso[0])) == String(paso[1])
	main._decision(&"trono")
	main._dialogo.saltar()
	correcto = correcto and not main._dialogo.elegir(&"abrir") and main._dialogo.elegir(&"tomar")
	await _esperar(arbol)
	correcto = correcto and main.flujo.acabada and is_instance_valid(main._cine) and Juego.meta["finales"].has("b")
	for cine: int in range(2):
		if is_instance_valid(main._cine):
			main._cine.saltar()
		await _esperar(arbol)
	correcto = correcto and is_instance_valid(main._panel) and main._caja.get_child(main._caja.get_child_count() - 1).text == main.tr("VOLVER_MENU")
	main.free()
	arbol.paused = false
	Guardado.historia = historia
	Juego.meta = meta
	return "" if correcto else "Decisiones en pantalla, final B, créditos y vuelta al menú"


## Revisión 3C (punto 6): la presentación del jefe pausa y devuelve la pausa a su estado previo;
## el aviso de fase no pausa, no consume Esc ni se cierra con clic.
func test_jefe_momento_y_fase_respetan_la_pausa(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = load("res://src/main.tscn").instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	main._nuevo_flujo()
	main.flujo.historia = {}
	var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 991)
	datos.merge({"zona": 1, "sala": 2, "nodo": 2}, true)
	main.flujo.continuar(datos)
	var correcto: bool = true
	arbol.paused = false
	main._jefe_momento(&"cerbero", "presentacion")
	correcto = correcto and arbol.paused and is_instance_valid(main._cine)
	main._cine.saltar()
	await _esperar(arbol)
	correcto = correcto and not arbol.paused
	# Fase 6F (B-026): con un modal abierto (árbol en pausa) el momento espera en vez de pisarlo y dejar el juego en
	# pausa sin panel; suena al volver al juego y después el juego sigue.
	arbol.paused = true
	main._jefe_momento(&"cerbero", "muerte")
	correcto = correcto and arbol.paused and main._jefes_pendientes.size() == 1 and not (is_instance_valid(main._cine) and not main._cine.is_queued_for_deletion())
	main._reanudar()
	await _esperar(arbol)
	correcto = correcto and is_instance_valid(main._cine) and not main._cine.is_queued_for_deletion()
	if is_instance_valid(main._cine):
		main._cine.saltar()
	await _esperar(arbol)
	correcto = correcto and not arbol.paused
	arbol.paused = false
	main._jefe_fase(&"arconte", 2)
	var aviso: Dialogo = null
	for hijo: Node in main.get_children():
		if hijo is Dialogo and (hijo as Dialogo).abierto():
			aviso = hijo
	correcto = correcto and aviso != null and not aviso.is_processing_input() and not arbol.paused
	main.free()
	arbol.paused = false
	return "" if correcto else "La pausa del jefe debe volver a su estado y el aviso de fase no debe capturar la entrada"


## Revisión 3C (puntos 3 y 6): tras decidir se guarda; al continuar, la sala del jefe ya está despejada,
## sin jefe, sin premio repetido y sin volver a decidir.
func test_continuar_justo_tras_un_jefe(arbol: SceneTree) -> String:
	var ruta: String = "res://logs/test_jefe_continuar.tmp"
	var meta: Dictionary = Juego.meta.duplicate(true)
	var flujo: Partida = Partida.new()
	flujo.ruta_guardado = ruta
	flujo.historia = {}
	flujo.decision_manual = true
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", 992)
	datos.merge({"zona": 1, "sala": DatosMapa.COLUMNA_JEFE, "nodo": DatosMapa.COLUMNA_JEFE}, true)
	flujo.continuar(datos)
	flujo.sala.jefe = null
	# Jefe ya vencido: sin oleadas pendientes (el punto de control solo se guarda con la sala en calma).
	flujo.sala.oleadas.clear()
	flujo._al_limpiar(true, {})
	var artefactos: int = Juego.partida["artefactos"].size()
	var correcto: bool = artefactos == 1 and flujo.decidir(&"bit", &"liberar")
	flujo.free()
	var guardada: Variant = Guardado.leer(ruta)["partida"]
	correcto = correcto and guardada is Dictionary and guardada["despejada"] and guardada["decisiones"].get("bit") == "liberar"
	var pendientes: Array = []
	var otro: Partida = Partida.new()
	otro.persistir = false
	otro.historia = {}
	otro.decision_manual = true
	otro.decision_pendiente.connect(func(id: StringName) -> void: pendientes.append(id))
	arbol.root.add_child(otro)
	if correcto:
		otro.continuar(guardada)
		correcto = otro.sala.sin_combate and otro.sala.oleadas.is_empty()
		await arbol.physics_frame
		await arbol.physics_frame
		correcto = correcto and otro.sala.despejada and not is_instance_valid(otro.sala.jefe) and pendientes.is_empty()
		correcto = correcto and Juego.partida["artefactos"].size() == artefactos and otro.sala.puertas[0].abierta
		otro.sala.jugador.global_position = otro.sala.puertas[0].global_position
		correcto = correcto and otro.usar_puerta(0)
		await arbol.process_frame
		correcto = correcto and Juego.partida["zona"] == 2 and not Juego.partida["despejada"]
	otro.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	Juego.meta = meta
	return "" if correcto else "Continuar tras el jefe no debe repetir pelea, premio ni decisión"


## Revisión 3C (punto 9): la política azar del bot no toca el azar de combate.
func test_azar_del_bot_no_toca_el_de_combate(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	flujo.politica = &"azar"
	var estado: int = Juego.rng.state
	for i: int in range(20):
		flujo.opcion_automatica(&"bit")
	var correcto: bool = Juego.rng.state == estado
	flujo.free()
	return "" if correcto else "opcion_automatica con azar debe usar su propio generador"
