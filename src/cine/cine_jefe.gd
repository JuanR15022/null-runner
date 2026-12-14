class_name CineJefe
extends Node2D

## V2.1: cinemáticas de jefe. Tres tipos (datos en DatosCineJefes):
## - ENTRADA (3–6 s, corta ≤ 1,5 s): pausa el juego, barras de cine, la sala se oscurece, la cámara viaja al jefe, éste aparece con
##   un efecto propio (CERBERO: tres ojos y un rugido; LA ARCHIVISTA: páginas que se ordenan; ARCONTE: haz de luz, terminal y
##   copias que parpadean), golpe de cámara con la música entrando, cartel con nombre y título, y la cámara vuelve.
## - FASE (~1 s): sin pausa (el jefe ya está invulnerable): parón de impacto, destello y cartel «FASE n».
## - DERROTA (~3,5 s): cámara lenta, estallidos, destello, haz de luz y cartel; la recompensa cae con énfasis (`recompensa`).
## Todo es un reloj (`avanzar(dt)`) que las pruebas pueden mover a mano; con pantalla lo mueve `_process` en segundos reales.
## Sin pantalla, con el bot o con los efectos apagados no se crea nada (queda la presentación de siempre). Se salta con
## aceptar, interactuar, atacar o pausa (la derrota sin atacar) y deja siempre el estado final exacto.

signal terminada(saltada: bool)

enum Tipo {ENTRADA, FASE, DERROTA}

## Las pruebas la encienden sin pantalla; `con_bot` deja ver la cinemática con el bot (capturas); `larga_forzada` ignora
## «segundo encuentro» (capturas).
static var forzar: bool = false
static var con_bot: bool = false
static var larga_forzada: bool = false
static var _fuente_titulo: FontVariation

var tipo: Tipo = Tipo.ENTRADA
var id_jefe: StringName = &"cerbero"
var corta: bool = false
var fase_numero: int = 2
var jefe: Jefe
var sala: Sala
var etapas: Array[Dictionary] = []
var total: float = 0.0
var t: float = 0.0
var etapa: int = -1
var acabada: bool = false
var saltada: bool = false
var golpeado: bool = false
var pos_jefe: Vector2 = Vector2.ZERO
var color: Color = Color.WHITE
## ¿Pausó el árbol esta cinemática? (solo entonces lo reanuda al acabar).
var _pausa_propia: bool = false
var _restaurado: bool = false
var _t_golpe: float = -10.0
var _camara: Camera2D
var _cam_inicio: Vector2 = Vector2.ZERO
var _ambiente_original: Color = Color.WHITE
var _huds: Array[Array] = []
var _sig_estallido: int = 0
var _estallidos: Array[Vector2] = []
var _semilla: int = 0
var _fragmentos: Array[Vector4] = []
var _paginas: Array[Vector4] = []
var _copias: Array[Figura] = []
var _capa: CanvasLayer
var _destello: ColorRect
var _bandas: Array[ColorRect] = []
var _etiqueta: Label
var _nombre: Label
var _fantasma_a: Label
var _fantasma_b: Label
var _titulo: Label
var _linea: ColorRect
var _terminal: Label
var _aviso: Label


# --- Creación ---

## ¿Se puede hacer cinemática de este jefe? Sin pantalla, con los efectos apagados o con el bot no (salvo `forzar`/`con_bot`).
static func permitida(un_jefe: Jefe) -> bool:
	if forzar:
		return true
	if not Efectos.activados():
		return false
	var bot: bool = is_instance_valid(un_jefe.objetivo) and un_jefe.objetivo.control is ControlBot
	return con_bot or not bot


## ¿Va el encuentro en su versión corta? Segundo encuentro con ese jefe (persistente en la historia) o regla del modo.
static func es_corta(id: StringName, una_sala: Sala) -> bool:
	if larga_forzada:
		return false
	if int(Guardado.historia.get("cine_jefes", {}).get(String(id), 0)) >= 1:
		return true
	return una_sala != null and una_sala.modo.cine_jefe_corta(una_sala)


static func entrada(un_jefe: Jefe) -> CineJefe:
	var una_sala: Sala = un_jefe.get_parent() as Sala
	if una_sala == null or not permitida(un_jefe):
		return null
	var cine: CineJefe = CineJefe.new()
	cine.tipo = Tipo.ENTRADA
	cine.jefe = un_jefe
	cine.sala = una_sala
	cine.id_jefe = un_jefe.id_jefe
	cine.corta = es_corta(un_jefe.id_jefe, una_sala)
	una_sala.add_child(cine)
	return cine


static func fase(un_jefe: Jefe, numero: int) -> CineJefe:
	var una_sala: Sala = un_jefe.get_parent() as Sala
	if una_sala == null or not permitida(un_jefe):
		return null
	var cine: CineJefe = CineJefe.new()
	cine.tipo = Tipo.FASE
	cine.jefe = un_jefe
	cine.sala = una_sala
	cine.id_jefe = un_jefe.id_jefe
	cine.fase_numero = numero
	una_sala.add_child(cine)
	return cine


