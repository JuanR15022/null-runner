class_name PanelesHub
extends RefCounted

## Paneles del hub (GDD §14.4–14.7): selector del portal (clase → arma → habilidad), Archivo, tablón de contratos,
## buzón de encargos, altar de variantes, armario de colores y Sala de espejos. Usan la caja de PantallaPrincipal.


# --- Portal: clase → arma → habilidad ---

## `destino`: &"portal" empieza la partida; &"espejos" prueba la combinación en el hub; &"arcade", el Arcade.
## V2.2: la pantalla de selección de personaje vive en src/ui/selector_personaje.gd (rareza, vista previa, ficha).
static func selector_clase(pantalla: PantallaPrincipal, destino: StringName = &"portal", enfocar: StringName = &"") -> void:
	SelectorPersonaje.abrir(pantalla, destino, enfocar)


## V2-4 / V2.2: texto de la condición de una clase bloqueada (cómo se gana, lo que llevas y su precio).
static func condicion_personaje(pantalla: Node, id: StringName) -> String:
	return SelectorPersonaje.condicion(pantalla, id)


## V2-4 / V2.2: compra una clase bloqueada desde el portal (si alcanzan los datos) y vuelve a abrir el selector.
static func comprar_personaje(pantalla: PantallaPrincipal, id: StringName, destino: StringName) -> void:
	SelectorPersonaje.comprar(pantalla, id, destino)


## Estadísticas de base de una clase (vida, velocidad, daño, cadencia, armadura, dash y habilidad).
static func ficha_clase(pantalla: Node, id: StringName) -> String:
	var fila: Dictionary = DatosClases.CLASES[id]
	return pantalla.tr("FICHA_CLASE") % [roundi(float(fila["vida"])), roundi(float(fila["velocidad"])), roundi(float(fila["dano"])),
		Descripciones.numero(snappedf(float(fila["cadencia"]), 0.1)), roundi(float(fila["armadura"]) * 100.0), int(fila["dash_cargas"]), pantalla.tr(String(fila["habilidad"])), float(fila["enfriamiento"])]


