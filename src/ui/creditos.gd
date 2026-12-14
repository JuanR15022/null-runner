class_name PanelCreditos
extends RefCounted

## V2.2 (listo para Steam): pantalla de Créditos del menú principal, desplazable con ratón, teclado y los dos sticks,
## con su subpantalla de Licencias (texto de licencia de Godot y de sus bibliotecas, sacado del propio motor) y la
## versión visible. Reutiliza las líneas de créditos de siempre (DatosDialogos.CREDITOS y CREDITOS_MENU, las mismas de
## la cinemática del final, que sigue igual y se puede ver desde aquí).

## Secciones: [título, cuerpo]. El uso de IA se declara con claridad (Steam lo pide en la encuesta de contenido).
const SECCIONES: Array[Array] = [
	["CRED_DIRECCION_T", "CRED_DIRECCION"],
	["CRED_IA_T", "CRED_IA"],
	["CRED_ARTE_T", "CREDITOS_ARTE"],
	["CRED_AUDIO_T", "CREDITOS_AUDIO"],
	["CRED_LETRA_T", "CRED_LETRA"],
	["CRED_MOTOR_T", "CRED_MOTOR"],
	["CRED_GRACIAS_T", "CRED_GRACIAS"],
]


## Versión visible, con prefijo «v» (application/config/version).
static func version() -> String:
	return "v" + String(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## Versión en la esquina inferior derecha del menú principal (no es enfocable ni recibe el ratón).
static func etiqueta_version(padre: Control) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.name = "Version"
	etiqueta.text = version()
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	etiqueta.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.55))
	etiqueta.add_theme_color_override("font_outline_color", Paleta.FONDO)
	etiqueta.add_theme_constant_override("outline_size", 4)
	padre.add_child(etiqueta)
	etiqueta.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	etiqueta.offset_left = -DatosPlataforma.CREDITOS_VERSION.x
	etiqueta.offset_top = -DatosPlataforma.CREDITOS_VERSION.y
	etiqueta.offset_right = -DatosArte.HUD_MARGEN
	etiqueta.offset_bottom = -DatosArte.HUD_MARGEN * 0.5
	return etiqueta


## Pantalla de créditos. `volver` es a dónde regresa (el menú principal).
static func abrir(pantalla: PantallaPrincipal, volver: Callable) -> void:
	pantalla._abrir(pantalla.tr("CREDITOS_TITULO"))
	pantalla._atras_panel = volver
	var lista: VBoxContainer = _desplazable(pantalla)
	# Las líneas de siempre (las de la cinemática) van primero.
	for clave: String in DatosDialogos.CREDITOS:
		if clave != "CREDITOS_TITULO":
			_texto(lista, pantalla.tr(clave), Paleta.TINTA, true)
	for seccion: Array in SECCIONES:
		_texto(lista, pantalla.tr(String(seccion[0])), Paleta.JUGADOR, false)
		_texto(lista, pantalla.tr(String(seccion[1])), Paleta.TINTA, false)
	_texto(lista, version(), Paleta.BORDE.lerp(Paleta.TINTA, 0.6), true)
	pantalla._boton(pantalla.tr("CREDITOS_LICENCIAS"), licencias.bind(pantalla, volver))
	pantalla._boton(pantalla.tr("CREDITOS_VER_CINE"), func() -> void:
		pantalla._reproducir(GuionesCine.creditos_menu(), abrir.bind(pantalla, volver)))
	pantalla._boton(pantalla.tr("VOLVER"), volver)


## Licencias: la del motor (Engine.get_license_text) y la lista de componentes de terceros que trae Godot.
static func licencias(pantalla: PantallaPrincipal, volver: Callable) -> void:
	pantalla._abrir(pantalla.tr("CREDITOS_LICENCIAS"))
	pantalla._atras_panel = abrir.bind(pantalla, volver)
	var lista: VBoxContainer = _desplazable(pantalla)
	_texto(lista, pantalla.tr("LICENCIAS_INTRO"), Paleta.TINTA, false)
	_texto(lista, "Godot Engine", Paleta.JUGADOR, false)
	# Un párrafo enfocable por trozo: la cruceta y el stick izquierdo bajan por el texto y la lista lo sigue.
	for parrafo: String in Engine.get_license_text().split("\n\n", false):
		_texto(lista, parrafo.strip_edges(), Paleta.TINTA, false)
	_texto(lista, pantalla.tr("LICENCIAS_TERCEROS"), Paleta.JUGADOR, false)
	for linea: String in texto_terceros().split("\n", false):
		_texto(lista, linea, Paleta.BORDE.lerp(Paleta.TINTA, 0.75), false)
	pantalla._boton(pantalla.tr("VOLVER"), abrir.bind(pantalla, volver))


## Componentes de terceros del motor con su licencia («FreeType — FTL / GPL-2.0»...), uno por línea.
static func texto_terceros() -> String:
	var lineas: PackedStringArray = []
	for componente: Dictionary in Engine.get_copyright_info():
		var licencias_parte: PackedStringArray = []
		for parte: Dictionary in componente.get("parts", []):
			var licencia: String = String(parte.get("license", ""))
			if not licencia.is_empty() and not licencia in licencias_parte:
				licencias_parte.append(licencia)
		lineas.append("%s — %s" % [String(componente.get("name", "")), ", ".join(licencias_parte)])
	return "\n".join(lineas)


static func _desplazable(pantalla: PantallaPrincipal) -> VBoxContainer:
	var desplazable: ScrollContainer = ScrollContainer.new()
	desplazable.custom_minimum_size = DatosPlataforma.CREDITOS_LISTA
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.follow_focus = true
	DesplazadorStick.instalar(desplazable)
	pantalla._caja.add_child(desplazable)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	desplazable.add_child(lista)
	return lista


## Párrafo enfocable (así la cruceta y el stick izquierdo bajan por el texto y el desplazable lo sigue).
static func _texto(lista: VBoxContainer, texto: String, color: Color, centrado: bool) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = DatosPlataforma.CREDITOS_LISTA.x - 24.0
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centrado else HORIZONTAL_ALIGNMENT_LEFT
	etiqueta.add_theme_color_override("font_color", color)
	lista.add_child(Tema.foco_visible(etiqueta))
	return etiqueta
