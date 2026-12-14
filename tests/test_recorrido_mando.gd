extends RefCounted

## V2.5 · bloque 7: recorrido completo con el MANDO (eventos simulados del stick, la cruceta y los botones por
## Input.parse_input_event, el camino de un mando físico) y otra pasada con el TECLADO: menú -> Jugar -> ranura -> hub ->
## partida -> pausa -> Opciones (todas las secciones, un deslizador y una lista) -> pausa -> reanudar -> el jugador se mueve
## con el stick -> pausa -> salir al menú -> Continuar -> pausa -> salir al menú. En cada pantalla: foco inicial, arriba/abajo mueven el foco, grafo de foco
## conexo SOLO con las cuatro direcciones (sin Tab: un mando no tiene Tab) y volver con B/Círculo o Esc.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _snapshot() -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "mando_activo": ControlHumano.mando_activo,
		"dispositivo": ControlHumano.dispositivo_mando, "tipo_mando": ControlHumano.tipo_mando, "historia": Guardado.historia.duplicate(true),
		"meta": Juego.meta.duplicate(true), "partida": Juego.partida.duplicate(true)}


func _restaurar(previo: Dictionary, main: PantallaPrincipal, arbol: SceneTree) -> void:
	_soltar()
	if is_instance_valid(main):
		main.free()
	arbol.paused = false
	Ajustes.persistir = false
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.aplicar_teclas()
	Ajustes.aplicar(false)
	Ajustes.persistir = bool(previo["persistir"])
	ControlHumano.fijar_dispositivo(bool(previo["mando_activo"]), int(previo["dispositivo"]), StringName(previo["tipo_mando"]))
	ControlHumano.valores_eje.clear()
	Guardado.historia = (previo["historia"] as Dictionary).duplicate(true)
	Juego.meta = (previo["meta"] as Dictionary).duplicate(true)
	Juego.partida = (previo["partida"] as Dictionary).duplicate(true)


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _eje(eje: JoyAxis, valor: float) -> void:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = eje
	ev.axis_value = valor
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _boton(boton: JoyButton, pulsado: bool) -> void:
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.device = 0
	ev.button_index = boton
	ev.pressed = pulsado
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tecla(tecla: Key, pulsada: bool) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = tecla
	ev.keycode = tecla
	ev.pressed = pulsada
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _soltar() -> void:
	for eje: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		_eje(eje, 0.0)
	for boton: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]:
		_boton(boton, false)
	for tecla: Key in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_ESCAPE]:
		_tecla(tecla, false)


func _foco(main: Node) -> Control:
	return main.get_viewport().gui_get_focus_owner()


## Un paso en una dirección con el dispositivo: el stick sube en rampa y vuelve; la cruceta y las flechas, pulsar y soltar.
func _paso(arbol: SceneTree, dir: Vector2i, modo: String) -> void:
	match modo:
		"stick":
			var eje: JoyAxis = JOY_AXIS_LEFT_X if dir.x != 0 else JOY_AXIS_LEFT_Y
			var signo: float = float(dir.x + dir.y)
			for parte: float in [0.1, 0.3, 0.7, 1.0]:
				_eje(eje, parte * signo)
				await arbol.process_frame
			for parte: float in [0.4, 0.0]:
				_eje(eje, parte * signo)
				await arbol.process_frame
		"cruceta":
			var boton: JoyButton = {Vector2i.UP: JOY_BUTTON_DPAD_UP, Vector2i.DOWN: JOY_BUTTON_DPAD_DOWN, Vector2i.LEFT: JOY_BUTTON_DPAD_LEFT, Vector2i.RIGHT: JOY_BUTTON_DPAD_RIGHT}[dir]
			_boton(boton, true)
			await arbol.process_frame
			_boton(boton, false)
			await arbol.process_frame
		_:
			var tecla: Key = {Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT}[dir]
			_tecla(tecla, true)
			await arbol.process_frame
			_tecla(tecla, false)
			await arbol.process_frame
	await arbol.process_frame


## Aceptar (Cruz / Enter) o volver (Círculo / Esc).
func _pulsar(arbol: SceneTree, aceptar: bool, modo: String) -> void:
	if modo == "teclado":
		var tecla: Key = KEY_ENTER if aceptar else KEY_ESCAPE
		_tecla(tecla, true)
		await arbol.process_frame
		_tecla(tecla, false)
	else:
		var boton: JoyButton = JOY_BUTTON_A if aceptar else JOY_BUTTON_B
		_boton(boton, true)
		await arbol.process_frame
		_boton(boton, false)
	await _esperar(arbol, 3)


