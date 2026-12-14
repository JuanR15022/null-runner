extends RefCounted

## V2.2 (errores sin cierre brusco): guardado ilegible → aviso claro con opciones (nunca pantalla negra) y el original en
## .bak; fallo al escribir → aviso, la partida sigue en memoria y se reintenta; mando desconectado en partida → pausa
## con aviso; ventana sin foco → pausa (ajuste); una cinemática que da errores se salta.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const RUTA: String = "user://test_errores.json"


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _vigia(main: PantallaPrincipal) -> Vigia:
	return main.get_node(^"Vigia") as Vigia


func _limpiar() -> void:
	for sufijo: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(RUTA + sufijo):
			DirAccess.remove_absolute(RUTA + sufijo)


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _textos(raiz: Node) -> String:
	var lista: PackedStringArray = []
	for nodo: Node in raiz.find_children("*", "Label", true, false):
		lista.append((nodo as Label).text)
	for nodo: Node in raiz.find_children("*", "Button", true, false):
		lista.append((nodo as Button).text)
	return "\n".join(lista)


func test_guardado_corrupto_avisa_con_opciones(arbol: SceneTree) -> String:
	_limpiar()
	var fallos: PackedStringArray = []
	var archivo: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
	archivo.store_string("{\"version\": 3, \"meta\": {roto")
	archivo.close()
	var datos: Dictionary = Guardado.leer(RUTA)
	if Guardado.ultimo_fallo != "corrupto" or datos["partida"] != null:
		fallos.append("no se marca el fallo")
	if FileAccess.get_file_as_string(RUTA + ".bak") != "{\"version\": 3, \"meta\": {roto":
		fallos.append("el original no queda en .bak")
	Guardado.leer(RUTA + ".no_existe")
	if not Guardado.ultimo_fallo.is_empty():
		fallos.append("sin archivo no es un fallo")
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var vigia: Vigia = _vigia(main)
	if vigia == null:
		_limpiar()
		main.free()
		return "la pantalla principal no tiene Vigia"
	vigia.mostrar_aviso_guardado()
	await _esperar(arbol)
	var texto: String = _textos(main._caja)
	if not texto.contains(main.tr("ERROR_GUARDADO_LEER")) or not texto.contains(main.tr("ERROR_GUARDADO_SEGUIR")) or not texto.contains(main.tr("OPCIONES_CARPETA")):
		fallos.append("el aviso no explica ni da opciones")
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	if foco == null or not main._panel.is_ancestor_of(foco):
		fallos.append("aviso sin foco (mando)")
	# Seguir lleva al menú de siempre (y no se repite el aviso).
	main._atras_panel.call()
	await _esperar(arbol)
	vigia.mostrar_aviso_guardado()
	if not _textos(main._caja).contains(main.tr("MENU_JUGAR")):
		fallos.append("no vuelve al menú")
	main.free()
	_limpiar()
	return "; ".join(fallos)


func test_fallo_al_escribir_avisa_y_reintenta(arbol: SceneTree) -> String:
	_limpiar()
	var fallos: PackedStringArray = []
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var vigia: Vigia = _vigia(main)
	var avisos: Array[String] = []
	var anotar: Callable = func(ruta: String, _error: Error) -> void: avisos.append(ruta)
	Guardado.fallo_escritura.connect(anotar)
	var original: Callable = Guardado.renombrar
	Guardado.renombrar = func(_desde: String, _hasta: String) -> Error: return ERR_FILE_CANT_WRITE
	var datos: Dictionary = Guardado.nuevo()
	datos["meta"]["datos"] = 42
	var resultado: Error = Guardado.escribir(datos, RUTA)
	if resultado == OK or avisos != [RUTA] or not Guardado.pendientes.has(RUTA):
		fallos.append("el fallo no se avisa ni queda pendiente (%s)" % error_string(resultado))
	if not is_instance_valid(vigia._aviso) or not vigia._aviso.text.contains(error_string(ERR_FILE_CANT_WRITE)):
		fallos.append("sin aviso en pantalla")
	# Se arregla el disco: el reintento escribe lo pendiente y lo quita.
	Guardado.renombrar = original
	if Guardado.reintentar_pendientes() != 0 or int(Guardado.leer(RUTA)["meta"]["datos"]) != 42:
		fallos.append("el reintento no guardó")
	Guardado.fallo_escritura.disconnect(anotar)
	Guardado.pendientes.clear()
	main.free()
	_limpiar()
	return "; ".join(fallos)


func test_mando_desconectado_y_foco_pausan(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var previo: Dictionary = {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "mando": ControlHumano.mando_activo,
		"disp": ControlHumano.dispositivo_mando, "tipo": ControlHumano.tipo_mando}
	Ajustes.persistir = false
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 11, false)
	await _esperar(arbol, 3)
	var vigia: Vigia = _vigia(main)
	# Mando activo que se desconecta: pausa con el aviso.
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_PLAYSTATION)
	vigia._mando_conectado(0, false)
	await _esperar(arbol)
	if not arbol.paused or not main._pausa_manual or not _textos(main._caja).contains(main.tr("MANDO_DESCONECTADO")):
		fallos.append("mando desconectado no pausa con aviso")
	main._reanudar()
	await _esperar(arbol)
	# Otro mando (no el que se usa) no pausa.
	vigia._mando_conectado(3, false)
	if arbol.paused:
		fallos.append("pausó por otro mando")
	# Foco: solo con la vigía activa (juego normal con ventana) y el ajuste encendido.
	vigia.activa = true
	Ajustes.valores["pausa_foco"] = false
	vigia._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if arbol.paused:
		fallos.append("pausó con el ajuste apagado")
	Ajustes.valores["pausa_foco"] = true
	vigia._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not arbol.paused or not main._pausa_manual:
		fallos.append("no pausa al perder el foco")
	main._reanudar()
	vigia.activa = false
	vigia._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if arbol.paused:
		fallos.append("pausó sin ventana (bot, perf, headless)")
	main.free()
	arbol.paused = false
	Ajustes.valores.clear()
	Ajustes.valores.merge(previo["valores"])
	Ajustes.persistir = previo["persistir"]
	ControlHumano.fijar_dispositivo(bool(previo["mando"]), int(previo["disp"]), StringName(previo["tipo"]))
	return "; ".join(fallos)


func test_cinematica_con_errores_se_salta(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	var vigia: Vigia = _vigia(main)
	var siguio: Array[bool] = []
	var pasos: Array[Dictionary] = [{"t": "titulo", "texto": "CREDITOS_GRACIAS", "s": 60.0}]
	main._reproducir(pasos, func() -> void: siguio.append(true))
	await _esperar(arbol)
	var fallo: String = ""
	# El registro cuenta un error en src/cine/ y la vigía salta la escena.
	vigia.registro = RegistroErrores.new()
	vigia.registro.ruta = "user://logs/test_errores_cine.log"
	vigia.registro._log_error("f", "res://src/cine/cinematica.gd", 1, "ERR", "falla", false, Logger.ERROR_TYPE_SCRIPT, [])
	await _esperar(arbol, 4)
	if siguio.is_empty():
		fallo = "la cinemática con errores no se saltó"
	if FileAccess.file_exists("user://logs/test_errores_cine.log"):
		DirAccess.remove_absolute("user://logs/test_errores_cine.log")
	vigia.registro = null
	main.free()
	arbol.paused = false
	return fallo
