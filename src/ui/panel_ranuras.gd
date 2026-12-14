class_name PanelRanuras
extends RefCounted

## Pantalla de selección y gestión de ranuras. Se abre al pulsar «Jugar» en el menú.
## Una tarjeta por ranura de campaña (y la de PRUEBA si tiene partida) con su miniatura animada, la «intrusión» en la
## red de OBELISCO (un nodo por sector y el núcleo), el % de acceso root, el jefe, el personaje y su arma, el tiempo
## jugado, los fragmentos de lore y los finales. Todo son botones con foco: se usa igual con teclado, ratón o mando.
## Acciones de una ranura: continuar, entrar al Sótano (nueva partida), copiar a otra y borrar (con confirmación).

## Resúmenes de muestra por ranura ({ranura: resumen}) para la escena de captura «ranuras» (tools/capturas.sh): con
## ellos la pantalla se dibuja sin leer ni escribir ningún guardado. Vacío = los guardados reales.
static var muestra: Dictionary = {}


## Resumen de una ranura: el de su guardado (o el de la muestra de capturas).
static func resumen_de(ranura: int) -> Dictionary:
	if muestra.has(ranura):
		return muestra[ranura]
	if not muestra.is_empty():
		var vacia: Dictionary = DatosRanuras.resumen({})
		vacia["ranura"] = ranura
		vacia["activa"] = false
		return vacia
	return Guardado.resumen_ranura(ranura)


