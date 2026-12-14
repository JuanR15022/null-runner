class_name PanelPausa
extends RefCounted

## Pausa (fase 6): Reanudar, Opciones, Build (exploits, sinergias, artefactos y estadísticas), mapa del sector,
## Abandonar partida (con confirmación) y Salir al menú. En el Sótano no hay mapa ni abandonar; sí el portal.

static func mostrar_pausa(pantalla: PantallaPrincipal) -> void:
	pantalla._abrir(pantalla.tr("HUD_PAUSA"))
	# B con el mando (ui_cancel) cierra la pausa igual que Start (B-026).
	pantalla._atras_panel = pantalla._reanudar
	Sonido.sfx(&"pausa")
	pantalla._boton(pantalla.tr("SEGUIR"), pantalla._reanudar)
	pantalla._boton(pantalla.tr("OPCIONES"), pantalla._opciones.bind(pantalla._mostrar_pausa))
	pantalla._boton(pantalla.tr("PAUSA_BUILD"), pantalla._inventario)
	if not pantalla.flujo.hub:
		# V2.2: código secreto en vivo (enciende o apaga el modo prueba en esta partida).
		pantalla._boton(pantalla.tr("PAUSA_CODIGO"), codigo_vivo.bind(pantalla))
		if pantalla.flujo.modo.tiene_mapa():
			pantalla._boton(pantalla.tr("MAPA_SECTOR"), pantalla._mapa_sector)
		pantalla._boton(pantalla.tr("PAUSA_ABANDONAR"), confirmar_abandono.bind(pantalla))
	else:
		pantalla._boton(pantalla.tr("HUB_CLASE"), pantalla._selector)
	pantalla._boton(pantalla.tr("PAUSA_SALIR_MENU"), pantalla._menu)


## V2.2: apartado «Código» de la pausa (campo de texto + teclado en pantalla, como en Opciones). El código bueno enciende el
## modo prueba EN ESTA partida (todo al instante) o, si ya está encendido, lo apaga y todo vuelve a como estaba; también
## con el interruptor «Modo prueba». El estado se aplica antes de la cinemática (saltarla deja el estado final).
static var _mensaje_codigo: String = ""
## A dónde vuelve Atrás (la pausa; desde Opciones dentro de una partida, la raíz de Opciones).
static var _volver_codigo: Callable = Callable()


