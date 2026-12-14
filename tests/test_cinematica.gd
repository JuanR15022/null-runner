extends RefCounted


func _guiones() -> Dictionary:
	var lista: Dictionary = {
		"intro": GuionesCine.intro(), "creditos": GuionesCine.creditos(),
		"final_a_bit_copia": GuionesCine.final("a", {"bit": "liberar", "boveda": "copiar"}),
		"final_a_quema": GuionesCine.final("a", {"bit": "absorber", "boveda": "quemar"}),
		"final_b": GuionesCine.final("b", {}),
	}
	for id: StringName in DatosZonas.JEFES:
		lista["%s_presentacion" % id] = GuionesCine.jefe(id, "presentacion")
		lista["%s_muerte" % id] = GuionesCine.jefe(id, "muerte")
	return lista


func test_cinematicas_completas_en_headless(arbol: SceneTree) -> String:
	var registro: DirectorBot.Registro = DirectorBot.Registro.new()
	OS.add_logger(registro)
	var escala: float = Engine.time_scale
	Engine.time_scale = 6.0
	var fallo: String = ""
	var guiones: Dictionary = _guiones()
	for nombre: String in guiones:
		var cine: Cinematica = Cinematica.new()
		cine.pasos.assign(guiones[nombre])
		cine.escena = not nombre.contains("_presentacion") and not nombre.contains("_muerte")
		arbol.root.add_child(cine)
		var saltadas: Array[bool] = []
		cine.terminada.connect(func(saltada: bool) -> void: saltadas.append(saltada))
		for i: int in range(20000):
			await arbol.process_frame
			if cine.acabada:
				break
		var completa: bool = saltadas == [false] and cine.indice >= cine.pasos.size()
		var paso: int = cine.indice
		cine.free()
		if not completa:
			fallo = "La cinemática %s no terminó sola (paso %d)" % [nombre, paso]
			break
	Engine.time_scale = escala
	OS.remove_logger(registro)
	if not fallo.is_empty():
		return fallo
	return "" if registro.errores().is_empty() else "Errores en cinemáticas: %s" % str(registro.errores())


func test_saltar_manteniendo_tecla(arbol: SceneTree) -> String:
	var cine: Cinematica = Cinematica.new()
	cine.pasos = GuionesCine.intro()
	arbol.root.add_child(cine)
	var saltadas: Array[bool] = []
	cine.terminada.connect(func(saltada: bool) -> void: saltadas.append(saltada))
	for i: int in range(10):
		await arbol.process_frame
	Input.action_press("interactuar")
	var cuadros: int = 0
	for i: int in range(240):
		await arbol.process_frame
		cuadros += 1
		if cine.acabada:
			break
	Input.action_release("interactuar")
	var correcto: bool = saltadas == [true] and cine.indice < cine.pasos.size() - 1
	correcto = correcto and cuadros >= floori(DatosDialogos.SALTAR_MANTENER * 60.0 * 0.5)
	cine.free()
	return "" if correcto else "Mantener E debe saltar la intro (cuadros: %d)" % cuadros


func test_bot_salta_solo(arbol: SceneTree) -> String:
	var cine: Cinematica = Cinematica.new()
	cine.pasos = GuionesCine.final("b", {})
	cine.bot = true
	arbol.root.add_child(cine)
	var saltadas: Array[bool] = []
	cine.terminada.connect(func(saltada: bool) -> void: saltadas.append(saltada))
	for i: int in range(3):
		await arbol.process_frame
	var correcto: bool = saltadas == [true] and cine.acabada
	cine.free()
	return "" if correcto else "En modo bot la cinemática se salta sola"


