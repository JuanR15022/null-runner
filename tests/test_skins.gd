extends RefCounted

## V2-4: estilos (skins). Compra con datos una vez, no se compra dos veces, equipar por clase, condiciones de juego,
## la Figura recibe la paleta, guardados viejos o con un id inexistente vuelven a `serie`, el glitch respeta «Glitch y
## destellos», visor y estela del armario se combinan, cartel NUEVO y el Armario con sus pestañas.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _meta(datos: int) -> Dictionary:
	return {"datos": datos, "victorias": 0, "finales": [], "records_arcade": {"infinito": [], "sprint": []}}


func test_diez_skins_y_tabla_de_desbloqueo(_arbol: SceneTree) -> String:
	if DatosSkins.SKINS.size() != 10:
		return "Deben ser 10 skins (%d)" % DatosSkins.SKINS.size()
	for id: StringName in [&"serie", &"terminal_verde", &"magenta_boveda", &"ambar_nucleo", &"fantasma", &"oro_root", &"glitch",
			&"escarcha", &"sangre_kernel", &"crt_arcoiris"]:
		if not DatosSkins.existe(id):
			return "Falta la skin %s" % id
	var por_juego: int = 0
	var comprables: int = 0
	for id: StringName in DatosSkins.SKINS:
		var fila: Dictionary = DatosSkins.SKINS[id]
		if fila.has("condicion"):
			por_juego += 1
		if DatosSkins.comprable(id):
			comprables += 1
			if int(fila["precio"]) < 60 or int(fila["precio"]) > 400:
				return "%s: precio fuera de 60–400" % id
	if por_juego < 4 or comprables < 5:
		return "Al menos 4 por juego y 5 comprables (%d, %d)" % [por_juego, comprables]
	if DatosSkins.comprable(&"oro_root") or DatosSkins.comprable(&"crt_arcoiris"):
		return "Oro root y CRT arcoíris solo se ganan jugando"
	if not (DatosSkins.comprable(&"fantasma") and DatosSkins.comprable(&"glitch")):
		return "Fantasma y glitch también se venden (caras)"
	return ""


func test_compra_descuenta_una_vez(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"skins": [], "skin": {}}
	var meta: Dictionary = _meta(100)
	if not DatosSkins.comprar(historia, meta, &"terminal_verde") or int(meta["datos"]) != 40:
		return "Comprar terminal_verde por 60 (quedan %d)" % int(meta["datos"])
	if DatosSkins.comprar(historia, meta, &"terminal_verde") or int(meta["datos"]) != 40:
		return "No se compra dos veces"
	if DatosSkins.comprar(historia, meta, &"magenta_boveda") or int(meta["datos"]) != 40:
		return "Sin datos suficientes no se compra"
	meta["datos"] = 9999
	if DatosSkins.comprar(historia, meta, &"oro_root") or DatosSkins.comprar(historia, meta, &"serie"):
		return "Oro root (solo jugando) y serie no se compran"
	return "" if historia["skins"] == ["terminal_verde"] else "historia.skins: %s" % str(historia["skins"])


func test_equipar_por_clase(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"skins": ["escarcha"], "skin": {}}
	var meta: Dictionary = _meta(0)
	if DatosSkins.equipar(historia, meta, &"rootkit", &"sangre_kernel"):
		return "No se equipa una bloqueada"
	if not DatosSkins.equipar(historia, meta, &"rootkit", &"escarcha"):
		return "Equipar escarcha al Rootkit"
	if DatosSkins.skin_de(historia, &"rootkit", meta) != &"escarcha" or DatosSkins.skin_de(historia, &"phreaker", meta) != &"serie":
		return "La skin es por clase"
	return "" if DatosSkins.equipar(historia, meta, &"phreaker", &"serie") else "serie siempre se puede equipar"