static func codigo_vivo(pantalla: PantallaPrincipal, volver: Callable = Callable()) -> void:
	_volver_codigo = volver
	pantalla._abrir(pantalla.tr("PAUSA_CODIGO"))
	pantalla._atras_panel = func() -> void:
		_mensaje_codigo = ""
		if _volver_codigo.is_valid():
			_volver_codigo.call()
		else:
			pantalla._mostrar_pausa()
	var estado: Label = Label.new()
	estado.text = pantalla.tr(clave_estado_codigo())
	estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	estado.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	estado.add_theme_color_override("font_color", DatosCodigos.HUD_COLOR if ModoPrueba.marcada() else Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	pantalla._caja.add_child(estado)
	if ModoPrueba.encendido() and ModoPrueba.tiene_foto():
		var interruptor: CheckButton = CheckButton.new()
		interruptor.text = pantalla.tr("CODIGO_VIVO_INTERRUPTOR")
		interruptor.button_pressed = true
		interruptor.focus_mode = Control.FOCUS_ALL
		interruptor.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pantalla._caja.add_child(interruptor)
		interruptor.toggled.connect(func(_activo: bool) -> void:
			_resultado_codigo(ModoPrueba.alternar_en_vivo(pantalla.flujo), pantalla, null, null), CONNECT_ONE_SHOT)
	var campo: LineEdit = LineEdit.new()
	campo.placeholder_text = pantalla.tr("CODIGO_MARCADOR")
	campo.max_length = DatosCodigos.LARGO_MAX
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	campo.focus_mode = Control.FOCUS_ALL
	campo.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	pantalla._caja.add_child(campo)
	campo.grab_focus()
	var teclado: TecladoPantalla = TecladoPantalla.new()
	pantalla._caja.add_child(teclado)
	var aviso: Label = Label.new()
	aviso.text = _mensaje_codigo
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	aviso.add_theme_color_override("font_color", DatosCodigos.HUD_COLOR)
	pantalla._caja.add_child(aviso)
	teclado.cambiado.connect(func(nuevo: String) -> void:
		campo.text = nuevo
		campo.caret_column = nuevo.length())
	campo.text_changed.connect(teclado.poner_texto)
	var enviar: Callable = func(texto: String) -> void:
		_resultado_codigo(ModoPrueba.intentar_en_vivo(texto, pantalla.flujo), pantalla, campo, aviso)
	campo.text_submitted.connect(enviar)
	teclado.enviado.connect(enviar)
	pantalla._boton(pantalla.tr("CODIGO_ENVIAR"), func() -> void: enviar.call(campo.text))
	pantalla._boton(pantalla.tr("VOLVER"), pantalla._atras_panel)
	# Con mando el foco empieza en el teclado en pantalla (la cruceta lo recorre); con teclado, en el campo.
	if ControlHumano.mando_activo:
		teclado.foco_inicial()


## Texto del estado del modo prueba en esta partida.
static func clave_estado_codigo() -> String:
	if ModoPrueba.encendido():
		return "CODIGO_VIVO_ESTADO_ACTIVO" if ModoPrueba.tiene_foto() else "CODIGO_VIVO_ESTADO_INICIO"
	return "CODIGO_VIVO_ESTADO_MARCADA" if ModoPrueba.marcada() else "CODIGO_VIVO_ESTADO_NORMAL"


static func _resultado_codigo(resultado: StringName, pantalla: PantallaPrincipal, campo: LineEdit, aviso: Label) -> void:
	match resultado:
		&"activado", &"desactivado":
			_mensaje_codigo = ""
			Sonido.sfx(&"menu_aceptar")
			cinematica_codigo(pantalla, resultado == &"desactivado")
			return
		&"sin_foto":
			_mensaje_codigo = pantalla.tr("CODIGO_VIVO_SIN_FOTO")
			Sonido.sfx(&"compra_denegada")
		&"no_disponible", &"ya_activo", &"ya_apagado":
			_mensaje_codigo = pantalla.tr("CODIGO_VIVO_NO_DISPONIBLE")
			Sonido.sfx(&"compra_denegada")
		_:
			_mensaje_codigo = pantalla.tr("CODIGO_INCORRECTO")
			Sonido.sfx(&"compra_denegada")
			Efectos.glitch(0.8, 0.18)
			if is_instance_valid(campo):
				Efectos.temblar_ui(campo)
				campo.clear()
				campo.text_changed.emit("")
	if is_instance_valid(aviso):
		aviso.text = _mensaje_codigo
	else:
		codigo_vivo(pantalla, _volver_codigo)


## El modo prueba acaba de encenderse o apagarse: se cierra la pausa, la HUD se rehace (rótulo) y la cinemática se ve en el
## sitio, sobre NULL, con el juego aún en pausa; al acabar (o saltarla) vuelve el juego.
static func cinematica_codigo(pantalla: PantallaPrincipal, reversa: bool) -> CineRoot:
	pantalla._limpiar_panel()
	pantalla._poner_velo_pausa(false)
	Efectos.fijar_desenfoque(0.0, 0.1)
	rehacer_hud(pantalla)
	var jugador: Jugador = null
	if is_instance_valid(pantalla.flujo) and is_instance_valid(pantalla.flujo.sala):
		jugador = pantalla.flujo.sala.jugador
	# La HUD se oculta durante la animación (vuelve al acabar o al saltarla).
	var capas: Array[CanvasLayer] = []
	if is_instance_valid(pantalla._hud):
		capas.append(pantalla._hud)
	var cine: CineRoot = CineRoot.reproducir(pantalla, jugador, reversa, capas)
	cine.terminada.connect(func(_saltada: bool) -> void:
		if is_instance_valid(pantalla) and is_instance_valid(pantalla.flujo) and not pantalla.flujo.acabada:
			pantalla._reanudar(), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	return cine


## Rehace la HUD de la sala (rótulo «MODO PRUEBA» / «PARTIDA DE PRUEBA» y el centro desplazado), también la del Arcade.
static func rehacer_hud(pantalla: PantallaPrincipal) -> void:
	if not is_instance_valid(pantalla._hud) or not is_instance_valid(pantalla.flujo) or not is_instance_valid(pantalla.flujo.sala):
		return
	var sala_actual: Sala = pantalla._hud.sala
	pantalla._hud.free()
	pantalla._hud = Hud.new()
	pantalla._hud.sala = sala_actual
	pantalla._hud.flujo = pantalla.flujo
	pantalla.add_child(pantalla._hud)
	if pantalla.flujo.modo.arcade():
		HudArcade.crear(pantalla._hud)


## Abandonar pide confirmación (el foco empieza en "No"): la partida acaba como una derrota y sale su resumen.
static func confirmar_abandono(pantalla: PantallaPrincipal) -> void:
	pantalla._abrir(pantalla.tr("PAUSA_ABANDONAR"))
	pantalla._atras_panel = pantalla._mostrar_pausa
	var texto: Label = Label.new()
	texto.text = pantalla.tr("ABANDONAR_CONFIRMAR")
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.x = 420
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pantalla._caja.add_child(texto)
	pantalla._boton(pantalla.tr("CANCELAR"), pantalla._mostrar_pausa)
	pantalla._boton(pantalla.tr("ABANDONAR_SI"), abandonar.bind(pantalla))


static func abandonar(pantalla: PantallaPrincipal) -> void:
	pantalla._pausa_manual = false
	Sonido.atenuar(&"pausa", false)
	if is_instance_valid(pantalla.flujo) and not pantalla.flujo.acabada:
		pantalla.flujo._finalizar(false)

## Mapa de nodos del sector (GDD §14.1). Desde la pausa vuelve a ella; con la acción mapa (Tab / Select), al juego.
static func mapa_sector(pantalla: PantallaPrincipal, desde_pausa: bool = true) -> void:
	pantalla._abrir(pantalla.tr("MAPA_SECTOR") + "  ·  " + pantalla.tr("ZONA_%d" % int(Juego.partida["zona"])))
	var volver: Callable = pantalla._mostrar_pausa if desde_pausa else pantalla._reanudar
	pantalla._atras_panel = volver
	if Contratos.niebla():
		var aviso: Label = Label.new()
		aviso.text = pantalla.tr("MAPA_CONTRATO_NIEBLA")
		aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pantalla._caja.add_child(aviso)
		pantalla._boton(pantalla.tr("VOLVER"), volver)
		return
	pantalla.estilo_panel(&"panel_mapa")
	# V2.2: cabecera (sector, sala x/8, llaves y efectos), mapa con foco por nodos + panel de detalle (o la leyenda),
	# ayuda con los glifos del dispositivo y botones solo de ratón (el foco se queda en el mapa).
	var vista: VistaMapa = VistaMapa.crear(pantalla.flujo, true)
	var progreso: Vector2i = vista.progreso()
	var cabecera: Label = Label.new()
	cabecera.text = pantalla.tr("MAPA_CABECERA") % [int(Juego.partida["zona"]), mini(pantalla.flujo.sectores, DatosZonas.ESCALA.size()),
		progreso.x, progreso.y] + "   ·   " + pantalla.tr("MAPA_ESTADO") % [int(Juego.partida.get("llaves", 0)), DatosSecretos.LLAVES_MAX, Hud.texto_efectos()]
	cabecera.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cabecera.add_theme_color_override("font_color", Paleta.TINTA)
	pantalla._caja.add_child(cabecera)
	var cuerpo: HBoxContainer = HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 12)
	pantalla._caja.add_child(cuerpo)
	cuerpo.add_child(vista)
	var lateral: VBoxContainer = VBoxContainer.new()
	lateral.custom_minimum_size.x = DatosMapa.VISTA_DETALLE_ANCHO
	cuerpo.add_child(lateral)
	var detalle: VBoxContainer = _detalle_mapa(pantalla, lateral)
	var leyenda: Control = _leyenda_mapa(pantalla, lateral)
	leyenda.visible = false
	var rellenar: Callable = func(id: int) -> void: _rellenar_detalle(vista, detalle, id)
	rellenar.call(vista.foco)
	vista.foco_cambiado.connect(rellenar)
	var alternar: Callable = func() -> void:
		leyenda.visible = not leyenda.visible
		detalle.visible = not leyenda.visible
		Sonido.sfx(&"menu_aceptar")
	vista.leyenda_pedida.connect(alternar)
	if not Exploracion.revelado():
		var niebla: Label = Label.new()
		niebla.text = pantalla.tr("MAPA_NIEBLA")
		niebla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		niebla.add_theme_font_size_override("font_size", 13)
		niebla.modulate = Paleta.BORDE.lightened(0.35)
		pantalla._caja.add_child(niebla)
	pantalla._caja.add_child(VistaMapa.AyudaMapa.new())
	var botones: HBoxContainer = HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 12)
	pantalla._caja.add_child(botones)
	vista.grab_focus()
	for boton: Button in [pantalla._boton(pantalla.tr("MAPA_LEYENDA"), alternar, true, botones), pantalla._boton(pantalla.tr("VOLVER"), volver, true, botones)]:
		boton.focus_mode = Control.FOCUS_NONE
	vista.grab_focus()


