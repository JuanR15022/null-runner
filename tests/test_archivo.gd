extends RefCounted

## Archivo del hub (GDD §14.4 y §14.7): lore por series con premio por serie, logros, récords y galería.

func test_lore_por_series_y_premios(arbol: SceneTree) -> String:
	var historia: Dictionary = {}
	for id: StringName in DatosLore.SERIES[&"diario"]:
		DatosLore.obtener(historia, id)
	DatosLore.obtener(historia, &"actas_1")
	var lineas: Array[Dictionary] = PanelesHub.lineas_archivo("lore", historia)
	var botones: int = 0
	var vistos: int = 0
	var faltan: int = 0
	for linea: Dictionary in lineas:
		botones += int(linea.has("serie"))
		if linea.get("texto", "") == "ARCHIVO_FALTA":
			faltan += 1
		elif String(linea.get("texto", "")).begins_with("LORE_"):
			vistos += 1
	var correcto: bool = botones == 1 and vistos == 7 and faltan == 17
	# Premio de cada serie, una sola vez.
	for serie: StringName in DatosLore.SERIES:
		if not String(serie) in historia.get("series", []):
			historia.get_or_add("series", []).append(String(serie))
	correcto = correcto and not Logros.canjear_serie(historia, &"diario") and Logros.canjear_serie(historia, &"diario", &"antena")
	correcto = correcto and not Logros.canjear_serie(historia, &"diario", &"antena") and historia["artefacto_inicial"] == "antena"
	correcto = correcto and Logros.canjear_serie(historia, &"actas") and Contratos.desbloqueado(historia, DatosContratos.POR_SERIE)
	correcto = correcto and Logros.canjear_serie(historia, &"recuerdos") and DatosLogros.color_desbloqueado(historia, "visor", DatosLogros.VISOR_SERIE)
	correcto = correcto and Logros.canjear_serie(historia, &"registros") and int(historia["retirada_extra"]) == 1
	if not correcto:
		return "Lore por series o premios de serie"
	# Los premios se notan al empezar: artefacto inicial y re-tirada extra.
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = historia
	arbol.root.add_child(flujo)
	flujo.empezar(&"rootkit", 12, false)
	correcto = &"antena" in Juego.partida["artefactos"] and int(Juego.partida["retiradas"]) == 1
	flujo.free()
	return "" if correcto else "El artefacto inicial y la re-tirada extra deben llegar a la partida"


func test_logros_records_y_galeria(arbol: SceneTree) -> String:
	var historia: Dictionary = {"logros": ["primer_jefe"], "records": {"mejor_tiempo": 125.0, "mas_lejos": 17.0}, "vistos": ["escaner", "cerbero"]}
	var logros: Array[Dictionary] = PanelesHub.lineas_archivo("logros", historia)
	var hechos: int = 0
	for linea: Dictionary in logros:
		hechos += int(linea.get("texto", "") == "ARCHIVO_LOGRO_HECHO")
	var correcto: bool = logros.size() == DatosLogros.LOGROS.size() + 1 and hechos == 1
	var records: Array[Dictionary] = PanelesHub.lineas_archivo("records", historia)
	correcto = correcto and records.size() == Logros.RECORDS.size() and records[0]["args"] == [2, 5] and records[1]["args"] == [17]
	var galeria: Array[Dictionary] = PanelesHub.lineas_archivo("galeria", historia)
	var fichas: int = 0
	for linea: Dictionary in galeria:
		fichas += int(linea.get("texto", "") == "ARCHIVO_FICHA")
	correcto = correcto and fichas == 2 and galeria.size() == 1 + DatosEnemigos.TIPOS.size() - 1 + DatosZonas.JEFES.size()
	if not correcto:
		return "Secciones de logros, récords o galería"
	# Una partida registra en la galería los enemigos que aparecen.
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	for i: int in range(240):
		await arbol.physics_frame
		if not Juego.partida.get("vistos", []).is_empty():
			break
	var vistos: Array = Juego.partida.get("vistos", []).duplicate()
	flujo.free()
	return "" if not vistos.is_empty() else "La partida debe apuntar los enemigos vistos"


func test_textos_nuevos_en_es_y_en(_arbol: SceneTree) -> String:
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var textos: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3:
			textos[fila[0]] = fila
	var claves: Array[String] = []
	for id: StringName in DatosArmas.ARMAS:
		claves.append_array(["ARMA_" + String(id).to_upper(), "DESC_ARMA_" + String(id).to_upper(), "EXPLOITS_ARMA_" + String(id).to_upper()])
	for id: StringName in DatosArmas.HABILIDADES:
		claves.append_array(["HAB_" + String(id).to_upper(), "DESC_HAB_" + String(id).to_upper()])
	for id: StringName in DatosContratos.CONTRATOS:
		claves.append_array(["CONTRATO_" + String(id).to_upper(), "DESC_CONTRATO_" + String(id).to_upper()])
	for id: StringName in DatosLogros.LOGROS:
		claves.append_array(["LOGRO_" + String(id).to_upper(), "DESC_LOGRO_" + String(id).to_upper()])
	for id: StringName in DatosEncargos.ENCARGOS:
		claves.append("ENCARGO_" + String(id).to_upper())
	for zona: StringName in DatosHub.ORDEN:
		claves.append_array(["HUB_ZONA_" + String(zona).to_upper(), "HUB_ECO_" + String(zona).to_upper()])
	for tipo: Dictionary in [DatosLogros.VISORES, DatosLogros.ESTELAS]:
		for id: String in tipo:
			claves.append("COLOR_" + id.to_upper())
	for id: StringName in DatosEnemigos.TIPOS:
		if id != &"jefe":
			claves.append_array([String(id).to_upper(), "GALERIA_" + String(id).to_upper()])
	for id: StringName in DatosZonas.JEFES:
		claves.append("GALERIA_" + String(id).to_upper())
	for serie: StringName in DatosLore.PREMIOS_SERIE:
		claves.append("PREMIO_SERIE_" + String(DatosLore.PREMIOS_SERIE[serie]).to_upper())
	for id: String in Logros.RECORDS:
		claves.append_array(["RECORD_" + id.to_upper(), "RECORD_" + id.to_upper() + "_NADA"])
	for fila: Array in DatosHub.CARTELES:
		claves.append(fila[1])
	for zona: StringName in DatosHub.ZONAS:
		for id: StringName in DatosHub.ZONAS[zona]["puestos"]:
			if not id in [&"portal", &"cartel"]:
				claves.append(Hub.PuestoHub.rotulo(id))
	claves.append_array(["MIRADOR_A", "MIRADOR_B", "MIRADOR_AB", "HUB_NUEVO", "HUB_DPS", "LOGRO_AVISO", "TIENDA_CERRADA", "JEFE_FURIA",
		"EXPLOIT_OCULTO", "MAPA_CONTRATO_NIEBLA", "FIN_BONUS_CONTRATOS", "GATO_MIAU", "HUB_SALA_DEV", "ENCARGO_HECHO", "ENCARGO_CADUCADO",
		"ESCOLTA_PERDIDA", "MAPA_ACTUALIZADO", "FICHA_ARMA", "FICHA_HABILIDAD", "CONTRATO_FILA", "HUB_TABLON_TITULO", "HUB_ALTAR_TITULO"])
	var faltan: Array[String] = []
	for clave: String in claves:
		if not textos.has(clave) or textos[clave][1].strip_edges().is_empty() or textos[clave][2].strip_edges().is_empty():
			faltan.append(clave)
	return "" if faltan.is_empty() else "Faltan textos: %s" % str(faltan)
