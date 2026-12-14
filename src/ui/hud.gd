class_name Hud
extends CanvasLayer

## HUD de la sala (fase 4B, ordenado en paneles con el arte de assets/ui):
## - arriba a la izquierda: clase y arma, vida (número dentro de la barra), nivel con su barra de XP, bits y datos con
##   su icono, llaves solo con iconos, estados y exploits;
## - arriba en el centro: ubicación y oleada discreta, premio, desafío o hackeo;
## - arriba a la derecha: habilidad y dash como iconos con relleno de enfriamiento, y el minimapa al despejar;
## - abajo: aviso de puerta u objeto cercano, barra del jefe centrada y ayuda de teclas (solo en el hub y en la primera
##   sala; se desvanece al despejarla o tras DatosArte.AYUDA_SEGUNDOS).

var sala: Sala
## Partida en curso (para el minimapa y el hackeo); puede faltar en las pruebas.
var flujo: Partida

var _clase: Label
## V2-4: marco del retrato (color de la skin).
var marco_retrato: PanelContainer
var _vida: Label
var _barra: BarraArte
var _barra_xp: BarraArte
var _nivel: Label
var _habilidad_caja: IconoEnfriamiento
var _dash_caja: IconoEnfriamiento
## V2-3: rótulo del arma equipada (color de su rareza y un rombo por módulo) y ranura del consumible.
var _arma_hud: RichTextLabel
var _arma_vista: String = ""
## V2.2: segunda ranura de arma (pequeña, bajo la activa) y tarjeta del arma o cofre de arma cercano.
var _arma_2_hud: RichTextLabel
var tarjeta: TarjetaArma
var _tarjeta_vista: String = ""
var _objeto_caja: IconoEnfriamiento
var _objeto_visto: String = ""
var _fila_llaves: HBoxContainer
var _fila_exploits: HFlowContainer
var _fila_estados: HBoxContainer
var _fila_controles: HBoxContainer
var _exploits_vistos: int = -1
var _estados_vistos: String = "-"
## V2.2 (variedad de ataques): nombre y segundos de cada estado de NULL, junto a su icono.
var _textos_estados: Dictionary[StringName, Label] = {}
var _llaves_vistas: int = -1
var _mando_visto: int = -1
var _icono_reto: TextureRect
var _bits: Label
var _datos: Label
var _ubicacion: Label
var _oleada: Label
var _premio: Label
var _avisos_sinergia: int = 0
var _jefe_caja: VBoxContainer
var _jefe_nombre: Label
var _jefe_barra: BarraArte
var _presentacion: VBoxContainer
var _presentacion_nombre: Label
var _presentacion_titulo: Label
## Texto de las llaves (respaldo sin arte y para las pruebas); con iconos queda oculto para no duplicar.
var _llaves: Label
var _efectos: Label
var _reto: Label
var _puerta: Label
var _minimapa: VistaMapa
## V2.2: minimapa de la sala (modo alternativo con la acción minimapa), modo actual (índice de DatosMapa.MINIMAPA_MODOS),
## huella del estado ya dibujado (se rehace solo al cambiar) y forzado visible (escena de captura «minimapa»).
var _minimapa_sala: MinimapaSala
var minimapa_modo: int = 0
var _minimapa_huella: String = ""
var forzar_minimapa: bool = false
var _ayuda_restante: float = 0.0
## V2.1: rótulo «MODO PRUEBA» (partida del código secreto); null en una partida normal.
var _prueba: Label
## Fase 6: panel de acciones (oculto en el hub), teclas de habilidad y dash (cambian con el dispositivo) y carteles
## en pantalla (se apilan, nunca se solapan).
var _acciones: PanelContainer
var _estado: PanelContainer
var _teclas_accion: Dictionary[StringName, TextureRect] = {}
var _mando_teclas: int = -1
var _clave_dispositivo_visto: String = ""
var _minimapa_ampliado: bool = false
var _presentacion_saltar: Label
var carteles: Array[Label] = []
## Fase 7A2: seguimiento de vida baja, monedas, enfriamientos, sinergias y barra de jefe viva.
var _raiz: Control
var _borde_peligro: BordePeligro
var _bits_previos: int = -1
var _datos_previos: int = -1
var _hab_en_espera: bool = false
var _dash_previos: int = -1
var _jefe_visto: Jefe
var _jefe_fase_vista: int = 1
var _jefe_llenado: float = 1.0
## V2-pulido: zonas de la pantalla que ocupa la HUD (paneles visibles y textos del centro de arriba) con margen; los
## rótulos del mundo (puertas) se apartan de ellas (Puerta.ajustar_a_hud). Se rehacen cada fotograma; vacías sin HUD.
static var zonas: Array[Rect2] = []


class BordePeligro extends Control:
	var intensidad: float = 0.0
	var _tiempo: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		var activo: bool = Efectos.activados() and intensidad > 0.01
		visible = activo
		if not activo:
			return
		_tiempo += delta
		queue_redraw()

	func _draw() -> void:
		if not Efectos.activados() or intensidad <= 0.01:
			return
		var latido: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_tiempo * 8.0))
		var alfa: float = 0.28 * intensidad * latido
		var tam: Vector2 = size if size.x > 0.0 and size.y > 0.0 else Vector2(1280.0, 720.0)
		var grosor: float = 14.0
		var col: Color = Color(Paleta.ENEMIGO, alfa)
		draw_rect(Rect2(0, 0, tam.x, grosor), col)
		draw_rect(Rect2(0, tam.y - grosor, tam.x, grosor), col)
		draw_rect(Rect2(0, grosor, grosor, tam.y - grosor * 2.0), col)
		draw_rect(Rect2(tam.x - grosor, grosor, grosor, tam.y - grosor * 2.0), col)


## Icono de habilidad o dash con el enfriamiento como un velo que baja y el tiempo (o las cargas) encima.
class IconoEnfriamiento extends Control:
	var icono: Texture2D
	## 0 = listo, 1 = recién usado.
	var fraccion: float = 0.0
	var texto: String = ""
	var cargas: int = -1
	var color: Color = Paleta.JUGADOR
	var fuente: Font
	var destello: float = 0.0

	func _draw() -> void:
		var caja: Rect2 = Rect2(Vector2.ZERO, size)
		draw_rect(caja, Color(Paleta.FONDO, 0.85))
		if icono != null:
			draw_texture_rect(icono, caja.grow(-4.0), false, Color(1, 1, 1, 0.45 if fraccion > 0.0 else 1.0))
		if fraccion > 0.0:
			draw_rect(Rect2(0.0, 0.0, size.x, size.y * fraccion), Color(Paleta.FONDO, 0.6))
		if destello > 0.01 and Efectos.activados():
			draw_rect(caja, Color(color, 0.42 * destello))
			draw_rect(caja.grow(2.0), Color(Color.WHITE, 0.75 * destello), false, 2.0)
		draw_rect(caja, color if fraccion <= 0.0 else Paleta.BORDE, false, 2.0)
		if fuente == null:
			return
		if not texto.is_empty():
			draw_string_outline(fuente, Vector2(0, size.y * 0.5 + 6.0), texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, 4, Paleta.FONDO)
			draw_string(fuente, Vector2(0, size.y * 0.5 + 6.0), texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Paleta.TINTA)
		if cargas >= 0:
			var numero: String = str(cargas)
			draw_string_outline(fuente, Vector2(0, size.y - 3.0), numero, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 4.0, 13, 4, Paleta.FONDO)
			draw_string(fuente, Vector2(0, size.y - 3.0), numero, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 4.0, 13, color)


func _ready() -> void:
	Eventos.sinergia_activada.connect(_mostrar_sinergia)
	Eventos.sala_despejada.connect(_al_despejar)
	Eventos.jugador_danado.connect(_al_danar_jugador)
	Eventos.xp_ganada.connect(_al_ganar_xp)
	Eventos.nivel_subido.connect(_al_subir_nivel)
	Eventos.aviso.connect(func(clave: String) -> void: _cartel(tr(clave)))
	Eventos.logro_obtenido.connect(_al_logro)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Encima de los shaders de pantalla (capas 1 y 2 de Efectos) y debajo de los menús.
	layer = 3
	_raiz = Control.new()
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)
	_borde_peligro = BordePeligro.new()
	_raiz.add_child(_borde_peligro)
	_crear_estado(_raiz)
	_crear_centro(_raiz)
	_crear_acciones(_raiz)
	_crear_pie(_raiz)
	_crear_jefe(_raiz)
	Eventos.artefacto_obtenido.connect(_mostrar_artefacto)
	Eventos.dispositivo_cambiado.connect(_al_cambiar_dispositivo)
	Ajustes.cambiado.connect(_ajuste_cambiado)
	_actualizar()


