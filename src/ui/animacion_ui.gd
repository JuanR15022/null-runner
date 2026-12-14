class_name AnimacionUI
extends RefCounted

## Utilidades de animación y respuesta audiovisual para menús y transiciones (fase 7A2).
## Todas las animaciones respetan `Efectos.activados()` / `Efectos.destellos()`, usan
## `TWEEN_PAUSE_PROCESS` e `ignore_time_scale` y son no-op seguros en headless.

## Botón con foco: un poco más grande y brillante (fase 7A2).
const ESCALA_FOCO: float = 1.03
const BRILLO_FOCO: Color = Color(1.16, 1.24, 1.32, 1.0)


class VeloTransicion extends Control:
	var es_portal: bool = false
	var acento: Color = Paleta.JUGADOR
	var progreso: float = 0.0:
		set(valor):
			progreso = clampf(valor, 0.0, 1.0)
			queue_redraw()
	var _bandas: Array[Dictionary] = []

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var rng: RandomNumberGenerator = Juego.rng_presentacion(9051)
		for _i: int in range(18):
			_bandas.append({
				"y": rng.randf(),
				"alto": rng.randf_range(0.015, 0.055),
				"retardo": rng.randf_range(0.0, 0.45),
				"dir": 1.0 if rng.randf() < 0.5 else -1.0,
				"destello": rng.randf() < 0.35,
			})

	func _draw() -> void:
		var tam: Vector2 = size if size.x > 0.0 and size.y > 0.0 else Vector2(1280.0, 720.0)
		draw_rect(Rect2(Vector2.ZERO, tam), Color(0.02, 0.03, 0.06, progreso * 0.96))
		if not Efectos.activados():
			return
		if es_portal:
			var centro: Vector2 = tam * 0.5
			var max_r: float = tam.length() * 0.55
			for anillo: int in range(4):
				var radio: float = maxf(4.0, max_r * (1.0 - progreso * (0.75 + float(anillo) * 0.1)))
				var alfa: float = sin(progreso * PI) * (0.75 - float(anillo) * 0.14)
				draw_arc(centro, radio, 0.0, TAU, 48, Color(acento if anillo % 2 == 0 else Paleta.DATOS, alfa), 3.0)
			return
		for banda: Dictionary in _bandas:
			var local_p: float = clampf((progreso - float(banda["retardo"]) * 0.5) / 0.65, 0.0, 1.0)
			if local_p <= 0.0:
				continue
			var y: float = float(banda["y"]) * tam.y
			var h: float = float(banda["alto"]) * tam.y
			var ancho: float = tam.x * local_p
			var x: float = 0.0 if float(banda["dir"]) > 0.0 else tam.x - ancho
			draw_rect(Rect2(x, y, ancho, h), Color(0.03, 0.04, 0.08, 0.85 * progreso))
			if bool(banda["destello"]) and Efectos.destellos():
				draw_rect(Rect2(x, y, ancho, 2.0), Color(acento, 0.55 * (1.0 - progreso * 0.5)))


static func entrada_panel(fondo: Control, con_sonido: bool = true) -> void:
	if con_sonido and Arte.graficos():
		# Sin marcar el fotograma: si el panel se abre desde un botón, su «menu_aceptar» debe sonar igual (revisión 7A).
		Sonido.sfx(&"menu_mover", null, 0.86, false)
	if not Efectos.activados() or not is_instance_valid(fondo) or not fondo.is_inside_tree():
		return
	fondo.modulate.a = 0.0
	var tam: Vector2 = fondo.size if fondo.size != Vector2.ZERO else fondo.get_combined_minimum_size()
	fondo.pivot_offset = tam * 0.5
	fondo.scale = Vector2(0.93, 0.93)
	_actualizar_pivote_diferido.call_deferred(fondo)
	var anim: Tween = fondo.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true).set_parallel(true)
	anim.tween_property(fondo, ^"modulate:a", 1.0, DatosArte.PANEL_ENTRADA).set_ease(Tween.EASE_OUT)
	anim.tween_property(fondo, ^"scale", Vector2.ONE, DatosArte.PANEL_ENTRADA).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


static func _actualizar_pivote_diferido(control: Control) -> void:
	if is_instance_valid(control):
		control.pivot_offset = control.size * 0.5


static func salida_panel(panel: Control) -> Control:
	if not is_instance_valid(panel):
		return null
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for nodo: Node in panel.find_children("*", "Control", true, false):
		var c: Control = nodo as Control
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.focus_mode = Control.FOCUS_NONE
	if not Efectos.activados() or not panel.is_inside_tree():
		panel.hide()
		panel.queue_free()
		return null
	panel.pivot_offset = panel.size * 0.5
	var anim: Tween = panel.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true).set_parallel(true)
	anim.tween_property(panel, ^"modulate:a", 0.0, DatosArte.PANEL_SALIDA).set_ease(Tween.EASE_IN)
	anim.tween_property(panel, ^"scale", Vector2(0.96, 0.96), DatosArte.PANEL_SALIDA).set_ease(Tween.EASE_IN)
	anim.chain().tween_callback(func() -> void:
		if is_instance_valid(panel):
			panel.queue_free())
	return panel


