extends RefCounted

## V2.2 · Pulido: detalles visuales y de texto vistos en capturas reales. Opciones con un solo apartado de accesibilidad,
## pestaña activa del Archivo distinta de la enfocada, botón de arma de la tienda sin línea repetida, cartel de bienvenida
## del Sótano bajo su tablero (lejos del rótulo de zona de la HUD), ayuda del mapa con teclas a su ancho real, rótulo de
## cinemática en una línea y capa de brillo/gamma que no lava la imagen.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func test_opciones_un_solo_apartado_de_accesibilidad(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var previo: String = TranslationServer.get_locale()
	for idioma: String in ["es", "en"]:
		TranslationServer.set_locale(idioma)
		var efectos: String = TranslationServer.translate("OPCIONES_EFECTOS")
		var accesibilidad: String = TranslationServer.translate("OPCIONES_ACCESIBILIDAD")
		if efectos == "OPCIONES_EFECTOS" or efectos.to_lower().contains(accesibilidad.to_lower()):
			fallos.append("%s: «%s» repite «%s»" % [idioma, efectos, accesibilidad])
		# La línea «Frente a la tuya» de la tienda ya no existe (lo dice la tarjeta del arma).
		if TranslationServer.translate("TIENDA_FRENTE_A") != "TIENDA_FRENTE_A":
			fallos.append("%s: sigue la clave TIENDA_FRENTE_A" % idioma)
	TranslationServer.set_locale(previo)
	return "; ".join(fallos)


