extends RefCounted

## V2.2: final verdadero (C, «Punto de restauración»), finales A y B con epílogo, líneas de segunda partida, la presencia gc,
## el poscréditos y su guardado aditivo (docs/GUION.md §4–§7).


func _historia_con_diario() -> Dictionary:
	var historia: Dictionary = {}
	for id: StringName in DatosLore.SERIES[DatosFinales.SERIE_CLAVE]:
		DatosLore.obtener(historia, id)
	return historia


func _textos() -> Dictionary:
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var textos: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3:
			textos[fila[0]] = fila
	return textos


func _claves_de(pasos: Array) -> Array[String]:
	var lista: Array[String] = []
	for paso: Dictionary in pasos:
		for campo: String in ["texto", "sub"]:
			if paso.has(campo):
				lista.append(String(paso[campo]))
	return lista


func _flujo(arbol: SceneTree, historia: Dictionary) -> Partida:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.bot = true
	flujo.historia = historia
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", 930)
	datos.merge({"zona": 3, "sala": Sector.PASOS.size() - 1}, true)
	flujo.continuar(datos)
	return flujo


func _esperar(arbol: SceneTree, cuadros: int = 3) -> void:
	for i: int in range(cuadros):
		await arbol.process_frame


## Cada condición por separado bloquea la tercera opción (con su motivo); todas juntas la abren y llevan al final C.
func test_condiciones_del_final_c(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta.duplicate(true)
	var completo: Dictionary = {"bit": "liberar", "boveda": "copiar"}
	var con_final: Dictionary = {"finales": ["b"]}
	var casos: Array[Array] = [
		[{"finales": []}, _historia_con_diario(), completo, "final"],
		[con_final, {}, completo, "serie"],
		[con_final, _historia_con_diario(), {"bit": "absorber", "boveda": "copiar"}, "bit"],
		[con_final, _historia_con_diario(), {"bit": "liberar", "boveda": "quemar"}, "boveda"],
		[con_final, _historia_con_diario(), completo, ""],
	]
	for caso: Array in casos:
		var estado: Dictionary = DatosFinales.estado(caso[0], caso[1], caso[2])
		if estado["falta"] != caso[3] or estado["disponible"] != (caso[3] == ""):
			return "Condición del final C mal evaluada: %s (esperado «%s»)" % [str(estado), caso[3]]
	# Cinco de seis fragmentos del diario no bastan y el motivo lleva el progreso visible.
	var casi: Dictionary = _historia_con_diario()
	casi["fragmentos"].erase(String(DatosLore.SERIES[DatosFinales.SERIE_CLAVE][0]))
	var estado_casi: Dictionary = DatosFinales.estado(con_final, casi, completo)
	var correcto: bool = not estado_casi["disponible"] and estado_casi["falta"] == "serie" and estado_casi["serie"] == 5
	# En la partida: sin las condiciones no se puede restaurar; con ellas, sí, y el final es el C.
	Juego.meta["finales"] = []
	var flujo: Partida = _flujo(arbol, _historia_con_diario())
	correcto = correcto and flujo.decidir(&"bit", &"liberar") and flujo.decidir(&"boveda", &"copiar")
	correcto = correcto and not flujo.decidir(&"trono", DatosFinales.RESTAURAR) and not Juego.partida["decisiones"].has("trono")
	Juego.meta["finales"] = ["a"]
	correcto = correcto and Partida.opcion_disponible(&"trono", DatosFinales.RESTAURAR, flujo.historia)
	correcto = correcto and flujo.decidir(&"trono", DatosFinales.RESTAURAR) and Partida.final_actual() == "c"
	flujo.free()
	# Restaurar no es una opción de BIT ni de la Bóveda.
	flujo = _flujo(arbol, _historia_con_diario())
	correcto = correcto and not flujo.decidir(&"bit", DatosFinales.RESTAURAR)
	flujo.free()
	Juego.meta = meta_previa
	return "" if correcto else "El final C debe abrirse solo con un final visto, el diario completo, BIT liberado y la Bóveda copiada"


## La tercera opción sale «???» tachada con su motivo críptico; abierta, con su texto y una línea previa.
func test_opcion_tachada_con_motivo(arbol: SceneTree) -> String:
	var correcto: bool = true
	for falta: String in DatosFinales.CONDICIONES:
		var estado: Dictionary = {"disponible": false, "falta": falta, "serie": 3, "total": 6}
		var opciones: Array = DatosDialogos.pasos_decision(&"trono", 1, {"c": estado}).back()["opciones"]
		var fila: Dictionary = opciones[2]
		correcto = correcto and opciones.size() == 3 and fila["id"] == DatosFinales.RESTAURAR and fila["texto"] == DatosFinales.OPCION_OCULTA
		correcto = correcto and fila.get("bloqueo", "") == DatosFinales.MOTIVOS[falta]
		correcto = correcto and (falta != "serie" or fila.get("bloqueo_args", []) == [3, 6])
	var abierta: Array[Dictionary] = DatosDialogos.pasos_decision(&"trono", 1, {"c": {"disponible": true}})
	correcto = correcto and abierta.back()["opciones"][2]["texto"] == DatosFinales.OPCION_TEXTO and not abierta.back()["opciones"][2].has("bloqueo")
	correcto = correcto and abierta[abierta.size() - 2].get("texto", "") == DatosFinales.PREVIO_C
	# Sin contexto, el trono sigue como siempre (dos opciones).
	correcto = correcto and DatosDialogos.pasos_decision(&"trono", 1).back()["opciones"].size() == 2
	# En la caja: tachada no se elige y su motivo lleva el progreso del diario; abierta, sí.
	var caja: Dialogo = Dialogo.new()
	arbol.root.add_child(caja)
	caja.mostrar(DatosDialogos.pasos_decision(&"trono", 1, {"c": {"disponible": false, "falta": "serie", "serie": 4, "total": 6}}))
	caja.saltar()
	var texto_boton: String = ""
	for boton: Node in caja.find_children("*", "Button", true, false):
		if (boton as Button).disabled:
			texto_boton = (boton as Button).text
	correcto = correcto and not caja.elegir(DatosFinales.RESTAURAR) and texto_boton.contains("4/6")
	caja.free()
	caja = Dialogo.new()
	arbol.root.add_child(caja)
	caja.mostrar(abierta)
	caja.saltar()
	correcto = correcto and caja.elegir(DatosFinales.RESTAURAR)
	caja.free()
	return "" if correcto else "La tercera opción del trono debe verse tachada («???») con su motivo o abierta con su texto"


## Flujo completo en pantalla: decisiones, final, créditos (con aviso o coda), poscréditos en el C y cierre con su título.
func test_flujo_completo_a_b_c_hasta_creditos(arbol: SceneTree) -> String:
	var meta: Dictionary = Juego.meta.duplicate(true)
	var historia: Dictionary = Guardado.historia.duplicate(true)
	var fallo: String = ""
	for caso: Array in [["a", &"liberar", &"copiar", &"abrir"], ["b", &"absorber", &"quemar", &"tomar"], ["c", &"liberar", &"copiar", DatosFinales.RESTAURAR]]:
		var main: PantallaPrincipal = load("res://src/main.tscn").instantiate()
		main.persistir = false
		arbol.root.add_child(main)
		Juego.meta["finales"] = ["a"] if caso[0] == "c" else []
		main._nuevo_flujo()
		main.flujo.historia = _historia_con_diario() if caso[0] == "c" else {}
		var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 980)
		datos.merge({"zona": 3, "sala": Sector.PASOS.size() - 1}, true)
		main.flujo.continuar(datos)
		var correcto: bool = true
		for paso: Array in [[&"bit", caso[1]], [&"boveda", caso[2]]]:
			main._decision(paso[0])
			main._dialogo.saltar()
			correcto = correcto and main._dialogo.elegir(paso[1])
			await _esperar(arbol)
			main._dialogo.saltar()
			await _esperar(arbol)
		main._decision(&"trono")
		main._dialogo.saltar()
		var opciones: Array[Dictionary] = main._dialogo.opciones_visibles()
		correcto = correcto and opciones.size() == 3 and (caso[0] == "c") != opciones[2].has("bloqueo")
		correcto = correcto and main._dialogo.elegir(caso[3])
		await _esperar(arbol)
		correcto = correcto and main.flujo.acabada and Juego.meta["finales"].has(caso[0]) and main.flujo.historia.get("ultimo_final", "") == caso[0]
		correcto = correcto and is_instance_valid(main._cine) and main._cine.pasos.any(func(p: Dictionary) -> bool: return p.get("texto", "") == DatosFinales.TITULOS[caso[0]])
		var vistos: Array[String] = []
		for cine: int in range(4):
			if not is_instance_valid(main._cine) or main._cine.is_queued_for_deletion():
				break
			vistos.append_array(_claves_de(main._cine.pasos))
			main._cine.saltar()
			await _esperar(arbol)
		correcto = correcto and is_instance_valid(main._panel) and main._caja.get_child(0).text == main.tr(DatosFinales.TITULOS[caso[0]])
		correcto = correcto and main._caja.get_child(main._caja.get_child_count() - 1).text == main.tr("VOLVER_MENU")
		if caso[0] == "c":
			correcto = correcto and "CREDITOS_AVISO_POS" in vistos and "POS_CONTINUARA" in vistos and not "CODA_1" in vistos
			correcto = correcto and "final_c" in main.flujo.historia.get("logros", [])
		else:
			correcto = correcto and "CODA_1" in vistos and not "POS_CONTINUARA" in vistos and not "CREDITOS_AVISO_POS" in vistos
		main.free()
		arbol.paused = false
		if not correcto:
			fallo = "Flujo del final %s: decisiones, cinemática, créditos%s y cierre" % [caso[0].to_upper(), " y poscréditos" if caso[0] == "c" else " con coda"]
			break
	Guardado.historia = historia
	Juego.meta = meta
	return fallo