func test_condiciones_de_juego(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"skins": [], "logros": []}
	var meta: Dictionary = _meta(0)
	for id: StringName in [&"oro_root", &"fantasma", &"glitch", &"crt_arcoiris"]:
		if DatosSkins.desbloqueada(historia, meta, id):
			return "%s empieza bloqueada" % id
	meta["finales"] = ["b"]
	historia["logros"] = ["jefe_sin_dano"]
	meta["records_arcade"]["infinito"] = [{"oleada": 25}]
	for id: StringName in [&"oro_root", &"fantasma", &"glitch"]:
		if not DatosSkins.desbloqueada(historia, meta, id):
			return "%s: su condición de juego" % id
	meta["records_arcade"]["infinito"] = [{"oleada": 24}]
	if DatosSkins.desbloqueada(historia, meta, &"glitch"):
		return "glitch pide la oleada 25"
	if DatosSkins.desbloqueada(historia, meta, &"crt_arcoiris"):
		return "CRT arcoíris pide todos los logros"
	var todos: Array = []
	for logro: StringName in DatosLogros.LOGROS:
		todos.append(String(logro))
	historia["logros"] = todos
	return "" if DatosSkins.desbloqueada(historia, meta, &"crt_arcoiris") else "CRT arcoíris con todos los logros"


func test_figura_recibe_la_paleta(arbol: SceneTree) -> String:
	var historia: Dictionary = Guardado.historia
	var antes: Dictionary = historia.duplicate(true)
	historia["skins"] = ["sangre_kernel"]
	historia["skin"] = {"phreaker": "sangre_kernel"}
	var raiz: Node2D = Node2D.new()
	arbol.root.add_child(raiz)
	Juego.iniciar_partida(&"phreaker", 31)
	var actor: Jugador = Jugador.new()
	actor.clase = &"phreaker"
	actor.control = ControlFuente.new()
	raiz.add_child(actor)
	var fallos: PackedStringArray = []
	if actor.skin != &"sangre_kernel" or actor.figura == null or actor.figura.skin != &"sangre_kernel":
		fallos.append("el jugador y su Figura llevan la skin equipada")
	elif float(actor.figura.uniformes_skin["skin_activa"]) != 1.0 or actor.figura.uniformes_skin["skin_cuerpo"] != DatosSkins.SKINS[&"sangre_kernel"]["cuerpo"]:
		fallos.append("la Figura recibe la paleta (uniformes %s)" % str(actor.figura.uniformes_skin))
	var marco: PanelContainer = Hud.marco_skin(actor.skin, actor.clase)
	if (marco.get_theme_stylebox("panel") as StyleBoxFlat).border_color != DatosSkins.SKINS[&"sangre_kernel"]["marco"]:
		fallos.append("el marco del retrato de la HUD toma el color de la skin")
	marco.free()
	actor.aplicar_skin(&"no_existe")
	if actor.figura != null and (actor.figura.skin != &"serie" or float(actor.figura.uniformes_skin["skin_activa"]) != 0.0):
		fallos.append("una skin desconocida vuelve a serie sin tocar el sprite")
	raiz.free()
	historia.clear()
	historia.merge(antes)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_guardado_viejo_o_id_inexistente_vuelve_a_serie(_arbol: SceneTree) -> String:
	var meta: Dictionary = _meta(0)
	var casos: Array[Dictionary] = [
		{},
		{"skin": "texto suelto"},
		{"skin": {"rompehielos": "no_existe"}, "skins": ["no_existe"]},
		{"skin": {"rompehielos": "glitch"}, "skins": []},
		{"skin": {"rompehielos": 7}},
	]
	for historia: Dictionary in casos:
		if DatosSkins.skin_de(historia, &"rompehielos", meta) != &"serie":
			return "Con %s debe salir serie" % str(historia)
	var sucia: Dictionary = {"skin": {"rompehielos": "no_existe", "clase_vieja": "escarcha", "rootkit": "escarcha"}, "skins": ["escarcha", "no_existe", "escarcha"]}
	DatosSkins.sanear(sucia, meta)
	if sucia["skin"] != {"rootkit": "escarcha"} or sucia["skins"] != ["escarcha"]:
		return "sanear deja solo clases y skins válidas: %s" % str(sucia)
	# Un guardado v2 (sin las claves de V2-3/V2-4) se migra y la skin es la de serie.
	var viejo: Dictionary = Guardado.nuevo()
	viejo["version"] = 2
	viejo["historia"].erase("skin")
	viejo["historia"].erase("skins")
	var ruta: String = "res://logs/test_skins.tmp"
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(viejo))
	archivo.close()
	var leido: Dictionary = Guardado.leer(ruta)
	for sobra: String in [ruta, ruta + ".bak", Guardado.ruta_respaldo(ruta, 2)]:
		if FileAccess.file_exists(sobra):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(sobra))
	return "" if DatosSkins.skin_de(leido["historia"], &"rootkit", leido["meta"]) == &"serie" else "Un guardado viejo debe salir con serie"


