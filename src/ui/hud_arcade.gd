class_name HudArcade
extends Control

## V2-5: HUD del Arcade (arriba en el centro, en lugar de la ubicación y la oleada de la historia).
## Infinito: contador de oleada con entrada animada, puntuación, multiplicador de racha con pulso y el récord a batir
## («a 1.240 del #3»); al cambiar de zona, glitch. Sprint: sala n/6, reloj, salas perfectas y el mejor tiempo.

var sala: Sala
var flujo: Partida
var _oleada: Label
var _puntos: Label
var _racha: Label
var _objetivo: Label
var _oleada_vista: int = -1
var _racha_vista: float = -1.0
## Zona de la arena vista por la última HUD (cambio de zona = glitch).
static var _zona_vista: int = -1


## Crea la HUD del Arcade dentro de la HUD de la sala y oculta la ubicación y la oleada de la historia.
static func crear(hud: Hud) -> HudArcade:
	var panel: HudArcade = HudArcade.new()
	panel.sala = hud.sala
	panel.flujo = hud.flujo
	for etiqueta: Label in [hud._ubicacion, hud._oleada]:
		if is_instance_valid(etiqueta):
			etiqueta.visible = false
	hud._raiz.add_child(panel)
	return panel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_left = -DatosArte.HUD_CENTRO_ANCHO * 0.5
	offset_right = DatosArte.HUD_CENTRO_ANCHO * 0.5
	offset_top = DatosArte.HUD_MARGEN + (DatosCodigos.HUD_DESPLAZAMIENTO if Juego.prueba else 0.0)
	var caja: VBoxContainer = VBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", 0)
	caja.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_child(caja)
	_oleada = _etiqueta(caja, 24, Paleta.JUGADOR)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 14)
	caja.add_child(fila)
	_puntos = _etiqueta(fila, 16, Paleta.DATOS)
	_racha = _etiqueta(fila, 16, Paleta.TINTA)
	_objetivo = _etiqueta(caja, 12, Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	var zona: int = int(Juego.partida.get("zona", 1))
	# La primera sala de una partida no viene de otra zona.
	if int(Juego.partida.get("arcade", {}).get("salas", 0)) == 0:
		_zona_vista = zona
	if _zona_vista > 0 and zona != _zona_vista and Efectos.activados():
		Efectos.glitch(1.2, 0.3)
	_zona_vista = zona
	actualizar()


func _etiqueta(padre: Node, puntos: int, color: Color) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", puntos)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_color_override("font_outline_color", Paleta.FONDO)
	etiqueta.add_theme_constant_override("outline_size", 4)
	padre.add_child(etiqueta)
	return etiqueta


func _process(_delta: float) -> void:
	actualizar()


## Rehace los textos (las pruebas lo llaman sin pantalla).
func actualizar() -> void:
	if not is_instance_valid(sala) or not is_instance_valid(flujo) or Juego.partida.is_empty():
		return
	var estado: Dictionary = Juego.partida.get("arcade", {})
	var modo: Modo = flujo.modo
	if modo.estructura() == &"arena":
		_infinito(modo, estado)
	else:
		_sprint(estado)


func _infinito(modo: Modo, estado: Dictionary) -> void:
	var numero: int = modo.oleada_actual(sala) if sala.oleada > 0 else modo.primera_oleada()
	if sala.despejada:
		numero = int(estado.get("oleada", 0))
	_oleada.text = tr("ARCADE_HUD_OLEADA") % numero
	if ArenaInfinita.es_jefe(numero) and not sala.despejada:
		_oleada.text += "  ·  " + tr(String(ArenaInfinita.jefe(numero)).to_upper())
	if numero != _oleada_vista:
		_oleada_vista = numero
		_entrar_oleada()
	var puntos: int = int(estado.get("puntos", 0))
	_puntos.text = tr("ARCADE_HUD_PUNTOS") % RecordsArcade.miles(puntos)
	var racha: float = float(estado.get("racha", DatosArcade.RACHA_MIN))
	_racha.text = tr("ARCADE_HUD_RACHA") % Descripciones.numero(snappedf(racha, 0.1))
	var fuerza: float = inverse_lerp(DatosArcade.RACHA_MIN, DatosArcade.RACHA_MAX, racha)
	_racha.add_theme_color_override("font_color", Paleta.TINTA.lerp(Paleta.DATOS, fuerza))
	if _racha_vista >= 0.0 and not is_equal_approx(racha, _racha_vista) and Efectos.activados():
		Efectos.pulso_ui(_racha, 1.18 if racha > _racha_vista else 0.85, 0.12)
		if racha < _racha_vista:
			AnimacionUI.destello_control(_racha, Color(1.8, 0.6, 0.6, 1.0), 0.25)
	_racha_vista = racha
	var batir: Dictionary = RecordsArcade.a_batir(Juego.meta, DatosArcade.INFINITO, puntos)
	if batir.is_empty():
		_objetivo.text = tr("ARCADE_HUD_PRIMERO") if not RecordsArcade.tabla(Juego.meta, DatosArcade.INFINITO).is_empty() else ""
	else:
		_objetivo.text = tr("ARCADE_HUD_A_BATIR") % [RecordsArcade.miles(int(batir["faltan"])), int(batir["puesto"])]
	if modo.respiro() >= 0.0:
		_objetivo.text = tr("ARCADE_HUD_RESPIRO") % ceili(modo.respiro())


func _sprint(estado: Dictionary) -> void:
	_oleada.text = tr("ARCADE_HUD_SPRINT") % [int(Juego.partida.get("sala", 0)) + 1, DatosArcade.SPRINT_SALAS.size()]
	var tiempo: float = float(Juego.partida.get("tiempo", 0.0)) + (sala.tiempo if not Juego.partida.get("sala_registrada", false) else 0.0)
	_puntos.text = RecordsArcade.reloj(tiempo)
	_racha.text = tr("ARCADE_HUD_PERFECTAS") % int(estado.get("salas_perfectas", 0))
	var mejor: float = RecordsArcade.mejor_tiempo(Juego.meta)
	_objetivo.text = tr("ARCADE_MEJOR_TIEMPO") % RecordsArcade.reloj(mejor) if mejor < INF else ""


## Entrada animada del contador de oleada: cae desde arriba más grande y se asienta.
func _entrar_oleada() -> void:
	if not Efectos.activados() or not _oleada.is_inside_tree():
		return
	_oleada.pivot_offset = Vector2(DatosArte.HUD_CENTRO_ANCHO * 0.5, 14.0)
	_oleada.scale = Vector2.ONE * 1.7
	_oleada.modulate.a = 0.0
	var entrada: Tween = _oleada.create_tween().set_parallel(true)
	entrada.tween_property(_oleada, ^"scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrada.tween_property(_oleada, ^"modulate:a", 1.0, 0.2)
