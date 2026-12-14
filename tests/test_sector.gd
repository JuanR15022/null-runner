extends RefCounted

## Mapa de nodos del sector (GDD §14.1): garantías en 2000 semillas, puertas de la sala y niebla.

func test_garantias_en_2000_semillas(_arbol: SceneTree) -> String:
	var tipos: Dictionary = {}
	for semilla: int in range(2000):
		Juego.iniciar_partida(&"rootkit", semilla * 7919 + 13)
		var fijos_rng: RandomNumberGenerator = Juego.rng_mundo(0, DatosMapa.FLUJO_GARANTIAS)
		var garantizados: Dictionary = {}
		for zona: int in range(1, DatosZonas.ESCALA.size() + 1):
			fijos_rng.seed = Juego.semilla_mundo(Juego.partida["semilla"], 0, DatosMapa.FLUJO_GARANTIAS)
			var fijos: Array[StringName] = MapaSector.garantizados(zona, fijos_rng)
			var mapa: Dictionary = MapaSector.generar(zona, Juego.rng_mundo(zona, DatosMapa.FLUJO_MAPA), fijos)
			var motivo: String = MapaSector.validar(mapa)
			if motivo != "":
				return "Semilla %d, zona %d: %s" % [semilla, zona, motivo]
			var tiendas_alcanzables: int = 0
			var alcanzables: Dictionary = MapaSector.alcanzables(mapa, mapa["entrada"])
			for id: int in mapa["nodos"]:
				var nodo: Dictionary = mapa["nodos"][id]
				tipos[nodo["tipo"]] = true
				if nodo["tipo"] == &"tienda" and alcanzables.has(id):
					tiendas_alcanzables += 1
				if nodo["opcional"] and nodo["tipo"] in fijos and mapa["nodos"][_padre(mapa, id)]["carril"] == 0:
					garantizados[nodo["tipo"]] = true
			var con_atajo: bool = false
			for id: int in mapa["nodos"]:
				con_atajo = con_atajo or mapa["nodos"][id]["tipo"] == &"atajo"
			# Sin atajos el camino más corto es de 8 salas; con atajo, de 7 (B-007).
			if tiendas_alcanzables < 1 or MapaSector.camino_minimo(mapa, false) != 8 or (con_atajo and MapaSector.camino_minimo(mapa) != 7):
				return "Semilla %d: tienda o camino mínimo" % semilla
		# Entre los tres sectores salen los seis tipos opcionales colgando de la columna vertebral.
		if garantizados.size() != DatosMapa.OPCIONALES.size():
			return "Semilla %d: faltan opcionales garantizados (%s)" % [semilla, garantizados.keys()]
	for tipo: StringName in DatosMapa.TIPOS:
		if not tipos.has(tipo):
			return "Nunca se generó el tipo %s" % tipo
	return ""


func _padre(mapa: Dictionary, id: int) -> int:
	for otro: int in mapa["nodos"]:
		if id in mapa["nodos"][otro]["salidas"]:
			return otro
	return -1


func test_validar_detecta_mapas_rotos(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 5)
	var base: Dictionary = MapaSector.generar(1, Juego.rng_mundo(1, -1))
	if MapaSector.validar(base) != "":
		return "El mapa base debe ser válido"
	var sin_elite: Dictionary = base.duplicate(true)
	sin_elite["nodos"][5]["salidas"].append(DatosMapa.COLUMNA_JEFE)
	if MapaSector.validar(sin_elite) == "":
		return "Un atajo al jefe salta la élite obligatoria"
	var sin_salida: Dictionary = base.duplicate(true)
	sin_salida["nodos"][1]["salidas"].clear()
	if MapaSector.validar(sin_salida) == "":
		return "Un nodo sin salida debe fallar"
	var sin_tienda: Dictionary = base.duplicate(true)
	for id: int in sin_tienda["nodos"]:
		if sin_tienda["nodos"][id]["tipo"] == &"tienda":
			sin_tienda["nodos"][id]["tipo"] = &"combate"
	return "" if MapaSector.validar(sin_tienda) != "" else "Sin tienda debe fallar"


func test_puertas_llevan_a_los_nodos_conectados(arbol: SceneTree) -> String:
	for semilla: int in [11, 12, 13]:
		var flujo: Partida = Partida.new()
		flujo.persistir = false
		arbol.root.add_child(flujo)
		flujo.empezar(&"rompehielos", semilla, false)
		var pasos: int = 0
		while not flujo.acabada and pasos < 40:
			var nodo: Dictionary = flujo.nodo_actual()
			var sala: Sala = flujo.sala
			if sala.puertas.size() != (1 if nodo["tipo"] == &"jefe" else nodo["salidas"].size()):
				flujo.free()
				return "Puertas distintas de las salidas del nodo %d" % nodo["id"]
			for i: int in range(sala.puertas.size()):
				if nodo["tipo"] != &"jefe" and (sala.destinos[i] != nodo["salidas"][i] or not sala.datos.alcanzable(sala.datos.puertas[i])):
					flujo.free()
					return "Puerta %d no lleva a su nodo" % i
			var eleccion: int = pasos % sala.puertas.size()
			var destino: int = sala.destinos[eleccion]
			var zona: int = Juego.partida["zona"]
			sala.despejada = true
			flujo.en_tienda = false
			flujo.ofertas.clear()
			sala.jugador.global_position = sala.puertas[eleccion].global_position
			if not flujo.usar_puerta(eleccion):
				var motivo: String = "No pudo usar la puerta (%s, cambiando %s, tienda %s, ofertas %s)" % [nodo["tipo"], flujo._cambiando, flujo.en_tienda, flujo.ofertas]
				flujo.free()
				return motivo
			await arbol.process_frame
			if flujo.acabada:
				break
			if nodo["tipo"] == &"jefe":
				if Juego.partida["zona"] != zona + 1 or Juego.partida["nodo"] != 0:
					flujo.free()
					return "El portal del jefe no lleva al sector siguiente"
			elif Juego.partida["nodo"] != destino or flujo.sala.tipo != flujo.nodo_actual()["tipo"] or Juego.partida["sala"] != flujo.nodo_actual()["col"]:
				flujo.free()
				return "La puerta no llevó al nodo conectado"
			pasos += 1
		var acabada: bool = flujo.acabada
		flujo.free()
		if not acabada:
			return "La partida no terminó recorriendo el mapa"
	return ""


func test_niebla_segun_antena_meta_y_ls(arbol: SceneTree) -> String:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	flujo.empezar(&"rootkit", 77, false)
	var mapa: Dictionary = flujo.mapa_sector()
	var correcto: bool = not Exploracion.revelado()
	correcto = correcto and not MapaSector.visible(mapa, DatosMapa.COLUMNA_ELITE, 0, [], false) and MapaSector.visible(mapa, 1, 0, [], false)
	Juego.partida["revelado"] = [1]
	correcto = correcto and Exploracion.revelado()
	Juego.partida["revelado"] = []
	Juego.partida["meta_nodos"]["utilidad_mapa"] = 1
	correcto = correcto and Exploracion.revelado()
	Juego.partida["meta_nodos"].erase("utilidad_mapa")
	Juego.partida["artefactos"].append(&"antena")
	correcto = correcto and Exploracion.revelado()
	var vista: VistaMapa = VistaMapa.crear(flujo, true)
	arbol.root.add_child(vista)
	await arbol.process_frame
	vista.free()
	flujo.free()
	return "" if correcto else "Niebla del mapa"