## Vista previa animada de la clase: NULL corre en el sitio y ataca de vez en cuando (fotogramas del manifiesto).
class VistaClase extends Control:
	var clase: StringName = &"":
		set(valor):
			clase = valor
			_tiempo = 0.0
			_actualizar_material()
			queue_redraw()
	## V2-4: skin que se enseña (vacía = la equipada de la clase) y clase bloqueada (se ve en sombra).
	var skin: StringName = &"":
		set(valor):
			skin = valor
			_actualizar_material()
			queue_redraw()
	var bloqueada: bool = false:
		set(valor):
			bloqueada = valor
			# V2.2: bloqueado = silueta clara con contorno de su rareza y «?» (SelectorPersonaje.silueta), solo en reposo.
			_actualizar_material()
			queue_redraw()
	## V2.2: ciclo del selector (reposo → ataque → habilidad) en vez de reposo → correr → ataque.
	var ciclo_completo: bool = false
	## V2.2: escenario del selector (peana, foco y rejilla del color de la rareza) y sprite grande.
	var escenario: bool = false
	var _tiempo: float = 0.0

	## Skin que se ve: la forzada (Armario) o la equipada de la clase.
	func skin_visible() -> StringName:
		return skin if skin != &"" else DatosSkins.skin_de(Guardado.historia, clase, Juego.meta)

	func _actualizar_material() -> void:
		material = Figura.material_skin(skin_visible(), DatosSkins.visor_elegido(Guardado.historia)) if clase != &"" and not bloqueada else null

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		_tiempo += delta
		queue_redraw()

	## V2.2: peana, foco de luz y rejilla del color de la rareza detrás del personaje.
	func _dibujar_escenario() -> void:
		var color: Color = DatosPersonajes.color_rareza(clase) if clase != &"" else Paleta.JUGADOR
		draw_rect(Rect2(Vector2.ZERO, size), Color(color.darkened(0.82), 0.9))
		var suelo: float = size.y * 0.8
		for i: int in range(9):
			var x: float = size.x * (0.5 + (i - 4) * 0.12)
			draw_line(Vector2(size.x * 0.5 + (x - size.x * 0.5) * 0.35, suelo - size.y * 0.18), Vector2(x, size.y), Color(color, 0.18), 1.0)
		for j: int in range(4):
			var y: float = suelo - size.y * 0.18 + pow(float(j) / 3.0, 1.6) * (size.y - suelo + size.y * 0.18)
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(color, 0.14), 1.0)
		var foco: PackedVector2Array = [Vector2(size.x * 0.44, 0), Vector2(size.x * 0.56, 0), Vector2(size.x * 0.72, suelo), Vector2(size.x * 0.28, suelo)]
		draw_colored_polygon(foco, Color(color.lightened(0.4), 0.07))
		var peana: PackedVector2Array = []
		for k: int in range(24):
			var a: float = TAU * k / 24.0
			peana.append(Vector2(size.x * 0.5 + cos(a) * size.y * 0.32, suelo + sin(a) * size.y * 0.06))
		draw_colored_polygon(peana, Color(color, 0.22))
		draw_polyline(peana + PackedVector2Array([peana[0]]), Color(color, 0.7), 2.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(color, 0.6), false, 2.0)

	func animacion_actual() -> StringName:
		if bloqueada:
			return &"quieto"
		if ciclo_completo:
			var t: float = fmod(_tiempo, DatosArte.SELECTOR_CICLO)
			return &"habilidad" if t > DatosArte.SELECTOR_CICLO - 0.8 else (&"atacar" if t > DatosArte.SELECTOR_CICLO - 1.6 else &"quieto")
		return &"atacar" if fmod(_tiempo, 3.0) > 2.4 else (&"correr" if fmod(_tiempo, 3.0) > 1.0 else &"quieto")

	func _draw() -> void:
		var centro: Vector2 = Vector2(size.x * 0.5, size.y * 0.55)
		if escenario:
			centro = Vector2(size.x * 0.5, size.y * 0.5)
			_dibujar_escenario()
		else:
			draw_circle(centro + Vector2(0, 30), 34.0, Color(Paleta.JUGADOR, 0.08))
		var id: StringName = Arte.id_jugador(clase)
		var conjunto: SpriteFrames = Arte.frames(id)
		var animacion: StringName = animacion_actual()
		if conjunto == null or not conjunto.has_animation(animacion):
			draw_circle(centro, 14.0, Paleta.JUGADOR, false, 2.0)
			return
		var cuadros: int = conjunto.get_frame_count(animacion)
		var velocidad: float = maxf(1.0, conjunto.get_animation_speed(animacion))
		var cuerpo: Texture2D = conjunto.get_frame_texture(animacion, int(_tiempo * velocidad) % maxi(1, cuadros))
		if cuerpo != null:
			var escala: float = 4.0 if cuerpo.get_size().x <= 24.0 else 5.0
			if escenario:
				escala = maxf(1.0, floorf(size.y * DatosArte.SELECTOR_ALTO_SPRITE / cuerpo.get_size().y))
			if bloqueada:
				cuerpo = SelectorPersonaje.silueta(cuerpo, DatosPersonajes.color_rareza(clase))
			draw_texture_rect(cuerpo, Rect2(centro - cuerpo.get_size() * escala * 0.5, cuerpo.get_size() * escala), false)
		if bloqueada:
			var fuente: Font = get_theme_default_font()
			var alto: int = roundi(size.y * 0.22)
			draw_string(fuente, centro + Vector2(-alto * 0.3, alto * 0.35), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, alto, DatosPersonajes.color_rareza(clase))
			return
		if animacion == &"habilidad" and Efectos.activados():
			# V2.2: destello de la habilidad con el color del personaje.
			var fase_hab: float = clampf((fmod(_tiempo, DatosArte.SELECTOR_CICLO) - (DatosArte.SELECTOR_CICLO - 0.8)) / 0.8, 0.0, 1.0)
			var color_hab: Color = DatosPersonajes.COLOR.get(clase, Paleta.JUGADOR)
			draw_arc(centro + Vector2(0, 20), 20.0 + fase_hab * 60.0, 0.0, TAU, 32, Color(color_hab, 1.0 - fase_hab), 3.0)
		if animacion == &"atacar" and Efectos.activados():
			var fase_atq: float = clampf((fmod(_tiempo, 3.0) - 2.4) / 0.6, 0.0, 1.0)
			if ciclo_completo:
				fase_atq = clampf((fmod(_tiempo, DatosArte.SELECTOR_CICLO) - (DatosArte.SELECTOR_CICLO - 1.6)) / 0.8, 0.0, 1.0)
			match clase:
				&"rompehielos":
					draw_arc(centro + Vector2(18, 0), 36.0, -0.95, 0.95 * (fase_atq * 2.0 - 1.0), 16, Color(Paleta.JUGADOR, 1.0 - fase_atq), 4.0)
				&"script_kiddie":
					for bala: int in range(3):
						var bx: float = fmod(fase_atq * 3.0 + float(bala) * 0.33, 1.0)
						draw_circle(centro + Vector2(22.0 + bx * 76.0, float(bala - 1) * 6.0), 3.5, Color(Paleta.JUGADOR, 1.0 - bx))
				&"rootkit":
					var desp: float = fase_atq * 30.0
					draw_line(centro + Vector2(18.0 + desp, -10.0), centro + Vector2(38.0 + desp, 10.0), Color(Paleta.XP, 1.0 - fase_atq), 2.5)
					draw_line(centro + Vector2(18.0 + desp, 10.0), centro + Vector2(38.0 + desp, -10.0), Color(Paleta.JUGADOR, 1.0 - fase_atq), 2.5)
				&"daemonista":
					# La orden vuela y los dos procesos la siguen.
					var bx: float = fase_atq * 90.0
					draw_circle(centro + Vector2(22.0 + bx, 0.0), 3.0, Color(DatosPersonajes.COLOR_MARCA, 1.0 - fase_atq))
					for proceso: int in range(2):
						var giro: float = _tiempo * 3.0 + proceso * PI
						draw_circle(centro + Vector2(cos(giro) * 26.0, sin(giro) * 12.0 - 10.0), 3.0, Paleta.JUGADOR)
				&"phreaker":
					for onda: int in range(3):
						var radio: float = 20.0 + fmod(fase_atq + onda * 0.33, 1.0) * 60.0
						draw_arc(centro + Vector2(10, 0), radio, -0.6, 0.6, 12, Color(Paleta.XP, 1.0 - radio / 80.0), 2.5)
				# V2.2: obús en arco, chispa, baliza que se planta y bala dorada.
				&"artillera":
					var color_art: Color = DatosPersonajes.COLOR[&"artillera"]
					var punto: Vector2 = centro + Vector2(20.0 + fase_atq * 80.0, -sin(fase_atq * PI) * 50.0)
					draw_circle(punto, 4.0, color_art)
					if fase_atq > 0.85:
						draw_circle(centro + Vector2(100, 0), 22.0 * (fase_atq - 0.85) / 0.15, Color(color_art, 0.6), false, 3.0)
				&"ping":
					var color_ping: Color = DatosPersonajes.COLOR[&"ping"]
					draw_line(centro + Vector2(-60.0 + fase_atq * 40.0, 30), centro + Vector2(-10, 30), Color(color_ping, 1.0 - fase_atq), 3.0)
					draw_arc(centro + Vector2(18, 0), 26.0, -0.7, 0.7, 10, Color(color_ping, 1.0 - fase_atq), 3.0)
				&"geometra":
					var color_geo: Color = DatosPersonajes.COLOR[&"geometra"]
					var nodo: Vector2 = centro + Vector2(30.0 + fase_atq * 60.0, 20)
					draw_rect(Rect2(nodo - Vector2(4, 4), Vector2(8, 8)), color_geo)
					draw_line(centro + Vector2(30, 20), nodo, Color(color_geo, 0.6), 2.0)
				&"overflow":
					var color_ovf: Color = DatosPersonajes.COLOR[&"overflow"]
					draw_circle(centro + Vector2(22.0 + fase_atq * 110.0, -4), 3.0, Color(Paleta.DATOS, 1.0 - fase_atq * 0.5))
					draw_circle(centro + Vector2(22.0 + fase_atq * 110.0, -4), 6.0, Color(color_ovf, 0.4 * (1.0 - fase_atq)), false, 1.5)


static func selector_arma(pantalla: PantallaPrincipal, clase: StringName, destino: StringName) -> void:
	_selector_variante(pantalla, clase, "armas", func(arma: StringName) -> void: selector_habilidad(pantalla, clase, arma, destino), selector_clase.bind(pantalla, destino))


static func selector_habilidad(pantalla: PantallaPrincipal, clase: StringName, arma: StringName, destino: StringName) -> void:
	_selector_variante(pantalla, clase, "habilidades", func(poder: StringName) -> void: pantalla._empezar_seleccion(clase, arma, poder, destino), selector_arma.bind(pantalla, clase, destino))


