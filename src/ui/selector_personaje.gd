class_name SelectorPersonaje
extends RefCounted

## V2.2 · Pantalla de selección de personaje (portal del Sótano, Sala de espejos y Arcade). A la izquierda los 9
## personajes con su rareza (franja y texto del color de la rareza; los bloqueados en silueta y con «bloqueado»); a la
## derecha, el enfocado: vista previa ANIMADA grande (reposo → ataque → habilidad, con su arma y FX), retrato, nombre,
## mote, estilo en una línea, barras de vida/velocidad/dificultad, ficha del arma inicial y de la habilidad (icono,
## descripción y recarga), condición de desbloqueo con lo que llevas, y botones Elegir/Comprar y Skins (las skins son
## aparte: solo aspecto). Tras elegir sigue el flujo arma → habilidad (PanelesHub) si el personaje tiene variantes.
## Teclado, ratón y mando (foco de Godot); cabe en 1280×720 y 1280×800.

const ANCHO_LISTA: float = 280.0
const ANCHO_FICHA: float = 660.0
## Vista previa con escenario (unas 3 veces la de V2-4) y retrato al lado.
const VISTA: Vector2 = Vector2(400, 230)
const RETRATO: float = 96.0
const ICONO: float = 32.0
## Alto mínimo de la ficha del arma y la habilidad (desplazable si el texto es grande).
const DETALLE_ALTO: float = 190.0
## Color de aviso (condición de desbloqueo) y texto de las filas bloqueadas (contraste ≥ 4,5:1 sobre el panel).
const COLOR_AVISO: Color = Color("#ffb02e")
const TEXTO_BLOQUEADO: Color = Color("#c3cde3")


## Abre el selector. `destino`: &"portal" (partida), &"espejos" (prueba en el hub) o &"arcade".
static func abrir(pantalla: PantallaPrincipal, destino: StringName = &"portal", enfocar: StringName = &"") -> void:
	pantalla.get_tree().paused = true
	PanelesHub.volver_armario = Callable()
	pantalla._abrir(pantalla.tr("SELECTOR_TITULO"))
	var volver: Callable = pantalla._arcade if destino == &"arcade" else pantalla._reanudar_hub
	pantalla._atras_panel = volver
	var historia: Dictionary = Guardado.historia
	DatosPersonajes.actualizar(historia, Juego.meta)
	DatosSkins.marcar_vistas(historia, Juego.meta, "clase")
	# Lo visto (y las clases ganadas) se guarda: el cartel «NUEVO» no vuelve al reiniciar.
	pantalla._guardar_historia()
	if is_instance_valid(pantalla.flujo) and is_instance_valid(pantalla.flujo.hub_nodo):
		pantalla.flujo.hub_nodo.quitar_comprable(&"portal")
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	pantalla._caja.add_child(fila)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.name = &"ListaPersonajes"
	lista.custom_minimum_size.x = ANCHO_LISTA
	lista.add_theme_constant_override("separation", 4)
	fila.add_child(lista)
	var ficha: Ficha = Ficha.new()
	ficha.pantalla = pantalla
	ficha.destino = destino
	ficha.custom_minimum_size.x = ANCHO_FICHA
	fila.add_child(ficha)
	ficha.construir()
	var primero: Button = null
	var elegido: Button = null
	for id: StringName in DatosClases.ORDEN:
		var boton: Button = _fila(pantalla, lista, id, destino)
		boton.focus_entered.connect(ficha.mostrar.bind(id))
		boton.mouse_entered.connect(boton.grab_focus)
		if primero == null:
			primero = boton
		if id == enfocar:
			elegido = boton
	ficha.mostrar(enfocar if elegido != null else DatosClases.ORDEN[0])
	if destino == &"portal" and DatosLore.en_hub(historia, &"kernel_panico"):
		var aviso: Label = Label.new()
		aviso.text = pantalla.tr("HUB_CONTRATOS_ACTIVOS") % PanelesHub.texto_contratos(historia.get("contratos_activos", []))
		aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pantalla._caja.add_child(aviso)
	pantalla._boton(pantalla.tr("VOLVER"), volver, true, lista)
	pantalla._boton(pantalla.tr("VOLVER_MENU"), pantalla._menu, true, lista)
	(elegido if elegido != null else primero).grab_focus()