## Con los 24 fragmentos el C tiene su escena extra (el paquete llega; con el Cartero en el Sótano lo entrega él).
func test_variante_24_fragmentos(_arbol: SceneTree) -> String:
	var base: Array[String] = _claves_de(GuionesCine.final("c", {}, {"presentes": DatosFinales.SIEMPRE, "todos_fragmentos": false}))
	var con_cartero: Array[String] = _claves_de(GuionesCine.final("c", {}, {"presentes": DatosFinales.SIEMPRE, "todos_fragmentos": true, "cartero": true}))
	var sin_cartero: Array[String] = _claves_de(GuionesCine.final("c", {}, {"presentes": DatosFinales.SIEMPRE, "todos_fragmentos": true, "cartero": false}))
	var correcto: bool = not "FINAL_C_EXTRA_1" in base and "FINAL_C_FIN" in base and "FINAL_C_17" in base
	correcto = correcto and "FINAL_C_EXTRA_1" in con_cartero and "FINAL_C_EXTRA_2" in con_cartero and "FINAL_C_EXTRA_4" in con_cartero
	correcto = correcto and "FINAL_C_EXTRA_2B" in sin_cartero and not "FINAL_C_EXTRA_2" in sin_cartero
	# Los créditos del C no repiten la escena extra de siempre (va dentro del final).
	correcto = correcto and not "ESCENA_EXTRA_1" in _claves_de(GuionesCine.creditos(false, true, "c")) and "ESCENA_EXTRA_1" in _claves_de(GuionesCine.creditos(false, true, "a"))
	var historia: Dictionary = {"fragmentos": DatosLore.todos().map(func(id: StringName) -> String: return String(id)), "escondidos_hub": ["cartero"]}
	var contexto: Dictionary = DatosFinales.contexto(historia, {"partidas": 7}, {"bit": "liberar"}, "c")
	correcto = correcto and contexto["todos_fragmentos"] and contexto["cartero"] and int(contexto["copias"]) == 7
	return "" if correcto else "La variante de los 24 fragmentos del final verdadero"


