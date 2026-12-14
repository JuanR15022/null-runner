class_name ComparacionArmas
extends PanelContainer

## V2-pulido: panel de comparación de armas en columnas (equipada ↔ encontrada): nombre, rareza, daño, cadencia,
## módulos con su icono y descripción y efecto legendario. Lo abre el Dialogo encima de su caja cuando un paso de
## opciones trae "comparar": [equipada, nueva]. Se navega con las opciones (teclado, ratón y mando): la columna del
## arma con la que te quedarías con la opción enfocada se resalta (`resaltar`).

const EQUIPADA: int = 0
const NUEVA: int = 1
## Opacidad de la columna que no se resalta.
const ALFA_APAGADA: float = 0.5

var equipada: Dictionary = {}
var nueva: Dictionary = {}
## Columna resaltada (EQUIPADA, NUEVA o -1).
var resaltada: int = -1
## Celdas de cada columna (para resaltar) y la cabecera de cada una.
var _celdas: Array[Array] = [[], []]


static func crear(arma_equipada: Dictionary, arma_nueva: Dictionary) -> ComparacionArmas:
	var panel: ComparacionArmas = ComparacionArmas.new()
	panel.equipada = arma_equipada.duplicate(true)
	panel.nueva = arma_nueva.duplicate(true)
	return panel


## Daño por golpe del arma (base × rareza) y cadencia (ataques por segundo).
static func dano(arma: Dictionary) -> float:
	var base: Dictionary = DatosArmas.ARMAS.get(StringName(arma.get("base", "")), {})
	return snappedf(float(base.get("dano", 0.0)) * DatosRarezasArma.multiplicador(StringName(arma.get("rareza", "comun"))), 0.1)


static func cadencia(arma: Dictionary) -> float:
	return float(DatosArmas.ARMAS.get(StringName(arma.get("base", "")), {}).get("cadencia", 0.0))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var marco: StyleBoxTexture = Arte.estilo(&"panel_destacado")
	if marco != null:
		add_theme_stylebox_override("panel", marco)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_left = -DatosArte.COMPARACION_ANCHO * 0.5
	offset_right = DatosArte.COMPARACION_ANCHO * 0.5
	offset_top = DatosArte.COMPARACION_ARRIBA
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 8)
	add_child(caja)
	var titulo: Label = _texto(caja, tr("COMPARAR_TITULO"), 18, Paleta.JUGADOR)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rejilla: GridContainer = GridContainer.new()
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", DatosArte.COMPARACION_SEPARACION)
	rejilla.add_theme_constant_override("v_separation", 6)
	caja.add_child(rejilla)
	var ancho: float = (DatosArte.COMPARACION_ANCHO - 160.0 - DatosArte.COMPARACION_SEPARACION * 2.0) * 0.5
	# Cabeceras.
	_texto(rejilla, "", 14, Paleta.TINTA)
	for lado: int in [EQUIPADA, NUEVA]:
		var cabecera: Label = _texto(rejilla, tr("COMPARAR_EQUIPADA" if lado == EQUIPADA else "COMPARAR_NUEVA"), 15, Paleta.JUGADOR if lado == EQUIPADA else Paleta.XP, ancho)
		_celdas[lado].append(cabecera)
	var armas: Array[Dictionary] = [equipada, nueva]
	# Nombre (en el color de su rareza) y rareza.
	_fila(rejilla, "COMPARAR_ARMA", func(arma: Dictionary, _lado: int) -> Control:
		return _texto(null, DatosRarezasArma.nombre(arma), 15, DatosRarezasArma.color(StringName(arma.get("rareza", "comun"))), ancho))
	_fila(rejilla, "COMPARAR_RAREZA", func(arma: Dictionary, _lado: int) -> Control:
		var rareza: StringName = StringName(arma.get("rareza", "comun"))
		return _texto(null, tr("RAREZA_" + String(rareza).to_upper()), 14, DatosRarezasArma.color(rareza)))
	# Daño y cadencia: la nueva con la diferencia (verde si mejora, rojo si empeora).
	_fila(rejilla, "COMPARAR_DANO", func(arma: Dictionary, lado: int) -> Control:
		return _numero(dano(arma), dano(armas[EQUIPADA]), lado == NUEVA, ""))
	_fila(rejilla, "COMPARAR_CADENCIA", func(arma: Dictionary, lado: int) -> Control:
		return _numero(cadencia(arma), cadencia(armas[EQUIPADA]), lado == NUEVA, "/s"))
	_fila(rejilla, "COMPARAR_MODULOS", func(arma: Dictionary, _lado: int) -> Control:
		return _modulos(arma, ancho))
	_fila(rejilla, "COMPARAR_LEGENDARIO", func(arma: Dictionary, _lado: int) -> Control:
		return _legendario(arma, ancho))
	resaltar(resaltada)