## Una fila de la lista: franja de rareza + botón con nombre y rareza (texto) y la miniatura (en silueta si está bloqueado).
static func _fila(pantalla: PantallaPrincipal, lista: VBoxContainer, id: StringName, destino: StringName) -> Button:
	var libre: bool = DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, id)
	var color: Color = DatosPersonajes.color_rareza(id)
	var caja: HBoxContainer = HBoxContainer.new()
	caja.add_theme_constant_override("separation", 0)
	lista.add_child(caja)
	var franja: ColorRect = ColorRect.new()
	franja.color = color
	franja.custom_minimum_size = Vector2(5, 0)
	caja.add_child(franja)
	var nombre: String = pantalla.tr(DatosClases.CLASES[id]["nombre"])
	var rareza: String = pantalla.tr("RAREZA_PJ_" + String(DatosPersonajes.rareza(id)).to_upper())
	var texto: String = pantalla.tr("SELECTOR_FILA") % [nombre, rareza] if libre else pantalla.tr("SELECTOR_FILA_BLOQUEADA") % [nombre, rareza]
	var accion: Callable = elegir.bind(pantalla, id, destino) if libre else comprar.bind(pantalla, id, destino)
	var boton: Button = pantalla._boton(texto, accion, true, caja)
	boton.name = StringName("Personaje_" + String(id))
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boton.set_meta(&"clase", id)
	boton.set_meta(&"bloqueada", not libre)
	boton.set_meta(&"rareza", DatosPersonajes.rareza(id))
	boton.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.5) if libre else TEXTO_BLOQUEADO)
	boton.icon = medallon(Arte.fotograma(Arte.id_jugador(id), 0, &"quieto"), libre, color)
	boton.expand_icon = false
	return boton


## Elige el personaje: si tiene una sola arma y una sola habilidad empieza ya; si no, arma → habilidad.
static func elegir(pantalla: PantallaPrincipal, id: StringName, destino: StringName) -> void:
	if not DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, id):
		Sonido.sfx(&"compra_denegada")
		return
	var variantes: Dictionary = DatosArmas.POR_CLASE[id]
	if variantes["armas"].size() == 1 and variantes["habilidades"].size() == 1:
		pantalla._empezar_seleccion(id, variantes["armas"][0], variantes["habilidades"][0], destino)
		return
	PanelesHub.selector_arma(pantalla, id, destino)


## Compra un personaje bloqueado (si se vende y alcanzan los datos) y vuelve a abrir el selector sobre él.
static func comprar(pantalla: PantallaPrincipal, id: StringName, destino: StringName) -> void:
	if DatosPersonajes.comprar(Guardado.historia, Juego.meta, id):
		Sonido.sfx(&"compra")
		pantalla._guardar_historia()
	else:
		Sonido.sfx(&"compra_denegada")
	abrir(pantalla, destino, id)


## Texto de cómo se gana un personaje bloqueado: condición con lo que llevas, rescate y precio (vacío si está libre).
static func condicion(pantalla: Node, id: StringName) -> String:
	if not DatosPersonajes.DESBLOQUEO.has(id) or DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, id):
		return ""
	var fila: Dictionary = DatosPersonajes.DESBLOQUEO[id]
	var hecho: Vector2i = DatosPersonajes.progreso(Guardado.historia, Juego.meta, id)
	var lineas: PackedStringArray = []
	match String(fila["si"]):
		"oleada", "victorias", "partidas", "fragmentos":
			lineas.append(pantalla.tr("PJ_COND_" + String(fila["si"]).to_upper()) % [hecho.y, hecho.x])
		_:
			lineas.append(pantalla.tr("PJ_COND_" + String(fila["si"]).to_upper()) % [hecho.x, hecho.y])
	if DatosPersonajes.rescatable(id):
		lineas.append(pantalla.tr("PJ_COND_RESCATE"))
	if DatosPersonajes.precio(id) > 0:
		lineas.append(pantalla.tr("PJ_COND_PRECIO") % [DatosPersonajes.precio(id), int(Juego.meta.get("datos", 0))])
	return "\n".join(lineas)


## Silueta de un sprite bloqueado: relleno gris azulado claro (DatosArte.SELECTOR_SILUETA) y contorno de 1 px del color
## de su rareza (con caché). Sin imagen legible devuelve la textura tal cual.
static var _siluetas: Dictionary = {}


