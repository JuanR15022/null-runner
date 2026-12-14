extends RefCounted

## V2.5 (bloque 3): tienda de PROXY con eventos simulados. Mapa de serie (project.godot): A = ui_accept y dash,
## B = ui_cancel y atacar, X = interactuar y habilidad, Esc = ui_cancel y pausa, Start = pausa. Los casos de «acción de
## juego en el mismo botón que la interfaz» añaden además el evento al InputMap, como un remapeo en Opciones, para no
## depender del mapa de serie.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _abrir(arbol: SceneTree, una_compra: bool = false) -> PantallaPrincipal:
	var pantalla: PantallaPrincipal = PRINCIPAL.instantiate()
	pantalla.persistir = false
	arbol.root.add_child(pantalla)
	Juego.iniciar_partida(&"rompehielos", 31337)
	Juego.partida["mapa_version"] = DatosMapa.VERSION
	Juego.partida["despejada"] = true
	Juego.partida["bits"] = 500
	pantalla._guardada = Juego.partida.duplicate(true)
	pantalla._continuar()
	var proxy: Tienda = pantalla.flujo.armeria.comerciante
	proxy.comerciante = true
	proxy.articulos[&"llave"] = &"llave"
	if not una_compra:
		proxy.articulos[&"consumible"] = DatosConsumibles.IDS[0]
	pantalla.flujo.abrir_tienda(proxy)
	return pantalla


func _enviar(evento: InputEvent) -> void:
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _boton(boton: JoyButton, pulsado: bool, dispositivo: int = 0) -> void:
	var evento: InputEventJoypadButton = InputEventJoypadButton.new()
	evento.button_index = boton
	evento.pressed = pulsado
	evento.device = dispositivo
	_enviar(evento)


func _tecla(tecla: Key, pulsada: bool, eco: bool = false) -> void:
	var evento: InputEventKey = InputEventKey.new()
	evento.physical_keycode = tecla
	evento.pressed = pulsada
	evento.echo = eco
	_enviar(evento)


func _pulsar(boton: JoyButton) -> void:
	_boton(boton, true)
	_boton(boton, false)


func _boton_texto(pantalla: PantallaPrincipal, clave: String) -> Button:
	if not is_instance_valid(pantalla._panel):
		return null
	for nodo: Node in pantalla._panel.find_children("*", "Button", true, false):
		var boton: Button = nodo as Button
		if boton.text == pantalla.tr(clave):
			return boton
	return null


func _articulo(pantalla: PantallaPrincipal, id: StringName) -> Button:
	if not is_instance_valid(pantalla._panel):
		return null
	for nodo: Node in pantalla._panel.find_children("*", "Button", true, false):
		if nodo.get_meta(&"ranura", &"") == id:
			return nodo as Button
	return null


func _cerrar(pantalla: PantallaPrincipal, arbol: SceneTree) -> void:
	pantalla.free()
	arbol.paused = false
	ControlHumano.fijar_dispositivo(false)
	ControlHumano.valores_eje.clear()


## Start dentro de la tienda abre la pausa encima (antes la cerraba como Atrás); Opciones vuelve a la pausa con B y
## reanudar devuelve a PROXY con el foco en el artículo que lo tenía.
func test_start_abre_pausa_y_opciones_regresan_a_proxy(arbol: SceneTree) -> String:
	var pantalla: PantallaPrincipal = _abrir(arbol)
	_articulo(pantalla, &"consumible").grab_focus()
	_pulsar(JOY_BUTTON_START)
	var fallo: String = ""
	if not pantalla._pausa_manual or not pantalla.flujo.en_tienda or not arbol.paused:
		fallo = "Start debe abrir la pausa de PROXY sin cerrar la tienda"
	else:
		var opciones: Button = _boton_texto(pantalla, "OPCIONES")
		if opciones == null:
			fallo = "la pausa de PROXY no ofrece Opciones"
		else:
			opciones.grab_focus()
			_pulsar(JOY_BUTTON_A)
			var sonido: Button = _boton_texto(pantalla, "OPCIONES_SONIDO")
			if sonido == null:
				_cerrar(pantalla, arbol)
				return "la pausa no abrió Opciones"
			sonido.grab_focus()
			_pulsar(JOY_BUTTON_A)
			_pulsar(JOY_BUTTON_B)
			_pulsar(JOY_BUTTON_B)
			if _boton_texto(pantalla, "OPCIONES") == null:
				fallo = "Atrás desde Opciones no vuelve a la pausa"
			else:
				_pulsar(JOY_BUTTON_START)
				if pantalla._pausa_manual or not pantalla.flujo.en_tienda or not arbol.paused:
					fallo = "Reanudar desde la pausa no vuelve a PROXY"
				elif arbol.root.gui_get_focus_owner() != _articulo(pantalla, &"consumible"):
					fallo = "la pausa de PROXY no devolvió el foco al artículo anterior"
	_cerrar(pantalla, arbol)
	return fallo