## Se llama al morir el jefe (antes de liberarlo): el nodo queda en la sala y acaba solo.
static func derrota(un_jefe: Jefe) -> CineJefe:
	var una_sala: Sala = un_jefe.get_parent() as Sala
	if una_sala == null:
		return null
	# Cada derrota reabre la recompensa de la sala (la arena del Infinito puede tener más de un jefe).
	if una_sala.has_meta(&"recompensa_jefe"):
		una_sala.remove_meta(&"recompensa_jefe")
	una_sala.set_meta(&"cine_jefe_id", un_jefe.id_jefe)
	if not permitida(un_jefe):
		return null
	var cine: CineJefe = CineJefe.new()
	cine.tipo = Tipo.DERROTA
	cine.sala = una_sala
	cine.id_jefe = un_jefe.id_jefe
	cine.pos_jefe = una_sala.to_local(un_jefe.global_position)
	una_sala.add_child(cine)
	return cine


## La recompensa de la derrota de un jefe cae con énfasis (haz de luz, onda y chispas). Solo una vez por derrota.
## Devuelve si fue la primera vez.
static func recompensa(una_sala: Sala, pos: Vector2) -> bool:
	if not is_instance_valid(una_sala) or una_sala.has_meta(&"recompensa_jefe"):
		return false
	una_sala.set_meta(&"recompensa_jefe", true)
	if not Efectos.activados() or not una_sala.is_inside_tree():
		return true
	var id: StringName = StringName(una_sala.get_meta(&"cine_jefe_id", DatosZonas.JEFES[clampi(int(Juego.partida.get("zona", 1)), 1, DatosZonas.JEFES.size()) - 1]))
	var tono: Color = DatosCineJefes.datos(id)["color"]
	Luces.destello(una_sala, pos, tono, 3.4, 2.0, 1.0)
	Fx.lanzar(una_sala, &"onda", pos, Vector2.RIGHT, 2.0, tono)
	Particulas.lanzar(una_sala, &"cofre", pos)
	Sonido.sfx(&"subir_nivel", pos)
	Efectos.sacudir(2.5, 0.25)
	return true


## Fuente del título del cartel (la de la interfaz con letras separadas). Es una sola para que Precalentar la rasterice una vez.
static func fuente_titulo() -> FontVariation:
	if _fuente_titulo == null:
		_fuente_titulo = FontVariation.new()
		_fuente_titulo.base_font = Tema.fuente()
		_fuente_titulo.spacing_glyph = DatosCineJefes.ESPACIADO_TITULO
	return _fuente_titulo


# --- Ciclo de vida ---

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = DatosArte.Z_FX
	var propios: Dictionary = DatosCineJefes.datos(id_jefe)
	color = propios["color"]
	_semilla = absi(hash(String(id_jefe))) % 100000
	if is_instance_valid(sala):
		_camara = sala.camara()
	match tipo:
		Tipo.ENTRADA:
			etapas = DatosCineJefes.etapas(id_jefe, corta)
			pos_jefe = sala.to_local(jefe.global_position)
		Tipo.FASE:
			etapas = DatosCineJefes.FASE_ETAPAS.duplicate()
			pos_jefe = sala.to_local(jefe.global_position)
		Tipo.DERROTA:
			etapas = DatosCineJefes.DERROTA_ETAPAS.duplicate()
	total = DatosCineJefes.duracion(etapas)
	_crear_capa()
	_crear_azar()
	match tipo:
		Tipo.ENTRADA:
			_iniciar_entrada()
		Tipo.FASE:
			_iniciar_fase()
		Tipo.DERROTA:
			_iniciar_derrota()
	_actualizar_etapa()
	_aplicar()


func _exit_tree() -> void:
	if not acabada:
		acabada = true
		_restaurar()


func _process(delta: float) -> void:
	if acabada:
		return
	avanzar(delta / maxf(Engine.time_scale, 0.01))


func _input(evento: InputEvent) -> void:
	if acabada or tipo == Tipo.FASE or t < (DatosCineJefes.DERROTA_BLOQUEO if tipo == Tipo.DERROTA else DatosCineJefes.BLOQUEO_SALTO):
		return
	# Si el juego está en pausa por otro (menú de pausa, diálogo), la entrada es suya: la cinemática no se la come.
	if get_tree().paused and not _pausa_propia:
		return
	var acciones: Array[StringName] = [&"interactuar", &"pausa", &"ui_accept"]
	if tipo == Tipo.ENTRADA:
		acciones.append(&"atacar")
	for accion: StringName in acciones:
		if evento.is_action_pressed(accion):
			get_viewport().set_input_as_handled()
			saltar()
			return


## Mueve el reloj `dt` segundos reales (las pruebas lo llaman a mano).
func avanzar(dt: float) -> void:
	if acabada:
		return
	t += dt
	_actualizar_etapa()
	if t >= total:
		_terminar(false)
		return
	_aplicar()
	queue_redraw()


## Salta la cinemática: deja el estado final exacto (jefe colocado, música sonando, cámara y luces en su sitio).
func saltar() -> void:
	if acabada or tipo == Tipo.FASE:
		return
	_terminar(true)


func duracion() -> float:
	return total


func _terminar(por_salto: bool) -> void:
	if acabada and _restaurado:
		return
	acabada = true
	saltada = por_salto
	_restaurar()
	terminada.emit(por_salto)
	if tipo == Tipo.ENTRADA:
		Eventos.publicar_cine_jefe_terminada(id_jefe)
	queue_free()


# --- Etapas ---

func id_etapa() -> StringName:
	return etapas[clampi(etapa, 0, etapas.size() - 1)]["id"] if not etapas.is_empty() else &""