## Controles enfocables visibles y activos dentro de `raiz`.
static func enfocables(raiz: Control) -> Array[Control]:
	var lista: Array[Control] = []
	for nodo: Node in raiz.find_children("*", "Control", true, false):
		if NavegadorStick.enfocable(nodo as Control):
			lista.append(nodo as Control)
	return lista


## Grafo de foco SOLO con arriba/abajo/izquierda/derecha (un mando no tiene Tab): desde el foco se llega a todos.
static func grafo(raiz: Control, foco: Control, nombre: String) -> String:
	if foco == null or not raiz.is_ancestor_of(foco):
		return "%s: sin foco dentro al abrir" % nombre
	var vistos: Array[Control] = [foco]
	var pendientes: Array[Control] = [foco]
	while not pendientes.is_empty():
		var actual: Control = pendientes.pop_back()
		for lado: Side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
			var vecino: Control = actual.find_valid_focus_neighbor(lado)
			if vecino != null and raiz.is_ancestor_of(vecino) and not vecino in vistos:
				vistos.append(vecino)
				pendientes.append(vecino)
	var faltan: PackedStringArray = []
	for control: Control in enfocables(raiz):
		if not control in vistos:
			faltan.append(_nombre(control))
	if not faltan.is_empty():
		return "%s: con las direcciones no se llega a %s (de %d)" % [nombre, ", ".join(faltan.slice(0, 4)), enfocables(raiz).size()]
	return ""


static func _nombre(control: Control) -> String:
	if control is Button and not (control as Button).text.is_empty():
		return "«%s»" % (control as Button).text.left(24)
	return "%s(%s)" % [control.get_class(), control.name]


## Las listas desplazables con controles dentro siguen al foco.
static func sigue_foco(raiz: Control, nombre: String) -> String:
	for nodo: Node in raiz.find_children("*", "ScrollContainer", true, false):
		var scroll: ScrollContainer = nodo as ScrollContainer
		if not scroll.is_visible_in_tree() or enfocables(scroll).is_empty():
			continue
		if not scroll.follow_focus:
			return "%s: una lista con %d controles no sigue al foco" % [nombre, enfocables(scroll).size()]
	return ""


## Pantallas a revisar: [nombre, abrir]. Cada una abre su panel con la partida o el hub que necesita.
func _pantallas(main: PantallaPrincipal) -> Array[Array]:
	var lista: Array[Array] = []
	lista.append(["menú", func() -> void: main._menu()])
	lista.append(["opciones", func() -> void: PanelOpciones.abrir(main, main._menu)])
	for seccion: String in ["sonido", "pantalla_seccion", "graficos", "efectos", "accesibilidad", "idioma", "codigo_secreto"]:
		lista.append(["opciones/" + seccion, Callable(PanelOpciones, seccion).bind(main)])
	lista.append(["opciones/teclado", func() -> void: PanelOpciones.controles(main, DatosControles.TECLADO)])
	lista.append(["opciones/mando", func() -> void: PanelOpciones.controles(main, DatosControles.MANDO)])
	lista.append(["opciones/borrar", func() -> void: PanelOpciones.borrar(main, 1)])
	lista.append(["créditos", func() -> void: PanelCreditos.abrir(main, main._menu)])
	lista.append(["arcade", func() -> void: PanelArcade.pantalla(main)])
	lista.append(["ranuras", func() -> void:
		PanelRanuras.muestra = DatosRanuras.muestra(Guardado.nuevo(), func(id: StringName) -> Dictionary: return Juego.datos_iniciales(id, 1))
		PanelRanuras.abrir(main)])
	lista.append(["hub/selector", func() -> void:
		_hub(main)
		PanelesHub.selector_clase(main)])
	lista.append(["hub/arma", func() -> void: PanelesHub.selector_arma(main, &"rompehielos", &"portal")])
	lista.append(["hub/habilidad", func() -> void: PanelesHub.selector_habilidad(main, &"rompehielos", &"martillo", &"portal")])
	for seccion: String in ["lore", "logros", "records", "galeria", "armeria"]:
		lista.append(["hub/archivo_" + seccion, func() -> void: PanelesHub.archivo(main, seccion)])
	lista.append(["hub/contratos", func() -> void: PanelesHub.contratos(main)])
	lista.append(["hub/encargos", func() -> void: PanelesHub.encargos(main)])
	lista.append(["hub/altar", func() -> void: PanelesHub.altar(main)])
	lista.append(["hub/armario", func() -> void: PanelesHub.armario(main)])
	lista.append(["hub/espejos", func() -> void: PanelesHub.espejos(main)])
	lista.append(["hub/árbol", func() -> void:
		Juego.meta["datos"] = 500
		PanelMeta.arbol_meta(main)])
	lista.append(["hub/pausa", func() -> void:
		main.get_tree().paused = true
		main._pausa_manual = true
		main._mostrar_pausa()])
	lista.append(["partida/pausa", func() -> void:
		_partida(main)
		main.get_tree().paused = true
		main._pausa_manual = true
		main._mostrar_pausa()])
	lista.append(["partida/build", func() -> void: PanelPausa.inventario(main)])
	lista.append(["partida/código", func() -> void: PanelPausa.codigo_vivo(main)])
	lista.append(["partida/abandonar", func() -> void: PanelPausa.confirmar_abandono(main)])
	lista.append(["partida/exploits", func() -> void: main._eleccion(DatosArte.CAPTURA_EXPLOITS)])
	lista.append(["partida/tienda", func() -> void: _tienda(main)])
	return lista