## Panel de detalle del nodo enfocado: forma e icono, nombre, estado y líneas (premio, regla, secretos...).
static func _detalle_mapa(pantalla: PantallaPrincipal, padre: Container) -> VBoxContainer:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.name = &"Detalle"
	caja.add_theme_constant_override("separation", 6)
	padre.add_child(caja)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	caja.add_child(fila)
	var icono: VistaMapa.IconoLeyenda = VistaMapa.IconoLeyenda.new()
	icono.name = &"Icono"
	icono.custom_minimum_size = Vector2(44, 44)
	fila.add_child(icono)
	var nombre: Label = Label.new()
	nombre.name = &"Nombre"
	nombre.add_theme_font_size_override("font_size", 18)
	nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fila.add_child(nombre)
	var estado: Label = Label.new()
	estado.name = &"Estado"
	estado.add_theme_font_size_override("font_size", 14)
	estado.add_theme_color_override("font_color", Paleta.JUGADOR)
	caja.add_child(estado)
	var lineas: Label = Label.new()
	lineas.name = &"Lineas"
	lineas.add_theme_font_size_override("font_size", 13)
	lineas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lineas.custom_minimum_size.x = DatosMapa.VISTA_DETALLE_ANCHO
	caja.add_child(lineas)
	nombre.text = pantalla.tr("MAPA_DESCONOCIDO")
	return caja


