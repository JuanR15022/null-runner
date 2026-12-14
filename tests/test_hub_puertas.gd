extends RefCounted

## V2.2: ninguna puerta del hub lleva a ninguna parte. Se recorren todas las entradas (una por zona con la madre abierta)
## en varios estados de progreso: la abierta tiene pasillo de suelo detrás y su zona se alcanza andando desde la Plaza;
## la bloqueada sale sellada (candado + cartel con lo que la abre, en español e inglés) y detrás hay muro. No hay más arcos
## que entradas (antes cada zona llevaba un arco en su muro de arriba, hubiera pasillo o no).

const ESCONDIDOS: Array[String] = ["cuatro_cero_cuatro", "kernel_panico", "cartero", "abuela_cobol"]


## Estados de progreso que se recorren: nada, cada condición por separado, a medias y todo.
static func _estados() -> Array[Array]:
	var todo: Dictionary = {"fragmentos": ["diario_1"], "bit_en_hub": true, "escondidos_hub": ESCONDIDOS.duplicate()}
	return [
		[{}, []],
		[{"fragmentos": ["diario_1"]}, []],
		[{"bit_en_hub": true}, []],
		[{"escondidos_hub": ["kernel_panico"]}, []],
		[{"escondidos_hub": ["kernel_panico", "cartero"]}, ["a"]],
		[{"escondidos_hub": ["cartero", "abuela_cobol"]}, []],
		[todo, []],
		[todo, ["a", "b"]],
	]


func _meta(finales: Array) -> Dictionary:
	return {"datos": 0, "victorias": finales.size(), "partidas": 3, "finales": finales, "nodos": {}, "sobrecarga": false}


func test_cada_entrada_lleva_a_su_zona_o_esta_sellada(_arbol: SceneTree) -> String:
	for estado: Array in _estados():
		var historia: Dictionary = estado[0]
		var meta: Dictionary = _meta(estado[1])
		var datos: DatosSala = Hub.crear_datos(historia, meta)
		var lista: Array[Dictionary] = DatosHub.entradas(historia, meta)
		var abiertas: Array[StringName] = DatosHub.abiertas(historia, meta)
		for entrada: Dictionary in lista:
			var zona: StringName = entrada["zona"]
			var tras: Vector2i = entrada["tras"]
			var centro: Vector2i = (DatosHub.ZONAS[zona]["rect"] as Rect2i).get_center()
			if not (entrada["madre"] as StringName) in abiertas:
				return "Entrada a %s en una zona madre cerrada" % zona
			if bool(entrada["abierta"]):
				if datos.tile_en(tras) != DatosSala.Tile.SUELO:
					return "La entrada abierta a %s no tiene pasillo detrás (%s)" % [zona, str(tras)]
				if not datos.alcanzable(centro):
					return "La entrada abierta a %s no lleva a su zona" % zona
			else:
				if datos.tile_en(tras) == DatosSala.Tile.SUELO:
					return "La entrada sellada a %s tiene suelo detrás (%s)" % [zona, str(tras)]
				if datos.alcanzable(centro):
					return "La zona %s está sellada pero se alcanza" % zona
		# Toda zona abierta (menos la Plaza) tiene su entrada, y no hay entradas repetidas.
		var con_entrada: Array[StringName] = []
		for entrada: Dictionary in lista:
			if entrada["zona"] in con_entrada:
				return "Entrada repetida a %s" % entrada["zona"]
			con_entrada.append(entrada["zona"])
		for zona: StringName in abiertas:
			if zona != &"plaza" and not zona in con_entrada:
				return "La zona abierta %s no tiene entrada" % zona
	return ""


## El pie de cada entrada cae justo sobre el hueco de 2 casillas del pasillo, en el muro de la madre.
func test_arco_de_cada_entrada_sobre_su_pasillo(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"fragmentos": ["diario_1"], "bit_en_hub": true, "escondidos_hub": ESCONDIDOS.duplicate()}
	var meta: Dictionary = _meta(["a"])
	var datos: DatosSala = Hub.crear_datos(historia, meta)
	var tile: float = float(DatosSala.TILE)
	var lista: Array[Dictionary] = DatosHub.entradas(historia, meta)
	if lista.size() != DatosHub.ORDEN.size() - 1:
		return "Con todo abierto se esperaban %d entradas, hay %d" % [DatosHub.ORDEN.size() - 1, lista.size()]
	for entrada: Dictionary in lista:
		var pie: Vector2 = entrada["pie"]
		var esquina: Vector2i = Vector2i((pie - Vector2(tile, tile * 2.0)) / tile)
		for y: int in range(esquina.y, esquina.y + 2):
			for x: int in range(esquina.x, esquina.x + 2):
				if datos.tile_en(Vector2i(x, y)) != DatosSala.Tile.SUELO:
					return "El arco de %s tapa una casilla que no es suelo (%d,%d)" % [entrada["zona"], x, y]
		var tras: Vector2i = entrada["tras"]
		if not Rect2i(esquina, Vector2i(2, 2)).has_point(tras):
			return "El arco de %s no enmarca la boca de su pasillo" % entrada["zona"]
	return ""