## Cualquier otra vía que reanuda con la tienda aún abierta (el código en vivo de la pausa acaba en _reanudar) vuelve a
## la tienda en vez de dejar el juego corriendo con en_tienda puesto (sin puertas ni interacción).
func test_reanudar_con_la_tienda_abierta_vuelve_a_proxy(arbol: SceneTree) -> String:
	var pantalla: PantallaPrincipal = _abrir(arbol)
	_pulsar(JOY_BUTTON_START)
	pantalla._reanudar()
	var correcto: bool = pantalla.flujo.en_tienda and arbol.paused and not pantalla._pausa_manual and _articulo(pantalla, &"llave") != null \
		and _boton_texto(pantalla, "SEGUIR") != null
	_cerrar(pantalla, arbol)
	return "" if correcto else "reanudar con la tienda abierta debe volver a PROXY"


## Tras comprar, B sale: sin pausa, sin foco y sin modal. Con atacar en B (de serie), el botón aún pulsado no ataca; al
## soltarlo y volver a pulsarlo el control es del jugador; y Esc abre la pausa después de salir.
func test_b_sale_despues_de_comprar_sin_atacar_y_la_pausa_sigue(arbol: SceneTree) -> String:
	var pantalla: PantallaPrincipal = _abrir(arbol, true)
	var atras: InputEventJoypadButton = InputEventJoypadButton.new()
	atras.button_index = JOY_BUTTON_B
	InputMap.action_add_event(&"atacar", atras)
	_pulsar(JOY_BUTTON_A)
	var compras: int = int(Juego.partida.get("compras", 0))
	_boton(JOY_BUTTON_B, true)
	for _paso: int in range(5):
		await arbol.physics_frame
	var fallo: String = ""
	var jugador: Jugador = pantalla.flujo.sala.jugador
	var control: ControlFuente = pantalla.flujo.sala.control
	if compras != 1 or pantalla.flujo.en_tienda or pantalla.modal_abierto() or arbol.root.gui_get_focus_owner() != null:
		fallo = "B debe salir de PROXY después de una compra, soltar el foco y devolver el control"
	elif jugador.ataques_hechos != 0 or control.ataque_pulsado:
		fallo = "el B que cerró la tienda sigue atacando (ataques %d, pulsado %s)" % [jugador.ataques_hechos, control.ataque_pulsado]
	else:
		# physics_frame llega antes del paso de los nodos: dos esperas para que el jugador lea el estado nuevo.
		_boton(JOY_BUTTON_B, false)
		await arbol.physics_frame
		await arbol.physics_frame
		_boton(JOY_BUTTON_B, true)
		await arbol.physics_frame
		await arbol.physics_frame
		var ataca: bool = control.ataque_pulsado
		_boton(JOY_BUTTON_B, false)
		await arbol.physics_frame
		_tecla(KEY_ESCAPE, true)
		_tecla(KEY_ESCAPE, false)
		if not ataca:
			fallo = "tras soltar B, una pulsación nueva debe volver a atacar"
		elif not pantalla._pausa_manual or not arbol.paused:
			fallo = "Esc debe abrir la pausa después de salir de PROXY"
	_boton(JOY_BUTTON_B, false)
	InputMap.action_erase_event(&"atacar", atras)
	_cerrar(pantalla, arbol)
	return fallo


## Con interactuar remapeado al botón de confirmar y mantenido, salir con Esc no vuelve a abrir a PROXY.
func test_escape_sin_comprar_y_confirmar_remapeado_no_reabre_proxy(arbol: SceneTree) -> String:
	var pantalla: PantallaPrincipal = _abrir(arbol, true)
	var flujo: Partida = pantalla.flujo
	flujo.armeria._poner(flujo.sala, &"comerciante", flujo.sala.datos.entrada, {})
	flujo.sala.jugador.global_position = flujo.sala.datos.centro(flujo.sala.datos.entrada)
	var confirmar: InputEventJoypadButton = InputEventJoypadButton.new()
	confirmar.button_index = JOY_BUTTON_A
	InputMap.action_add_event(&"interactuar", confirmar)
	_boton(JOY_BUTTON_A, true)
	_tecla(KEY_ESCAPE, true)
	_tecla(KEY_ESCAPE, false)
	for _paso: int in range(5):
		await arbol.physics_frame
	var correcto: bool = not flujo.en_tienda and not flujo.esperando_respuesta() and not pantalla.modal_abierto() \
		and arbol.root.gui_get_focus_owner() == null and int(Juego.partida["compras"]) == 0
	_boton(JOY_BUTTON_A, false)
	InputMap.action_erase_event(&"interactuar", confirmar)
	_cerrar(pantalla, arbol)
	return "" if correcto else "Esc debe cerrar el panel sin convertir la confirmación en otra interacción"


