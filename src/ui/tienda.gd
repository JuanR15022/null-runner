class_name PanelTienda
extends RefCounted

## Tienda (y comerciante PROXY, V2-3): rejilla por categorías (cura, exploits, armas, objetos y taller) dentro de un
## panel con desplazamiento; cada artículo con icono, precio (en rojo si no alcanza) y descripción; las armas con su
## comparación frente a la equipada. Se navega con teclado y mando (los botones toman el foco en orden).

const COLUMNAS: int = 2
const ANCHO_CELDA: float = 440.0
const ALTO_LISTA: float = 470.0


static func tienda(pantalla: PantallaPrincipal) -> void:
	pantalla.get_tree().paused = true
	var actual: Tienda = pantalla.flujo.tienda_actual()
	var titulo: String = pantalla.tr("COMERCIANTE_SALDO" if actual.comerciante else "TIENDA_SALDO") % Juego.partida["bits"]
	pantalla._abrir(titulo)
	# Esc / Círculo / B cierran la tienda y el panel de PROXY, como el resto de paneles.
	pantalla._atras_panel = pantalla._salir_tienda
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(ANCHO_CELDA * COLUMNAS + 40.0, ALTO_LISTA)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	DesplazadorStick.instalar(scroll)
	pantalla._caja.add_child(scroll)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", DatosArte.PANEL_SEPARACION)
	scroll.add_child(lista)
	var ranuras: Array[StringName] = []
	ranuras.assign(actual.articulos.keys())
	ranuras.append_array(actual.ventas())
	var indice: int = 0
	for grupo: StringName in DatosTienda.CATEGORIAS:
		var del_grupo: Array[StringName] = []
		for id: StringName in ranuras:
			if actual.grupo(id) == grupo:
				del_grupo.append(id)
		if del_grupo.is_empty():
			continue
		var cabecera: Label = Label.new()
		cabecera.text = pantalla.tr("TIENDA_" + String(grupo).to_upper())
		cabecera.add_theme_color_override("font_color", Paleta.XP)
		lista.add_child(cabecera)
		var rejilla: GridContainer = GridContainer.new()
		rejilla.columns = COLUMNAS
		rejilla.add_theme_constant_override("h_separation", DatosArte.PANEL_SEPARACION)
		rejilla.add_theme_constant_override("v_separation", DatosArte.PANEL_SEPARACION)
		lista.add_child(rejilla)
		for id: StringName in del_grupo:
			_articulo(pantalla, actual, id, rejilla, indice)
			indice += 1
	pantalla._boton(pantalla.tr("SEGUIR"), pantalla._salir_tienda)


## V2.5: al volver de la pausa abierta encima de la tienda, el foco regresa al artículo que lo tenía (si sigue a la venta).
## Tras una compra (`aunque_agotado`) se queda en el mismo artículo aunque ya no se pueda comprar: antes saltaba al primero
## de la lista y una pulsación de más compraba otra cosa.
static func restaurar_foco(pantalla: PantallaPrincipal, id: StringName, aunque_agotado: bool = false) -> void:
	if id == &"" or not is_instance_valid(pantalla._panel):
		return
	for nodo: Node in pantalla._panel.find_children("*", "Button", true, false):
		var boton: Button = nodo as Button
		if (aunque_agotado or not boton.disabled) and boton.get_meta(&"ranura", &"") == id:
			boton.set_meta(&"silencio_foco", true)
			boton.grab_focus()
			boton.remove_meta(&"silencio_foco")
			return


## Nombre y descripción visibles de un artículo.
static func textos(pantalla: PantallaPrincipal, actual: Tienda, id: StringName) -> Array[String]:
	var producto: StringName = actual.articulos.get(id, &"")
	var nombre: String = pantalla.tr(String(producto).to_upper())
	var descripcion: String = ""
	match actual.categoria(id):
		&"artefacto":
			descripcion = Descripciones.texto("DESC_" + String(producto).to_upper())
		&"exploit":
			var nivel: int = mini(DatosExploits.MAXIMO, pantalla.flujo.sala.jugador.gestor.nivel(producto) + 1)
			nombre = pantalla.tr("OFERTA") % [nombre, nivel]
			descripcion = pantalla._descripcion_exploit(producto, nivel)
		&"arma":
			var arma: Dictionary = actual.armas.get(id, {})
			nombre = DatosRarezasArma.nombre(arma)
			# V2.2: el detalle y la comparación van en la tarjeta del arma (TarjetaArma) bajo el botón; el botón solo
			# lleva nombre y precio (pulido: la línea «Frente a la tuya» repetía lo que ya dice la tarjeta).
		&"llave":
			nombre = pantalla.tr("TIENDA_LLAVE")
			descripcion = pantalla.tr("TIENDA_LLAVE_DESC") % [int(Juego.partida.get("llaves", 0)), DatosSecretos.LLAVES_MAX]
		&"consumible":
			nombre = pantalla.tr("CONS_" + String(producto).to_upper())
			descripcion = Descripciones.texto("DESC_CONS_" + String(producto).to_upper())
		&"reforjar":
			nombre = pantalla.tr("TIENDA_REFORJAR")
			descripcion = pantalla.tr("TIENDA_REFORJAR_DESC")
		&"mejorar":
			nombre = pantalla.tr("TIENDA_MEJORAR")
			var siguiente: StringName = actual.siguiente_rareza()
			descripcion = pantalla.tr("TIENDA_MEJORAR_DESC") % pantalla.tr("RAREZA_" + String(siguiente).to_upper()) if siguiente != &"" else pantalla.tr("TIENDA_MEJORAR_TOPE")
		&"resurtir":
			nombre = pantalla.tr("TIENDA_RESURTIR")
			descripcion = pantalla.tr("TIENDA_RESURTIR_DESC")
		&"vender":
			var artefacto: String = String(id).trim_prefix("vender_")
			nombre = pantalla.tr("TIENDA_VENDER") % pantalla.tr(artefacto.to_upper())
			descripcion = Descripciones.texto("DESC_" + artefacto.to_upper())
	return [nombre, descripcion]