## V2.3: la intro subida de nivel. Presenta a NULL y la Malla, conserva las líneas que el final verdadero contesta
## («¿Duele?», «…No.»), usa sus decorados (sala de datos, firewall, caída y Sótano), cambia de música con cada acto,
## acaba en el cartel con el lema y no nombra ningún giro (gc solo susurra; nada de TESELA ni del origen de BIT).
func test_intro_v23_presenta_sin_revelar(arbol: SceneTree) -> String:
	var pasos: Array[Dictionary] = GuionesCine.intro()
	var fallos: PackedStringArray = []
	var tipos: Dictionary = {}
	var decorados: Array[StringName] = []
	var musicas: Array[String] = []
	var textos: Array[String] = []
	var hablan: Dictionary = {}
	var fijo: float = 0.0
	for paso: Dictionary in pasos:
		tipos[String(paso["t"])] = int(tipos.get(String(paso["t"]), 0)) + 1
		if paso["t"] == "escenario":
			decorados.append(StringName(paso["tipo"]))
		if paso["t"] == "musica":
			musicas.append(String(paso["id"]))
		for campo: String in ["texto", "sub"]:
			if paso.has(campo):
				textos.append(String(paso[campo]))
		if paso["t"] == "linea":
			hablan[StringName(paso["quien"])] = true
		elif bool(paso.get("esperar", true)):
			fijo += float(paso.get("s", 0.0))
	for decorado: StringName in [&"sala_datos", &"barrera", &"caida", &"sotano", &"gc"]:
		if not decorado in decorados:
			fallos.append("falta el decorado %s" % decorado)
	if musicas != ["menu", "jefe", "hub"]:
		fallos.append("la música no cambia con los actos: %s" % str(musicas))
	for clave: String in ["CINE_INTRO_5", "CINE_INTRO_7", "CINE_INTRO_GC", "CINE_INTRO_SUB", "MENU_TITULO"]:
		if not clave in textos:
			fallos.append("falta el texto %s" % clave)
	for tipo: String in ["camara", "luz", "glitch", "sacudida", "destello", "retrato", "particulas", "rotulo", "susurro"]:
		if int(tipos.get(tipo, 0)) == 0:
			fallos.append("la intro no usa «%s»" % tipo)
	if int(tipos.get("camara", 0)) < 6 or int(tipos.get("linea", 0)) < 10 or int(tipos.get("linea", 0)) > 16:
		fallos.append("planos de cámara o líneas fuera de lo previsto (%d planos, %d líneas)" % [int(tipos.get("camara", 0)), int(tipos.get("linea", 0))])
	for quien: StringName in [&"arconte", &"bit", &"null", &"eco"]:
		if not hablan.has(quien):
			fallos.append("no habla %s" % quien)
	if hablan.has(&"gc") or hablan.has(&"tesela"):
		fallos.append("gc o TESELA hablan en la intro (giro revelado)")
	if (pasos[-2] as Dictionary)["t"] != "rotulo":
		fallos.append("la intro no acaba en el cartel del título")
	# Ningún texto de terminal se escribe con el velo negro puesto (lo taparía): solo antes del primer fundido, sobre negro.
	var velo: float = 0.0
	var fundidos: int = 0
	for paso: Dictionary in pasos:
		if paso["t"] == "fundido":
			velo = float(paso.get("a", 1.0))
			fundidos += 1
		elif paso["t"] == "terminal" and velo >= 1.0 and fundidos > 0:
			fallos.append("%s se escribe con el velo negro puesto" % paso["texto"])
	# Lo que dura sin contar las líneas (que avanzan solas o con el jugador): menos de 45 s.
	if fijo > 45.0:
		fallos.append("los tramos fijos de la intro duran %.1f s" % fijo)
	# Los textos nuevos existen en los dos idiomas y ninguno nombra un giro.
	var nodo: Node = Node.new()
	arbol.root.add_child(nodo)
	var previo: String = TranslationServer.get_locale()
	for idioma: String in ["es", "en"]:
		TranslationServer.set_locale(idioma)
		for clave: String in textos:
			var texto: String = nodo.tr(clave)
			if texto == clave or texto.is_empty():
				fallos.append("%s sin traducir en %s" % [clave, idioma])
			if clave != "CINE_INTRO_GC":
				for giro: String in ["TESELA", "gc:", "ingeniera", "engineer", "copia de", "copy of"]:
					if texto.containsn(giro):
						fallos.append("%s (%s) nombra un giro: %s" % [clave, idioma, giro])
	TranslationServer.set_locale(previo)
	nodo.free()
	# Los decorados nuevos se montan sin errores y sin dibujar en headless.
	for tipo: StringName in [&"sala_datos", &"barrera", &"caida"]:
		var decorado: EscenarioCine = EscenarioCine.new()
		decorado.tipo = tipo
		decorado.abierto = 1.0
		decorado.presencia = 0.5
		decorado.mezcla = 1.0
		arbol.root.add_child(decorado)
		decorado.free()
	return "; ".join(fallos)
