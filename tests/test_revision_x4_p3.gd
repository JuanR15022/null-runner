extends RefCounted

## Revisión de la fase X4 (Gemini): los P3 de docs/tareas/revision-faseX4.md que no son de la prueba de propiedad
## (P3-3 grietas, P3-5 evento y NPC sorteados, P3-6 Parche beta) y B-025 (renombrado del guardado en Windows).
## Los P3-1, 2 y 4 están en tests/test_continuar_propiedad.gd.

const RUTA: String = "user://prueba_revision_x4_p3.json"


func _datos(hallado: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", hallado["semilla"])
	datos.merge({"zona": hallado["zona"], "sala": hallado["nodo"]["col"], "nodo": hallado["nodo"]["id"]}, true)
	datos.merge(extra, true)
	return datos


## Sala de combate (zona 1, columna 1) con pared agrietada; partida con guardado en RUTA.
func _sala_con_grieta(arbol: SceneTree) -> Partida:
	for semilla: int in range(1, 300):
		Juego.iniciar_partida(&"rompehielos", semilla)
		if not GeneradorSala.generar(&"combate", 1, 1, Juego.rng_mundo(1, 1)).tiene_oculta():
			continue
		var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA)
		var inicio: Dictionary = Juego.datos_iniciales(&"rompehielos", semilla)
		inicio.merge({"sala": 1, "nodo": 1}, true)
		flujo.continuar(inicio)
		if flujo.sala.tipo == &"combate" and flujo.sala.datos.tiene_oculta():
			return flujo
		flujo.free()
	return null


## P3-3: la grieta rota queda en el punto de control; al continuar sigue rota (sala oculta abierta) y no vuelve a
## sumar a `secretos.grietas` (logro de paredes y encargo del Cartero).
func test_grieta_rota_sigue_rota_y_no_vuelve_a_contar(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.estado_limpio()
	var flujo: Partida = _sala_con_grieta(arbol)
	if flujo == null:
		EscenarioGuardado.restaurar_estado(estado)
		return "No se encontró una sala con grieta"
	flujo.sala.oleadas.clear()
	flujo.sala.jugador.salud.invulnerable = true
	var correcto: bool = await EscenarioExploracion.esperar_despejada(flujo, arbol)
	await EscenarioExploracion.esperar_guardado(flujo, arbol)
	EscenarioExploracion.objetos(flujo, &"grieta")[0].golpear(true)
	correcto = correcto and flujo._guardar_pendiente and await EscenarioExploracion.esperar_guardado(flujo, arbol)
	flujo.free()
	for vez: int in range(2):
		var otro: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA)
		otro.continuar(EscenarioGuardado.reiniciar(RUTA))
		var grieta: Interactuable = EscenarioExploracion.objetos(otro, &"grieta")[0]
		correcto = correcto and grieta.roto_ya() and otro.sala.datos.alcanzable(otro.sala.datos.secreto())
		# Golpearla otra vez (o una explosión) no cuenta de nuevo.
		Interactuable.golpear_grietas(arbol, grieta.global_position, 10.0, true)
		correcto = correcto and int(Juego.partida["secretos"].get("grietas", 0)) == 1
		otro.free()
		if not correcto:
			break
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	return "" if correcto else "La grieta rota volvió entera al continuar o contó dos veces"