func test_pestana_activa_del_archivo_se_distingue_del_foco(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var main: PantallaPrincipal = _principal(arbol)
	await arbol.process_frame
	for seccion: String in ["lore", "armeria"]:
		PanelesHub.archivo(main, seccion)
		await arbol.process_frame
		var activas: Array[Button] = []
		for nodo: Node in main._caja.find_children("*", "Button", true, false):
			if nodo.has_meta(&"pestana_activa"):
				activas.append(nodo as Button)
		if activas.size() != 1:
			fallos.append("%s: %d pestañas activas" % [seccion, activas.size()])
			continue
		var activa: Button = activas[0]
		if not activa.disabled or activa.text != main.tr("ARCHIVO_" + seccion.to_upper()):
			fallos.append("%s: la activa no es la de la sección abierta" % seccion)
		var estilo: StyleBoxFlat = activa.get_theme_stylebox(&"disabled") as StyleBoxFlat
		if estilo == null or estilo.bg_color != DatosArte.PESTANA_ACTIVA_FONDO or estilo == activa.get_theme_stylebox(&"focus"):
			fallos.append("%s: la activa no lleva su relleno propio" % seccion)
		if activa.get_theme_color(&"font_disabled_color") != DatosArte.PESTANA_ACTIVA_TINTA:
			fallos.append("%s: tinta de la pestaña activa" % seccion)
		var foco: Control = arbol.root.gui_get_focus_owner()
		if foco == activa:
			fallos.append("%s: el foco cae en la pestaña activa" % seccion)
	arbol.paused = false
	main.free()
	return "; ".join(fallos)


func test_cartel_del_sotano_bajo_el_tablero(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var meta_previa: Dictionary = Juego.meta
	var previo: String = TranslationServer.get_locale()
	Juego.meta = {"datos": 0, "victorias": 0, "partidas": 0, "finales": [], "nodos": {}, "sobrecarga": false}
	for idioma: String in ["es", "en"]:
		TranslationServer.set_locale(idioma)
		var flujo: Partida = Partida.new()
		flujo.persistir = false
		flujo.portal_manual = true
		flujo.historia = {}
		arbol.root.add_child(flujo)
		flujo.empezar(&"rompehielos", 321)
		var hub: Hub = flujo.hub_nodo
		if not is_instance_valid(hub) or not is_instance_valid(hub._cartel):
			fallos.append("%s: sin hub o sin cartel" % idioma)
		else:
			hub.colocar_cartel()
			var centro: Vector2 = flujo.sala.datos.centro(DatosHub.ZONAS[&"plaza"]["puestos"][&"cartel"])
			var caja: Rect2 = Hub.caja_rotulo(hub._cartel)
			# Debajo del tablero (encima quedaba pegado al rótulo de zona de la HUD y sobre el arco de la entrada).
			if caja.position.y < centro.y:
				fallos.append("%s: el cartel no está bajo el tablero (%s)" % [idioma, str(caja)])
			for otra: Rect2 in hub.cajas_interactuables():
				if otra.intersects(caja):
					fallos.append("%s: el cartel tapa un interactuable (%s)" % [idioma, str(otra)])
		flujo.free()
	TranslationServer.set_locale(previo)
	Juego.meta = meta_previa
	arbol.paused = false
	return "; ".join(fallos)


func test_ayuda_del_mapa_con_teclas_a_su_ancho(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var ayuda: VistaMapa.AyudaMapa = VistaMapa.AyudaMapa.new()
	arbol.root.add_child(ayuda)
	await arbol.process_frame
	for nodo: Node in ayuda.find_children("*", "TextureRect", true, false):
		var icono: TextureRect = nodo as TextureRect
		for hijo: Node in icono.get_children():
			var letra: Label = hijo as Label
			if letra == null:
				continue
			if letra.text.begins_with("TECLA_"):
				fallos.append("clave sin traducir: %s" % letra.text)
			var ancho: float = maxf(24.0, float(letra.text.length()) * 8.0 + 8.0)
			if not is_equal_approx(icono.custom_minimum_size.x, ancho):
				fallos.append("«%s» ocupa %d px (esperado %d)" % [letra.text, int(icono.custom_minimum_size.x), int(ancho)])
	ayuda.free()
	return "; ".join(fallos)


## Comprobado con capturas reales (25 nov): las capas de pantalla que van por encima de todo (filtro de daltonismo y
## brillo/gamma) leen la pantalla en lineal y lo que escriben NO se vuelve a linealizar. El filtro de daltonismo no
## convierte (no oscurece); el de brillo/gamma trabaja en sRGB y tiene que devolver lineal (si no, la imagen sale lavada).
func test_capas_altas_de_pantalla_devuelven_lineal(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var daltonismo: Shader = load(DatosAccesibilidad.FILTRO_SHADER) as Shader
	if daltonismo == null or daltonismo.code.contains("12.92"):
		fallos.append("el filtro de daltonismo convierte a sRGB (lavaría la imagen)")
	var imagen: Shader = load("res://assets/shaders/imagen.gdshader") as Shader
	if imagen == null or not imagen.code.contains("* 12.92") or not imagen.code.contains("/ 12.92"):
		fallos.append("brillo/gamma no hace la ida y vuelta lineal ↔ sRGB")
	if DatosAccesibilidad.FILTRO_CAPA >= DatosGraficos.CAPA_IMAGEN:
		fallos.append("el brillo/gamma debe ir por encima del filtro de daltonismo")
	return "; ".join(fallos)


func test_rotulo_de_cinematica_cabe_en_una_linea(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var fuente: Font = ThemeDB.fallback_font
	var previo: String = TranslationServer.get_locale()
	for ancho: float in [1280.0, 1024.0]:
		var hueco: float = ancho - 2.0 * DatosCineJefes.ROTULO_MARGEN
		for idioma: String in ["es", "en"]:
			TranslationServer.set_locale(idioma)
			for clave: String in ["FINAL_A_TITULO", "FINAL_B_TITULO", "FINAL_C_TITULO"]:
				var texto: String = String(TranslationServer.translate(clave)).to_upper()
				var tam: int = Cinematica.tam_rotulo_que_cabe(texto, fuente, hueco)
				if tam < DatosCineJefes.TAM_TITULO or tam > DatosCineJefes.TAM_FASE + 8:
					fallos.append("%s (%s): tamaño %d fuera de rango" % [clave, idioma, tam])
				elif fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > hueco:
					fallos.append("%s (%s): no cabe en una línea a %d px" % [clave, idioma, int(ancho)])
	TranslationServer.set_locale(previo)
	if Cinematica.tam_rotulo_que_cabe("FINAL", fuente, 1200.0) != DatosCineJefes.TAM_FASE + 8:
		fallos.append("un título corto no conserva su tamaño de serie")
	return "; ".join(fallos)


func test_ficha_de_clase_con_coma_decimal_en_espanol(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var previo: String = TranslationServer.get_locale()
	var nodo: Node = Node.new()
	arbol.root.add_child(nodo)
	# Rompehielos: cadencia 2,2 (con decimales).
	TranslationServer.set_locale("es")
	var es: String = PanelesHub.ficha_clase(nodo, &"rompehielos")
	TranslationServer.set_locale("en")
	var en: String = PanelesHub.ficha_clase(nodo, &"rompehielos")
	TranslationServer.set_locale(previo)
	nodo.free()
	if es.contains(".") and not es.contains(","):
		fallos.append("la ficha en español lleva punto decimal: %s" % es.get_slice("\n", 0))
	if en.contains(","):
		fallos.append("la ficha en inglés lleva coma decimal: %s" % en.get_slice("\n", 0))
	return "; ".join(fallos)


func test_teclas_con_nombre_traducidas(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var previo: String = TranslationServer.get_locale()
	var tecla: InputEventKey = InputEventKey.new()
	tecla.keycode = KEY_SPACE
	TranslationServer.set_locale("es")
	if Controles.texto_evento(tecla, DatosControles.TIPO_TECLADO) != "Espacio":
		fallos.append("Espacio sale como «%s»" % Controles.texto_evento(tecla, DatosControles.TIPO_TECLADO))
	TranslationServer.set_locale("en")
	if Controles.texto_evento(tecla, DatosControles.TIPO_TECLADO) != "Space":
		fallos.append("Space sale como «%s»" % Controles.texto_evento(tecla, DatosControles.TIPO_TECLADO))
	tecla.keycode = KEY_Q
	if Controles.texto_evento(tecla, DatosControles.TIPO_TECLADO) != "Q":
		fallos.append("una letra ya no sale tal cual")
	TranslationServer.set_locale(previo)
	return "; ".join(fallos)
