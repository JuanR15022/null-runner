extends RefCounted

## Llaves de acceso (GDD §14.2; V2.5 B5): tope en mano y cupo por sector, HUD; salen de tienda, PROXY, sala oculta,
## Cartero y eventos (ya no de élites ni desafíos); abren cofres y bóvedas, que también se fuerzan con bits o se rompen
## con vida máxima. Ninguna cerradura queda en la ruta crítica.

func test_maximo_y_gasto(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	var exploracion: Exploracion = flujo.exploracion
	# Cupo del sector: por muchas que se pidan, solo entran LLAVES_SECTOR de fuentes normales.
	var ganadas: int = exploracion.sumar_llaves(5, "tienda")
	var correcto: bool = ganadas == DatosSecretos.LLAVES_SECTOR and Juego.partida["llaves"] == DatosSecretos.LLAVES_SECTOR
	correcto = correcto and exploracion.sumar_llaves(1, "oculta") == 0 and Exploracion.cupo_llaves() == 0
	# Las de una decisión (pactos, eventos) se saltan el cupo del sector, pero no el tope en mano.
	exploracion.sumar_llaves(5, "sucesos")
	correcto = correcto and Juego.partida["llaves"] == DatosSecretos.LLAVES_MAX
	correcto = correcto and exploracion.gastar_llave() and Juego.partida["llaves"] == DatosSecretos.LLAVES_MAX - 1
	exploracion.sumar_llaves(-10)
	correcto = correcto and Juego.partida["llaves"] == 0 and not exploracion.puede_abrir() and not exploracion.gastar_llave()
	# Sector nuevo: el cupo vuelve.
	Juego.partida["zona"] = 2
	correcto = correcto and Exploracion.cupo_llaves() == DatosSecretos.LLAVES_SECTOR
	flujo.free()
	return "" if correcto else "Tope en mano %d, cupo por sector %d y gasto" % [DatosSecretos.LLAVES_MAX, DatosSecretos.LLAVES_SECTOR]


func test_llave_suelta_de_sala_oculta_sin_elite(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	var llave: Interactuable = EscenarioExploracion.poner(flujo, &"llave")
	var correcto: bool = flujo.exploracion.interactuar(llave) and Juego.partida["llaves"] == 1 and llave.usado
	# Con el cupo del sector gastado, otra llave suelta se queda en el suelo.
	var otra: Interactuable = EscenarioExploracion.poner(flujo, &"llave")
	correcto = correcto and not flujo.exploracion.interactuar(otra) and not otra.usado and Juego.partida["llaves"] == 1
	flujo.free()
	# V2.5: la élite y el desafío ya no dan llave.
	var elite: Partida = EscenarioExploracion.flujo_en(arbol, &"elite")
	elite.exploracion.al_despejar(elite.sala)
	correcto = correcto and Juego.partida["llaves"] == 0
	elite.free()
	return "" if correcto else "La llave suelta da una (dentro del cupo) y la élite ninguna"


func test_hud_muestra_llaves(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"llaves": 2})
	var hud: Hud = Hud.new()
	hud.sala = flujo.sala
	hud.flujo = flujo
	arbol.root.add_child(hud)
	var correcto: bool = hud._llaves.text.begins_with(hud.tr("HUD_LLAVES") % [2, DatosSecretos.LLAVES_MAX])
	hud.free()
	flujo.free()
	return "" if correcto else "El HUD debe mostrar las llaves"


func test_cerraduras_de_cofre_y_boveda(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"bits": 0})
	var cofre: Interactuable = EscenarioExploracion.poner(flujo, &"cofre", {"cerradura": true})
	var boveda: Interactuable = EscenarioExploracion.poner(flujo, &"boveda")
	var correcto: bool = not flujo.exploracion.interactuar(cofre) and not flujo.exploracion.interactuar(boveda)
	correcto = correcto and not cofre.usado and not boveda.usado
	flujo.exploracion.sumar_llaves(1, "tienda")
	Juego.partida["sudo"] = true
	# Sin pantalla: primero la llave, luego el sudo.
	correcto = correcto and flujo.exploracion.interactuar(boveda) and Juego.partida["sudo"] and Juego.partida["llaves"] == 0
	correcto = correcto and flujo.exploracion.interactuar(cofre) and not Juego.partida["sudo"] and cofre.usado and boveda.usado
	flujo.free()
	return "" if correcto else "Cofre con cerradura y bóveda gastan una llave (o el sudo) cada uno"


