class_name PanelFin
extends RefCounted

## Resumen de fin de partida y de victoria (fase 6): tiempo, salas, enemigos, daño hecho y recibido, exploits (con sus
## iconos) y datos ganados. Las filas entran una tras otra. Todo sale del resumen de `Partida._finalizar` (las claves
## que falten valen 0).

static func resumen(pantalla: PantallaPrincipal, datos: Dictionary) -> GridContainer:
	var rejilla: GridContainer = GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 24)
	rejilla.add_theme_constant_override("v_separation", 4)
	rejilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pantalla._caja.add_child(rejilla)
	var orden: int = 0
	for fila: Array in filas(datos):
		var nombre: Label = Label.new()
		nombre.text = pantalla.tr(String(fila[0]))
		nombre.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
		rejilla.add_child(nombre)
		var valor: Label = Label.new()
		valor.text = String(fila[1])
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		valor.add_theme_color_override("font_color", fila[2])
		rejilla.add_child(valor)
		for etiqueta: Label in [nombre, valor]:
			etiqueta.modulate.a = 0.0
			etiqueta.create_tween().tween_property(etiqueta, "modulate:a", 1.0, 0.25).set_delay(0.08 * orden)
		orden += 1
	var exploits: Dictionary = datos.get("exploits", {})
	if not exploits.is_empty():
		var iconos: HFlowContainer = HFlowContainer.new()
		iconos.custom_minimum_size.x = 420
		iconos.alignment = FlowContainer.ALIGNMENT_CENTER
		pantalla._caja.add_child(iconos)
		var lista_iconos: Array[Control] = []
		for id: Variant in exploits:
			var textura: Texture2D = Arte.icono_exploit(StringName(id), 16)
			if textura == null:
				continue
			var icono: TextureRect = TextureRect.new()
			icono.texture = textura
			icono.custom_minimum_size = Vector2(32, 32)
			icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icono.tooltip_text = pantalla.tr(String(id).to_upper())
			iconos.add_child(icono)
			lista_iconos.append(icono)
		AnimacionUI.cascada(lista_iconos, 0.04, 0.16)
	_personaje(pantalla, datos)
	return rejilla


## V2-4: NULL con la skin de su clase (vista animada) y aviso de las clases que se acaban de ganar.
static func _personaje(pantalla: PantallaPrincipal, datos: Dictionary) -> void:
	var clase: StringName = StringName(str(datos.get("clase", Juego.partida.get("clase", ""))))
	if DatosClases.CLASES.has(clase):
		var vista: PanelesHub.VistaClase = PanelesHub.VistaClase.new()
		vista.name = &"VistaFin"
		vista.custom_minimum_size = DatosSkins.VISTA_FIN
		vista.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vista.clase = clase
		pantalla._caja.add_child(vista)
		# V2.2: la frase del personaje al vencer o al caer.
		var frase: Label = Label.new()
		frase.name = &"FrasePersonaje"
		frase.text = pantalla.tr(DatosPersonajes.frase(clase, "VICTORIA" if bool(datos.get("victoria", false)) else "MUERTE"))
		frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		frase.add_theme_color_override("font_color", DatosPersonajes.COLOR.get(clase, Paleta.TINTA))
		pantalla._caja.add_child(frase)
	# Las clases ganadas se calculan (y se guardan) en Partida._finalizar; aquí solo se avisan.
	var nuevas: Array = (datos.get("clases_nuevas", []) as Array).duplicate()
	nuevas.append_array(DatosPersonajes.actualizar(Guardado.historia, Juego.meta))
	for nueva: Variant in nuevas:
		var aviso: Label = Label.new()
		aviso.text = pantalla.tr("PERSONAJE_DESBLOQUEADO") % pantalla.tr(DatosClases.CLASES[StringName(nueva)]["nombre"])
		aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		aviso.add_theme_color_override("font_color", Paleta.XP)
		pantalla._caja.add_child(aviso)


## Filas [clave de texto, valor ya formateado, color].
static func filas(datos: Dictionary) -> Array[Array]:
	var segundos: int = roundi(float(datos.get("tiempo", 0.0)))
	var recibido: float = 0.0
	for dano: Variant in datos.get("danos", []):
		recibido += float(dano)
	var ganados: int = int(datos.get("datos", 0)) + int(datos.get("bonus_contratos", 0))
	var lista: Array[Array] = [
		["FIN_TIEMPO", "%d:%02d" % [floori(segundos / 60.0), segundos % 60], Paleta.TINTA],
		["FIN_SALAS", str(int(datos.get("sala_alcanzada", 0))), Paleta.TINTA],
		["FIN_ENEMIGOS", str(int(datos.get("eliminados", 0))), Paleta.ENEMIGO],
		["FIN_DANO_HECHO", str(roundi(float(datos.get("dano_hecho", 0.0)))), Paleta.JUGADOR],
		["FIN_DANO_RECIBIDO", str(roundi(recibido)), Paleta.ENEMIGO],
		["FIN_EXPLOITS", str(datos.get("exploits", {}).size()), Paleta.XP],
		["FIN_DATOS", "+%d" % ganados, Paleta.DATOS],
	]
	return lista
