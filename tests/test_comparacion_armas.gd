extends RefCounted

## V2-pulido: panel de comparación de armas en columnas (actual ↔ nueva) y su navegación con teclado y mando.

const EQUIPADA: Dictionary = {"base": "hacha", "rareza": "comun", "modulos": [], "legendario": ""}
const NUEVA: Dictionary = {"base": "martillo", "rareza": "legendaria", "modulos": ["eco"], "legendario": "segfault"}


func _pulsar(evento: InputEvent, arbol: SceneTree) -> void:
	Input.parse_input_event(evento)
	await arbol.process_frame
	var suelta: InputEvent = evento.duplicate()
	if suelta is InputEventKey:
		(suelta as InputEventKey).pressed = false
	elif suelta is InputEventJoypadButton:
		(suelta as InputEventJoypadButton).pressed = false
	Input.parse_input_event(suelta)
	await arbol.process_frame


func _tecla(codigo: Key) -> InputEventKey:
	var evento: InputEventKey = InputEventKey.new()
	evento.keycode = codigo
	evento.physical_keycode = codigo
	evento.pressed = true
	return evento


func _boton(indice: JoyButton) -> InputEventJoypadButton:
	var evento: InputEventJoypadButton = InputEventJoypadButton.new()
	evento.button_index = indice
	evento.pressed = true
	return evento


func test_columnas_con_datos_e_iconos(arbol: SceneTree) -> String:
	var panel: ComparacionArmas = ComparacionArmas.crear(EQUIPADA, NUEVA)
	arbol.root.add_child(panel)
	await arbol.process_frame
	var fallos: PackedStringArray = []
	if panel.texto_celda(0, ComparacionArmas.EQUIPADA) != DatosRarezasArma.nombre(EQUIPADA):
		fallos.append("nombre de la equipada: %s" % panel.texto_celda(0, ComparacionArmas.EQUIPADA))
	if panel.texto_celda(0, ComparacionArmas.NUEVA) != DatosRarezasArma.nombre(NUEVA):
		fallos.append("nombre de la nueva: %s" % panel.texto_celda(0, ComparacionArmas.NUEVA))
	if panel.texto_celda(1, ComparacionArmas.NUEVA) != TranslationServer.translate("RAREZA_LEGENDARIA"):
		fallos.append("rareza de la nueva: %s" % panel.texto_celda(1, ComparacionArmas.NUEVA))
	# Daño: el de la nueva con su diferencia; la equipada sin diferencia.
	var diferencia: float = ComparacionArmas.dano(NUEVA) - ComparacionArmas.dano(EQUIPADA)
	if not panel.texto_celda(2, ComparacionArmas.NUEVA).contains(Descripciones.numero(ComparacionArmas.dano(NUEVA))):
		fallos.append("daño de la nueva: %s" % panel.texto_celda(2, ComparacionArmas.NUEVA))
	if not is_zero_approx(snappedf(diferencia, 0.1)) and not panel.texto_celda(2, ComparacionArmas.NUEVA).contains(Descripciones.numero(snappedf(absf(diferencia), 0.1))):
		fallos.append("sin la diferencia de daño: %s" % panel.texto_celda(2, ComparacionArmas.NUEVA))
	if panel.texto_celda(2, ComparacionArmas.EQUIPADA).contains("+"):
		fallos.append("la equipada no lleva diferencia")
	if not panel.texto_celda(3, ComparacionArmas.NUEVA).contains("/s"):
		fallos.append("cadencia sin unidad")
	# Módulos y legendario: el icono propio del módulo y los nombres.
	var iconos: int = 0
	for nodo: Node in panel.find_children("*", "TextureRect", true, false):
		if (nodo as TextureRect).texture == Arte.icono(&"eco", DatosArte.COMPARACION_ICONO, "modulos"):
			iconos += 1
	if iconos != 1:
		fallos.append("iconos de módulo: %d" % iconos)
	var textos: PackedStringArray = []
	for nodo: Node in panel.find_children("*", "Label", true, false):
		textos.append((nodo as Label).text)
	var todo: String = " ".join(textos)
	for clave: String in ["MOD_ECO", "LEG_SEGFAULT", "COMPARAR_EQUIPADA", "COMPARAR_NUEVA", "COMPARAR_NINGUNO"]:
		if not todo.contains(TranslationServer.translate(clave)):
			fallos.append("falta %s" % clave)
	# Cabe en la pantalla y entre la HUD de arriba y la caja del diálogo.
	var caja: Rect2 = panel.get_global_rect()
	var pantalla: Vector2 = panel.get_viewport_rect().size
	if caja.position.x < 0.0 or caja.end.x > pantalla.x or caja.end.y > pantalla.y - 210.0:
		fallos.append("el panel se sale: %s" % str(caja))
	panel.free()
	# El caso más largo (épica con 2 módulos frente a legendaria) cabe en los dos idiomas.
	var idioma: String = TranslationServer.get_locale()
	for locale: String in ["es", "en"]:
		TranslationServer.set_locale(locale)
		for pareja: Array in [[{"base": "hacha", "rareza": "epica", "modulos": ["fragmentacion", "polaridad"], "legendario": ""}, NUEVA],
				[NUEVA, {"base": "guanteletes", "rareza": "epica", "modulos": ["desfase", "centinela"], "legendario": ""}],
				[{"base": "guanteletes", "rareza": "epica", "modulos": ["sobretension", "polaridad"], "legendario": ""}, NUEVA]]:
			var largo: ComparacionArmas = ComparacionArmas.crear(pareja[0], pareja[1])
			arbol.root.add_child(largo)
			await arbol.process_frame
			var rect: Rect2 = largo.get_global_rect()
			if rect.end.y > largo.get_viewport_rect().size.y - 210.0 or rect.size.x > DatosArte.COMPARACION_ANCHO + 1.0:
				fallos.append("el panel largo se sale (%s): %s" % [locale, str(rect)])
			largo.free()
	TranslationServer.set_locale(idioma)
	return "; ".join(fallos)