func test_efectos_y_accesibilidad(_arbol: SceneTree) -> String:
	var sin_visor: Color = Color(0, 0, 0, 0)
	if float(DatosSkins.uniformes(&"glitch", sin_visor, false)["skin_glitch"]) != 0.0:
		return "Con «Glitch y destellos» apagado la skin glitch no desfasa"
	if float(DatosSkins.uniformes(&"glitch", sin_visor, true)["skin_glitch"]) <= 0.0:
		return "La skin glitch desfasa con los destellos encendidos"
	if float(DatosSkins.uniformes(&"fantasma", sin_visor, true)["skin_alfa"]) >= 1.0 or float(DatosSkins.datos(&"fantasma")["estela_duracion"]) <= 1.0:
		return "Fantasma: translúcida y con estela larga"
	if float(DatosSkins.uniformes(&"oro_root", sin_visor, true)["skin_hdr"]) <= 1.0:
		return "Oro root brilla (HDR)"
	if float(DatosSkins.uniformes(&"crt_arcoiris", sin_visor, true)["skin_ciclo"]) <= 0.0:
		return "CRT arcoíris cicla el tono"
	if float(DatosSkins.uniformes(&"serie", sin_visor, true)["skin_activa"]) != 0.0:
		return "Serie con el visor de base no toca el sprite"
	# Sin pantalla el material no existe (no-op seguro).
	return "" if Figura.material_skin(&"glitch") == null or Arte.graficos() else "Sin pantalla no se crea material"


func test_visor_y_estela_se_combinan(_arbol: SceneTree) -> String:
	var meta: Dictionary = _meta(0)
	var historia: Dictionary = {"skins": ["ambar_nucleo"], "skin": {"rootkit": "ambar_nucleo"}, "cosmeticos": {"visor": "cian", "estela": "cian"}}
	if DatosSkins.color_visor(historia, &"rootkit", meta) != DatosSkins.SKINS[&"ambar_nucleo"]["acento"]:
		return "Con el visor de base manda el acento de la skin"
	if DatosSkins.color_estela(historia, &"rootkit", meta) != DatosSkins.SKINS[&"ambar_nucleo"]["estela"]:
		return "Con la estela de base manda la de la skin"
	historia["cosmeticos"] = {"visor": "verde", "estela": "violeta"}
	if DatosSkins.color_visor(historia, &"rootkit", meta) != DatosLogros.VISORES["verde"]:
		return "El visor elegido en el armario se mantiene"
	if DatosSkins.color_estela(historia, &"rootkit", meta) != DatosLogros.ESTELAS["violeta"]:
		return "La estela elegida en el armario se mantiene"
	var uniformes: Dictionary = DatosSkins.uniformes(&"serie", DatosLogros.VISORES["verde"], true)
	if float(uniformes["skin_activa"]) != 1.0 or float(uniformes["skin_cuerpo_activo"]) != 0.0:
		return "Con serie y un visor elegido solo cambia el visor"
	return ""


func test_cartel_nuevo_de_lo_comprable(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"skins": [], "personajes": []}
	var meta: Dictionary = _meta(10)
	if not DatosSkins.novedades(historia, meta).is_empty():
		return "Sin datos no hay nada nuevo"
	meta["datos"] = 360
	var novedades: Array[String] = DatosSkins.novedades(historia, meta)
	if not "skin:terminal_verde" in novedades or not "clase:daemonista" in novedades or "clase:phreaker" in novedades:
		return "Novedades con 360 datos: %s" % str(novedades)
	DatosSkins.marcar_vistas(historia, meta, "skin")
	novedades = DatosSkins.novedades(historia, meta)
	if novedades.any(func(clave: String) -> bool: return clave.begins_with("skin:")):
		return "Al abrir el Armario se marcan vistas"
	return "" if "clase:daemonista" in novedades else "Las clases se marcan aparte (en el portal)"


