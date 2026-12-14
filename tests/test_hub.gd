extends RefCounted

## Hub que crece (GDD §14.7): aperturas por progreso, NPC escondidos con sus servicios y diálogos por partes,
## encargos, variantes, Sala de espejos, tablón, secretos y persistencia.

const RUTA: String = "user://prueba_hub.json"


func _hub(arbol: SceneTree, historia: Dictionary, clase: StringName = &"rompehielos") -> Partida:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.portal_manual = true
	flujo.historia = historia
	arbol.root.add_child(flujo)
	flujo.empezar(clase, 321)
	return flujo


func _todo_abierto() -> Dictionary:
	return {"fragmentos": ["diario_1"], "bit_en_hub": true, "escondidos_hub": ["cartero", "abuela_cobol", "cuatro_cero_cuatro", "kernel_panico"]}


func test_aperturas_por_progreso(_arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 0, "partidas": 0, "finales": [], "nodos": {}, "sobrecarga": false}
	var historia: Dictionary = {}
	var correcto: bool = DatosHub.abiertas(historia, Juego.meta) == [&"plaza", &"taller"]
	var primeras: Array[StringName] = DatosHub.nuevas(historia, Juego.meta)
	correcto = correcto and primeras.is_empty()
	var pasos: Array = [["fragmentos", ["diario_1"], &"archivo"], ["bit_en_hub", true, &"rincon_bit"],
		["escondidos_hub", ["cuatro_cero_cuatro"], &"sala_espejos"], ["escondidos_hub", ["cuatro_cero_cuatro", "kernel_panico"], &"tablon"],
		["escondidos_hub", ["cuatro_cero_cuatro", "kernel_panico", "cartero"], &"buzon"],
		["escondidos_hub", ["cuatro_cero_cuatro", "kernel_panico", "cartero", "abuela_cobol"], &"altar_cobol"]]
	for paso: Array in pasos:
		historia[paso[0]] = paso[1]
		var nuevas: Array[StringName] = DatosHub.nuevas(historia, Juego.meta)
		correcto = correcto and nuevas == [paso[2]] and DatosHub.nuevas(historia, Juego.meta).is_empty()
	Juego.meta["finales"] = ["a"]
	correcto = correcto and DatosHub.nuevas(historia, Juego.meta) == [&"mirador"] and DatosHub.abiertas(historia, Juego.meta).size() == 9
	correcto = correcto and historia["hub_nuevas"].size() == 7
	# El suelo de cada zona solo existe si está abierta; el hub siempre es válido.
	var cerrado: DatosSala = Hub.crear_datos({}, {"finales": []})
	var abierto: DatosSala = Hub.crear_datos(historia, Juego.meta)
	var centro_archivo: Vector2i = DatosHub.ZONAS[&"archivo"]["rect"].get_center()
	correcto = correcto and cerrado.valida() and abierto.valida()
	correcto = correcto and not cerrado.alcanzable(centro_archivo) and abierto.alcanzable(centro_archivo)
	for zona: StringName in DatosHub.ORDEN:
		correcto = correcto and abierto.alcanzable(DatosHub.ZONAS[zona]["rect"].get_center())
	Juego.meta = meta_previa
	return "" if correcto else "Aperturas del hub por progreso"


func test_puestos_nuevo_y_mini_escena(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 1, "partidas": 1, "finales": ["b"], "nodos": {}, "sobrecarga": false}
	var aperturas: Array = []
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.portal_manual = true
	flujo.historia = _todo_abierto()
	flujo.hub_aperturas.connect(func(zonas: Array[StringName]) -> void: aperturas.append_array(zonas))
	arbol.root.add_child(flujo)
	flujo.empezar(&"rootkit", 5)
	var hub: Hub = flujo.hub_nodo
	var correcto: bool = aperturas.size() == 7 and hub._nuevos.size() == 7
	for id: StringName in [&"eco", &"luci", &"parche", &"bit", &"cartero", &"abuela_cobol", &"cuatro_cero_cuatro", &"kernel_panico",
			&"armario", &"archivo", &"tablon", &"buzon", &"altar", &"sobrecarga", &"vista", &"gato"]:
		correcto = correcto and hub.puestos.has(id)
	var zonas: Array[StringName] = []
	zonas.assign(aperturas)
	correcto = correcto and DatosHub.pasos_apertura(zonas).size() == 7
	# Pisar una zona quita su cartel NUEVO.
	flujo.sala.jugador.global_position = flujo.sala.datos.centro(DatosHub.ZONAS[&"archivo"]["rect"].get_center())
	await arbol.physics_frame
	await arbol.physics_frame
	correcto = correcto and not hub._nuevos.has(&"archivo") and not "archivo" in flujo.historia["hub_nuevas"]
	flujo.free()
	# Segunda visita: ya no hay aperturas.
	var otra: Array = []
	var historia: Dictionary = _todo_abierto()
	DatosHub.nuevas(historia, Juego.meta)
	var tercero: Partida = Partida.new()
	tercero.persistir = false
	tercero.historia = historia
	tercero.hub_aperturas.connect(func(zonas: Array[StringName]) -> void: otra.append_array(zonas))
	arbol.root.add_child(tercero)
	tercero.empezar(&"rootkit", 6)
	correcto = correcto and otra.is_empty()
	tercero.free()
	Juego.meta = meta_previa
	return "" if correcto else "Puestos del hub, carteles NUEVO o mini-escena"