static func _rellenar_detalle(vista: VistaMapa, caja: VBoxContainer, id: int) -> void:
	if not is_instance_valid(vista) or not is_instance_valid(caja):
		return
	var datos: Dictionary = vista.detalle(id)
	var icono: VistaMapa.IconoLeyenda = caja.find_child("Icono", true, false) as VistaMapa.IconoLeyenda
	if icono != null:
		icono.clave = datos["tipo"]
		icono.queue_redraw()
	var nombre: Label = caja.find_child("Nombre", true, false) as Label
	nombre.text = String(datos["nombre"])
	nombre.add_theme_color_override("font_color", DatosMapa.COLORES.get(datos["tipo"], DatosMapa.NIEBLA_COLOR.lightened(0.5)))
	(caja.find_child("Estado", true, false) as Label).text = String(datos["estado"])
	(caja.find_child("Lineas", true, false) as Label).text = "\n".join(datos["lineas"] as PackedStringArray)


## Leyenda plegable (X / E o el botón): todas las formas de nodo, las marcas y los tres estilos de camino.
static func _leyenda_mapa(pantalla: PantallaPrincipal, padre: Container) -> Control:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.name = &"Leyenda"
	padre.add_child(caja)
	var titulo: Label = Label.new()
	titulo.text = pantalla.tr("MAPA_LEYENDA")
	titulo.add_theme_color_override("font_color", Paleta.JUGADOR)
	caja.add_child(titulo)
	var rejilla: GridContainer = GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 10)
	rejilla.add_theme_constant_override("v_separation", 2)
	caja.add_child(rejilla)
	var claves: Array[StringName] = DatosMapa.LEYENDA_TIPOS.duplicate()
	claves.append_array(DatosMapa.LEYENDA_MARCAS)
	for clave: StringName in claves:
		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 4)
		rejilla.add_child(fila)
		var icono: VistaMapa.IconoLeyenda = VistaMapa.IconoLeyenda.new()
		icono.clave = clave
		icono.custom_minimum_size = Vector2(30, 20) if String(clave).begins_with("l_") else Vector2(20, 20)
		fila.add_child(icono)
		var texto: Label = Label.new()
		texto.text = pantalla.tr(DatosMapa.ICONOS[clave]) if DatosMapa.ICONOS.has(clave) else pantalla.tr("MAPA_LEY_" + String(clave).to_upper())
		texto.add_theme_font_size_override("font_size", 12)
		fila.add_child(texto)
	return caja

