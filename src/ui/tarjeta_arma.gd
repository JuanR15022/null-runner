class_name TarjetaArma
extends PanelContainer

## V2.2 (pedido 8 de Juan): la tarjeta de un arma, la MISMA en el suelo (HUD al acercarse), la tienda/PROXY y la Armería
## del Archivo. Enseña: icono y nombre en el color de su rareza, la rareza con su TEXTO, el tipo de arma con su icono,
## daño, cadencia, alcance y DPS (con la comparación frente a `comparar_con`: flecha ▲ verde / ▼ roja Y la diferencia
## con signo, nunca solo el color), la afinidad con tu clase, el efecto especial del arma, sus módulos y su legendario
## (una línea cada uno), «cómo se consigue» (Armería) y el botón de Recoger / Cambiar según el dispositivo.
## Los textos y cifras salen de funciones estáticas (`cifras`, `diferencia`, `texto_comparacion`) que usan también las
## pruebas y la tienda; todo con tr() y números con el separador del idioma.

const ANCHO: float = 360.0
const ANCHO_COMPACTO: float = 300.0
const ICONO: int = 32
const SUBE: String = "▲"
const BAJA: String = "▼"
const IGUAL: String = "="
## Cifras que se comparan (en este orden).
const CIFRAS: Array[StringName] = [&"dano", &"cadencia", &"alcance", &"dps"]

var arma: Dictionary = {}
## Arma en la mano con la que se compara (vacía = sin comparación).
var comparar_con: Dictionary = {}
var clase: StringName = &""
## Acción del pie («Recoger» con la segunda ranura libre, «Cambiar» con las dos llenas; vacía = sin pie).
var accion: StringName = &""
## Texto de «cómo se consigue» (Armería; vacío = no sale).
var como: String = ""
var compacta: bool = false
## Etiquetas por cifra (para las pruebas: texto del valor y de la diferencia).
var etiquetas: Dictionary = {}
var _caja: VBoxContainer


static func crear(una_arma: Dictionary, frente_a: Dictionary = {}, una_clase: StringName = &"", una_accion: StringName = &"", es_compacta: bool = false) -> TarjetaArma:
	var tarjeta: TarjetaArma = TarjetaArma.new()
	tarjeta.arma = una_arma.duplicate(true)
	tarjeta.comparar_con = frente_a.duplicate(true)
	tarjeta.clase = una_clase
	tarjeta.accion = una_accion
	tarjeta.compacta = es_compacta
	return tarjeta


# --- Datos (estáticos: los usan la tienda, el HUD y las pruebas) ---

## Daño por golpe (base × rareza × afinidad), cadencia (ataques/s), alcance (casillas) y DPS de un arma.
static func cifras(una_arma: Dictionary, una_clase: StringName = &"") -> Dictionary:
	var base: StringName = StringName(String(una_arma.get("base", "")))
	var fila: Dictionary = DatosArmasBotin.fila(base)
	var factor: float = DatosRarezasArma.multiplicador(StringName(String(una_arma.get("rareza", "comun")))) * DatosArmasBotin.factor_afinidad(una_clase, base)
	return {
		&"dano": snappedf(float(fila.get("dano", 0.0)) * factor, 0.1),
		&"cadencia": snappedf(float(fila.get("cadencia", 0.0)), 0.1),
		&"alcance": snappedf(DatosArmasBotin.alcance(base) / DatosSala.TILE, 0.1),
		&"dps": snappedf(DatosRarezasArma.dps(una_arma, una_clase), 0.1),
	}


## Diferencia de una cifra (nueva − en mano), redondeada como se enseña.
static func diferencia(nueva: Dictionary, actual: Dictionary, cifra: StringName, una_clase: StringName = &"") -> float:
	return snappedf(float(cifras(nueva, una_clase)[cifra]) - float(cifras(actual, una_clase)[cifra]), 0.1)


## «▲ +3,2», «▼ −1,5» o «=»: flecha y signo (no solo el color).
static func texto_comparacion(valor: float) -> String:
	if is_zero_approx(valor):
		return IGUAL
	return (SUBE + " +" if valor > 0.0 else BAJA + " −") + Descripciones.numero(absf(valor))


static func color_comparacion(valor: float) -> Color:
	if is_zero_approx(valor):
		return Color(Paleta.TINTA, 0.6)
	return Paleta.XP if valor > 0.0 else Paleta.ENEMIGO