## Lista de variantes de una clase con vista previa y descripción (se actualiza al mover el foco).
static func _selector_variante(pantalla: PantallaPrincipal, clase: StringName, tipo: String, al_elegir: Callable, atras: Callable) -> void:
	pantalla._abrir(pantalla.tr("HUB_ELIGE_ARMA" if tipo == "armas" else "HUB_ELIGE_HABILIDAD") % pantalla.tr(DatosClases.CLASES[clase]["nombre"]))
	pantalla._atras_panel = atras
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	pantalla._caja.add_child(fila)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.custom_minimum_size.x = 260
	fila.add_child(lista)
	var lateral: VBoxContainer = VBoxContainer.new()
	lateral.custom_minimum_size.x = 380
	fila.add_child(lateral)
	var vista: VistaVariante = VistaVariante.new()
	vista.custom_minimum_size = Vector2(380, 120)
	lateral.add_child(vista)
	var texto: Label = Label.new()
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(380, 160)
	lateral.add_child(texto)
	var historia: Dictionary = Guardado.historia
	for id: StringName in DatosArmas.POR_CLASE[clase][tipo]:
		var libre: bool = DatosArmas.desbloqueada(historia, id)
		var rotulo: String = pantalla.tr(nombre_variante(id))
		if not libre:
			rotulo += "  ·  " + pantalla.tr("HUB_BLOQUEADA")
		var boton: Button = pantalla._boton(rotulo, al_elegir.bind(id), libre, lista)
		boton.icon = Arte.icono(id, 16, "armas") if tipo == "armas" else Arte.icono_habilidad(id, 16)
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.focus_entered.connect(func() -> void:
			vista.variante = id
			vista.queue_redraw()
			texto.text = descripcion_variante(pantalla, id))
		boton.mouse_entered.connect(boton.grab_focus)
	vista.variante = DatosArmas.POR_CLASE[clase][tipo][0]
	texto.text = descripcion_variante(pantalla, vista.variante)
	pantalla._boton(pantalla.tr("VOLVER"), atras, true, lista)


static func nombre_variante(id: StringName) -> String:
	return ("ARMA_" if DatosArmas.ARMAS.has(id) else "HAB_") + String(id).to_upper()


## Descripción de la ficha: texto, números y, en las armas, qué hacen multihilo, perforar y rebote.
static func descripcion_variante(pantalla: Node, id: StringName) -> String:
	if DatosArmas.ARMAS.has(id):
		var fila: Dictionary = DatosArmas.ARMAS[id]
		return pantalla.tr("FICHA_ARMA") % [Descripciones.texto("DESC_ARMA_" + String(id).to_upper()), fila["dano"], fila["cadencia"], pantalla.tr("EXPLOITS_ARMA_" + String(id).to_upper())]
	var poder: Dictionary = DatosArmas.HABILIDADES[id]
	return pantalla.tr("FICHA_HABILIDAD") % [Descripciones.texto("DESC_HAB_" + String(id).to_upper()), poder["enfriamiento"]]


## Vista previa dibujada y animada: NULL atacando con el arma o activando la habilidad elegida.
class VistaVariante extends Control:
	var variante: StringName = &""
	var _tiempo: float = 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		if not Efectos.activados():
			return
		_tiempo += delta
		queue_redraw()

	func _draw() -> void:
		var centro: Vector2 = Vector2(60, size.y * 0.5)
		var clase: StringName = DatosArmas.ARMAS.get(variante, DatosArmas.HABILIDADES.get(variante, {})).get("clase", &"")
		var anim_id: StringName = &"atacar" if fmod(_tiempo, 1.6) < 0.7 else &"quieto"
		var id_sprite: StringName = Arte.id_jugador(clase, variante if DatosArmas.ARMAS.has(variante) else &"")
		var conjunto: SpriteFrames = Arte.frames(id_sprite) if clase != &"" else null
		var cuerpo: Texture2D = null
		if conjunto != null:
			var anim_usar: StringName = anim_id if conjunto.has_animation(anim_id) else conjunto.get_animation_names()[0]
			var cuadros: int = maxi(1, conjunto.get_frame_count(anim_usar))
			var fps: float = maxf(1.0, conjunto.get_animation_speed(anim_usar))
			cuerpo = conjunto.get_frame_texture(anim_usar, int(_tiempo * fps) % cuadros)
		if cuerpo != null:
			draw_texture_rect(cuerpo, Rect2(centro - cuerpo.get_size() * 1.5, cuerpo.get_size() * 3.0), false)
		else:
			draw_circle(centro, 7.0, Paleta.JUGADOR, false, 2.0)
		var icono: Texture2D = Arte.icono(variante, 32, "armas") if DatosArmas.ARMAS.has(variante) else Arte.icono_habilidad(variante, 32)
		if icono != null:
			draw_texture_rect(icono, Rect2(Vector2(size.x - 80.0, size.y * 0.5 - 32.0), Vector2(64, 64)), false)
		var color: Color = Paleta.JUGADOR
		var ciclo: float = fmod(_tiempo, 1.2) / 1.2
		if DatosArmas.ARMAS.has(variante):
			var fila: Dictionary = DatosArmas.ARMAS[variante]
			match fila["modo"]:
				&"cuerpo":
					var semi: float = deg_to_rad(float(fila["arco"])) * 0.5
					var barrido: float = lerpf(-semi, semi, ciclo)
					draw_arc(centro, float(fila["alcance"]) * 1.6, -semi, barrido, 24, Color(color, 0.35 + 0.65 * (1.0 - ciclo)), 3.5, true)
					if variante == &"martillo":
						draw_circle(centro + Vector2(40, 0), 10.0 + ciclo * 34.0, Color(Paleta.DATOS, 0.7 * (1.0 - ciclo)), false, 2.0)
				&"proyectil":
					var cantidad: int = DatosArmas.ESCOPETA_PERDIGONES if variante == &"escopeta" else 1
					for indice: int in range(cantidad):
						var rumbo: Vector2 = Vector2.RIGHT.rotated((indice - (cantidad - 1) * 0.5) * 0.12)
						draw_circle(centro + rumbo * (24.0 + ciclo * 140.0 + indice * 4.0), 3.2, Color(color, 1.0 - ciclo * 0.7))
				&"rayo":
					var grosor: float = 2.5 + 2.5 * (0.5 + 0.5 * sin(_tiempo * 14.0))
					draw_line(centro + Vector2(12, 0), centro + Vector2(260.0, 0), Color(color, 0.9), grosor)
					draw_circle(centro + Vector2(260.0, 0), 4.0 + sin(_tiempo * 18.0) * 2.0, Color.WHITE)
				&"cuchilla":
					var ida: float = sin(ciclo * PI)
					draw_arc(centro + Vector2(90, 0), 90.0, -0.5, 0.5, 16, Color(color, 0.45), 1.0)
					var pos_c: Vector2 = centro + Vector2(20.0 + ida * 170.0, 0)
					draw_line(pos_c + Vector2(-6, -6), pos_c + Vector2(6, 6), color, 2.5)
					draw_line(pos_c + Vector2(-6, 6), pos_c + Vector2(6, -6), color, 2.5)
			return
		if DatosArmas.HABILIDADES.has(variante):
			var radio_hab: float = 14.0 + ciclo * 22.0
			draw_circle(centro + Vector2(120, 0), radio_hab, Color(color, 0.35 * (1.0 - ciclo)), false, 2.5)
			draw_circle(centro + Vector2(120, 0), 20.0, Color(color, 0.18))
			if icono == null:
				draw_string(ThemeDB.fallback_font, centro + Vector2(108, 8), String(variante).substr(0, 3).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Paleta.TINTA)


