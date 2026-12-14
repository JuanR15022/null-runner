extends RefCounted

## V2.2 (listo para Steam): sección Accesibilidad. Los valores de serie son neutros (el juego de siempre); el texto al
## 150 % cabe en 1280x720 y 1280x800; el daltonismo cambia la paleta con significado y enciende el filtro; reducir
## destellos pone tope; la velocidad de juego se combina con la cámara lenta y vuelve a 1; el modo asistido reduce el
## daño, alarga la invulnerabilidad y marca el récord del Arcade; la sección es navegable sin trampas de foco.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const RESOLUCIONES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1280, 800)]


func _foto(arbol: SceneTree) -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "escala": Engine.time_scale,
		"tam": arbol.root.size, "partida": Juego.partida.duplicate(true), "meta": Juego.meta.duplicate(true)}


func _restaurar(foto: Dictionary, arbol: SceneTree) -> void:
	Ajustes.valores.clear()
	Ajustes.valores.merge(foto["valores"])
	Ajustes.aplicar()
	Ajustes.persistir = foto["persistir"]
	Accesibilidad.quitar_filtro()
	Accesibilidad.forzar = false
	Engine.time_scale = foto["escala"]
	arbol.root.size = foto["tam"]
	Juego.partida = foto["partida"]
	Juego.meta = foto["meta"]
	arbol.paused = false


func _esperar(arbol: SceneTree, veces: int = 3) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func test_valores_de_serie_neutros(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var serie: Dictionary = Guardado.nuevo()["ajustes"]
	var fallos: PackedStringArray = []
	var esperados: Dictionary = {"tamano_texto": 100, "daltonismo": "apagado", "daltonismo_filtro": false, "velocidad_juego": 100,
		"asistido_dano": 0, "asistido_invulnerable": false, "asistido_apuntado": false, "reducir_destellos": false,
		"contraste_alto": false, "subtitulos": false, "subtitulos_fondo": false, "subtitulos_tamano": 100, "ataque_alternar": false,
		"invertir_x": false, "invertir_y": false, "sensibilidad_apuntado": 1.0, "vol_interfaz": 1.0, "vol_voces": 1.0}
	for clave: String in esperados:
		if not serie.has(clave) or serie[clave] != esperados[clave]:
			fallos.append("%s de serie: %s" % [clave, str(serie.get(clave))])
	for clave: String in serie:
		Ajustes.valores[clave] = serie[clave]
	Engine.time_scale = 1.0
	Ajustes.aplicar()
	if not is_equal_approx(Engine.time_scale, 1.0):
		fallos.append("time_scale %s" % Engine.time_scale)
	if not is_equal_approx(Tema.escala_texto, 1.0) or Tema.contraste_alto:
		fallos.append("tema tocado")
	if Accesibilidad.filtro_visible() or Accesibilidad.asistido():
		fallos.append("filtro o asistido encendidos")
	if Accesibilidad.color(&"enemigo", Paleta.ENEMIGO) != Paleta.ENEMIGO or DatosRarezasArma.color(DatosRarezasArma.RARA) != DatosRarezasArma.RAREZAS[DatosRarezasArma.RARA]["color"]:
		fallos.append("paleta cambiada")
	if not is_equal_approx(Efectos.tope_destellos(), 1.0):
		fallos.append("tope de destellos")
	var estadisticas: Estadisticas = Estadisticas.new({&"invulnerabilidad": DatosCombate.INVULNERABILIDAD_JUGADOR})
	if Accesibilidad.aplicar_asistencia(estadisticas) or not is_equal_approx(estadisticas.obtener(&"dano_recibido"), 1.0) \
			or not is_equal_approx(estadisticas.obtener(&"invulnerabilidad"), DatosCombate.INVULNERABILIDAD_JUGADOR):
		fallos.append("asistencia sin pedirla")
	var etiqueta: Label = Label.new()
	if Accesibilidad.estilo_subtitulo(etiqueta) or etiqueta.has_theme_font_size_override(&"font_size"):
		fallos.append("subtítulos cambiados de serie")
	etiqueta.free()
	_restaurar(foto, arbol)
	return "; ".join(fallos)


## Fondo del panel abierto y controles fuera de un desplazable: dentro de la pantalla.
func _fuera(main: PantallaPrincipal, nombre: String) -> String:
	var vista: Rect2 = Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size).grow(1.0)
	if not is_instance_valid(main._caja):
		return "%s: sin panel" % nombre
	var fondo: Control = main._caja.get_parent().get_parent() as Control
	if fondo is PanelContainer and not vista.encloses(Tema.rect_real(fondo)):
		return "%s: el panel se sale %s de %s" % [nombre, str(Tema.rect_real(fondo)), str(vista.size)]
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		var boton: Button = nodo as Button
		var en_lista: bool = false
		var padre: Node = boton.get_parent()
		while padre != null and padre != main._caja:
			en_lista = en_lista or padre is ScrollContainer
			padre = padre.get_parent()
		if boton.is_visible_in_tree() and not en_lista and not vista.encloses(Tema.rect_real(boton)):
			return "%s: «%s» fuera de pantalla" % [nombre, boton.text]
	return ""


