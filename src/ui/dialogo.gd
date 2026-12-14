class_name Dialogo
extends CanvasLayer

## Caja de diálogo: retrato, nombre, texto letra a letra y opciones de decisión.
## Avanza con E/ataque/Enter, clic o botón A del mando; Esc salta las líneas hasta las opciones.

signal terminado(opcion: StringName)

## Si es > 0, cada línea avanza sola tras este tiempo con el texto completo (cinemáticas).
var auto: float = 0.0
## Escribe cada línea de golpe (bot y pruebas).
var instantaneo: bool = false

var _pasos: Array[Dictionary] = []
var _indice: int = -1
var _letras: float = 0.0
var _espera: float = 0.0
var _opciones: Array[Dictionary] = []
var _caja: PanelContainer
var _retrato: TextureRect
var _marcador: ColorRect
var _inicial: Label
var _nombre: Label
var _texto: RichTextLabel
var _texto_crudo: String = ""
var _indicador: Label
var _lista: VBoxContainer
var _abierto: bool = false
## Tiempo que lleva visible la línea actual (el ataque no la avanza durante los primeros instantes).
var _tiempo_linea: float = 0.0
var _quien: StringName = &""
var _hablando: bool = false
## V2.6 (voces habladas): clave de la voz de la línea actual ("" si no tiene), segundos por letra repartidos para acabar un poco
## antes que el audio, tiempo que dura hoy la línea (nunca se acorta con voz), cola tras la voz y si se está saltando.
var _voz_clave: String = ""
var _voz_id: int = 0  # reproducción propia (Sonido.id_voz); 0 = ninguna
var _seg_letra: float = DatosDialogos.LETRA
var _previsto: float = 0.0
var _cola_voz: float = 0.0
var _saltando: bool = false
## V2-pulido: panel de comparación de armas en columnas (pasos de opciones con "comparar": [equipada, nueva]).
var comparacion: ComparacionArmas
static var _regex_enfasis: RegEx


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_caja = PanelContainer.new()
	var marco: StyleBoxTexture = Arte.estilo(&"panel_destacado")
	if marco != null:
		_caja.add_theme_stylebox_override("panel", marco)
	_caja.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_caja.offset_top = -210.0
	_caja.offset_left = 120.0
	_caja.offset_right = -120.0
	_caja.offset_bottom = -24.0
	# V2.5 (B-074): con muchas opciones (cerradura: 5) o texto grande el panel crece hacia arriba; antes crecía hacia
	# abajo y las últimas opciones quedaban fuera de la pantalla.
	_caja.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_caja)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	_caja.add_child(fila)
	var recuadro: Control = Control.new()
	recuadro.custom_minimum_size = Vector2(150, 150)
	fila.add_child(recuadro)
	_marcador = ColorRect.new()
	_marcador.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	recuadro.add_child(_marcador)
	_inicial = Label.new()
	_inicial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inicial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inicial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_inicial.add_theme_font_size_override("font_size", 64)
	_inicial.add_theme_color_override("font_color", Paleta.FONDO)
	recuadro.add_child(_inicial)
	_retrato = TextureRect.new()
	_retrato.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	recuadro.add_child(_retrato)
	var columna: VBoxContainer = VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(columna)
	_nombre = Label.new()
	_nombre.add_theme_font_size_override("font_size", 22)
	columna.add_child(_nombre)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.scroll_active = false
	_texto.fit_content = false
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.add_theme_font_size_override("font_size", 20)
	columna.add_child(_texto)
	_lista = VBoxContainer.new()
	columna.add_child(_lista)
	_indicador = Label.new()
	_actualizar_indicador()
	_indicador.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_indicador.add_theme_font_size_override("font_size", 14)
	_indicador.add_theme_color_override("font_color", Paleta.JUGADOR)
	_indicador.visible = false
	columna.add_child(_indicador)
	Eventos.dispositivo_cambiado.connect(_al_cambiar_dispositivo)
	Ajustes.cambiado.connect(_al_cambiar_ajuste)
	_caja.hide()