func test_dialogos_por_partes_de_los_cuatro(_arbol: SceneTree) -> String:
	for npc: StringName in [&"cartero", &"abuela_cobol", &"cuatro_cero_cuatro", &"kernel_panico"]:
		var partes: Array = DatosDialogos.HUB.get(npc, [])
		if partes.size() < 4:
			return "%s necesita al menos 4 diálogos" % npc
		var historia: Dictionary = {}
		for visita: int in range(partes.size() + 1):
			if DatosDialogos.visitar_hub(npc, historia) != partes[mini(visita, partes.size() - 1)]:
				return "%s no avanza por partes" % npc
	return ""


func test_encargos_del_cartero(_arbol: SceneTree) -> String:
	if DatosEncargos.ENCARGOS.size() < 6:
		return "El Cartero necesita al menos 6 encargos"
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 0, "partidas": 0, "finales": []}
	var historia: Dictionary = {}
	var ofertas: Array[StringName] = Logros.ofertas_encargo(historia)
	var correcto: bool = ofertas.size() == DatosEncargos.OFERTAS and Logros.aceptar_encargo(historia, &"eliminar") and not Logros.aceptar_encargo(historia, &"datos")
	var resumen: Dictionary = {"eliminados": 100}
	correcto = correcto and Logros.avanzar_encargo(historia, resumen) == "" and int(historia["encargo"]["progreso"]) == 100
	correcto = correcto and Logros.avanzar_encargo(historia, {"eliminados": 200}) == "hecho" and historia["encargo"].is_empty()
	correcto = correcto and int(Juego.meta["datos"]) == int(DatosEncargos.ENCARGOS[&"eliminar"]["premio"]) and Logros.contador(historia, "encargos") == 1
	correcto = correcto and Logros.ofertas_encargo(historia)[0] != ofertas[0]
	# Caduca a las 3 partidas sin cumplir.
	Logros.aceptar_encargo(historia, &"nucleo")
	for vez: int in range(DatosEncargos.PARTIDAS - 1):
		correcto = correcto and Logros.avanzar_encargo(historia, {"zona": 1}) == ""
	correcto = correcto and Logros.avanzar_encargo(historia, {"zona": 2}) == "caducado" and historia["encargo"].is_empty()
	# Cada métrica cuenta lo suyo.
	var completo: Dictionary = {"eliminados": 5, "datos": 7, "secretos": {"grietas": 2, "cofres": 3}, "eventos": [{}, {}],
		"zona": 3, "jefes": [{"derrotado": true}, {"derrotado": false}], "recorrido": {"tesoro": 2, "combate": 4, "atajo": 1}}
	var esperadas: Dictionary = {"eliminados": 5, "datos": 7, "grietas": 2, "cofres": 3, "eventos": 2, "zona3": 1, "jefes": 1, "opcionales": 3}
	for metrica: String in esperadas:
		correcto = correcto and Logros.metrica_encargo(metrica, completo) == int(esperadas[metrica])
	Juego.meta = meta_previa
	return "" if correcto else "Encargos: aceptar, avanzar, cobrar y caducar"