func test_texto_150_cabe_en_720_y_800(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	for tamano: int in [150, 130]:
		Ajustes.cambiar("tamano_texto", tamano)
		if not is_equal_approx(Tema.escala_texto, tamano / 100.0) or ThemeDB.get_default_theme().default_font_size != roundi(DatosAccesibilidad.FUENTE_BASE * tamano / 100.0):
			fallos.append("tema sin escalar a %d" % tamano)
		for resolucion: Vector2i in RESOLUCIONES:
			arbol.root.size = resolucion
			var main: PantallaPrincipal = PRINCIPAL.instantiate()
			main.persistir = false
			arbol.root.add_child(main)
			await _esperar(arbol)
			var pantallas: Dictionary = {
				"opciones": PanelOpciones.abrir.bind(main, main._menu), "sonido": PanelOpciones.sonido.bind(main),
				"pantalla": PanelOpciones.pantalla_seccion.bind(main), "gráficos": PanelOpciones.graficos.bind(main),
				"efectos": PanelOpciones.efectos.bind(main), "accesibilidad": PanelOpciones.accesibilidad.bind(main),
				"idioma": PanelOpciones.idioma.bind(main), "teclado": PanelOpciones.controles.bind(main, DatosControles.TECLADO),
				"mando": PanelOpciones.controles.bind(main, DatosControles.MANDO), "código": PanelOpciones.codigo_secreto.bind(main),
				"borrar": PanelOpciones.borrar.bind(main, 1), "créditos": PanelCreditos.abrir.bind(main, main._menu),
				"licencias": PanelCreditos.licencias.bind(main, main._menu)}
			for nombre: String in pantallas:
				(pantallas[nombre] as Callable).call()
				await _esperar(arbol)
				var error: String = _fuera(main, "%s %d%% %s" % [nombre, tamano, str(resolucion)])
				if not error.is_empty():
					fallos.append(error)
			# Un texto de diseño de 16 px sale a 16 × escala (lo comprueba en un botón del panel abierto).
			var boton: Button = main._caja.find_children("*", "Button", true, false)[0] as Button
			if boton.get_theme_font_size(&"font_size") < roundi(DatosAccesibilidad.FUENTE_BASE * tamano / 100.0):
				fallos.append("botón a %d px con texto al %d %%" % [boton.get_theme_font_size(&"font_size"), tamano])
			main.free()
			await _esperar(arbol, 1)
	Ajustes.cambiar("tamano_texto", 100)
	if ThemeDB.get_default_theme().has_default_font_size() and ThemeDB.get_default_theme().default_font_size != DatosAccesibilidad.FUENTE_BASE:
		fallos.append("el tema no vuelve a 100 %")
	_restaurar(foto, arbol)
	return "; ".join(fallos)


func test_letra_minima_y_escala_de_overrides(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	Ajustes.cambiar("tamano_texto", 100)
	var pequena: Label = Label.new()
	pequena.add_theme_font_size_override(&"font_size", 9)
	arbol.root.add_child(pequena)
	await _esperar(arbol, 1)
	if pequena.get_theme_font_size(&"font_size") != DatosAccesibilidad.FUENTE_MINIMA:
		fallos.append("9 px no sube a %d (queda %d)" % [DatosAccesibilidad.FUENTE_MINIMA, pequena.get_theme_font_size(&"font_size")])
	Ajustes.cambiar("tamano_texto", 150)
	if pequena.get_theme_font_size(&"font_size") != 14:
		fallos.append("9 px al 150 %% da %d" % pequena.get_theme_font_size(&"font_size"))
	Ajustes.cambiar("tamano_texto", 100)
	if pequena.get_theme_font_size(&"font_size") != DatosAccesibilidad.FUENTE_MINIMA:
		fallos.append("no vuelve")
	pequena.free()
	_restaurar(foto, arbol)
	return "; ".join(fallos)


func test_daltonismo_paleta_y_filtro(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	Accesibilidad.forzar = true
	for modo: String in ["protanopia", "deuteranopia", "tritanopia"]:
		Ajustes.cambiar("daltonismo", modo)
		var paleta: Dictionary = DatosAccesibilidad.PALETAS[modo]
		if Accesibilidad.color(&"enemigo", Paleta.ENEMIGO) != paleta[&"enemigo"]:
			fallos.append("%s: enemigo sin cambiar" % modo)
		var rareza: Color = DatosRarezasArma.color(DatosRarezasArma.EPICA)
		if rareza != paleta[&"rareza_epica"]:
			fallos.append("%s: rareza épica %s" % [modo, rareza.to_html()])
		# Ningún par de rarezas con el mismo color (además del nombre en el texto).
		var vistos: Array[Color] = []
		for id: StringName in DatosRarezasArma.ORDEN:
			var tono: Color = DatosRarezasArma.color(id)
			if tono in vistos:
				fallos.append("%s: dos rarezas del mismo color" % modo)
			vistos.append(tono)
	# Filtro de corrección: se crea encima de todo con el modo del shader.
	Ajustes.cambiar("daltonismo_filtro", true)
	await _esperar(arbol, 2)
	if not Accesibilidad.filtro_visible() or Accesibilidad._filtro.layer != DatosAccesibilidad.FILTRO_CAPA or not Accesibilidad._filtro.is_inside_tree():
		fallos.append("filtro no visible")
	elif int(Accesibilidad._material.get_shader_parameter(&"modo")) != DatosAccesibilidad.FILTRO_MODO["tritanopia"]:
		fallos.append("modo del filtro")
	Ajustes.cambiar("daltonismo", "apagado")
	if Accesibilidad.filtro_visible():
		fallos.append("el filtro sigue con el modo apagado")
	_restaurar(foto, arbol)
	return "; ".join(fallos)


func test_rarezas_y_estados_no_dependen_solo_del_color(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var nombres: Array[String] = []
	for id: StringName in DatosRarezasArma.ORDEN:
		var nombre: String = DatosRarezasArma.nombre({"base": "guanteletes", "rareza": String(id), "modulos": []})
		if nombre in nombres:
			fallos.append("dos rarezas con el mismo nombre visible: %s" % nombre)
		nombres.append(nombre)
	for letra: String in ["C", "R", "E"]:
		if TranslationServer.translate("RAREZA_" + letra) == "RAREZA_" + letra:
			fallos.append("rareza de exploit %s sin texto" % letra)
	return "; ".join(fallos)


func test_reducir_destellos_pone_tope(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	Ajustes.cambiar("reducir_destellos", true)
	var tope: float = Efectos.tope_destellos()
	_restaurar(foto, arbol)
	return "" if is_equal_approx(tope, DatosAccesibilidad.DESTELLO_MAX) and DatosAccesibilidad.DESTELLO_MAX < 0.5 else "tope %s" % tope


func test_velocidad_con_camara_lenta_y_vuelta(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	Engine.time_scale = 1.0
	Ajustes.cambiar("velocidad_juego", 80)
	if not is_equal_approx(Engine.time_scale, 0.8):
		fallos.append("80 %% da %s" % Engine.time_scale)
	# La cámara lenta se aplica sobre la velocidad y, al acabar, vuelve a ella.
	Efectos.forzar = true
	if Efectos.camara_lenta(0.5, 0.05):
		if not is_equal_approx(Engine.time_scale, 0.4):
			fallos.append("lenta sobre 80 %%: %s" % Engine.time_scale)
		# Cambiar la velocidad durante la lenta mueve la escala a la que vuelve.
		Ajustes.cambiar("velocidad_juego", 90)
		Efectos.restaurar_lenta()
		if not is_equal_approx(Engine.time_scale, 0.9):
			fallos.append("tras la lenta: %s" % Engine.time_scale)
	Efectos.forzar = false
	Ajustes.cambiar("velocidad_juego", 100)
	if not is_equal_approx(Engine.time_scale, 1.0):
		fallos.append("100 %% no restaura: %s" % Engine.time_scale)
	_restaurar(foto, arbol)
	return "; ".join(fallos)


func test_asistido_reduce_dano_y_marca_record(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	for reduccion: int in [30, 50]:
		Ajustes.cambiar("asistido_dano", reduccion)
		Ajustes.cambiar("asistido_invulnerable", true)
		var estadisticas: Estadisticas = Estadisticas.new({&"invulnerabilidad": DatosCombate.INVULNERABILIDAD_JUGADOR, &"vida_max": 100.0})
		Juego.partida = {"clase": "rompehielos"}
		if not Accesibilidad.aplicar_asistencia(estadisticas):
			fallos.append("asistencia no activa")
		var salud: Salud = Salud.new(estadisticas)
		var recibido: float = salud.recibir(Golpe.new(10.0))
		if not is_equal_approx(recibido, 10.0 * (1.0 - reduccion / 100.0)):
			fallos.append("-%d %%: recibió %s" % [reduccion, recibido])
		if not is_equal_approx(estadisticas.obtener(&"invulnerabilidad"), DatosCombate.INVULNERABILIDAD_JUGADOR + DatosAccesibilidad.ASISTIDO_INVULNERABILIDAD):
			fallos.append("invulnerabilidad %s" % estadisticas.obtener(&"invulnerabilidad"))
		if not bool(Juego.partida.get("asistido", false)):
			fallos.append("partida sin marcar")
	# El récord del Arcade lo dice; uno normal no.
	var partida: Dictionary = Juego.datos_iniciales(&"rompehielos", 7)
	partida["arcade"] = {"modo": String(DatosArcade.INFINITO), "oleada": 4}
	var normal: Dictionary = RecordsArcade.crear_fila(partida, Guardado.historia, 100)
	partida["asistido"] = true
	var asistida: Dictionary = RecordsArcade.crear_fila(partida, Guardado.historia, 100)
	if normal.has("asistido") or not bool(asistida.get("asistido", false)):
		fallos.append("fila del récord")
	if RecordsArcade.texto_fila(1, normal).contains(TranslationServer.translate("ARCADE_ASISTIDO")) or not RecordsArcade.texto_fila(1, asistida).contains(TranslationServer.translate("ARCADE_ASISTIDO")):
		fallos.append("texto del récord")
	# Sin ayudas se quita todo (fuente propia).
	Ajustes.cambiar("asistido_dano", 0)
	Ajustes.cambiar("asistido_invulnerable", false)
	var limpia: Estadisticas = Estadisticas.new({})
	limpia.modificar(DatosAccesibilidad.FUENTE_ASISTIDO, &"dano_recibido", 0.0, 0.5)
	Accesibilidad.aplicar_asistencia(limpia)
	if not is_equal_approx(limpia.obtener(&"dano_recibido"), 1.0):
		fallos.append("no se quita la asistencia")
	_restaurar(foto, arbol)
	return "; ".join(fallos)


func test_contraste_alto_y_subtitulos(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	var tema: Theme = ThemeDB.get_default_theme()
	var previo: StyleBox = tema.get_stylebox(&"focus", &"Button")
	Ajustes.cambiar("contraste_alto", true)
	var foco: StyleBox = tema.get_stylebox(&"focus", &"Button")
	if not foco is StyleBoxFlat or (foco as StyleBoxFlat).border_width_left < DatosAccesibilidad.CONTRASTE_BORDE:
		fallos.append("foco sin borde grueso")
	Ajustes.cambiar("contraste_alto", false)
	if tema.get_stylebox(&"focus", &"Button") != previo:
		fallos.append("el foco no vuelve")
	Ajustes.cambiar("subtitulos_fondo", true)
	Ajustes.cambiar("subtitulos_tamano", 150)
	var linea: Label = Label.new()
	linea.add_theme_font_size_override(&"font_size", 20)
	if not Accesibilidad.estilo_subtitulo(linea) or linea.get_theme_font_size(&"font_size") != 30 or not linea.get_theme_stylebox(&"normal") is StyleBoxFlat:
		fallos.append("subtítulo sin fondo ni tamaño")
	linea.free()
	_restaurar(foto, arbol)
	return "; ".join(fallos)


func test_seccion_navegable_y_guarda(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await _esperar(arbol)
	PanelOpciones.abrir(main, main._menu)
	var fallos: PackedStringArray = []
	var boton: Button = null
	for nodo: Node in main._caja.get_children():
		if nodo is Button and (nodo as Button).text == main.tr("OPCIONES_ACCESIBILIDAD"):
			boton = nodo
	if boton == null:
		fallos.append("sin botón Accesibilidad en la raíz")
	else:
		boton.pressed.emit()
		await _esperar(arbol)
		var foco: Control = main.get_viewport().gui_get_focus_owner()
		if foco == null or not main._panel.is_ancestor_of(foco):
			fallos.append("sin foco al abrir")
		var enfocables: int = 0
		for nodo: Node in main._panel.find_children("*", "Control", true, false):
			enfocables += int((nodo as Control).focus_mode == Control.FOCUS_ALL)
		if enfocables < 15:
			fallos.append("solo %d controles" % enfocables)
		if not main._atras_panel.is_valid():
			fallos.append("sin Atrás")
	main.free()
	_restaurar(foto, arbol)
	return "; ".join(fallos)


func test_sin_inversion_y_repetir_tutorial_de_armas(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	var historia: Dictionary = Guardado.historia.duplicate(true)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	if Guardado.nuevo()["ajustes"].get("sin_inversion", true) != false:
		fallos.append("sin_inversion de serie")
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await _esperar(arbol)
	PanelOpciones.accesibilidad(main)
	await _esperar(arbol)
	var casilla: CheckButton = null
	var repetir: Button = null
	for nodo: Node in main._caja.find_children("*", "", true, false):
		if nodo is Label and (nodo as Label).text == main.tr("OPCION_SIN_INVERSION"):
			casilla = (nodo.get_parent() as Node).find_children("*", "CheckButton", false, false)[0] as CheckButton
		if nodo is Button and not nodo is CheckButton and not nodo is OptionButton and (nodo as Button).text == main.tr("OPCION_REPETIR_TUTORIAL_ARMAS"):
			repetir = nodo
	if casilla == null:
		fallos.append("sin la casilla")
	else:
		casilla.button_pressed = true
		if not bool(Ajustes.valores.get("sin_inversion", false)):
			fallos.append("la casilla no guarda")
	if repetir == null:
		fallos.append("sin el botón de repetir")
	else:
		Guardado.historia["tutorial_armas"] = true
		repetir.pressed.emit()
		if bool(Guardado.historia.get("tutorial_armas", true)) or not bool(Guardado.historia.get("tutorial_armas_repetir", false)):
			fallos.append("no deja el tutorial pendiente")
	main.free()
	Guardado.historia = historia
	_restaurar(foto, arbol)
	return "; ".join(fallos)