## Nombre visible del tipo de arma.
static func texto_tipo(base: StringName) -> String:
	return TranslationServer.translate("TIPO_ARMA_" + String(DatosArmasBotin.tipo_de(base)).to_upper())


## Efecto especial del arma (su descripción del Archivo).
static func texto_efecto(base: StringName) -> String:
	return Descripciones.texto("DESC_ARMA_" + String(base).to_upper())


## «Cómo se consigue» un arma: la inicial de su clase / variante de Abuela COBOL / arma de botín; y siempre las fuentes.
static func texto_como(base: StringName) -> String:
	var partes: Array[String] = []
	var duena: StringName = DatosArmasBotin.clase_de(base)
	if duena == &"":
		partes.append(TranslationServer.translate("ARMERIA_COMO_BOTIN"))
	elif DatosArmas.POR_CLASE.has(duena) and DatosArmas.base_arma(duena) == base:
		partes.append(TranslationServer.translate("ARMERIA_COMO_INICIAL") % TranslationServer.translate(String(DatosClases.CLASES.get(duena, {}).get("nombre", String(duena)))))
	else:
		partes.append(TranslationServer.translate("ARMERIA_COMO_VARIANTE") % TranslationServer.translate(String(DatosClases.CLASES.get(duena, {}).get("nombre", String(duena)))))
	partes.append(TranslationServer.translate("ARMERIA_COMO_FUENTES"))
	return " ".join(partes)


## Texto plano de la tarjeta (una línea por dato): para la tienda y las pruebas.
static func texto_plano(una_arma: Dictionary, frente_a: Dictionary = {}, una_clase: StringName = &"") -> String:
	var lineas: Array[String] = []
	var base: StringName = StringName(String(una_arma.get("base", "")))
	var rareza: StringName = StringName(String(una_arma.get("rareza", "comun")))
	lineas.append("%s · %s" % [TranslationServer.translate("RAREZA_" + String(rareza).to_upper()), texto_tipo(base)])
	var valores: Dictionary = cifras(una_arma, una_clase)
	for cifra: StringName in CIFRAS:
		var linea: String = "%s %s" % [TranslationServer.translate("TARJETA_" + String(cifra).to_upper()), Descripciones.numero(float(valores[cifra]))]
		if not frente_a.is_empty():
			linea += "  " + texto_comparacion(diferencia(una_arma, frente_a, cifra, una_clase))
		lineas.append(linea)
	if DatosArmasBotin.afin(una_clase, base):
		lineas.append(TranslationServer.translate("TARJETA_AFINIDAD") % roundi((DatosArmasBotin.AFINIDAD_FACTOR - 1.0) * 100.0))
	lineas.append(texto_efecto(base))
	for id: Variant in una_arma.get("modulos", []):
		lineas.append("◆ %s: %s" % [TranslationServer.translate("MOD_" + str(id).to_upper()), Descripciones.texto("DESC_MOD_" + str(id).to_upper())])
	if str(una_arma.get("legendario", "")) != "":
		var leg: String = str(una_arma["legendario"]).to_upper()
		lineas.append("★ %s: %s" % [TranslationServer.translate("LEG_" + leg), Descripciones.texto("DESC_LEG_" + leg)])
	return "\n".join(lineas)


# --- Vista ---

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var marco: StyleBoxTexture = Arte.estilo(&"panel_destacado")
	if marco != null:
		add_theme_stylebox_override("panel", marco)
	custom_minimum_size.x = ANCHO_COMPACTO if compacta else ANCHO
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 3 if compacta else 5)
	_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caja)
	construir()


