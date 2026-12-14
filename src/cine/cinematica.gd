class_name Cinematica
extends Node2D

## Reproductor de guiones de cinemática (ver GuionesCine). Cada paso es un diccionario con "t" (tipo):
## fondo, actor, mover, animar, quitar, camara, esperar, linea, terminal, titulo, fundido, glitch, sacudida, sonido, musica,
## y desde la fase 6: pose (animación del sprite), retrato (retrato grande que entra por un lado con su nombre), fx
## (efecto de un uso en una posición) y particulas. Con escena lleva bandas de cine que entran al empezar; los actores
## corren mientras se mueven y miran hacia donde van.
## V2.2 (finales al nivel de las cinemáticas de jefe): escenario (decorado dibujado por código, EscenarioCine) y
## escenario_animar (tween de una de sus propiedades), rotulo (cartel grande que se descifra con fantasmas de glitch),
## susurro (línea pequeña de «gc» abajo), nota (aviso discreto fijo en una esquina), destello (fogonazo de color, solo con
## «glitch y destellos»); "terminal" y "linea" aceptan "args" para textos con %d/%s.
## Las duraciones van en "s". Se salta manteniendo E, Esc o ataque; en modo bot se salta sola.

signal terminada(saltada: bool)

var pasos: Array[Dictionary] = []
var bot: bool = false
## Sin escena: solo líneas y textos sobre el juego (jefes); con escena: fondo, actores y cámara propios.
var escena: bool = true
var indice: int = -1
var acabada: bool = false

var _espera: float = 0.0
var _mantener: float = 0.0
var _en_linea: bool = false
var _actores: Dictionary[StringName, ActorCine] = {}
var _escena: Node2D
var _fondo: Polygon2D
var _camara: Camera2D
var _capa: CanvasLayer
var _terminal: Label
var _titulo: Label
var _velo: ColorRect
var _aviso: Label
var _dialogo: Dialogo
## V2.6: ¿pidió esta cinemática alguna voz? (al acabar o salir la corta y suelta el ducking).
var _voz_propia: String = ""  # clave de la voz que pidió esta cinemática ("" = ninguna)
var _voz_propia_id: int = 0  # su reproducción (Sonido.id_voz): otra reproducción de la misma clave no es nuestra
## Bandas de cine (arriba y abajo) y retrato grande de presentación.
var _bandas: Array[ColorRect] = []
var _retrato: TextureRect
var _retrato_nombre: Label
## V2.2: decorados, cartel que se descifra, susurro, nota y destello (se crean al primer uso).
var _escenarios: Dictionary[StringName, EscenarioCine] = {}
var _rotulo: Label
var _rotulo_sub: Label
var _rotulo_fantasmas: Array[Label] = []
var _rotulo_raya: ColorRect
var _rotulo_texto: String = ""
var _rotulo_t: float = -1.0
var _rotulo_dur: float = 0.0
var _susurro: Label
var _nota: Label
var _destello: ColorRect
## V2.2: las cinemáticas con escena (finales, créditos, coda, poscréditos, intro) tapan la HUD entera (también la del
## Arcade y el rótulo MODO PRUEBA, que cuelgan de ella). Contador compartido: en la cadena final → créditos → poscréditos
## la HUD solo vuelve cuando acaba la última.
static var _tapadas: int = 0
static var _huds: Array[Array] = []
var _tapa_hud: bool = false