## Resalta la columna `lado` (EQUIPADA o NUEVA) y apaga la otra; -1 deja las dos encendidas.
func resaltar(lado: int) -> void:
	resaltada = lado
	for columna: int in [EQUIPADA, NUEVA]:
		for celda: Variant in _celdas[columna]:
			if is_instance_valid(celda):
				(celda as Control).modulate.a = 1.0 if lado < 0 or lado == columna else ALFA_APAGADA


## Texto de una celda (para las pruebas): fila `indice` (0 = nombre, 1 = rareza, 2 = daño, 3 = cadencia), columna `lado`.
func texto_celda(indice: int, lado: int) -> String:
	var celda: Variant = _celdas[lado][indice + 1] if indice + 1 < _celdas[lado].size() else null
	if celda is Label:
		return (celda as Label).text
	if celda is Control:
		var partes: PackedStringArray = []
		for hijo: Node in (celda as Control).find_children("*", "Label", true, false):
			partes.append((hijo as Label).text)
		return " ".join(partes)
	return ""


func _fila(rejilla: GridContainer, clave: String, crear_celda: Callable) -> void:
	_texto(rejilla, tr(clave), 14, Paleta.TINTA).modulate.a = 0.8
	for lado: int in [EQUIPADA, NUEVA]:
		var celda: Control = crear_celda.call(equipada if lado == EQUIPADA else nueva, lado)
		rejilla.add_child(celda)
		_celdas[lado].append(celda)


## Etiqueta de una celda; con `ancho` > 0 parte líneas a ese ancho (sin él, una sola línea).
func _texto(padre: Node, texto: String, tamano: int, color: Color, ancho: float = 0.0) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	if ancho > 0.0:
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiqueta.custom_minimum_size.x = ancho
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if padre != null:
		padre.add_child(etiqueta)
	return etiqueta


func _numero(valor: float, referencia: float, con_diferencia: bool, unidad: String) -> Control:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto(fila, Descripciones.numero(valor) + unidad, 15, Paleta.TINTA)
	var diferencia: float = snappedf(valor - referencia, 0.1)
	if con_diferencia and not is_zero_approx(diferencia):
		_texto(fila, ("+" if diferencia > 0.0 else "") + Descripciones.numero(diferencia), 14, Paleta.XP if diferencia > 0.0 else Paleta.ENEMIGO)
	return fila


func _modulos(arma: Dictionary, ancho: float) -> Control:
	var lista: VBoxContainer = VBoxContainer.new()
	lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lista.custom_minimum_size.x = ancho
	var modulos: Array = arma.get("modulos", [])
	if modulos.is_empty():
		_texto(lista, tr("COMPARAR_NINGUNO"), 14, Paleta.TINTA).modulate.a = 0.6
	for id: Variant in modulos:
		var clave: String = String(id).to_upper()
		_entrada(lista, Arte.icono(StringName(String(id)), DatosArte.COMPARACION_ICONO, "modulos"), tr("MOD_" + clave),
			Descripciones.texto("DESC_MOD_" + clave), DatosRarezasArma.COLOR_MODULO.get(StringName(String(id)), Paleta.TINTA), ancho)
	return lista


func _legendario(arma: Dictionary, ancho: float) -> Control:
	var lista: VBoxContainer = VBoxContainer.new()
	lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lista.custom_minimum_size.x = ancho
	var id: String = String(arma.get("legendario", ""))
	if id.is_empty():
		_texto(lista, tr("COMPARAR_NINGUNO"), 14, Paleta.TINTA).modulate.a = 0.6
	else:
		_entrada(lista, null, "★ " + tr("LEG_" + id.to_upper()), Descripciones.texto("DESC_LEG_" + id.to_upper()),
			DatosRarezasArma.color(DatosRarezasArma.LEGENDARIA), ancho)
	return lista


func _entrada(lista: VBoxContainer, icono: Texture2D, nombre: String, descripcion: String, color: Color, ancho: float) -> void:
	var cabeza: HBoxContainer = HBoxContainer.new()
	cabeza.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lista.add_child(cabeza)
	if icono != null:
		var imagen: TextureRect = TextureRect.new()
		imagen.texture = icono
		imagen.custom_minimum_size = Vector2.ONE * 24.0
		imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		imagen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cabeza.add_child(imagen)
	_texto(cabeza, nombre, 14, color)
	var texto: Label = _texto(lista, descripcion, 12, Paleta.TINTA, ancho)
	texto.modulate.a = 0.85