## (Re)hace el contenido (al cambiar de arma o de dispositivo).
func construir() -> void:
	if _caja == null:
		return
	for hijo: Node in _caja.get_children():
		hijo.queue_free()
	etiquetas.clear()
	var base: StringName = StringName(String(arma.get("base", "")))
	var rareza: StringName = StringName(String(arma.get("rareza", "comun")))
	var color: Color = DatosRarezasArma.color(rareza)
	var ancho: float = custom_minimum_size.x - 24.0
	# Cabecera: icono del arma y nombre en el color de su rareza.
	var cabeza: HBoxContainer = _fila(_caja)
	_imagen(cabeza, Arte.icono(base, ICONO, "armas"), 32.0 if not compacta else 24.0)
	_texto(cabeza, DatosRarezasArma.nombre(arma), 15, color, ancho - 40.0)
	# Rareza con su texto y tipo con su icono.
	var rareza_fila: HBoxContainer = _fila(_caja)
	_texto(rareza_fila, "■ " + tr("RAREZA_" + String(rareza).to_upper()), 13, color)
	_texto(rareza_fila, "·", 13, Color(Paleta.TINTA, 0.5))
	_imagen(rareza_fila, Arte.icono(DatosArmasBotin.TIPO_ICONO.get(DatosArmasBotin.tipo_de(base), base), 16, "armas"), 16.0)
	_texto(rareza_fila, texto_tipo(base), 13, Paleta.TINTA)
	# Cifras con comparación.
	var rejilla: GridContainer = GridContainer.new()
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", 10)
	rejilla.add_theme_constant_override("v_separation", 1)
	rejilla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.add_child(rejilla)
	var valores: Dictionary = cifras(arma, clase)
	for cifra: StringName in CIFRAS:
		_texto(rejilla, tr("TARJETA_" + String(cifra).to_upper()), 13, Color(Paleta.TINTA, 0.8))
		var valor: Label = _texto(rejilla, Descripciones.numero(float(valores[cifra])), 14, Paleta.TINTA)
		var cambio: Label = _texto(rejilla, "", 13, Paleta.TINTA)
		if not comparar_con.is_empty():
			var dif: float = diferencia(arma, comparar_con, cifra, clase)
			cambio.text = texto_comparacion(dif)
			cambio.add_theme_color_override("font_color", color_comparacion(dif))
		etiquetas[cifra] = {"valor": valor, "cambio": cambio}
	if DatosArmasBotin.afin(clase, base):
		_texto(_caja, tr("TARJETA_AFINIDAD") % roundi((DatosArmasBotin.AFINIDAD_FACTOR - 1.0) * 100.0), 12, Paleta.XP, ancho)
	# Efecto especial, módulos y legendario: una línea cada uno.
	_texto(_caja, texto_efecto(base), 12, Color(Paleta.TINTA, 0.9), ancho)
	for id: Variant in arma.get("modulos", []):
		var linea: HBoxContainer = _fila(_caja)
		_imagen(linea, Arte.icono(StringName(str(id)), 16, "modulos"), 16.0)
		_texto(linea, "%s: %s" % [tr("MOD_" + str(id).to_upper()), Descripciones.texto("DESC_MOD_" + str(id).to_upper())], 12,
			DatosRarezasArma.COLOR_MODULO.get(StringName(str(id)), Paleta.TINTA), ancho - 22.0)
	if str(arma.get("legendario", "")) != "":
		var leg: String = str(arma["legendario"]).to_upper()
		_texto(_caja, "★ %s: %s" % [tr("LEG_" + leg), Descripciones.texto("DESC_LEG_" + leg)], 12, DatosRarezasArma.color(DatosRarezasArma.LEGENDARIA), ancho)
	if not como.is_empty():
		_texto(_caja, como, 12, Color(Paleta.BITS, 0.95), ancho)
	if accion != &"":
		var pie: HBoxContainer = _fila(_caja)
		var glifo: Dictionary = Controles.icono_de(&"interactuar")
		var imagen: TextureRect = _imagen(pie, glifo.get("textura", null) as Texture2D, 20.0)
		if imagen != null and String(glifo.get("letra", "")) != "":
			var letra: Label = _texto(imagen, String(glifo["letra"]), 10, Paleta.TINTA)
			letra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_texto(pie, tr("TARJETA_" + String(accion).to_upper()) % Controles.texto_de(&"interactuar"), 13, Paleta.JUGADOR)


## Texto de una cifra (valor y cambio) para las pruebas.
func texto_cifra(cifra: StringName) -> String:
	var par: Dictionary = etiquetas.get(cifra, {})
	if par.is_empty():
		return ""
	return ((par["valor"] as Label).text + " " + (par["cambio"] as Label).text).strip_edges()


func _fila(padre: Node) -> HBoxContainer:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 6)
	padre.add_child(fila)
	return fila


func _imagen(padre: Node, textura: Texture2D, lado: float) -> TextureRect:
	if textura == null:
		return null
	var imagen: TextureRect = TextureRect.new()
	imagen.texture = textura
	imagen.custom_minimum_size = Vector2.ONE * lado
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	padre.add_child(imagen)
	return imagen


func _texto(padre: Node, texto: String, tamano: int, color: Color, ancho: float = 0.0) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	if ancho > 0.0:
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiqueta.custom_minimum_size.x = ancho
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(etiqueta)
	return etiqueta