func _exit_tree() -> void:
	zonas.clear()
	if Eventos.dispositivo_cambiado.is_connected(_al_cambiar_dispositivo):
		Eventos.dispositivo_cambiado.disconnect(_al_cambiar_dispositivo)
	if Ajustes.cambiado.is_connected(_ajuste_cambiado):
		Ajustes.cambiado.disconnect(_ajuste_cambiado)


func _al_cambiar_dispositivo(_tipo: StringName) -> void:
	_mando_teclas = -1
	_mando_visto = -1
	_clave_dispositivo_visto = ""
	_actualizar_controles()


## Tras remapear en Pausa → Opciones (B-026) o cambiar iconos del mando: rehace insignias y ayuda al momento.
func _ajuste_cambiado(clave: String) -> void:
	if not clave in ["teclas", "iconos_mando"]:
		return
	_mando_teclas = -1
	_mando_visto = -1
	_clave_dispositivo_visto = ""
	_actualizar_controles()


## Panel de la HUD: el 9-patch del arte a escala 2 y algo translúcido (o un recuadro plano sin arte).
static func estilo_panel() -> StyleBox:
	var base: StyleBoxTexture = Arte.estilo(&"panel_normal", DatosArte.HUD_PANEL_ESCALA)
	if base == null:
		var plano: StyleBoxFlat = StyleBoxFlat.new()
		plano.bg_color = Color(Paleta.FONDO, DatosArte.HUD_PANEL_ALFA)
		plano.border_color = Paleta.BORDE
		plano.set_border_width_all(2)
		plano.set_content_margin_all(10.0)
		return plano
	var estilo: StyleBoxTexture = base.duplicate() as StyleBoxTexture
	estilo.modulate_color = Color(1, 1, 1, DatosArte.HUD_PANEL_ALFA)
	return estilo


func _panel(padre: Control, preset: Control.LayoutPreset) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", estilo_panel())
	padre.add_child(panel)
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, DatosArte.HUD_MARGEN)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_END
	var caja: VBoxContainer = VBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", DatosArte.HUD_PANEL_SEPARACION)
	panel.add_child(caja)
	return caja


## Arriba a la izquierda: clase, vida, nivel y XP, monedas, llaves, estados y exploits.
func _crear_estado(raiz: Control) -> void:
	var caja: VBoxContainer = _panel(raiz, Control.PRESET_TOP_LEFT)
	_estado = caja.get_parent() as PanelContainer
	# V2-4: retrato de NULL con el marco del color de la skin, junto al nombre de la clase.
	var cabecera: HBoxContainer = HBoxContainer.new()
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecera.add_theme_constant_override("separation", 6)
	caja.add_child(cabecera)
	marco_retrato = marco_skin(sala.jugador.skin if is_instance_valid(sala.jugador) else DatosSkins.POR_DEFECTO, sala.clase)
	cabecera.add_child(marco_retrato)
	_clase = _etiqueta(cabecera, 15, Paleta.JUGADOR)
	_clase.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clase.text = tr("HUD_CLASE") % tr(DatosClases.CLASES[sala.clase]["nombre"])
	if sala.tipo != &"hub":
		_arma_hud = RichTextLabel.new()
		_arma_hud.bbcode_enabled = true
		_arma_hud.fit_content = true
		_arma_hud.scroll_active = false
		_arma_hud.autowrap_mode = TextServer.AUTOWRAP_OFF
		_arma_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arma_hud.custom_minimum_size.x = DatosArte.BARRA_VIDA.x
		_arma_hud.add_theme_font_size_override("normal_font_size", 13)
		_arma_hud.add_theme_color_override("font_outline_color", Paleta.FONDO)
		_arma_hud.add_theme_constant_override("outline_size", 4)
		caja.add_child(_arma_hud)
		_arma_2_hud = RichTextLabel.new()
		_arma_2_hud.bbcode_enabled = true
		_arma_2_hud.fit_content = true
		_arma_2_hud.scroll_active = false
		_arma_2_hud.autowrap_mode = TextServer.AUTOWRAP_OFF
		_arma_2_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arma_2_hud.custom_minimum_size.x = DatosArte.BARRA_VIDA.x
		_arma_2_hud.add_theme_font_size_override("normal_font_size", 11)
		_arma_2_hud.add_theme_color_override("font_outline_color", Paleta.FONDO)
		_arma_2_hud.add_theme_constant_override("outline_size", 4)
		_arma_2_hud.modulate.a = 0.85
		caja.add_child(_arma_2_hud)
		_actualizar_arma()
	_barra = BarraArte.crear(&"barra_vida_marco", &"barra_vida_relleno", DatosArte.BARRA_VIDA, Paleta.JUGADOR)
	_barra.mostrar_rastro = true
	caja.add_child(_barra)
	# Fase 6: en el Sótano la HUD es mínima (sin barra de vida, nivel ni habilidad): los carteles del mundo se ven.
	_barra.visible = sala.tipo != &"hub"
	_vida = _etiqueta(_barra, 15, Paleta.TINTA, HORIZONTAL_ALIGNMENT_CENTER)
	_vida.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vida.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fila_xp: HBoxContainer = _fila(caja)
	fila_xp.add_theme_constant_override("separation", 8)
	_nivel = _etiqueta(fila_xp, 13, Paleta.XP)
	_barra_xp = BarraArte.crear(&"barra_xp_marco", &"barra_xp_relleno", DatosArte.BARRA_XP_HUD, Paleta.XP)
	_barra_xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_xp.add_child(_barra_xp)
	fila_xp.visible = sala.tipo != &"hub"
	var fila_monedas: HBoxContainer = _fila(caja)
	fila_monedas.add_theme_constant_override("separation", 4)
	_icono(fila_monedas, Arte.fotograma(&"bits"), 24, tr("BITS"))
	_bits = _etiqueta(fila_monedas, 15, Paleta.BITS)
	_bits.custom_minimum_size.x = 48.0
	_icono(fila_monedas, Arte.fotograma(&"datos"), 24, tr("DATOS"))
	_datos = _etiqueta(fila_monedas, 15, Paleta.DATOS)
	_datos.custom_minimum_size.x = 48.0
	_fila_llaves = _fila(fila_monedas)
	_llaves = _etiqueta(caja, 13, Paleta.DATOS)
	_efectos = _etiqueta(caja, 12, Paleta.TINTA)
	_efectos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_efectos.custom_minimum_size.x = DatosArte.BARRA_VIDA.x
	_fila_estados = _fila(caja)
	_fila_exploits = HFlowContainer.new()
	_fila_exploits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila_exploits.custom_minimum_size.x = DatosArte.BARRA_VIDA.x
	_fila_exploits.add_theme_constant_override("h_separation", 2)
	_fila_exploits.add_theme_constant_override("v_separation", 2)
	caja.add_child(_fila_exploits)


## Arriba en el centro: ubicación, oleada (discreta), premio y desafío.
func _crear_centro(raiz: Control) -> void:
	var centro: VBoxContainer = VBoxContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_theme_constant_override("separation", 0)
	raiz.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	centro.offset_left = -DatosArte.HUD_CENTRO_ANCHO * 0.5
	centro.offset_right = DatosArte.HUD_CENTRO_ANCHO * 0.5
	centro.offset_top = DatosArte.HUD_MARGEN
	# V2.1: partida de prueba: rótulo fijo arriba del todo; el centro baja para no pisarse con él.
	if Juego.prueba:
		centro.offset_top += DatosCodigos.HUD_DESPLAZAMIENTO
		_crear_rotulo_prueba(raiz)
	_ubicacion = _etiqueta(centro, 14, Paleta.JUGADOR, HORIZONTAL_ALIGNMENT_CENTER)
	_oleada = _etiqueta(centro, 14, Paleta.TINTA, HORIZONTAL_ALIGNMENT_CENTER)
	_oleada.modulate.a = DatosArte.HUD_OLEADA_ALFA
	_premio = _etiqueta(centro, 14, Paleta.XP, HORIZONTAL_ALIGNMENT_CENTER)
	_reto = _etiqueta(centro, 15, Paleta.ENEMIGO, HORIZONTAL_ALIGNMENT_CENTER)
	for etiqueta: Label in [_ubicacion, _oleada, _premio, _reto]:
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if sala.desafio != null:
		_icono_reto = _icono(centro, Arte.icono(sala.desafio.regla, 32, "desafios"), DatosArte.ICONO_HUD)
		if is_instance_valid(_icono_reto):
			_icono_reto.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if sala.tipo == &"hub":
		_ubicacion.text = tr("SOTANO")
	else:
		var zona: int = Juego.partida["zona"]
		_ubicacion.text = tr("UBICACION") % [tr("ZONA_%d" % zona), Juego.partida["sala"] + 1, Sector.PASOS.size()]
		if sala.tipo == &"jefe":
			_ubicacion.text += "  ·  " + tr(String(DatosZonas.JEFES[zona - 1]).to_upper())
	if sala.tipo != &"hub" and Juego.partida["zona"] == 1 and Juego.partida["sala"] == 0 and Juego.partida.get("regalo_bit", "") != "":
		_premio.text = tr("BIT_REGALO") % tr(String(Juego.partida["regalo_bit"]).to_upper())