func test_cartero_da_llave_y_abuela_ensena_variantes(arbol: SceneTree) -> String:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {"escondidos_hub": ["cartero"]}
	arbol.root.add_child(flujo)
	flujo.empezar(&"rompehielos", 9, false)
	var llave: bool = int(Juego.partida["llaves"]) == DatosHub.CARTERO_LLAVES
	flujo.free()
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 100, "victorias": 0, "partidas": 0, "finales": []}
	var historia: Dictionary = {}
	var correcto: bool = llave and not DatosArmas.desbloqueada(historia, &"martillo") and PanelesHub.comprar_variante(historia, &"martillo")
	correcto = correcto and DatosArmas.desbloqueada(historia, &"martillo") and int(Juego.meta["datos"]) == 100 - DatosArmas.PRECIOS[&"martillo"]
	correcto = correcto and not PanelesHub.comprar_variante(historia, &"martillo") and not PanelesHub.comprar_variante(historia, &"grito_guerra")
	Juego.meta = meta_previa
	return "" if correcto else "El Cartero da una llave y Abuela COBOL vende variantes"


func test_sala_de_espejos(arbol: SceneTree) -> String:
	var flujo: Partida = _hub(arbol, {"escondidos_hub": ["cuatro_cero_cuatro"]}, &"script_kiddie")
	var hub: Hub = flujo.hub_nodo
	var correcto: bool = hub.maniquies.size() == DatosHub.MANIQUIES.size() and is_instance_valid(hub.medidor)
	var maniqui: Enemigo = hub.maniquies[0]
	var golpe: Golpe = Golpe.new(30.0, flujo.sala.jugador)
	maniqui.salud.recibir(golpe)
	await arbol.physics_frame
	correcto = correcto and is_equal_approx(hub.dps(), 30.0 / DatosHub.DPS_VENTANA) and maniqui.salud.vida == maniqui.salud.maxima()
	# Prueba libre: cualquier exploit de su clase (también los exclusivos), y se limpian.
	var jugador: Jugador = flujo.sala.jugador
	correcto = correcto and PanelesHub.probar_exploit(jugador, &"macro") and not PanelesHub.probar_exploit(jugador, &"permafrost")
	correcto = correcto and PanelesHub.probar_exploit(jugador, &"buffer_overflow") and jugador.estadisticas.obtener(&"dano") > 1.0
	PanelesHub.limpiar_exploits(jugador)
	correcto = correcto and Juego.partida["exploits"].is_empty() and is_equal_approx(jugador.estadisticas.obtener(&"dano"), 1.0)
	flujo.free()
	return "" if correcto else "Sala de espejos: maniquíes, daño por segundo y prueba de exploits"


func test_secretos_del_hub(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 0, "partidas": 12, "finales": [], "nodos": {}, "sobrecarga": false}
	var historia: Dictionary = {}
	var flujo: Partida = _hub(arbol, historia)
	var hub: Hub = flujo.hub_nodo
	var sitio: Vector2 = hub.puestos[&"gato"].position
	# Pared agrietada: 3 golpes y se abre la sala del desarrollador.
	var datos: DatosSala = flujo.sala.datos
	var dentro: Vector2i = DatosHub.SALA_DEV_INTERIOR.get_center()
	var correcto: bool = not datos.alcanzable(dentro)
	var grieta: Interactuable = flujo.sala.interactuables[0]
	for golpe: int in range(DatosSecretos.GRIETA_GOLPES):
		grieta.golpear()
	correcto = correcto and datos.alcanzable(dentro)
	flujo.sala.jugador.global_position = datos.centro(dentro)
	await arbol.physics_frame
	await arbol.physics_frame
	correcto = correcto and Logros.tiene(historia, &"sala_desarrollador")
	# Cartel según las muertes (12 → el de 10).
	var cartel: bool = false
	for hijo: Node in hub.get_children():
		cartel = cartel or (hijo is Label and (hijo as Label).text == hub.tr("CARTEL_10"))
	correcto = correcto and cartel
	flujo.free()
	# El gato cambia de sitio en cada visita y 10 caricias dan su logro.
	var otro: Partida = _hub(arbol, historia)
	correcto = correcto and otro.hub_nodo.puestos[&"gato"].position != sitio
	otro.free()
	for caricia: int in range(DatosHub.GATO_CARICIAS):
		Logros.acariciar_gato(historia, Juego.meta)
	correcto = correcto and Logros.tiene(historia, &"gato_10")
	Juego.meta = meta_previa
	return "" if correcto else "Grieta con sala del desarrollador, cartel por muertes o gato"