## Epílogo: una línea por personaje presente, distinta en A, B y C; los escondidos solo si viven en el Sótano.
func test_epilogos_segun_npc_presentes(_arbol: SceneTree) -> String:
	var textos: Dictionary = _textos()
	var pocos: Array = [&"eco", &"parche", &"luci"]
	var a: Array[String] = _claves_de(GuionesCine.final("a", {"boveda": "quemar"}, {"presentes": pocos}))
	var correcto: bool = "EPI_A_ECO" in a and "EPI_A_PARCHE" in a and "EPI_A_LUCI" in a and not "EPI_A_CARTERO" in a and not "EPI_A_BIT" in a
	var a_copia: Array[String] = _claves_de(GuionesCine.final("a", {"boveda": "copiar"}, {"presentes": pocos}))
	correcto = correcto and "FINAL_A_COPIA_2" in a_copia and not "EPI_A_PARCHE" in a_copia
	var todos: Array[String] = _claves_de(GuionesCine.final("b", {"bit": "liberar"}, {"presentes": DatosFinales.EPILOGO}))
	for npc: StringName in DatosFinales.EPILOGO:
		correcto = correcto and DatosFinales.clave_epilogo(npc, "b") in todos
		var lineas: Array[String] = []
		for final: String in DatosFinales.FINALES:
			lineas.append(String(textos.get(DatosFinales.clave_epilogo(npc, final), ["", ""])[1]))
		correcto = correcto and lineas[0] != lineas[1] and lineas[1] != lineas[2] and lineas[0] != lineas[2]
	# Quién está: ECO, PARCHE y LUCI siempre; BIT si se liberó (en el C siempre); escondidos si se mudaron.
	var historia: Dictionary = {"escondidos_hub": ["cartero"]}
	var en_a: Array[StringName] = DatosFinales.presentes(historia, {"bit": "liberar"}, "a")
	var en_b: Array[StringName] = DatosFinales.presentes(historia, {"bit": "absorber"}, "b")
	correcto = correcto and en_a == [&"eco", &"parche", &"luci", &"bit", &"cartero"] and en_b == [&"eco", &"parche", &"luci", &"cartero"]
	correcto = correcto and &"bit" in DatosFinales.presentes({}, {}, "c")
	# B es espejo del A: el mismo Núcleo y el mismo Sótano.
	for id: StringName in [&"nucleo", &"sotano"]:
		for final: String in ["a", "b", "c"]:
			correcto = correcto and GuionesCine.final(final, {}).any(func(p: Dictionary) -> bool: return p.get("t", "") == "escenario" and p.get("id", &"") == id)
	return "" if correcto else "Epílogos por personaje presentes y distintos en A, B y C"


