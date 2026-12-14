extends RefCounted

const CARPETA: String = "user://prueba_menu_jugar_continuar"
const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const ROTA: String = '{"version":3, "partida":'


func _inicio() -> Dictionary:
	var previo: Dictionary = {"estado": EscenarioGuardado.copiar_estado(), "carpeta": Guardado.carpeta_ranuras,
		"ruta_global": Guardado.ruta_global, "activa": Guardado.ranura_activa, "global": Guardado._global,
		"futura": Guardado.version_futura, "fallo": Guardado.ultimo_fallo, "aviso": Guardado.aviso_inicio,
		"partida": Juego.partida}
	_limpiar()
	DirAccess.make_dir_recursive_absolute(CARPETA)
	Guardado.carpeta_ranuras = CARPETA
	Guardado.ruta_global = CARPETA.path_join("global.json")
	Guardado.cargar_global()
	Guardado.aviso_inicio = ""
	EscenarioGuardado.estado_limpio()
	return previo


func _fin(arbol: SceneTree, pantalla: PantallaPrincipal, previo: Dictionary) -> void:
	pantalla.free()
	arbol.paused = false
	_limpiar()
	Guardado.carpeta_ranuras = previo["carpeta"]
	Guardado.ruta_global = previo["ruta_global"]
	Guardado.ranura_activa = previo["activa"]
	Guardado._global = previo["global"]
	Guardado.version_futura = previo["futura"]
	Guardado.ultimo_fallo = previo["fallo"]
	Guardado.aviso_inicio = previo["aviso"]
	EscenarioGuardado.restaurar_estado(previo["estado"])
	Juego.partida = previo["partida"]


func _limpiar() -> void:
	if not DirAccess.dir_exists_absolute(CARPETA):
		return
	for archivo: String in DirAccess.get_files_at(CARPETA):
		DirAccess.remove_absolute(CARPETA.path_join(archivo))
	DirAccess.remove_absolute(CARPETA)


func _pantalla(arbol: SceneTree, persistir: bool = true) -> PantallaPrincipal:
	var pantalla: PantallaPrincipal = PRINCIPAL.instantiate()
	pantalla.persistir = persistir
	arbol.root.add_child(pantalla)
	return pantalla


func _boton(pantalla: PantallaPrincipal, clave: String) -> Button:
	for nodo: Node in pantalla._caja.find_children("*", "Button", true, false):
		if (nodo as Button).text == pantalla.tr(clave):
			return nodo as Button
	return null


func _datos(semilla: int, marca: int) -> Dictionary:
	var datos: Dictionary = Guardado.nuevo()
	datos["historia"]["intro_vista"] = true
	datos["partida"] = Juego.datos_iniciales(&"rootkit", semilla)
	datos["partida"]["vida"] = 50.0
	datos["partida"]["mapa_version"] = DatosMapa.VERSION
	if marca > 0:
		datos["guardada_en"] = marca
	return datos


func _texto(ruta: String, contenido: String) -> void:
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(contenido)
	archivo.close()