# --- Archivo: lore, logros, récords y galería ---

static func archivo(pantalla: PantallaPrincipal, seccion: String = "lore", sello_nuevo: StringName = &"") -> void:
	pantalla.get_tree().paused = true
	pantalla._abrir(pantalla.tr("HUB_ARCHIVO"))
	pantalla.estilo_panel(&"marco_pagina_archivo")
	pantalla._atras_panel = pantalla._reanudar_hub
	var secciones: Array[String] = ["lore", "logros", "records", "galeria", "armeria", "arcade"]
	pantalla._cambio_pestana = func(delta: int) -> void:
		var idx: int = (secciones.find(seccion) + delta + secciones.size()) % secciones.size()
		Sonido.sfx(&"pagina")
		archivo(pantalla, secciones[idx])
	var pestanas: HBoxContainer = HBoxContainer.new()
	pantalla._caja.add_child(pestanas)
	for id: String in secciones:
		var pestana: Button = pantalla._boton(pantalla.tr("ARCHIVO_" + id.to_upper()), func() -> void:
			Sonido.sfx(&"pagina")
			archivo(pantalla, id), id != seccion, pestanas)
		if id == seccion:
			Tema.pestana_activa(pestana)
	if ControlHumano.mando_activo:
		var ayuda_tabs: Label = Label.new()
		var fam: StringName = Controles.familia_actual()
		var izq_ev: InputEvent = _evento_accion(&"ui_tab_izq")
		var der_ev: InputEvent = _evento_accion(&"ui_tab_der")
		ayuda_tabs.text = pantalla.tr("MENU_PESTANAS_AYUDA") % [Controles.texto_evento(izq_ev, fam), Controles.texto_evento(der_ev, fam)]
		ayuda_tabs.add_theme_font_size_override("font_size", 12)
		ayuda_tabs.modulate = Paleta.BORDE.lerp(Paleta.TINTA, 0.5)
		pantalla._caja.add_child(ayuda_tabs)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	DesplazadorStick.instalar(scroll)
	pantalla._caja.add_child(scroll)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lista)
	if Efectos.activados() and lista.is_inside_tree():
		lista.modulate.a = 0.0
		var hoja: Tween = lista.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
		hoja.tween_property(lista, ^"modulate:a", 1.0, 0.18).set_ease(Tween.EASE_OUT)
	var historia: Dictionary = Guardado.historia
	# V2.2: la Armería empieza con la rejilla de armas (contador, fuentes, filtro y tarjeta).
	if seccion == "armeria":
		ArmeriaArchivo.construir(pantalla, lista, historia)
	for linea: Dictionary in lineas_archivo(seccion, historia):
		if linea.has("serie"):
			var serie: StringName = linea["serie"]
			pantalla._boton(pantalla.tr("ARCHIVO_CANJEAR") % pantalla.tr("SERIE_" + String(serie).to_upper()), _canjear.bind(pantalla, serie), true, lista)
			continue
		var etiqueta: Label = Label.new()
		etiqueta.text = pantalla.tr(linea["texto"]) if linea.get("args", []).is_empty() else pantalla.tr(linea["texto"]) % linea["args"]
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Tema.foco_visible(etiqueta)
		etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if linea.get("titulo", false):
			etiqueta.add_theme_color_override("font_color", Paleta.XP)
		var imagen: Texture2D = imagen_archivo(linea)
		if imagen == null:
			lista.add_child(etiqueta)
			continue
		var fila: HBoxContainer = HBoxContainer.new()
		lista.add_child(fila)
		var icono: TextureRect = TextureRect.new()
		icono.texture = imagen
		icono.custom_minimum_size = Vector2(48, 48) if not linea.has("sello") else Vector2(96, 32)
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icono.modulate = Color(0.45, 0.45, 0.45) if linea.get("apagado", false) else Color.WHITE
		fila.add_child(icono)
		fila.add_child(etiqueta)
		if linea.get("sello", false) and sello_nuevo != &"" and StringName(linea.get("serie_sello", &"")) == sello_nuevo:
			AnimacionUI.sello_golpe(icono, pantalla._panel)
		elif linea.get("medalla", false):
			AnimacionUI.medalla_destello(icono, not historia.get("logros", []).is_empty())
		elif seccion == "logros" and not linea.get("apagado", false) and not linea.get("titulo", false) and Efectos.destellos():
			AnimacionUI.destello_control(icono, Color(1.5, 1.45, 1.0, 1.0), 0.35)
	pantalla._boton(pantalla.tr("VOLVER"), pantalla._reanudar_hub)