## Segunda partida: líneas del hub según el último final, jefes y BIT con doble lectura, prioridad del diario y gc.
func test_lineas_de_segunda_partida(_arbol: SceneTree) -> String:
	var correcto: bool = true
	var historia: Dictionary = {}
	correcto = correcto and DatosDialogos.visitar_hub(&"eco", historia, {"finales": []}) == "ECO_1"
	historia = {"ultimo_final": "a"}
	var meta: Dictionary = {"finales": ["a"]}
	correcto = correcto and DatosDialogos.visitar_hub(&"eco", historia, meta) == "ECO_FA_1"
	correcto = correcto and DatosDialogos.visitar_hub(&"eco", historia, meta) == "ECO_FA_2"
	correcto = correcto and DatosDialogos.visitar_hub(&"eco", historia, meta) == "ECO_1"
	correcto = correcto and DatosDialogos.visitar_hub(&"luci", historia, meta) == "LUCI_FA_1"
	correcto = correcto and DatosDialogos.visitar_hub(&"luci", historia, meta) == "LUCI_F_PISTA"
	# Tras otro final, sus líneas propias (la pista de LUCI vuelve a salir).
	historia["ultimo_final"] = "b"
	meta["finales"].append("b")
	correcto = correcto and DatosDialogos.visitar_hub(&"eco", historia, meta) == "ECO_FB_1"
	correcto = correcto and DatosDialogos.visitar_hub(&"luci", historia, meta) == "LUCI_FB_1"
	correcto = correcto and DatosDialogos.visitar_hub(&"luci", historia, meta) == "LUCI_F_PISTA"
	# Guardados de antes (sin ultimo_final): manda el último final de la meta.
	correcto = correcto and DatosFinales.ultimo({}, {"finales": ["a", "c"]}) == "c" and DatosFinales.ultimo({}, {}) == ""
	for id: StringName in DatosZonas.JEFES:
		var primera: Array[String] = _claves_de(GuionesCine.jefe(id, "presentacion", 0))
		var segunda: Array[String] = _claves_de(GuionesCine.jefe(id, "presentacion", 1))
		correcto = correcto and primera != segunda
	correcto = correcto and DatosDialogos.pasos_decision(&"bit", 1, {"segunda": true})[1]["texto"] == "DEC1_2_S"
	correcto = correcto and DatosDialogos.pasos_decision(&"bit", 1)[1]["texto"] == "DEC1_2"
	# Tras un final, los fragmentos nuevos salen del diario mientras falte alguno.
	var azar: RandomNumberGenerator = Juego.rng_mundo(3, 7)
	var lore: Dictionary = {}
	for i: int in range(6):
		var id: StringName = DatosLore.siguiente(lore, azar, {"finales": ["b"]})
		correcto = correcto and DatosLore.serie_de(id) == DatosFinales.SERIE_CLAVE
		DatosLore.obtener(lore, id)
	correcto = correcto and DatosLore.serie_de(DatosLore.siguiente(lore, azar, {"finales": ["b"]})) != DatosFinales.SERIE_CLAVE
	# gc: una línea distinta en pocas partidas.
	var lineas_gc: Dictionary = {}
	for partida: int in range(1, 30):
		var clave: String = DatosFinales.linea_gc(partida)
		if clave != "":
			lineas_gc[clave] = true
	correcto = correcto and lineas_gc.size() == DatosFinales.GC_PARTIDAS.size() and DatosFinales.linea_gc(1) == "" and DatosFinales.linea_gc(4) == ""
	return "" if correcto else "Líneas de segunda partida (hub, jefes, BIT, diario y gc)"


