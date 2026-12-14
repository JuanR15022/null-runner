class_name PanelArcade
extends RefCounted

## V2-5: pantallas del Arcade. Pantalla de modo (dos tarjetas con vista previa viva, tabla de récords del modo con el
## foco, semilla opcional del Sprint, Jugar y «Continuar arcade» si hay una a medias) → el selector del portal
## (clase → arma → habilidad, con sus desbloqueos) → partida. Fin: resumen, puesto resaltado y «¡NUEVO RÉCORD!».

## Modo con el foco (se recuerda al volver a la pantalla) y semilla escrita para el Sprint.
static var modo_elegido: StringName = DatosArcade.INFINITO
static var semilla_texto: String = ""


static func pantalla(pantalla_principal: PantallaPrincipal) -> void:
	var p: PantallaPrincipal = pantalla_principal
	p.get_tree().paused = false
	p._abrir(p.tr("ARCADE_TITULO"))
	p._atras_panel = p._menu
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	p._caja.add_child(fila)
	var tabla: VBoxContainer = VBoxContainer.new()
	var semilla: LineEdit = LineEdit.new()
	var tarjetas: Array[Control] = []
	for modo: StringName in DatosArcade.MODOS:
		var tarjeta: TarjetaModo = TarjetaModo.new()
		tarjeta.modo = modo
		tarjeta.titulo = p.tr("ARCADE_" + String(modo).to_upper())
		tarjeta.texto = p.tr("ARCADE_DESC_" + String(modo).to_upper())
		fila.add_child(tarjeta)
		AnimacionUI.conectar_boton(tarjeta)
		tarjeta.pressed.connect(jugar.bind(p, modo))
		tarjeta.focus_entered.connect(func() -> void:
			modo_elegido = modo
			semilla.visible = modo == DatosArcade.SPRINT
			llenar_tabla(p, tabla, modo)
			if Efectos.activados():
				Efectos.pulso_ui(tarjeta, 1.03, 0.12))
		tarjeta.mouse_entered.connect(tarjeta.grab_focus)
		tarjetas.append(tarjeta)
	AnimacionUI.cascada(tarjetas, 0.06, 0.2)
	semilla.placeholder_text = p.tr("ARCADE_SEMILLA")
	semilla.text = semilla_texto
	semilla.custom_minimum_size.x = 300
	semilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	semilla.text_changed.connect(func(texto: String) -> void: semilla_texto = texto.strip_edges())
	p._caja.add_child(semilla)
	var titulo_tabla: Label = Label.new()
	titulo_tabla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_tabla.add_theme_color_override("font_color", Paleta.DATOS)
	p._caja.add_child(titulo_tabla)
	tabla.set_meta(&"titulo", titulo_tabla)
	desplazable(p._caja, DatosArte.ARCADE_TABLA).add_child(tabla)
	var botones: HBoxContainer = HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 12)
	p._caja.add_child(botones)
	var guardada: Variant = Guardado.leer()["partida_arcade"] if p.persistir else null
	if guardada is Dictionary:
		p._boton(p.tr("ARCADE_CONTINUAR"), p._continuar_arcade.bind(guardada), true, botones)
	p._boton(p.tr("MENU_JUGAR"), func() -> void: jugar(p, modo_elegido), true, botones)
	p._boton(p.tr("VOLVER"), p._menu, true, botones)
	var inicial: Control = tarjetas[maxi(0, DatosArcade.MODOS.find(modo_elegido))]
	inicial.grab_focus()
	semilla.visible = modo_elegido == DatosArcade.SPRINT
	llenar_tabla(p, tabla, modo_elegido)
	Sonido.musica(&"menu")


## Caja de alto fijo con desplazamiento vertical para una tabla de récords (sin foco: el foco sigue en los botones).
static func desplazable(caja: Control, tamano: Vector2) -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = tamano
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_NONE
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Sin foco, se desplaza con el stick derecho del mando (o la rueda del ratón).
	DesplazadorStick.instalar(scroll)
	caja.add_child(scroll)
	return scroll


## Abre el selector del portal (clase → arma → habilidad) para el modo.
static func jugar(p: PantallaPrincipal, modo: StringName) -> void:
	modo_elegido = modo
	PanelesHub.selector_clase(p, &"arcade")


## Semilla pedida (vacío = al azar): un número o cualquier texto (se convierte con su hash).
static func semilla_pedida() -> int:
	if semilla_texto.is_empty() or modo_elegido != DatosArcade.SPRINT:
		return -1
	return semilla_texto.to_int() if semilla_texto.is_valid_int() else absi(semilla_texto.hash())