## V2.5 (B5): abrir sin llave cuesta otra cosa: forzar con bits o romper a costa de vida máxima.
func test_alternativas_forzar_y_romper(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"bits": DatosSecretos.FORZAR_BITS - 1})
	var exploracion: Exploracion = flujo.exploracion
	var cofre: Interactuable = EscenarioExploracion.poner(flujo, &"cofre", {"cerradura": true})
	var fallo: String = ""
	if exploracion._resolver_cerradura(&"forzar", cofre) or cofre.usado or Juego.partida["bits"] != DatosSecretos.FORZAR_BITS - 1:
		fallo = "Forzar sin bits suficientes no debe abrir ni cobrar"
	Juego.partida["bits"] = DatosSecretos.FORZAR_BITS + 5
	# El cofre cerrado trae COFRE_CERRADO_BITS de premio: lo que queda es eso menos lo pagado.
	if fallo.is_empty() and (not exploracion._resolver_cerradura(&"forzar", cofre) or not cofre.usado or Juego.partida["bits"] != 5 + DatosSecretos.COFRE_CERRADO_BITS):
		fallo = "Forzar cobra %d bits y abre (usado %s, bits %d)" % [DatosSecretos.FORZAR_BITS, cofre.usado, Juego.partida["bits"]]
	var boveda: Interactuable = EscenarioExploracion.poner(flujo, &"boveda")
	var maxima: float = flujo.sala.jugador.salud.maxima()
	if fallo.is_empty() and (not exploracion._resolver_cerradura(&"romper", boveda) or not boveda.usado):
		fallo = "Romper debe abrir la bóveda"
	var esperada: float = maxima - roundf(maxima * DatosSecretos.ROMPER_VIDA_MAX)
	if fallo.is_empty() and not is_equal_approx(flujo.sala.jugador.salud.maxima(), esperada):
		fallo = "Romper quita el %d %% de vida máxima: %.1f -> %.1f (esperada %.1f)" % [roundi(DatosSecretos.ROMPER_VIDA_MAX * 100.0), maxima, flujo.sala.jugador.salud.maxima(), esperada]
	if fallo.is_empty() and Juego.partida["llaves"] != 0:
		fallo = "Las alternativas no tocan las llaves"
	var otro: Interactuable = EscenarioExploracion.poner(flujo, &"cofre", {"cerradura": true})
	if fallo.is_empty() and (exploracion._resolver_cerradura(&"salir", otro) or otro.usado):
		fallo = "Dejarla cerrada no abre"
	flujo.free()
	return fallo


## V2.5 (B5): con pantalla, la cerradura pregunta y enseña cada opción con su coste (y bloquea la que no se puede pagar).
func test_cerradura_pregunta_con_costes(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"bits": 10})
	flujo.decision_manual = true
	var preguntas: Array = []
	flujo.pregunta.connect(func(pasos: Array[Dictionary]) -> void: preguntas.append(pasos))
	var cofre: Interactuable = EscenarioExploracion.poner(flujo, &"cofre", {"cerradura": true})
	var fallo: String = ""
	if not flujo.exploracion.interactuar(cofre) or cofre.usado or preguntas.size() != 1:
		fallo = "La cerradura debe preguntar sin abrir"
	else:
		var opciones: Array = preguntas[0][0]["opciones"]
		var ids: Array[StringName] = []
		for opcion: Dictionary in opciones:
			ids.append(StringName(opcion["id"]))
			var texto: String = TranslationServer.translate(opcion["texto"])
			if opcion.has("args"):
				texto = texto % opcion["args"]
			if texto.contains("%d"):
				fallo = "Texto sin formatear: %s" % texto
		if ids != [&"llave", &"forzar", &"romper", &"salir"]:
			fallo = "Opciones de la cerradura: %s" % str(ids)
		elif not opciones[0].has("bloqueo") or not opciones[1].has("bloqueo") or opciones[2].has("bloqueo"):
			fallo = "Sin llaves ni bits, solo romper y dejarla quedan libres: %s" % str(opciones)
		elif int(opciones[1]["args"][0]) != DatosSecretos.FORZAR_BITS:
			fallo = "Forzar debe enseñar su precio"
	if fallo.is_empty():
		flujo.responder(&"salir")
		if cofre.usado:
			fallo = "Dejarla cerrada no abre"
	flujo.free()
	return fallo


## V2.5 (B5): la llave de la tienda cuesta DatosTienda.LLAVE y deja de venderse cuando no cabe (tope o cupo del sector).
func test_tienda_llave_coste_y_cupo(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"tienda", Callable(), &"rompehielos", {"bits": 200})
	if flujo == null or flujo.tienda == null:
		return "No hay tienda"
	flujo._al_limpiar(true, {})
	var fallo: String = ""
	var bits: int = int(Juego.partida["bits"])
	if flujo.tienda.precio(&"llave") != DatosTienda.LLAVE:
		fallo = "Precio de la llave"
	elif not flujo.comprar(&"llave") or Juego.partida["llaves"] != 1 or Juego.partida["bits"] != bits - DatosTienda.LLAVE:
		fallo = "Comprar una llave cobra %d bits (llaves %d, bits %d -> %d)" % [DatosTienda.LLAVE, Juego.partida["llaves"], bits, Juego.partida["bits"]]
	elif DatosSecretos.LLAVES_SECTOR == 1 and flujo.tienda.disponible(&"llave", flujo.sala.jugador):
		fallo = "Con el cupo del sector lleno la tienda no vende más llaves"
	# Forzar una cerradura cuesta más que comprar la llave: la llave es la opción barata, pero escasa.
	if fallo.is_empty() and DatosSecretos.FORZAR_BITS <= DatosTienda.LLAVE:
		fallo = "Forzar (%d) debe costar más que la llave (%d)" % [DatosSecretos.FORZAR_BITS, DatosTienda.LLAVE]
	flujo.free()
	return fallo