func test_armario_con_pestanas_compra_y_equipa(arbol: SceneTree) -> String:
	var historia: Dictionary = Guardado.historia
	var antes: Dictionary = historia.duplicate(true)
	var meta: Dictionary = Juego.meta
	var meta_antes: Dictionary = meta.duplicate(true)
	historia["skins"] = []
	historia["skin"] = {}
	meta["datos"] = 100
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	main._nuevo_flujo()
	main.flujo.empezar(&"rootkit", 22, true)
	await arbol.process_frame
	PanelesHub.armario(main)
	await arbol.process_frame
	var fallos: PackedStringArray = []
	var pestanas: Array[String] = []
	var skins: Dictionary = {}
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if nodo.has_meta(&"pestana"):
			pestanas.append(String(nodo.get_meta(&"pestana")))
		if nodo.has_meta(&"skin"):
			skins[nodo.get_meta(&"skin")] = nodo
	if pestanas != ["visor", "estela", "estilo"]:
		fallos.append("pestañas Visor / Estela / Estilo (%s)" % str(pestanas))
	if skins.size() != DatosSkins.SKINS.size():
		fallos.append("una fila por skin (%d)" % skins.size())
	var vistas: Array[Node] = main._caja.find_children("VistaSkin", "", true, false)
	if vistas.size() != 1:
		fallos.append("vista previa animada de la skin")
	if skins.has(&"terminal_verde"):
		(skins[&"terminal_verde"] as Button).focus_entered.emit()
		if vistas.size() == 1 and (vistas[0] as PanelesHub.VistaClase).skin_visible() != &"terminal_verde":
			fallos.append("la vista previa sigue a la skin con el foco")
		(skins[&"terminal_verde"] as Button).pressed.emit()
		await arbol.process_frame
	if int(meta["datos"]) != 40 or DatosSkins.skin_de(historia, &"rootkit", meta) != &"terminal_verde":
		fallos.append("comprar y equipar desde el Armario (datos %d)" % int(meta["datos"]))
	if is_instance_valid(main.flujo.sala) and main.flujo.sala.jugador.skin != &"terminal_verde":
		fallos.append("NULL del hub se pone la skin al momento")
	PanelesHub.armario(main, "visor")
	await arbol.process_frame
	var colores: int = 0
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if (nodo as Button).text.ends_with(main.tr("COLOR_CIAN")):
			colores += 1
	if colores == 0:
		fallos.append("la pestaña Visor sigue con los colores")
	main.free()
	arbol.paused = false
	historia.clear()
	historia.merge(antes)
	meta.clear()
	meta.merge(meta_antes)
	return "" if fallos.is_empty() else "; ".join(fallos)


## Integración V2-4 × V2-5: un récord real del Infinito (por RecordsArcade, como al acabar una partida) desbloquea el
## Phreaker en la oleada 15 y la skin glitch en la 25.
func test_records_arcade_reales_desbloquean(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"skins": [], "logros": [], "personajes": []}
	var meta: Dictionary = {"datos": 0, "victorias": 0, "finales": []}
	RecordsArcade.registrar(meta, DatosArcade.INFINITO, {"puntos": 900, "oleada": 14})
	if DatosPersonajes.desbloqueada(historia, meta, &"phreaker"):
		return "Phreaker con la oleada 14"
	RecordsArcade.registrar(meta, DatosArcade.INFINITO, {"puntos": 1500, "oleada": 15})
	if not DatosPersonajes.desbloqueada(historia, meta, &"phreaker"):
		return "Phreaker no se desbloquea con un récord real de la oleada 15"
	if DatosSkins.desbloqueada(historia, meta, &"glitch"):
		return "glitch con la oleada 15"
	RecordsArcade.registrar(meta, DatosArcade.INFINITO, {"puntos": 2500, "oleada": 25})
	return "" if DatosSkins.desbloqueada(historia, meta, &"glitch") else "glitch no se desbloquea con un récord real de la oleada 25"


func test_cartel_nuevo_en_portal_al_tener_datos(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 500, "victorias": 0, "partidas": 0, "finales": [], "nodos": {}, "sobrecarga": false}
	var historia: Dictionary = {"skins": [], "personajes": [], "comprables_vistos": []}
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.portal_manual = true
	flujo.historia = historia
	arbol.root.add_child(flujo)
	flujo.empezar(&"rompehielos", 321)
	await arbol.process_frame
	var hub: Hub = flujo.hub_nodo
	hub.marcar_comprables()
	var fallo: String = ""
	if not hub._nuevos.has(&"tienda_portal"):
		fallo = "Falta cartel NUEVO sobre el portal con 500 datos"
	else:
		hub.quitar_comprable(&"portal")
		if hub._nuevos.has(&"tienda_portal"):
			fallo = "quitar_comprable(&\"portal\") no retiró el cartel NUEVO"
	flujo.free()
	Juego.meta = meta_previa
	return fallo