## meta.finales admite "c" sin romper guardados viejos; Mirador, Archivo y logro lo leen.
func test_guardado_aditivo(_arbol: SceneTree) -> String:
	var ruta: String = "res://logs/test_final_verdadero.tmp"
	var datos: Dictionary = Guardado.nuevo()
	datos["meta"]["finales"] = ["a", "c"]
	datos["historia"]["ultimo_final"] = "c"
	datos["historia"]["dialogos_final"] = {"eco_c": 1}
	var correcto: bool = Guardado.escribir(datos, ruta) == OK
	var leido: Dictionary = Guardado.leer(ruta)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	correcto = correcto and leido["meta"]["finales"] == ["a", "c"] and leido["historia"]["ultimo_final"] == "c"
	correcto = correcto and int(leido["historia"]["dialogos_final"]["eco_c"]) == 1
	# Un guardado de antes (sin las claves nuevas) sigue funcionando.
	var viejo: Dictionary = Guardado.nuevo()
	viejo["meta"]["finales"] = ["b"]
	viejo["historia"].erase("ultimo_final")
	correcto = correcto and DatosDialogos.visitar_hub(&"parche", viejo["historia"], viejo["meta"]) == "PARCHE_FB"
	correcto = correcto and DatosDialogos.visitar_hub(&"parche", viejo["historia"], viejo["meta"]) == "PARCHE_1"
	correcto = correcto and PantallaPrincipal.texto_mirador({"finales": ["c"]}) == "MIRADOR_C" and PantallaPrincipal.texto_mirador({"finales": ["b"]}) == "MIRADOR_B"
	correcto = correcto and DatosFinales.malla_viva(["c"]) and not DatosFinales.malla_viva(["b"])
	correcto = correcto and DatosLogros.LOGROS.has(&"final_c") and Logros.cumple(&"final_c", {}, {"finales": ["c"]}, {}) and not Logros.cumple(&"final_c", {}, {"finales": ["a", "b"]}, {})
	# El Archivo: página vacía, con pistas tras un final (progreso del diario) y firmada tras el C.
	var vacia: Array[Dictionary] = DatosFinales.lineas_archivo({}, {"finales": []})
	var pistas: Array[Dictionary] = DatosFinales.lineas_archivo(_historia_con_diario(), {"finales": ["a"]})
	var hecha: Array[Dictionary] = DatosFinales.lineas_archivo({}, {"finales": ["c"]})
	correcto = correcto and vacia[1]["texto"] == "ARCHIVO_OCULTO_VACIA" and hecha[1]["texto"] == "ARCHIVO_OCULTO_HECHO"
	correcto = correcto and pistas.any(func(l: Dictionary) -> bool: return l["texto"] == "ARCHIVO_OCULTO_DIARIO" and l["args"] == ["x", 6, 6])
	correcto = correcto and PanelesHub.lineas_archivo("lore", {}).any(func(l: Dictionary) -> bool: return l.get("texto", "") == DatosFinales.ARCHIVO_TITULO)
	return "" if correcto else "El final C debe guardarse de forma aditiva y leerse en Mirador, Archivo y logros"