static func abrir(pantalla: PantallaPrincipal, enfocar: int = -1, aviso: String = "") -> void:
	var p: PantallaPrincipal = pantalla
	p.get_tree().paused = false
	p._abrir(p.tr("RANURAS_TITULO"))
	p._atras_panel = p._menu
	var ayuda: Label = _texto(p, p.tr("RANURAS_AYUDA"), Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	ayuda.add_theme_font_size_override("font_size", DatosRanuras.LETRA_DATO)
	if not aviso.is_empty():
		_texto(p, aviso, Paleta.XP)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", DatosRanuras.TARJETA_SEPARACION)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	p._caja.add_child(fila)
	var ranuras: Array[int] = []
	for ranura: int in range(1, DatosRanuras.CAMPANA + 1):
		ranuras.append(ranura)
	if not bool(resumen_de(DatosRanuras.PRUEBA)["vacia"]):
		ranuras.append(DatosRanuras.PRUEBA)
	var lista: Array[Control] = []
	var inicial: Control = null
	var buscada: int = enfocar if enfocar >= 0 else Guardado.ranura_activa
	for ranura: int in ranuras:
		var tarjeta: TarjetaRanura = TarjetaRanura.new()
		tarjeta.preparar(p, resumen_de(ranura))
		fila.add_child(tarjeta)
		AnimacionUI.conectar_boton(tarjeta)
		tarjeta.pressed.connect(p._accion_del_panel(elegir.bind(p, ranura)))
		tarjeta.mouse_entered.connect(tarjeta.grab_focus)
		lista.append(tarjeta)
		if ranura == buscada:
			inicial = tarjeta
	AnimacionUI.cascada(lista, 0.05, 0.18)
	var botones: HBoxContainer = HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	p._caja.add_child(botones)
	p._boton(p.tr("VOLVER"), p._menu, true, botones)
	if inicial == null:
		inicial = lista[0]
	inicial.set_meta(&"silencio_foco", true)
	inicial.grab_focus()
	inicial.remove_meta(&"silencio_foco")
	Sonido.musica(&"menu")


## Tarjetas de la pantalla abierta (para las pruebas y el foco).
static func tarjetas(pantalla: PantallaPrincipal) -> Array[TarjetaRanura]:
	var lista: Array[TarjetaRanura] = []
	if is_instance_valid(pantalla._caja):
		for nodo: Node in pantalla._caja.find_children("*", "Button", true, false):
			if nodo is TarjetaRanura:
				lista.append(nodo as TarjetaRanura)
	return lista


## Una ranura vacía crea su campaña. Las demás abren sus acciones.
static func elegir(p: PantallaPrincipal, ranura: int) -> void:
	var resumen: Dictionary = resumen_de(ranura)
	if not muestra.is_empty():
		return
	if ranura == DatosRanuras.PRUEBA:
		acciones_prueba(p)
	elif bool(resumen["vacia"]):
		entrar(p, ranura)
	else:
		acciones(p, ranura)


## Continúa el hueco seleccionado de la campaña.
static func continuar(p: PantallaPrincipal, ranura: int, hueco: String) -> void:
	var guardada: Variant = Guardado.cargar_partida_ranura(ranura, hueco)
	if not guardada is Dictionary:
		_fallo(p, ranura)
		return
	if hueco == "partida_arcade":
		p._continuar_arcade(guardada)
	else:
		p._guardada = guardada
		p._continuar()


## Activa la ranura y entra al Sótano (la intro antes, la primera vez): de ahí sale la partida nueva.
static func entrar(p: PantallaPrincipal, ranura: int) -> void:
	if Guardado.activar_ranura(ranura) != OK:
		_fallo(p, ranura)
		return
	# La partida en memoria es de la sesión anterior (quizá de otra ranura): el Sótano empieza como al abrir el juego.
	Juego.partida = {}
	p._jugar_primera()


static func acciones(p: PantallaPrincipal, ranura: int) -> void:
	var resumen: Dictionary = Guardado.resumen_ranura(ranura)
	p._abrir(p.tr("RANURA_N") % ranura)
	p._atras_panel = abrir.bind(p, ranura)
	_texto(p, linea_resumen(p, resumen), Paleta.TINTA)
	if bool(resumen["en_curso"]):
		p._boton(p.tr("RANURA_CONTINUAR"), continuar.bind(p, ranura, "partida"))
	if bool(resumen["arcade_en_curso"]):
		p._boton(p.tr("RANURA_CONTINUAR_ARCADE"), continuar.bind(p, ranura, "partida_arcade"))
	if String(resumen["ilegible"]).is_empty():
		p._boton(p.tr("RANURA_NUEVA"), confirmar_nueva.bind(p, ranura))
		p._boton(p.tr("RANURA_COPIAR"), copiar.bind(p, ranura))
	p._boton(p.tr("RANURA_BORRAR"), confirmar_borrar.bind(p, ranura))
	p._boton(p.tr("VOLVER"), p._atras_panel)


## Una línea con lo esencial de la ranura (personaje, dónde va y acceso root).
static func linea_resumen(p: Node, resumen: Dictionary) -> String:
	if not String(resumen.get("ilegible", "")).is_empty():
		return _texto_ilegible(p, resumen["ilegible"])
	var partes: PackedStringArray = [p.tr(String(DatosClases.CLASES[StringName(resumen["clase"])]["nombre"]))]
	if bool(resumen["en_curso"]):
		partes.append(p.tr("RANURA_UBICACION") % [p.tr("ZONA_%d" % int(resumen["zona"])), int(resumen["sala"]) + 1, int(resumen["salas"])])
	elif bool(resumen["arcade_en_curso"]):
		partes.append(p.tr("RANURA_ARCADE"))
	else:
		partes.append(p.tr("RANURA_EN_SOTANO"))
	if not bool(resumen.get("prueba", false)):
		partes.append(p.tr("RANURA_ROOT") % int(resumen["root"]))
	return "  ·  ".join(partes)


## La confirmación distingue qué se reemplaza y en qué momento.
static func confirmar_nueva(p: PantallaPrincipal, ranura: int) -> void:
	var resumen: Dictionary = Guardado.resumen_ranura(ranura)
	p._abrir(p.tr("RANURA_NUEVA"))
	p._atras_panel = acciones.bind(p, ranura)
	var clave: String = "RANURA_NUEVA_REEMPLAZA" if bool(resumen["en_curso"]) else "RANURA_NUEVA_CONFIRMA"
	_texto(p, p.tr(clave) % ranura, Paleta.TINTA)
	if bool(resumen["arcade_en_curso"]):
		_texto(p, p.tr("RANURA_NUEVA_CONSERVA_ARCADE"), Paleta.TINTA)
	p._boton(p.tr("VOLVER"), p._atras_panel)
	p._boton(p.tr("RANURA_NUEVA_SI"), entrar.bind(p, ranura))


static func copiar(p: PantallaPrincipal, ranura: int) -> void:
	p._abrir(p.tr("RANURA_COPIAR_TITULO") % ranura)
	p._atras_panel = acciones.bind(p, ranura)
	for destino: int in range(1, DatosRanuras.CAMPANA + 1):
		if destino == ranura:
			continue
		if bool(Guardado.resumen_ranura(destino)["vacia"]):
			p._boton(p.tr("RANURA_DESTINO_VACIA") % destino, copiar_a_vacia.bind(p, ranura, destino))
		else:
			p._boton(p.tr("RANURA_DESTINO_OCUPADA") % destino, confirmar_copia.bind(p, ranura, destino))
	p._boton(p.tr("VOLVER"), p._atras_panel)


static func copiar_a_vacia(p: PantallaPrincipal, ranura: int, destino: int) -> void:
	if bool(Guardado.resumen_ranura(destino)["vacia"]):
		hacer_copia(p, ranura, destino)
	else:
		confirmar_copia(p, ranura, destino)


static func confirmar_copia(p: PantallaPrincipal, ranura: int, destino: int) -> void:
	p._abrir(p.tr("RANURA_COPIAR_TITULO") % ranura)
	p._atras_panel = copiar.bind(p, ranura)
	_texto(p, p.tr("RANURA_COPIAR_CONFIRMAR") % [destino, ranura], Paleta.TINTA)
	p._boton(p.tr("VOLVER"), p._atras_panel)
	p._boton(p.tr("RANURA_REEMPLAZAR"), hacer_copia.bind(p, ranura, destino))


static func hacer_copia(p: PantallaPrincipal, ranura: int, destino: int) -> void:
	if Guardado.copiar_ranura(ranura, destino) == OK:
		Sonido.sfx(&"compra")
		abrir(p, destino, p.tr("RANURA_COPIADA") % [ranura, destino])
	else:
		_fallo(p, ranura)


## Borrar pide confirmación y el foco empieza en «Volver».
static func confirmar_borrar(p: PantallaPrincipal, ranura: int) -> void:
	var prueba: bool = ranura == DatosRanuras.PRUEBA
	p._abrir(p.tr("RANURA_PRUEBA_BORRAR") if prueba else p.tr("RANURA_BORRAR_TITULO") % ranura)
	var atras: Callable = acciones_prueba.bind(p) if prueba else acciones.bind(p, ranura)
	p._atras_panel = atras
	_texto(p, p.tr("RANURA_PRUEBA_BORRAR_CONFIRMAR") if prueba else p.tr("RANURA_BORRAR_CONFIRMAR") % ranura, Paleta.TINTA)
	p._boton(p.tr("VOLVER"), atras)
	p._boton(p.tr("BORRAR_SI"), hacer_borrado.bind(p, ranura))


static func hacer_borrado(p: PantallaPrincipal, ranura: int) -> void:
	if Guardado.borrar_ranura(ranura) == OK:
		var aviso: String = p.tr("RANURA_PRUEBA_BORRADA") if ranura == DatosRanuras.PRUEBA else p.tr("RANURA_BORRADA") % ranura
		Sonido.sfx(&"menu_atras")
		abrir(p, maxi(1, ranura), aviso)
	else:
		_fallo(p, ranura)


## Ranura PRUEBA: su partida (historia o Arcade) se continúa o se borra; no se copia ni se mezcla con las de campaña.
static func acciones_prueba(p: PantallaPrincipal) -> void:
	p._abrir(p.tr("RANURA_PRUEBA_TITULO"))
	p._atras_panel = abrir.bind(p, DatosRanuras.PRUEBA)
	_texto(p, p.tr("RANURA_PRUEBA_NOTA"), DatosRanuras.COLOR_PRUEBA)
	var historia: Variant = Guardado.partida_prueba(Guardado.RUTA, "partida")
	var arcade: Variant = Guardado.partida_prueba(Guardado.RUTA, "partida_arcade")
	if historia is Dictionary:
		p._boton(p.tr("RANURA_PRUEBA_CONTINUAR"), continuar_prueba.bind(p, "partida"))
	if arcade is Dictionary:
		p._boton(p.tr("RANURA_PRUEBA_ARCADE"), continuar_prueba.bind(p, "partida_arcade"))
	p._boton(p.tr("RANURA_PRUEBA_BORRAR"), confirmar_borrar.bind(p, DatosRanuras.PRUEBA))
	p._boton(p.tr("VOLVER"), p._atras_panel)


static func continuar_prueba(p: PantallaPrincipal, hueco: String) -> void:
	var guardada: Variant = Guardado.partida_prueba(Guardado.RUTA, hueco)
	if not guardada is Dictionary:
		_fallo(p, DatosRanuras.PRUEBA)
		return
	if hueco == "partida_arcade":
		p._continuar_arcade(guardada)
	else:
		p._guardada = guardada
		p._continuar()


static func _fallo(p: PantallaPrincipal, ranura: int) -> void:
	Sonido.sfx(&"compra_denegada")
	abrir(p, ranura, p.tr("RANURA_FALLO"))


static func _texto_ilegible(p: Node, fallo: String) -> String:
	return p.tr("RANURA_FUTURA" if fallo == "futuro" else "RANURA_ILEGIBLE")


static func _texto(p: PantallaPrincipal, texto: String, color: Color) -> Label:
	var etiqueta: Label = Label.new()
	etiqueta.text = texto
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size.x = DatosRanuras.TEXTO_ANCHO
	etiqueta.add_theme_color_override("font_color", color)
	p._caja.add_child(etiqueta)
	return etiqueta


## Tarjeta de una ranura: un botón que dibuja su resumen. Los textos salen de `renglones` (las pruebas los leen).
class TarjetaRanura extends Button:
	var resumen: Dictionary = {}
	## Textos ya traducidos: titulo, etiqueta, personaje, red, ubicacion, root y datos (lista de renglones).
	var renglones: Dictionary = {}
	var _tiempo: float = 0.0

	func preparar(p: Node, datos: Dictionary) -> void:
		resumen = datos
		var ranura: int = int(resumen["ranura"])
		var prueba: bool = ranura == DatosRanuras.PRUEBA
		renglones = {
			"titulo": p.tr("RANURA_PRUEBA") if prueba else p.tr("RANURA_N") % ranura,
			"etiqueta": p.tr("RANURA_NO_CUENTA") if prueba else (p.tr("RANURA_ACTIVA") if bool(resumen["activa"]) and not bool(resumen["vacia"]) else ""),
			"personaje": "", "red": p.tr("RANURA_RED"), "ubicacion": "", "root": "", "datos": PackedStringArray(),
		}
		var fallo: String = resumen.get("ilegible", "")
		if not fallo.is_empty():
			renglones["personaje"] = PanelRanuras._texto_ilegible(p, fallo)
			return
		if bool(resumen["vacia"]):
			renglones["personaje"] = p.tr("RANURA_VACIA")
			renglones["ubicacion"] = p.tr("RANURA_CREAR")
			return
		var clase: String = p.tr(String(DatosClases.CLASES[StringName(resumen["clase"])]["nombre"]))
		var arma: String = p.tr("ARMA_" + String(resumen["arma"]).to_upper())
		renglones["personaje"] = "%s · %s" % [clase, arma]
		var datos_texto: PackedStringArray = []
		var en_partida: bool = bool(resumen["en_curso"])
		if en_partida:
			renglones["ubicacion"] = p.tr("RANURA_UBICACION") % [p.tr("ZONA_%d" % int(resumen["zona"])), int(resumen["sala"]) + 1, int(resumen["salas"])]
			var vencidos: int = int(resumen["jefes_vencidos"])
			# «Vencido» solo con el jefe de ESTE sector ya caído (su sala despejada); si no, el jefe que toca.
			if vencidos >= int(resumen["zona"]):
				datos_texto.append(p.tr("RANURA_JEFE_VENCIDO") % p.tr(String(DatosRanuras.JEFES[mini(vencidos, DatosRanuras.JEFES.size()) - 1]).to_upper()))
			else:
				datos_texto.append(p.tr("RANURA_JEFE") % p.tr(String(resumen["jefe"]).to_upper()))
			datos_texto.append(p.tr("RANURA_NIVEL") % int(resumen["nivel"]))
		else:
			renglones["ubicacion"] = p.tr("RANURA_ARCADE") if bool(resumen["arcade_en_curso"]) else p.tr("RANURA_EN_SOTANO")
		if prueba:
			datos_texto.append(p.tr("RANURA_TIEMPO") % DatosRanuras.reloj(float(resumen["tiempo"])))
			renglones["datos"] = datos_texto
			return
		renglones["root"] = p.tr("RANURA_ROOT") % int(resumen["root"])
		datos_texto.append(p.tr("RANURA_TIEMPO") % DatosRanuras.reloj(float(resumen["tiempo"])))
		datos_texto.append(p.tr("RANURA_LORE") % [int(resumen["fragmentos"]), int(resumen["fragmentos_total"])])
		var finales: PackedStringArray = []
		for final: String in DatosFinales.FINALES:
			finales.append(p.tr("RANURA_FINAL_" + final.to_upper()) if final in resumen["finales"] else "?")
		datos_texto.append(p.tr("RANURA_FINALES") % " · ".join(finales))
		renglones["datos"] = datos_texto

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		custom_minimum_size = DatosRanuras.TARJETA
		focus_mode = Control.FOCUS_ALL
		clip_contents = true

	func _process(delta: float) -> void:
		_tiempo += delta
		queue_redraw()

	func es_prueba() -> bool:
		return int(resumen.get("ranura", 1)) == DatosRanuras.PRUEBA

	## Color de la tarjeta: ámbar en la PRUEBA; en una campaña, el de su sector (cian en el Sótano).
	func acento() -> Color:
		if es_prueba():
			return DatosRanuras.COLOR_PRUEBA
		var zona: int = int(resumen.get("zona", 0))
		return DatosZonas.ACENTOS[zona - 1] if zona >= 1 and zona <= DatosZonas.ACENTOS.size() else Paleta.JUGADOR

	func _draw() -> void:
		var fuente: Font = get_theme_default_font()
		if fuente == null or resumen.is_empty():
			return
		var margen: float = DatosRanuras.TARJETA_MARGEN
		var ancho: float = size.x - margen * 2.0
		var color: Color = acento()
		var vacia: bool = bool(resumen["vacia"])
		var ilegible: bool = not String(resumen.get("ilegible", "")).is_empty()
		draw_string(fuente, Vector2(margen, DatosRanuras.Y_TITULO), String(renglones["titulo"]), HORIZONTAL_ALIGNMENT_LEFT, ancho, DatosRanuras.LETRA_TITULO, Paleta.BORDE.lerp(Paleta.TINTA, 0.5) if vacia else (DatosRanuras.COLOR_PRUEBA if es_prueba() else Paleta.JUGADOR))
		draw_string(fuente, Vector2(margen, DatosRanuras.Y_TITULO - 2.0), String(renglones["etiqueta"]), HORIZONTAL_ALIGNMENT_RIGHT, ancho, DatosRanuras.LETRA_PEQUENA, DatosRanuras.COLOR_PRUEBA if es_prueba() else Paleta.XP)
		var vista: Rect2 = Rect2(Vector2(margen, DatosRanuras.MINIATURA.x), Vector2(ancho, DatosRanuras.MINIATURA.y))
		if not ilegible:
			_dibujar_miniatura(vista, color, vacia)
		draw_string(fuente, Vector2(margen, DatosRanuras.Y_PERSONAJE), String(renglones["personaje"]), HORIZONTAL_ALIGNMENT_CENTER, ancho, DatosRanuras.LETRA_DATO + 1, Paleta.TINTA if not vacia else Paleta.BORDE.lerp(Paleta.TINTA, 0.5))
		if ilegible:
			return
		if vacia:
			draw_string(fuente, Vector2(margen, DatosRanuras.Y_RED), String(renglones["ubicacion"]), HORIZONTAL_ALIGNMENT_CENTER, ancho, DatosRanuras.LETRA_DATO, Color(Paleta.JUGADOR, 0.6 + 0.4 * sin(_tiempo * TAU / DatosRanuras.PULSO)))
			return
		draw_string(fuente, Vector2(margen, DatosRanuras.Y_RED_ROTULO), String(renglones["red"]), HORIZONTAL_ALIGNMENT_CENTER, ancho, DatosRanuras.LETRA_PEQUENA, Paleta.BORDE.lerp(Paleta.TINTA, 0.45))
		_dibujar_red()
		draw_string(fuente, Vector2(margen, DatosRanuras.Y_UBICACION), String(renglones["ubicacion"]), HORIZONTAL_ALIGNMENT_CENTER, ancho, DatosRanuras.LETRA_DATO, color)
		var y: float = DatosRanuras.Y_ROOT
		if not String(renglones["root"]).is_empty():
			draw_string(fuente, Vector2(margen, y), String(renglones["root"]), HORIZONTAL_ALIGNMENT_LEFT, ancho, DatosRanuras.LETRA_DATO, Paleta.XP)
			var barra: Rect2 = Rect2(Vector2(margen, DatosRanuras.Y_ROOT_BARRA), Vector2(ancho, DatosRanuras.ROOT_BARRA_ALTO))
			draw_rect(barra, Color(Paleta.FONDO, 0.9))
			draw_rect(Rect2(barra.position, Vector2(ancho * float(resumen["root"]) / 100.0, barra.size.y)), Paleta.XP)
			draw_rect(barra, Color(Paleta.BORDE, 0.9), false, 1.0)
		y = DatosRanuras.Y_DATOS
		for renglon: String in renglones["datos"]:
			draw_string(fuente, Vector2(margen, y), renglon, HORIZONTAL_ALIGNMENT_LEFT, ancho, DatosRanuras.LETRA_DATO, Paleta.TINTA)
			y += DatosRanuras.RENGLON

	## Fondo de la miniatura: rejilla del color del sector con una línea de barrido; vacía, un «+» que late.
	func _dibujar_miniatura(vista: Rect2, color: Color, vacia: bool) -> void:
		draw_rect(vista, Color(Paleta.FONDO, 0.92))
		var pasos: int = 8
		for i: int in range(1, pasos):
			var x: float = vista.position.x + vista.size.x * i / pasos
			draw_line(Vector2(x, vista.position.y), Vector2(x, vista.end.y), Color(color, 0.08), 1.0)
		for j: int in range(1, 4):
			var linea_y: float = vista.position.y + vista.size.y * j / 4.0
			draw_line(Vector2(vista.position.x, linea_y), Vector2(vista.end.x, linea_y), Color(color, 0.08), 1.0)
		if vacia:
			var centro: Vector2 = vista.get_center()
			var brazo: float = 12.0 + 2.0 * sin(_tiempo * TAU / DatosRanuras.PULSO)
			var tono: Color = Color(Paleta.JUGADOR, 0.75 if has_focus() else 0.4)
			draw_line(centro - Vector2(brazo, 0), centro + Vector2(brazo, 0), tono, 3.0)
			draw_line(centro - Vector2(0, brazo), centro + Vector2(0, brazo), tono, 3.0)
		else:
			_dibujar_personaje(vista)
			if Efectos.activados():
				var barrido: float = vista.position.y + vista.size.y * fmod(_tiempo, DatosRanuras.BARRIDO) / DatosRanuras.BARRIDO
				draw_line(Vector2(vista.position.x, barrido), Vector2(vista.end.x, barrido), Color(color, 0.22), 1.0)
		draw_rect(vista, Color(color, 0.9 if has_focus() else 0.4), false, 2.0)

	## Miniatura animada: el personaje de la ranura corriendo en el sitio, a escala entera y dentro del marco.
	func _dibujar_personaje(vista: Rect2) -> void:
		var conjunto: SpriteFrames = Arte.frames(Arte.id_jugador(StringName(resumen["clase"])))
		var animacion: StringName = &"correr"
		if conjunto != null and not conjunto.has_animation(animacion):
			animacion = &"quieto"
		var suelo: Vector2 = Vector2(vista.get_center().x, vista.end.y - DatosRanuras.MINIATURA_SUELO)
		draw_circle(suelo, vista.size.y * 0.3, Color(acento(), 0.07))
		if conjunto == null or not conjunto.has_animation(animacion):
			draw_circle(vista.get_center(), 12.0, Paleta.JUGADOR, false, 2.0)
			return
		var cuadros: int = maxi(1, conjunto.get_frame_count(animacion))
		var ritmo: float = maxf(1.0, conjunto.get_animation_speed(animacion))
		var cuerpo: Texture2D = conjunto.get_frame_texture(animacion, int(_tiempo * ritmo) % cuadros)
		if cuerpo == null:
			return
		var tamano: Vector2 = cuerpo.get_size()
		var escala: float = maxf(1.0, floorf((vista.size.y - DatosRanuras.MINIATURA_SUELO * 2.0) / maxf(1.0, tamano.y)))
		draw_texture_rect(cuerpo, Rect2(Vector2(suelo.x - tamano.x * escala * 0.5, suelo.y - tamano.y * escala), tamano * escala), false)

	## Intrusión en la red de OBELISCO: un nodo por sector y el núcleo (root). Los vencidos van encendidos, el enlace
	## del sector actual se llena con las salas pasadas y su nodo late.
	func _dibujar_red() -> void:
		var sectores: int = int(resumen["sectores"])
		var nodos: int = sectores + 1
		var inicio: float = DatosRanuras.RED_MARGEN
		var paso: float = (size.x - inicio * 2.0) / float(nodos - 1)
		var y: float = DatosRanuras.Y_RED
		var zona: int = int(resumen["zona"])
		var vencidos: int = int(resumen["jefes_vencidos"])
		var verdadero: bool = "c" in resumen["finales"]
		var ganada: bool = not (resumen["finales"] as Array).is_empty()
		var apagado: Color = Color(Paleta.BORDE, 0.9)
		for i: int in range(nodos - 1):
			var desde: Vector2 = Vector2(inicio + paso * i, y)
			draw_line(desde, desde + Vector2(paso, 0), apagado, 2.0)
			var lleno: float = 0.0
			if i < vencidos or (ganada and not bool(resumen["en_curso"])):
				lleno = 1.0
			elif bool(resumen["en_curso"]) and i == zona - 1:
				lleno = float(int(resumen["sala"])) / float(maxi(1, int(resumen["salas"]) - 1))
			if lleno > 0.0:
				draw_line(desde, desde + Vector2(paso * lleno, 0), DatosZonas.ACENTOS[mini(i, DatosZonas.ACENTOS.size() - 1)], 3.0)
		for i: int in range(nodos):
			var centro: Vector2 = Vector2(inicio + paso * i, y)
			var nucleo: bool = i == nodos - 1
			var tono: Color = Paleta.XP if nucleo else DatosZonas.ACENTOS[mini(i, DatosZonas.ACENTOS.size() - 1)]
			# Una campaña ya ganada y sin partida a medias enseña la red entera abierta.
			var encendido: bool = ganada if nucleo else (i < vencidos or (ganada and not bool(resumen["en_curso"])))
			var actual: bool = bool(resumen["en_curso"]) and not nucleo and i == zona - 1 and not encendido
			var radio: float = DatosRanuras.NODO_RADIO * (1.15 if nucleo else 1.0)
			draw_circle(centro, radio, Color(Paleta.FONDO, 1.0))
			if encendido:
				draw_circle(centro, radio - 2.0, tono)
				if nucleo and verdadero:
					draw_circle(centro, radio * 0.4, Paleta.TINTA)
			elif actual:
				var latido: float = 0.5 + 0.5 * sin(_tiempo * TAU / DatosRanuras.PULSO)
				draw_circle(centro, (radio - 3.0) * (0.55 + 0.45 * latido), Color(tono, 0.9))
				draw_circle(centro, radio + 2.0 + 2.0 * latido, Color(tono, 0.35 * (1.0 - latido)), false, 1.5)
			draw_circle(centro, radio, tono if (encendido or actual) else apagado, false, 2.0)
			if nucleo:
				var fuente: Font = get_theme_default_font()
				draw_string(fuente, centro + Vector2(-radio * 0.45, radio * 0.45), "#", HORIZONTAL_ALIGNMENT_LEFT, -1, DatosRanuras.LETRA_PEQUENA, Paleta.FONDO if encendido else apagado)