func _hub(main: PantallaPrincipal) -> void:
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 51, true)


func _partida(main: PantallaPrincipal) -> void:
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 52, false)


func _tienda(main: PantallaPrincipal) -> void:
	main.get_tree().paused = true
	if main.flujo.has_method(&"abrir_tienda_prueba"):
		main.flujo.call(&"abrir_tienda_prueba")
	main._tienda()


# --- 6. Vecinos de foco en todas las pantallas ---

func test_grafo_de_foco_en_todas_las_pantallas(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	for pantalla: Array in _pantallas(main):
		var nombre: String = pantalla[0]
		(pantalla[1] as Callable).call()
		await _esperar(arbol, 3)
		if not is_instance_valid(main._panel):
			fallos.append("%s: sin panel" % nombre)
			continue
		var error: String = grafo(main._panel, _foco(main), nombre)
		if not error.is_empty():
			fallos.append(error)
		error = sigue_foco(main._panel, nombre)
		if not error.is_empty():
			fallos.append(error)
		# El menú principal no tiene a dónde volver y la elección de exploit obliga a elegir (GDD): el resto, sí.
		if not main._atras_panel.is_valid() and not nombre in ["menú", "partida/exploits"]:
			fallos.append("%s: sin Atrás (B / Esc)" % nombre)
		# Arriba o abajo mueven el foco (con más de un control): el «subir y bajar» de Juan.
		var inicial: Control = _foco(main)
		if enfocables(main._panel).size() > 1 and inicial != null:
			var abajo: Control = inicial.find_valid_focus_neighbor(SIDE_BOTTOM)
			var arriba: Control = inicial.find_valid_focus_neighbor(SIDE_TOP)
			var lados: bool = inicial.find_valid_focus_neighbor(SIDE_LEFT) != null or inicial.find_valid_focus_neighbor(SIDE_RIGHT) != null
			if (abajo == null or not main._panel.is_ancestor_of(abajo)) and (arriba == null or not main._panel.is_ancestor_of(arriba)) and not lados:
				fallos.append("%s: desde el foco inicial ninguna dirección mueve" % nombre)
	PanelRanuras.muestra = {}
	_restaurar(previo, main, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


# --- B. Recorrido completo con el mando y con el teclado ---

const CARPETA: String = "user://prueba_recorrido_mando"

var _arbol: SceneTree


func _limpiar_guardado() -> void:
	if DirAccess.dir_exists_absolute(CARPETA):
		for archivo: String in DirAccess.get_files_at(CARPETA):
			DirAccess.remove_absolute(CARPETA.path_join(archivo))
		DirAccess.remove_absolute(CARPETA)


## Guardado aislado en CARPETA (como test_ranuras): nada toca las ranuras de verdad.
func _inicio_guardado() -> Dictionary:
	var previo: Dictionary = {"estado": EscenarioGuardado.copiar_estado(), "carpeta": Guardado.carpeta_ranuras,
		"global": Guardado.ruta_global, "activa": Guardado.ranura_activa, "memoria": Guardado._global.duplicate(true),
		"migracion": Guardado.migracion.duplicate(true)}
	_limpiar_guardado()
	Guardado.carpeta_ranuras = CARPETA
	Guardado.ruta_global = CARPETA.path_join("global.json")
	Guardado.cargar_global()
	EscenarioGuardado.estado_limpio()
	Juego.prueba = false
	PanelRanuras.muestra = {}
	# Ya vio la intro: entrar en una ranura nueva lleva directo al Sótano.
	Guardado.historia["intro_vista"] = true
	return previo


func _fin_guardado(previo: Dictionary) -> void:
	Juego.prueba = false
	_limpiar_guardado()
	Guardado.carpeta_ranuras = previo["carpeta"]
	Guardado.ruta_global = previo["global"]
	Guardado.ranura_activa = previo["activa"]
	Guardado._global = previo["memoria"]
	Guardado.migracion = previo["migracion"]
	EscenarioGuardado.restaurar_estado(previo["estado"])


## Aceptar, volver o pausar con el dispositivo del recorrido (mando: Cruz, Círculo, Options; teclado: Enter, Esc, Esc).
func _boton_de(que: String, modo: String) -> void:
	if modo == "teclado":
		var tecla: Key = KEY_ENTER if que == "aceptar" else KEY_ESCAPE
		_tecla(tecla, true)
		await _arbol.process_frame
		_tecla(tecla, false)
	else:
		var boton: JoyButton = JOY_BUTTON_A if que == "aceptar" else (JOY_BUTTON_B if que == "volver" else JOY_BUTTON_START)
		_boton(boton, true)
		await _arbol.process_frame
		_boton(boton, false)
	await _esperar(_arbol, 3)


## Dirección con el dispositivo del recorrido: en el mando, el stick (rampa realista) en las verticales y la cruceta en
## las horizontales; en el teclado, las flechas.
func _dir(dir: Vector2i, modo: String) -> void:
	await _paso(_arbol, dir, "flechas" if modo == "teclado" else ("stick" if dir.y != 0 else "cruceta"))


func _titulo(main: PantallaPrincipal) -> String:
	if not is_instance_valid(main._caja) or main._caja.get_child_count() == 0 or not main._caja.get_child(0) is Label:
		return ""
	return (main._caja.get_child(0) as Label).text


func _texto_foco(main: PantallaPrincipal) -> String:
	var foco: Control = _foco(main)
	return (foco as Button).text if foco is Button else ""


## Revisa la pantalla abierta: foco inicial dentro, grafo conexo y que el eje principal (vertical u horizontal) mueve el
## foco y vuelve. Deja el foco donde estaba.
func _revisar(main: PantallaPrincipal, nombre: String, modo: String, fallos: PackedStringArray, horizontal: bool = false) -> void:
	if not is_instance_valid(main._panel):
		fallos.append("%s [%s]: sin panel" % [nombre, modo])
		return
	var inicial: Control = _foco(main)
	var error: String = grafo(main._panel, inicial, "%s [%s]" % [nombre, modo])
	if not error.is_empty():
		fallos.append(error)
		return
	if enfocables(main._panel).size() < 2:
		return
	var ida: Vector2i = Vector2i.RIGHT if horizontal else Vector2i.DOWN
	var destino: Control = inicial.find_valid_focus_neighbor(SIDE_RIGHT if horizontal else SIDE_BOTTOM)
	if destino == null or not main._panel.is_ancestor_of(destino):
		ida = -ida
	await _dir(ida, modo)
	var movido: Control = _foco(main)
	if movido == inicial or movido == null or not main._panel.is_ancestor_of(movido):
		fallos.append("%s [%s]: %s no mueve el foco" % [nombre, modo, str(ida)])
		return
	await _dir(-ida, modo)
	if _foco(main) != inicial:
		fallos.append("%s [%s]: %s no vuelve al foco inicial" % [nombre, modo, str(-ida)])


## Baja (o sube) hasta el botón con ese texto; devuelve si llegó.
func _ir_a(main: PantallaPrincipal, texto: String, modo: String, dir: Vector2i = Vector2i.DOWN) -> bool:
	for _vez: int in range(16):
		if _texto_foco(main) == texto:
			return true
		await _dir(dir, modo)
	return _texto_foco(main) == texto


func _jugador(main: PantallaPrincipal) -> Jugador:
	return main.get_tree().get_first_node_in_group(DatosCombate.GRUPO_JUGADOR) as Jugador


func test_recorrido_completo_con_mando(arbol: SceneTree) -> String:
	return await _recorrido(arbol, "mando")


func test_recorrido_completo_con_teclado(arbol: SceneTree) -> String:
	return await _recorrido(arbol, "teclado")


func _recorrido(arbol: SceneTree, modo: String) -> String:
	_arbol = arbol
	var previo: Dictionary = _snapshot()
	var guardado: Dictionary = _inicio_guardado()
	Ajustes.persistir = false
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	arbol.root.add_child(main)
	await _esperar(arbol, 3)
	var fallos: PackedStringArray = []
	var motivo: String = await _recorrer(main, modo, fallos)
	if not motivo.is_empty():
		fallos.append("[%s] se cortó: %s" % [modo, motivo])
	_restaurar(previo, main, arbol)
	_fin_guardado(guardado)
	return "" if fallos.is_empty() else "; ".join(fallos)


## El recorrido; devuelve por qué se cortó (vacío si llegó al final).
func _recorrer(main: PantallaPrincipal, modo: String, fallos: PackedStringArray) -> String:
	var arbol: SceneTree = main.get_tree()
	# 1. Menú principal: el foco en «Jugar».
	if _texto_foco(main) != main.tr("MENU_JUGAR"):
		return "el menú no abre con el foco en Jugar («%s»)" % _texto_foco(main)
	await _revisar(main, "menú", modo, fallos)
	await _boton_de("aceptar", modo)
	# 2. Ranuras: foco en una tarjeta, izquierda/derecha entre tarjetas, Atrás al menú y otra vez Jugar.
	if _titulo(main) != main.tr("RANURAS_TITULO"):
		return "aceptar en Jugar no abre las ranuras («%s»)" % _titulo(main)
	if not _foco(main) is PanelRanuras.TarjetaRanura:
		fallos.append("ranuras [%s]: el foco no está en una tarjeta" % modo)
	await _revisar(main, "ranuras", modo, fallos, true)
	await _boton_de("volver", modo)
	if _texto_foco(main) != main.tr("MENU_JUGAR"):
		return "Atrás en las ranuras no vuelve al menú con el foco en Jugar («%s» / «%s»)" % [_titulo(main), _texto_foco(main)]
	await _boton_de("aceptar", modo)
	await _boton_de("aceptar", modo)
	await _esperar(arbol, 4)
	# Ranura nueva: la intro; se salta manteniendo Círculo / Esc.
	if is_instance_valid(main._cine):
		if modo == "teclado":
			_tecla(KEY_ESCAPE, true)
		else:
			_boton(JOY_BUTTON_B, true)
		for _vez: int in range(300):
			await arbol.process_frame
			if is_instance_valid(main.flujo) and main.flujo.hub:
				break
		_tecla(KEY_ESCAPE, false)
		_boton(JOY_BUTTON_B, false)
		await _esperar(arbol, 10)
	# 3. Sótano (hub).
	if not is_instance_valid(main.flujo) or not main.flujo.hub:
		return "aceptar en una ranura vacía no lleva al Sótano («%s»)" % _titulo(main)
	# 4. Pausa del Sótano -> Cambiar personaje -> selector (personaje, arma, habilidad) -> partida.
	await _boton_de("pausa", modo)
	if _titulo(main) != main.tr("HUD_PAUSA"):
		return "Options/Esc en el Sótano no abre la pausa («%s»)" % _titulo(main)
	await _revisar(main, "pausa del Sótano", modo, fallos)
	if not await _ir_a(main, main.tr("HUB_CLASE"), modo):
		return "no se llega a «%s» en la pausa del Sótano" % main.tr("HUB_CLASE")
	await _boton_de("aceptar", modo)
	await _revisar(main, "selector", modo, fallos)
	for _vez: int in range(4):
		if not is_instance_valid(main.flujo) or not main.flujo.hub or not is_instance_valid(main._panel):
			break
		await _boton_de("aceptar", modo)
		await _esperar(arbol, 2)
	if not is_instance_valid(main.flujo) or main.flujo.hub:
		return "aceptar en el selector no empieza la partida («%s»)" % _titulo(main)
	await _esperar(arbol, 30)
	# 5. Pausa en partida.
	await _boton_de("pausa", modo)
	if _titulo(main) != main.tr("HUD_PAUSA") or not arbol.paused:
		return "Options/Esc en partida no abre la pausa («%s»)" % _titulo(main)
	if _texto_foco(main) != main.tr("SEGUIR"):
		fallos.append("pausa [%s]: el foco no empieza en Seguir («%s»)" % [modo, _texto_foco(main)])
	await _revisar(main, "pausa", modo, fallos)
	# 6. Opciones: cada sección con el dispositivo, un deslizador y una lista, y volver.
	if not await _ir_a(main, main.tr("OPCIONES"), modo):
		return "no se llega a Opciones en la pausa"
	await _boton_de("aceptar", modo)
	if _titulo(main) != main.tr("OPCIONES"):
		return "aceptar en Opciones no las abre («%s»)" % _titulo(main)
	await _revisar(main, "opciones", modo, fallos)
	for clave: String in ["OPCIONES_SONIDO", "OPCIONES_PANTALLA", "OPCIONES_GRAFICOS", "OPCIONES_EFECTOS", "OPCIONES_ACCESIBILIDAD",
			"OPCIONES_IDIOMA", "OPCIONES_TECLADO", "OPCIONES_MANDO", "OPCIONES_CODIGO"]:
		if not await _ir_a(main, main.tr(clave), modo):
			fallos.append("opciones [%s]: no se llega a «%s» con las direcciones" % [modo, main.tr(clave)])
			continue
		await _boton_de("aceptar", modo)
		if _titulo(main) != main.tr(clave):
			fallos.append("opciones [%s]: aceptar en «%s» no abre la sección («%s»)" % [modo, main.tr(clave), _titulo(main)])
			continue
		var foco: Control = _foco(main)
		if foco == null or not main._panel.is_ancestor_of(foco):
			fallos.append("%s [%s]: abre sin foco" % [clave, modo])
		await _revisar(main, clave, modo, fallos)
		if clave == "OPCIONES_SONIDO":
			await _cambiar_deslizador(main, modo, fallos)
		elif clave == "OPCIONES_ACCESIBILIDAD":
			await _cambiar_lista(main, modo, fallos)
		await _boton_de("volver", modo)
		if _titulo(main) != main.tr("OPCIONES"):
			fallos.append("%s [%s]: Atrás no vuelve a Opciones («%s»)" % [clave, modo, _titulo(main)])
			PanelOpciones.raiz(main)
			await _esperar(arbol, 2)
	await _boton_de("volver", modo)
	if _titulo(main) != main.tr("HUD_PAUSA"):
		return "Atrás en Opciones no vuelve a la pausa («%s»)" % _titulo(main)
	# 7. Reanudar con «Seguir» (la Cruz que reanuda no hace dash: B-048f) y mover a NULL.
	if not await _ir_a(main, main.tr("SEGUIR"), modo, Vector2i.UP):
		return "no se vuelve a «Seguir» en la pausa"
	var jugador: Jugador = _jugador(main)
	if jugador == null:
		return "sin jugador en la partida"
	await _boton_de("aceptar", modo)
	if arbol.paused or (is_instance_valid(main._panel) and main._panel.is_visible_in_tree()):
		return "aceptar en Seguir no reanuda"
	var dash: bool = false
	for _vez: int in range(4):
		await arbol.physics_frame
		dash = dash or jugador.control.dash_nuevo
	if dash:
		fallos.append("[%s] la pulsación que reanudó hizo dash" % modo)
	var antes: Vector2 = jugador.global_position
	var movimiento: float = 0.0
	if modo == "teclado":
		var tecla: InputEventKey = InputEventKey.new()
		tecla.physical_keycode = KEY_D
		tecla.pressed = true
		Input.parse_input_event(tecla)
		Input.flush_buffered_events()
	for _vez: int in range(30):
		if modo != "teclado":
			_eje(JOY_AXIS_LEFT_X, 1.0)
		await arbol.physics_frame
		movimiento = maxf(movimiento, jugador.control.movimiento.x)
	_soltar()
	_tecla(KEY_D, false)
	if movimiento < 0.5 or jugador.global_position.distance_to(antes) < 4.0:
		fallos.append("[%s] NULL no se mueve tras reanudar (control %.2f, %.1f px)" % [modo, movimiento, jugador.global_position.distance_to(antes)])
	await _esperar(arbol, 3)
	# 8. Pausa -> Salir al menú.
	await _boton_de("pausa", modo)
	if _titulo(main) != main.tr("HUD_PAUSA"):
		return "la segunda pausa no abre («%s»)" % _titulo(main)
	if not await _ir_a(main, main.tr("PAUSA_SALIR_MENU"), modo):
		return "no se llega a «%s» en la pausa" % main.tr("PAUSA_SALIR_MENU")
	await _boton_de("aceptar", modo)
	await _esperar(arbol, 3)
	if is_instance_valid(main.flujo) or arbol.paused:
		return "Salir al menú deja la partida o la pausa"
	var menu: bool = false
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		menu = menu or (nodo as Button).text == main.tr("MENU_JUGAR")
	if not menu:
		return "Salir al menú no vuelve al menú"
	if _foco(main) == null or not main._panel.is_ancestor_of(_foco(main)):
		fallos.append("[%s] el menú, al volver de la partida, abre sin foco" % modo)
	# 9. Con la partida a medias, «Continuar» es el primero y con aceptar vuelve a ella; pausa -> Salir al menú.
	if _texto_foco(main) != main.tr("MENU_CONTINUAR"):
		return "tras salir a mitad de partida el menú no abre con el foco en Continuar («%s»)" % _texto_foco(main)
	await _revisar(main, "menú con Continuar", modo, fallos)
	await _boton_de("aceptar", modo)
	await _esperar(arbol, 10)
	if not is_instance_valid(main.flujo) or main.flujo.hub:
		return "aceptar en Continuar no vuelve a la partida («%s»)" % _titulo(main)
	await _esperar(arbol, 20)
	await _boton_de("pausa", modo)
	if _titulo(main) != main.tr("HUD_PAUSA"):
		return "la pausa tras Continuar no abre («%s»)" % _titulo(main)
	if not await _ir_a(main, main.tr("PAUSA_SALIR_MENU"), modo):
		return "tras Continuar no se llega a «%s» en la pausa" % main.tr("PAUSA_SALIR_MENU")
	await _boton_de("aceptar", modo)
	await _esperar(arbol, 3)
	if is_instance_valid(main.flujo) or _texto_foco(main) != main.tr("MENU_CONTINUAR"):
		return "tras Continuar, Salir al menú no vuelve al menú con Continuar"
	return ""


## En Sonido: derecha (o izquierda si está al máximo) cambia el deslizador con foco y la contraria lo deja como estaba.
func _cambiar_deslizador(main: PantallaPrincipal, modo: String, fallos: PackedStringArray) -> void:
	var barra: HSlider = _foco(main) as HSlider
	if barra == null:
		fallos.append("sonido [%s]: el foco inicial no es un deslizador" % modo)
		return
	var valor: float = barra.value
	var ida: Vector2i = Vector2i.LEFT if valor >= barra.max_value else Vector2i.RIGHT
	await _dir(ida, modo)
	if is_equal_approx(barra.value, valor):
		fallos.append("sonido [%s]: izquierda/derecha no cambia el deslizador" % modo)
	await _dir(-ida, modo)
	if not is_equal_approx(barra.value, valor) or _foco(main) != barra:
		fallos.append("sonido [%s]: el deslizador no vuelve a su valor (%.2f -> %.2f)" % [modo, valor, barra.value])


## En Accesibilidad: baja hasta la primera lista, la cambia con derecha y la deja como estaba con izquierda.
func _cambiar_lista(main: PantallaPrincipal, modo: String, fallos: PackedStringArray) -> void:
	for _vez: int in range(20):
		if _foco(main) is OptionButton:
			break
		await _dir(Vector2i.DOWN, modo)
	var lista: OptionButton = _foco(main) as OptionButton
	if lista == null:
		fallos.append("accesibilidad [%s]: bajando no se llega a ninguna lista" % modo)
		return
	var antes: int = lista.selected
	var ida: Vector2i = Vector2i.LEFT if antes == lista.item_count - 1 else Vector2i.RIGHT
	await _dir(ida, modo)
	lista = _foco(main) as OptionButton
	if lista == null or lista.selected == antes:
		fallos.append("accesibilidad [%s]: izquierda/derecha no cambia la lista" % modo)
		return
	await _dir(-ida, modo)
	lista = _foco(main) as OptionButton
	if lista == null or lista.selected != antes:
		fallos.append("accesibilidad [%s]: la lista no vuelve a su opción" % modo)