func test_persistencia_de_la_historia_nueva(_arbol: SceneTree) -> String:
	var original: Dictionary = Guardado.historia.duplicate(true)
	var meta: Dictionary = Juego.meta.duplicate(true)
	var historia: Dictionary = Guardado.historia
	DatosArmas.desbloquear(historia, &"laser")
	Logros.pagar(historia, {"t": "visor", "id": "rojo"})
	DatosLogros.elegir_color(historia, "visor", "rojo")
	historia["logros"] = ["primer_jefe"]
	historia["contadores"] = {"gato": 3, "muertes": 2}
	historia["records"] = {"mas_lejos": 12.0}
	historia["vistos"] = ["escaner"]
	historia["encargo"] = {"id": "eliminar", "progreso": 40, "partidas": 1}
	historia["contratos_activos"] = ["veloces", "niebla"]
	historia["seleccion"] = {"clase": "script_kiddie", "arma": "laser", "habilidad": "fork"}
	historia["premios_serie"] = ["actas"]
	historia["hub_abiertas"] = ["plaza", "taller", "archivo"]
	historia["artefacto_inicial"] = "antena"
	historia["retirada_extra"] = 1
	var escrito: Error = Guardado.guardar_meta(RUTA)
	var leida: Dictionary = Guardado.leer(RUTA)["historia"]
	Guardado.historia.clear()
	Guardado.historia.merge(original)
	Juego.meta = meta
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	var correcto: bool = escrito == OK and DatosArmas.desbloqueada(leida, &"laser") and DatosLogros.color_visor(leida) == DatosLogros.VISORES["rojo"]
	correcto = correcto and Logros.tiene(leida, &"primer_jefe") and Logros.contador(leida, "gato") == 3 and int(leida["records"]["mas_lejos"]) == 12
	correcto = correcto and leida["vistos"] == ["escaner"] and int(leida["encargo"]["progreso"]) == 40 and leida["contratos_activos"] == ["veloces", "niebla"]
	correcto = correcto and leida["seleccion"]["arma"] == "laser" and leida["premios_serie"] == ["actas"] and "archivo" in leida["hub_abiertas"]
	correcto = correcto and leida["artefacto_inicial"] == "antena" and int(leida["retirada_extra"]) == 1
	return "" if correcto else "La historia nueva no sobrevive a guardar y cargar"


func test_portal_recuerda_la_eleccion(arbol: SceneTree) -> String:
	var historia: Dictionary = {"armas": ["laser"], "habilidades": ["ssh"], "seleccion": {"clase": "script_kiddie", "arma": "laser", "habilidad": "ssh"}}
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = historia
	arbol.root.add_child(flujo)
	flujo.empezar(&"script_kiddie", 3, false)
	var correcto: bool = Juego.partida["arma"] == "laser" and Juego.partida["habilidad_clase"] == "ssh" and flujo.sala.jugador.arma == &"laser"
	flujo.free()
	# Una variante bloqueada cae a la de base.
	var bloqueada: Partida = Partida.new()
	bloqueada.persistir = false
	bloqueada.historia = {}
	bloqueada.arma_elegida = &"escopeta"
	arbol.root.add_child(bloqueada)
	bloqueada.empezar(&"script_kiddie", 3, false)
	correcto = correcto and Juego.partida["arma"] == "pistola"
	bloqueada.free()
	return "" if correcto else "El portal usa la elección recordada y solo variantes desbloqueadas"


## V2-1: con la decoración y los muebles sólidos, todo interactuable del hub (puestos, gato, maniquíes, portal, grieta)
## sigue alcanzable desde la entrada en el hub real.
func test_interactuables_del_hub_alcanzables(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 1, "partidas": 1, "finales": ["a"], "nodos": {}, "sobrecarga": false}
	var flujo: Partida = _hub(arbol, _todo_abierto())
	var datos: DatosSala = flujo.sala.datos
	var vistos: PackedByteArray = datos.inundar()
	var fallos: PackedStringArray = []
	var hub: Hub = flujo.hub_nodo
	var puntos: Array[Vector2] = []
	for id: StringName in hub.puestos:
		puntos.append(hub.puestos[id].global_position)
	for maniqui: Enemigo in hub.maniquies:
		puntos.append(maniqui.global_position)
	for puerta: Puerta in flujo.sala.puertas:
		puntos.append(puerta.global_position)
	puntos.append(flujo.sala.global_position + datos.centro(DatosHub.GRIETA + Vector2i.RIGHT))
	for punto: Vector2 in puntos:
		var celda: Vector2i = Vector2i(((punto - flujo.sala.global_position) / DatosSala.TILE).floor())
		if vistos.is_empty() or vistos[celda.y * datos.tamano.x + celda.x] == 0 or datos.solida(celda.y * datos.tamano.x + celda.x):
			fallos.append(str(celda))
	flujo.free()
	Juego.meta = meta_previa
	return "" if fallos.is_empty() and puntos.size() > 12 else "Interactuables del hub inalcanzables: %s" % ", ".join(fallos)