## V2.5 (B5): una partida guardada con más llaves que el tope nuevo (antes 3) carga, las conserva hasta gastarlas y no
## gana más mientras pase del tope.
func test_guardado_con_mas_llaves_que_el_tope(arbol: SceneTree) -> String:
	var legado: int = DatosSecretos.LLAVES_MAX_LEGADO
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"llaves": legado})
	var foto: Dictionary = flujo.foto_sala()
	var fallo: String = ""
	if not Guardado.partida_valida(foto) or int(foto["llaves"]) != legado:
		fallo = "Una partida con %d llaves debe seguir siendo válida" % legado
	elif Juego.partida["llaves"] != legado:
		fallo = "Al continuar se conservan las %d llaves" % legado
	elif flujo.exploracion.sumar_llaves(1, "sucesos") != 0 or Exploracion.cupo_llaves() != 0:
		fallo = "Por encima del tope no se gana ninguna"
	elif not flujo.exploracion.gastar_llave() or Juego.partida["llaves"] != legado - 1:
		fallo = "Gastar quita solo una"
	foto["llaves"] = DatosSecretos.LLAVES_MAX_LEGADO + 1
	if fallo.is_empty() and Guardado.partida_valida(foto):
		fallo = "Más llaves de las que nunca se pudieron tener es un guardado roto"
	flujo.free()
	return fallo


func test_llaves_son_mas_escasas_que_las_cerraduras(_arbol: SceneTree) -> String:
	for semilla: int in range(1, 25):
		Juego.iniciar_partida(&"rompehielos", semilla)
		for zona: int in range(1, DatosZonas.ESCALA.size() + 1):
			var fijos: Array[StringName] = MapaSector.garantizados(zona, Juego.rng_mundo(0, DatosMapa.FLUJO_GARANTIAS))
			var mapa: Dictionary = MapaSector.generar(zona, Juego.rng_mundo(zona, DatosMapa.FLUJO_MAPA), fijos)
			var cerraduras: int = 0
			for nodo: Dictionary in mapa["nodos"].values():
				cerraduras += int(nodo["tipo"] == &"boveda" or nodo["cerradura"])
			if cerraduras <= DatosSecretos.LLAVES_SECTOR:
				return "Semilla %d zona %d: %d cerraduras para un tope de %d llaves obtenidas" % [semilla, zona, cerraduras, DatosSecretos.LLAVES_SECTOR]
	return ""


func test_mapa_rechaza_cerraduras_en_ruta_critica(_arbol: SceneTree) -> String:
	for semilla: int in range(1, 25):
		Juego.iniciar_partida(&"rompehielos", semilla)
		for zona: int in range(1, DatosZonas.ESCALA.size() + 1):
			var fijos: Array[StringName] = MapaSector.garantizados(zona, Juego.rng_mundo(0, DatosMapa.FLUJO_GARANTIAS))
			var mapa: Dictionary = MapaSector.generar(zona, Juego.rng_mundo(zona, DatosMapa.FLUJO_MAPA), fijos)
			var fallo: String = MapaSector.validar(mapa)
			if not fallo.is_empty():
				return fallo
			for id: int in [mapa["entrada"], DatosMapa.COLUMNA_ELITE, mapa["jefe"]]:
				mapa["nodos"][id]["cerradura"] = true
				if MapaSector.validar(mapa).is_empty():
					return "Semilla %d zona %d: el validador acepta cerradura en nodo crítico %d" % [semilla, zona, id]
				mapa["nodos"][id]["cerradura"] = false
	return ""


## V2.5 (B5): el bot compra llave solo si tiene por delante (alcanzables y sin visitar) más cerraduras de las que puede abrir.
func test_bot_cuenta_cerraduras_por_delante(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"entrada")
	if flujo == null:
		return "No hay entrada"
	var mapa: Dictionary = flujo.mapa_sector()
	var esperadas: Array[int] = []
	for id: int in MapaSector.alcanzables(mapa, int(Juego.partida["nodo"])):
		if MapaSector.tiene_cerradura(MapaSector.buscar(mapa, id)):
			esperadas.append(id)
	var fallo: String = ""
	if esperadas.size() < DatosMapa.CERRADURAS_MIN or ControlBot.cerraduras_por_delante(flujo) != esperadas.size():
		fallo = "Desde la entrada se ven %d cerraduras (cuenta del bot %d)" % [esperadas.size(), ControlBot.cerraduras_por_delante(flujo)]
	Juego.partida["visitados"] = esperadas.duplicate()
	if fallo.is_empty() and ControlBot.cerraduras_por_delante(flujo) != 0:
		fallo = "Las cerraduras ya visitadas no cuentan"
	flujo.free()
	return fallo