## V2.1: «MODO PRUEBA» fijo arriba en el centro durante toda la partida (historia y Arcade). V2.2: si el modo prueba se
## apagó (pausa → Código), un rótulo más discreto «PARTIDA DE PRUEBA (no cuenta)»: la marca no vuelve atrás.
func _crear_rotulo_prueba(raiz: Control) -> void:
	_prueba = Label.new()
	var encendido: bool = ModoPrueba.encendido()
	_prueba.text = tr("HUD_MODO_PRUEBA" if encendido else "HUD_PARTIDA_PRUEBA")
	if not encendido:
		_prueba.modulate.a = DatosCodigos.HUD_DISCRETO_ALFA
	_prueba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prueba.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(_prueba)
	_prueba.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_prueba.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prueba.offset_top = DatosCodigos.HUD_ROTULO_ALTO
	_prueba.add_theme_font_size_override("font_size", DatosCodigos.HUD_ROTULO_LETRA)
	var fondo: StyleBoxFlat = StyleBoxFlat.new()
	fondo.bg_color = Color(Paleta.FONDO, 0.82)
	fondo.border_color = DatosCodigos.HUD_COLOR
	fondo.set_border_width_all(1)
	fondo.set_content_margin_all(3)
	fondo.content_margin_left = 10
	fondo.content_margin_right = 10
	_prueba.add_theme_stylebox_override("normal", fondo)
	_prueba.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prueba.add_theme_color_override("font_color", DatosCodigos.HUD_COLOR)
	_prueba.add_theme_color_override("font_outline_color", Paleta.FONDO)
	_prueba.add_theme_constant_override("outline_size", 4)


## Arriba a la derecha: habilidad y dash con su enfriamiento, y el minimapa.
func _crear_acciones(raiz: Control) -> void:
	var caja: VBoxContainer = _panel(raiz, Control.PRESET_TOP_RIGHT)
	_acciones = caja.get_parent() as PanelContainer
	_acciones.visible = sala.tipo != &"hub"
	var fila: HBoxContainer = _fila(caja)
	fila.alignment = BoxContainer.ALIGNMENT_END
	fila.add_theme_constant_override("separation", 6)
	_habilidad_caja = _caja_enfriamiento(fila, Arte.icono_habilidad(sala.jugador.habilidad_id, 32), tr(sala.jugador.datos_combate()["habilidad"]), &"habilidad")
	_dash_caja = _caja_enfriamiento(fila, Arte.icono_exploit(&"dash_extra", 32), tr("TECLA_DASH"), &"dash")
	if sala.tipo != &"hub":
		_objeto_caja = _caja_enfriamiento(fila, null, tr("HUD_SIN_CONSUMIBLE"), &"usar_objeto")
	if is_instance_valid(flujo) and sala.tipo != &"hub" and flujo.modo.tiene_mapa():
		_minimapa = VistaMapa.crear(flujo, false)
		_minimapa.custom_minimum_size = DatosArte.HUD_MINIMAPA
		caja.add_child(_minimapa)
		_minimapa.visible = false
		_minimapa_sala = MinimapaSala.new()
		_minimapa_sala.sala = sala
		_minimapa_sala.custom_minimum_size = DatosArte.HUD_MINIMAPA
		caja.add_child(_minimapa_sala)
		_minimapa_sala.visible = false


## Icono de la acción con su enfriamiento y la tecla (o botón del mando) en la esquina: sin nombre, que se cortaba;
## el nombre queda como consejo emergente.
func _caja_enfriamiento(padre: Control, textura: Texture2D, nombre: String, accion: StringName) -> IconoEnfriamiento:
	var caja: IconoEnfriamiento = IconoEnfriamiento.new()
	caja.icono = textura
	caja.fuente = Tema.fuente()
	caja.tooltip_text = nombre
	caja.set_meta(&"nombre", nombre)
	caja.custom_minimum_size = Vector2.ONE * DatosArte.HUD_ACCION
	caja.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(caja)
	var tecla: TextureRect = TextureRect.new()
	tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tecla.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tecla.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tecla.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tecla.size = Vector2.ONE * DatosArte.HUD_TECLA_ACCION
	tecla.position = Vector2.ONE * (DatosArte.HUD_ACCION - DatosArte.HUD_TECLA_ACCION * 0.75)
	caja.add_child(tecla)
	_teclas_accion[accion] = tecla
	_poner_tecla(accion)
	return caja


## Tecla o botón de una acción según el último dispositivo usado (y la asignación de Opciones).
func _poner_tecla(accion: StringName) -> void:
	var tecla: TextureRect = _teclas_accion.get(accion)
	if tecla == null:
		return
	var control: Dictionary = Controles.icono_de(accion)
	tecla.texture = control["textura"]
	for hijo: Node in tecla.get_children():
		hijo.queue_free()
	_letra(tecla, String(control["letra"]))


## Abajo: aviso de puerta u objeto cercano y ayuda de teclas.
func _crear_pie(raiz: Control) -> void:
	_puerta = _etiqueta(raiz, 16, Paleta.TINTA, HORIZONTAL_ALIGNMENT_CENTER)
	_puerta.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_puerta.offset_left = -DatosArte.HUD_CENTRO_ANCHO * 0.5
	_puerta.offset_right = DatosArte.HUD_CENTRO_ANCHO * 0.5
	_puerta.offset_top = -150.0
	_puerta.offset_bottom = -120.0
	var pie: Label = _etiqueta(raiz, 13, Paleta.TINTA, HORIZONTAL_ALIGNMENT_CENTER)
	pie.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pie.offset_top = -40.0
	pie.offset_bottom = -14.0
	pie.text = tr("HUD_CONTROLES")
	_fila_controles = HBoxContainer.new()
	_fila_controles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila_controles.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila_controles.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_fila_controles.offset_top = -40.0
	_fila_controles.offset_bottom = -14.0
	raiz.add_child(_fila_controles)
	_actualizar_controles()
	# Con los iconos de control disponibles, el texto de controles se queda como respaldo oculto.
	pie.visible = _fila_controles.get_child_count() == 0
	var primera: bool = sala.tipo != &"hub" and int(Juego.partida.get("zona", 1)) == 1 and int(Juego.partida.get("sala", 0)) == 0
	_ayuda_restante = DatosArte.AYUDA_SEGUNDOS if sala.tipo == &"hub" or primera else 0.0
	_fila_controles.visible = _ayuda_restante > 0.0
	pie.visible = pie.visible and _ayuda_restante > 0.0
	_fila_controles.set_meta(&"respaldo", pie)


## ¿Se ve todavía la ayuda de teclas? (las pruebas y las capturas la consultan).
func ayuda_visible() -> bool:
	return is_instance_valid(_fila_controles) and _fila_controles.visible


func _ocultar_ayuda() -> void:
	if _ayuda_restante <= 0.0 or not is_instance_valid(_fila_controles):
		return
	_ayuda_restante = 0.0
	var respaldo: Label = _fila_controles.get_meta(&"respaldo") as Label
	var animacion: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	animacion.tween_property(_fila_controles, "modulate:a", 0.0, DatosArte.AYUDA_FUNDIDO)
	if is_instance_valid(respaldo):
		animacion.tween_property(respaldo, "modulate:a", 0.0, DatosArte.AYUDA_FUNDIDO)
	animacion.chain().tween_callback(func() -> void:
		_fila_controles.visible = false
		if is_instance_valid(respaldo):
			respaldo.visible = false)