## Progreso 0..1 dentro de la etapa actual.
func progreso() -> float:
	var inicio: float = 0.0
	for i: int in range(etapas.size()):
		var dur: float = float(etapas[i]["dur"])
		if t < inicio + dur or i == etapas.size() - 1:
			return clampf((t - inicio) / maxf(dur, 0.001), 0.0, 1.0)
		inicio += dur
	return 1.0


func _indice_etapa() -> int:
	var inicio: float = 0.0
	for i: int in range(etapas.size()):
		inicio += float(etapas[i]["dur"])
		if t < inicio:
			return i
	return etapas.size() - 1


func _actualizar_etapa() -> void:
	var nuevo: int = _indice_etapa()
	while etapa < nuevo:
		etapa += 1
		_entrar(StringName(etapas[etapa]["id"]))
	if tipo == Tipo.DERROTA:
		_estallar()


func _entrar(id: StringName) -> void:
	match tipo:
		Tipo.ENTRADA:
			match id:
				&"corte":
					Sonido.sfx(&"enemigo_aviso")
					Efectos.glitch(0.8, 0.2)
				&"aparicion":
					Sonido.sfx(&"laser_carga" if id_jefe == &"cerbero" else (&"invocar" if id_jefe == &"archivista" else &"elite_aparece"))
				&"golpe":
					_golpe()
				&"cartel":
					Sonido.sfx(&"glitch", null, 0.7)
					Efectos.glitch(0.5, 0.15)
		Tipo.DERROTA:
			if id == &"brillo":
				_destello_fuerte()


## El golpe de la entrada: el jefe aparece, la música vuelve, sacudida, onda y destello.
func _golpe() -> void:
	golpeado = true
	_t_golpe = t
	if is_instance_valid(jefe):
		jefe.visible = true
		if jefe.figura != null:
			jefe.figura.aparecer(0.32)
	for copia: Figura in _copias:
		if is_instance_valid(copia):
			copia.queue_free()
	_copias.clear()
	Sonido.atenuar(&"cine_jefe", false)
	var global: Vector2 = sala.to_global(pos_jefe)
	Sonido.sfx(&"jefe_aviso", global)
	Efectos.sacudir(8.0, 0.55)
	Efectos.vibrar(&"jefe")
	Efectos.onda(global)
	Efectos.aberracion()
	Efectos.glitch(1.0, 0.3)
	if Efectos.activados():
		Fx.lanzar(self, &"onda", global, Vector2.RIGHT, 2.4, color)
		Particulas.lanzar(self, &"aparicion", global)
		Luces.destello(self, global, color, 3.6, 2.2, 0.6)


func _destello_fuerte() -> void:
	_t_golpe = t
	var global: Vector2 = sala.to_global(pos_jefe)
	Efectos.onda(global)
	Efectos.aberracion()
	Efectos.glitch(1.0, 0.3)
	Efectos.sacudir(6.0, 0.4)
	Sonido.sfx(&"explosion", global, 0.6)
	if Efectos.activados():
		Fx.lanzar(self, &"onda", global, Vector2.RIGHT, 3.0, color)
		Luces.destello(self, global, color, 4.0, 2.4, 0.8)


## Estallidos encadenados de la derrota (por reloj, no por tiempo de juego: la cámara lenta no los estira).
func _estallar() -> void:
	while _sig_estallido < DatosCineJefes.ESTALLIDOS.size() and t >= DatosCineJefes.ESTALLIDOS[_sig_estallido]:
		var i: int = _sig_estallido
		_sig_estallido += 1
		var azar: RandomNumberGenerator = Juego.rng_presentacion(_semilla + i)
		var punto: Vector2 = pos_jefe + Vector2.from_angle(azar.randf() * TAU) * azar.randf() * DatosCineJefes.ESTALLIDO_RADIO
		_estallidos.append(punto)
		var global: Vector2 = sala.to_global(punto)
		Sonido.sfx(&"explosion", global, 0.8 + 0.1 * i)
		Efectos.sacudir(3.0 + 0.6 * i, 0.22)
		if Efectos.activados():
			Fx.lanzar(self, &"explosion", global, Vector2.RIGHT, 1.0 + 0.15 * i, color)
			Particulas.lanzar(self, &"explosion", global)
			Luces.destello(self, global, color, 2.0, 1.6, 0.3)


# --- Puesta en escena ---

func _crear_azar() -> void:
	var azar: RandomNumberGenerator = Juego.rng_presentacion(_semilla)
	# Páginas de la Archivista: (ángulo, distancia, giro inicial, retraso).
	for i: int in range(28):
		_paginas.append(Vector4(azar.randf() * TAU, azar.randf_range(120.0, 210.0), azar.randf_range(-2.4, 2.4), azar.randf()))
	# Fragmentos de datos de la derrota: (dx, dy, vx, vy).
	for i: int in range(40):
		_fragmentos.append(Vector4(azar.randf_range(-16.0, 16.0), azar.randf_range(-16.0, 16.0), azar.randf_range(-30.0, 30.0), azar.randf_range(-130.0, -40.0)))


