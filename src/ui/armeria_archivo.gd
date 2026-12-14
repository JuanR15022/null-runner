class_name ArmeriaArchivo
extends RefCounted

## V2.2 (pedido 8 de Juan): la Armería del Archivo en rejilla. Arriba, el contador de armas descubiertas (x/y) y la tabla
## única de «de dónde sale cada rareza» (DatosRarezasArma.FUENTES); un filtro por tipo de arma; la rejilla con todas las
## armas (las descubiertas con su icono; las que faltan en silueta) y, al enfocar o pasar el ratón por una, su tarjeta
## (TarjetaArma, con «cómo se consigue») o, si falta, una pista. Se navega con teclado, ratón y mando.
## El descubrimiento es `historia.armeria_vista` (se marca al recoger, comprar o ver caer un arma; no en el modo prueba).

const COLUMNAS: int = 6
const LADO: float = 44.0
const ANCHO_REJILLA: float = 300.0
const SILUETA: Color = Color(0.0, 0.0, 0.0, 0.85)

## Filtro por tipo (vacío = todas). Se recuerda mientras el Archivo esté abierto.
static var filtro: StringName = &""


## Armas que salen en la Armería con el filtro: todas las de clase y de botín.
static func armas(tipo: StringName = &"") -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in DatosArmasBotin.todas():
		if tipo == &"" or DatosArmasBotin.tipo_de(id) == tipo:
			lista.append(id)
	return lista


static func descubierta(historia: Dictionary, id: StringName) -> bool:
	return String(id) in historia.get("armeria_vista", [])


## [descubiertas, total] de las armas (sin filtro).
static func contador(historia: Dictionary) -> Array[int]:
	var todas: Array[StringName] = armas()
	var vistas: int = 0
	for id: StringName in todas:
		vistas += int(descubierta(historia, id))
	return [vistas, todas.size()]


## Una línea por fuente: «Cofre de tesoro: común – rara» (+ «legendaria 12 %» si la hay).
static func lineas_fuentes() -> Array[String]:
	var lineas: Array[String] = []
	for fuente: StringName in DatosRarezasArma.FUENTES_ARCHIVO:
		var fila: Dictionary = DatosRarezasArma.FUENTES[fuente]
		var minima: String = TranslationServer.translate("RAREZA_" + String(fila["minima"]).to_upper())
		var maxima: StringName = fila["maxima"]
		var tramo: String = minima
		var hasta: StringName = maxima if float(fila["legendaria"]) <= 0.0 else DatosRarezasArma.EPICA
		if hasta != StringName(fila["minima"]) and DatosRarezasArma.orden(hasta) > DatosRarezasArma.orden(StringName(fila["minima"])):
			tramo += " – " + TranslationServer.translate("RAREZA_" + String(hasta).to_upper())
		if float(fila["legendaria"]) > 0.0:
			tramo += " · " + TranslationServer.translate("ARMERIA_LEGENDARIA_PROB") % roundi(float(fila["legendaria"]) * 100.0)
		var linea: String = "%s: %s" % [TranslationServer.translate(String(fila["texto"])), tramo]
		if float(fila["prob"]) < 1.0:
			linea += " (" + TranslationServer.translate("ARMERIA_A_VECES") % roundi(float(fila["prob"]) * 100.0) + ")"
		lineas.append(linea)
	return lineas


## Pista de un arma que falta: su tipo y cómo se consigue (sin el nombre).
static func pista(id: StringName) -> String:
	return TranslationServer.translate("ARMERIA_PISTA") % [TarjetaArma.texto_tipo(id), TarjetaArma.texto_como(id)]


