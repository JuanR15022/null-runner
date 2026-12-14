class_name Accesibilidad
extends RefCounted

## V2.2 (listo para Steam): ajustes de Accesibilidad. Lee las claves de Ajustes (tamano_texto, contraste_alto, daltonismo,
## daltonismo_filtro, reducir_destellos, velocidad_juego, asistido_*, subtitulos*) y las aplica: tema global (Tema), filtro
## de corrección de pantalla (shader propio en una capa encima de todo), paleta alternativa de los colores con significado,
## velocidad de juego (Efectos.fijar_velocidad, que respeta la cámara lenta y el hit-stop) y modo asistido (menos daño,
## más invulnerabilidad, auto-apuntado). Con los valores de serie todo queda como antes y en --bot / --perf no se aplica
## nada. Los ajustes se leen del nodo Ajustes por su ruta (sin nombrar el autoload: los datos que la usan cargan en -s).

## Capa del filtro de daltonismo (se crea al encenderlo; no-op sin pantalla salvo `forzar`).
static var _filtro: CanvasLayer
static var _material: ShaderMaterial
## Escala de tiempo base que puso la velocidad de juego (1 = la de siempre).
static var _velocidad_aplicada: float = 1.0
## Las pruebas crean el filtro también en headless.
static var forzar: bool = false
static var _vigilando: bool = false


static func _valores() -> Dictionary:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null or arbol.root == null:
		return {}
	var nodo: Node = arbol.root.get_node_or_null(^"Ajustes")
	if nodo == null:
		return {}
	var valores: Variant = nodo.get(&"valores")
	return valores if valores is Dictionary else {}


static func _autoload(nombre: String) -> Node:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	return arbol.root.get_node_or_null(NodePath(nombre)) if arbol != null and arbol.root != null else null


## --bot y --perf juegan siempre con lo de serie.
static func automatico() -> bool:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	return "--bot" in argumentos or "--perf" in argumentos


static func tamano_texto() -> int:
	var pedido: int = int(_valores().get("tamano_texto", 100))
	return pedido if pedido in DatosAccesibilidad.TAMANOS_TEXTO else 100


static func modo_daltonismo() -> String:
	var modo: String = String(_valores().get("daltonismo", "apagado"))
	return modo if modo in DatosAccesibilidad.DALTONISMO_MODOS else "apagado"


## Color con significado (`id`: enemigo, aliado, elite, peligro, xp, rareza_<id>) en la paleta del modo de daltonismo.
static func color(id: StringName, original: Color) -> Color:
	return DatosAccesibilidad.color(id, original)


static func velocidad() -> float:
	var pedido: int = int(_valores().get("velocidad_juego", 100))
	return float(pedido if pedido in DatosAccesibilidad.VELOCIDADES else 100) / 100.0


static func reduccion_dano() -> float:
	var pedido: int = int(_valores().get("asistido_dano", 0))
	return float(pedido if pedido in DatosAccesibilidad.ASISTIDO_DANO else 0) / 100.0


static func invulnerabilidad_extra() -> bool:
	return bool(_valores().get("asistido_invulnerable", false))


static func auto_apuntado() -> bool:
	return bool(_valores().get("asistido_apuntado", false)) and not automatico()


## ¿Hay alguna ayuda del modo asistido o la velocidad de juego por debajo del 100 %? (se marca en los récords).
static func asistido() -> bool:
	if automatico():
		return false
	return reduccion_dano() > 0.0 or invulnerabilidad_extra() or auto_apuntado() or velocidad() < 1.0


## Aplica todo lo que no es de cada pantalla: tema, filtro, velocidad y asistencia de la partida en curso.
static func aplicar() -> void:
	var valores: Dictionary = _valores()
	var arbol_vigilado: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol_vigilado != null and not _vigilando:
		# Cada NULL que entra en el árbol (partida, Sótano, Arcade) recibe la asistencia al terminar su _ready.
		_vigilando = true
		arbol_vigilado.node_added.connect(_nodo_nuevo)
	Tema.fijar_texto(float(tamano_texto()) / 100.0, bool(valores.get("contraste_alto", false)))
	aplicar_filtro()
	aplicar_velocidad()
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol != null:
		var jugador: Node = arbol.get_first_node_in_group(DatosCombate.GRUPO_JUGADOR)
		if jugador is Jugador and (jugador as Jugador).estadisticas != null:
			aplicar_asistencia((jugador as Jugador).estadisticas)


static func _nodo_nuevo(nodo: Node) -> void:
	if nodo is Jugador:
		_asistir_jugador.call_deferred(nodo)
	elif nodo is RichTextLabel:
		_subtitular.call_deferred(nodo)


## El texto de una caja de diálogo (también la de las cinemáticas y los jefes) recibe el estilo de los subtítulos.
static func _subtitular(objeto: Variant) -> void:
	if not is_instance_valid(objeto) or not objeto is RichTextLabel:
		return
	var padre: Node = (objeto as Node).get_parent()
	while padre != null:
		if padre is Dialogo:
			estilo_subtitulo(objeto as RichTextLabel)
			return
		padre = padre.get_parent()


static func _asistir_jugador(objeto: Variant) -> void:
	# Sin tipo: la llamada diferida puede llegar con el nodo ya liberado.
	if is_instance_valid(objeto) and objeto is Jugador and (objeto as Jugador).estadisticas != null:
		aplicar_asistencia((objeto as Jugador).estadisticas)