func _rotulo(tam: int, contorno: int, tinta: Color, arriba: float, abajo: float) -> Label:
	var rotulo: Label = Label.new()
	# Sin traducción automática: «CERBERO» en mayúsculas es una clave y saldría como «Cerbero».
	rotulo.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.anchor_left = 0.0
	rotulo.anchor_right = 1.0
	rotulo.anchor_top = arriba
	rotulo.anchor_bottom = abajo
	rotulo.offset_left = 0.0
	rotulo.offset_right = 0.0
	rotulo.offset_top = 0.0
	rotulo.offset_bottom = 0.0
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", tam)
	rotulo.add_theme_constant_override("outline_size", contorno)
	rotulo.add_theme_color_override("font_outline_color", Paleta.FONDO)
	rotulo.add_theme_color_override("font_color", tinta)
	rotulo.modulate.a = 0.0
	_capa.add_child(rotulo)
	return rotulo


func _crear_capa() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = DatosCineJefes.CAPA
	add_child(_capa)
	var en_entrada: bool = tipo == Tipo.ENTRADA
	var propios: Dictionary = DatosCineJefes.datos(id_jefe)
	if en_entrada:
		for arriba: bool in [true, false]:
			var banda: ColorRect = ColorRect.new()
			banda.color = Color.BLACK
			banda.mouse_filter = Control.MOUSE_FILTER_IGNORE
			banda.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if arriba else Control.PRESET_BOTTOM_WIDE)
			banda.offset_top = 0.0 if arriba else 0.0
			banda.offset_bottom = 0.0
			_capa.add_child(banda)
			_bandas.append(banda)
	_destello = ColorRect.new()
	_destello.color = Color(1.0, 1.0, 1.0, 0.0)
	_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_destello.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa.add_child(_destello)
	# Cartel: entrada y derrota abajo (bajo el jefe y lejos de los avisos de la HUD); fase arriba.
	var alto: float = 0.18 if tipo == Tipo.FASE else 0.6
	var tam_nombre: int = DatosCineJefes.TAM_NOMBRE if en_entrada else DatosCineJefes.TAM_FASE
	var contorno: int = DatosCineJefes.CONTORNO_NOMBRE if en_entrada else DatosCineJefes.CONTORNO_CARTEL
	if en_entrada:
		_etiqueta = _rotulo(DatosCineJefes.TAM_ETIQUETA, 4, color, alto - 0.04, alto)
	_fantasma_a = _rotulo(tam_nombre, 0, Color(Paleta.JUGADOR, 0.7), alto, alto + 0.16)
	_fantasma_b = _rotulo(tam_nombre, 0, Color(Paleta.ENEMIGO, 0.7), alto, alto + 0.16)
	_nombre = _rotulo(tam_nombre, contorno, color, alto, alto + 0.16)
	_titulo = _rotulo(DatosCineJefes.TAM_TITULO, DatosCineJefes.CONTORNO_CARTEL, Paleta.TINTA, alto + 0.17, alto + 0.23)
	_titulo.add_theme_font_override("font", fuente_titulo())
	_linea = ColorRect.new()
	_linea.color = color
	_linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_linea.anchor_left = 0.5
	_linea.anchor_right = 0.5
	_linea.anchor_top = alto + 0.165
	_linea.anchor_bottom = alto + 0.165
	_linea.offset_top = 0.0
	_linea.offset_bottom = 2.0
	_linea.modulate.a = 0.0
	_capa.add_child(_linea)
	if en_entrada:
		_terminal = Label.new()
		_terminal.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_terminal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_terminal.anchor_right = 1.0
		_terminal.offset_left = 64.0
		_terminal.offset_top = DatosDialogos.CINE_BANDA + 28.0
		_terminal.offset_right = -64.0
		_terminal.offset_bottom = DatosDialogos.CINE_BANDA + 120.0
		_terminal.add_theme_font_size_override("font_size", 18)
		_terminal.add_theme_color_override("font_color", color)
		_terminal.add_theme_color_override("font_outline_color", Paleta.FONDO)
		_terminal.add_theme_constant_override("outline_size", 4)
		_capa.add_child(_terminal)
		_aviso = Label.new()
		_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_aviso.text = tr("JEFE_SALTAR_DIN") % Controles.texto_de(&"interactuar")
		_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_aviso.anchor_left = 1.0
		_aviso.anchor_right = 1.0
		_aviso.anchor_top = 1.0
		_aviso.anchor_bottom = 1.0
		_aviso.offset_left = -440.0
		_aviso.offset_right = -24.0
		_aviso.offset_top = -DatosDialogos.CINE_BANDA + 18.0
		_aviso.offset_bottom = -DatosDialogos.CINE_BANDA + 44.0
		_aviso.add_theme_font_size_override("font_size", 14)
		_aviso.modulate.a = 0.55
		_capa.add_child(_aviso)
	if tipo == Tipo.ENTRADA:
		_nombre.text = ""
		_titulo.text = tr(String(propios["titulo"])).to_upper()
		_etiqueta.text = tr(String(propios["etiqueta"]))


func _ocultar_hud() -> void:
	_huds.clear()
	for nodo: Node in get_tree().root.find_children("*", "Hud", true, false):
		if nodo is Hud:
			_huds.append([nodo, (nodo as Hud).visible])
			(nodo as Hud).visible = false


## Los efectos que estaban en el aire al aparecer el jefe (el destello de teletransporte) siguen hasta acabar aunque el juego esté en pausa.
func _dejar_correr_efectos() -> void:
	for hijo: Node in sala.get_children():
		if (hijo is AnimatedSprite2D and (hijo as AnimatedSprite2D).is_playing()) or hijo is GPUParticles2D or hijo is CPUParticles2D:
			_efectos_libres.append([hijo, hijo.process_mode])
			hijo.process_mode = Node.PROCESS_MODE_ALWAYS


