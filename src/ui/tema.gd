class_name Tema
extends RefCounted

## Interfaz con el arte (fase 4): paneles y botones 9-patch del manifiesto, tipografía monoespaciada del sistema
## (SystemFont con respaldo a la de Godot) y colores de la paleta. Se aplica al tema por defecto, así que vale para
## todos los Control del juego sin tocar cada pantalla. Si una pieza no carga se queda el estilo de Godot.

static var _aplicado: bool = false
static var _fuente: Font


## Fuente monoespaciada del sistema (Cascadia/Consolas/DejaVu...) que cae a la de Godot si no hay ninguna.
static func fuente() -> Font:
	if _fuente != null:
		return _fuente
	if not Arte.graficos():
		_fuente = ThemeDB.fallback_font
		return _fuente
	var sistema: SystemFont = SystemFont.new()
	sistema.font_names = DatosArte.FUENTES_MONO
	sistema.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sistema.fallbacks = [ThemeDB.fallback_font]
	_fuente = sistema
	return _fuente


## Pulido v2.2: marca `boton` como la pestaña activa de una fila (va deshabilitada porque ya estás en ella). El estilo
## de «deshabilitado» del tema la dejaba apagada y la enfocada parecía la activa: aquí va rellena, con tinta oscura.
static func pestana_activa(boton: Button) -> void:
	var base: StyleBox = boton.get_theme_stylebox(&"normal")
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = DatosArte.PESTANA_ACTIVA_FONDO
	estilo.set_corner_radius_all(DatosArte.PESTANA_ACTIVA_RADIO)
	for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		estilo.set_content_margin(lado, base.get_margin(lado) if base != null else DatosArte.PESTANA_ACTIVA_MARGEN)
	boton.add_theme_stylebox_override(&"disabled", estilo)
	boton.add_theme_color_override(&"font_disabled_color", DatosArte.PESTANA_ACTIVA_TINTA)
	boton.set_meta(&"pestana_activa", true)


## Aplica el tema (una vez). Devuelve cuántas piezas de arte se usaron (0 = todo con el estilo de Godot).
static func aplicar(tema: Theme = null) -> int:
	if tema == null:
		if _aplicado:
			return 0
		_aplicado = true
		tema = ThemeDB.get_default_theme()
	var usadas: int = 0
	var panel: StyleBoxTexture = Arte.estilo(&"panel_normal")
	if panel != null:
		for tipo: StringName in [&"PanelContainer", &"Panel", &"PopupPanel"]:
			tema.set_stylebox(&"panel", tipo, panel)
		usadas += 1
	var estados: Dictionary[StringName, StringName] = {&"normal": &"boton_normal", &"hover": &"boton_foco", &"focus": &"boton_foco",
		&"pressed": &"boton_pulsado", &"disabled": &"boton_normal", &"hover_pressed": &"boton_pulsado"}
	for estado: StringName in estados:
		var estilo: StyleBoxTexture = Arte.estilo(estados[estado])
		if estilo == null:
			continue
		if estado == &"disabled":
			estilo = estilo.duplicate() as StyleBoxTexture
			estilo.modulate_color = Color(1, 1, 1, 0.45)
		tema.set_stylebox(estado, &"Button", estilo)
		usadas += 1
	tema.set_color(&"font_color", &"Button", Paleta.TINTA)
	tema.set_color(&"font_hover_color", &"Button", Color("#a8fbff"))
	tema.set_color(&"font_focus_color", &"Button", Color("#a8fbff"))
	tema.set_color(&"font_pressed_color", &"Button", Paleta.JUGADOR)
	tema.set_color(&"font_color", &"Label", Paleta.TINTA)
	if Arte.graficos():
		tema.default_font = fuente()
	return usadas


## Texto enfocable (Archivo, Build) con el foco a la vista (B-026): un Label con FOCUS_ALL no dibuja foco en Godot, así
## que al recibirlo se le pone un recuadro del color del jugador y al perderlo se quita. Devuelve la misma etiqueta.
static func foco_visible(etiqueta: Label) -> Label:
	etiqueta.focus_mode = Control.FOCUS_ALL
	var recuadro: StyleBoxFlat = StyleBoxFlat.new()
	recuadro.bg_color = Color(Paleta.JUGADOR, 0.12)
	recuadro.border_color = Paleta.JUGADOR
	recuadro.set_border_width_all(2)
	recuadro.set_content_margin_all(4.0)
	var reposo: StyleBoxEmpty = StyleBoxEmpty.new()
	reposo.set_content_margin_all(4.0)
	etiqueta.add_theme_stylebox_override(&"normal", reposo)
	etiqueta.focus_entered.connect(func() -> void: etiqueta.add_theme_stylebox_override(&"normal", recuadro))
	etiqueta.focus_exited.connect(func() -> void: etiqueta.add_theme_stylebox_override(&"normal", reposo))
	return etiqueta


## ¿Dibuja ahora el texto su recuadro de foco? (las pruebas lo consultan).
static func foco_dibujado(etiqueta: Label) -> bool:
	return etiqueta.get_theme_stylebox(&"normal") is StyleBoxFlat