class ActorCine extends Node2D:
	var id: StringName
	var color: Color = Color.WHITE:
		set(valor):
			color = valor
			queue_redraw()
	var radio: float = 7.0
	var figura: Figura

	## Corre hacia `destino` en `duracion` (anima "correr" y se voltea) y vuelve a "quieto" al llegar.
	func ir(destino: Vector2, duracion: float, tween: Tween) -> void:
		if figura != null:
			figura.mirar(destino - position)
			figura.animar(&"correr")
		tween.tween_property(self, "position", destino, duracion).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(func() -> void:
			if figura != null:
				figura.animar(&"quieto"))

	func _ready() -> void:
		var sprite: StringName = DatosArte.ACTORES_CINE.get(id, id)
		if id == &"null":
			sprite = Arte.id_jugador(StringName(Juego.partida.get("clase", DatosClases.ORDEN[0])))
		figura = Figura.crear(self, sprite, radio)
		if figura != null:
			figura.scale = Vector2.ONE * maxf(1.0, radio / DatosArte.RADIO_ACTOR_CINE)
			# V2-4: NULL sale en la cinemática con la skin de su clase.
			if id == &"null":
				var clase_cine: StringName = StringName(Juego.partida.get("clase", DatosClases.ORDEN[0]))
				figura.aplicar_skin(DatosSkins.skin_de(Guardado.historia, clase_cine, Juego.meta), DatosSkins.visor_elegido(Guardado.historia))

	func _draw() -> void:
		if figura != null:
			return
		draw_circle(Vector2.ZERO, radio, color)
		draw_circle(Vector2.ZERO, radio, Color.WHITE, false, 1.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = DatosArte.Z_CINE
	_escena = Node2D.new()
	add_child(_escena)
	_fondo = Polygon2D.new()
	_fondo.polygon = PackedVector2Array([Vector2(-4000, -4000), Vector2(4000, -4000), Vector2(4000, 4000), Vector2(-4000, 4000)])
	_fondo.color = Paleta.FONDO
	_fondo.z_index = DatosArte.Z_FONDO
	_escena.add_child(_fondo)
	_camara = Camera2D.new()
	_camara.zoom = Vector2.ONE * DatosZonas.CAMARA_ZOOM
	_escena.add_child(_camara)
	_escena.visible = escena
	if escena and Efectos.activados():
		_escena.add_child(Particulas.ambiente(Rect2(-240, -140, 480, 280), Paleta.JUGADOR))
	if escena and DisplayServer.get_name() != "headless":
		_camara.make_current()
	_capa = CanvasLayer.new()
	_capa.layer = 18
	add_child(_capa)
	_terminal = Label.new()
	# Anclado al ancho real de la pantalla (B-026: con aspect expand no siempre mide 1280×720).
	_terminal.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_terminal.offset_left = 60.0
	_terminal.offset_right = -60.0
	# V2.2: bajo la barra de cine y con alto para 150 % de texto (DatosDialogos.TERMINAL_ALTO).
	_terminal.offset_top = DatosDialogos.CINE_BANDA + 16.0
	_terminal.offset_bottom = DatosDialogos.CINE_BANDA + 16.0 + DatosDialogos.TERMINAL_ALTO
	_terminal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_terminal.add_theme_color_override("font_color", DatosDialogos.PERSONAJES[&"terminal"]["color"])
	_terminal.add_theme_font_size_override("font_size", 22)
	_capa.add_child(_terminal)
	_titulo = Label.new()
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo.add_theme_font_size_override("font_size", 40)
	_titulo.add_theme_color_override("font_color", Paleta.TINTA)
	_titulo.modulate.a = 0.0
	_capa.add_child(_titulo)
	_velo = ColorRect.new()
	_velo.color = Color.BLACK
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.modulate.a = 0.0
	_capa.add_child(_velo)
	_aviso = Label.new()
	_aviso.text = texto_saltar()
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_aviso.offset_left = -420.0
	_aviso.offset_right = -24.0
	_aviso.offset_top = 16.0
	_aviso.offset_bottom = 44.0
	_aviso.modulate.a = 0.5
	_capa.add_child(_aviso)
	_crear_bandas()
	if escena:
		_tapar_hud()
	_retrato = TextureRect.new()
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_retrato.size = Vector2.ONE * DatosDialogos.CINE_RETRATO
	_retrato.position = Vector2(tamano_pantalla().x, tamano_pantalla().y * 0.5 - DatosDialogos.CINE_RETRATO * 0.5)
	_retrato.modulate.a = 0.0
	_capa.add_child(_retrato)
	_retrato_nombre = Label.new()
	_retrato_nombre.add_theme_font_size_override("font_size", 46)
	_retrato_nombre.add_theme_color_override("font_outline_color", Paleta.FONDO)
	_retrato_nombre.add_theme_constant_override("outline_size", 8)
	_retrato_nombre.position = Vector2(80, tamano_pantalla().y * 0.5 - 60.0)
	_retrato_nombre.modulate.a = 0.0
	_capa.add_child(_retrato_nombre)
	_dialogo = Dialogo.new()
	_dialogo.auto = DatosDialogos.ESPERA_LINEA
	_dialogo.instantaneo = bot
	_dialogo.terminado.connect(_fin_linea)
	add_child(_dialogo)
	Eventos.dispositivo_cambiado.connect(_refrescar_salto)
	Ajustes.cambiado.connect(_al_cambiar_ajuste)
	if bot:
		saltar.call_deferred()


func _exit_tree() -> void:
	_detener_voz()
	_destapar_hud()
	if Eventos.dispositivo_cambiado.is_connected(_refrescar_salto):
		Eventos.dispositivo_cambiado.disconnect(_refrescar_salto)
	if Ajustes.cambiado.is_connected(_al_cambiar_ajuste):
		Ajustes.cambiado.disconnect(_al_cambiar_ajuste)


## Aviso de salto con la tecla o el botón del dispositivo en uso.
func texto_saltar() -> String:
	return tr("CINE_SALTAR_DIN") % [Controles.texto_de(&"interactuar"), Controles.texto_de(&"ui_cancel")]


func _refrescar_salto(_tipo: StringName = &"") -> void:
	if is_instance_valid(_aviso):
		_aviso.text = texto_saltar()


func _al_cambiar_ajuste(clave: String) -> void:
	if clave in ["teclas", "iconos_mando", "idioma"]:
		_refrescar_salto()


func _input(evento: InputEvent) -> void:
	ControlHumano.detectar(evento)


## Tamaño visible de la pantalla (con aspect expand puede ser más ancho o más alto que 1280×720).
func tamano_pantalla() -> Vector2:
	return get_viewport().get_visible_rect().size


func actor(id: StringName) -> ActorCine:
	return _actores.get(id)


func saltar() -> void:
	if acabada:
		return
	_terminar(true)


## Bandas negras de cine que entran desde los bordes (solo con escena propia).
func _crear_bandas() -> void:
	if not escena:
		return
	for arriba: bool in [true, false]:
		var banda: ColorRect = ColorRect.new()
		banda.color = Color.BLACK
		banda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banda.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if arriba else Control.PRESET_BOTTOM_WIDE)
		banda.offset_top = -DatosDialogos.CINE_BANDA if arriba else 0.0
		banda.offset_bottom = 0.0 if arriba else DatosDialogos.CINE_BANDA
		_capa.add_child(banda)
		_capa.move_child(banda, 0)
		_bandas.append(banda)
		var desplazamiento: float = DatosDialogos.CINE_BANDA if arriba else -DatosDialogos.CINE_BANDA
		var entrada: Tween = _tween().set_parallel(true)
		entrada.tween_property(banda, "offset_top", banda.offset_top + desplazamiento, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		entrada.tween_property(banda, "offset_bottom", banda.offset_bottom + desplazamiento, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func bandas() -> int:
	return _bandas.size()


func _terminar(saltada: bool) -> void:
	acabada = true
	_detener_voz()
	_destapar_hud()
	_en_linea = false
	if is_instance_valid(_dialogo):
		_dialogo.hide()
	terminada.emit(saltada)


func _process(delta: float) -> void:
	if acabada:
		return
	if Dialogo.saltar_pulsado():
		_mantener += delta
		_aviso.modulate.a = 1.0
		if _mantener >= DatosDialogos.SALTAR_MANTENER:
			saltar()
			return
	else:
		_mantener = 0.0
	if _camara.is_current():
		_camara.offset = Efectos.desplazamiento(delta)
	if _rotulo_t >= 0.0:
		_avanzar_rotulo(delta)
	if _en_linea:
		return
	_espera -= delta
	while _espera <= 0.0 and not _en_linea and not acabada:
		indice += 1
		if indice >= pasos.size():
			_terminar(false)
			return
		_ejecutar(pasos[indice])


func _tween() -> Tween:
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)


func _ejecutar(paso: Dictionary) -> void:
	var duracion: float = float(paso.get("s", 0.0))
	var esperar: bool = paso.get("esperar", true)
	match String(paso["t"]):
		"fondo":
			_fondo.color = paso["color"]
		"actor":
			var nuevo: ActorCine = ActorCine.new()
			nuevo.id = paso["id"]
			nuevo.color = paso.get("color", DatosDialogos.PERSONAJES.get(nuevo.id, {}).get("color", Color.WHITE))
			nuevo.radio = float(paso.get("radio", 7.0))
			nuevo.position = paso.get("pos", Vector2.ZERO)
			nuevo.modulate.a = float(paso.get("alfa", 1.0))
			_escena.add_child(nuevo)
			_actores[nuevo.id] = nuevo
		"mover":
			var mover: ActorCine = actor(paso["id"])
			if mover != null:
				mover.ir(paso["pos"], maxf(duracion, 0.01), _tween())
		"animar":
			var animado: ActorCine = actor(paso["id"])
			if animado != null:
				_tween().tween_property(animado, paso["prop"], paso["valor"], maxf(duracion, 0.01))
		"quitar":
			var quitado: ActorCine = actor(paso["id"])
			if quitado != null:
				_actores.erase(quitado.id)
				quitado.queue_free()
			# V2.2: también los decorados (EscenarioCine) por su id.
			var decorado_fuera: EscenarioCine = _escenarios.get(StringName(paso["id"]))
			if decorado_fuera != null:
				_escenarios.erase(StringName(paso["id"]))
				decorado_fuera.queue_free()
		"camara":
			var camara: Tween = _tween().set_parallel()
			camara.tween_property(_camara, "position", paso.get("pos", _camara.position), maxf(duracion, 0.01))
			camara.tween_property(_camara, "zoom", Vector2.ONE * float(paso.get("zoom", _camara.zoom.x)), maxf(duracion, 0.01))
		"esperar":
			esperar = true
		"linea":
			_en_linea = true
			var fila_linea: Dictionary = {"quien": paso["quien"], "texto": paso["texto"]}
			if paso.has("args"):
				fila_linea["args"] = paso["args"]
			var linea: Array[Dictionary] = [fila_linea]
			_dialogo.mostrar(linea)
		"terminal":
			var escrito: String = texto_de(paso)
			_terminal.text += ("\n" if not _terminal.text.is_empty() else "") + escrito
			# V2.6: con voz no suena el blip y el plano no avanza antes de que acabe la voz y su cola.
			var voz_terminal: float = _voz_de_paso(paso)
			if voz_terminal <= 0.0:
				Sonido.sfx(&"dialogo_letra", null, 0.85)
			if duracion <= 0.0:
				duracion = escrito.length() * DatosDialogos.LETRA + DatosDialogos.ESPERA_LINEA
			if voz_terminal > 0.0:
				duracion = DatosVoces.duracion_con_voz(duracion, voz_terminal)
		"limpiar_terminal":
			_terminal.text = ""
		"titulo":
			_titulo.text = tr(paso["texto"])
			_titulo.pivot_offset = tamano_pantalla() * 0.5
			var titulo: Tween = _tween()
			if Efectos.activados():
				_titulo.scale = Vector2(0.94, 0.94)
				titulo.set_parallel(true)
				titulo.tween_property(_titulo, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			titulo.tween_property(_titulo, "modulate:a", 1.0, 0.4)
			titulo.chain().tween_interval(maxf(duracion - 0.8, 0.0))
			titulo.chain().tween_property(_titulo, "modulate:a", 0.0, 0.4)
		"fundido":
			_tween().tween_property(_velo, "modulate:a", float(paso.get("a", 1.0)), maxf(duracion, 0.01))
		"glitch":
			Efectos.glitch(float(paso.get("f", 6.0)), duracion)
			Sonido.sfx(&"glitch")
			# Sin "glitch/destellos" (Opciones) no hay fogonazo rojo.
			if not bool(Ajustes.valores.get("destellos", true)):
				_espera += duracion if esperar else 0.0
				return
			var parpadeo: Tween = _tween()
			_velo.color = Paleta.ENEMIGO
			parpadeo.tween_property(_velo, "modulate:a", 0.45, duracion * 0.25)
			parpadeo.tween_property(_velo, "modulate:a", 0.0, duracion * 0.75)
			parpadeo.tween_callback(func() -> void: _velo.color = Color.BLACK)
		"sacudida":
			Efectos.sacudir(float(paso.get("f", 4.0)), duracion)
		"sonido":
			Sonido.sfx(StringName(paso["id"]))
		"musica":
			Sonido.musica(StringName(paso["id"]))
		"pose":
			var posado: ActorCine = actor(paso["id"])
			if posado != null and posado.figura != null:
				posado.figura.animar(StringName(paso["anim"]), true)
		"retrato":
			_mostrar_retrato(StringName(paso["id"]), duracion)
		"fx":
			var lugar: Node2D = _escena if escena else get_tree().current_scene as Node2D
			if lugar != null and Arte.graficos():
				Fx.lanzar(lugar, StringName(paso["id"]), paso.get("pos", Vector2.ZERO), Vector2.RIGHT, float(paso.get("escala", 1.0)), paso.get("color", Color.WHITE))
		"particulas":
			if escena and Efectos.activados():
				Particulas.lanzar(_escena, StringName(paso["id"]), paso.get("pos", Vector2.ZERO))
		"luz":
			if escena and Efectos.activados():
				var padre_luz: Node = _escena
				if paso.has("actor"):
					var dueno: ActorCine = actor(paso["actor"])
					if dueno != null:
						padre_luz = dueno
				var luz_cine: PointLight2D = Luces.crear(padre_luz, &"objeto", paso.get("pos", Vector2.ZERO), paso.get("color", Paleta.JUGADOR))
				if luz_cine != null:
					luz_cine.texture_scale = float(paso.get("escala", 2.0))
					luz_cine.energy = float(paso.get("energia", 1.1))
					if duracion > 0.0:
						var tw_luz: Tween = _tween()
						tw_luz.tween_property(luz_cine, ^"energy", 0.0, duracion)
						tw_luz.tween_callback(luz_cine.queue_free)
		"escenario":
			_poner_escenario(paso)
		"escenario_animar":
			var decorado: EscenarioCine = _escenarios.get(StringName(paso["id"]))
			if decorado != null:
				_tween().tween_property(decorado, String(paso["prop"]), paso["valor"], maxf(duracion, 0.01)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		"rotulo":
			_mostrar_rotulo(paso, duracion)
		"susurro":
			var voz_susurro: float = _voz_de_paso(paso)
			_mostrar_susurro(texto_de(paso), duracion, voz_susurro)
			if voz_susurro > 0.0:
				duracion = DatosVoces.duracion_con_voz(duracion, voz_susurro)
		"nota":
			_mostrar_nota(texto_de(paso))
		"destello":
			_fogonazo(paso.get("color", Color.WHITE), duracion)
		_:
			push_error("Paso de cinemática desconocido: %s" % paso["t"])
	_espera += duracion if esperar else 0.0


## Retrato grande que entra por la derecha con el nombre a la izquierda, se queda `duracion` y sale.
func _mostrar_retrato(id: StringName, duracion: float) -> void:
	_retrato.texture = Arte.retrato(id)
	var personaje: Dictionary = DatosDialogos.PERSONAJES.get(id, {})
	_retrato_nombre.text = tr(String(personaje.get("nombre", String(id).to_upper()))).to_upper()
	_retrato_nombre.add_theme_color_override("font_color", personaje.get("color", Paleta.ENEMIGO))
	var pantalla: Vector2 = tamano_pantalla()
	_retrato.position.y = pantalla.y * 0.5 - DatosDialogos.CINE_RETRATO * 0.5
	_retrato_nombre.position.y = pantalla.y * 0.5 - 60.0
	var dentro: float = pantalla.x - DatosDialogos.CINE_RETRATO - 60.0
	var animacion: Tween = _tween().set_parallel(true)
	animacion.tween_property(_retrato, "position:x", dentro, 0.35).from(pantalla.x).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animacion.tween_property(_retrato, "modulate:a", 1.0, 0.2)
	animacion.tween_property(_retrato_nombre, "modulate:a", 1.0, 0.3)
	animacion.tween_property(_retrato_nombre, "position:x", 80.0, 0.35).from(20.0)
	animacion.chain().tween_interval(maxf(duracion - 0.7, 0.2))
	animacion.chain().tween_property(_retrato, "modulate:a", 0.0, 0.3)
	animacion.parallel().tween_property(_retrato_nombre, "modulate:a", 0.0, 0.3)


## V2.6: pide la voz de un paso de texto (terminal, susurro). Devuelve su duración o 0.0 (sin archivo, apagada, bot, con
## formato o paso sin voz). Las líneas «linea» las habla su Dialogo.
func _voz_de_paso(paso: Dictionary) -> float:
	if bot:
		return 0.0
	var clave: String = DatosVoces.clave_de_paso(paso, tr(String(paso.get("texto", ""))))
	var duracion: float = Sonido.reproducir_voz(clave) if clave != "" else 0.0
	if duracion > 0.0:
		_voz_propia = clave
		_voz_propia_id = Sonido.id_voz()
	# La voz suena en tiempo real y el plano cuenta con el reloj del juego (Accesibilidad › velocidad): se pasa a
	# segundos de juego para que el plano no siga mudo ni la corte al ir más lento o más rápido.
	return duracion * maxf(Engine.time_scale, 0.01)


## Al acabar, saltar o salir del árbol la voz se corta y el ducking se suelta (sin fugas).
func _detener_voz() -> void:
	if is_instance_valid(_dialogo):
		_dialogo.soltar_voz()
	if _voz_propia != "":
		# Solo se corta si sigue sonando LA MISMA voz: otra que iniciara otro componente después no es nuestra.
		var mia: int = _voz_propia_id
		_voz_propia = ""
		_voz_propia_id = 0
		if Sonido.voz_sonando() and Sonido.id_voz() == mia:
			Sonido.detener_voz()


func _fin_linea(_opcion: StringName) -> void:
	_en_linea = false
	_espera = 0.0


# --- V2.2: decorados, cartel que se descifra, susurro, nota y destello ---

## Texto traducido de un paso, con sus "args" si los trae.
func texto_de(paso: Dictionary) -> String:
	var texto: String = tr(String(paso.get("texto", "")))
	if paso.has("args"):
		texto = texto % paso["args"]
	return texto


func escenario_de(id: StringName) -> EscenarioCine:
	return _escenarios.get(id)


func _poner_escenario(paso: Dictionary) -> void:
	var id: StringName = StringName(paso.get("id", paso.get("tipo", &"nucleo")))
	if _escenarios.has(id) and is_instance_valid(_escenarios[id]):
		_escenarios[id].queue_free()
	var decorado: EscenarioCine = EscenarioCine.new()
	decorado.tipo = StringName(paso.get("tipo", id))
	decorado.position = paso.get("pos", Vector2.ZERO)
	decorado.z_index = int(paso.get("z", -1))
	decorado.scale = Vector2.ONE * float(paso.get("escala", 1.0))
	for prop: String in ["tono", "tono_b", "luz", "abierto", "encendidas", "grieta", "haz", "presencia", "mezcla"]:
		if paso.has(prop):
			decorado.set(prop, paso[prop])
	_escena.add_child(decorado)
	_escenarios[id] = decorado


func _etiqueta(tam: int, color: Color, contorno: int) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.add_theme_font_size_override("font_size", tam)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_color_override("font_outline_color", Paleta.FONDO)
	etiqueta.add_theme_constant_override("outline_size", contorno)
	etiqueta.modulate.a = 0.0
	_capa.add_child(etiqueta)
	return etiqueta


func _anclar(etiqueta: Control, arriba: float, abajo: float) -> void:
	etiqueta.anchor_left = 0.0
	etiqueta.anchor_right = 1.0
	etiqueta.anchor_top = arriba
	etiqueta.anchor_bottom = abajo
	etiqueta.offset_left = 40.0
	etiqueta.offset_right = -40.0
	etiqueta.offset_top = 0.0
	etiqueta.offset_bottom = 0.0


## Cartel grande (como el de los jefes): el título se descifra letra a letra con dos fantasmas de color que tiemblan
## (sin «glitch y destellos», sin fantasmas), y debajo una raya que se abre y el subtítulo.
func _mostrar_rotulo(paso: Dictionary, duracion: float) -> void:
	var color: Color = paso.get("color", Paleta.TINTA)
	if _rotulo == null:
		for tinta: Color in [Color(Paleta.JUGADOR, 0.7), Color(Paleta.ENEMIGO, 0.7)]:
			var fantasma: Label = _etiqueta(DatosCineJefes.TAM_FASE + 8, tinta, 0)
			_anclar(fantasma, 0.36, 0.52)
			_rotulo_fantasmas.append(fantasma)
		_rotulo = _etiqueta(DatosCineJefes.TAM_FASE + 8, color, DatosCineJefes.CONTORNO_CARTEL)
		_anclar(_rotulo, 0.36, 0.52)
		_rotulo_sub = _etiqueta(DatosCineJefes.TAM_TITULO, Paleta.TINTA, DatosCineJefes.CONTORNO_CARTEL)
		_rotulo_sub.add_theme_font_override("font", CineJefe.fuente_titulo())
		_anclar(_rotulo_sub, 0.54, 0.62)
		_rotulo_raya = ColorRect.new()
		_rotulo_raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rotulo_raya.anchor_left = 0.5
		_rotulo_raya.anchor_right = 0.5
		_rotulo_raya.anchor_top = 0.53
		_rotulo_raya.anchor_bottom = 0.53
		_rotulo_raya.offset_bottom = 2.0
		_rotulo_raya.modulate.a = 0.0
		_capa.add_child(_rotulo_raya)
	_rotulo.add_theme_color_override("font_color", color)
	_rotulo_raya.color = color
	_rotulo_texto = tr(String(paso.get("texto", ""))).to_upper()
	# Pulido v2.2: un título largo («Final verdadero — «Punto de restauración»») se partía en dos líneas y pisaba la
	# raya y el subtítulo: la letra se encoge hasta que cabe en una.
	var tam_rotulo: int = tam_rotulo_que_cabe(_rotulo_texto, _rotulo.get_theme_font(&"font"), tamano_pantalla().x - 2.0 * DatosCineJefes.ROTULO_MARGEN)
	var titulos: Array[Label] = [_rotulo]
	titulos.append_array(_rotulo_fantasmas)
	for etiqueta: Label in titulos:
		etiqueta.add_theme_font_size_override("font_size", tam_rotulo)
	_rotulo_sub.text = tr(String(paso["sub"])) if paso.has("sub") else ""
	_rotulo_t = 0.0
	_rotulo_dur = maxf(duracion, 1.0)
	Sonido.sfx(&"glitch", null, 0.7)
	_avanzar_rotulo(0.0)


## Tamaño de letra del rótulo grande: el de serie, o el mayor (hasta el del subtítulo) con el que `texto` cabe en `ancho`.
static func tam_rotulo_que_cabe(texto: String, fuente: Font, ancho: float) -> int:
	var tam: int = DatosCineJefes.TAM_FASE + 8
	if fuente == null:
		return tam
	while tam > DatosCineJefes.TAM_TITULO and fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
		tam -= 2
	return tam


func rotulo_visible() -> bool:
	return _rotulo_t >= 0.0


func _avanzar_rotulo(delta: float) -> void:
	_rotulo_t += delta
	if _rotulo_t >= _rotulo_dur:
		_rotulo_t = -1.0
		var partes: Array[Control] = [_rotulo, _rotulo_sub, _rotulo_raya]
		partes.append_array(_rotulo_fantasmas)
		for etiqueta: Control in partes:
			etiqueta.modulate.a = 0.0
		return
	var avance: float = clampf(_rotulo_t / 0.7, 0.0, 1.0)
	var alfa: float = clampf(_rotulo_t / 0.2, 0.0, 1.0) * clampf((_rotulo_dur - _rotulo_t) / 0.4, 0.0, 1.0)
	var texto: String = descifrar(_rotulo_texto, avance, _rotulo_t)
	_rotulo.text = texto
	_rotulo.modulate.a = alfa
	var temblor: float = (1.0 - avance) * 7.0
	for i: int in range(_rotulo_fantasmas.size()):
		var fantasma: Label = _rotulo_fantasmas[i]
		fantasma.text = texto
		var lado: float = -1.0 if i == 0 else 1.0
		fantasma.offset_left = 40.0 + lado * (4.0 + temblor * sin(_rotulo_t * (61.0 - 8.0 * i)))
		fantasma.offset_right = -40.0 + lado * (4.0 + temblor * sin(_rotulo_t * (61.0 - 8.0 * i)))
		fantasma.modulate.a = alfa * (1.0 - avance) if Efectos.destellos() else 0.0
	var resto: float = clampf((avance - 0.5) / 0.5, 0.0, 1.0)
	_rotulo_sub.modulate.a = alfa * resto
	_rotulo_raya.modulate.a = alfa * resto
	var mitad: float = 260.0 * (1.0 - pow(1.0 - resto, 3.0))
	_rotulo_raya.offset_left = -mitad
	_rotulo_raya.offset_right = mitad


## Texto que se descifra: las primeras letras (según `avance`) fijas y el resto, glifos que cambian con el tiempo.
static func descifrar(texto: String, avance: float, tiempo: float) -> String:
	var salida: String = ""
	var fijas: int = int(floor(avance * texto.length()))
	var glifos: String = DatosCineJefes.GLIFOS_CIFRADO
	for i: int in range(texto.length()):
		var letra: String = texto[i]
		if i < fijas or letra == " ":
			salida += letra
		else:
			salida += glifos[(i * 7 + int(tiempo * 24.0) * 5) % glifos.length()]
	return salida


## Línea pequeña de «gc», abajo y en su color: se escribe, se queda y se va.
func _mostrar_susurro(texto: String, duracion: float, voz: float = 0.0) -> void:
	if _susurro == null:
		_susurro = _etiqueta(18, DatosFinales.GC_COLOR, 4)
		_susurro.anchor_left = 0.0
		_susurro.anchor_right = 1.0
		_susurro.anchor_top = 1.0
		_susurro.anchor_bottom = 1.0
		_susurro.offset_top = -DatosDialogos.CINE_BANDA - 60.0
		_susurro.offset_bottom = -DatosDialogos.CINE_BANDA - 24.0
	_susurro.text = texto
	_susurro.visible_ratio = 0.0
	Sonido.sfx(&"glitch", null, 0.55)
	var dur: float = maxf(duracion, 1.2)
	var escritura: float = minf(dur * 0.5, texto.length() * DatosDialogos.LETRA * 1.5)
	var reposo: float = maxf(dur * 0.4, 0.2)
	if voz > 0.0:
		# V2.6: el texto se reparte para acabar un poco antes que el audio y se queda hasta que acaba la voz y su cola.
		dur = DatosVoces.duracion_con_voz(dur, voz)
		escritura = DatosVoces.duracion_tecleo(voz, texto.length())
		# La entrada (0,15 s) y el tecleo van en paralelo: el primer tramo dura el mayor de los dos.
		reposo = maxf(dur - maxf(0.15, escritura) - 0.35, 0.2)
	var animacion: Tween = _tween()
	animacion.tween_property(_susurro, "modulate:a", 1.0, 0.15)
	animacion.parallel().tween_property(_susurro, "visible_ratio", 1.0, escritura)
	animacion.tween_interval(reposo)
	animacion.tween_property(_susurro, "modulate:a", 0.0, 0.35)


func texto_susurro() -> String:
	return _susurro.text if _susurro != null else ""


## Aviso discreto y fijo en la esquina inferior izquierda (créditos del final verdadero: «hay algo después»).
func _mostrar_nota(texto: String) -> void:
	if _nota == null:
		_nota = _etiqueta(16, Paleta.TINTA, 3)
		_nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_nota.anchor_left = 0.0
		_nota.anchor_right = 0.6
		_nota.anchor_top = 1.0
		_nota.anchor_bottom = 1.0
		_nota.offset_left = 24.0
		_nota.offset_top = -DatosDialogos.CINE_BANDA + 14.0
		_nota.offset_bottom = -DatosDialogos.CINE_BANDA + 44.0
	_nota.text = texto
	var animacion: Tween = _tween()
	animacion.tween_property(_nota, "modulate:a", 0.6, 0.8)


func texto_nota() -> String:
	return _nota.text if _nota != null else ""


## Fogonazo de color a pantalla completa (solo con «glitch y destellos»).
func _fogonazo(color: Color, duracion: float) -> void:
	if not Efectos.destellos():
		return
	if _destello == null:
		_destello = ColorRect.new()
		_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_destello.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_capa.add_child(_destello)
	_destello.color = Color(color, 0.0)
	var dur: float = maxf(duracion, 0.1)
	var animacion: Tween = _tween()
	animacion.tween_property(_destello, "color:a", 0.75, dur * 0.2)
	animacion.tween_property(_destello, "color:a", 0.0, dur * 0.8)


## Oculta todas las HUD (la primera cinemática con escena guarda cómo estaban).
func _tapar_hud() -> void:
	if _tapa_hud or not is_inside_tree():
		return
	_tapa_hud = true
	if _tapadas == 0:
		_huds.clear()
		for nodo: Node in get_tree().root.find_children("*", "Hud", true, false):
			if nodo is Hud:
				_huds.append([nodo, (nodo as Hud).visible])
				(nodo as Hud).visible = false
	_tapadas += 1


## Devuelve las HUD como estaban cuando acaba (o se salta) la última cinemática que las tapaba. Idempotente.
func _destapar_hud() -> void:
	if not _tapa_hud:
		return
	_tapa_hud = false
	_tapadas = maxi(_tapadas - 1, 0)
	if _tapadas > 0:
		return
	for fila: Array in _huds:
		if is_instance_valid(fila[0]):
			(fila[0] as Hud).visible = bool(fila[1])
	_huds.clear()


static func hud_tapada() -> bool:
	return _tapadas > 0


## ¿Cabe `texto` en la caja de la terminal con la letra vigente (incluido el tamaño de texto de Accesibilidad)?
## `ancho_pantalla` 0 = el de la pantalla actual.
func cabe_en_terminal(texto: String, ancho_pantalla: float = 0.0) -> bool:
	var fuente: Font = _terminal.get_theme_font(&"font")
	var tam: int = _terminal.get_theme_font_size(&"font_size")
	var ancho: float = (ancho_pantalla if ancho_pantalla > 0.0 else tamano_pantalla().x) - _terminal.offset_left + _terminal.offset_right
	var medida: Vector2 = fuente.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, ancho, tam, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
	return medida.x <= ancho and medida.y <= _terminal.offset_bottom - _terminal.offset_top