static func llenar_tabla(p: PantallaPrincipal, tabla: VBoxContainer, modo: StringName) -> void:
	for hijo: Node in tabla.get_children():
		hijo.queue_free()
	var titulo: Label = tabla.get_meta(&"titulo") as Label
	titulo.text = p.tr("ARCADE_TABLA_" + String(modo).to_upper())
	var lista: Array = RecordsArcade.tabla(Juego.meta, modo)
	if lista.is_empty():
		var vacio: Label = Label.new()
		vacio.text = p.tr("ARCADE_SIN_RECORDS")
		vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vacio.modulate = Paleta.BORDE.lerp(Paleta.TINTA, 0.5)
		tabla.add_child(vacio)
	var filas: Array[Control] = []
	for indice: int in range(lista.size()):
		var linea: Label = Label.new()
		linea.text = RecordsArcade.texto_fila(indice + 1, lista[indice])
		linea.add_theme_font_size_override("font_size", 13)
		linea.add_theme_color_override("font_color", Paleta.DATOS if indice == 0 else Paleta.TINTA)
		tabla.add_child(linea)
		filas.append(linea)
	if modo == DatosArcade.SPRINT and RecordsArcade.mejor_tiempo(Juego.meta) < INF:
		var mejor: Label = Label.new()
		mejor.text = p.tr("ARCADE_MEJOR_TIEMPO") % RecordsArcade.reloj(RecordsArcade.mejor_tiempo(Juego.meta))
		mejor.add_theme_color_override("font_color", Paleta.XP)
		tabla.add_child(mejor)
	AnimacionUI.cascada(filas, 0.03, 0.14)


## Pantalla de fin del Arcade: resumen, tabla con el puesto resaltado y animación de «¡NUEVO RÉCORD!».
static func fin(p: PantallaPrincipal, victoria: bool, resumen: Dictionary) -> void:
	var modo: StringName = StringName(String(resumen.get("modo", String(DatosArcade.INFINITO))))
	var estado: Dictionary = resumen.get("arcade", {})
	Sonido.musica(&"victoria" if victoria else &"muerte")
	if not victoria:
		Efectos.glitch(1.6, 0.2)
	p._abrir(p.tr("ARCADE_FIN_" + String(modo).to_upper() + ("_OK" if victoria else "")))
	var titulo: Label = p._caja.get_child(0) as Label
	titulo.add_theme_color_override("font_color", Paleta.XP if victoria else Paleta.ENEMIGO)
	var puntos: Label = Label.new()
	puntos.text = p.tr("ARCADE_PUNTOS") % RecordsArcade.miles(int(resumen.get("puntos", 0)))
	puntos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	puntos.add_theme_font_size_override("font_size", 28)
	puntos.add_theme_color_override("font_color", Paleta.DATOS)
	p._caja.add_child(puntos)
	var detalle: Label = Label.new()
	detalle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if modo == DatosArcade.SPRINT:
		detalle.text = p.tr("ARCADE_RESUMEN_SPRINT") % [RecordsArcade.reloj(float(resumen.get("tiempo", 0.0))), int(estado.get("salas_perfectas", 0)), int(estado.get("bajas", 0))]
	else:
		detalle.text = p.tr("ARCADE_RESUMEN_INFINITO") % [int(estado.get("oleada", 0)), int(estado.get("bajas", 0)), int(estado.get("elites", 0)),
			int(estado.get("jefes", 0)), Descripciones.numero(float(estado.get("racha_max", 1.0)))]
	p._caja.add_child(detalle)
	var datos: Label = Label.new()
	datos.text = p.tr("ARCADE_DATOS") % int(resumen.get("datos_arcade", 0))
	datos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	datos.add_theme_color_override("font_color", Paleta.DATOS)
	p._caja.add_child(datos)
	# V2.1: la partida de prueba (código secreto) no da datos ni récords.
	if resumen.get("prueba", false):
		datos.text = p.tr("FIN_MODO_PRUEBA")
		datos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		datos.custom_minimum_size.x = 420
		datos.add_theme_color_override("font_color", DatosCodigos.HUD_COLOR)
	var puesto: int = int(resumen.get("puesto", 0))
	if puesto > 0:
		var nuevo: Label = Label.new()
		nuevo.text = p.tr("ARCADE_NUEVO_RECORD") % puesto
		nuevo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nuevo.add_theme_font_size_override("font_size", 22)
		nuevo.add_theme_color_override("font_color", Paleta.XP)
		p._caja.add_child(nuevo)
		if Efectos.activados():
			nuevo.pivot_offset = Vector2(160, 14)
			nuevo.scale = Vector2.ONE * 1.6
			var latido: Tween = nuevo.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			latido.tween_property(nuevo, ^"scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			latido.tween_callback(AnimacionUI.destello_control.bind(nuevo, Color(1.6, 1.8, 1.2, 1.0), 0.4))
			Sonido.sfx(&"subir_nivel", null, 1.1)
	var lista: Array = RecordsArcade.tabla(Juego.meta, modo)
	var filas: Array[Control] = []
	var scroll: ScrollContainer = desplazable(p._caja, DatosArte.ARCADE_TABLA_FIN)
	var tabla: VBoxContainer = VBoxContainer.new()
	tabla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(tabla)
	for indice: int in range(lista.size()):
		var linea: Label = Label.new()
		linea.text = RecordsArcade.texto_fila(indice + 1, lista[indice])
		linea.add_theme_font_size_override("font_size", 13)
		var propia: bool = indice + 1 == puesto
		linea.add_theme_color_override("font_color", Paleta.XP if propia else Paleta.TINTA)
		if propia:
			linea.text = "» " + linea.text
		tabla.add_child(linea)
		filas.append(linea)
		if propia:
			# El puesto propio a la vista aunque esté abajo de la tabla.
			scroll.ensure_control_visible.call_deferred(linea)
	AnimacionUI.cascada(filas, 0.04, 0.16)
	for id: Variant in resumen.get("logros_nuevos", []):
		var logro: Label = Label.new()
		logro.text = p.tr("LOGRO_AVISO") % p.tr("LOGRO_" + String(id).to_upper())
		logro.add_theme_color_override("font_color", Paleta.XP)
		p._caja.add_child(logro)
	# V2-4: clases ganadas en el Arcade (Phreaker en la oleada 15 del Infinito).
	for nueva: Variant in resumen.get("clases_nuevas", []):
		var aviso: Label = Label.new()
		aviso.text = p.tr("PERSONAJE_DESBLOQUEADO") % p.tr(DatosClases.CLASES[StringName(nueva)]["nombre"])
		aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aviso.add_theme_color_override("font_color", Paleta.XP)
		p._caja.add_child(aviso)
	var botones: HBoxContainer = HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 12)
	p._caja.add_child(botones)
	p._boton(p.tr("ARCADE_OTRA"), p._arcade, true, botones)
	p._boton(p.tr("VOLVER_MENU"), p._menu, true, botones)