static func silueta(textura: Texture2D, borde: Color) -> Texture2D:
	if textura == null:
		return null
	var clave: String = "%d:%s" % [textura.get_instance_id(), borde.to_html()]
	if _siluetas.has(clave):
		return _siluetas[clave]
	var imagen: Image = textura.get_image()
	if imagen == null or imagen.is_empty():
		_siluetas[clave] = textura
		return textura
	if imagen.is_compressed():
		imagen.decompress()
	var ancho: int = imagen.get_width()
	var alto: int = imagen.get_height()
	var salida: Image = Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	for y: int in range(alto):
		for x: int in range(ancho):
			if imagen.get_pixel(x, y).a > 0.0:
				salida.set_pixel(x, y, DatosArte.SELECTOR_SILUETA)
	_contorno(salida, borde)
	var resultado: ImageTexture = ImageTexture.create_from_image(salida)
	_siluetas[clave] = resultado
	return resultado


## Contorno de 1 px (4 vecinos) alrededor de lo opaco, dentro del lienzo.
static func _contorno(imagen: Image, color: Color) -> void:
	var ancho: int = imagen.get_width()
	var alto: int = imagen.get_height()
	var bordes: Array[Vector2i] = []
	for y: int in range(alto):
		for x: int in range(ancho):
			if imagen.get_pixel(x, y).a > 0.0:
				continue
			for paso: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var vecino: Vector2i = Vector2i(x, y) + paso
				if vecino.x >= 0 and vecino.y >= 0 and vecino.x < ancho and vecino.y < alto and imagen.get_pixelv(vecino).a > 0.5:
					bordes.append(Vector2i(x, y))
					break
	for punto: Vector2i in bordes:
		imagen.set_pixelv(punto, color)


## Icono de la lista: medallón oscuro con aro del color de la rareza y el personaje con contorno claro; bloqueado, su
## silueta y un «?».
static func medallon(textura: Texture2D, libre: bool, rareza: Color) -> Texture2D:
	if textura == null:
		return null
	var clave: String = "medallon:%d:%s:%s" % [textura.get_instance_id(), str(libre), rareza.to_html()]
	if _siluetas.has(clave):
		return _siluetas[clave]
	var imagen: Image = textura.get_image()
	if imagen == null or imagen.is_empty():
		_siluetas[clave] = textura
		return textura
	if imagen.is_compressed():
		imagen.decompress()
	imagen.convert(Image.FORMAT_RGBA8)
	var lado: int = maxi(imagen.get_width(), imagen.get_height()) + 6
	var salida: Image = Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var centro: Vector2 = Vector2(lado, lado) * 0.5
	for y: int in range(lado):
		for x: int in range(lado):
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(centro)
			if d <= lado * 0.5 - 1.0:
				salida.set_pixel(x, y, Color("#1d2540"))
			elif d <= lado * 0.5:
				salida.set_pixel(x, y, rareza)
	var figura: Image = Image.create(imagen.get_width(), imagen.get_height(), false, Image.FORMAT_RGBA8)
	for y: int in range(imagen.get_height()):
		for x: int in range(imagen.get_width()):
			var pixel: Color = imagen.get_pixel(x, y)
			if pixel.a > 0.0:
				figura.set_pixel(x, y, pixel if libre else DatosArte.SELECTOR_SILUETA)
	_contorno(figura, Color("#c3cde3") if libre else rareza)
	var origen: Vector2i = Vector2i((lado - imagen.get_width()) / 2, (lado - imagen.get_height()) / 2)
	salida.blend_rect(figura, Rect2i(Vector2i.ZERO, figura.get_size()), origen)
	if not libre:
		# «?» de 3×5 px en la esquina de abajo a la derecha.
		var signo: Array[String] = ["###", "..#", ".##", "...", ".#."]
		for j: int in range(signo.size()):
			for i: int in range(3):
				if signo[j][i] == "#":
					salida.set_pixel(lado - 6 + i, lado - 7 + j, Color.WHITE)
	var resultado: ImageTexture = ImageTexture.create_from_image(salida)
	_siluetas[clave] = resultado
	return resultado