static func conectar_boton(boton: Button, sonido_pulsar: StringName = &"menu_aceptar") -> void:
	if not is_instance_valid(boton) or boton.has_meta(&"anim_ui"):
		return
	boton.set_meta(&"anim_ui", true)
	boton.focus_entered.connect(func() -> void:
		if not is_instance_valid(boton):
			return
		if not boton.has_meta(&"silencio_foco"):
			Sonido.sfx(&"menu_mover")
		if not Efectos.activados() or not boton.is_inside_tree():
			return
		boton.pivot_offset = boton.size * 0.5
		var anim: Tween = _tween_unico(boton).set_parallel(true)
		anim.tween_property(boton, ^"modulate", BRILLO_FOCO, 0.1)
		anim.tween_property(boton, ^"scale", Vector2.ONE * ESCALA_FOCO, 0.1).set_ease(Tween.EASE_OUT))
	boton.focus_exited.connect(func() -> void:
		if not is_instance_valid(boton):
			return
		if not Efectos.activados() or not boton.is_inside_tree():
			_matar_tween(boton)
			boton.modulate = Color.WHITE
			boton.scale = Vector2.ONE
			return
		var anim: Tween = _tween_unico(boton).set_parallel(true)
		anim.tween_property(boton, ^"modulate", Color.WHITE, 0.1)
		anim.tween_property(boton, ^"scale", Vector2.ONE, 0.1))
	boton.mouse_entered.connect(func() -> void:
		if is_instance_valid(boton) and not boton.disabled and boton.focus_mode != Control.FOCUS_NONE:
			boton.grab_focus())
	boton.pressed.connect(func() -> void:
		if not is_instance_valid(boton):
			return
		# La acción va conectada antes: si ya sonó algo propio (compra, página, firma…) no se dobla con el genérico.
		if sonido_pulsar != &"" and not Sonido.sono_en_este_fotograma():
			Sonido.sfx(sonido_pulsar)
		if not Efectos.activados() or not boton.is_inside_tree():
			return
		# Rebote que vuelve a la escala de foco (no a 1): un solo tween por botón, nunca se queda a medias.
		boton.pivot_offset = boton.size * 0.5
		var reposo: Vector2 = Vector2.ONE * (ESCALA_FOCO if boton.has_focus() else 1.0)
		var anim: Tween = _tween_unico(boton)
		anim.tween_property(boton, ^"scale", Vector2.ONE * 1.06, 0.05).set_ease(Tween.EASE_OUT)
		anim.tween_property(boton, ^"scale", reposo, 0.08).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK))


## Tween de presentación del control (pausa e impacto no lo frenan) que sustituye al anterior: foco, salida y pulsación no
## compiten por la escala ni el color y el control nunca queda a medio animar.
static func _tween_unico(ctrl: Control) -> Tween:
	_matar_tween(ctrl)
	var anim: Tween = ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	ctrl.set_meta(&"anim_ui_tween", anim)
	return anim


static func _matar_tween(ctrl: Control) -> void:
	if not ctrl.has_meta(&"anim_ui_tween"):
		return
	var previo: Tween = ctrl.get_meta(&"anim_ui_tween") as Tween
	if previo != null and previo.is_valid():
		previo.kill()
	ctrl.remove_meta(&"anim_ui_tween")


static func cascada(controles: Array[Control], retardo_paso: float = 0.045, dur: float = 0.18) -> void:
	if not Efectos.activados():
		return
	var orden: int = 0
	for ctrl: Control in controles:
		if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
			continue
		ctrl.modulate.a = 0.0
		var anim: Tween = ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
		anim.tween_interval(retardo_paso * float(orden))
		anim.tween_property(ctrl, ^"modulate:a", 1.0, dur).set_ease(Tween.EASE_OUT)
		orden += 1


static func destello_control(ctrl: Control, color_pico: Color = Color(1.6, 1.6, 1.35, 1.0), dur: float = 0.28) -> void:
	if not Efectos.destellos() or not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	ctrl.modulate = color_pico
	var anim: Tween = ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	anim.tween_property(ctrl, ^"modulate", Color.WHITE, dur).set_ease(Tween.EASE_OUT)


static func sello_golpe(icono: Control, contenedor_sacudir: Control = null) -> void:
	if not is_instance_valid(icono):
		return
	Sonido.sfx(&"sello")
	if not Efectos.activados() or not icono.is_inside_tree():
		return
	icono.pivot_offset = icono.custom_minimum_size * 0.5
	icono.scale = Vector2(2.4, 2.4)
	icono.rotation = -0.26
	icono.modulate.a = 0.0
	var anim: Tween = icono.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true).set_parallel(true)
	anim.tween_property(icono, ^"scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO)
	anim.tween_property(icono, ^"rotation", -0.04, 0.18)
	anim.tween_property(icono, ^"modulate:a", 1.0, 0.12)
	anim.chain().tween_callback(func() -> void:
		Efectos.sacudir(2.6, 0.14)
		if is_instance_valid(contenedor_sacudir):
			Efectos.temblar_ui(contenedor_sacudir, 0.012, 0.14))


static func medalla_destello(icono: Control, con_sonido: bool = true) -> void:
	if con_sonido:
		Sonido.sfx(&"recoger_artefacto", null, 1.15)
	if not Efectos.activados() or not is_instance_valid(icono) or not icono.is_inside_tree():
		return
	icono.pivot_offset = icono.custom_minimum_size * 0.5
	icono.scale = Vector2(0.35, 0.35)
	icono.modulate = Color(1.7, 1.6, 1.1, 1.0) if Efectos.destellos() else Color.WHITE
	var anim: Tween = icono.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true).set_parallel(true)
	anim.tween_property(icono, ^"scale", Vector2.ONE, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	anim.tween_property(icono, ^"modulate", Color.WHITE, 0.32).set_ease(Tween.EASE_OUT)


static func crear_velo_glitch(padre: CanvasLayer, es_portal: bool, color_acento: Color) -> VeloTransicion:
	var velo: VeloTransicion = VeloTransicion.new()
	velo.es_portal = es_portal
	velo.acento = color_acento
	padre.add_child(velo)
	return velo