func _crear_jefe(raiz: Control) -> void:
	_jefe_caja = VBoxContainer.new()
	_jefe_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jefe_caja.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_jefe_caja.offset_left = -DatosJefes.BARRA_ANCHO * 0.5
	_jefe_caja.offset_right = DatosJefes.BARRA_ANCHO * 0.5
	_jefe_caja.offset_top = -104.0
	_jefe_caja.offset_bottom = -48.0
	raiz.add_child(_jefe_caja)
	_jefe_nombre = _etiqueta(_jefe_caja, 17, Paleta.ENEMIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_jefe_barra = BarraArte.crear(&"barra_jefe_marco", &"barra_jefe_relleno", DatosArte.BARRA_JEFE if Arte.ui(&"barra_jefe_marco") != null else Vector2(DatosJefes.BARRA_ANCHO, 12), Paleta.ENEMIGO)
	_jefe_barra.mostrar_rastro = true
	_jefe_caja.add_child(_jefe_barra)
	_jefe_caja.offset_left = -_jefe_barra.custom_minimum_size.x * 0.5
	_jefe_caja.offset_right = _jefe_barra.custom_minimum_size.x * 0.5
	# El marco del arte ya trae las marcas de fase; sin arte se dibujan.
	for umbral: float in (DatosJefes.UMBRALES if not _jefe_barra.con_arte() else []):
		var marca: ColorRect = ColorRect.new()
		marca.color = Paleta.TINTA
		marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marca.position = Vector2(DatosJefes.BARRA_ANCHO * umbral - DatosJefes.BARRA_MARCA.x * 0.5, -3.0)
		marca.size = DatosJefes.BARRA_MARCA
		_jefe_barra.add_child(marca)
	_jefe_caja.visible = false
	_presentacion = VBoxContainer.new()
	_presentacion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_presentacion.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_presentacion.offset_left = -500.0
	_presentacion.offset_right = 500.0
	_presentacion.offset_top = -90.0
	_presentacion.offset_bottom = 90.0
	raiz.add_child(_presentacion)
	_presentacion_nombre = _etiqueta(_presentacion, 72, Paleta.ENEMIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_presentacion_titulo = _etiqueta(_presentacion, 22, Paleta.TINTA, HORIZONTAL_ALIGNMENT_CENTER)
	_presentacion_saltar = _etiqueta(_presentacion, 14, Paleta.BORDE, HORIZONTAL_ALIGNMENT_CENTER)
	_presentacion_saltar.text = tr("JEFE_SALTAR_DIN") % Controles.texto_de(&"interactuar")
	_presentacion.visible = false


func _actualizar_jefe() -> void:
	var jefe: Jefe = sala.jefe
	var vivo: bool = is_instance_valid(jefe) and jefe.salud.vida > 0.0
	_jefe_caja.visible = vivo
	# V2.1: con cinemática de jefe (CineJefe) el cartel es suyo; esta tarjeta queda para sin pantalla, con el bot o sin efectos.
	_presentacion.visible = vivo and jefe.presentacion > 0.0 and not jefe.con_cine
	if not vivo:
		_jefe_visto = null
		return
	if _jefe_visto != jefe:
		_jefe_visto = jefe
		_jefe_fase_vista = jefe.fase
		_jefe_barra.grietas = maxi(0, jefe.fase - 1)
		_jefe_barra.chispa_punta = 0.0
		if Efectos.activados() and _jefe_caja.is_inside_tree():
			_jefe_llenado = 0.0
			_jefe_barra.chispa_punta = 1.0
			var anim: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
			anim.tween_property(self, ^"_jefe_llenado", 1.0, 0.65).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			anim.tween_property(_jefe_barra, ^"chispa_punta", 0.0, 0.8)
			_jefe_caja.modulate.a = 0.0
			anim.tween_property(_jefe_caja, ^"modulate:a", 1.0, 0.3)
		else:
			_jefe_llenado = 1.0
	elif jefe.fase > _jefe_fase_vista:
		_jefe_fase_vista = jefe.fase
		_jefe_barra.agrietar(jefe.fase - 1)
		Efectos.pulso_ui(_jefe_nombre, 1.24, 0.22)
		Sonido.sfx(&"escudo_roto", null, 0.85)
	var nombre: String = String(jefe.id_jefe).to_upper()
	_jefe_barra.max_value = jefe.salud.maxima()
	_jefe_barra.value = jefe.salud.vida * _jefe_llenado
	_jefe_nombre.text = tr("JEFE_BARRA") % [tr(nombre), jefe.fase, DatosJefes.UMBRALES.size() + 1]
	# V2.5: mientras el tope de ritmo recorta golpes, la barra se tiñe y el nombre lo dice.
	if jefe.blindaje > 0.0:
		_jefe_nombre.text += tr("JEFE_BLINDAJE")
	_jefe_barra.modulate = DatosJefes.BLINDAJE_TINTE if jefe.blindaje > 0.0 else Color.WHITE
	_presentacion_nombre.text = tr(nombre).to_upper()
	_presentacion_titulo.text = tr(nombre + "_TITULO")
	_presentacion.modulate.a = clampf(jefe.presentacion, 0.0, 1.0)


func _process(delta: float) -> void:
	if _ayuda_restante > 0.0 and not get_tree().paused:
		_ayuda_restante -= delta
		if _ayuda_restante <= 0.0:
			_ayuda_restante = 0.01
			_ocultar_ayuda()
	_actualizar()
	_ajustar_tarjeta()
	atenuar_paneles(delta)
	actualizar_zonas()


## V2.5 (B4): paneles de la HUD que pueden tapar el mundo (los de arriba, la tarjeta del arma y la HUD del Arcade).
func paneles_opacos() -> Array[Control]:
	var lista: Array[Control] = []
	if not is_instance_valid(_raiz):
		return lista
	for hijo: Node in _raiz.get_children():
		if (hijo is PanelContainer or hijo is HudArcade) and (hijo as Control).is_visible_in_tree():
			lista.append(hijo as Control)
	return lista


## V2.5 (B4): rectángulos de pantalla que la HUD no debe tapar: el jugador y cada puerta abierta (sprite, rótulo con
## iconos y previsión, y la casilla desde la que se usa).
func cajas_criticas() -> Array[Rect2]:
	var cajas: Array[Rect2] = []
	if not is_instance_valid(sala) or not sala.is_inside_tree():
		return cajas
	var lienzo: Transform2D = get_viewport().get_canvas_transform()
	if is_instance_valid(sala.jugador):
		cajas.append(lienzo * Rect2(sala.jugador.global_position - DatosArte.HUD_CAJA_JUGADOR * Vector2(0.5, 1.0), DatosArte.HUD_CAJA_JUGADOR))
	for puerta: Puerta in sala.puertas:
		if is_instance_valid(puerta) and puerta.abierta:
			cajas.append(lienzo * puerta.caja_visible())
	return cajas


## V2.5 (B4): un panel con el jugador o una puerta abierta debajo se vuelve casi transparente (HUD_ATENUADO_ALFA) y
## deja de contar para Hud.zonas mientras tanto. Pasa sobre todo con el minimapa ampliado, la tarjeta del arma o en
## ultrawide; el generador ya pone las puertas fuera del panel de arriba (DatosZonas.fila_puerta_arriba).
## `delta` < 0: sin fundido (pruebas).
func atenuar_paneles(delta: float = -1.0) -> void:
	var criticas: Array[Rect2] = cajas_criticas()
	for panel: Control in paneles_opacos():
		var caja: Rect2 = panel.get_global_rect()
		var tapa: bool = false
		for critica: Rect2 in criticas:
			if caja.intersects(critica):
				tapa = true
				break
		panel.set_meta(&"atenuado", tapa)
		var objetivo: float = DatosArte.HUD_ATENUADO_ALFA if tapa else 1.0
		panel.modulate.a = objetivo if delta < 0.0 else move_toward(panel.modulate.a, objetivo, delta * DatosArte.HUD_ATENUADO_VELOCIDAD)


## V2-pulido: rehace Hud.zonas (rectángulos de pantalla de los paneles visibles y de los textos del centro, con margen).
## V2.5: sin los paneles atenuados (el rótulo de una puerta puede quedar debajo: el panel ya es casi transparente).
func actualizar_zonas() -> void:
	zonas.clear()
	if not is_instance_valid(_raiz) or not visible:
		return
	for panel: Control in paneles_opacos():
		if not panel.get_meta(&"atenuado", false):
			zonas.append(panel.get_global_rect().grow(DatosArte.HUD_MARGEN_ROTULOS))
	if is_instance_valid(tarjeta) and tarjeta.is_visible_in_tree() and not tarjeta.get_meta(&"atenuado", false):
		zonas.append(tarjeta.get_global_rect().grow(DatosArte.HUD_MARGEN_ROTULOS))
	for cartel: Label in carteles:
		if is_instance_valid(cartel) and cartel.is_visible_in_tree():
			zonas.append(cartel.get_global_rect().grow(DatosArte.HUD_MARGEN_ROTULOS))
	for etiqueta: Label in [_ubicacion, _oleada, _premio, _reto, _prueba]:
		if is_instance_valid(etiqueta) and etiqueta.is_visible_in_tree() and not etiqueta.text.is_empty():
			zonas.append(etiqueta.get_global_rect().grow(DatosArte.HUD_MARGEN_ROTULOS))


func _actualizar() -> void:
	var jugador: Jugador = sala.jugador
	_barra.max_value = jugador.salud.maxima()
	_barra.value = jugador.salud.vida
	var frac_vida: float = jugador.salud.vida / maxf(1.0, jugador.salud.maxima())
	var vida_baja: bool = sala.tipo != &"hub" and frac_vida > 0.0 and frac_vida <= DatosArte.VIDA_BAJA_UMBRAL
	_barra.pulso_latido = 1.0 if vida_baja else 0.0
	if is_instance_valid(_borde_peligro):
		_borde_peligro.intensidad = clampf(1.0 - frac_vida / DatosArte.VIDA_BAJA_UMBRAL, 0.35, 1.0) if vida_baja else 0.0
	_vida.modulate = Paleta.ENEMIGO.lerp(Color.WHITE, 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.01)) if vida_baja and Efectos.activados() else Color.WHITE
	_barra_xp.max_value = maxf(1.0, float(Juego.xp_siguiente()))
	_barra_xp.value = float(Juego.partida["xp"])
	_actualizar_iconos(jugador)
	_actualizar_controles()
	_vida.text = tr("HUD_VIDA") % [ceili(jugador.salud.vida), roundi(jugador.salud.maxima())]
	_nivel.text = tr("HUD_NIVEL") % Juego.partida["nivel"]
	if Juego.partida["nivel"] == DatosClases.NIVEL_MAXIMO:
		_nivel.text = tr("HUD_NIVEL_MAXIMO") % DatosClases.NIVEL_MAXIMO
	_barra_xp.tooltip_text = tr("HUD_XP") % [Juego.partida["nivel"], Juego.partida["xp"], Juego.xp_siguiente()]
	_oleada.text = tr("HUD_OLEADA") % [maxi(1, sala.oleada), sala.oleadas.size()]
	if sala.oleadas.is_empty() or sala.despejada:
		_oleada.text = (tr("HUD_PORTAL_DIN") % Controles.texto_de(&"interactuar")) if sala.tipo == &"hub" else (tr("HUD_PUERTAS_DIN") % Controles.texto_de(&"interactuar"))
	var bits_actual: int = int(Juego.partida["bits"])
	if _bits_previos >= 0 and bits_actual > _bits_previos:
		_rebotar_moneda(_bits, bits_actual - _bits_previos, Paleta.BITS)
	_bits_previos = bits_actual
	_bits.text = str(bits_actual)
	var datos_actual: int = int(Juego.partida["datos"])
	if _datos_previos >= 0 and datos_actual > _datos_previos:
		_rebotar_moneda(_datos, datos_actual - _datos_previos, Paleta.DATOS)
	_datos_previos = datos_actual
	_datos.text = str(datos_actual)
	_actualizar_acciones(jugador)
	_actualizar_exploracion()
	_actualizar_jefe()
	_actualizar_arma()
	_actualizar_objeto()


## V2-3: nombre del arma en el color de su rareza y un rombo por módulo (★ el legendario) en su color.
static func texto_arma(arma: Dictionary) -> String:
	var color: Color = DatosRarezasArma.color(StringName(arma.get("rareza", "comun")))
	var texto: String = "[color=#%s]%s[/color]" % [color.to_html(false), DatosRarezasArma.nombre(arma).replace("[", "[lb]")]
	var marcas: String = ""
	for id: Variant in arma.get("modulos", []):
		# V2-pulido: icono propio del módulo (tools/arte/gen_pulido.py); el rombo de color queda de respaldo.
		var icono_mod: Texture2D = Arte.icono(StringName(String(id)), 16, "modulos")
		if icono_mod != null and not icono_mod.resource_path.is_empty():
			marcas += "[img=%dx%d]%s[/img]" % [DatosArte.HUD_ICONO_MODULO, DatosArte.HUD_ICONO_MODULO, icono_mod.resource_path]
			continue
		marcas += "[color=#%s]◆[/color]" % DatosRarezasArma.COLOR_MODULO.get(StringName(String(id)), Paleta.TINTA).to_html(false)
	if String(arma.get("legendario", "")) != "":
		marcas += "[color=#%s]★[/color]" % DatosRarezasArma.color(DatosRarezasArma.LEGENDARIA).to_html(false)
	return texto if marcas.is_empty() else marcas + " " + texto


func _actualizar_arma() -> void:
	if not is_instance_valid(_arma_hud) or Juego.partida.is_empty():
		return
	var arma: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	var segunda: Dictionary = Juego.partida.get("arma_2", {})
	var clave: String = JSON.stringify(arma) + JSON.stringify(segunda) + Controles.texto_de(&"cambiar_arma")
	if clave == _arma_vista:
		return
	var previa: bool = not _arma_vista.is_empty()
	_arma_vista = clave
	_arma_hud.text = texto_arma(arma)
	if is_instance_valid(_arma_2_hud):
		_arma_2_hud.text = texto_segunda(segunda)
	if previa:
		Efectos.pulso_ui(_arma_hud, 1.08, 0.18)


## V2.2: la segunda ranura (pequeña): la tecla o botón de cambiar y el arma con su rareza, o «vacía».
static func texto_segunda(segunda: Dictionary) -> String:
	var tecla: String = "[%s] ⇄ " % Controles.texto_de(&"cambiar_arma").replace("[", "[lb]")
	if segunda.is_empty():
		return tecla + TranslationServer.translate("HUD_RANURA_VACIA")
	return tecla + texto_arma(segunda)


## V2.2: tarjeta del arma (o del cofre de arma) cercana, con la comparación frente a la de la mano. Se rehace solo si
## cambia lo que enseña.
func _actualizar_tarjeta(objeto: Interactuable) -> void:
	var arma: Dictionary = {}
	if objeto != null and objeto.tipo == &"arma" and not objeto.usado:
		arma = objeto.datos.get("arma", {})
	var clave: String = "" if arma.is_empty() else JSON.stringify(arma) + JSON.stringify(Juego.partida.get("arma_2", {})) + JSON.stringify(DatosRarezasArma.equipada(Juego.partida)) + Controles.texto_de(&"interactuar")
	if clave == _tarjeta_vista:
		return
	_tarjeta_vista = clave
	if is_instance_valid(tarjeta):
		tarjeta.queue_free()
		tarjeta = null
	if arma.is_empty():
		return
	var accion: StringName = &"recoger" if Juego.partida.get("arma_2", {}).is_empty() else &"cambiar"
	tarjeta = TarjetaArma.crear(arma, DatosRarezasArma.equipada(Juego.partida), sala.clase, accion)
	tarjeta.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tarjeta.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tarjeta.grow_vertical = Control.GROW_DIRECTION_END
	tarjeta.offset_right = -DatosArte.HUD_MARGEN
	_raiz.add_child(tarjeta)
	_ajustar_tarjeta()


## Mantiene la tarjeta del arma siempre por debajo del panel de acciones/minimapa (sin solape).
func _ajustar_tarjeta() -> void:
	if not is_instance_valid(tarjeta) or not tarjeta.is_visible_in_tree():
		return
	var alto_vista: float = get_viewport().get_visible_rect().size.y
	var limite_arriba: float = float(DatosArte.HUD_MARGEN)
	if is_instance_valid(_acciones) and _acciones.is_visible_in_tree():
		limite_arriba = maxf(limite_arriba, _acciones.get_global_rect().end.y + float(DatosArte.HUD_MARGEN))
	var alto_tarjeta: float = tarjeta.get_combined_minimum_size().y
	var y_ideal: float = clampf((alto_vista - alto_tarjeta) * 0.5, limite_arriba, maxf(limite_arriba, alto_vista - alto_tarjeta - float(DatosArte.HUD_MARGEN)))
	tarjeta.offset_top = y_ideal
	tarjeta.offset_bottom = y_ideal + alto_tarjeta


## V2-3: ranura del consumible (icono, cargas y la tecla o botón de usar_objeto).
func _actualizar_objeto() -> void:
	if not is_instance_valid(_objeto_caja):
		return
	var id: StringName = Consumibles.actual()
	var clave: String = "%s:%d" % [id, int(Juego.partida.get("consumible_cargas", 0))]
	if clave == _objeto_visto:
		return
	var antes: String = _objeto_visto
	_objeto_visto = clave
	_objeto_caja.icono = Consumibles.icono(id, 32)
	_objeto_caja.cargas = int(Juego.partida.get("consumible_cargas", 0)) if id != &"" else -1
	_objeto_caja.fraccion = 0.0 if id != &"" else 1.0
	_objeto_caja.color = DatosConsumibles.color(id) if id != &"" else Paleta.BORDE
	_objeto_caja.tooltip_text = tr("CONS_" + String(id).to_upper()) if id != &"" else tr("HUD_SIN_CONSUMIBLE")
	_objeto_caja.queue_redraw()
	if not antes.is_empty() and id != &"":
		_destellar_listo(_objeto_caja)


## Relleno de enfriamiento de la habilidad y el dash (el total se toma del primer valor tras usarlos).
func _actualizar_acciones(jugador: Jugador) -> void:
	var restante: float = jugador.habilidad_restante
	if _hab_en_espera and restante <= 0.0:
		_destellar_listo(_habilidad_caja)
	_hab_en_espera = restante > 0.0
	var total: float = maxf(float(_habilidad_caja.get_meta(&"total", 0.0)), restante) if restante > 0.0 else 0.0
	_habilidad_caja.set_meta(&"total", total)
	_habilidad_caja.fraccion = restante / total if total > 0.0 else 0.0
	_habilidad_caja.texto = tr("HUD_SEGUNDOS") % restante if restante > 0.0 else ""
	_habilidad_caja.queue_redraw()
	var recarga_total: float = DatosClases.DASH_RECARGA * jugador.estadisticas.obtener(&"dash_recarga")
	if _dash_previos >= 0 and jugador.dash_disponibles > _dash_previos:
		_destellar_listo(_dash_caja)
	_dash_previos = jugador.dash_disponibles
	_dash_caja.cargas = jugador.dash_disponibles
	_dash_caja.fraccion = clampf(jugador.dash_recarga / maxf(recarga_total, 0.01), 0.0, 1.0) if jugador.dash_disponibles == 0 else 0.0
	_dash_caja.texto = tr("HUD_SEGUNDOS") % jugador.dash_recarga if jugador.dash_disponibles == 0 and jugador.dash_recarga > 0.0 else ""
	_dash_caja.queue_redraw()


func _destellar_listo(caja: IconoEnfriamiento) -> void:
	if not is_instance_valid(caja):
		return
	# El aviso sonoro no depende de los efectos de pantalla (7AF); el destello sí.
	Sonido.sfx(&"recoger_xp", null, 1.45)
	if not Efectos.activados() or not caja.is_inside_tree():
		return
	Efectos.pulso_ui(caja, 1.18, 0.18)
	caja.destello = 1.0
	var anim: Tween = caja.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	anim.tween_property(caja, ^"destello", 0.0, 0.32).set_ease(Tween.EASE_OUT)


func _rebotar_moneda(etiqueta: Label, delta_val: int, col: Color) -> void:
	if not is_instance_valid(etiqueta):
		return
	Efectos.pulso_ui(etiqueta, 1.28, 0.18)
	AnimacionUI.destello_control(etiqueta, Color(col.r * 1.6, col.g * 1.6, col.b * 1.6, 1.0), 0.25)
	if not Efectos.activados() or not is_instance_valid(_raiz) or not _raiz.is_inside_tree():
		return
	var suma: Label = _etiqueta(_raiz, 13, col)
	suma.text = tr("HUD_SUMA") % delta_val
	suma.global_position = etiqueta.global_position + Vector2(6.0, -4.0)
	var anim: Tween = suma.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	anim.tween_property(suma, ^"global_position:y", suma.global_position.y - 18.0, 0.45).set_ease(Tween.EASE_OUT)
	anim.tween_property(suma, ^"modulate:a", 0.0, 0.35).set_delay(0.1)
	anim.chain().tween_callback(func() -> void:
		if is_instance_valid(suma):
			suma.queue_free())


func _al_danar_jugador(_cant: float, _vida_actual: float) -> void:
	if is_instance_valid(_barra):
		_barra.registrar_golpe_rastro()
		_barra.sacudir_barra(5.5)


func _al_ganar_xp(_n: int) -> void:
	if is_instance_valid(_barra_xp):
		_barra_xp.destello_llenado()


func _al_subir_nivel(_nuevo: int) -> void:
	if is_instance_valid(_barra_xp):
		_barra_xp.destello_llenado()
	if is_instance_valid(_nivel):
		Efectos.pulso_ui(_nivel, 1.32, 0.24)
		AnimacionUI.destello_control(_nivel, Color(1.6, 2.0, 1.1, 1.0), 0.36)
	_cartel(tr("NIVEL_SUBIDO"))


func _al_logro(id: StringName) -> void:
	_cartel(tr("LOGRO_AVISO") % tr("LOGRO_" + String(id).to_upper()), Arte.ui(&"medalla_logro"))


## Llaves y efectos temporales.
static func texto_efectos() -> String:
	var partes: PackedStringArray = []
	for id: String in Juego.partida.get("efectos", {}):
		partes.append(TranslationServer.translate("EFECTO_" + id.to_upper()) % int(Juego.partida["efectos"][id]))
	for id: String in Juego.partida.get("pactos", []):
		partes.append(Descripciones.texto("PACTO_ESTADO_" + id.to_upper()))
	return " · ".join(partes)


## Llaves, regla del desafío, hackeo, minijuego, puerta cercana y minimapa con la sala despejada.
func _actualizar_exploracion() -> void:
	if sala.tipo == &"hub":
		_llaves.text = ""
		_efectos.text = ""
		_llaves.visible = false
		_efectos.visible = false
		return
	_llaves.text = tr("HUD_LLAVES") % [int(Juego.partida.get("llaves", 0)), DatosSecretos.LLAVES_MAX]
	# Con los iconos de llave el texto sobra (no se duplica); sin arte queda como respaldo.
	_llaves.visible = _fila_llaves.get_child_count() == 0
	_efectos.text = texto_efectos()
	_efectos.visible = not _efectos.text.is_empty()
	_reto.text = ""
	if is_instance_valid(_icono_reto):
		_icono_reto.visible = not sala.despejada
		_icono_reto.modulate = Color.WHITE if sala.desafio.cumpliendo() else Color(1, 1, 1, 0.35)
	if sala.desafio != null and not sala.despejada:
		_reto.text = tr("HUD_DESAFIO") % [Descripciones.texto("REGLA_" + String(sala.desafio.regla).to_upper()), tr("DESAFIO_EN_CURSO" if sala.desafio.cumpliendo() else "DESAFIO_PERDIDO")]
	if is_instance_valid(flujo) and flujo.exploracion.hackeo_activo():
		_reto.text = tr("HUD_HACKEO") % roundi(flujo.exploracion.progreso_hackeo() * 100.0)
	_puerta.text = ""
	if sala.despejada:
		var tecla_usar: String = Controles.texto_de(&"interactuar")
		for puerta: Puerta in sala.puertas:
			if sala.jugador.global_position.distance_to(puerta.global_position) <= DatosZonas.RADIO_PUERTA * 2.0:
				_puerta.text = tr("HUD_PUERTA_DIN") % [tecla_usar, Puerta.rotulo(puerta.tipo, puerta.premio)]
		if is_instance_valid(flujo):
			var objeto: Interactuable = flujo.exploracion.cercano(sala.jugador.global_position)
			if objeto != null:
				var accion: String = tr("CERRADURA_HUD") % DatosSecretos.FORZAR_BITS if objeto.tiene_cerradura() else tr("OBJ_" + String(objeto.tipo).to_upper())
				_puerta.text = tr("HUD_USAR_DIN") % [tecla_usar, accion]
	# V2.2: la tarjeta del arma cercana (también en plena oleada de la arena; se va al alejarse).
	_actualizar_tarjeta(flujo.exploracion.cercano(sala.jugador.global_position) if is_instance_valid(flujo) and is_instance_valid(sala.jugador) else null)
	_actualizar_minimapa()


## V2.2: minimapa del sector (o de la sala, con la acción minimapa). De serie solo con la sala despejada (ajuste
## «minimapa_visible»: «siempre»), con el tamaño del ajuste «minimapa_tamano»; nunca con el contrato Niebla.
func _actualizar_minimapa() -> void:
	if not is_instance_valid(_minimapa):
		return
	VistaMapa.anotar_sala(flujo)
	var siempre: bool = String(Ajustes.valores.get("minimapa_visible", "despejar")) == "siempre"
	var mostrar: bool = (sala.despejada or siempre or forzar_minimapa) and not Contratos.niebla()
	var modo: StringName = DatosMapa.MINIMAPA_MODOS[clampi(minimapa_modo, 0, DatosMapa.MINIMAPA_MODOS.size() - 1)]
	var medida: Vector2 = medida_minimapa(modo)
	_minimapa.visible = mostrar and modo != &"sala"
	_minimapa.ampliado = modo == &"ampliado"
	_minimapa_ampliado = _minimapa.ampliado
	if _minimapa.custom_minimum_size != medida:
		_minimapa.custom_minimum_size = medida
	if is_instance_valid(_minimapa_sala):
		_minimapa_sala.visible = mostrar and modo == &"sala"
		if _minimapa_sala.custom_minimum_size != medida:
			_minimapa_sala.custom_minimum_size = medida
	var huella: String = "%d|%s|%s|%s|%s" % [int(Juego.partida.get("nodo", 0)), str(Juego.partida.get("visitados", [])),
		Exploracion.revelado(), str(Juego.partida.get("mapa_marcas", {}).get("nodos", {}).get(str(int(Juego.partida.get("nodo", 0))), {})), _minimapa.ampliado]
	if huella != _minimapa_huella:
		_minimapa_huella = huella
		_minimapa.refrescar(flujo)


## Medida del minimapa según el ajuste de tamaño y el modo (ampliado = DatosArte.HUD_MINIMAPA_AMPLIADO).
static func medida_minimapa(modo: StringName = &"sector") -> Vector2:
	var tamano: String = String(Ajustes.valores.get("minimapa_tamano", "normal"))
	var base: Vector2 = DatosMapa.MINIMAPA_MEDIDAS.get(tamano, DatosArte.HUD_MINIMAPA)
	if modo == &"ampliado":
		return DatosArte.HUD_MINIMAPA_AMPLIADO
	if modo == &"sala":
		return Vector2(base.x, roundf(base.x * 0.62))
	return base


func tiene_minimapa() -> bool:
	return (is_instance_valid(_minimapa) and _minimapa.visible) or (is_instance_valid(_minimapa_sala) and _minimapa_sala.visible)


## Acción minimapa (R3) con el minimapa a la vista: sector → sector ampliado → sala actual → sector.
func alternar_minimapa_ampliado() -> bool:
	if not tiene_minimapa():
		return false
	minimapa_modo = (minimapa_modo + 1) % DatosMapa.MINIMAPA_MODOS.size()
	Sonido.sfx(&"menu_mover")
	_actualizar_minimapa()
	return true


## V2-4: marco del retrato de la HUD (borde del color "marco" de la skin) con el retrato de NULL dentro.
static func marco_skin(skin_id: StringName, clase: StringName = &"") -> PanelContainer:
	var marco: PanelContainer = PanelContainer.new()
	marco.name = &"MarcoRetrato"
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(Paleta.FONDO, 0.85)
	estilo.border_color = DatosSkins.datos(skin_id)["marco"]
	estilo.set_border_width_all(2)
	estilo.set_content_margin_all(1)
	marco.add_theme_stylebox_override("panel", estilo)
	marco.set_meta(&"skin", skin_id)
	var retrato: TextureRect = TextureRect.new()
	var propio: Texture2D = Arte.retrato(StringName("null_" + String(clase))) if clase != &"" else null
	retrato.texture = propio if propio != null else Arte.retrato(&"null")
	retrato.custom_minimum_size = Vector2.ONE * DatosSkins.RETRATO_HUD
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retrato.material = Figura.material_skin(skin_id, DatosSkins.visor_elegido(Guardado.historia))
	marco.add_child(retrato)
	return marco


## V2-4: rehace el retrato con la skin y el visor actuales (al cambiarlos en el Armario).
func refrescar_retrato() -> void:
	if not is_instance_valid(marco_retrato) or marco_retrato.get_parent() == null:
		return
	var padre: Node = marco_retrato.get_parent()
	var indice: int = marco_retrato.get_index()
	var nuevo: PanelContainer = marco_skin(sala.jugador.skin if is_instance_valid(sala.jugador) else DatosSkins.POR_DEFECTO, sala.clase)
	marco_retrato.queue_free()
	padre.add_child(nuevo)
	padre.move_child(nuevo, indice)
	marco_retrato = nuevo


func _etiqueta(padre: Node, puntos: int, color: Color, alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.horizontal_alignment = alineacion
	etiqueta.add_theme_font_size_override("font_size", puntos)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_color_override("font_outline_color", Paleta.FONDO)
	etiqueta.add_theme_constant_override("outline_size", 5)
	padre.add_child(etiqueta)
	return etiqueta


func _mostrar_sinergia(id: StringName) -> void:
	var caja_aviso: PanelContainer = PanelContainer.new()
	caja_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja_aviso.add_theme_stylebox_override(&"panel", estilo_panel())
	var y_base: float = 250.0
	if is_instance_valid(_estado) and _estado.is_visible_in_tree():
		y_base = maxf(y_base, _estado.get_global_rect().end.y + float(DatosArte.HUD_MARGEN))
	var y_aviso: float = y_base + float(_avisos_sinergia) * 44.0
	var alto_vista: float = get_viewport().get_visible_rect().size.y if is_inside_tree() else 720.0
	y_aviso = minf(y_aviso, maxf(float(DatosArte.HUD_MARGEN), alto_vista - 64.0))
	caja_aviso.position = Vector2(DatosArte.HUD_MARGEN, y_aviso)
	var fila: HBoxContainer = _fila(caja_aviso)
	fila.add_theme_constant_override("separation", 8)
	var icono_sin: TextureRect = _icono(fila, Arte.icono(id, 32, "sinergias"), 28)
	if icono_sin != null:
		icono_sin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var aviso: Label = _etiqueta(fila, 22, Paleta.XP)
	aviso.text = tr("SINERGIA_AVISO") % tr(String(id).to_upper())
	add_child(caja_aviso)
	_avisos_sinergia += 1
	Sonido.sfx(&"sinergia")
	if Efectos.activados() and caja_aviso.is_inside_tree():
		caja_aviso.position.x = -260.0
		caja_aviso.modulate.a = 0.0
		var entrada: Tween = caja_aviso.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		entrada.tween_property(caja_aviso, ^"position:x", float(DatosArte.HUD_MARGEN), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		entrada.tween_property(caja_aviso, ^"modulate:a", 1.0, 0.16)
		# El destello va en la fila: en la caja pisaba el fundido de entrada (alfa 1 de golpe y dos tweens a la vez).
		AnimacionUI.destello_control(fila, Color(1.4, 1.7, 1.2, 1.0), 0.3)
	var animacion: Tween = caja_aviso.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animacion.tween_interval(2.2)
	animacion.tween_property(caja_aviso, ^"modulate:a", 0.0, 0.4)
	animacion.tween_callback(func() -> void:
		_avisos_sinergia = maxi(0, _avisos_sinergia - 1)
		if is_instance_valid(caja_aviso):
			caja_aviso.queue_free())

func _mostrar_artefacto(id: StringName) -> void:
	_premio.text = tr("ARTEFACTO_RECIBIDO") % tr(String(id).to_upper())

func _al_despejar(actual: Node) -> void:
	if actual != sala:
		return
	if sala.tipo not in [&"hub", &"tienda", &"entrada"]:
		_cartel(tr("SALA_DESPEJADA"))
	_ocultar_ayuda()

## Cartel grande y breve en el centro (GUION §5), centrado en cualquier resolución. Fase 6: si ya hay carteles se
## apila debajo (nunca se solapan) y entra con un pequeño salto.
func _cartel(texto: String, medalla: Texture2D = null) -> void:
	while carteles.size() >= DatosArte.CARTEL_MAX_SIMULTANEOS:
		var antiguo: Label = carteles.pop_front()
		if is_instance_valid(antiguo):
			antiguo.queue_free()
	var cartel: Label = _etiqueta(self, 34 if carteles.is_empty() else 24, Paleta.XP, HORIZONTAL_ALIGNMENT_CENTER)
	cartel.text = texto
	cartel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cartel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	cartel.offset_left = -400.0
	cartel.offset_right = 400.0
	var hueco: int = 0
	while _hueco_ocupado(hueco):
		hueco += 1
	cartel.set_meta(&"hueco", hueco)
	cartel.offset_top = DatosArte.CARTEL_ARRIBA + hueco * DatosArte.CARTEL_ALTO
	cartel.offset_bottom = cartel.offset_top + DatosArte.CARTEL_ALTO
	carteles.append(cartel)
	cartel.pivot_offset = Vector2(400.0, DatosArte.CARTEL_ALTO * 0.5)
	cartel.scale = Vector2.ONE * 0.8
	# La medalla y su sonido salen siempre; medalla_destello solo anima si hay efectos (7AF).
	if medalla != null:
		var icono_med: TextureRect = TextureRect.new()
		icono_med.texture = medalla
		icono_med.custom_minimum_size = Vector2(36, 36)
		icono_med.size = Vector2(36, 36)
		icono_med.position = Vector2(180.0, (DatosArte.CARTEL_ALTO - 36.0) * 0.5)
		icono_med.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono_med.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono_med.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icono_med.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cartel.add_child(icono_med)
		AnimacionUI.medalla_destello(icono_med, true)
	var animacion: Tween = cartel.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animacion.tween_property(cartel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animacion.tween_interval(1.4 + hueco * 0.3)
	animacion.tween_property(cartel, "modulate:a", 0.0, 0.4)
	animacion.tween_callback(func() -> void:
		carteles.erase(cartel)
		cartel.queue_free())


func _hueco_ocupado(hueco: int) -> bool:
	for cartel: Label in carteles:
		if is_instance_valid(cartel) and int(cartel.get_meta(&"hueco", -1)) == hueco:
			return true
	return false


func _fila(padre: Node) -> HBoxContainer:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 2)
	padre.add_child(fila)
	return fila


## Icono de la HUD (pixel art escalado sin filtro). Null si no hay textura.
func _icono(padre: Node, textura: Texture2D, lado: int, consejo: String = "") -> TextureRect:
	if textura == null:
		return null
	var icono: TextureRect = TextureRect.new()
	icono.texture = textura
	icono.custom_minimum_size = Vector2(lado, lado)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icono.tooltip_text = consejo
	padre.add_child(icono)
	return icono


## Letra de una tecla vacía (E, Tab, Esc...) centrada sobre su icono.
func _letra(icono: TextureRect, clave: String) -> void:
	if clave.is_empty():
		return
	var letra: Label = Label.new()
	letra.text = tr(clave)
	letra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letra.add_theme_font_size_override("font_size", 9)
	letra.add_theme_color_override("font_color", Paleta.FONDO)
	icono.add_child(letra)


## Llaves (llenas/vacías), estados del jugador e iconos de los exploits; se rehacen solo cuando cambian.
func _actualizar_iconos(jugador: Jugador) -> void:
	var llaves: int = int(Juego.partida.get("llaves", 0)) if sala.tipo != &"hub" else -2
	if llaves != _llaves_vistas:
		var previa_llaves: int = _llaves_vistas
		_llaves_vistas = llaves
		_vaciar(_fila_llaves)
		# V2.5: un guardado anterior puede traer más llaves que el tope nuevo; se ven todas.
		for indice: int in range(maxi(DatosSecretos.LLAVES_MAX, llaves) if llaves >= 0 else 0):
			var icono_llave: TextureRect = _icono(_fila_llaves, Arte.fotograma(&"llave_hud", 0, &"llena" if indice < llaves else &"vacia"), 24, tr("HUD_LLAVES") % [llaves, DatosSecretos.LLAVES_MAX])
			if icono_llave != null and previa_llaves >= 0 and llaves > previa_llaves and indice == llaves - 1:
				_volar_llave(icono_llave)
	# V2.2: icono + nombre + segundos que quedan de cada estado (nunca solo color).
	var estados: PackedStringArray = []
	for estado: StringName in jugador.salud.estados.activos():
		estados.append(String(estado))
	var clave: String = ",".join(estados)
	if clave != _estados_vistos:
		_estados_vistos = clave
		_vaciar(_fila_estados)
		_textos_estados.clear()
		for estado: String in estados:
			var nombre: String = tr("ESTADO_" + estado.to_upper())
			_icono(_fila_estados, Arte.icono(DatosEstados.ICONOS.get(StringName(estado), StringName(estado)), 32, "estados"), 24, nombre)
			_textos_estados[StringName(estado)] = _etiqueta(_fila_estados, 12, DatosEstados.COLORES.get(StringName(estado), Paleta.TINTA))
	for estado: StringName in _textos_estados:
		_textos_estados[estado].text = tr("HUD_ESTADO") % [tr("ESTADO_" + String(estado).to_upper()), ceili(jugador.salud.estados.restante(estado))]
	var exploits: Dictionary = Juego.partida.get("exploits", {})
	var suma: int = 0
	for id: Variant in exploits:
		suma += int(exploits[id]) * 7 + String(id).length()
	if suma != _exploits_vistos:
		_exploits_vistos = suma
		_vaciar(_fila_exploits)
		for id: Variant in exploits:
			_icono(_fila_exploits, Arte.icono_exploit(StringName(id), 16), 24, tr(String(id).to_upper()))


func _vaciar(fila: Node) -> void:
	for hijo: Node in fila.get_children():
		fila.remove_child(hijo)
		hijo.queue_free()


func _volar_llave(destino: TextureRect) -> void:
	if not Efectos.activados() or not is_instance_valid(_raiz) or not _raiz.is_inside_tree():
		return
	var tex: Texture2D = Arte.fotograma(&"llave_hud", 0, &"llena")
	if tex == null:
		return
	var voladora: TextureRect = TextureRect.new()
	voladora.texture = tex
	voladora.custom_minimum_size = Vector2(28, 28)
	voladora.size = Vector2(28, 28)
	voladora.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	voladora.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	voladora.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	voladora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(voladora)
	var origen: Vector2 = _raiz.size * 0.5
	if is_instance_valid(sala) and is_instance_valid(sala.jugador) and get_viewport() != null:
		origen = get_viewport().get_canvas_transform() * sala.jugador.global_position
	var inicio: Vector2 = origen - Vector2(14, 14)
	voladora.global_position = inicio
	destino.modulate.a = 0.0
	var anim: Tween = voladora.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	anim.tween_method(func(progreso: float) -> void:
		if is_instance_valid(voladora) and is_instance_valid(destino):
			var arco: Vector2 = Vector2(0.0, -sin(progreso * PI) * 28.0)
			voladora.global_position = inicio.lerp(destino.global_position, progreso) + arco
			voladora.scale = Vector2.ONE * lerpf(1.15, 0.85, progreso), 0.0, 1.0, 0.36).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	anim.tween_callback(func() -> void:
		if is_instance_valid(voladora):
			voladora.queue_free()
		if is_instance_valid(destino):
			destino.modulate.a = 1.0
			Efectos.pulso_ui(destino, 1.35, 0.18)
			Sonido.sfx(&"recoger_llave", null, 1.12))


## Iconos de teclas o del mando según el último dispositivo usado.
func _actualizar_controles() -> void:
	var familia: StringName = Controles.familia_actual()
	var clave_actual: String = "%s:%d" % [String(familia), Ajustes.valores.get("teclas", {}).hash()]
	var mando: int = 1 if ControlHumano.mando_activo else 0
	if clave_actual == _clave_dispositivo_visto and mando == _mando_teclas and mando == _mando_visto:
		return
	_clave_dispositivo_visto = clave_actual
	_mando_teclas = mando
	for accion: StringName in _teclas_accion:
		_poner_tecla(accion)
	if is_instance_valid(_presentacion_saltar):
		_presentacion_saltar.text = tr("JEFE_SALTAR_DIN") % Controles.texto_de(&"interactuar")
	if not is_instance_valid(_fila_controles):
		return
	_mando_visto = mando
	_vaciar(_fila_controles)
	for accion: StringName in DatosArte.CONTROLES:
		var datos: Dictionary = Controles.icono_de(accion, familia)
		var icono: TextureRect = _icono(_fila_controles, datos["textura"], DatosArte.ICONO_TECLA)
		if icono == null:
			continue
		_letra(icono, String(datos["letra"]))
		var nombre: Label = _etiqueta(_fila_controles, 13, Paleta.TINTA)
		nombre.text = tr(DatosArte.CONTROLES[accion]["texto"]) + "   "
