class_name PanelMeta
extends RefCounted

static func arbol_meta(pantalla: PantallaPrincipal, foco_id: StringName = &"", comprado_id: StringName = &"") -> void:
	pantalla._abrir(pantalla.tr("META_SALDO") % int(Juego.meta["datos"]))
	pantalla._atras_panel = pantalla._salir_meta
	var ramas: HBoxContainer = HBoxContainer.new()
	ramas.add_theme_constant_override("separation", 12)
	pantalla._caja.add_child(ramas)
	var columnas: Array[Control] = []
	var botones_rama: Dictionary[StringName, Array] = {}
	var rama_comprada: StringName = &""
	var indice_comprado: int = -1
	for rama: StringName in DatosMeta.RAMAS:
		var columna: VBoxContainer = VBoxContainer.new()
		columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ramas.add_child(columna)
		columnas.append(columna)
		var titulo: Label = Label.new()
		titulo.text = pantalla.tr("META_RAMA_" + String(rama).to_upper())
		columna.add_child(titulo)
		var lista_botones: Array[Button] = []
		for id: StringName in DatosMeta.RAMAS[rama]:
			var nivel: int = DatosMeta.nivel(id)
			var coste: int = DatosMeta.coste(id)
			var maximo: int = DatosMeta.COSTES[id].size()
			var rotulo: String = pantalla.tr("META_NODO") % [pantalla.tr(String(id).to_upper()), nivel, maximo]
			var estado: String = pantalla.tr("META_COSTE") % coste
			if coste == 0:
				estado = pantalla.tr("META_MAXIMO")
			elif not DatosMeta.desbloqueado(id):
				estado = pantalla.tr("META_BLOQUEADO") % coste
			var boton: Button = pantalla._boton(rotulo + "\n" + estado, pantalla._comprar_meta.bind(id), DatosMeta.comprable(id), columna)
			boton.icon = Arte.icono(id, 32, "meta")
			boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if id == comprado_id:
				rama_comprada = rama
				indice_comprado = lista_botones.size()
			lista_botones.append(boton)
			if id == foco_id and not boton.disabled:
				boton.set_meta(&"silencio_foco", true)
				boton.grab_focus()
				boton.remove_meta(&"silencio_foco")
		botones_rama[rama] = lista_botones
	if comprado_id == &"":
		AnimacionUI.cascada(columnas, 0.06, 0.2)
	elif rama_comprada != &"" and Efectos.activados():
		Sonido.sfx(&"sinergia", null, 1.15)
		var cadena: Array = botones_rama[rama_comprada]
		var origen: Button = cadena[indice_comprado] as Button
		Efectos.pulso_ui(origen, 1.12, 0.22)
		AnimacionUI.destello_control(origen, Color(1.85, 1.65, 0.9, 1.0), 0.36)
		for paso: int in range(indice_comprado + 1, cadena.size()):
			var vecino: Button = cadena[paso] as Button
			var retardo: float = float(paso - indice_comprado) * 0.07
			var luz: Tween = vecino.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
			luz.tween_interval(retardo)
			luz.tween_callback(func() -> void:
				if is_instance_valid(vecino):
					AnimacionUI.destello_control(vecino, Color(1.35, 1.55, 1.8, 1.0) if not vecino.disabled else Color(1.2, 1.25, 1.35, 1.0), 0.26)
					if paso == indice_comprado + 1 and not vecino.disabled:
						Efectos.pulso_ui(vecino, 1.06, 0.16))
	pantalla._boton(pantalla.tr("VOLVER"), pantalla._salir_meta)