func _hub(arbol: SceneTree, historia: Dictionary) -> Partida:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.portal_manual = true
	flujo.historia = historia
	arbol.root.add_child(flujo)
	flujo.empezar(&"rompehielos", 321)
	return flujo


## En el hub real: un nodo por entrada; las selladas con candado y cartel; ningún arco de más.
func test_hub_real_sin_puertas_falsas(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	var fallo: String = ""
	for estado: Array in _estados():
		Juego.meta = _meta(estado[1])
		var historia: Dictionary = (estado[0] as Dictionary).duplicate(true)
		var flujo: Partida = _hub(arbol, historia)
		await arbol.process_frame
		var hub: Hub = flujo.hub_nodo
		var lista: Array[Dictionary] = DatosHub.entradas(historia, Juego.meta)
		var arcos: int = 0
		for hijo: Node in hub.get_children():
			var sprite: Sprite2D = hijo as Sprite2D
			if sprite != null and sprite.texture is AtlasTexture and (sprite.texture as AtlasTexture).region.size == Vector2(32, 32):
				arcos += 1
		var con_arte: bool = arcos > 0
		if con_arte and arcos != lista.size():
			fallo = "Hay %d arcos y %d entradas" % [arcos, lista.size()]
		for entrada: Dictionary in lista:
			var zona: StringName = entrada["zona"]
			var nodo: Node2D = hub.entradas.get(zona)
			if bool(entrada["abierta"]):
				if nodo is Hub.EntradaSellada:
					fallo = "La entrada abierta a %s sale sellada" % zona
				continue
			var sellada: Hub.EntradaSellada = nodo as Hub.EntradaSellada
			if sellada == null:
				fallo = "La entrada bloqueada a %s no está sellada" % zona
				continue
			if sellada.position.distance_to(entrada["pie"]) > 0.5:
				fallo = "El sellado de %s no está sobre su entrada" % zona
			if sellada.cartel == null or sellada.cartel.text.strip_edges().is_empty():
				fallo = "El sellado de %s no tiene cartel" % zona
			# El cartel aparece al acercarse y se quita al alejarse.
			flujo.sala.jugador.global_position = sellada.global_position + Vector2(0, -DatosSala.TILE)
			sellada._physics_process(0.016)
			if not sellada.cartel.visible:
				fallo = "El cartel del sellado de %s no sale al acercarse" % zona
			flujo.sala.jugador.global_position = sellada.global_position + Vector2(400, 400)
			sellada._physics_process(0.016)
			if sellada.cartel.visible:
				fallo = "El cartel del sellado de %s no se quita al alejarse" % zona
		flujo.free()
		if not fallo.is_empty():
			break
	Juego.meta = meta_previa
	return fallo


## Los textos del sellado existen en español y en inglés para todas las condiciones.
func test_textos_del_sellado_en_los_dos_idiomas(_arbol: SceneTree) -> String:
	var previo: String = TranslationServer.get_locale()
	var fallo: String = ""
	var claves: Array[String] = ["HUB_SELLADA"]
	for zona: StringName in DatosHub.ORDEN:
		if zona != &"plaza" and DatosHub.ZONAS[zona]["si"] != "siempre" and not DatosHub.motivo_sellada(zona) in claves:
			claves.append(DatosHub.motivo_sellada(zona))
	for idioma: String in ["es", "en"]:
		TranslationServer.set_locale(idioma)
		for clave: String in claves:
			var texto: String = TranslationServer.translate(clave)
			if texto == clave or texto.strip_edges().is_empty():
				fallo = "Falta %s en %s" % [clave, idioma]
	TranslationServer.set_locale(previo)
	return fallo
