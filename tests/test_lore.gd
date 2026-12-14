extends RefCounted

## Lore (GDD §14.4): 24 fragmentos en 4 series de 6, sin duplicados hasta tenerlos todos, y NPC escondidos.

func test_veinticuatro_fragmentos_con_texto(_arbol: SceneTree) -> String:
	var todos: Array[StringName] = DatosLore.todos()
	if DatosLore.SERIES.size() != 4 or todos.size() != 24:
		return "Deben ser 4 series de 6"
	for serie: StringName in DatosLore.SERIES:
		if DatosLore.SERIES[serie].size() != 6:
			return "La serie %s no tiene 6" % serie
		for clave: String in ["SERIE_" + String(serie).to_upper()]:
			if TranslationServer.translate(clave) == clave:
				return "Falta el nombre de la serie %s" % serie
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var textos: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3:
			textos[fila[0]] = fila
	for id: StringName in todos:
		var clave: String = DatosLore.clave(id)
		if not textos.has(clave) or textos[clave][1].length() < 40 or textos[clave][2].length() < 40:
			return "Falta el fragmento %s en es o en" % id
	return ""


func test_sin_duplicados_hasta_tenerlos_todos(_arbol: SceneTree) -> String:
	var historia: Dictionary = {}
	var rng: RandomNumberGenerator = Juego.rng_mundo(1, 5)
	var vistos: Dictionary = {}
	var series: Array[StringName] = []
	for i: int in range(24):
		var id: StringName = DatosLore.siguiente(historia, rng)
		if id == &"" or vistos.has(id):
			return "Fragmento repetido o vacío antes de completar: %s" % id
		vistos[id] = true
		var serie: StringName = DatosLore.obtener(historia, id)
		if serie != &"":
			series.append(serie)
	var correcto: bool = DatosLore.siguiente(historia, rng) == &"" and series.size() == 4 and historia["series"].size() == 4
	correcto = correcto and DatosLore.obtener(historia, &"diario_1") == &""
	return "" if correcto else "Al tener los 24 no hay más; cada serie se completa una vez"


func test_fragmentos_desde_salas_terminal_y_jefe(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	flujo.exploracion.dar_fragmento()
	flujo.exploracion.ejecutar_comando(&"cat")
	flujo.exploracion.dar_fragmento(true)
	var correcto: bool = flujo.historia["fragmentos"].size() == 3 and int(Juego.partida["secretos"]["fragmentos"]) == 3
	flujo.historia["fragmentos"].assign(DatosLore.todos().map(func(id: StringName) -> String: return String(id)))
	var datos: int = Juego.partida["datos"]
	flujo.exploracion.dar_fragmento()
	correcto = correcto and Juego.partida["datos"] == datos + DatosSecretos.FRAGMENTO_REPETIDO_DATOS
	flujo.free()
	return "" if correcto else "Los fragmentos llegan por sala, terminal y jefe; completos dan datos"


func test_npcs_persisten_en_el_guardado(_arbol: SceneTree) -> String:
	var ruta: String = "res://logs/test_lore.tmp"
	var historia: Dictionary = Guardado.nuevo()["historia"]
	var correcto: bool = not DatosLore.encontrar(historia, &"abuela_cobol") and DatosLore.encontrar(historia, &"abuela_cobol")
	correcto = correcto and not DatosLore.encontrar(historia, &"abuela_cobol")
	DatosLore.obtener(historia, &"actas_3")
	var datos: Dictionary = Guardado.nuevo()
	datos["historia"] = historia
	correcto = correcto and Guardado.escribir(datos, ruta) == OK
	var leida: Dictionary = Guardado.leer(ruta)["historia"]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	correcto = correcto and DatosLore.en_hub(leida, &"abuela_cobol") and int(leida["escondidos"]["abuela_cobol"]) == 3 and "actas_3" in leida["fragmentos"]
	for npc: StringName in DatosLore.NPCS:
		correcto = correcto and DatosEventos.EVENTOS.has(DatosLore.NPCS[npc]["evento"]) and DatosDialogos.PERSONAJES.has(npc)
	return "" if correcto else "Los NPC escondidos y los fragmentos deben quedar en el guardado"