## Muestra una lista de pasos (ver DatosDialogos). Emite `terminado` al final o al elegir una opción.
func mostrar(pasos: Array[Dictionary]) -> void:
	_pasos = pasos
	_indice = -1
	_abierto = true
	_caja.show()
	if Efectos.activados() and _caja.is_inside_tree():
		_caja.modulate.a = 0.0
		_caja.offset_top = -174.0
		_caja.offset_bottom = 12.0
		var anim: Tween = _caja.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true).set_parallel(true)
		anim.tween_property(_caja, ^"modulate:a", 1.0, 0.2).set_ease(Tween.EASE_OUT)
		anim.tween_property(_caja, ^"offset_top", -210.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		anim.tween_property(_caja, ^"offset_bottom", -24.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	# Fase 6: la música baja un 30 % mientras hay diálogo (los avisos que avanzan solos no la tocan).
	if auto <= 0.0:
		Sonido.atenuar(_motivo_musica(), true)
	_siguiente()


func _motivo_musica() -> StringName:
	return StringName("dialogo_%d" % get_instance_id())


func _exit_tree() -> void:
	# V2.2: si la caja se libera con una opción enfocada, se suelta el foco mientras el botón sigue vivo; si no, su
	# reacción a perder el foco (AnimacionUI) llegaría con el botón ya liberado («Lambda capture … freed»).
	var foco: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if foco != null and is_ancestor_of(foco):
		foco.release_focus()
	Sonido.atenuar(_motivo_musica(), false)
	soltar_voz()
	if Eventos.dispositivo_cambiado.is_connected(_al_cambiar_dispositivo):
		Eventos.dispositivo_cambiado.disconnect(_al_cambiar_dispositivo)
	if Ajustes.cambiado.is_connected(_al_cambiar_ajuste):
		Ajustes.cambiado.disconnect(_al_cambiar_ajuste)


func _al_cambiar_dispositivo(_tipo: StringName) -> void:
	_actualizar_indicador()


func _al_cambiar_ajuste(clave: String) -> void:
	if clave in ["teclas", "iconos_mando", "idioma"]:
		_actualizar_indicador()


func _actualizar_indicador() -> void:
	if is_instance_valid(_indicador):
		_indicador.text = tr("DIALOGO_SIGUE_DIN") % Controles.texto_de(&"interactuar")


## Teclas que, mantenidas, saltan una cinemática (E o Esc; el ataque no cuenta para no saltar por venir disparando).
static func saltar_pulsado() -> bool:
	return Input.is_action_pressed("interactuar") or Input.is_action_pressed("ui_cancel")


func abierto() -> bool:
	return _abierto


func linea_actual() -> String:
	return _texto_crudo


func opciones_visibles() -> Array[Dictionary]:
	return _opciones


func completo() -> bool:
	return _texto.visible_characters < 0 or _texto.visible_characters >= _texto.get_total_character_count()


## Resalta palabras clave en MAYÚSCULAS con efecto [shake] de BBCode cuando los efectos de pantalla están activos.
static func formatear_enfasis(crudo: String, con_efectos: bool) -> String:
	var limpio: String = crudo.replace("[", "[lb]")
	if not con_efectos:
		return limpio
	if _regex_enfasis == null:
		_regex_enfasis = RegEx.new()
		_regex_enfasis.compile("\\b([A-ZÁÉÍÓÚÜÑ0-9//_-]{4,})\\b")
	var salida: String = ""
	var cursor: int = 0
	for m: RegExMatch in _regex_enfasis.search_all(limpio):
		var ini: int = m.get_start()
		var fin: int = m.get_end()
		salida += limpio.substr(cursor, ini - cursor)
		salida += "[shake rate=16 level=4]" + m.get_string(1) + "[/shake]"
		cursor = fin
	salida += limpio.substr(cursor)
	return salida


## Completa la línea si se está escribiendo; si no, pasa a la siguiente.
func avanzar() -> void:
	if not _abierto or not _opciones.is_empty():
		return
	if not completo():
		_texto.visible_characters = -1
		return
	Sonido.sfx(&"dialogo_avanza")
	_siguiente()


## Salta todas las líneas hasta las opciones (o hasta el final).
func saltar() -> void:
	# V2.6: las líneas que se saltan no suenan.
	soltar_voz()
	_saltando = true
	while _abierto and _opciones.is_empty():
		_texto.visible_characters = -1
		_siguiente()
	_saltando = false


func elegir(id: StringName) -> bool:
	for opcion: Dictionary in _opciones:
		if opcion["id"] == id and not opcion.has("bloqueo"):
			Sonido.sfx(&"decision")
			_cerrar(id)
			return true
	return false


func _siguiente() -> void:
	_indice += 1
	if _indice >= _pasos.size():
		_cerrar(&"")
		return
	var paso: Dictionary = _pasos[_indice]
	_espera = 0.0
	_tiempo_linea = 0.0
	_letras = 0.0
	for hijo: Node in _lista.get_children():
		hijo.queue_free()
	_opciones.clear()
	_quitar_comparacion()
	if paso.has("opciones"):
		# V2-pulido: un paso de opciones puede traer su línea (quien/texto) y el panel de comparación de armas.
		if paso.has("quien"):
			_poner_linea(paso)
		_texto.visible_characters = -1
		if paso.has("comparar"):
			var armas: Array = paso["comparar"]
			comparacion = ComparacionArmas.crear(armas[0], armas[1])
			add_child(comparacion)
			# Detrás de la caja del diálogo: si el texto es largo, nunca tapa el título ni las opciones.
			move_child(comparacion, 0)
		_mostrar_opciones(paso["opciones"])
		return
	_poner_linea(paso)


func _poner_linea(paso: Dictionary) -> void:
	var quien: StringName = paso["quien"]
	var personaje: Dictionary = DatosDialogos.PERSONAJES[quien]
	_nombre.text = tr(personaje["nombre"])
	_nombre.add_theme_color_override("font_color", personaje["color"])
	_marcador.color = personaje["color"]
	_inicial.text = tr(personaje["nombre"]).left(1)
	_quien = quien
	_hablando = false
	_retrato.texture = _cargar_retrato(quien)
	_retrato.position.y = 0.0
	_inicial.visible = _retrato.texture == null
	_marcador.visible = _retrato.texture == null
	_texto_crudo = Descripciones.texto(String(paso["texto"])) if String(paso["texto"]).begins_with("EVT_") or String(paso["texto"]).begins_with("PACTO_") else tr(paso["texto"])
	# V2.2: líneas con argumentos (p. ej. las copias que guarda gc en el poscréditos).
	if paso.has("args"):
		_texto_crudo = _texto_crudo % paso["args"]
	_texto.text = formatear_enfasis(_texto_crudo, Efectos.destellos())
	_texto.visible_characters = -1 if instantaneo else 0
	_iniciar_voz(paso)
	if Efectos.activados() and _retrato.texture != null and _retrato.is_inside_tree():
		Efectos.pulso_ui(_retrato, 1.07, 0.14)


func _cargar_retrato(quien: StringName, habla: bool = false) -> Texture2D:
	return Arte.retrato(quien, habla)


## V2.6: al empezar a mostrarse una línea se pide su voz (DatosVoces.clave_de_paso es la regla única). Con voz: no suena el
## blip del letra a letra, el texto se reparte para acabar un poco antes que el audio y, si avanza sola, no pasa antes de que
## acabe la voz y su cola. Sin voz (sin archivo, apagada, bot, línea con formato) todo va como siempre.
func _iniciar_voz(paso: Dictionary) -> void:
	var anterior: String = _voz_clave
	var anterior_id: int = _voz_id
	_voz_clave = ""
	_voz_id = 0
	_seg_letra = DatosDialogos.LETRA
	_previsto = 0.0
	_cola_voz = 0.0
	var clave: String = "" if instantaneo or _saltando else DatosVoces.clave_de_paso(paso, TranslationServer.translate(String(paso["texto"])))
	var duracion: float = Sonido.reproducir_voz(clave) if clave != "" else 0.0
	if duracion > 0.0:
		_voz_clave = clave
		_voz_id = Sonido.id_voz()
		var letras: int = _texto.get_total_character_count()
		# La voz dura segundos reales y el letra a letra avanza con delta escalado (Accesibilidad › velocidad): se pasa a
		# segundos de juego para que el texto acabe con la voz a cualquier velocidad.
		_seg_letra = DatosVoces.ritmo_letra(duracion * maxf(Engine.time_scale, 0.01), letras)
		_previsto = float(letras) * DatosDialogos.LETRA + auto
	elif anterior != "" and Sonido.id_voz() == anterior_id:
		# La línea anterior seguía hablando y esta no tiene voz: se corta.
		Sonido.detener_voz()


## ¿Sigue sonando la voz de la línea actual?
func voz_sonando() -> bool:
	return _voz_clave != "" and Sonido.voz_sonando() and Sonido.id_voz() == _voz_id


## Corta la voz propia (si sigue sonando) y la olvida: al cerrar, saltar o liberar la caja el ducking se suelta siempre.
func soltar_voz() -> void:
	if _voz_clave != "" and Sonido.id_voz() == _voz_id:
		Sonido.detener_voz()
	_voz_clave = ""
	_voz_id = 0


## Mientras se escribe la línea el retrato alterna con su variante "habla" y rebota suavemente; al acabar, reposa.
func _animar_retrato() -> void:
	if _retrato.texture == null or _quien == &"":
		return
	var escribiendo: bool = not completo() or voz_sonando()
	var habla: bool = escribiendo and int(_tiempo_linea / DatosArte.RETRATO_HABLA) % 2 == 1
	if habla != _hablando:
		_hablando = habla
		_retrato.texture = _cargar_retrato(_quien, habla)
	if Efectos.activados() and escribiendo:
		_retrato.position.y = -absf(sin(_tiempo_linea * 18.0)) * 4.0
	elif _retrato.position.y != 0.0:
		_retrato.position.y = 0.0


func _mostrar_opciones(opciones: Array) -> void:
	var foco: Button = null
	var cascada: Array[Control] = []
	for fila: Dictionary in opciones:
		_opciones.append(fila)
		var boton: Button = Button.new()
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var texto: String = tr(fila["texto"])
		# V2.5: opciones con su coste (p. ej. las de una cerradura).
		if fila.has("args"):
			texto = texto % fila["args"]
		if fila.has("bloqueo"):
			boton.disabled = true
			var motivo: String = tr(fila["bloqueo"])
			if fila.has("bloqueo_args"):
				motivo = motivo % fila["bloqueo_args"]
			texto = _tachar(texto) + "  —  " + motivo
		boton.text = texto
		# Comandos de terminal y pactos con su icono.
		boton.icon = Arte.icono(StringName(fila["id"]), 16, "comandos")
		boton.pressed.connect(elegir.bind(fila["id"]))
		# V2-pulido: con el panel de comparación, la opción enfocada o bajo el ratón resalta la columna del arma con la que te quedas.
		if fila.has("lado"):
			var resaltar_lado: Callable = func() -> void:
				if is_instance_valid(comparacion):
					comparacion.resaltar(int(fila["lado"]))
			boton.focus_entered.connect(resaltar_lado)
			boton.mouse_entered.connect(resaltar_lado)
		_lista.add_child(boton)
		AnimacionUI.conectar_boton(boton, &"")
		cascada.append(boton)
		if foco == null and not boton.disabled:
			foco = boton
	if foco != null and is_inside_tree():
		foco.set_meta(&"silencio_foco", true)
		foco.grab_focus()
		foco.remove_meta(&"silencio_foco")
	AnimacionUI.cascada(cascada, 0.055, 0.18)


static func _tachar(texto: String) -> String:
	var salida: String = ""
	for letra: String in texto:
		salida += letra + "̶"
	return salida


func _quitar_comparacion() -> void:
	if is_instance_valid(comparacion):
		comparacion.queue_free()
	comparacion = null


func _cerrar(opcion: StringName) -> void:
	_quitar_comparacion()
	_abierto = false
	soltar_voz()
	Sonido.atenuar(_motivo_musica(), false)
	_opciones.clear()
	if is_instance_valid(_caja):
		_caja.hide()
	terminado.emit(opcion)


func _process(delta: float) -> void:
	_tiempo_linea += delta
	if not _abierto or not _opciones.is_empty():
		if is_instance_valid(_indicador):
			_indicador.visible = false
		return
	_animar_retrato()
	var ya_completo: bool = completo()
	if is_instance_valid(_indicador):
		_indicador.visible = ya_completo and auto <= 0.0 and Efectos.activados()
		if _indicador.visible:
			_indicador.modulate.a = 0.4 + 0.6 * (0.5 + 0.5 * sin(_tiempo_linea * 6.0))
	if not ya_completo:
		var antes: int = floori(_letras)
		_letras += delta / _seg_letra
		_texto.visible_characters = floori(_letras)
		if _voz_clave == "" and floori(_letras) / 3 != antes / 3:
			Sonido.sfx(&"dialogo_letra", null, DatosSonido.TONO_NPC.get(_quien, 1.0))
		return
	if auto > 0.0:
		_espera += delta
		if _voz_clave != "":
			# V2.6: con voz, la línea no avanza antes de que acabe el audio y su cola, ni antes de lo que dura hoy.
			if voz_sonando():
				_cola_voz = 0.0
				return
			_cola_voz += delta
			if _cola_voz < DatosVoces.COLA or _tiempo_linea < _previsto:
				return
		if _espera >= auto:
			_siguiente()


func _input(evento: InputEvent) -> void:
	if not _abierto:
		return
	# V2.5 (revisión Codex, P3): con la lista de opciones abierta (p. ej. la de una cerradura), Esc/Atrás elige la salida
	# explícita («Dejarla cerrada») en vez de no hacer nada.
	if not _opciones.is_empty():
		if evento.is_action_pressed("ui_cancel") and elegir(&"salir"):
			get_viewport().set_input_as_handled()
		return
	var ataque: bool = evento.is_action_pressed("atacar") and _tiempo_linea >= DatosDialogos.IGNORAR_ATAQUE
	var pulsado: bool = evento.is_action_pressed("interactuar") or ataque or evento.is_action_pressed("ui_accept")
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT and _tiempo_linea >= DatosDialogos.IGNORAR_ATAQUE:
		pulsado = true
	if evento.is_action_pressed("ui_cancel"):
		saltar()
		get_viewport().set_input_as_handled()
	elif pulsado:
		avanzar()
		get_viewport().set_input_as_handled()
