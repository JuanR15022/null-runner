extends RefCounted

## Revisión de Gemini sobre X3 (fase X4): B-019..B-022 y sus P3 (puntos 7–10 de docs/tareas/revision-faseX3.md).
## Principio: al continuar, el estado es exactamente el del último punto de control.

const RUTA: String = "user://prueba_revision_x4.json"


func _datos(hallado: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", hallado["semilla"])
	datos.merge({"zona": hallado["zona"], "sala": hallado["nodo"]["col"], "nodo": hallado["nodo"]["id"], "bits": 100, "datos": 20}, true)
	datos.merge(extra, true)
	return datos


## Continúa en la sala, la despeja sin combate y espera a que quede en calma.
func _despejar(flujo: Partida, arbol: SceneTree, datos: Dictionary) -> bool:
	flujo.continuar(datos)
	flujo.sala.oleadas.clear()
	return await EscenarioExploracion.esperar_despejada(flujo, arbol)


## B-019: el premio del NPC escondido (después de encontrarlo) va al guardado; antes se guardaba a mitad de efectos.
func test_npc_escondido_guarda_todo_su_premio(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	var fallas: Array[String] = []
	# Cada NPC da su premio después del efecto "npc" (que guarda la historia).
	var casos: Array[Array] = [[&"el_cartero", &"firmar", "llaves"], [&"abuela_cobol", &"escuchar", "datos"], [&"cuatro_cero_cuatro", &"saludar", "bits"]]
	for caso: Array in casos:
		EscenarioGuardado.borrar(RUTA)
		EscenarioGuardado.estado_limpio()
		var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA)
		flujo.decision_manual = true
		var listo: bool = await _despejar(flujo, arbol, _datos(EscenarioExploracion.buscar(&"combate"), {"llaves": 0}))
		var evento: Interactuable = EscenarioExploracion.poner(flujo, &"evento", {"evento": String(caso[0])})
		flujo.exploracion.interactuar(evento)
		listo = listo and flujo.esperando_respuesta()
		flujo.responder(caso[1])
		while flujo.esperando_respuesta():
			flujo.responder(&"")
		listo = listo and await EscenarioExploracion.esperar_guardado(flujo, arbol)
		var leido: Dictionary = Guardado.leer(RUTA)
		var campo: String = caso[2]
		var en_memoria: int = int(Juego.partida[campo])
		flujo.free()
		var partida: Variant = leido["partida"]
		if not listo or not partida is Dictionary:
			fallas.append("%s: no se guardó" % caso[0])
		elif int(partida[campo]) != en_memoria or int(leido["historia"]["escondidos"].get(String(DatosEventos.EVENTOS[caso[0]]["npc"]), 0)) != 1:
			fallas.append("%s: %s en disco %d, en memoria %d" % [caso[0], campo, int(partida[campo]), en_memoria])
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	return "" if fallas.is_empty() else "El guardado se escribió a mitad de los efectos del NPC: " + ", ".join(fallas)


## B-020: continuar en la sala despejada donde se hackeó la terminal no gasta el comando rm recién ganado.
func test_rm_ganado_sigue_al_continuar_la_sala(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.estado_limpio()
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA)
	var correcto: bool = await _despejar(flujo, arbol, _datos(EscenarioExploracion.buscar(&"combate")))
	# La terminal de esta sala acaba de ejecutar rm: el tipo queda para la siguiente sala con combate.
	flujo.exploracion.ejecutar_comando(&"rm")
	var tipo: String = String(Juego.partida["rm_tipo"])
	flujo.marcar_punto_control()
	correcto = correcto and tipo != "" and await EscenarioExploracion.esperar_guardado(flujo, arbol)
	flujo.free()
	var guardada: Variant = EscenarioGuardado.reiniciar(RUTA)
	correcto = correcto and guardada is Dictionary and guardada["despejada"] and String(guardada["rm_tipo"]) == tipo
	if correcto:
		for _vez: int in range(2):
			var otro: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA)
			otro.continuar(EscenarioGuardado.reiniciar(RUTA))
			correcto = correcto and otro.sala.sin_combate and String(Juego.partida["rm_tipo"]) == tipo and String(Juego.partida["rm_sala"]) == ""
			otro.free()
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	return "" if correcto else "Continuar la sala despejada gastó el comando rm que era para la siguiente"