## Contenido de cada sección del Archivo como datos (las pruebas lo leen sin pantalla).
## Cada línea: {"texto": clave, "args": [...], "titulo": bool} o {"serie": id} (botón para cobrar el premio).
static func lineas_archivo(seccion: String, historia: Dictionary) -> Array[Dictionary]:
	var lineas: Array[Dictionary] = []
	match seccion:
		"lore":
			for serie: StringName in DatosLore.SERIES:
				var tenidos: int = 0
				for id: StringName in DatosLore.SERIES[serie]:
					tenidos += int(String(id) in historia.get("fragmentos", []))
				lineas.append({"texto": "ARCHIVO_SERIE", "args": [TranslationServer.translate("SERIE_" + String(serie).to_upper()), tenidos, DatosLore.SERIES[serie].size(), TranslationServer.translate("PREMIO_SERIE_" + String(DatosLore.PREMIOS_SERIE[serie]).to_upper())], "titulo": true, "icono": ["lore", String(serie)]})
				for id: StringName in DatosLore.SERIES[serie]:
					lineas.append({"texto": DatosLore.clave(id) if String(id) in historia.get("fragmentos", []) else "ARCHIVO_FALTA"})
				if Logros.serie_canjeable(historia, serie):
					lineas.append({"serie": serie})
				elif String(serie) in historia.get("premios_serie", []):
					lineas.append({"texto": "ARCHIVO_CANJEADO", "sello": true, "serie_sello": serie})
			# V2.2: la página «???» (pista del final verdadero: vacía, con sus condiciones tras un final, firmada tras el C).
			lineas.append_array(DatosFinales.lineas_archivo(historia, Juego.meta))
		"logros":
			lineas.append({"texto": "ARCHIVO_LOGROS_TOTAL", "args": [historia.get("logros", []).size(), DatosLogros.LOGROS.size()], "titulo": true, "medalla": true})
			for id: StringName in DatosLogros.LOGROS:
				var hecho: bool = Logros.tiene(historia, id)
				lineas.append({"texto": "ARCHIVO_LOGRO_HECHO" if hecho else "ARCHIVO_LOGRO_PENDIENTE", "args": [TranslationServer.translate("LOGRO_" + String(id).to_upper()), TranslationServer.translate("DESC_LOGRO_" + String(id).to_upper())],
					"icono": ["logros", DatosArte.categoria_logro(DatosLogros.LOGROS[id]) if hecho else "marco_bloqueado"], "apagado": not hecho})
		"records":
			var records: Dictionary = historia.get("records", {})
			for id: String in Logros.RECORDS:
				if not records.has(id):
					lineas.append({"texto": "RECORD_" + id.to_upper() + "_NADA"})
				elif id == "mejor_tiempo":
					var segundos: int = roundi(float(records[id]))
					lineas.append({"texto": "RECORD_MEJOR_TIEMPO", "args": [segundos / 60, segundos % 60]})
				else:
					lineas.append({"texto": "RECORD_" + id.to_upper(), "args": [roundi(float(records[id]))]})
		"galeria":
			var vistos: Array = historia.get("vistos", [])
			var todos: Array[String] = []
			for id: StringName in DatosEnemigos.TIPOS:
				if id != &"jefe":
					todos.append(String(id))
			for id: StringName in DatosZonas.JEFES:
				todos.append(String(id))
			# Solo cuentan los vistos que tienen ficha (la sombra de espejo_roto no la tiene): nunca «15/14».
			var con_ficha: int = 0
			for id: String in todos:
				con_ficha += int(id in vistos)
			lineas.append({"texto": "ARCHIVO_GALERIA_TOTAL", "args": [con_ficha, todos.size()], "titulo": true})
			for id: String in todos:
				if id in vistos:
					lineas.append({"texto": "ARCHIVO_FICHA", "args": [TranslationServer.translate(id.to_upper()), TranslationServer.translate("GALERIA_" + id.to_upper())], "sprite": String(Arte.id_jefe(StringName(id), 1))})
				else:
					lineas.append({"texto": "ARCHIVO_FALTA"})
		"armeria":
			lineas.append_array(lineas_armeria(historia))
		# V2-5: las tablas de récords del Arcade (Infinito y Sprint).
		"arcade":
			lineas.append_array(RecordsArcade.lineas_archivo(Juego.meta))
	return lineas


## V2-3: Armería del Archivo: módulos y efectos legendarios descubiertos (historia.armeria_vista). V2.2: las armas van
## en la rejilla de ArmeriaArchivo (encima de estas líneas).
static func lineas_armeria(historia: Dictionary) -> Array[Dictionary]:
	var vista: Array = historia.get("armeria_vista", [])
	var grupos: Array[Array] = [["ARCHIVO_ARMERIA_MODULOS", DatosRarezasArma.MODULOS, "MOD_", "DESC_MOD_"],
		["ARCHIVO_ARMERIA_LEGENDARIOS", DatosRarezasArma.LEGENDARIOS.keys(), "LEG_", "DESC_LEG_"]]
	var total: int = 0
	var vistos: int = 0
	for grupo: Array in grupos:
		for id: Variant in grupo[1]:
			total += 1
			vistos += int(String(id) in vista)
	var lineas: Array[Dictionary] = [{"texto": "ARCHIVO_ARMERIA_TOTAL", "args": [vistos, total], "titulo": true}]
	for grupo: Array in grupos:
		lineas.append({"texto": grupo[0], "titulo": true})
		for id: Variant in grupo[1]:
			var clave: String = String(id).to_upper()
			if String(id) in vista:
				lineas.append({"texto": "ARCHIVO_ARMERIA_FILA", "args": [TranslationServer.translate(grupo[2] + clave), Descripciones.texto(grupo[3] + clave)]})
			else:
				lineas.append({"texto": "ARCHIVO_FALTA"})
	return lineas


static func _canjear(pantalla: PantallaPrincipal, serie: StringName) -> void:
	if DatosLore.PREMIOS_SERIE[serie] == &"artefacto_inicial":
		pantalla._abrir(pantalla.tr("ARCHIVO_ELIGE_ARTEFACTO"))
		pantalla._atras_panel = archivo.bind(pantalla, "lore")
		var lista: VBoxContainer = lista_desplazable(pantalla)
		for id: StringName in DatosArtefactos.CATALOGO:
			pantalla._boton(pantalla.tr(String(id).to_upper()) + " · " + Descripciones.texto("DESC_" + String(id).to_upper()), func() -> void:
				Sonido.sfx(&"exploit_elegir")
				Logros.canjear_serie(Guardado.historia, serie, id)
				pantalla._guardar_historia()
				archivo(pantalla, "lore", serie), true, lista)
		pantalla._boton(pantalla.tr("VOLVER"), archivo.bind(pantalla, "lore"))
		return
	Sonido.sfx(&"exploit_elegir")
	Logros.canjear_serie(Guardado.historia, serie)
	pantalla._guardar_historia()
	archivo(pantalla, "lore", serie)


# --- Tablón de contratos (Kernel Pánico) ---