## Panel derecho: todo lo del personaje enfocado. Arriba el escenario con la vista previa grande y, a su lado, retrato,
## nombre, mote, rareza y barras; debajo la condición (si está bloqueado, en color de aviso), el estilo, la ficha del arma
## y la habilidad (desplazable si el texto es grande), y abajo los botones.
class Ficha extends VBoxContainer:
	var pantalla: PantallaPrincipal
	var destino: StringName = &"portal"
	var clase: StringName = &""
	var vista: PanelesHub.VistaClase
	var retrato: TextureRect
	var nombre: Label
	var mote: Label
	var rareza: Label
	var estilo: Label
	var barras: Barras
	var icono_arma: TextureRect
	var arma: Label
	var icono_habilidad: TextureRect
	var habilidad: Label
	var frase: Label
	var numeros: Label
	var condicion: Label
	var boton_elegir: Button
	var boton_skins: Button

	func construir() -> void:
		add_theme_constant_override("separation", 6)
		var arriba: HBoxContainer = HBoxContainer.new()
		arriba.add_theme_constant_override("separation", 12)
		add_child(arriba)
		vista = PanelesHub.VistaClase.new()
		vista.name = &"VistaPersonaje"
		vista.custom_minimum_size = VISTA
		vista.ciclo_completo = true
		vista.escenario = true
		arriba.add_child(vista)
		var lateral: VBoxContainer = VBoxContainer.new()
		lateral.add_theme_constant_override("separation", 2)
		lateral.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		arriba.add_child(lateral)
		retrato = TextureRect.new()
		retrato.custom_minimum_size = Vector2(RETRATO, RETRATO)
		retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lateral.add_child(retrato)
		nombre = _texto(lateral, 22)
		mote = _texto(lateral)
		rareza = _texto(lateral)
		barras = Barras.new()
		barras.custom_minimum_size = Vector2(ANCHO_FICHA - VISTA.x - 12.0, 60)
		lateral.add_child(barras)
		condicion = _texto(self)
		condicion.name = &"Condicion"
		condicion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		condicion.custom_minimum_size.x = ANCHO_FICHA
		condicion.add_theme_color_override("font_color", COLOR_AVISO)
		estilo = _texto(self)
		estilo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		estilo.custom_minimum_size.x = ANCHO_FICHA
		var desplazable: ScrollContainer = ScrollContainer.new()
		desplazable.name = &"Detalle"
		desplazable.custom_minimum_size = Vector2(ANCHO_FICHA, DETALLE_ALTO)
		desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		add_child(desplazable)
		var detalle: VBoxContainer = VBoxContainer.new()
		detalle.add_theme_constant_override("separation", 6)
		detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desplazable.add_child(detalle)
		var fila_arma: HBoxContainer = _fila_icono(detalle)
		icono_arma = fila_arma.get_child(0) as TextureRect
		arma = fila_arma.get_child(1) as Label
		var fila_hab: HBoxContainer = _fila_icono(detalle)
		icono_habilidad = fila_hab.get_child(0) as TextureRect
		habilidad = fila_hab.get_child(1) as Label
		frase = _texto(detalle)
		frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		numeros = _texto(detalle)
		numeros.add_theme_color_override("font_color", Paleta.XP)
		var botones: HBoxContainer = HBoxContainer.new()
		botones.alignment = BoxContainer.ALIGNMENT_CENTER
		botones.add_theme_constant_override("separation", 12)
		add_child(botones)
		boton_elegir = pantalla._boton(pantalla.tr("SELECTOR_ELEGIR"), _pulsar_elegir, true, botones)
		boton_skins = pantalla._boton(pantalla.tr("SELECTOR_SKINS"), _pulsar_skins, true, botones)
		boton_skins.tooltip_text = pantalla.tr("SELECTOR_SKINS_NOTA")

	func _texto(padre: Control, tamano: int = 0) -> Label:
		var etiqueta: Label = Label.new()
		if tamano > 0:
			etiqueta.add_theme_font_size_override("font_size", tamano)
		padre.add_child(etiqueta)
		return etiqueta

	func _fila_icono(padre: Control) -> HBoxContainer:
		var caja: HBoxContainer = HBoxContainer.new()
		caja.add_theme_constant_override("separation", 8)
		padre.add_child(caja)
		var icono: TextureRect = TextureRect.new()
		icono.custom_minimum_size = Vector2(ICONO, ICONO)
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		caja.add_child(icono)
		var texto: Label = Label.new()
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texto.custom_minimum_size.x = ANCHO_FICHA - ICONO - 24.0
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caja.add_child(texto)
		return caja

	## Muestra el personaje `id` (lo llama el foco de cada fila).
	func mostrar(id: StringName) -> void:
		if not DatosClases.CLASES.has(id):
			return
		var cambio: bool = clase != id
		clase = id
		var libre: bool = DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, id)
		var color: Color = DatosPersonajes.color_rareza(id)
		vista.clase = id
		vista.bloqueada = not libre
		if cambio and Efectos.activados():
			Efectos.pulso_ui(vista, 1.03, 0.14)
		var cara: Texture2D = Arte.retrato(StringName("null_" + String(id)))
		retrato.texture = cara if libre else SelectorPersonaje.silueta(cara, color)
		nombre.text = pantalla.tr(DatosClases.CLASES[id]["nombre"])
		nombre.add_theme_color_override("font_color", DatosPersonajes.COLOR.get(id, Paleta.TINTA) if libre else TEXTO_BLOQUEADO)
		mote.text = pantalla.tr("SELECTOR_MOTE") % pantalla.tr(DatosPersonajes.frase(id, "MOTE"))
		rareza.text = pantalla.tr("RAREZA_PJ_" + String(DatosPersonajes.rareza(id)).to_upper()) + ("" if libre else "  ·  " + pantalla.tr("SELECTOR_BLOQUEADO"))
		rareza.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.5))
		estilo.text = pantalla.tr(DatosPersonajes.frase(id, "ESTILO"))
		barras.valores = [DatosPersonajes.barra(id, "vida"), DatosPersonajes.barra(id, "velocidad"), DatosPersonajes.barra(id, "dificultad")]
		barras.rotulos = [pantalla.tr("SELECTOR_VIDA"), pantalla.tr("SELECTOR_VELOCIDAD"), pantalla.tr("SELECTOR_DIFICULTAD")]
		barras.color = color.lerp(Color.WHITE, 0.25)
		barras.queue_redraw()
		var arma_id: StringName = DatosArmas.base_arma(id)
		var hab_id: StringName = DatosArmas.base_habilidad(id)
		icono_arma.texture = Arte.icono(arma_id, 32, "armas")
		arma.text = pantalla.tr("SELECTOR_ARMA") % pantalla.tr(PanelesHub.nombre_variante(arma_id)) + "\n" + Descripciones.texto("DESC_ARMA_" + String(arma_id).to_upper(), id)
		icono_habilidad.texture = Arte.icono_habilidad(hab_id, 32)
		habilidad.text = pantalla.tr("SELECTOR_HABILIDAD") % [pantalla.tr(PanelesHub.nombre_variante(hab_id)), Descripciones.numero(float(DatosArmas.HABILIDADES[hab_id]["enfriamiento"]))] \
			+ "\n" + Descripciones.texto("DESC_HAB_" + String(hab_id).to_upper(), id)
		frase.text = pantalla.tr("SELECTOR_MOTE") % pantalla.tr(DatosPersonajes.frase(id, "SELECCION"))
		frase.visible = libre
		numeros.text = PanelesHub.ficha_clase(pantalla, id)
		condicion.text = SelectorPersonaje.condicion(pantalla, id)
		condicion.visible = not condicion.text.is_empty()
		if libre:
			boton_elegir.text = pantalla.tr("SELECTOR_ELEGIR")
			boton_elegir.disabled = false
		else:
			var precio: int = DatosPersonajes.precio(id)
			boton_elegir.text = pantalla.tr("SELECTOR_COMPRAR") % precio if precio > 0 else pantalla.tr("SELECTOR_BLOQUEADO")
			boton_elegir.disabled = precio <= 0 or int(Juego.meta.get("datos", 0)) < precio
		boton_elegir.set_meta(&"clase", id)

	func _pulsar_elegir() -> void:
		if DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, clase):
			SelectorPersonaje.elegir(pantalla, clase, destino)
		else:
			SelectorPersonaje.comprar(pantalla, clase, destino)

	## Skins del personaje en el Armario; al cerrarlo se vuelve aquí con el mismo personaje enfocado.
	func _pulsar_skins() -> void:
		PanelesHub.volver_armario = SelectorPersonaje.abrir.bind(pantalla, destino, clase)
		PanelesHub.armario(pantalla, "estilo", clase)


## Barras de 1..BARRA_PASOS (vida, velocidad, dificultad) con su rótulo.
class Barras extends Control:
	var valores: Array = [1, 1, 1]
	var rotulos: Array = ["", "", ""]
	var color: Color = Paleta.JUGADOR

	func _draw() -> void:
		var fuente: Font = get_theme_default_font()
		var tamano: int = get_theme_default_font_size()
		var alto: float = size.y / 3.0
		for i: int in range(3):
			var y: float = i * alto
			draw_string(fuente, Vector2(0, y + alto * 0.75), String(rotulos[i]), HORIZONTAL_ALIGNMENT_LEFT, 110, tamano, Paleta.TINTA)
			for paso: int in range(DatosPersonajes.BARRA_PASOS):
				var caja: Rect2 = Rect2(Vector2(120 + paso * 26, y + 3), Vector2(22, alto - 6))
				var lleno: bool = paso < int(valores[i])
				draw_rect(caja, Color(color, 0.9) if lleno else Color(color, 0.15))
				draw_rect(caja, Color(color, 0.6), false, 1.0)
