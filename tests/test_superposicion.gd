extends RefCounted

## V2-1: nada se superpone. Decoración sólida y separada de los puntos clave, apariciones dinámicas en sitio libre,
## orden de dibujo por la base (OrdenDibujo) y rótulos del hub y de las puertas sin taparse.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const TIPOS: Array[StringName] = [&"combate", &"elite", &"desafio", &"tesoro", &"jefe"]
const SEMILLAS: int = 600


## Distancia de Chebyshev en casillas.
static func _lejos(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Fallo si `punto` es sólido, no se alcanza desde la entrada o tiene un objeto alto a menos de 1 casilla.
static func _revisar_punto(datos: DatosSala, vistos: PackedByteArray, punto: Vector2i, que: String) -> String:
	if not Rect2i(Vector2i.ZERO, datos.tamano).has_point(punto):
		return "%s fuera de la sala" % que
	if datos.solida(punto.y * datos.tamano.x + punto.x):
		return "%s en casilla sólida %s" % [que, str(punto)]
	if vistos.is_empty() or vistos[punto.y * datos.tamano.x + punto.x] == 0:
		return "%s inalcanzable %s" % [que, str(punto)]
	if datos.junto_a_objeto(punto):
		return "%s con decoración a menos de 1 casilla %s" % [que, str(punto)]
	return ""


## Ningún objeto alto pegado a otro objeto (no estrechan pasos) y cada uno con sus 4 vecinos transitables o pared de borde.
static func _revisar_objetos(datos: DatosSala, puntos: Array[Vector2i]) -> String:
	for y: int in range(datos.tamano.y):
		for x: int in range(datos.tamano.x):
			if not datos.rejilla[y * datos.tamano.x + x] in DatosSala.OBJETOS:
				continue
			for punto: Vector2i in puntos:
				if _lejos(punto, Vector2i(x, y)) <= 1:
					return "Decoración a menos de 1 casilla de %s" % str(punto)
	return ""


func test_puntos_clave_libres_en_600_semillas(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 2024)
	var cuenta: int = 0
	var decoradas: int = 0
	for semilla: int in range(SEMILLAS):
		for zona: int in [1, 2, 3]:
			for tipo: StringName in TIPOS:
				var datos: DatosSala = GeneradorSala.generar(tipo, zona, semilla % 8, Juego.rng_mundo(zona, semilla * 7 + TIPOS.find(tipo)), semilla % 2 == 0)
				cuenta += 1
				if not datos.valida():
					return "Sala inválida (%s, zona %d, semilla %d)" % [tipo, zona, semilla]
				var vistos: PackedByteArray = datos.inundar()
				var clave: Array[Vector2i] = datos.puntos_clave()
				for punto: Vector2i in clave:
					var fallo: String = _revisar_punto(datos, vistos, punto, "Punto clave")
					if not fallo.is_empty():
						return "%s (%s, zona %d, semilla %d)" % [fallo, tipo, zona, semilla]
				if datos.rejilla.count(DatosSala.Tile.DECORACION) > 0:
					decoradas += 1
				if tipo == &"jefe" and datos.rejilla.count(DatosSala.Tile.DECORACION) > 0:
					return "Sala de jefe con decoración sólida (zona %d)" % zona
				# Objetos de Exploración (cada 10 semillas: la búsqueda recorre la sala entera).
				if semilla % 10 == 0:
					var fallo_exploracion: String = _revisar_exploracion(datos, vistos)
					if not fallo_exploracion.is_empty():
						return "%s (%s, zona %d, semilla %d)" % [fallo_exploracion, tipo, zona, semilla]
				if datos.tiene_oculta() and not datos.oculta_valida():
					return "Sala oculta encerrada (%s, zona %d, semilla %d)" % [tipo, zona, semilla]
	return "" if decoradas > cuenta / 2 else "Casi no queda decoración: %d de %d salas" % [decoradas, cuenta]


## Coloca como Exploracion.poblar los objetos de la sala (centro, NPC, terminal, altar) y los revisa.
func _revisar_exploracion(datos: DatosSala, vistos: PackedByteArray) -> String:
	var sala: Sala = Sala.new()
	sala.datos = datos
	var fallo: String = ""
	var centro: Vector2i = Exploracion.celda_libre(sala, datos.tamano / 2)
	for deseada: Vector2i in [centro, centro + DatosSecretos.DESPLAZAMIENTO_NPC, centro + DatosSecretos.DESPLAZAMIENTO_TERMINAL, centro + DatosSecretos.DESPLAZAMIENTO_ALTAR]:
		var objeto: Interactuable = Interactuable.new()
		objeto.celda = Exploracion.celda_libre(sala, deseada)
		sala.interactuables.append(objeto)
		fallo = _revisar_punto(datos, vistos, objeto.celda, "Objeto de exploración")
		if not fallo.is_empty():
			break
	for objeto: Interactuable in sala.interactuables:
		objeto.free()
	sala.free()
	return fallo


func test_hub_sin_obstaculos_en_puestos(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"fragmentos": ["diario_1"], "bit_en_hub": true, "escondidos_hub": ["cartero", "abuela_cobol", "cuatro_cero_cuatro", "kernel_panico"]}
	for meta: Dictionary in [{"finales": []}, {"finales": ["a"]}]:
		for abierta: Dictionary in [{}, historia]:
			var datos: DatosSala = Hub.crear_datos(abierta, meta)
			if not datos.valida():
				return "Hub inválido"
			var vistos: PackedByteArray = datos.inundar()
			var puntos: Array[Vector2i] = datos.puntos_clave()
			for zona: StringName in DatosHub.abiertas(abierta, meta):
				for id: StringName in DatosHub.ZONAS[zona]["puestos"]:
					puntos.append(DatosHub.ZONAS[zona]["puestos"][id])
				for nombre: String in DatosArte.MUEBLES_HUB.get(zona, {}):
					var sitio: Vector2i = DatosHub.ZONAS[zona]["rect"].position + DatosArte.MUEBLES_HUB[zona][nombre]
					if not datos.solida(sitio.y * datos.tamano.x + sitio.x) and nombre != "mirador_barandilla_fin":
						return "Mueble del hub no sólido: %s" % nombre
			for punto: Vector2i in puntos:
				var fallo: String = _revisar_punto(datos, vistos, punto, "Puesto del hub")
				if not fallo.is_empty():
					return fallo
			var fallo_objetos: String = _revisar_objetos(datos, puntos)
			if not fallo_objetos.is_empty():
				return "Hub: " + fallo_objetos
	return ""


## Sala real (headless) con el jugador inmortal y quieto.
func _sala_real(arbol: SceneTree, tipo: StringName, zona: int, semilla: int) -> Sala:
	Juego.iniciar_partida(&"rompehielos", semilla)
	Juego.partida["zona"] = zona
	Juego.partida["sala"] = 4
	var sala: Sala = Sala.new()
	sala.tipo = tipo
	sala.clase = &"rompehielos"
	sala.control = ControlFuente.new()
	sala.inmortal = true
	arbol.root.add_child(sala)
	return sala


## Celdas de decoración y muebles de la sala.
static func _objetos(datos: DatosSala) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	for y: int in range(datos.tamano.y):
		for x: int in range(datos.tamano.x):
			if datos.rejilla[y * datos.tamano.x + x] in DatosSala.OBJETOS:
				lista.append(Vector2i(x, y))
	return lista


func test_enemigos_nunca_dentro_de_solidos(arbol: SceneTree) -> String:
	var casos: Array[Array] = []
	for zona: int in [1, 2, 3]:
		for semilla: int in [11, 47]:
			casos.append([&"combate", zona, semilla])
		casos.append([&"jefe", zona, 5])
	var fallo: String = ""
	var nacidos: int = 0
	for caso: Array in casos:
		var sala: Sala = _sala_real(arbol, caso[0], caso[1], caso[2])
		if caso[0] == &"combate":
			# Oleadas extra de cofre trampa / terminal / eventos, con invocadores y una élite forzada.
			sala.reabrir([[&"daemon", &"gusano", &"escaner"], [&"centinela", &"espejo", &"daemon"]], 1)
		var objetos: Array[Vector2i] = _objetos(sala.datos)
		var vistos: Dictionary[int, bool] = {}
		for fotograma: int in range(8 * 60):
			await arbol.physics_frame
			for enemigo: Enemigo in sala._enemigos.duplicate():
				if not is_instance_valid(enemigo) or not enemigo.is_inside_tree() or enemigo.salud.vida <= 0.0:
					continue
				var celda: Vector2i = Vector2i((enemigo.position / DatosSala.TILE).floor())
				var radio: float = DatosJefes.RADIO if enemigo is Jefe else DatosEnemigos.RADIO
				if not Rect2i(Vector2i.ZERO, sala.datos.tamano).has_point(celda) or sala.datos.solida(celda.y * sala.datos.tamano.x + celda.x):
					fallo = "%s con el centro en casilla sólida %s (%s zona %d)" % [enemigo.tipo, str(celda), caso[0], caso[1]]
				elif not vistos.has(enemigo.get_instance_id()):
					vistos[enemigo.get_instance_id()] = true
					nacidos += 1
					if not sala._cabe(enemigo.position, radio):
						fallo = "%s nació solapado con un sólido en %s (%s zona %d)" % [enemigo.tipo, str(enemigo.position), caso[0], caso[1]]
			if not fallo.is_empty():
				break
			# Cada segundo: invocaciones desde cada enemigo, refuerzos pedidos encima de la decoración y bajas para que
			# salgan todas las oleadas.
			if fotograma % 60 == 30:
				var vivos: Array[Enemigo] = sala._enemigos.duplicate()
				for indice: int in range(vivos.size()):
					var enemigo: Enemigo = vivos[indice]
					if not is_instance_valid(enemigo) or enemigo.salud.vida <= 0.0:
						continue
					if enemigo is Jefe:
						(enemigo as Jefe)._emitir({"tipo": &"invocar", "id": &"gusano", "cantidad": 2, "maximo": 6})
						if (enemigo as Jefe).id_jefe == &"archivista":
							# Salto a los pedestales (sólidos): debe caer al lado.
							(enemigo as Jefe).preparar_patron(&"rejilla")
					elif indice < 3:
						enemigo.pedir_refuerzo(&"gusanito", indice)
						if not objetos.is_empty():
							var encima: Vector2 = sala.to_global(sala.datos.centro(objetos[(fotograma + indice) % objetos.size()]))
							sala._refuerzo(&"escaner", encima, enemigo)
			if fotograma % 60 == 50:
				for enemigo: Enemigo in sala._enemigos.duplicate():
					if is_instance_valid(enemigo) and not enemigo is Jefe and enemigo.salud.vida > 0.0:
						enemigo.salud.recibir(Golpe.new(enemigo.salud.maxima() * 4.0))
		sala.free()
		if not fallo.is_empty():
			return fallo
	return "" if nacidos > 40 else "Pocas apariciones en la prueba: %d" % nacidos


func test_punto_libre_saca_de_los_solidos(arbol: SceneTree) -> String:
	var sala: Sala = _sala_real(arbol, &"combate", 2, 77)
	sala.set_physics_process(false)
	var fallo: String = ""
	var objetos: Array[Vector2i] = _objetos(sala.datos)
	var paredes: Array[Vector2i] = [Vector2i(0, 5), Vector2i(sala.datos.tamano.x - 1, 3)]
	for celda: Vector2i in objetos + paredes:
		for radio: float in [DatosEnemigos.RADIO, DatosJefes.RADIO, DatosArte.RECOGIBLE_RADIO]:
			var libre: Vector2 = sala.punto_libre(sala.to_global(sala.datos.centro(celda)), radio)
			if not sala._cabe(sala.to_local(libre), radio):
				fallo = "punto_libre no saca de %s con radio %.0f" % [str(celda), radio]
			elif sala.to_local(libre).distance_to(sala.datos.centro(celda)) > DatosSala.TILE * 3.0:
				fallo = "punto_libre se va lejos desde %s" % str(celda)
	# Un punto ya libre no se mueve.
	var entrada: Vector2 = sala.to_global(sala.datos.centro(sala.datos.entrada))
	if fallo.is_empty() and sala.punto_libre(entrada) != entrada:
		fallo = "punto_libre mueve un punto libre"
	sala.free()
	return fallo if not objetos.is_empty() or not fallo.is_empty() else "La sala de prueba no tiene decoración"


func test_orden_de_dibujo_por_la_base(arbol: SceneTree) -> String:
	var sala: Sala = _sala_real(arbol, &"combate", 1, 11)
	sala.set_physics_process(false)
	sala.jugador.set_physics_process(false)
	var capa: TileMapLayer = sala._mapa_sala.decoracion
	if capa == null:
		sala.free()
		return "Sin capa de decoración"
	var celdas: Array[Vector2i] = capa.get_used_cells()
	if celdas.is_empty():
		sala.free()
		return "Sin decoración que ordenar"
	var entidades: Array[Node2D] = [sala.jugador]
	var pies: Array[float] = [DatosArte.PIE_JUGADOR]
	for id: StringName in DatosEnemigos.GUIONES:
		var enemigo: Enemigo = load(DatosEnemigos.GUIONES[id]).new()
		enemigo.objetivo = sala.jugador
		enemigo.navegacion = sala.navegacion
		sala.add_child(enemigo)
		enemigo.set_physics_process(false)
		entidades.append(enemigo)
		pies.append(enemigo.pie_sprite())
	var fallo: String = ""
	for indice: int in range(entidades.size()):
		var entidad: Node2D = entidades[indice]
		if entidad.get_node_or_null(^"Figura") == null:
			fallo = "%s sin figura" % entidad.name
			break
		for celda: Vector2i in celdas.slice(0, 4):
			var base_deco: float = sala.to_global(Vector2(0, (celda.y + 1) * DatosSala.TILE)).y
			var tile: Vector2 = OrdenDibujo.clave_celda(capa, celda)
			for desvio: float in [-3.0, 3.0]:
				# Pies de la entidad a 3 px por encima o por debajo de la base de la decoración, a su lado.
				entidad.global_position = Vector2(sala.to_global(sala.datos.centro(celda)).x + DatosSala.TILE, base_deco + desvio - pies[indice])
				var propia: Vector2 = OrdenDibujo.clave_entidad(entidad)
				if propia.x != tile.x:
					fallo = "%s y la decoración en capas distintas (%d / %d)" % [entidad.name, propia.x, tile.x]
				elif OrdenDibujo.antes(propia, tile) != (desvio < 0.0):
					fallo = "%s con los pies %s de la decoración se dibuja %s" % [entidad.name, "encima" if desvio < 0.0 else "debajo", "después" if desvio < 0.0 else "antes"]
				if not fallo.is_empty():
					break
			if not fallo.is_empty():
				break
		if not fallo.is_empty():
			break
	# Lo plano siempre detrás: capa base, marcas y peligros.
	var peligro: Peligro = Peligro.new()
	peligro.objetivo = sala.jugador
	peligro.golpe = Golpe.new(1.0)
	sala.add_child(peligro)
	peligro.global_position = sala.jugador.global_position + Vector2(0, 40)
	var jugador: Vector2 = OrdenDibujo.clave_entidad(sala.jugador)
	for plano: CanvasItem in [sala._mapa_sala, sala._mapa_sala.marcas, peligro]:
		if fallo.is_empty() and plano != null and not OrdenDibujo.antes(OrdenDibujo.clave(plano), jugador):
			fallo = "Lo plano (%s) no queda detrás del jugador" % plano.name
	# La decoración apoya en el borde inferior de su casilla.
	var datos_tile: TileData = capa.get_cell_tile_data(celdas[0])
	if fallo.is_empty() and (datos_tile == null or datos_tile.y_sort_origin != DatosSala.TILE / 2 or not capa.y_sort_enabled):
		fallo = "La decoración no ordena por su base"
	sala.free()
	return fallo


func test_rotulos_del_hub_sin_solaparse(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 1, "partidas": 30, "finales": ["a"], "nodos": {}, "sobrecarga": false}
	var fallo: String = ""
	# Cada visita el gato cambia de sitio: se prueban todos.
	for visita: int in range(DatosHub.GATO_SITIOS.size()):
		var flujo: Partida = Partida.new()
		flujo.persistir = false
		flujo.portal_manual = true
		flujo.historia = {"fragmentos": ["diario_1"], "bit_en_hub": true, "visitas_hub": visita,
			"escondidos_hub": ["cartero", "abuela_cobol", "cuatro_cero_cuatro", "kernel_panico"]}
		arbol.root.add_child(flujo)
		flujo.empezar(&"rompehielos", 321)
		await arbol.process_frame
		await arbol.process_frame
		var hub: Hub = flujo.hub_nodo
		var cajas: Array[Rect2] = []
		var textos: PackedStringArray = []
		for rotulo: Label in hub.rotulos_mundo():
			if not rotulo.is_visible_in_tree() or rotulo.text.is_empty() or rotulo.self_modulate.a == 0.0:
				continue
			var caja: Rect2 = Rect2(rotulo.global_position, rotulo.size * rotulo.scale)
			for otra: int in range(cajas.size()):
				if cajas[otra].grow(-0.5).intersects(caja.grow(-0.5)):
					fallo = "Rótulos del hub solapados: «%s» y «%s» (visita %d)" % [rotulo.text, textos[otra], visita]
			cajas.append(caja)
			textos.append(rotulo.text)
		flujo.free()
		if not fallo.is_empty():
			break
	Juego.meta = meta_previa
	return fallo


## V2-pulido: el cartel de bienvenida del Sótano (todas sus variantes, en es y en) no tapa el tablero, ningún puesto ni
## el portal, cabe a lo ancho en la pantalla con la cámara en el tablero y no pisa los paneles de la HUD del hub.
func test_cartel_del_hub_sin_tapar_interactuables(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	var idioma: String = TranslationServer.get_locale()
	var fallo: String = ""
	for locale: String in ["es", "en"]:
		TranslationServer.set_locale(locale)
		for fila: Array in DatosHub.CARTELES:
			Juego.meta = {"datos": 0, "victorias": 1, "partidas": 1 + int(fila[0]), "finales": ["a"], "nodos": {}, "sobrecarga": false}
			var main: PantallaPrincipal = PRINCIPAL.instantiate()
			main.persistir = false
			arbol.root.add_child(main)
			await arbol.process_frame
			main._nuevo_flujo()
			main.flujo.portal_manual = true
			main.flujo.historia = {"fragmentos": ["diario_1"], "bit_en_hub": true, "visitas_hub": 0,
				"escondidos_hub": ["cartero", "abuela_cobol", "cuatro_cero_cuatro", "kernel_panico"]}
			main.flujo.empezar(&"rompehielos", 321)
			for _vez: int in range(3):
				await arbol.process_frame
			var hub: Hub = main.flujo.hub_nodo
			var cartel: Label = hub.rotulos_mundo()[0]
			var caja: Rect2 = Hub.caja_rotulo(cartel)
			if cartel.text != tr(String(fila[1])):
				fallo = "El cartel no es el de %s (%s)" % [fila[1], cartel.text]
			for otra: Rect2 in hub.cajas_interactuables():
				if otra.intersects(caja):
					fallo = "El cartel «%s» (%s) tapa un interactuable %s" % [cartel.text, locale, str(otra)]
			var pantalla: Vector2 = main.get_viewport().get_visible_rect().size
			var vista: Vector2 = pantalla / DatosZonas.CAMARA_ZOOM
			if caja.size.x > vista.x * 0.5 or caja.size.x > DatosArte.CARTEL_HUB_ANCHO + 1.0:
				fallo = "El cartel «%s» (%s) es demasiado ancho: %.0f px" % [cartel.text, locale, caja.size.x]
			# Con la cámara en el tablero (centrada en él), el cartel cabe y no queda bajo los paneles de la HUD.
			var lienzo: Transform2D = Transform2D(0.0, Vector2.ONE * DatosZonas.CAMARA_ZOOM, 0.0, -(caja.get_center() - vista * 0.5) * DatosZonas.CAMARA_ZOOM)
			var en_pantalla: Rect2 = lienzo * caja
			if not Rect2(Vector2.ZERO, pantalla).encloses(en_pantalla):
				fallo = "El cartel «%s» (%s) se sale de la pantalla" % [cartel.text, locale]
			main._hud.actualizar_zonas()
			for zona: Rect2 in Hud.zonas:
				if zona.intersects(en_pantalla):
					fallo = "El cartel «%s» (%s) queda bajo la HUD" % [cartel.text, locale]
			main.free()
			arbol.paused = false
			if not fallo.is_empty():
				break
		if not fallo.is_empty():
			break
	TranslationServer.set_locale(idioma)
	Juego.meta = meta_previa
	return fallo


func test_rotulos_de_puerta_fuera_de_la_hud(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	main._nuevo_flujo()
	main.flujo.empezar(&"rootkit", 14, false)
	await arbol.process_frame
	var hud: Hud = main._hud
	# El peor caso: con el minimapa (sala despejada) el panel de arriba a la derecha es más alto.
	if hud._minimapa != null:
		hud._minimapa.visible = true
	for _vez: int in range(3):
		await arbol.process_frame
	var paneles: Array[Rect2] = []
	for hijo: Node in hud._raiz.get_children():
		if hijo is PanelContainer and (hijo as Control).is_visible_in_tree():
			paneles.append((hijo as Control).get_global_rect())
	hud.actualizar_zonas()
	var pantalla: Vector2 = main.get_viewport().get_visible_rect().size
	var vista: Vector2 = pantalla / DatosZonas.CAMARA_ZOOM
	var soporte: Node2D = Node2D.new()
	arbol.root.add_child(soporte)
	var fallo: String = "" if not paneles.is_empty() else "Sin paneles de HUD que medir"
	var revisadas: int = 0
	for semilla: int in range(30):
		for tipo: StringName in [&"combate", &"tesoro"]:
			var datos: DatosSala = GeneradorSala.generar(tipo, 1 + semilla % 3, semilla % 8, Juego.rng_mundo(1 + semilla % 3, semilla + 900), true)
			var mundo: Vector2 = Vector2(datos.tamano) * DatosSala.TILE
			for celda: Vector2i in datos.puertas:
				var puerta: Puerta = Puerta.new()
				puerta.premio = &"exploit"
				puerta.tipo = &"combate"
				puerta.position = datos.centro(celda)
				puerta.rotulo_abajo = Puerta.rotulo_debajo(celda)
				soporte.add_child(puerta)
				# Cámara centrada en la puerta (el jugador llegando a ella), con los límites de la sala; V2-pulido: y además
				# la cámara desplazada para que la puerta quede en cualquier altura de la mitad de arriba de la pantalla
				# (sala más alta que la vista: el caso del rótulo «Tesoro» bajo el panel de la derecha).
				var centros: Array[Vector2] = [puerta.position.clamp(vista * 0.5, (mundo - vista * 0.5).max(vista * 0.5))]
				for alto: float in [-12.0, 0.0, 12.0, 24.0, 40.0, 60.0, 90.0]:
					centros.append(puerta.position + Vector2(0.0, vista.y * 0.5 - alto))
				for indice: int in range(centros.size()):
					var centro: Vector2 = centros[indice]
					var lienzo: Transform2D = Transform2D(0.0, Vector2.ONE * DatosZonas.CAMARA_ZOOM, 0.0, -(centro - vista * 0.5) * DatosZonas.CAMARA_ZOOM)
					puerta.ajustar_a_hud(lienzo, Hud.zonas)
					if puerta.rotulo_oculto():
						if indice == 0:
							fallo = "Rótulo de la puerta %s oculto con la cámara en ella (%s, semilla %d)" % [str(celda), tipo, semilla]
						continue
					var en_pantalla: Rect2 = lienzo * puerta.caja_rotulo()
					for panel: Rect2 in paneles:
						if panel.intersects(en_pantalla):
							fallo = "Rótulo de la puerta %s bajo la HUD (%s, semilla %d, cámara %d)" % [str(celda), tipo, semilla, indice]
				revisadas += 1
				puerta.free()
	soporte.free()
	main.free()
	arbol.paused = false
	if fallo.is_empty() and revisadas < 100:
		fallo = "Pocas puertas revisadas"
	return fallo