## B-021: la regeneración al despejar se aplica una sola vez: ni al continuar la sala despejada ni tras reabrirla.
func test_regenerar_sala_una_sola_vez(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	var nodos: Dictionary = {"defensa_regenerar_sala": 1}
	var hallado: Dictionary = EscenarioExploracion.buscar(&"combate")
	var fallas: Array[String] = []
	# Continuar la sala ya despejada (punto de control): no cura.
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
	flujo.continuar(_datos(hallado, {"vida": 50.0, "despejada": true, "meta_nodos": nodos}))
	await EscenarioExploracion.esperar_despejada(flujo, arbol)
	await arbol.physics_frame
	if not is_equal_approx(flujo.sala.jugador.salud.vida, 50.0):
		fallas.append("al continuar: %.1f" % flujo.sala.jugador.salud.vida)
	flujo.free()
	# Primer despeje real: cura; reabrir con una pelea extra y despejarla otra vez: no vuelve a curar.
	var nuevo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
	await _despejar(nuevo, arbol, _datos(hallado, {"vida": 50.0, "meta_nodos": nodos}))
	var salud: Salud = nuevo.sala.jugador.salud
	var curada: float = 50.0 + salud.maxima() * DatosMeta.bono(&"defensa_regenerar_sala")
	if not is_equal_approx(salud.vida, curada):
		fallas.append("primer despeje: %.1f en vez de %.1f" % [salud.vida, curada])
	salud.invulnerable = true
	var oleada: Array[StringName] = [&"escaner"]
	nuevo.exploracion.pelea([oleada], 0, [])
	for _paso: int in range(1200):
		if nuevo.sala.despejada and not nuevo.exploracion.ocupada() and nuevo.sala.en_calma():
			break
		EscenarioGuardado.paso(nuevo, arbol)
		await arbol.physics_frame
	if not nuevo.sala.despejada or not is_equal_approx(salud.vida, curada):
		fallas.append("tras reabrir: %.1f en vez de %.1f" % [salud.vida, curada])
	nuevo.free()
	EscenarioGuardado.restaurar_estado(estado)
	return "" if fallas.is_empty() else "Regenerar sala curó de más: " + ", ".join(fallas)


## B-022: liberar a BIT con una oferta de exploit pendiente no escribe la historia antes que la partida.
func test_liberar_bit_guarda_historia_y_partida_juntas(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.estado_limpio()
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA)
	flujo.decision_manual = true
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", 992)
	datos.merge({"zona": 1, "sala": DatosMapa.COLUMNA_JEFE, "nodo": DatosMapa.COLUMNA_JEFE}, true)
	flujo.continuar(datos)
	flujo.sala.jefe = null
	flujo.sala.oleadas.clear()
	# Sube de nivel con el XP del jefe: queda una oferta de exploit pendiente (la sala no está estable).
	Juego.ganar_xp(Juego.xp_siguiente())
	flujo._al_limpiar(true, {})
	var correcto: bool = not flujo.ofertas.is_empty() and flujo.decidir(&"bit", &"liberar")
	var antes: Dictionary = Guardado.leer(RUTA)
	correcto = correcto and not antes["historia"]["bit_en_hub"] and antes["partida"] is Dictionary and not antes["partida"]["despejada"]
	correcto = correcto and not antes["partida"]["decisiones"].has("bit")
	# Elegida la oferta, la sala queda estable y se guardan las dos cosas a la vez.
	flujo.elegir(flujo.ofertas[0])
	correcto = correcto and await EscenarioExploracion.esperar_guardado(flujo, arbol)
	flujo.free()
	var despues: Dictionary = Guardado.leer(RUTA)
	correcto = correcto and despues["historia"]["bit_en_hub"] and despues["partida"]["despejada"] and String(despues["partida"]["decisiones"].get("bit", "")) == "liberar"
	if correcto:
		var otro: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
		otro.continuar(EscenarioGuardado.reiniciar(RUTA))
		correcto = otro.sala.sin_combate and not otro.decidir(&"bit", &"absorber") and Guardado.historia["bit_en_hub"]
		otro.free()
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	return "" if correcto else "Liberar a BIT escribió la historia sin el punto de control de la partida"


## P3-7: al recolocar una partida de otro generador de mapas no queda nada de la sala anterior.
func test_migracion_de_mapa_limpia_la_sala_anterior(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
	var datos: Dictionary = _datos(EscenarioExploracion.buscar(&"combate"), {"mapa_version": DatosMapa.VERSION - 1,
		"evento_sorpresa": {"evento": "fork", "x": 3, "y": 3}, "sala_registrada": true,
		"tienda_sala": {"articulos": {"curar": "curar"}, "vendidos": []}, "rm_sala": "escaner"})
	flujo.continuar(datos)
	var partida: Dictionary = Juego.partida
	var correcto: bool = int(partida["nodo"]) == 0 and partida["evento_sorpresa"].is_empty() and not partida["sala_registrada"]
	correcto = correcto and partida["tienda_sala"].is_empty() and String(partida["rm_sala"]) == ""
	correcto = correcto and EscenarioExploracion.objetos(flujo, &"evento").is_empty()
	flujo.free()
	return "" if correcto else "La migración de mapa dejó estado de la sala anterior"


## P3-8: la élite de una pelea opcional sin artefactos por dar entrega bits y no gasta hueco del tope.
func test_elite_opcional_sin_artefactos_da_bits(arbol: SceneTree) -> String:
	var todos: Array = []
	for id: StringName in DatosArtefactos.CATALOGO:
		todos.append(String(id))
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"artefactos": todos})
	var bits: int = int(Juego.partida["bits"])
	var permitido: bool = flujo.exploracion.permiso_artefacto_opcional()
	var correcto: bool = not permitido and int(Juego.partida["bits"]) == bits + DatosSecretos.BOVEDA_SIN_ARTEFACTOS_BITS
	correcto = correcto and int(Juego.partida.get("artefactos_sector", {}).get("1", 0)) == 0
	flujo.free()
	return "" if correcto else "Sin artefactos disponibles la élite opcional gastó el tope sin dar nada"