static func contratos(pantalla: PantallaPrincipal, firmado_id: StringName = &"") -> void:
	pantalla.get_tree().paused = true
	var historia: Dictionary = Guardado.historia
	var activos: Array = historia.get_or_add("contratos_activos", [])
	pantalla._abrir(pantalla.tr("HUB_TABLON_TITULO") % [activos.size(), DatosContratos.MAXIMO])
	pantalla._atras_panel = pantalla._reanudar_hub
	var lista: VBoxContainer = lista_desplazable(pantalla)
	for id: StringName in DatosContratos.CONTRATOS:
		var marcado: bool = String(id) in activos
		var libre: bool = Contratos.desbloqueado(historia, id)
		var rotulo: String = pantalla.tr("CONTRATO_FILA") % ["[x]" if marcado else "[ ]", pantalla.tr("CONTRATO_" + String(id).to_upper()), roundi(float(DatosContratos.CONTRATOS[id]["bonus"]) * 100.0), Descripciones.texto("DESC_CONTRATO_" + String(id).to_upper())]
		if not libre:
			rotulo += "  ·  " + pantalla.tr("HUB_BLOQUEADA")
		var boton: Button = pantalla._boton(rotulo, func() -> void:
			Sonido.sfx(&"menu_atras" if marcado else &"decision", null, 1.1 if marcado else 1.25)
			Contratos.alternar(activos, id, historia)
			pantalla._guardar_historia()
			contratos(pantalla, id), libre and (marcado or (activos.size() < DatosContratos.MAXIMO and Contratos.compatible(activos, id))), lista)
		boton.icon = Arte.icono(id, 32, "contratos")
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if id == firmado_id and marcado and Efectos.activados():
			Efectos.pulso_ui(boton, 1.05, 0.16)
			AnimacionUI.destello_control(boton, Color(1.6, 0.9, 0.9, 1.0), 0.28)
	pantalla._boton(pantalla.tr("VOLVER"), pantalla._reanudar_hub)


static func texto_contratos(lista: Array) -> String:
	var nombres: PackedStringArray = []
	for id: Variant in lista:
		nombres.append(TranslationServer.translate("CONTRATO_" + String(id).to_upper()))
	return ", ".join(nombres) if not nombres.is_empty() else TranslationServer.translate("HUB_SIN_CONTRATOS")


# --- Buzón de El Cartero ---

static func encargos(pantalla: PantallaPrincipal) -> void:
	pantalla.get_tree().paused = true
	var historia: Dictionary = Guardado.historia
	pantalla._abrir(pantalla.tr("HUB_BUZON_TITULO"))
	pantalla._atras_panel = pantalla._reanudar_hub
	var encargo: Dictionary = historia.get("encargo", {})
	var estado: Label = Label.new()
	estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	estado.custom_minimum_size.x = 520
	pantalla._caja.add_child(estado)
	if not encargo.is_empty():
		var fila: Dictionary = DatosEncargos.ENCARGOS[StringName(encargo["id"])]
		estado.text = pantalla.tr("ENCARGO_EN_CURSO") % [pantalla.tr("ENCARGO_" + String(encargo["id"]).to_upper()) % int(fila["objetivo"]), int(encargo["progreso"]), int(fila["objetivo"]), int(encargo["partidas"]), DatosEncargos.PARTIDAS]
	else:
		estado.text = pantalla.tr("ENCARGO_ELIGE") % Logros.contador(historia, "encargos")
		for id: StringName in Logros.ofertas_encargo(historia):
			var fila: Dictionary = DatosEncargos.ENCARGOS[id]
			pantalla._boton(pantalla.tr("ENCARGO_OFERTA") % [pantalla.tr("ENCARGO_" + String(id).to_upper()) % int(fila["objetivo"]), int(fila["premio"])], func() -> void:
				Sonido.sfx(&"menu_aceptar")
				Logros.aceptar_encargo(historia, id)
				pantalla._guardar_historia()
				encargos(pantalla))
	pantalla._boton(pantalla.tr("VOLVER"), pantalla._reanudar_hub)


# --- Altar de Abuela COBOL: variantes ---

static func altar(pantalla: PantallaPrincipal) -> void:
	pantalla.get_tree().paused = true
	var historia: Dictionary = Guardado.historia
	pantalla._abrir(pantalla.tr("HUB_ALTAR_TITULO") % int(Juego.meta.get("datos", 0)))
	pantalla._atras_panel = pantalla._reanudar_hub
	var lista: VBoxContainer = lista_desplazable(pantalla)
	for id: StringName in DatosArmas.PRECIOS:
		var libre: bool = DatosArmas.desbloqueada(historia, id)
		var precio: int = DatosArmas.PRECIOS[id]
		var clase: StringName = (DatosArmas.ARMAS[id] if DatosArmas.ARMAS.has(id) else DatosArmas.HABILIDADES[id])["clase"]
		var rotulo: String = pantalla.tr("VARIANTE_FILA") % [pantalla.tr(DatosClases.CLASES[clase]["nombre"]), pantalla.tr(nombre_variante(id)), pantalla.tr("HUB_APRENDIDA") if libre else pantalla.tr("META_COSTE") % precio]
		pantalla._boton(rotulo, func() -> void:
			if comprar_variante(historia, id):
				Sonido.sfx(&"compra")
				if is_instance_valid(pantalla.flujo) and is_instance_valid(pantalla.flujo.sala) and is_instance_valid(pantalla.flujo.sala.jugador):
					Efectos.disparar(&"tienda_comprar", pantalla.flujo.sala, pantalla.flujo.sala.jugador.global_position, Vector2.UP, pantalla.flujo.sala.jugador.figura)
				pantalla._guardar_historia()
			altar(pantalla), not libre and int(Juego.meta.get("datos", 0)) >= precio, lista)
	pantalla._boton(pantalla.tr("VOLVER"), pantalla._reanudar_hub)


## Lista con barra de desplazamiento para paneles con muchas filas (contratos, altar, artefacto inicial): así caben
## en 1280×720 (B-026); el foco arrastra la vista.
static func lista_desplazable(pantalla: PantallaPrincipal) -> VBoxContainer:
	var desplazable: ScrollContainer = ScrollContainer.new()
	desplazable.custom_minimum_size = DatosArte.OPCIONES_LISTA
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.follow_focus = true
	DesplazadorStick.instalar(desplazable)
	pantalla._caja.add_child(desplazable)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", DatosArte.PANEL_SEPARACION)
	desplazable.add_child(lista)
	return lista