func test_dialogo_navegable_con_teclado_y_mando(arbol: SceneTree) -> String:
	var dialogo: Dialogo = Dialogo.new()
	dialogo.instantaneo = true
	arbol.root.add_child(dialogo)
	await arbol.process_frame
	var elegida: Array[StringName] = []
	dialogo.terminado.connect(func(opcion: StringName) -> void: elegida.append(opcion))
	var opciones: Array[Dictionary] = [
		{"id": &"equipar", "texto": "FIRMWARE_DEJAR", "lado": ComparacionArmas.NUEVA},
		{"id": &"desmontar", "texto": "FIRMWARE_DEJAR", "lado": ComparacionArmas.EQUIPADA},
		{"id": &"dejar", "texto": "FIRMWARE_DEJAR", "lado": ComparacionArmas.EQUIPADA},
	]
	dialogo.mostrar([{"quien": &"sistema", "texto": "FIRMWARE_DEJAR", "opciones": opciones, "comparar": [EQUIPADA, NUEVA]}])
	await arbol.process_frame
	var fallos: PackedStringArray = []
	if not is_instance_valid(dialogo.comparacion):
		dialogo.free()
		return "sin panel de comparación"
	var botones: Array[Node] = dialogo._lista.get_children()
	var foco: Callable = func() -> int: return botones.find(arbol.root.gui_get_focus_owner())
	if foco.call() != 0 or dialogo.comparacion.resaltada != ComparacionArmas.NUEVA:
		fallos.append("al abrir: foco %d, columna %d" % [foco.call(), dialogo.comparacion.resaltada])
	await _pulsar(_tecla(KEY_DOWN), arbol)
	if foco.call() != 1 or dialogo.comparacion.resaltada != ComparacionArmas.EQUIPADA:
		fallos.append("flecha abajo: foco %d, columna %d" % [foco.call(), dialogo.comparacion.resaltada])
	await _pulsar(_boton(JOY_BUTTON_DPAD_DOWN), arbol)
	if foco.call() != 2:
		fallos.append("cruceta abajo: foco %d" % foco.call())
	await _pulsar(_boton(JOY_BUTTON_DPAD_UP), arbol)
	await _pulsar(_boton(JOY_BUTTON_DPAD_UP), arbol)
	if foco.call() != 0 or dialogo.comparacion.resaltada != ComparacionArmas.NUEVA:
		fallos.append("cruceta arriba: foco %d, columna %d" % [foco.call(), dialogo.comparacion.resaltada])
	await _pulsar(_tecla(KEY_DOWN), arbol)
	await _pulsar(_boton(JOY_BUTTON_A), arbol)
	if elegida.size() != 1 or elegida[0] != &"desmontar":
		fallos.append("aceptar con el mando eligió %s" % str(elegida))
	await arbol.process_frame
	if is_instance_valid(dialogo.comparacion):
		fallos.append("el panel sigue tras elegir")
	dialogo.free()
	return "; ".join(fallos)


## V2.2: recoger ya no abre un diálogo (la comparación va en la tarjeta al acercarse): coge el arma al momento, sin
## preguntar, y la tarjeta (TarjetaArma) compara la del suelo con la de la mano.
func test_recoger_arma_abre_el_panel(arbol: SceneTree) -> String:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.decision_manual = true
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(Juego.datos_iniciales(&"rompehielos", 77))
	var recibidos: Array[Array] = []
	flujo.pregunta.connect(func(pasos: Array[Dictionary]) -> void: recibidos.append(pasos))
	var objeto: Interactuable = Interactuable.new()
	objeto.tipo = &"arma"
	objeto.datos = {"arma": NUEVA.duplicate(true)}
	flujo.sala.add_child(objeto)
	var cogida: bool = flujo.armeria.recoger(objeto)
	var en_mano: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	var texto: String = TarjetaArma.texto_plano(NUEVA, EQUIPADA, &"rompehielos")
	flujo.free()
	if not cogida or not recibidos.is_empty() or StringName(en_mano["base"]) != &"martillo":
		return "recoger debía coger el arma sin preguntar (%s, %d, %s)" % [cogida, recibidos.size(), str(en_mano)]
	if not TarjetaArma.SUBE in texto and not TarjetaArma.BAJA in texto:
		return "la tarjeta no compara: %s" % texto
	return ""