static func _articulo(pantalla: PantallaPrincipal, actual: Tienda, id: StringName, rejilla: GridContainer, indice: int) -> void:
	var partes: Array[String] = textos(pantalla, actual, id)
	var precio: int = actual.precio(id)
	var etiqueta: String = pantalla.tr("PRECIO") % [partes[0], precio] if precio >= 0 else pantalla.tr("TIENDA_PAGA") % [partes[0], -precio]
	if not partes[1].is_empty():
		etiqueta += "\n" + partes[1]
	var disponible: bool = pantalla.flujo.disponible(id)
	# V2.2: un arma lleva debajo su tarjeta (la misma del suelo y de la Armería) con la comparación frente a la de la mano.
	var destino: Container = rejilla
	if actual.categoria(id) == &"arma":
		destino = VBoxContainer.new()
		rejilla.add_child(destino)
	var boton: Button = pantalla._boton(etiqueta, pantalla._comprar.bind(id), disponible, destino)
	if actual.categoria(id) == &"arma":
		var jugador_clase: StringName = pantalla.flujo.sala.jugador.clase if is_instance_valid(pantalla.flujo.sala) and is_instance_valid(pantalla.flujo.sala.jugador) else &""
		var tarjeta: TarjetaArma = TarjetaArma.crear(actual.armas.get(id, {}), DatosRarezasArma.equipada(Juego.partida), jugador_clase, &"", true)
		tarjeta.custom_minimum_size.x = ANCHO_CELDA
		destino.add_child(tarjeta)
	boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boton.custom_minimum_size.x = ANCHO_CELDA
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.set_meta(&"ranura", id)
	var sin_bits: bool = precio > int(Juego.partida["bits"])
	if sin_bits:
		# Precio en rojo cuando no alcanza.
		boton.add_theme_color_override("font_disabled_color", Color(Paleta.ENEMIGO, 0.9))
		boton.add_theme_color_override("font_color", Paleta.ENEMIGO)
	elif actual.categoria(id) == &"arma":
		boton.add_theme_color_override("font_color", DatosRarezasArma.color(StringName(actual.armas.get(id, {}).get("rareza", "comun"))))
	if not disponible:
		boton.gui_input.connect(func(evento: InputEvent) -> void:
			if evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				Sonido.sfx(&"compra_denegada")
				Efectos.temblar_ui(boton, 0.04, 0.16)
				AnimacionUI.destello_control(boton, Color(1.6, 0.65, 0.65, 1.0), 0.2))
	if Efectos.activados() and boton.is_inside_tree():
		# Un solo tween por botón (7AF): la entrada sustituye al del foco y acaba en el estado de foco si lo tiene.
		var con_foco: bool = boton.has_focus()
		boton.modulate = Color(1.0, 1.0, 1.0, 0.0)
		boton.scale = Vector2(0.95, 0.95)
		boton.pivot_offset = boton.size * 0.5
		var animacion: Tween = AnimacionUI._tween_unico(boton).set_parallel(true)
		animacion.tween_property(boton, ^"modulate", AnimacionUI.BRILLO_FOCO if con_foco else Color.WHITE, 0.18).set_delay(indice * 0.04)
		animacion.tween_property(boton, ^"scale", Vector2.ONE * (AnimacionUI.ESCALA_FOCO if con_foco else 1.0), 0.18).set_delay(indice * 0.04).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var icono: Texture2D = icono_de(actual, id)
	if icono != null:
		boton.icon = icono
		boton.expand_icon = false


static func icono_de(actual: Tienda, id: StringName) -> Texture2D:
	var producto: StringName = actual.articulos.get(id, &"")
	match actual.categoria(id):
		&"curar": return Arte.icono(&"reparacion", 32, "recompensas")
		&"artefacto": return Arte.icono(producto, 32, "artefactos")
		&"exploit": return Arte.icono_exploit(producto, 32)
		&"arma": return Arte.icono(StringName(actual.armas.get(id, {}).get("base", "")), 32, "armas")
		&"llave": return Arte.fotograma(&"llave_hud", 0, &"llena")
		&"consumible": return Consumibles.icono(producto, 32)
		&"reforjar": return Arte.icono_exploit(&"multihilo", 32)
		&"mejorar": return Arte.icono_exploit(&"suerte", 32)
		&"resurtir": return Arte.icono_exploit(&"reloj", 32)
		&"vender": return Arte.icono(StringName(String(id).trim_prefix("vender_")), 32, "artefactos")
	return null