## Todas las claves nuevas existen en es y en; las líneas de diálogo caben en su caja (longitud como las de siempre).
func test_claves_i18n_y_longitudes(_arbol: SceneTree) -> String:
	var textos: Dictionary = _textos()
	var claves: Array[String] = DatosFinales.claves()
	claves.append_array(GuionesCine.claves())
	claves.append_array(DatosDialogos.claves())
	var faltan: Array[String] = []
	var largas: Array[String] = []
	# Tope: la línea más larga que ya existía (ECO_1), en cualquiera de los dos idiomas.
	var tope: int = maxi(textos["ECO_1"][1].length(), textos["ECO_1"][2].length())
	for clave: String in claves:
		if not textos.has(clave) or textos[clave][1].strip_edges().is_empty() or textos[clave][2].strip_edges().is_empty():
			faltan.append(clave)
		elif textos[clave][1].length() > tope or textos[clave][2].length() > tope:
			largas.append(clave)
	if not faltan.is_empty():
		return "Faltan textos en es/en: %s" % str(faltan)
	# Los fragmentos siguen siendo 24 (4 series de 6) y no cambia ningún id.
	if DatosLore.todos().size() != 24 or DatosLore.SERIES[&"diario"][2] != &"diario_3":
		return "Los fragmentos deben seguir siendo 24 con sus ids"
	return "" if largas.is_empty() else "Textos demasiado largos para su caja: %s" % str(largas)