## Estilo de una tarjeta de exploit por rareza ("C", "R", "E"); null si no carga.
static func tarjeta(rareza: String) -> StyleBoxTexture:
	var id: StringName = {"C": &"tarjeta_comun", "R": &"tarjeta_raro", "E": &"tarjeta_epico"}.get(rareza, &"tarjeta_comun")
	# Fase 6: la tarjeta ya no se estira a lo ancho (el hueco del icono y los adornos salían deformados dentro).
	return Arte.estilo_tarjeta(id)


## Icono de la tecla, botón o ratón de una acción según el último dispositivo usado. {"textura": Texture2D, "letra": String}.
static func control(accion: StringName, mando: bool) -> Dictionary:
	var familia: StringName = TipoMando.familia_iconos(ControlHumano.tipo_mando) if mando else DatosControles.TIPO_TECLADO
	return Controles.icono_de(accion, familia)


## Retícula del manifiesto como cursor del ratón (escalada para que se vea a 1280×720). Solo con pantalla.
static func poner_reticula() -> void:
	var reticula: Texture2D = Arte.ui(&"reticula")
	if reticula == null or not Arte.graficos():
		return
	var imagen: Image = reticula.get_image()
	if imagen == null:
		return
	imagen.resize(imagen.get_width() * DatosArte.RETICULA_ESCALA, imagen.get_height() * DatosArte.RETICULA_ESCALA, Image.INTERPOLATE_NEAREST)
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(imagen), Input.CURSOR_ARROW, Vector2(imagen.get_size()) * 0.5)


# --- V2.2 (accesibilidad): tamaño de texto, letra mínima, contraste alto y paneles que caben en pantalla ---

## Escala del texto vigente (1 = 100 %) y contraste alto.
static var escala_texto: float = 1.0
static var contraste_alto: bool = false
static var _vigilando: bool = false
## Valores del tema antes de tocarlos (se restauran al volver a 100 % / contraste normal).
static var _originales: Dictionary = {}
const _META_LETRA: StringName = &"tema_letra"
const _PROPIEDADES_LETRA: Array[StringName] = [&"font_size", &"normal_font_size", &"bold_font_size", &"italics_font_size", &"mono_font_size"]


## Tamaño de letra para un tamaño de diseño: escalado y nunca por debajo de DatosAccesibilidad.FUENTE_MINIMA.
static func tamano_letra(base: int) -> int:
	return maxi(DatosAccesibilidad.FUENTE_MINIMA, roundi(float(base) * escala_texto))


## Fija la escala del texto y el contraste: cambia el tema global y reajusta lo que ya está en pantalla; lo que se crea
## después se ajusta al entrar en el árbol (también sube a la letra mínima los textos de menos de 12 px).
static func fijar_texto(escala: float, contraste: bool) -> void:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol != null and not _vigilando:
		_vigilando = true
		arbol.node_added.connect(_nodo_nuevo)
	var cambio: bool = not is_equal_approx(escala, escala_texto) or contraste != contraste_alto
	escala_texto = clampf(escala, 0.5, 2.0)
	contraste_alto = contraste
	if not cambio:
		return
	var tema: Theme = ThemeDB.get_default_theme()
	if not _originales.has("letra"):
		_originales["letra"] = tema.default_font_size if tema.has_default_font_size() else -1
	if is_equal_approx(escala_texto, 1.0) and int(_originales["letra"]) < 0:
		tema.default_font_size = -1
	else:
		var base: int = int(_originales["letra"]) if int(_originales["letra"]) > 0 else DatosAccesibilidad.FUENTE_BASE
		tema.default_font_size = roundi(float(base) * escala_texto)
	_aplicar_contraste(tema)
	if arbol != null:
		for nodo: Node in arbol.root.find_children("*", "Control", true, false):
			ajustar_letra(nodo)


static func _nodo_nuevo(nodo: Node) -> void:
	if nodo is Label or nodo is Button or nodo is RichTextLabel or nodo is LineEdit:
		ajustar_letra.call_deferred(nodo)


## Escala los tamaños de letra propios (overrides) de un control según `escala_texto`, con la letra mínima.
static func ajustar_letra(objeto: Variant) -> void:
	# Sin tipo: la llamada diferida puede llegar con el nodo ya liberado.
	if not is_instance_valid(objeto) or not objeto is Control:
		return
	var elemento: Control = objeto
	var guardado: Dictionary = elemento.get_meta(_META_LETRA, {})
	for propiedad: StringName in _PROPIEDADES_LETRA:
		if not elemento.has_theme_font_size_override(propiedad):
			continue
		var actual: int = elemento.get_theme_font_size(propiedad)
		var fila: Array = guardado.get(propiedad, [])
		# Si el código cambió el tamaño después, el nuevo es el de diseño.
		var base: int = int(fila[0]) if fila.size() == 2 and int(fila[1]) == actual else actual
		var nuevo: int = tamano_letra(base)
		guardado[propiedad] = [base, nuevo]
		if nuevo != actual:
			elemento.add_theme_font_size_override(propiedad, nuevo)
	if not guardado.is_empty():
		elemento.set_meta(_META_LETRA, guardado)