## A mantenido (con eventos repetidos), eco de Enter, cruceta y stick a la vez: no compra nada mientras se mantiene y
## una pulsación nueva compra una sola vez.
func test_cruceta_stick_y_confirmar_mantenido(arbol: SceneTree) -> String:
	var pantalla: PantallaPrincipal = _abrir(arbol)
	_boton(JOY_BUTTON_A, true)
	var evento: InputEventJoypadMotion = InputEventJoypadMotion.new()
	evento.axis = JOY_AXIS_LEFT_Y
	evento.axis_value = 1.0
	_boton(JOY_BUTTON_DPAD_DOWN, true)
	_enviar(evento)
	for _paso: int in range(28):
		_boton(JOY_BUTTON_A, true)
		_tecla(KEY_ENTER, true, true)
		await arbol.process_frame
	var antes_de_soltar: int = int(Juego.partida["compras"])
	_boton(JOY_BUTTON_A, false)
	_boton(JOY_BUTTON_DPAD_DOWN, false)
	evento = InputEventJoypadMotion.new()
	evento.axis = JOY_AXIS_LEFT_Y
	_enviar(evento)
	var compras: int = int(Juego.partida["compras"])
	var fallo: String = ""
	if antes_de_soltar != 0 or compras > 1 or not pantalla.flujo.en_tienda:
		fallo = "la navegación y un A mantenido activaron opciones (%d/%d compras)" % [antes_de_soltar, compras]
	else:
		await arbol.process_frame
		var otro: Button = _articulo(pantalla, &"llave" if compras == 0 else &"consumible")
		otro.grab_focus()
		_pulsar(JOY_BUTTON_A)
		if int(Juego.partida["compras"]) != compras + 1:
			fallo = "una nueva pulsación debe poder comprar después de soltar el mando"
	_cerrar(pantalla, arbol)
	return fallo


## Comprar el último artículo hace saltar el foco (a Seguir). La misma pulsación llegando por dos vías (mando duplicado
## por Steam/DS4Windows, o A y Enter) cobra una sola vez y no saca de la tienda.
func test_ultimo_articulo_con_pulsacion_duplicada_cobra_una_vez(arbol: SceneTree) -> String:
	var pantalla: PantallaPrincipal = _abrir(arbol, true)
	_articulo(pantalla, &"llave").grab_focus()
	_boton(JOY_BUTTON_A, true, 0)
	_boton(JOY_BUTTON_A, true, 1)
	_tecla(KEY_ENTER, true)
	_boton(JOY_BUTTON_A, false, 0)
	_boton(JOY_BUTTON_A, false, 1)
	_tecla(KEY_ENTER, false)
	await arbol.process_frame
	var compras: int = int(Juego.partida.get("compras", 0))
	var bits: int = int(Juego.partida["bits"])
	var sigue: bool = pantalla.flujo.en_tienda
	_cerrar(pantalla, arbol)
	if compras != 1 or bits != 500 - DatosTienda.LLAVE:
		return "una pulsación duplicada cobró %d compras y dejó %d bits" % [compras, bits]
	return "" if sigue else "la pulsación que compró el último artículo también cerró la tienda"


## Tras comprar, el foco se queda en el artículo comprado (agotado) en vez de saltar al primero de la lista: una
## pulsación de más no compra otra cosa ni cobra dos veces.
func test_tras_comprar_el_foco_no_salta_a_otro_articulo(arbol: SceneTree) -> String:
	var pantalla: PantallaPrincipal = _abrir(arbol)
	var primero: Control = arbol.root.gui_get_focus_owner()
	var elegido: Button = _articulo(pantalla, &"consumible")
	if primero == elegido:
		elegido = _articulo(pantalla, &"llave")
	var id: StringName = elegido.get_meta(&"ranura", &"")
	elegido.grab_focus()
	_pulsar(JOY_BUTTON_A)
	var foco: Control = arbol.root.gui_get_focus_owner()
	var foco_id: String = String(foco.get_meta(&"ranura", foco.name)) if foco != null else "ninguno"
	var en_el_mismo: bool = foco_id == String(id)
	_pulsar(JOY_BUTTON_A)
	var compras: int = int(Juego.partida.get("compras", 0))
	var sigue: bool = pantalla.flujo.en_tienda
	_cerrar(pantalla, arbol)
	if not en_el_mismo:
		return "tras comprar %s, el foco saltó a otro botón (%s)" % [id, foco_id]
	if compras != 1 or not sigue:
		return "la segunda pulsación sobre el artículo agotado compró otra cosa o cerró la tienda (%d compras)" % compras
	return ""