## Efectos de la sala a los que se dejó correr en pausa, con su modo de proceso original (se restaura al acabar).
var _efectos_libres: Array[Array] = []


func _iniciar_entrada() -> void:
	if is_instance_valid(sala.ambiente):
		_ambiente_original = sala.ambiente.color
	if _camara != null:
		_cam_inicio = _camara.position
		sala.camara_libre = true
	_pausa_propia = not get_tree().paused
	get_tree().paused = true
	jefe.visible = false
	jefe.process_mode = Node.PROCESS_MODE_ALWAYS
	jefe.set_physics_process(false)
	_ocultar_hud()
	_dejar_correr_efectos()
	Sonido.atenuar(&"cine_jefe", true)
	var vistos: Dictionary = Guardado.historia.get_or_add("cine_jefes", {})
	vistos[String(id_jefe)] = int(vistos.get(String(id_jefe), 0)) + 1
	if id_jefe == &"arconte" and not corta and Arte.graficos():
		for desvio: Vector2 in [Vector2(-34, 6), Vector2(34, 6), Vector2(0, -26)]:
			var copia: Figura = Figura.crear(self, jefe.id_sprite(), DatosArte.PIE_JEFE)
			if copia != null:
				copia.position = pos_jefe + desvio
				copia.modulate = Color(1.6, 1.4, 0.8, 0.0)
				_copias.append(copia)
	# La terminal del cartel.
	var lineas: PackedStringArray = PackedStringArray()
	for clave: String in DatosCineJefes.datos(id_jefe)["terminal"]:
		lineas.append(tr(clave))
	_terminal.text = "\n".join(lineas)
	_terminal.visible_characters = 0


func _iniciar_fase() -> void:
	var propios: Dictionary = DatosCineJefes.datos(id_jefe)
	_nombre.text = tr(DatosCineJefes.CLAVE_FASE) % fase_numero
	_titulo.text = tr(String(propios["fases"].get(fase_numero, ""))).to_upper()
	Efectos.hit_stop(DatosCineJefes.FASE_HIT_STOP_MS)
	_t_golpe = 0.0
	_destello.color = Color(1, 1, 1, 0)
	if Efectos.activados():
		Luces.destello(self, sala.to_global(pos_jefe), color, 3.0, 1.8, 0.5)


func _iniciar_derrota() -> void:
	for otro: Node in sala.get_children():
		if otro is CineJefe and otro != self and (otro as CineJefe).tipo == Tipo.FASE:
			(otro as CineJefe).acabada = true
			(otro as CineJefe)._restaurar()
			otro.queue_free()
	if _camara != null:
		_cam_inicio = _camara.position
		sala.camara_libre = true
	var propios: Dictionary = DatosCineJefes.datos(id_jefe)
	_nombre.text = tr(String(propios["derrota"])).to_upper()
	_titulo.text = tr(String(propios["nombre"])).to_upper()
	Efectos.camara_lenta(DatosCineJefes.LENTA_ESCALA, DatosCineJefes.LENTA_SEGUNDOS)


# --- Estado visual por fotograma ---