## Tarjeta de modo: botón con su vista previa viva (la arena con enemigos girando o el recorrido de 6 salas).
class TarjetaModo extends Button:
	var modo: StringName = DatosArcade.INFINITO
	var titulo: String = ""
	var texto: String = ""
	var _tiempo: float = 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		custom_minimum_size = Vector2(300, 200)
		focus_mode = Control.FOCUS_ALL
		clip_text = true

	func _process(delta: float) -> void:
		_tiempo += delta
		queue_redraw()

	func _draw() -> void:
		var fuente: Font = get_theme_default_font()
		var acento: Color = Paleta.JUGADOR if modo == DatosArcade.INFINITO else Paleta.DATOS
		var vista: Rect2 = Rect2(Vector2(12, 12), Vector2(size.x - 24, 104))
		draw_rect(vista, Color(Paleta.FONDO, 0.9))
		draw_rect(vista, Color(acento, 0.9 if has_focus() else 0.4), false, 2.0)
		if modo == DatosArcade.INFINITO:
			var centro: Vector2 = vista.get_center()
			draw_circle(centro, 5.0, Paleta.JUGADOR)
			for i: int in range(10):
				var angulo: float = _tiempo * (0.7 + 0.05 * i) + TAU * i / 10.0
				var radio: float = 26.0 + 14.0 * sin(_tiempo * 1.3 + i)
				draw_circle(centro + Vector2(cos(angulo), sin(angulo) * 0.6) * radio * 1.6, 3.0, Paleta.ENEMIGO)
			var ciclo: int = int(_tiempo / 2.0) % DatosZonas.ACENTOS.size()
			draw_rect(vista.grow(-4.0), Color(DatosZonas.ACENTOS[ciclo], 0.25), false, 1.0)
		else:
			var pasos: int = DatosArcade.SPRINT_SALAS.size()
			var avance: float = fmod(_tiempo * 0.8, float(pasos))
			for i: int in range(pasos):
				var punto: Vector2 = vista.position + Vector2(24.0 + i * (vista.size.x - 48.0) / (pasos - 1), vista.size.y * 0.5)
				if i < pasos - 1:
					draw_line(punto, punto + Vector2((vista.size.x - 48.0) / (pasos - 1), 0), Color(Paleta.BORDE, 0.8), 2.0)
				draw_circle(punto, 7.0, Paleta.ENEMIGO if i == pasos - 1 else (Paleta.XP if i < floori(avance) else Paleta.BORDE))
			var marca: Vector2 = vista.position + Vector2(24.0 + avance * (vista.size.x - 48.0) / (pasos - 1), vista.size.y * 0.5 - 14.0)
			draw_circle(marca, 4.0, Paleta.JUGADOR)
		if fuente == null:
			return
		draw_string(fuente, Vector2(12, 140), titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x - 24, 20, acento)
		var y: float = 162.0
		for linea: String in texto.split("\n"):
			draw_string(fuente, Vector2(12, y), linea, HORIZONTAL_ALIGNMENT_CENTER, size.x - 24, 12, Paleta.TINTA)
			y += 16.0