## Las cinemáticas nuevas corren su línea de tiempo entera en headless sin errores, con decorados, cartel y susurro;
## se saltan manteniendo E; con el bot se saltan solas; sin «glitch y destellos» no hay fogonazo ni fantasmas.
func test_cinematicas_linea_de_tiempo_y_salto(arbol: SceneTree) -> String:
	var registro: DirectorBot.Registro = DirectorBot.Registro.new()
	OS.add_logger(registro)
	var escala: float = Engine.time_scale
	Engine.time_scale = 8.0
	var todos: Dictionary = {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": true, "cartero": true, "copias": 5}
	var guiones: Dictionary = {"final_c": GuionesCine.final("c", {}, todos), "poscreditos": GuionesCine.poscreditos(todos),
		"creditos_b": GuionesCine.creditos(false, false, "b"), "final_b": GuionesCine.final("b", {"bit": "liberar"}, todos)}
	var fallo: String = ""
	for nombre: String in guiones:
		var cine: Cinematica = Cinematica.new()
		cine.pasos.assign(guiones[nombre])
		arbol.root.add_child(cine)
		var saltadas: Array[bool] = []
		var vio_rotulo: Array[bool] = [false]
		var vio_decorado: Array[bool] = [false]
		cine.terminada.connect(func(saltada: bool) -> void: saltadas.append(saltada))
		for i: int in range(30000):
			await arbol.process_frame
			vio_rotulo[0] = vio_rotulo[0] or cine.rotulo_visible()
			vio_decorado[0] = vio_decorado[0] or cine.escenario_de(&"gc") != null or cine.escenario_de(&"nucleo") != null
			if cine.acabada:
				break
		var completa: bool = saltadas == [false] and cine.indice >= cine.pasos.size() and vio_decorado[0]
		if nombre != "creditos_b":
			completa = completa and vio_rotulo[0]
		if nombre == "poscreditos":
			completa = completa and cine.texto_de({"texto": "POS_5", "args": [5]}).contains("5")
		cine.free()
		if not completa:
			fallo = "La cinemática %s no corrió entera (rótulo %s, decorado %s)" % [nombre, vio_rotulo[0], vio_decorado[0]]
			break
	Engine.time_scale = escala
	if fallo == "":
		var cine: Cinematica = Cinematica.new()
		cine.pasos = GuionesCine.final("c", {})
		arbol.root.add_child(cine)
		var saltadas: Array[bool] = []
		cine.terminada.connect(func(saltada: bool) -> void: saltadas.append(saltada))
		await _esperar(arbol, 10)
		Input.action_press("interactuar")
		for i: int in range(240):
			await arbol.process_frame
			if cine.acabada:
				break
		Input.action_release("interactuar")
		var correcto: bool = saltadas == [true] and cine.indice < cine.pasos.size() - 1
		cine.free()
		var bot: Cinematica = Cinematica.new()
		bot.pasos = GuionesCine.poscreditos()
		bot.bot = true
		arbol.root.add_child(bot)
		var del_bot: Array[bool] = []
		bot.terminada.connect(func(saltada: bool) -> void: del_bot.append(saltada))
		await _esperar(arbol)
		correcto = correcto and del_bot == [true]
		bot.free()
		var destellos: Variant = Ajustes.valores.get("destellos", true)
		Ajustes.valores["destellos"] = false
		var sin: Cinematica = Cinematica.new()
		arbol.root.add_child(sin)
		sin._fogonazo(Color.WHITE, 0.4)
		sin._mostrar_rotulo({"texto": "FINAL_C_TITULO", "sub": "FINAL_C_SUB"}, 2.0)
		sin._avanzar_rotulo(0.1)
		correcto = correcto and sin._destello == null and sin._rotulo_fantasmas.all(func(f: Label) -> bool: return f.modulate.a == 0.0)
		sin.free()
		Ajustes.valores["destellos"] = destellos
		if not correcto:
			fallo = "Las cinemáticas nuevas deben saltarse con E, solas con el bot y sin fogonazos si se piden"
	OS.remove_logger(registro)
	if fallo != "":
		return fallo
	return "" if registro.errores().is_empty() else "Errores en las cinemáticas nuevas: %s" % str(registro.errores())


## Bot `--decisiones=verdadero`: prepara las condiciones que no son de la partida y elige liberar, copiar y restaurar.
func test_politica_verdadero_del_bot(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta.duplicate(true)
	Juego.meta["finales"] = []
	var historia: Dictionary = {}
	var flujo: Partida = _flujo(arbol, historia)
	flujo.politica = &"verdadero"
	var correcto: bool = flujo.opcion_automatica(&"bit") == &"liberar" and flujo.opcion_automatica(&"boveda") == &"copiar"
	correcto = correcto and flujo.decidir(&"bit", flujo.opcion_automatica(&"bit")) and flujo.decidir(&"boveda", flujo.opcion_automatica(&"boveda"))
	# Sin preparar: el trono cae en abrir (la Malla).
	correcto = correcto and flujo.opcion_automatica(&"trono") == &"abrir"
	DatosFinales.preparar_verdadero(Juego.meta, historia)
	correcto = correcto and Juego.meta["finales"] == ["a"] and DatosFinales.fragmentos_clave(historia) == 6
	correcto = correcto and flujo.opcion_automatica(&"trono") == DatosFinales.RESTAURAR
	var resumenes: Array[Dictionary] = []
	flujo.terminada.connect(func(_victoria: bool, resumen: Dictionary) -> void: resumenes.append(resumen))
	correcto = correcto and flujo.decidir(&"trono", flujo.opcion_automatica(&"trono"))
	await arbol.process_frame
	correcto = correcto and resumenes.size() == 1 and resumenes[0]["final"] == "c" and Juego.meta["finales"] == ["a", "c"]
	correcto = correcto and DatosFinales.final_de(resumenes[0]["decisiones"], int(resumenes[0]["empatia"])) == "c"
	flujo.free()
	# Preparar no duplica un final ya visto.
	var meta_b: Dictionary = {"finales": ["b"]}
	DatosFinales.preparar_verdadero(meta_b, {})
	correcto = correcto and meta_b["finales"] == ["b"]
	Juego.meta = meta_previa
	return "" if correcto else "La política verdadero del bot debe llegar al final C"


## La HUD (con la del Arcade y el rótulo MODO PRUEBA, que cuelgan de ella) queda oculta en toda la cadena final → créditos
## (→ poscréditos) en la partida real, y vuelve como estaba al acabar o saltar la última.
func test_hud_oculta_durante_final_y_creditos(arbol: SceneTree) -> String:
	var meta: Dictionary = Juego.meta.duplicate(true)
	var historia: Dictionary = Guardado.historia.duplicate(true)
	var main: PantallaPrincipal = load("res://src/main.tscn").instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	Juego.meta["finales"] = ["a"]
	main._nuevo_flujo()
	main.flujo.historia = _historia_con_diario()
	var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 981)
	datos.merge({"zona": 3, "sala": Sector.PASOS.size() - 1}, true)
	main.flujo.continuar(datos)
	await _esperar(arbol)
	var hud: Hud = main._hud
	var correcto: bool = is_instance_valid(hud) and hud.visible
	for paso: Array in [[&"bit", &"liberar"], [&"boveda", &"copiar"], [&"trono", DatosFinales.RESTAURAR]]:
		main._decision(paso[0])
		main._dialogo.saltar()
		correcto = correcto and main._dialogo.elegir(paso[1])
		await _esperar(arbol)
		if paso[0] != &"trono":
			main._dialogo.saltar()
			await _esperar(arbol)
	var cines: int = 0
	for vez: int in range(4):
		if not is_instance_valid(main._cine) or main._cine.is_queued_for_deletion():
			break
		cines += 1
		correcto = correcto and Cinematica.hud_tapada() and is_instance_valid(hud) and not hud.visible
		main._cine.saltar()
		await _esperar(arbol)
	correcto = correcto and cines == 3 and not Cinematica.hud_tapada() and (not is_instance_valid(hud) or hud.visible)
	main.free()
	arbol.paused = false
	Guardado.historia = historia
	Juego.meta = meta
	return "" if correcto else "La HUD debe ocultarse en final, créditos y poscréditos y volver al acabar"


## A 1280×720 y con el texto al 150 %, cada bloque de terminal de las cinemáticas cabe en su caja (autoajuste sin salirse).
func test_terminal_cabe_a_150_por_ciento(arbol: SceneTree) -> String:
	var escala: float = Tema.escala_texto
	var contraste: bool = Tema.contraste_alto
	Tema.fijar_texto(1.5, contraste)
	var cine: Cinematica = Cinematica.new()
	arbol.root.add_child(cine)
	await _esperar(arbol)
	var todos: Dictionary = {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": true, "cartero": true, "copias": 21}
	var guiones: Array[Array] = [GuionesCine.intro(), GuionesCine.final("a", {"bit": "liberar"}, todos), GuionesCine.final("a", {"boveda": "quemar"}, todos),
		GuionesCine.final("b", {"boveda": "copiar"}, todos), GuionesCine.final("b", {"boveda": "quemar"}, todos), GuionesCine.final("c", {}, todos),
		GuionesCine.creditos(true, true, "a"), GuionesCine.creditos(true, true, "c"), GuionesCine.poscreditos(todos)]
	var fallos: Array[String] = []
	var tam: int = cine._terminal.get_theme_font_size(&"font_size")
	for idioma: String in ["es", "en"]:
		var previo: String = TranslationServer.get_locale()
		TranslationServer.set_locale(idioma)
		for guion: Array in guiones:
			var bloque: String = ""
			for paso: Dictionary in guion:
				if paso["t"] == "limpiar_terminal":
					bloque = ""
				elif paso["t"] == "terminal":
					bloque += ("\n" if bloque != "" else "") + cine.texto_de(paso)
					if not cine.cabe_en_terminal(bloque, 1280.0):
						fallos.append("%s: %s" % [idioma, paso["texto"]])
		TranslationServer.set_locale(previo)
	var bajo_barra: bool = cine._terminal.offset_top >= DatosDialogos.CINE_BANDA
	cine.free()
	Tema.fijar_texto(escala, contraste)
	if tam < 33:
		return "La terminal no escala con el tamaño de texto (%d px)" % tam
	if not bajo_barra:
		return "La terminal empieza bajo la barra de cine"
	return "" if fallos.is_empty() else "Bloques de terminal que no caben a 150 %%: %s" % str(fallos)