func _suave(x: float) -> float:
	var k: float = clampf(x, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func _salida(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


func _aplicar() -> void:
	match tipo:
		Tipo.ENTRADA:
			_aplicar_entrada()
		Tipo.FASE:
			_aplicar_fase()
		Tipo.DERROTA:
			_aplicar_derrota()
	var desde_golpe: float = t - _t_golpe
	if Efectos.destellos() and desde_golpe >= 0.0:
		_destello.color.a = DatosCineJefes.DESTELLO_ALFA * maxf(0.0, 1.0 - desde_golpe / DatosCineJefes.DESTELLO_DURACION) * (0.6 if tipo == Tipo.FASE else 1.0)
	else:
		_destello.color.a = 0.0


func _destino_camara() -> Vector2:
	return pos_jefe + DatosCineJefes.CAMARA_DESVIO


func _aplicar_entrada() -> void:
	var id: StringName = id_etapa()
	var p: float = progreso()
	var barras: float = 1.0
	var oscuridad: float = 1.0
	var zoom: float = DatosCineJefes.ZOOM_JEFE
	var posicion: Vector2 = _destino_camara()
	var luz_golpe: bool = golpeado
	match id:
		&"corte":
			barras = _salida(p)
			oscuridad = _suave(p)
			zoom = DatosZonas.CAMARA_ZOOM
			posicion = _cam_inicio
		&"viaje":
			zoom = lerpf(DatosZonas.CAMARA_ZOOM, DatosCineJefes.ZOOM_JEFE, _suave(p))
			posicion = _cam_inicio.lerp(_destino_camara(), _suave(p))
		&"aparicion":
			zoom = DatosCineJefes.ZOOM_JEFE + 0.2 * p
		&"golpe":
			zoom = lerpf(DatosCineJefes.ZOOM_GOLPE, DatosCineJefes.ZOOM_JEFE, _salida(p))
		&"retorno":
			barras = 1.0 - _suave(p)
			oscuridad = 1.0 - _suave(p)
			zoom = lerpf(DatosCineJefes.ZOOM_JEFE, DatosZonas.CAMARA_ZOOM, _suave(p))
			posicion = _destino_camara().lerp(sala.objetivo_camara(), _suave(p))
	# Sala: oscura hasta el golpe, tintada del color del jefe después, y de vuelta a la original al salir.
	var propios: Dictionary = DatosCineJefes.datos(id_jefe)
	var oscuro: Color = (_ambiente_original * DatosCineJefes.OSCURO_FACTOR).lerp(propios["oscuro"], 0.7)
	var objetivo: Color = propios["tinte"] if luz_golpe else oscuro
	if id_jefe == &"arconte" and not luz_golpe and id == &"aparicion":
		objetivo = oscuro * (0.8 + 0.5 * absf(sin(t * 33.0)) * p)
	var ambiente: Color = _ambiente_original.lerp(objetivo, oscuridad)
	if is_instance_valid(sala.ambiente):
		sala.ambiente.color = Color(ambiente.r, ambiente.g, ambiente.b, 1.0)
	if _camara != null:
		_camara.position = posicion
		_camara.zoom = Vector2.ONE * zoom
		_camara.offset = Efectos.desplazamiento(get_process_delta_time() / maxf(Engine.time_scale, 0.01))
	# Barras
	var alto: float = DatosDialogos.CINE_BANDA * barras
	if _bandas.size() == 2:
		_bandas[0].offset_bottom = alto
		_bandas[1].offset_top = -alto
	# Terminal (durante la aparición) y copias de ARCONTE.
	if _terminal != null:
		var escribir: float = 0.0
		var cuanto: float = 0.0
		if id == &"aparicion":
			cuanto = clampf(p * 1.6, 0.0, 1.0)
			escribir = 1.0
		elif id == &"corte" or id == &"viaje":
			escribir = 1.0 if id == &"viaje" else 0.0
			cuanto = 0.0
		_terminal.visible_characters = int(cuanto * _terminal.text.length())
		_terminal.modulate.a = escribir if not golpeado else 0.0
	for i: int in range(_copias.size()):
		if is_instance_valid(_copias[i]):
			var parpadeo: float = 0.5 + 0.5 * sin(t * (17.0 + 5.0 * i) + i * 2.0)
			_copias[i].modulate.a = (0.1 + 0.28 * parpadeo) * clampf(p * 3.0, 0.0, 1.0) if id == &"aparicion" else 0.0
	_aplicar_cartel(id, p)


func _aplicar_cartel(id: StringName, p: float) -> void:
	var visible_cartel: float = 0.0
	var avance: float = 0.0
	if id == &"cartel":
		visible_cartel = 1.0
		avance = clampf(p / 0.45, 0.0, 1.0)
		if corta:
			avance = clampf(p / 0.5, 0.0, 1.0)
	elif id == &"retorno":
		visible_cartel = 1.0 - clampf(p / 0.35, 0.0, 1.0)
		avance = 1.0
	if visible_cartel <= 0.0:
		_nombre.modulate.a = 0.0
		_fantasma_a.modulate.a = 0.0
		_fantasma_b.modulate.a = 0.0
		_titulo.modulate.a = 0.0
		_etiqueta.modulate.a = 0.0
		_linea.modulate.a = 0.0
		return
	var propios: Dictionary = DatosCineJefes.datos(id_jefe)
	var nombre_final: String = tr(String(propios["nombre"])).to_upper()
	var texto: String = _descifrar(nombre_final, avance)
	_nombre.text = texto
	_fantasma_a.text = texto
	_fantasma_b.text = texto
	var sacudida: float = (1.0 - avance) * 7.0
	_fantasma_a.offset_left = -4.0 - sacudida * sin(t * 61.0)
	_fantasma_a.offset_right = -4.0 - sacudida * sin(t * 61.0)
	_fantasma_b.offset_left = 4.0 + sacudida * cos(t * 53.0)
	_fantasma_b.offset_right = 4.0 + sacudida * cos(t * 53.0)
	_nombre.modulate.a = visible_cartel
	var con_glitch: bool = Efectos.destellos()
	_fantasma_a.modulate.a = visible_cartel * (1.0 - avance) * (1.0 if con_glitch else 0.0)
	_fantasma_b.modulate.a = visible_cartel * (1.0 - avance) * (1.0 if con_glitch else 0.0)
	var resto: float = clampf((avance - 0.4) / 0.4, 0.0, 1.0)
	_titulo.modulate.a = visible_cartel * resto
	_etiqueta.modulate.a = visible_cartel * resto
	_linea.modulate.a = visible_cartel * resto
	var mitad: float = 300.0 * _salida(resto)
	_linea.offset_left = -mitad
	_linea.offset_right = mitad


func _descifrar(texto: String, avance: float) -> String:
	var salida: String = ""
	var fijas: int = int(floor(avance * texto.length()))
	for i: int in range(texto.length()):
		var letra: String = texto[i]
		if i < fijas or letra == " ":
			salida += letra
		else:
			salida += DatosCineJefes.GLIFOS_CIFRADO[(i * 7 + int(t * 24.0) * 5) % DatosCineJefes.GLIFOS_CIFRADO.length()]
	return salida


func _aplicar_fase() -> void:
	var id: StringName = id_etapa()
	var p: float = progreso()
	if _camara != null:
		var punch: float = 0.0
		if id == &"impacto":
			punch = 0.28 * _salida(p)
		else:
			punch = 0.28 * (1.0 - _suave(p))
		_camara.zoom = Vector2.ONE * (DatosZonas.CAMARA_ZOOM + punch)
	var visible_cartel: float = 0.0
	if id == &"cartel":
		visible_cartel = clampf(p / 0.15, 0.0, 1.0) * (1.0 - clampf((p - 0.75) / 0.25, 0.0, 1.0))
	_nombre.modulate.a = visible_cartel
	_titulo.modulate.a = visible_cartel
	_linea.modulate.a = visible_cartel
	var mitad: float = 220.0 * _salida(p * 2.0)
	_linea.offset_left = -mitad
	_linea.offset_right = mitad
	_fantasma_a.modulate.a = 0.0
	_fantasma_b.modulate.a = 0.0


func _aplicar_derrota() -> void:
	var id: StringName = id_etapa()
	var p: float = progreso()
	var k: float = 0.0
	match id:
		&"lenta":
			k = _suave(t / 0.5)
		&"brillo":
			k = 1.0
		&"cartel":
			k = 1.0 - _suave(p)
	if _camara != null:
		# Mezcla jugador–jefe (más hacia el jefe) y zoom; la sala no sigue al jugador mientras `camara_libre`.
		var jugador_cam: Vector2 = sala.objetivo_camara() if is_instance_valid(sala.jugador) else pos_jefe
		_camara.position = jugador_cam.lerp(pos_jefe, 0.65 * k)
		_camara.zoom = Vector2.ONE * lerpf(DatosZonas.CAMARA_ZOOM, DatosCineJefes.DERROTA_ZOOM, k)
	var visible_cartel: float = 0.0
	if id == &"cartel":
		visible_cartel = clampf(p / 0.2, 0.0, 1.0) * (1.0 - clampf((p - 0.8) / 0.2, 0.0, 1.0))
	elif id == &"brillo":
		visible_cartel = clampf(p / 0.5, 0.0, 1.0)
	_nombre.modulate.a = visible_cartel
	_titulo.modulate.a = visible_cartel
	_linea.modulate.a = visible_cartel
	var mitad: float = 220.0 * _salida(p if id != &"lenta" else 0.0)
	_linea.offset_left = -mitad
	_linea.offset_right = mitad
	_fantasma_a.modulate.a = 0.0
	_fantasma_b.modulate.a = 0.0


# --- Dibujo del mundo ---

func _draw() -> void:
	if acabada or not Efectos.activados():
		return
	match tipo:
		Tipo.ENTRADA:
			_dibujar_entrada()
		Tipo.DERROTA:
			_dibujar_derrota()
		Tipo.FASE:
			var p: float = clampf(t / maxf(total, 0.01), 0.0, 1.0)
			draw_arc(pos_jefe, 150.0 * _salida(p), 0.0, TAU, 48, Color(color, 1.0 - p), 3.0)


func _dibujar_entrada() -> void:
	var id: StringName = id_etapa()
	var p: float = progreso()
	if id == &"aparicion":
		match id_jefe:
			&"cerbero":
				_ojos(p)
			&"archivista":
				_paginas_vuelo(p)
			&"arconte":
				_haz(p, 1.0)
	elif golpeado:
		var desde: float = t - _t_golpe
		_anillos(desde)
		if id_jefe == &"arconte":
			_haz(1.0, maxf(0.0, 1.0 - desde / 0.8))


## CERBERO: tres ojos que se encienden uno a uno en la oscuridad y un escáner que baja.
func _ojos(p: float) -> void:
	var ojos: Array[Vector2] = [Vector2(-13, -30), Vector2(0, -34), Vector2(13, -30)]
	var comienzos: Array[float] = [0.1, 0.35, 0.6]
	for i: int in range(3):
		var k: float = clampf((p - comienzos[i]) / 0.12, 0.0, 1.0)
		if k <= 0.0:
			continue
		var parpadeo: float = 0.85 + 0.15 * sin(t * 40.0 + i)
		var e: Vector2 = pos_jefe + ojos[i]
		draw_circle(e, 12.0 * k, Color(color, 0.10 * parpadeo))
		draw_circle(e, 7.0 * k, Color(color, 0.28 * parpadeo))
		draw_rect(Rect2(e + Vector2(-5.0, -1.4), Vector2(10.0, 2.8)), Color(2.2, 1.6, 0.8, parpadeo * k))
	var y: float = pos_jefe.y - 52.0 + 104.0 * fposmod(p * 1.6, 1.0)
	draw_line(Vector2(pos_jefe.x - 48.0, y), Vector2(pos_jefe.x + 48.0, y), Color(color, 0.5), 1.0)


## LA ARCHIVISTA: fichas que vuelan desde todos lados, se enderezan y se ordenan en una rejilla; la sala se tiñe.
func _paginas_vuelo(p: float) -> void:
	for i: int in range(_paginas.size()):
		var datos: Vector4 = _paginas[i]
		var q: float = clampf((p - datos.w * 0.45) / 0.55, 0.0, 1.0)
		var e: float = _suave(q)
		var origen: Vector2 = pos_jefe + Vector2.from_angle(datos.x) * datos.y
		var hueco: Vector2 = pos_jefe + Vector2((i % 7 - 3) * 7.0, (floorf(i / 7.0) - 1.5) * 10.0)
		draw_set_transform(origen.lerp(hueco, e), lerpf(datos.z, 0.0, e), Vector2.ONE)
		draw_rect(Rect2(-4.0, -6.0, 8.0, 12.0), Color(0.95, 0.9, 1.0, 0.85))
		draw_rect(Rect2(-4.0, -6.0, 8.0, 12.0), Color(color, 1.0), false, 1.0)
		for linea: int in range(3):
			draw_line(Vector2(-2.5, -3.0 + linea * 3.0), Vector2(2.5, -3.0 + linea * 3.0), Color(color, 0.9), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if p > 0.8:
		draw_circle(pos_jefe, 30.0 * (p - 0.8) / 0.2, Color(color, 0.25))


## ARCONTE: un haz vertical que baja y se ensancha, con líneas de terminal que parpadean.
func _haz(p: float, alfa: float) -> void:
	var ancho: float = lerpf(1.0, 10.0, p * p)
	var alto: float = 260.0
	draw_rect(Rect2(pos_jefe.x - ancho * 1.8, pos_jefe.y - alto, ancho * 3.6, alto + 26.0), Color(color, 0.10 * alfa))
	draw_rect(Rect2(pos_jefe.x - ancho * 0.5, pos_jefe.y - alto, ancho, alto + 26.0), Color(2.2, 2.0, 1.4, 0.9 * alfa))
	draw_circle(pos_jefe + Vector2(0.0, 26.0), 20.0 * p, Color(color, 0.2 * alfa))
	for j: int in range(7):
		var y: float = pos_jefe.y - 100.0 + j * 30.0
		if (int(t * 18.0) + j) % 3 == 0:
			continue
		draw_line(Vector2(pos_jefe.x - 70.0, y), Vector2(pos_jefe.x + 70.0 - float((j * 13) % 40), y), Color(color, 0.35 * alfa), 1.0)


func _anillos(desde: float) -> void:
	for k: int in range(3):
		var radio: float = (desde - k * 0.12) * 260.0
		if radio <= 0.0 or radio > 260.0:
			continue
		draw_arc(pos_jefe, radio, 0.0, TAU, 48, Color(color, (1.0 - radio / 260.0) * 0.8), 2.0)


func _dibujar_derrota() -> void:
	for i: int in range(_sig_estallido):
		var radio: float = (t - DatosCineJefes.ESTALLIDOS[i]) * 120.0
		if radio > 0.0 and radio < 90.0:
			draw_arc(_estallidos[i], radio, 0.0, TAU, 32, Color(color, 1.0 - radio / 90.0), 2.0)
	var vida: float = clampf(1.0 - t / total, 0.0, 1.0)
	for f: Vector4 in _fragmentos:
		var punto: Vector2 = pos_jefe + Vector2(f.x, f.y) + Vector2(f.z, f.w) * t * 0.6
		draw_rect(Rect2(punto, Vector2(2.0, 2.0)), Color(color, vida))
	# Haz de la recompensa: sube cuando acaba la cámara lenta.
	var desde: float = t - DatosCineJefes.LENTA_SEGUNDOS
	if desde > 0.0:
		var k: float = _salida(desde / 0.4) * clampf((total - t) / 0.8, 0.0, 1.0)
		draw_rect(Rect2(pos_jefe.x - 3.0 * k, pos_jefe.y - 300.0, 6.0 * k, 320.0), Color(2.0, 1.8, 1.2, 0.7 * k))
		draw_rect(Rect2(pos_jefe.x - 10.0 * k, pos_jefe.y - 300.0, 20.0 * k, 320.0), Color(color, 0.12 * k))


# --- Final ---

## Estado final exacto: jefe colocado y visible, cámara y luces como estaban, HUD, música y pausa restauradas. Idempotente.
func _restaurar() -> void:
	if _restaurado:
		return
	_restaurado = true
	if tipo == Tipo.ENTRADA:
		if is_instance_valid(jefe):
			jefe.visible = true
			jefe.process_mode = Node.PROCESS_MODE_INHERIT
			jefe.set_physics_process(true)
			jefe.presentacion = minf(jefe.presentacion, DatosCineJefes.GRACIA)
			jefe.cine = null
			if jefe.figura != null and jefe.figura.sprite != null:
				jefe.figura.sprite.scale = Vector2.ONE
		for copia: Figura in _copias:
			if is_instance_valid(copia):
				copia.queue_free()
		_copias.clear()
		for fila: Array in _huds:
			if is_instance_valid(fila[0]):
				(fila[0] as Hud).visible = bool(fila[1])
		_huds.clear()
		for fila: Array in _efectos_libres:
			if is_instance_valid(fila[0]):
				(fila[0] as Node).process_mode = fila[1]
		_efectos_libres.clear()
		Sonido.atenuar(&"cine_jefe", false)
		if is_instance_valid(sala) and is_instance_valid(sala.ambiente):
			sala.ambiente.color = _ambiente_original
	if tipo == Tipo.DERROTA:
		Efectos.restaurar_lenta()
	if is_instance_valid(sala):
		sala.camara_libre = false
		if _camara != null and is_instance_valid(_camara):
			_camara.zoom = Vector2.ONE * DatosZonas.CAMARA_ZOOM
			if tipo != Tipo.FASE:
				_camara.offset = Vector2.ZERO
				if is_instance_valid(sala.jugador):
					_camara.position = sala.objetivo_camara()
	if _pausa_propia and is_inside_tree():
		get_tree().paused = false