## Contraste alto: foco blanco y grueso en botones y casillas, paneles casi negros con borde claro y texto blanco.
static func _aplicar_contraste(tema: Theme) -> void:
	var piezas: Array[Array] = [[&"focus", &"Button"], [&"focus", &"CheckButton"], [&"focus", &"OptionButton"], [&"focus", &"HSlider"],
		[&"panel", &"PanelContainer"]]
	var colores: Array[Array] = [[&"font_color", &"Label"], [&"font_color", &"Button"], [&"font_focus_color", &"Button"]]
	if not _originales.has("piezas"):
		var copia: Dictionary = {}
		for pieza: Array in piezas:
			copia[pieza] = tema.get_stylebox(pieza[0], pieza[1]) if tema.has_stylebox(pieza[0], pieza[1]) else null
		_originales["piezas"] = copia
		var copia_colores: Dictionary = {}
		for color: Array in colores:
			copia_colores[color] = tema.get_color(color[0], color[1]) if tema.has_color(color[0], color[1]) else null
		_originales["colores"] = copia_colores
	for pieza: Array in piezas:
		var original: Variant = _originales["piezas"][pieza]
		if contraste_alto:
			var borde: StyleBoxFlat = StyleBoxFlat.new()
			if pieza[0] == &"panel":
				borde.bg_color = DatosAccesibilidad.CONTRASTE_FONDO
				borde.border_color = DatosAccesibilidad.CONTRASTE_FOCO
				borde.set_border_width_all(2)
				borde.set_content_margin_all(12.0)
			else:
				borde.draw_center = false
				borde.border_color = DatosAccesibilidad.CONTRASTE_FOCO
				borde.set_border_width_all(DatosAccesibilidad.CONTRASTE_BORDE)
				borde.set_expand_margin_all(2.0)
			tema.set_stylebox(pieza[0], pieza[1], borde)
		elif original is StyleBox:
			tema.set_stylebox(pieza[0], pieza[1], original as StyleBox)
		elif tema.has_stylebox(pieza[0], pieza[1]):
			tema.clear_stylebox(pieza[0], pieza[1])
	for color: Array in colores:
		var previo: Variant = _originales["colores"][color]
		if contraste_alto:
			tema.set_color(color[0], color[1], DatosAccesibilidad.CONTRASTE_TEXTO)
		elif previo is Color:
			tema.set_color(color[0], color[1], previo as Color)
		elif tema.has_color(color[0], color[1]):
			tema.clear_color(color[0], color[1])


## Un panel centrado (`contenido` dentro del contenedor a pantalla completa `marco`) que no cabe en la pantalla se encoge
## hasta caber (texto grande, 1280x800...). Con espacio de sobra se queda a escala 1.
static func encajar(marco: Control, contenido: Control) -> void:
	if not is_instance_valid(marco) or not is_instance_valid(contenido):
		return
	contenido.resized.connect(_pedir_encaje.bind(marco, contenido))
	marco.resized.connect(_pedir_encaje.bind(marco, contenido))


## Tras el cambio de tamaño el contenedor aún no ha recolocado al contenido: se mide al final del fotograma.
static func _pedir_encaje(marco: Control, contenido: Control) -> void:
	_encajar.call_deferred(marco, contenido)


static func _encajar(marco: Variant, contenido: Variant) -> void:
	if not is_instance_valid(marco) or not is_instance_valid(contenido) or not (marco as Control).is_inside_tree():
		return
	_encajar_ya(marco as Control, contenido as Control)


static func _encajar_ya(marco: Control, contenido: Control) -> void:
	var pantalla: Vector2 = marco.get_viewport_rect().size
	# Un marco a pantalla completa que creció con un contenido que luego encogió vuelve al tamaño de la pantalla.
	if marco.size.x > pantalla.x + 0.5 or marco.size.y > pantalla.y + 0.5:
		marco.scale = Vector2.ONE
		marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vista: Vector2 = pantalla * DatosAccesibilidad.MARGEN_ENCAJE
	var tam: Vector2 = contenido.size
	var escala: float = 1.0
	if tam.x > 0.0 and tam.y > 0.0:
		escala = minf(1.0, minf(vista.x / tam.x, vista.y / tam.y))
	# El marco crece con un contenido más grande que la pantalla: se escala sobre el centro del contenido y ese centro
	# se lleva al de la pantalla (con escala 1 y contenido que cabe, todo queda como estaba).
	var centro: Vector2 = contenido.position + tam * 0.5
	marco.pivot_offset = centro
	marco.position = pantalla * 0.5 - centro if escala < 1.0 else Vector2.ZERO
	marco.scale = Vector2.ONE * escala


## Rectángulo real (con escalas) de un control en la pantalla.
static func rect_real(elemento: Control) -> Rect2:
	return elemento.get_global_transform() * Rect2(Vector2.ZERO, elemento.size)