## P3-5: al continuar una sala de evento ya resuelta sale el mismo evento (aunque ya esté en los vistos).
func test_evento_del_nodo_no_cambia_al_continuar(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
	flujo.continuar(_datos(EscenarioExploracion.buscar(&"evento")))
	var objetos: Array[Interactuable] = EscenarioExploracion.objetos(flujo, &"evento")
	var correcto: bool = objetos.size() == 1
	var id: String = String(objetos[0].datos["evento"]) if correcto else ""
	var celda: Vector2i = objetos[0].celda if correcto else Vector2i.ZERO
	var guardada: Dictionary = Juego.partida.duplicate(true)
	flujo.free()
	guardada["eventos_vistos"].append(id)
	guardada["usados_sala"] = ["%d,%d" % [celda.x, celda.y]]
	guardada["despejada"] = true
	var otro: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
	otro.continuar(guardada)
	var ahora: Array[Interactuable] = EscenarioExploracion.objetos(otro, &"evento")
	correcto = correcto and ahora.size() == 1 and String(ahora[0].datos["evento"]) == id and ahora[0].usado
	otro.free()
	return "" if correcto else "Al continuar la sala de evento resuelta salió otro evento (%s)" % id


## P3-5: el NPC escondido de una cámara de memoria sigue siendo el mismo al continuar (ya visto, no desaparece ni cambia).
func test_npc_de_la_camara_no_cambia_al_continuar(arbol: SceneTree) -> String:
	var historia: Dictionary = {"fragmentos": [], "series": [], "escondidos": {}, "escondidos_hub": [], "dialogos_vistos": {}}
	for semilla: int in range(1, 400):
		Juego.iniciar_partida(&"rompehielos", semilla)
		var mapa: Dictionary = MapaSector.generar(1, Juego.rng_mundo(1, DatosMapa.FLUJO_MAPA), MapaSector.garantizados(1, Juego.rng_mundo(0, DatosMapa.FLUJO_GARANTIAS)))
		var nodo: Dictionary = {}
		for id: int in mapa["nodos"]:
			if mapa["nodos"][id]["tipo"] == &"memoria":
				nodo = mapa["nodos"][id]
		if nodo.is_empty():
			continue
		var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
		flujo.historia = historia
		flujo.continuar(_datos({"semilla": semilla, "zona": 1, "nodo": nodo}))
		var npcs: Array[Interactuable] = EscenarioExploracion.objetos(flujo, &"evento")
		if npcs.is_empty():
			flujo.free()
			continue
		var id: String = String(npcs[0].datos["evento"])
		var celda: Vector2i = npcs[0].celda
		var guardada: Dictionary = Juego.partida.duplicate(true)
		flujo.free()
		guardada["eventos_vistos"].append(id)
		guardada["usados_sala"] = ["%d,%d" % [celda.x, celda.y]]
		guardada["despejada"] = true
		var otro: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
		otro.historia = historia
		otro.continuar(guardada)
		var ahora: Array[Interactuable] = EscenarioExploracion.objetos(otro, &"evento")
		var correcto: bool = ahora.size() == 1 and String(ahora[0].datos["evento"]) == id and ahora[0].usado
		otro.free()
		return "" if correcto else "Al continuar la cámara cambió o perdió su NPC (%s)" % id
	return "No se encontró una cámara de memoria con NPC"


## P3-6: el Parche beta sortea su estado con el azar de la sala, no con el de combate (que ya se guardó al entrar).
func test_parche_beta_no_gasta_el_azar_de_combate(arbol: SceneTree) -> String:
	var hallado: Dictionary = EscenarioExploracion.buscar(&"combate")
	var estados: Array[String] = []
	var betas: Array[StringName] = []
	for artefactos: Array in [[], ["parche_beta"], ["parche_beta"]]:
		var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
		flujo.continuar(_datos(hallado, {"artefactos": artefactos, "rng_combate": "123456789"}))
		estados.append(str(Juego.rng.state))
		betas.append(flujo.sala.jugador.mejoras.estado_beta)
		flujo.free()
	var correcto: bool = estados[0] == estados[1] and betas[1] != &"" and betas[1] == betas[2]
	return "" if correcto else "El Parche beta gastó el azar de combate al montar la sala (%s) o no es estable (%s)" % [estados, betas]


## B-025: si el renombrado del .tmp falla (archivo en uso en Windows) se reintenta; si sigue fallando y el principal
## ya no existe, el .tmp se queda y leer() lo recupera; si el principal sigue, queda intacto.
func test_renombrado_fallido_no_pierde_el_guardado(_arbol: SceneTree) -> String:
	var original: Callable = Guardado.renombrar
	var fallas: Array[String] = []
	var base: Dictionary = Guardado.nuevo()
	base["meta"]["datos"] = 11
	EscenarioGuardado.borrar(RUTA)
	if Guardado.escribir(base, RUTA) != OK:
		fallas.append("no se pudo escribir el guardado de partida")
	var nuevo: Dictionary = Guardado.nuevo()
	nuevo["meta"]["datos"] = 22
	# 1) Falla dos veces y a la tercera sale: el reintento lo salva.
	var intentos: Array[int] = [0]
	Guardado.renombrar = func(desde: String, hasta: String) -> Error:
		intentos[0] += 1
		return ERR_FILE_CANT_WRITE if intentos[0] < 3 else DirAccess.rename_absolute(desde, hasta)
	if Guardado.escribir(nuevo, RUTA) != OK or int(Guardado.leer(RUTA)["meta"]["datos"]) != 22:
		fallas.append("el reintento del renombrado no guardó")
	# 2) El renombrado borra el principal y falla siempre (lo que hacía perder el guardado).
	nuevo["meta"]["datos"] = 33
	Guardado.renombrar = func(_desde: String, hasta: String) -> Error:
		if FileAccess.file_exists(hasta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(hasta))
		return ERR_FILE_CANT_WRITE
	if Guardado.escribir(nuevo, RUTA) == OK:
		fallas.append("un renombrado fallido devolvió OK")
	if not FileAccess.file_exists(RUTA + ".tmp"):
		fallas.append("se borró el .tmp sin principal")
	Guardado.renombrar = original
	if int(Guardado.leer(RUTA)["meta"]["datos"]) != 33 or not FileAccess.file_exists(RUTA):
		fallas.append("leer() no recuperó el .tmp")
	# 3) Falla siempre con el principal intacto: el principal se conserva y no queda .tmp.
	Guardado.renombrar = func(_desde: String, _hasta: String) -> Error: return ERR_FILE_CANT_WRITE
	nuevo["meta"]["datos"] = 44
	Guardado.escribir(nuevo, RUTA)
	Guardado.renombrar = original
	if FileAccess.file_exists(RUTA + ".tmp") or int(Guardado.leer(RUTA)["meta"]["datos"]) != 33:
		fallas.append("con el principal intacto se perdió el principal o quedó el .tmp")
	EscenarioGuardado.borrar(RUTA)
	return "" if fallas.is_empty() else "B-025: " + ", ".join(fallas)