## Velocidad de juego como escala de tiempo base. Solo actúa si cambia (con el 100 % de siempre no toca Engine.time_scale).
static func aplicar_velocidad() -> bool:
	if automatico():
		return false
	var objetivo: float = velocidad()
	if is_equal_approx(objetivo, _velocidad_aplicada):
		return false
	var efectos: Node = _autoload("Efectos")
	if efectos != null and efectos.has_method(&"fijar_velocidad"):
		_velocidad_aplicada = float(efectos.call(&"fijar_velocidad", objetivo))
	else:
		Engine.time_scale = objetivo
		_velocidad_aplicada = objetivo
	return true


## Modo asistido sobre las estadísticas del jugador (fuente propia, se rehace entera). Marca la partida como asistida.
## Devuelve si hay alguna ayuda activa.
static func aplicar_asistencia(estadisticas: Estadisticas) -> bool:
	estadisticas.quitar(DatosAccesibilidad.FUENTE_ASISTIDO)
	if automatico():
		return false
	var reduccion: float = reduccion_dano()
	if reduccion > 0.0:
		estadisticas.modificar(DatosAccesibilidad.FUENTE_ASISTIDO, &"dano_recibido", 0.0, 1.0 - reduccion)
	if invulnerabilidad_extra():
		estadisticas.modificar(DatosAccesibilidad.FUENTE_ASISTIDO, &"invulnerabilidad", DatosAccesibilidad.ASISTIDO_INVULNERABILIDAD)
	var activo: bool = asistido()
	if activo:
		marcar_partida()
	return activo


## La partida en curso queda marcada como asistida (cuenta igual; los récords del Arcade lo muestran).
static func marcar_partida() -> void:
	var juego: Node = _autoload("Juego")
	if juego == null:
		return
	var partida: Variant = juego.get(&"partida")
	if partida is Dictionary and not (partida as Dictionary).is_empty():
		partida["asistido"] = true


## Filtro de corrección de pantalla para daltonismo (shader propio, encima de todo). Devuelve si queda visible.
static func aplicar_filtro() -> bool:
	var modo: String = modo_daltonismo()
	var activo: bool = modo != "apagado" and bool(_valores().get("daltonismo_filtro", false)) and not automatico()
	if not activo:
		if is_instance_valid(_filtro):
			_filtro.visible = false
		return false
	if DisplayServer.get_name() == "headless" and not forzar:
		return false
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null:
		return false
	if not is_instance_valid(_filtro):
		var sombreado: Shader = load(DatosAccesibilidad.FILTRO_SHADER) as Shader if ResourceLoader.exists(DatosAccesibilidad.FILTRO_SHADER) else null
		if sombreado == null:
			return false
		_filtro = CanvasLayer.new()
		_filtro.name = "FiltroDaltonismo"
		_filtro.layer = DatosAccesibilidad.FILTRO_CAPA
		_filtro.process_mode = Node.PROCESS_MODE_ALWAYS
		var lienzo: ColorRect = ColorRect.new()
		lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_material = ShaderMaterial.new()
		_material.shader = sombreado
		lienzo.material = _material
		_filtro.add_child(lienzo)
		arbol.root.add_child.call_deferred(_filtro)
	_material.set_shader_parameter(&"modo", DatosAccesibilidad.FILTRO_MODO.get(modo, 0))
	_filtro.visible = true
	return true


static func filtro_visible() -> bool:
	return is_instance_valid(_filtro) and _filtro.visible


## Quita el filtro (pruebas).
static func quitar_filtro() -> void:
	if is_instance_valid(_filtro):
		_filtro.queue_free()
	_filtro = null
	_material = null


## Rótulos de sonidos importantes (Sonido.rotular).
static func subtitulos() -> bool:
	return bool(_valores().get("subtitulos", false))


static func escala_subtitulos() -> float:
	var pedido: int = int(_valores().get("subtitulos_tamano", 100))
	return float(pedido if pedido in DatosAccesibilidad.SUBTITULOS_TAMANOS else 100) / 100.0


## Da a un texto hablado (diálogo, cinemática, línea de jefe) el tamaño y el fondo opaco de los subtítulos. Con los
## valores de serie no cambia nada. Devuelve si aplicó el fondo.
static func estilo_subtitulo(etiqueta: Control) -> bool:
	if not is_instance_valid(etiqueta):
		return false
	var escala: float = escala_subtitulos()
	if escala > 1.0:
		for propiedad: StringName in [&"font_size", &"normal_font_size"]:
			if etiqueta.has_theme_font_size_override(propiedad) or (etiqueta is Label and propiedad == &"font_size") or (etiqueta is RichTextLabel and propiedad == &"normal_font_size"):
				var base: int = etiqueta.get_theme_font_size(propiedad)
				etiqueta.add_theme_font_size_override(propiedad, roundi(float(base) * escala))
	if not bool(_valores().get("subtitulos_fondo", false)):
		return false
	var fondo: StyleBoxFlat = StyleBoxFlat.new()
	fondo.bg_color = DatosAccesibilidad.SUBTITULOS_FONDO
	fondo.set_content_margin_all(DatosAccesibilidad.SUBTITULOS_MARGEN)
	etiqueta.add_theme_stylebox_override(&"normal", fondo)
	return true