## Construye la Armería dentro de `lista` (la caja desplazable del Archivo).
static func construir(pantalla: PantallaPrincipal, lista: VBoxContainer, historia: Dictionary) -> void:
	var cuenta: Array[int] = contador(historia)
	var total: Label = _texto(lista, TranslationServer.translate("ARMERIA_CONTADOR") % [cuenta[0], cuenta[1]], 16, Paleta.XP)
	total.name = "Contador"
	_texto(lista, TranslationServer.translate("ARMERIA_FUENTES_TITULO"), 14, Paleta.JUGADOR)
	for linea: String in lineas_fuentes():
		_texto(lista, "· " + linea, 12, Paleta.TINTA)
	# Filtro por tipo.
	var filtros: HFlowContainer = HFlowContainer.new()
	filtros.name = "Filtros"
	lista.add_child(filtros)
	var tipos: Array[StringName] = [&""]
	for tipo: StringName in DatosArmasBotin.TIPOS:
		if not armas(tipo).is_empty():
			tipos.append(tipo)
	for tipo: StringName in tipos:
		var rotulo: String = TranslationServer.translate("ARMERIA_FILTRO_TODAS") if tipo == &"" else TranslationServer.translate("TIPO_ARMA_" + String(tipo).to_upper())
		var boton: Button = pantalla._boton(rotulo, func() -> void:
			filtro = tipo
			Sonido.sfx(&"pagina")
			PanelesHub.archivo(pantalla, "armeria"), tipo != filtro, filtros)
		boton.set_meta(&"tipo", tipo)
	# Rejilla y detalle.
	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 12)
	lista.add_child(cuerpo)
	var rejilla: GridContainer = GridContainer.new()
	rejilla.name = "Rejilla"
	rejilla.columns = COLUMNAS
	rejilla.custom_minimum_size.x = ANCHO_REJILLA
	rejilla.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cuerpo.add_child(rejilla)
	var detalle: VBoxContainer = VBoxContainer.new()
	detalle.name = "Detalle"
	detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(detalle)
	var primera: bool = true
	for id: StringName in armas(filtro):
		var vista: bool = descubierta(historia, id)
		var celda: Button = Button.new()
		celda.custom_minimum_size = Vector2.ONE * LADO
		celda.icon = Arte.icono(id, 32, "armas")
		celda.expand_icon = true
		celda.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		celda.set_meta(&"arma", id)
		celda.set_meta(&"vista", vista)
		celda.tooltip_text = TranslationServer.translate("ARMA_" + String(id).to_upper()) if vista else "???"
		if not vista:
			for clave: String in ["icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_disabled_color"]:
				celda.add_theme_color_override(clave, SILUETA)
		if celda.icon == null:
			celda.text = "?" if not vista else TranslationServer.translate("ARMA_" + String(id).to_upper()).left(3)
		rejilla.add_child(celda)
		var mostrar: Callable = func() -> void: _mostrar(detalle, id, vista)
		celda.focus_entered.connect(mostrar)
		celda.mouse_entered.connect(mostrar)
		celda.pressed.connect(mostrar)
		AnimacionUI.conectar_boton(celda)
		if primera:
			primera = false
			_mostrar(detalle, id, vista)


## Enseña en `detalle` la tarjeta del arma (común, sin comparar, con «cómo se consigue») o la pista si falta.
static func _mostrar(detalle: VBoxContainer, id: StringName, vista: bool) -> void:
	if not is_instance_valid(detalle):
		return
	for hijo: Node in detalle.get_children():
		hijo.queue_free()
	if vista:
		var tarjeta: TarjetaArma = TarjetaArma.crear({"base": String(id), "rareza": String(DatosRarezasArma.COMUN), "modulos": [], "legendario": ""}, {}, &"", &"", true)
		tarjeta.como = TarjetaArma.texto_como(id)
		tarjeta.name = "Tarjeta"
		detalle.add_child(tarjeta)
		return
	var falta: Label = _texto(detalle, "???", 18, Color(Paleta.TINTA, 0.6))
	falta.name = "Falta"
	_texto(detalle, pista(id), 13, Color(Paleta.BITS, 0.9)).custom_minimum_size.x = TarjetaArma.ANCHO_COMPACTO


static func _texto(padre: Node, texto: String, tamano: int, color: Color) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	padre.add_child(etiqueta)
	return etiqueta