## P3-9: continuar un desafío ya despejado no lo vuelve a preparar.
func test_desafio_despejado_no_se_prepara(arbol: SceneTree) -> String:
	var hallado: Dictionary = EscenarioExploracion.buscar(&"desafio")
	var correcto: bool = true
	for despejada: bool in [false, true]:
		var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, false)
		flujo.continuar(_datos(hallado, {"despejada": despejada}))
		correcto = correcto and (flujo.sala.desafio == null) == despejada
		for hijo: Node in flujo.sala.get_children():
			if hijo is Desafio:
				correcto = correcto and not despejada
		flujo.free()
	return "" if correcto else "El desafío ya despejado se volvió a preparar al continuar"


## P3-10: el guardado rechaza ataques y habilidades usadas que no sean números no negativos.
func test_guardado_valida_ataques_y_habilidades(_arbol: SceneTree) -> String:
	var correcto: bool = true
	for clave: String in ["ataques", "habilidades_usadas"]:
		for valor: Variant in [3, -1, "x"]:
			var datos: Dictionary = Guardado.nuevo()
			var partida: Dictionary = Juego.datos_iniciales(&"rompehielos", 5)
			partida[clave] = valor
			datos["partida"] = partida
			correcto = correcto and Guardado._valido(datos) == (valor is int and valor >= 0)
	return "" if correcto else "El guardado aceptó ataques o habilidades usadas no válidos"