func test_sin_historia_y_sin_persistencia(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var fallos: PackedStringArray = []
	if _boton(pantalla, "MENU_CONTINUAR") != null:
		fallos.append("apareció Continuar sin guardados")
	var datos: Dictionary = _datos(81, 100)
	datos["partida"]["modo_prueba"] = true
	Guardado.escribir(datos, Guardado.ruta_ranura(DatosRanuras.PRUEBA))
	pantalla._menu()
	if _boton(pantalla, "MENU_CONTINUAR") != null:
		fallos.append("el menú ofrece Continuar con solo PRUEBA")
	Guardado.escribir(_datos(83, 200), Guardado.ruta_ranura(2))
	pantalla.free()
	Guardado.historia["intro_vista"] = true
	pantalla = _pantalla(arbol, false)
	if _boton(pantalla, "MENU_CONTINUAR") != null:
		fallos.append("apareció Continuar con persistir=false")
	_boton(pantalla, "MENU_JUGAR").pressed.emit()
	if not is_instance_valid(pantalla.flujo) or not pantalla.flujo.hub or not PanelRanuras.tarjetas(pantalla).is_empty():
		fallos.append("Jugar sin persistencia no entró directamente al Sótano")
	if FileAccess.file_exists(Guardado.ruta_global) or FileAccess.file_exists(Guardado.ruta_ranura(1)):
		fallos.append("Jugar sin persistencia escribió la campaña")
	_fin(arbol, pantalla, previo)
	return "; ".join(fallos)


func test_continuar_un_guardado_sin_pedir_ranura(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	Guardado.escribir(_datos(112, 100), Guardado.ruta_ranura(2))
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var boton: Button = _boton(pantalla, "MENU_CONTINUAR")
	if boton != null:
		boton.pressed.emit()
	var correcto: bool = is_instance_valid(pantalla.flujo) and not pantalla.flujo.hub and Guardado.ranura_activa == 2
	_fin(arbol, pantalla, previo)
	return "" if correcto else "Continuar no cargó directamente la única partida válida"


func test_no_queda_partida_valida_al_pulsar(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var ruta: String = Guardado.ruta_ranura(2)
	Guardado.escribir(_datos(111, 100), ruta)
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	_texto(ruta, ROTA)
	_boton(pantalla, "MENU_CONTINUAR").pressed.emit()
	var aviso: bool = false
	for nodo: Node in pantalla._caja.find_children("*", "Label", true, false):
		if (nodo as Label).text == pantalla.tr("MENU_CONTINUAR_SIN_PARTIDA"):
			aviso = true
	var correcto: bool = not is_instance_valid(pantalla.flujo) and aviso and PanelRanuras.tarjetas(pantalla).size() == DatosRanuras.CAMPANA
	_fin(arbol, pantalla, previo)
	return "" if correcto else "si el único guardado se corrompe, faltan las ranuras con un aviso de Continuar"


func test_marca_de_historia_se_guarda_y_meta_la_conserva(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var datos: Dictionary = _datos(55, 0)
	var inicio: int = int(Time.get_unix_time_from_system())
	Guardado.guardar_partida(datos["partida"])
	var marca: int = int(Guardado.leer().get("guardada_en", 0))
	var vigente: bool = marca >= inicio and marca <= int(Time.get_unix_time_from_system())
	datos["guardada_en"] = 100
	Guardado.escribir(datos)
	Guardado.guardar_meta()
	var conservada: bool = Guardado.leer().get("guardada_en") == 100
	_fin(arbol, pantalla, previo)
	return "" if vigente and conservada else "el guardado de historia no deja una marca Unix propia que sobreviva al guardado de meta"


func test_orden_por_fecha_y_siguiente_si_se_corrompe(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	Guardado.escribir(_datos(101, 100), Guardado.ruta_ranura(1))
	Guardado.escribir(_datos(102, 200), Guardado.ruta_ranura(2))
	Guardado.escribir(_datos(103, 300), Guardado.ruta_ranura(3))
	Guardado.escribir(_datos(104, 150), Guardado.ruta_ranura(4))
	Guardado.activar_ranura(4)
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var fallos: PackedStringArray = []
	_boton(pantalla, "MENU_CONTINUAR").pressed.emit()
	if not is_instance_valid(pantalla.flujo) or Guardado.ranura_activa != 3 or Juego.partida.get("semilla") != 103:
		fallos.append("Continuar no eligió la ranura 3, la más reciente")
	pantalla._menu()
	_texto(Guardado.ruta_ranura(3), ROTA)
	_boton(pantalla, "MENU_CONTINUAR").pressed.emit()
	if not is_instance_valid(pantalla.flujo) or Guardado.ranura_activa != 2 or Juego.partida.get("semilla") != 102:
		fallos.append("al corromperse la más reciente, no continuó la segunda")
	if FileAccess.get_file_as_string(Guardado.ruta_ranura(3)) != ROTA or not FileAccess.file_exists(Guardado.ruta_ranura(3) + ".bak"):
		fallos.append("no conservó el archivo corrupto y su copia")
	_fin(arbol, pantalla, previo)
	return "; ".join(fallos)


func test_invalidas_visible_y_sin_continuar(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var futura: Dictionary = _datos(121, 100)
	futura["version"] = Guardado.VERSION + 1
	var tipos: Dictionary = _datos(122, 200)
	tipos["partida"]["vida"] = []
	var clase: Dictionary = _datos(123, 300)
	clase["partida"]["clase"] = "desconocida"
	var zona: Dictionary = _datos(124, 400)
	zona["partida"]["zona"] = DatosZonas.ESCALA.size() + 1
	var anidada: Dictionary = _datos(125, 500)
	anidada["partida"]["visitados"] = [{}]
	var casos: PackedStringArray = [ROTA, JSON.stringify(futura), JSON.stringify(tipos), JSON.stringify(clase), JSON.stringify(zona), JSON.stringify(anidada)]
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var fallos: PackedStringArray = []
	var ruta: String = Guardado.ruta_ranura(2)
	for contenido: String in casos:
		_texto(ruta, contenido)
		pantalla._menu()
		if _boton(pantalla, "MENU_CONTINUAR") != null:
			fallos.append("un archivo inválido habilitó Continuar")
		_boton(pantalla, "MENU_JUGAR").pressed.emit()
		var tarjeta: PanelRanuras.TarjetaRanura = PanelRanuras.tarjetas(pantalla)[1]
		var clave: String = "RANURA_FUTURA" if contenido == casos[1] else "RANURA_ILEGIBLE"
		if bool(tarjeta.resumen["vacia"]) or tarjeta.renglones["personaje"] != pantalla.tr(clave):
			fallos.append("un archivo inválido no se identifica en su tarjeta (caso %d)" % casos.find(contenido))
		if FileAccess.get_file_as_string(ruta) != contenido:
			fallos.append("mostrar la ranura cambió el archivo inválido")
		tarjeta.pressed.emit()
		if _boton(pantalla, "RANURA_CONTINUAR") != null or _boton(pantalla, "RANURA_NUEVA") != null:
			fallos.append("las acciones de una ranura ilegible permiten usarla")
	_fin(arbol, pantalla, previo)
	return "; ".join(fallos)


func test_confirmacion_de_arcade_y_doble_pulsacion(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var datos: Dictionary = _datos(141, 100)
	datos["partida_arcade"] = datos["partida"]
	datos["partida_arcade"]["modo"] = "sprint"
	datos["partida"] = null
	var ruta: String = Guardado.ruta_ranura(1)
	Guardado.escribir(datos, ruta)
	var antes: String = FileAccess.get_file_as_string(ruta)
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var fallos: PackedStringArray = []
	if _boton(pantalla, "MENU_CONTINUAR") != null:
		fallos.append("el menú ofrece Continuar con solo Arcade")
	_boton(pantalla, "MENU_JUGAR").pressed.emit()
	PanelRanuras.tarjetas(pantalla)[0].pressed.emit()
	var nueva: Button = _boton(pantalla, "RANURA_NUEVA")
	if nueva == null:
		fallos.append("la ranura con Arcade permite entrar sin confirmar una nueva partida")
	else:
		nueva.pressed.emit()
		var volver: Button = _boton(pantalla, "VOLVER")
		if volver == null or pantalla.get_viewport().gui_get_focus_owner() != volver:
			fallos.append("el foco inicial de confirmación no está en Volver")
		pantalla._atras_panel.call()
		if FileAccess.get_file_as_string(ruta) != antes or is_instance_valid(pantalla.flujo):
			fallos.append("Atrás en Nueva modificó el archivo o empezó una partida")
		_boton(pantalla, "RANURA_NUEVA").pressed.emit()
		_boton(pantalla, "RANURA_NUEVA_SI").pressed.emit()
		if not is_instance_valid(pantalla.flujo) or not pantalla.flujo.hub:
			fallos.append("confirmar la nueva historia no llevó al Sótano")
		else:
			pantalla._empezar_seleccion(&"rootkit", &"", &"")
			var leido: Dictionary = Guardado.leer()
			if not leido["partida"] is Dictionary or not leido["partida_arcade"] is Dictionary or leido["partida_arcade"]["semilla"] != 141:
				fallos.append("empezar una historia no conservó el Arcade de la ranura")
	pantalla._menu()
	_boton(pantalla, "MENU_JUGAR").pressed.emit()
	var vacia: PanelRanuras.TarjetaRanura = PanelRanuras.tarjetas(pantalla)[1]
	var activaciones: Array[int] = []
	var al_activar: Callable = func(ranura: int) -> void: activaciones.append(ranura)
	Guardado.ranura_cambiada.connect(al_activar)
	vacia.pressed.emit()
	vacia.pressed.emit()
	Guardado.ranura_cambiada.disconnect(al_activar)
	if activaciones != [2]:
		fallos.append("dos pulsaciones de la ranura vacía activaron %s" % str(activaciones))
	_fin(arbol, pantalla, previo)
	return "; ".join(fallos)


func test_fecha_heredada_y_empate_con_activa(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var ruta: String = Guardado.ruta_ranura(3)
	Guardado.escribir(_datos(160, 0), ruta)
	var modificada: int = FileAccess.get_modified_time(ruta)
	Guardado.escribir(_datos(161, modificada - 1), Guardado.ruta_ranura(2))
	Guardado.activar_ranura(2)
	var por_fecha: bool = modificada > 1 and Guardado.ranuras_para_continuar() == [3, 2]
	Guardado.escribir(_datos(161, modificada), Guardado.ruta_ranura(2))
	var empate: bool = Guardado.ranuras_para_continuar() == [2, 3]
	Guardado.activar_ranura(3)
	Guardado.guardar_meta()
	var conservada: bool = Guardado.leer().get("guardada_en") == modificada
	_fin(arbol, _pantalla(arbol), previo)
	return "" if por_fecha and empate and conservada else "faltó la fecha del archivo antiguo o el desempate con la activa"


func test_guardado_temporal_se_puede_continuar(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var ruta: String = Guardado.ruta_ranura(3)
	Guardado.escribir(_datos(170, 100), ruta + ".tmp")
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var boton: Button = _boton(pantalla, "MENU_CONTINUAR")
	var pendiente: bool = not FileAccess.file_exists(ruta)
	if boton != null:
		boton.pressed.emit()
	var correcto: bool = pendiente and FileAccess.file_exists(ruta) and is_instance_valid(pantalla.flujo) and Guardado.ranura_activa == 3
	_fin(arbol, pantalla, previo)
	return "" if correcto else "el menú no continuó el único punto de control temporal recuperable"


func test_nueva_historia_y_borrado_se_confirman_una_vez(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var ruta: String = Guardado.ruta_ranura(1)
	Guardado.escribir(_datos(153, 100), ruta)
	var antes: String = FileAccess.get_file_as_string(ruta)
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var fallos: PackedStringArray = []
	_boton(pantalla, "MENU_JUGAR").pressed.emit()
	PanelRanuras.tarjetas(pantalla)[0].pressed.emit()
	_boton(pantalla, "RANURA_NUEVA").pressed.emit()
	var volver: Button = _boton(pantalla, "VOLVER")
	if pantalla.get_viewport().gui_get_focus_owner() != volver or FileAccess.get_file_as_string(ruta) != antes:
		fallos.append("Nueva sobre una historia modificó el archivo o enfocó el botón equivocado")
	var atras: InputEventAction = InputEventAction.new()
	atras.action = &"ui_cancel"
	atras.pressed = true
	pantalla._unhandled_input(atras)
	if FileAccess.get_file_as_string(ruta) != antes or is_instance_valid(pantalla.flujo):
		fallos.append("Atrás reemplazó una historia en curso")
	_boton(pantalla, "RANURA_BORRAR").pressed.emit()
	var borrar: Button = _boton(pantalla, "BORRAR_SI")
	borrar.pressed.emit()
	var panel: Control = pantalla._panel
	borrar.pressed.emit()
	if pantalla._panel != panel or FileAccess.file_exists(ruta) or FileAccess.get_file_as_string(ruta + ".bak") != antes:
		fallos.append("dos pulsaciones ejecutaron el borrado dos veces o se perdió su copia")
	_fin(arbol, pantalla, previo)
	return "; ".join(fallos)


func test_menu_al_salir_abandonar_y_terminar(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	Guardado.escribir(_datos(181, 100), Guardado.ruta_ranura(1))
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var fallos: PackedStringArray = []
	_boton(pantalla, "MENU_CONTINUAR").pressed.emit()
	pantalla._menu()
	var continuar: Button = _boton(pantalla, "MENU_CONTINUAR")
	if continuar == null:
		fallos.append("Salir al menú perdió el punto de control")
	else:
		continuar.pressed.emit()
		PanelPausa.confirmar_abandono(pantalla)
		_boton(pantalla, "ABANDONAR_SI").pressed.emit()
		pantalla._menu()
		if _boton(pantalla, "MENU_CONTINUAR") != null:
			fallos.append("el menú ofrece Continuar tras abandonar la única historia")
	Guardado.escribir(_datos(182, 200), Guardado.ruta_ranura(1))
	Guardado.escribir(_datos(183, 300), Guardado.ruta_ranura(2))
	pantalla._menu()
	_boton(pantalla, "MENU_CONTINUAR").pressed.emit()
	pantalla.flujo._finalizar(false)
	pantalla._menu()
	if _boton(pantalla, "MENU_CONTINUAR") == null or Guardado.ranuras_para_continuar() != [1]:
		fallos.append("al terminar no quedó exactamente la otra campaña disponible")
	_fin(arbol, pantalla, previo)
	return "; ".join(fallos)


func test_ranura_activa_ilegible_sigue_con_guardado_nuevo(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var ruta: String = Guardado.ruta_ranura(1)
	_texto(ruta, ROTA)
	Guardado.ranura_activa = 1
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var fallos: PackedStringArray = []
	# «Seguir con un guardado nuevo» (aviso del arranque): el progreso se escribe y el archivo dañado queda en .bak.
	Juego.meta["datos"] = 9
	if Guardado.guardar_meta() != OK:
		fallos.append("guardar_meta no escribe sobre la ranura activa ilegible")
	if FileAccess.get_file_as_string(ruta + ".bak") != ROTA:
		fallos.append("no quedó la copia .bak con el contenido dañado")
	if int(Guardado.datos_ranura(1).get("meta", {}).get("datos", -1)) != 9:
		fallos.append("la ranura no quedó con el progreso nuevo")
	# Una ranura de una versión más nueva no se toca nunca.
	var futura: Dictionary = _datos(191, 100)
	futura["version"] = Guardado.VERSION + 1
	var texto_futuro: String = JSON.stringify(futura)
	_texto(Guardado.ruta_ranura(2), texto_futuro)
	Guardado.ranura_activa = 2
	if Guardado.guardar_meta() == OK or FileAccess.get_file_as_string(Guardado.ruta_ranura(2)) != texto_futuro:
		fallos.append("guardar_meta pisó una ranura de una versión más nueva")
	_fin(arbol, pantalla, previo)
	return "; ".join(fallos)


func test_arcade_ilegible_no_invalida_la_historia(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var datos: Dictionary = _datos(195, 100)
	var ruta: String = Guardado.ruta_ranura(2)
	Guardado.escribir(datos, ruta)
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	json["partida_arcade"] = {"clase": "desconocida", "semilla": "1"}
	_texto(ruta, JSON.stringify(json))
	var pantalla: PantallaPrincipal = _pantalla(arbol)
	var fallos: PackedStringArray = []
	var resumen: Dictionary = Guardado.resumen_ranura(2)
	if not String(resumen["ilegible"]).is_empty() or not bool(resumen["en_curso"]) or bool(resumen["arcade_en_curso"]):
		fallos.append("un Arcade ilegible marcó la ranura entera como ilegible o se mostró como en curso")
	var boton: Button = _boton(pantalla, "MENU_CONTINUAR")
	if boton == null:
		fallos.append("un Arcade ilegible quitó Continuar de la historia")
	else:
		boton.pressed.emit()
		if not is_instance_valid(pantalla.flujo) or Guardado.ranura_activa != 2 or Juego.partida.get("semilla") != 195:
			fallos.append("Continuar no cargó la historia junto a un Arcade ilegible")
	_fin(arbol, pantalla, previo)
	return "; ".join(fallos)