## Compra una variante con datos de la meta. Devuelve si se aprendió.
static func comprar_variante(historia: Dictionary, id: StringName) -> bool:
	if not DatosArmas.PRECIOS.has(id) or DatosArmas.desbloqueada(historia, id) or int(Juego.meta.get("datos", 0)) < DatosArmas.PRECIOS[id]:
		return false
	Juego.meta["datos"] = int(Juego.meta["datos"]) - DatosArmas.PRECIOS[id]
	return DatosArmas.desbloquear(historia, id)


# --- Armario: pestañas Visor / Estela / Estilo (V2-4) ---

## `pestana`: "visor", "estela" o "estilo" (skins de la clase `clase`; vacía = la de la partida del hub).
## V2.2: adónde vuelve el Armario (vacío = al hub). Lo fija el selector de personaje al abrir «Skins».
static var volver_armario: Callable = Callable()


static func armario(pantalla: PantallaPrincipal, pestana: String = "estilo", clase: StringName = &"") -> void:
	pantalla.get_tree().paused = true
	var historia: Dictionary = Guardado.historia
	if not DatosClases.CLASES.has(clase):
		clase = StringName(Juego.partida.get("clase", DatosClases.ORDEN[0]))
	if not DatosClases.CLASES.has(clase):
		clase = DatosClases.ORDEN[0]
	pantalla._abrir(pantalla.tr("HUB_ARMARIO_DATOS") % int(Juego.meta.get("datos", 0)))
	# V2.2: abierto desde el selector de personaje, Volver regresa al selector.
	var volver: Callable = volver_armario if volver_armario.is_valid() else pantalla._reanudar_hub
	pantalla._atras_panel = volver
	var pestanas: HBoxContainer = HBoxContainer.new()
	pestanas.name = &"Pestanas"
	pestanas.alignment = BoxContainer.ALIGNMENT_CENTER
	pantalla._caja.add_child(pestanas)
	for tipo: String in ["visor", "estela", "estilo"]:
		var rotulo: String = pantalla.tr("ARMARIO_PESTANA_" + tipo.to_upper())
		var boton: Button = pantalla._boton(("> " if tipo == pestana else "") + rotulo, armario.bind(pantalla, tipo, clase), true, pestanas)
		boton.set_meta(&"pestana", tipo)
	if pestana == "estilo":
		_armario_estilos(pantalla, historia, clase)
	else:
		_armario_colores(pantalla, historia, pestana, clase)
	DatosSkins.marcar_vistas(historia, Juego.meta, "skin")
	pantalla._guardar_historia()
	if is_instance_valid(pantalla.flujo) and is_instance_valid(pantalla.flujo.hub_nodo):
		pantalla.flujo.hub_nodo.quitar_comprable(&"armario")
	pantalla._boton(pantalla.tr("VOLVER"), volver)


## Colores de visor o estela (los de antes; se combinan con la skin).
static func _armario_colores(pantalla: PantallaPrincipal, historia: Dictionary, tipo: String, clase: StringName) -> void:
	var titulo: Label = Label.new()
	titulo.text = pantalla.tr("ARMARIO_" + tipo.to_upper())
	titulo.add_theme_color_override("font_color", Paleta.XP)
	pantalla._caja.add_child(titulo)
	var fila: HBoxContainer = HBoxContainer.new()
	pantalla._caja.add_child(fila)
	var catalogo: Dictionary = DatosLogros.VISORES if tipo == "visor" else DatosLogros.ESTELAS
	for id: String in catalogo:
		var elegido: bool = String(historia.get("cosmeticos", {}).get(tipo, "cian")) == id
		var boton: Button = pantalla._boton(("> " if elegido else "") + pantalla.tr("COLOR_" + id.to_upper()), func() -> void:
			Sonido.sfx(&"menu_aceptar")
			DatosLogros.elegir_color(historia, tipo, id)
			pantalla._guardar_historia()
			_refrescar_jugador(pantalla)
			armario(pantalla, tipo, clase), DatosLogros.color_desbloqueado(historia, tipo, id), fila)
		boton.add_theme_color_override("font_color", catalogo[id])


## Estilos: vista previa animada con la skin, lista con precio o condición y botón comprar/equipar; arriba, la clase.
static func _armario_estilos(pantalla: PantallaPrincipal, historia: Dictionary, clase: StringName) -> void:
	var clases: HBoxContainer = HBoxContainer.new()
	clases.alignment = BoxContainer.ALIGNMENT_CENTER
	pantalla._caja.add_child(clases)
	for otra: StringName in DatosPersonajes.disponibles(historia, Juego.meta):
		var boton_clase: Button = pantalla._boton(("> " if otra == clase else "") + pantalla.tr(DatosClases.CLASES[otra]["nombre"]), armario.bind(pantalla, "estilo", otra), true, clases)
		boton_clase.set_meta(&"clase", otra)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	pantalla._caja.add_child(fila)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.custom_minimum_size.x = 340
	var desplazable: ScrollContainer = ScrollContainer.new()
	desplazable.custom_minimum_size = Vector2(360, DatosSkins.VISTA_ARMARIO.y + 120.0)
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.follow_focus = true
	DesplazadorStick.instalar(desplazable)
	desplazable.add_child(lista)
	fila.add_child(desplazable)
	var lateral: VBoxContainer = VBoxContainer.new()
	fila.add_child(lateral)
	var vista: VistaClase = VistaClase.new()
	vista.name = &"VistaSkin"
	vista.custom_minimum_size = DatosSkins.VISTA_ARMARIO
	vista.clase = clase
	lateral.add_child(vista)
	var texto: Label = Label.new()
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(DatosSkins.VISTA_ARMARIO.x, 0)
	lateral.add_child(texto)
	var equipada: StringName = DatosSkins.skin_de(historia, clase, Juego.meta)
	for id: StringName in DatosSkins.SKINS:
		var boton: Button = pantalla._boton(fila_skin(pantalla, historia, clase, id), func() -> void:
			usar_skin(pantalla, historia, clase, id)
			armario(pantalla, "estilo", clase), true, lista)
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.set_meta(&"skin", id)
		boton.add_theme_color_override("font_color", DatosSkins.datos(id)["marco"])
		boton.focus_entered.connect(func() -> void:
			vista.skin = id
			texto.text = descripcion_skin(pantalla, historia, id))
		boton.mouse_entered.connect(boton.grab_focus)
	vista.skin = equipada
	texto.text = descripcion_skin(pantalla, historia, equipada)