## Build de la partida: estadísticas del jugador, exploits, sinergias y artefactos (con iconos).
static func inventario(pantalla: PantallaPrincipal) -> void:
	pantalla._abrir(pantalla.tr("PAUSA_BUILD"))
	pantalla._atras_panel = pantalla._mostrar_pausa
	pantalla._boton(pantalla.tr("VOLVER"), pantalla._mostrar_pausa)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	DesplazadorStick.instalar(scroll)
	pantalla._caja.add_child(scroll)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lista)
	var jugador: Jugador = pantalla.flujo.sala.jugador
	encabezado(pantalla, lista, &"BUILD_ESTADISTICAS", false)
	var estadisticas: Label = Label.new()
	estadisticas.text = texto_estadisticas(pantalla, jugador)
	Tema.foco_visible(estadisticas)
	estadisticas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lista.add_child(estadisticas)
	# V2-3: el arma equipada con su rareza, sus módulos y su legendario (con su descripción).
	var arma: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	encabezado(pantalla, lista, &"BUILD_ARMA", false)
	fila_inventario(pantalla, lista, DatosRarezasArma.nombre(arma), Armeria.ficha(arma).strip_edges(), Arte.icono(StringName(arma["base"]), 32, "armas"))
	if Consumibles.actual() != &"":
		var consumible: StringName = Consumibles.actual()
		fila_inventario(pantalla, lista, pantalla.tr("HUD_CONSUMIBLE") % [pantalla.tr("CONS_" + String(consumible).to_upper()), int(Juego.partida.get("consumible_cargas", 0))],
			Descripciones.texto("DESC_CONS_" + String(consumible).to_upper(), jugador.clase), Consumibles.icono(consumible, 32))
	var exploits: Dictionary = Juego.partida["exploits"]
	encabezado(pantalla, lista, &"INVENTARIO_EXPLOITS", exploits.is_empty())
	for id: StringName in exploits:
		fila_inventario(pantalla, lista, pantalla.tr("OFERTA") % [pantalla.tr(String(id).to_upper()), int(exploits[id])], pantalla._descripcion_exploit(id, int(exploits[id])), Arte.icono_exploit(id, 32))
	var sinergias: Array[StringName] = jugador.gestor.sinergias.activas
	encabezado(pantalla, lista, &"INVENTARIO_SINERGIAS", sinergias.is_empty())
	for id: StringName in sinergias:
		fila_inventario(pantalla, lista, pantalla.tr(String(id).to_upper()), Descripciones.texto("DESC_" + String(id).to_upper(), jugador.clase), Arte.icono(id, 32, "sinergias"))
	var artefactos: Array = Juego.partida["artefactos"]
	encabezado(pantalla, lista, &"INVENTARIO_ARTEFACTOS", artefactos.is_empty())
	for id: StringName in artefactos:
		fila_inventario(pantalla, lista, pantalla.tr(String(id).to_upper()), Descripciones.texto("DESC_" + String(id).to_upper()), Arte.icono(id, 32, "artefactos"))


## Vida, daño, velocidad, crítico y recargas actuales del jugador.
static func texto_estadisticas(pantalla: PantallaPrincipal, jugador: Jugador) -> String:
	var partes: PackedStringArray = []
	partes.append(pantalla.tr("BUILD_VIDA") % [ceili(jugador.salud.vida), roundi(jugador.salud.maxima())])
	# B-033: valores reales (base del arma de datos_combate() × multiplicador); el crítico, en porcentaje.
	var datos: Dictionary = jugador.datos_combate()
	for fila: Array in [["BUILD_DANO", &"dano", float(datos["dano"])], ["BUILD_VELOCIDAD", &"velocidad", float(datos["velocidad"])],
			["BUILD_CRITICO", &"critico", 100.0], ["BUILD_CADENCIA", &"cadencia", float(datos["cadencia"])]]:
		partes.append(pantalla.tr(String(fila[0])) % (jugador.estadisticas.obtener(fila[1]) * float(fila[2])))
	partes.append(pantalla.tr("BUILD_NIVEL") % int(Juego.partida["nivel"]))
	return "\n".join(partes)

static func encabezado(pantalla: PantallaPrincipal, lista: VBoxContainer, clave: StringName, vacio: bool) -> void:
	var titulo: Label = Label.new()
	titulo.text = pantalla.tr(clave)
	titulo.add_theme_color_override("font_color", Paleta.XP)
	lista.add_child(titulo)
	if vacio:
		var etiqueta: Label = Label.new()
		etiqueta.text = pantalla.tr("INVENTARIO_VACIO")
		lista.add_child(etiqueta)

static func fila_inventario(pantalla: PantallaPrincipal, lista: VBoxContainer, nombre: String, descripcion: String, icono: Texture2D = null) -> void:
	var etiqueta: Label = Label.new()
	etiqueta.text = pantalla.tr("INVENTARIO_FILA") % [nombre, descripcion]
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.foco_visible(etiqueta)
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if icono == null:
		lista.add_child(etiqueta)
		return
	var fila: HBoxContainer = HBoxContainer.new()
	lista.add_child(fila)
	var imagen: TextureRect = TextureRect.new()
	imagen.texture = icono
	imagen.custom_minimum_size = Vector2(48, 48)
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fila.add_child(imagen)
	fila.add_child(etiqueta)