## Rótulo de una skin en el Armario: nombre y estado (equipada, equipar, precio o bloqueada).
static func fila_skin(pantalla: Node, historia: Dictionary, clase: StringName, id: StringName) -> String:
	var nombre: String = pantalla.tr("SKIN_" + String(id).to_upper())
	if DatosSkins.skin_de(historia, clase, Juego.meta) == id:
		return "> %s  ·  %s" % [nombre, pantalla.tr("SKIN_EQUIPADA")]
	if DatosSkins.desbloqueada(historia, Juego.meta, id):
		return "%s  ·  %s" % [nombre, pantalla.tr("SKIN_EQUIPAR")]
	if DatosSkins.comprable(id):
		return "%s  ·  %s" % [nombre, pantalla.tr("META_COSTE") % int(DatosSkins.SKINS[id]["precio"])]
	return "%s  ·  %s" % [nombre, pantalla.tr("SKIN_BLOQUEADA")]


## Descripción de la skin con su condición de juego y su precio.
static func descripcion_skin(pantalla: Node, historia: Dictionary, id: StringName) -> String:
	var lineas: Array[String] = [pantalla.tr("DESC_SKIN_" + String(id).to_upper())]
	var fila: Dictionary = DatosSkins.SKINS.get(id, {})
	if fila.has("condicion") and not DatosSkins.desbloqueada(historia, Juego.meta, id):
		var condicion: Dictionary = fila["condicion"]
		var clave: String = "SKIN_CONDICION_" + String(condicion["si"]).to_upper()
		lineas.append(pantalla.tr(clave) % int(condicion["n"]) if condicion.has("n") else pantalla.tr(clave))
	if DatosSkins.comprable(id) and not DatosSkins.desbloqueada(historia, Juego.meta, id):
		lineas.append(pantalla.tr("SKIN_PRECIO") % int(fila["precio"]))
	return "\n".join(lineas)


## Pulsar una skin: si está desbloqueada se equipa; si se puede comprar y alcanzan los datos, se compra y se equipa.
static func usar_skin(pantalla: PantallaPrincipal, historia: Dictionary, clase: StringName, id: StringName) -> bool:
	if not DatosSkins.desbloqueada(historia, Juego.meta, id):
		if not DatosSkins.comprar(historia, Juego.meta, id):
			Sonido.sfx(&"compra_denegada")
			return false
		Sonido.sfx(&"compra")
	else:
		Sonido.sfx(&"menu_aceptar")
	DatosSkins.equipar(historia, Juego.meta, clase, id)
	pantalla._guardar_historia()
	_refrescar_jugador(pantalla)
	return true


## Solo la luz principal (tipo «jugador»): la cálida y la propia del Rootkit no se tocan. Transparente = la de base.
static func pintar_luz_jugador(jugador: Node, color: Color) -> void:
	var final: Color = DatosArte.LUCES[&"jugador"]["color"] if color.a == 0.0 else color
	for hijo: Node in jugador.get_children():
		if hijo is PointLight2D and hijo.get_meta(&"tipo", &"") == &"jugador":
			(hijo as PointLight2D).color = final


## NULL del hub se pone la skin y los colores nuevos al momento.
static func _refrescar_jugador(pantalla: PantallaPrincipal) -> void:
	if is_instance_valid(pantalla.flujo) and is_instance_valid(pantalla.flujo.sala) and is_instance_valid(pantalla.flujo.sala.jugador):
		var jugador: Jugador = pantalla.flujo.sala.jugador
		jugador.aplicar_skin(DatosSkins.skin_de(Guardado.historia, jugador.clase, Juego.meta))
		# Luz del jugador y retrato de la HUD con la skin y el visor nuevos, sin salir del hub.
		pintar_luz_jugador(jugador, DatosSkins.color_luz(Guardado.historia, jugador.clase, Juego.meta))
		if is_instance_valid(pantalla._hud):
			pantalla._hud.refrescar_retrato()
		if Efectos.activados():
			Efectos.disparar(&"tienda_comprar", pantalla.flujo.sala, jugador.global_position, Vector2.UP, jugador.figura)


# --- Sala de espejos (404): prueba libre de exploits ---

static func espejos(pantalla: PantallaPrincipal) -> void:
	pantalla.get_tree().paused = true
	var jugador: Jugador = pantalla.flujo.sala.jugador
	pantalla._abrir(pantalla.tr("HUB_ESPEJOS_TITULO"))
	pantalla._atras_panel = pantalla._reanudar_hub
	pantalla._boton(pantalla.tr("ESPEJOS_PROBAR"), selector_clase.bind(pantalla, &"espejos"))
	pantalla._boton(pantalla.tr("ESPEJOS_LIMPIAR"), func() -> void:
		limpiar_exploits(jugador)
		espejos(pantalla))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	DesplazadorStick.instalar(scroll)
	pantalla._caja.add_child(scroll)
	var rejilla: GridContainer = GridContainer.new()
	rejilla.columns = 3
	scroll.add_child(rejilla)
	for id: StringName in DatosExploits.CATALOGO:
		if not DatosExploits.permitido(id, jugador.clase):
			continue
		var nivel: int = jugador.gestor.nivel(id)
		pantalla._boton(pantalla.tr("OFERTA") % [pantalla.tr(String(id).to_upper()), nivel], func() -> void:
			Sonido.sfx(&"exploit_elegir")
			probar_exploit(jugador, id)
			espejos(pantalla), nivel < DatosExploits.MAXIMO, rejilla)
	pantalla._boton(pantalla.tr("VOLVER"), pantalla._reanudar_hub)


## Sube un nivel un exploit en la prueba del hub (la partida del hub se descarta al salir por el portal).
static func probar_exploit(jugador: Jugador, id: StringName) -> bool:
	return DatosExploits.permitido(id, jugador.clase) and jugador.gestor.aplicar(id)


static func limpiar_exploits(jugador: Jugador) -> void:
	jugador.gestor.fijar_niveles({})


## Imagen de una línea del Archivo: icono de serie o logro, sello de serie cobrada, medalla o sprite de la galería.
static func imagen_archivo(linea: Dictionary) -> Texture2D:
	if linea.has("icono"):
		var icono: Array = linea["icono"]
		return Arte.icono(StringName(icono[1]), 32, String(icono[0]))
	if linea.get("sello", false):
		return Arte.ui(&"sello_completado")
	if linea.get("medalla", false):
		return Arte.ui(&"medalla_logro")
	if linea.has("sprite"):
		return Arte.fotograma(StringName(linea["sprite"]))
	return null


static func _evento_accion(accion: StringName) -> InputEvent:
	if not InputMap.has_action(accion):
		return null
	var lista: Array[InputEvent] = InputMap.action_get_events(accion)
	return lista[0] if not lista.is_empty() else null
