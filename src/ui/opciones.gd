class_name PanelOpciones
extends RefCounted

## Opciones (fase 6). Raíz con secciones (sonido, pantalla, efectos, idioma, teclado, mando y borrar progreso) y una
## pantalla por sección, todas navegables con ratón, teclado y mando (Esc / B vuelve). Cada cambio se aplica y se guarda
## al instante con `Ajustes.cambiar`. El remapeo captura la siguiente tecla o botón (Esc cancela) e intercambia si hay
## conflicto, así ninguna acción se queda sin asignar.

## A dónde vuelve la raíz (menú o pausa).
static var _volver: Callable
## Mensaje de la última asignación (conflicto, cancelada...).
static var _mensaje: String = ""


static func abrir(pantalla: PantallaPrincipal, volver: Callable) -> void:
	_volver = volver
	_mensaje = ""
	raiz(pantalla)


static func raiz(pantalla: PantallaPrincipal) -> void:
	pantalla._abrir(pantalla.tr("OPCIONES"))
	pantalla._atras_panel = _volver
	pantalla._boton(pantalla.tr("OPCIONES_SONIDO"), sonido.bind(pantalla))
	pantalla._boton(pantalla.tr("OPCIONES_PANTALLA"), pantalla_seccion.bind(pantalla))
	pantalla._boton(pantalla.tr("OPCIONES_GRAFICOS"), graficos.bind(pantalla))
	pantalla._boton(pantalla.tr("OPCIONES_EFECTOS"), efectos.bind(pantalla))
	# V2.2: Accesibilidad (texto, subtítulos, daltonismo, destellos y sacudidas, velocidad y modo asistido).
	pantalla._boton(pantalla.tr("OPCIONES_ACCESIBILIDAD"), accesibilidad.bind(pantalla))
	pantalla._boton(pantalla.tr("OPCIONES_IDIOMA"), idioma.bind(pantalla))
	pantalla._boton(pantalla.tr("OPCIONES_TECLADO"), controles.bind(pantalla, DatosControles.TECLADO))
	pantalla._boton(pantalla.tr("OPCIONES_MANDO"), controles.bind(pantalla, DatosControles.MANDO))
	# V2.1: apartado pequeño «Código» (códigos secretos).
	pantalla._boton(pantalla.tr("OPCIONES_CODIGO"), codigo_secreto.bind(pantalla))
	# Borrar el progreso solo fuera de partida (desde el menú principal).
	if not is_instance_valid(pantalla.flujo):
		pantalla._boton(pantalla.tr("OPCIONES_BORRAR"), borrar.bind(pantalla, 1))
	# V2.2: carpeta del guardado y de los registros (no-op sin pantalla).
	pantalla._boton(pantalla.tr("OPCIONES_CARPETA"), func() -> void:
		Sonido.sfx(&"menu_aceptar")
		abrir_carpeta())
	pantalla._boton(pantalla.tr("VOLVER"), _volver)
	# V2.2: versión visible.
	var version: Label = Label.new()
	version.text = PanelCreditos.version()
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.5))
	version.set_meta(&"version", true)
	pantalla._caja.add_child(version)


## V2.2: abre la carpeta de datos del juego (guardado, ajustes y registros) en el explorador. Devuelve si la abrió.
static func abrir_carpeta() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	return OS.shell_show_in_file_manager(ProjectSettings.globalize_path("user://")) == OK


static func _seccion(pantalla: PantallaPrincipal, clave: String) -> void:
	pantalla._abrir(pantalla.tr(clave))
	pantalla._atras_panel = raiz.bind(pantalla)


static func _fila(pantalla: PantallaPrincipal, texto: String, padre: Container = null) -> HBoxContainer:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	(pantalla._caja if padre == null else padre).add_child(fila)
	var nombre: Label = Label.new()
	nombre.text = texto
	nombre.custom_minimum_size.x = DatosArte.OPCIONES_NOMBRE
	nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(nombre)
	return fila


## Deslizador 0-100 % de un ajuste (valor guardado 0-1) con su número al lado.
static func _deslizador(pantalla: PantallaPrincipal, texto: String, clave: String, minimo: float = 0.0, maximo: float = 1.0, al_cambiar: Callable = Callable(), padre: Container = null) -> HSlider:
	var fila: HBoxContainer = _fila(pantalla, texto, padre)
	var barra: HSlider = HSlider.new()
	barra.min_value = minimo * 100.0
	barra.max_value = maximo * 100.0
	barra.step = DatosControles.PASO_PORCENTAJE
	barra.custom_minimum_size = Vector2(DatosArte.OPCIONES_CONTROL, 28)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.focus_mode = Control.FOCUS_ALL
	barra.value = float(Ajustes.valores.get(clave, 1.0)) * 100.0
	fila.add_child(barra)
	var numero: Label = Label.new()
	numero.custom_minimum_size.x = 60
	numero.text = "%d %%" % roundi(barra.value)
	fila.add_child(numero)
	barra.value_changed.connect(func(valor: float) -> void:
		numero.text = "%d %%" % roundi(valor)
		Ajustes.cambiar(clave, valor / 100.0)
		if al_cambiar.is_valid():
			al_cambiar.call())
	_foco_inicial(pantalla, barra)
	return barra


static func _casilla(pantalla: PantallaPrincipal, texto: String, clave: String, padre: Container = null) -> CheckButton:
	var fila: HBoxContainer = _fila(pantalla, texto, padre)
	var casilla: CheckButton = CheckButton.new()
	casilla.button_pressed = bool(Ajustes.valores.get(clave, true))
	casilla.focus_mode = Control.FOCUS_ALL
	casilla.toggled.connect(func(activo: bool) -> void:
		Sonido.sfx(&"menu_aceptar")
		Ajustes.cambiar(clave, activo))
	fila.add_child(casilla)
	_foco_inicial(pantalla, casilla)
	return casilla


static func _lista(pantalla: PantallaPrincipal, texto: String, opciones: Array[String], claves_texto: Array[String], actual: String, al_elegir: Callable, padre: Container = null) -> OptionButton:
	var fila: HBoxContainer = _fila(pantalla, texto, padre)
	var lista: OptionButton = OptionButton.new()
	lista.custom_minimum_size.x = DatosArte.OPCIONES_CONTROL
	lista.focus_mode = Control.FOCUS_ALL
	for indice: int in range(opciones.size()):
		lista.add_item(pantalla.tr(claves_texto[indice]) if indice < claves_texto.size() else opciones[indice], indice)
		if opciones[indice] == actual:
			lista.select(indice)
	lista.item_selected.connect(func(indice: int) -> void:
		Sonido.sfx(&"menu_aceptar")
		al_elegir.call(opciones[indice]))
	fila.add_child(lista)
	_foco_inicial(pantalla, lista)
	return lista


static func _foco_inicial(pantalla: PantallaPrincipal, control: Control) -> void:
	var foco: Control = pantalla.get_viewport().gui_get_focus_owner()
	if foco == null or not pantalla._caja.is_ancestor_of(foco):
		control.grab_focus()


static func sonido(pantalla: PantallaPrincipal) -> void:
	_seccion(pantalla, "OPCIONES_SONIDO")
	# V2.2: maestro, música, efectos, interfaz y voces (DatosSonido.BUSES), y qué hacer al perder el foco.
	for clave: String in DatosSonido.BUSES.values():
		var prueba: StringName = DatosSonido.PRUEBA.get(clave, &"")
		_deslizador(pantalla, pantalla.tr("OPCION_" + clave.to_upper()), clave, 0.0, 1.0, func() -> void:
			if prueba != &"":
				Sonido.sfx(prueba))
	# V2.6: silenciar las voces habladas pregrabadas (el deslizador de voces las controla también).
	_casilla(pantalla, pantalla.tr("OPCION_VOCES_HABLADAS"), "voces_habladas")
	_casilla(pantalla, pantalla.tr("OPCION_SILENCIAR_FOCO"), "silenciar_foco")
	_casilla(pantalla, pantalla.tr("OPCION_PAUSA_FOCO"), "pausa_foco")
	pantalla._boton(pantalla.tr("VOLVER"), raiz.bind(pantalla))


static func pantalla_seccion(pantalla: PantallaPrincipal) -> void:
	_seccion(pantalla, "OPCIONES_PANTALLA")
	var modos: Array[String] = DatosControles.MODOS_PANTALLA.duplicate()
	var textos: Array[String] = []
	for modo: String in modos:
		textos.append("MODO_" + modo.to_upper())
	var resoluciones: Array[String] = Ajustes.resoluciones()
	# B-026: si la guardada ya no cabe en este monitor se cambia por la mayor que cabe (la lista siempre la muestra).
	var actual: String = String(Ajustes.valores.get("resolucion", "1280x720"))
	if not actual in resoluciones:
		actual = resoluciones.back()
		Ajustes.cambiar("resolucion", actual)
	# Las lambdas copian las variables locales al crearse: la lista de resoluciones se busca en un contenedor.
	var guardada: Array[OptionButton] = []
	_lista(pantalla, pantalla.tr("OPCION_MODO"), modos, textos, String(Ajustes.valores.get("modo_pantalla", "completa")), func(modo: String) -> void:
		Ajustes.cambiar("modo_pantalla", modo)
		if not guardada.is_empty() and is_instance_valid(guardada[0]):
			guardada[0].disabled = modo != "ventana")
	var vacias: Array[String] = []
	var lista_resolucion: OptionButton = _lista(pantalla, pantalla.tr("OPCION_RESOLUCION"), resoluciones, vacias, actual, func(resolucion: String) -> void: Ajustes.cambiar("resolucion", resolucion))
	lista_resolucion.disabled = String(Ajustes.valores.get("modo_pantalla", "completa")) != "ventana"
	guardada.append(lista_resolucion)
	# V2.2: brillo y gamma de la imagen (neutros = el aspecto de siempre) con un patrón de grises de referencia.
	var brillo: HSlider = _deslizador_imagen(pantalla, "OPCION_BRILLO_IMAGEN", "brillo", DatosGraficos.BRILLO_MIN, DatosGraficos.BRILLO_MAX, "%d %%", 100.0)
	var gamma: HSlider = _deslizador_imagen(pantalla, "OPCION_GAMMA", "gamma", DatosGraficos.GAMMA_MIN, DatosGraficos.GAMMA_MAX, "%.2f", 1.0)
	pantalla._caja.add_child(patron_grises())
	var ayuda: Label = Label.new()
	ayuda.text = pantalla.tr("GRAFICOS_PATRON_AYUDA")
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	ayuda.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	pantalla._caja.add_child(ayuda)
	pantalla._boton(pantalla.tr("GRAFICOS_IMAGEN_RESTABLECER"), func() -> void:
		Sonido.sfx(&"menu_aceptar")
		brillo.value = DatosGraficos.BRILLO_NEUTRO * 100.0
		gamma.value = DatosGraficos.GAMMA_NEUTRO * 100.0)
	pantalla._boton(pantalla.tr("VOLVER"), raiz.bind(pantalla))


## V2.2: deslizador de brillo o gamma (valor guardado tal cual, p. ej. 1.0) con su número en `formato`
## (multiplicado por `factor_texto`).
static func _deslizador_imagen(pantalla: PantallaPrincipal, clave_texto: String, clave: String, minimo: float, maximo: float, formato: String, factor_texto: float) -> HSlider:
	var fila: HBoxContainer = _fila(pantalla, pantalla.tr(clave_texto))
	var barra: HSlider = HSlider.new()
	barra.min_value = minimo * 100.0
	barra.max_value = maximo * 100.0
	barra.step = DatosControles.PASO_PORCENTAJE
	barra.custom_minimum_size = Vector2(DatosArte.OPCIONES_CONTROL, 28)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.focus_mode = Control.FOCUS_ALL
	barra.value = float(Ajustes.valores.get(clave, 1.0)) * 100.0
	fila.add_child(barra)
	var numero: Label = Label.new()
	numero.custom_minimum_size.x = 60
	numero.text = formato % (barra.value / 100.0 * factor_texto)
	fila.add_child(numero)
	barra.value_changed.connect(func(valor: float) -> void:
		numero.text = formato % (valor / 100.0 * factor_texto)
		Ajustes.cambiar(clave, snappedf(valor / 100.0, 0.01)))
	return barra


## V2.2: patrón de referencia para el brillo y la gamma: casillas grises de casi negro a blanco (DatosGraficos).
static func patron_grises() -> HBoxContainer:
	var patron: HBoxContainer = HBoxContainer.new()
	patron.alignment = BoxContainer.ALIGNMENT_CENTER
	patron.add_theme_constant_override("separation", 0)
	patron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for gris: float in DatosGraficos.PATRON_GRISES:
		var casilla: ColorRect = ColorRect.new()
		casilla.color = Color(gris, gris, gris)
		casilla.custom_minimum_size = DatosGraficos.PATRON_CASILLA
		casilla.mouse_filter = Control.MOUSE_FILTER_IGNORE
		patron.add_child(casilla)
	return patron


## V2.2: controles de Gráficos por ajuste (para sincronizarlos al cambiar el preset o un ajuste suelto) y avisos.
static var _graficos: Dictionary[String, Control] = {}
static var _mensaje_graficos: String = ""


## Gráficos (V2.2): preset (Bajo/Medio/Alto/Ultra; «Personalizado» al tocar un ajuste suelto) con «Detectar
## automáticamente», renderizador (se aplica al reiniciar), escala de resolución, V-Sync, límite de FPS, el detalle que
## gobiernan los presets, contador de FPS y la GPU en uso. En una lista desplazable, navegable con teclado y mando.
static func graficos(pantalla: PantallaPrincipal) -> void:
	_seccion(pantalla, "OPCIONES_GRAFICOS")
	_graficos.clear()
	var lista: VBoxContainer = _lista_desplazable(pantalla)
	_titulo_grupo(pantalla, "GRAFICOS_CALIDAD", lista)
	var presets: Array[String] = DatosGraficos.PRESETS_ORDEN.duplicate()
	presets.append(DatosGraficos.PERSONALIZADO)
	var lista_preset: OptionButton = _lista_graficos(pantalla, "OPCION_PRESET", "preset", presets, _claves("PRESET_", presets), lista)
	lista_preset.set_item_disabled(presets.size() - 1, true)
	var aviso: Label = Label.new()
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x - 40.0
	aviso.add_theme_color_override("font_color", Paleta.XP)
	aviso.text = _mensaje_graficos
	aviso.visible = not _mensaje_graficos.is_empty()
	var detectar: Button = Button.new()
	detectar.text = pantalla.tr("GRAFICOS_DETECTAR")
	detectar.focus_mode = Control.FOCUS_ALL
	detectar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	detectar.pressed.connect(func() -> void:
		Sonido.sfx(&"menu_aceptar")
		var recomendado: String = InfoGpu.preset_recomendado(InfoGpu.detectar(), RenderingServer.get_current_rendering_method())
		Ajustes.cambiar("preset", recomendado)
		_mensaje_graficos = pantalla.tr("GRAFICOS_DETECTADO") % pantalla.tr("PRESET_" + recomendado.to_upper())
		aviso.text = _mensaje_graficos
		aviso.visible = true
		_sincronizar_graficos())
	AnimacionUI.conectar_boton(detectar)
	lista.add_child(detectar)
	lista.add_child(aviso)
	# Renderizador: no se cambia en caliente (aviso y, fuera de partida, «Reiniciar ahora»).
	var reinicio: VBoxContainer = VBoxContainer.new()
	_lista_graficos(pantalla, "OPCION_RENDERIZADOR", "renderizador", DatosGraficos.RENDERIZADORES.duplicate(), _claves("RENDERIZADOR_", DatosGraficos.RENDERIZADORES), lista, func() -> void:
		reinicio.visible = not Ajustes.renderizador_vigente(String(Ajustes.valores.get("renderizador", "auto")), RenderingServer.get_current_rendering_method()))
	var aviso_reinicio: Label = Label.new()
	aviso_reinicio.text = pantalla.tr("GRAFICOS_REINICIO")
	aviso_reinicio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso_reinicio.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x - 40.0
	aviso_reinicio.add_theme_color_override("font_color", DatosArte.COLOR_AVISO_AMBAR)
	reinicio.add_child(aviso_reinicio)
	if not is_instance_valid(pantalla.flujo) and Arte.graficos():
		var reiniciar: Button = Button.new()
		reiniciar.text = pantalla.tr("GRAFICOS_REINICIAR")
		reiniciar.focus_mode = Control.FOCUS_ALL
		reiniciar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		reiniciar.pressed.connect(func() -> void: Ajustes.reiniciar_con(String(Ajustes.valores.get("renderizador", "auto"))))
		AnimacionUI.conectar_boton(reiniciar)
		reinicio.add_child(reiniciar)
	reinicio.visible = not Ajustes.renderizador_vigente(String(Ajustes.valores.get("renderizador", "auto")), RenderingServer.get_current_rendering_method())
	lista.add_child(reinicio)
	_titulo_grupo(pantalla, "GRAFICOS_IMAGEN", lista)
	var escalas: Array[String] = ["100", "67"]
	var ventana: Vector2i = DisplayServer.window_get_size() if Arte.graficos() else Vector2i(1920, 1080)
	var logico: Vector2i = Vector2i(pantalla.get_viewport().get_visible_rect().size) if pantalla.is_inside_tree() else Vector2i(1280, 720)
	var escala_textos: Array[String] = [pantalla.tr("ESCALA_NATIVA"), pantalla.tr("ESCALA_REDUCIDA") % [Ajustes.escala_real(ventana, logico), logico.x, logico.y]]
	_lista_graficos(pantalla, "OPCION_ESCALA", "escala_resolucion", escalas, escala_textos, lista)
	var vsync_opciones: Array[String] = DatosControles.MODOS_VSYNC.duplicate()
	_lista_graficos(pantalla, "OPCION_VSYNC", "vsync_modo", vsync_opciones, _claves("VSYNC_", vsync_opciones), lista)
	var fps_opciones: Array[String] = []
	var fps_textos: Array[String] = []
	for limite: int in DatosGraficos.LIMITES_FPS:
		fps_opciones.append(str(limite))
		fps_textos.append("FPS_SIN_LIMITE" if limite <= 0 else str(limite))
	_lista_graficos(pantalla, "OPCION_FPS_MAX", "fps_max", fps_opciones, fps_textos, lista)
	_titulo_grupo(pantalla, "GRAFICOS_DETALLE", lista)
	var brillo_opciones: Array[String] = DatosGraficos.BRILLO_OPCIONES.duplicate()
	_lista_graficos(pantalla, "OPCION_BRILLO", "brillo_calidad", brillo_opciones, _claves("BRILLO_", brillo_opciones), lista)
	_lista_graficos(pantalla, "OPCION_PARTICULAS", "particulas", _numeros(DatosGraficos.PARTICULAS_OPCIONES), _numeros(DatosGraficos.PARTICULAS_OPCIONES, "%d %%"), lista)
	_lista_graficos(pantalla, "OPCION_LUCES_MAX", "luces_max", _numeros(DatosGraficos.LUCES_OPCIONES), _numeros(DatosGraficos.LUCES_OPCIONES), lista)
	_lista_graficos(pantalla, "OPCION_DESTELLOS_LUZ", "destellos_luz", _numeros(DatosGraficos.DESTELLOS_OPCIONES), _numeros(DatosGraficos.DESTELLOS_OPCIONES), lista)
	var fondo_opciones: Array[String] = DatosGraficos.FONDO_OPCIONES.duplicate()
	_lista_graficos(pantalla, "OPCION_FONDO_ANIMADO", "fondo_animado", fondo_opciones, _claves("FONDO_", fondo_opciones), lista)
	_casilla_graficos(pantalla, "OPCION_ONDA", "onda", lista)
	_casilla_graficos(pantalla, "OPCION_SOMBRAS", "sombras", lista)
	_casilla(pantalla, pantalla.tr("OPCION_MOSTRAR_FPS"), "mostrar_fps", lista)
	var info_gpu: Dictionary = InfoGpu.detectar()
	var fila_gpu: HBoxContainer = _fila(pantalla, pantalla.tr("OPCION_GPU"), lista)
	var texto_gpu: Label = Label.new()
	texto_gpu.text = InfoGpu.resumen(info_gpu)
	texto_gpu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_gpu.custom_minimum_size.x = DatosArte.OPCIONES_CONTROL
	fila_gpu.add_child(texto_gpu)
	if not bool(info_gpu.get("headless", false)):
		var recomendado_texto: Label = Label.new()
		recomendado_texto.text = pantalla.tr("GRAFICOS_RECOMENDADO") % pantalla.tr("PRESET_" + InfoGpu.preset_recomendado(info_gpu, RenderingServer.get_current_rendering_method()).to_upper())
		recomendado_texto.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
		lista.add_child(recomendado_texto)
	# V2-pulido: solo si se pidió alto rendimiento (preferencia de Windows) y aun así va en la integrada.
	if InfoGpu.es_integrada(info_gpu) and InfoGpu.avisar_integrada(info_gpu, InfoGpu.pide_alto_rendimiento(InfoGpu.preferencia_windows())):
		var aviso_gpu: Label = Label.new()
		aviso_gpu.text = pantalla.tr("GPU_AVISO_INTEGRADA_PEDIDA")
		aviso_gpu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		aviso_gpu.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x - 40.0
		aviso_gpu.add_theme_color_override("font_color", DatosArte.COLOR_AVISO_AMBAR)
		lista.add_child(aviso_gpu)
	pantalla._boton(pantalla.tr("VOLVER"), func() -> void:
		_mensaje_graficos = ""
		raiz(pantalla))
	lista_preset.grab_focus()


## Claves de texto "PREFIJO_VALOR" de una lista de valores.
static func _claves(prefijo: String, valores: Array[String]) -> Array[String]:
	var salida: Array[String] = []
	for valor: String in valores:
		salida.append(prefijo + valor.to_upper())
	return salida


## Números como texto (con `formato` para mostrarlos).
static func _numeros(numeros: Array[int], formato: String = "%d") -> Array[String]:
	var salida: Array[String] = []
	for numero: int in numeros:
		salida.append(formato % numero)
	return salida


## Valor de un ajuste gráfico como texto de opción (la escala: "100" nativa, "67" reducida).
static func valor_grafico(clave: String) -> String:
	var valor: Variant = Ajustes.valores.get(clave, "")
	match clave:
		"preset":
			return String(valor) if not String(valor).is_empty() else Ajustes.deducir_preset(Ajustes.valores)
		"escala_resolucion":
			return "100" if Ajustes.escala_resolucion() >= DatosGraficos.ESCALA_NATIVA else "67"
		"vsync_modo":
			return String(valor) if not String(valor).is_empty() else ("encendido" if bool(Ajustes.valores.get("vsync", true)) else "apagado")
	if valor is int or valor is float:
		return str(int(valor))
	return str(valor)


## Desplegable de un ajuste gráfico: guarda con Ajustes.cambiar (números como int) y sincroniza el resto (preset).
static func _lista_graficos(pantalla: PantallaPrincipal, clave_texto: String, clave: String, opciones: Array[String], textos: Array[String], padre: Container, despues: Callable = Callable()) -> OptionButton:
	var numerica: bool = clave in ["fps_max", "particulas", "luces_max", "destellos_luz", "escala_resolucion"]
	var lista: OptionButton = _lista(pantalla, pantalla.tr(clave_texto), opciones, textos, valor_grafico(clave), func(valor: String) -> void:
		if clave == "preset" and valor == DatosGraficos.PERSONALIZADO:
			return
		Ajustes.cambiar(clave, valor.to_int() if numerica else valor)
		_mensaje_graficos = ""
		_sincronizar_graficos()
		if despues.is_valid():
			despues.call(), padre)
	lista.set_meta(&"opciones", opciones)
	lista.set_meta(&"clave", clave)
	_graficos[clave] = lista
	return lista


static func _casilla_graficos(pantalla: PantallaPrincipal, clave_texto: String, clave: String, padre: Container) -> CheckButton:
	var casilla: CheckButton = _casilla(pantalla, pantalla.tr(clave_texto), clave, padre)
	casilla.set_meta(&"clave", clave)
	casilla.toggled.connect(func(_activo: bool) -> void: _sincronizar_graficos())
	_graficos[clave] = casilla
	return casilla


## Deja cada control de Gráficos con el valor guardado (tras elegir un preset o tocar un ajuste suelto), sin señales.
static func _sincronizar_graficos() -> void:
	for clave: String in _graficos:
		var control: Control = _graficos[clave]
		if not is_instance_valid(control):
			continue
		if control is OptionButton:
			var opciones: Array = control.get_meta(&"opciones", [])
			var indice: int = opciones.find(valor_grafico(clave))
			if indice >= 0 and (control as OptionButton).selected != indice:
				(control as OptionButton).select(indice)
		elif control is CheckButton:
			(control as CheckButton).set_pressed_no_signal(bool(Ajustes.valores.get(clave, false)))


static func efectos(pantalla: PantallaPrincipal) -> void:
	_seccion(pantalla, "OPCIONES_EFECTOS")
	# V2.2: la sacudida y el glitch/destellos están en Accesibilidad (sin repetirlos aquí).
	_casilla(pantalla, pantalla.tr("OPCION_EFECTOS_PANTALLA"), "efectos_pantalla")
	_casilla(pantalla, pantalla.tr("OPCION_VIBRACION"), "vibracion")
	_deslizador(pantalla, pantalla.tr("OPCION_VIBRACION_FUERZA"), "vibracion_fuerza", 0.0, 1.0)
	pantalla._boton(pantalla.tr("VOLVER"), raiz.bind(pantalla))


## V2.2: Accesibilidad. Todo en una lista desplazable (cabe con el texto al 150 % y a 1280x800), navegable con teclado y
## mando. Los valores de serie dejan el juego como siempre; cada cambio se aplica al instante (Accesibilidad.aplicar).
static func accesibilidad(pantalla: PantallaPrincipal) -> void:
	_seccion(pantalla, "OPCIONES_ACCESIBILIDAD")
	var lista: VBoxContainer = _lista_desplazable(pantalla)
	_titulo_grupo(pantalla, "ACCESIBILIDAD_TEXTO", lista)
	_lista_numeros(pantalla, "OPCION_TAMANO_TEXTO", "tamano_texto", DatosAccesibilidad.TAMANOS_TEXTO, "%d %%", lista)
	_casilla(pantalla, pantalla.tr("OPCION_CONTRASTE_ALTO"), "contraste_alto", lista)
	_casilla(pantalla, pantalla.tr("OPCION_SUBTITULOS"), "subtitulos", lista)
	_lista_numeros(pantalla, "OPCION_SUBTITULOS_TAMANO", "subtitulos_tamano", DatosAccesibilidad.SUBTITULOS_TAMANOS, "%d %%", lista)
	_casilla(pantalla, pantalla.tr("OPCION_SUBTITULOS_FONDO"), "subtitulos_fondo", lista)
	_titulo_grupo(pantalla, "ACCESIBILIDAD_COLOR", lista)
	var modos: Array[String] = DatosAccesibilidad.DALTONISMO_MODOS.duplicate()
	var claves_modos: Array[String] = []
	for modo: String in modos:
		claves_modos.append("DALTONISMO_" + modo.to_upper())
	_lista(pantalla, pantalla.tr("OPCION_DALTONISMO"), modos, claves_modos, String(Ajustes.valores.get("daltonismo", "apagado")), func(valor: String) -> void: Ajustes.cambiar("daltonismo", valor), lista)
	_casilla(pantalla, pantalla.tr("OPCION_DALTONISMO_FILTRO"), "daltonismo_filtro", lista)
	_titulo_grupo(pantalla, "ACCESIBILIDAD_PANTALLA", lista)
	_casilla(pantalla, pantalla.tr("OPCION_REDUCIR_DESTELLOS"), "reducir_destellos", lista)
	_casilla(pantalla, pantalla.tr("OPCION_DESTELLOS"), "destellos", lista)
	_deslizador(pantalla, pantalla.tr("OPCION_SACUDIDA"), "sacudida", 0.0, 1.0, func() -> void: Efectos.sacudir(4.0, 0.2), lista)
	# V2.2: minimapa de la HUD (tamaño y cuándo se ve; de serie, normal y solo con la sala despejada).
	_lista(pantalla, pantalla.tr("OPCION_MINIMAPA_TAMANO"), DatosMapa.MINIMAPA_TAMANOS, _claves("MINIMAPA_TAMANO_", DatosMapa.MINIMAPA_TAMANOS),
		String(Ajustes.valores.get("minimapa_tamano", "normal")), func(valor: String) -> void: Ajustes.cambiar("minimapa_tamano", valor), lista)
	_lista(pantalla, pantalla.tr("OPCION_MINIMAPA_VISIBLE"), DatosMapa.MINIMAPA_VISIBLE, _claves("MINIMAPA_VISIBLE_", DatosMapa.MINIMAPA_VISIBLE),
		String(Ajustes.valores.get("minimapa_visible", "despejar")), func(valor: String) -> void: Ajustes.cambiar("minimapa_visible", valor), lista)
	_titulo_grupo(pantalla, "ACCESIBILIDAD_JUEGO", lista)
	_lista_numeros(pantalla, "OPCION_VELOCIDAD_JUEGO", "velocidad_juego", DatosAccesibilidad.VELOCIDADES, "%d %%", lista)
	_lista_numeros(pantalla, "OPCION_ASISTIDO_DANO", "asistido_dano", DatosAccesibilidad.ASISTIDO_DANO, "-%d %%", lista)
	_casilla(pantalla, pantalla.tr("OPCION_ASISTIDO_INVULNERABLE"), "asistido_invulnerable", lista)
	_casilla(pantalla, pantalla.tr("OPCION_ASISTIDO_APUNTADO"), "asistido_apuntado", lista)
	_casilla(pantalla, pantalla.tr("OPCION_ATAQUE_ALTERNAR"), "ataque_alternar", lista)
	# V2.2: la corrupción (controles invertidos) pasa a ser lentitud (la lee Jugador → Estados.sin_inversion).
	_casilla(pantalla, pantalla.tr("OPCION_SIN_INVERSION"), "sin_inversion", lista)
	var repetir: Button = pantalla._boton(pantalla.tr("OPCION_REPETIR_TUTORIAL_ARMAS"), func() -> void: pass, true, lista)
	repetir.pressed.connect(func() -> void:
		repetir_tutorial_armas(pantalla.persistir or Ajustes.ruta != Guardado.RUTA)
		Sonido.sfx(&"menu_aceptar")
		repetir.text = pantalla.tr("TUTORIAL_ARMAS_REPETIRA"))
	var nota: Label = Label.new()
	nota.text = pantalla.tr("ACCESIBILIDAD_NOTA")
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	nota.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	pantalla._caja.add_child(nota)
	pantalla._boton(pantalla.tr("VOLVER"), raiz.bind(pantalla))


## V2.2: el tutorial de armas vuelve a salir en la siguiente sala de combate despejada de una partida de la historia.
## Devuelve si quedó guardado (o no hacía falta guardar).
static func repetir_tutorial_armas(guardar: bool) -> bool:
	Guardado.historia["tutorial_armas"] = false
	Guardado.historia["tutorial_armas_repetir"] = true
	return not guardar or Guardado.guardar_meta(Ajustes.ruta) == OK


## Lista desplazable (con el stick derecho y siguiendo al foco) dentro de la sección abierta; devuelve su columna.
static func _lista_desplazable(pantalla: PantallaPrincipal) -> VBoxContainer:
	var desplazable: ScrollContainer = ScrollContainer.new()
	desplazable.custom_minimum_size = DatosArte.OPCIONES_LISTA
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.follow_focus = true
	DesplazadorStick.instalar(desplazable)
	pantalla._caja.add_child(desplazable)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazable.add_child(lista)
	return lista


static func _titulo_grupo(pantalla: PantallaPrincipal, clave: String, padre: Container) -> void:
	var titulo: Label = Label.new()
	titulo.text = pantalla.tr(clave)
	titulo.add_theme_color_override("font_color", Paleta.JUGADOR)
	padre.add_child(titulo)


## Desplegable de números enteros (porcentajes) guardados como int.
static func _lista_numeros(pantalla: PantallaPrincipal, clave_texto: String, clave: String, numeros: Array[int], formato: String, padre: Container) -> OptionButton:
	var opciones: Array[String] = []
	var textos: Array[String] = []
	for numero: int in numeros:
		opciones.append(str(numero))
		textos.append(formato % numero if numero != 0 else "ASISTIDO_NADA")
	return _lista(pantalla, pantalla.tr(clave_texto), opciones, textos, str(int(Ajustes.valores.get(clave, numeros[-1]))), func(valor: String) -> void: Ajustes.cambiar(clave, valor.to_int()), padre)


static func idioma(pantalla: PantallaPrincipal) -> void:
	_seccion(pantalla, "OPCIONES_IDIOMA")
	for codigo: String in DatosControles.IDIOMAS:
		var boton: Button = pantalla._boton(pantalla.tr("IDIOMA_" + codigo.to_upper()), func() -> void:
			Sonido.sfx(&"menu_aceptar")
			Ajustes.cambiar("idioma", codigo)
			# Se rehace en el idioma nuevo, con el foco en el idioma elegido.
			idioma(pantalla)
			for hijo: Node in pantalla._caja.get_children():
				if hijo is Button and hijo.has_meta(&"idioma") and String(hijo.get_meta(&"idioma")) == codigo:
					(hijo as Button).grab_focus())
		boton.set_meta(&"idioma", codigo)
		if codigo == TranslationServer.get_locale().left(2):
			boton.text = "› " + boton.text
	pantalla._boton(pantalla.tr("VOLVER"), raiz.bind(pantalla))


## Remapeo de un dispositivo: una fila por acción con su asignación (botón que captura la siguiente entrada),
## restaurar por defecto y, en el mando, iconos, zonas muertas, sensibilidad, gatillos, auto-apuntado, vibración y luz.
static func controles(pantalla: PantallaPrincipal, disp: StringName, foco_accion: StringName = &"") -> void:
	_seccion(pantalla, "OPCIONES_TECLADO" if disp == DatosControles.TECLADO else "OPCIONES_MANDO")
	var desplazable: ScrollContainer = ScrollContainer.new()
	desplazable.custom_minimum_size = DatosArte.OPCIONES_LISTA
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.follow_focus = true
	DesplazadorStick.instalar(desplazable)
	pantalla._caja.add_child(desplazable)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desplazable.add_child(lista)
	if disp == DatosControles.MANDO:
		# V2.5: diagnóstico en vivo del mando (PruebaMando), lo primero de la lista.
		pantalla._boton(pantalla.tr("PRUEBA_MANDO"), PruebaMando.abrir.bind(pantalla), true, lista)
		var modos_iconos: Array[String] = DatosControles.ICONOS_MANDO_MODOS.duplicate()
		var claves_iconos: Array[String] = []
		for modo_ic: String in modos_iconos:
			claves_iconos.append("ICONOS_MANDO_" + modo_ic.to_upper())
		_lista(pantalla, pantalla.tr("OPCION_ICONOS_MANDO"), modos_iconos, claves_iconos, String(Ajustes.valores.get("iconos_mando", "auto")), func(valor: String) -> void:
			Ajustes.cambiar("iconos_mando", valor)
			if is_instance_valid(pantalla._caja):
				controles(pantalla, disp, foco_accion), lista)
		_deslizador(pantalla, pantalla.tr("OPCION_ZONA_MUERTA_IZQ"), "zona_muerta", DatosControles.ZONA_MUERTA_MIN, DatosControles.ZONA_MUERTA_MAX, Callable(), lista)
		_deslizador(pantalla, pantalla.tr("OPCION_ZONA_MUERTA_DER"), "zona_muerta_der", DatosControles.ZONA_MUERTA_MIN, DatosControles.ZONA_MUERTA_MAX, Callable(), lista)
		_deslizador(pantalla, pantalla.tr("OPCION_SENSIBILIDAD"), "sensibilidad", DatosControles.SENSIBILIDAD_MIN, DatosControles.SENSIBILIDAD_MAX, Callable(), lista)
		# V2.2: apuntado con el stick derecho: sensibilidad e inversión de ejes.
		_deslizador(pantalla, pantalla.tr("OPCION_SENSIBILIDAD_APUNTADO"), "sensibilidad_apuntado", DatosControles.SENSIBILIDAD_APUNTADO_MIN, DatosControles.SENSIBILIDAD_APUNTADO_MAX, Callable(), lista)
		_casilla(pantalla, pantalla.tr("OPCION_INVERTIR_X"), "invertir_x", lista)
		_casilla(pantalla, pantalla.tr("OPCION_INVERTIR_Y"), "invertir_y", lista)
		_deslizador(pantalla, pantalla.tr("OPCION_UMBRAL_GATILLO"), "umbral_gatillo", DatosControles.UMBRAL_GATILLO_MIN, DatosControles.UMBRAL_GATILLO_MAX, Callable(), lista)
		_casilla(pantalla, pantalla.tr("OPCION_AUTO_APUNTADO"), "auto_apuntado", lista)
		_casilla(pantalla, pantalla.tr("OPCION_AYUDA_APUNTADO"), "ayuda_apuntado", lista)
		_deslizador(pantalla, pantalla.tr("OPCION_VIBRACION_FUERZA"), "vibracion_fuerza", 0.0, 1.0, Callable(), lista)
		_casilla(pantalla, pantalla.tr("OPCION_LUZ_MANDO"), "luz_mando", lista)
	var acciones: Array[StringName] = DatosControles.ACCIONES.duplicate()
	var fam: StringName = DatosControles.TIPO_TECLADO if disp == DatosControles.TECLADO else TipoMando.familia_iconos(ControlHumano.tipo_mando)
	if disp == DatosControles.MANDO:
		acciones.append_array(DatosControles.ACCIONES_MANDO)
	for accion: StringName in acciones:
		var fila: HBoxContainer = _fila(pantalla, pantalla.tr(DatosControles.NOMBRES[accion]), lista)
		var icono_info: Dictionary = Controles.icono_de(accion, fam, 32)
		var boton: Button = Button.new()
		boton.text = Ajustes.nombre_asignacion(accion, disp)
		if icono_info["textura"] != null and String(icono_info["letra"]).is_empty():
			boton.icon = icono_info["textura"] as Texture2D
		boton.custom_minimum_size.x = DatosArte.OPCIONES_CONTROL
		boton.set_meta(&"accion", accion)
		fila.add_child(boton)
		boton.pressed.connect(capturar.bind(pantalla, accion, disp, boton))
		AnimacionUI.conectar_boton(boton)
		if foco_accion == accion or (foco_accion == &"" and disp == DatosControles.TECLADO and accion == acciones[0]):
			boton.set_meta(&"silencio_foco", true)
			boton.grab_focus()
			boton.remove_meta(&"silencio_foco")
	var aviso: Label = Label.new()
	aviso.text = _mensaje if not _mensaje.is_empty() else pantalla.tr("REMAP_AYUDA")
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	aviso.add_theme_color_override("font_color", Paleta.XP if not _mensaje.is_empty() else Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	pantalla._caja.add_child(aviso)
	pantalla._boton(pantalla.tr("REMAP_RESTAURAR"), func() -> void:
		Ajustes.restaurar()
		_mensaje = pantalla.tr("REMAP_RESTAURADO")
		Sonido.sfx(&"menu_aceptar")
		controles(pantalla, disp))
	pantalla._boton(pantalla.tr("VOLVER"), func() -> void:
		_mensaje = ""
		raiz(pantalla))


## Espera la siguiente tecla, clic o botón para la acción (Esc cancela; se cancela sola tras unos segundos).
static func capturar(pantalla: PantallaPrincipal, accion: StringName, disp: StringName, boton: Button) -> Captura:
	boton.text = pantalla.tr("REMAP_PULSA_TECLA" if disp == DatosControles.TECLADO else "REMAP_PULSA_BOTON")
	var captura: Captura = Captura.new()
	captura.dispositivo = disp
	captura.listo.connect(func(evento: InputEvent) -> void:
		if evento == null:
			_mensaje = pantalla.tr("REMAP_CANCELADO")
		else:
			var resultado: Dictionary = Ajustes.asignar(accion, evento)
			if resultado["ok"] and resultado["conflicto"] != &"":
				_mensaje = pantalla.tr("REMAP_INTERCAMBIO") % [pantalla.tr(DatosControles.NOMBRES[accion]), pantalla.tr(DatosControles.NOMBRES[resultado["conflicto"]])]
			elif resultado["ok"]:
				_mensaje = pantalla.tr("REMAP_HECHO") % [pantalla.tr(DatosControles.NOMBRES[accion]), Ajustes.nombre_evento(evento)]
			else:
				_mensaje = pantalla.tr("REMAP_NO_VALE")
			Sonido.sfx(&"menu_aceptar" if resultado["ok"] else &"compra_denegada")
		if is_instance_valid(pantalla._caja):
			controles(pantalla, disp, accion), CONNECT_DEFERRED)
	pantalla._interfaz.add_child(captura)
	return captura


## Borrar progreso con doble confirmación (el foco empieza en Cancelar). Deja una copia .bak del guardado.
static func borrar(pantalla: PantallaPrincipal, paso: int) -> void:
	_seccion(pantalla, "OPCIONES_BORRAR")
	var texto: Label = Label.new()
	texto.text = pantalla.tr("BORRAR_CONFIRMAR_1" if paso == 1 else "BORRAR_CONFIRMAR_2")
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.x = 480
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.add_theme_color_override("font_color", Paleta.ENEMIGO if paso == 2 else Paleta.TINTA)
	pantalla._caja.add_child(texto)
	pantalla._boton(pantalla.tr("CANCELAR"), raiz.bind(pantalla))
	if paso == 1:
		pantalla._boton(pantalla.tr("BORRAR_SI"), borrar.bind(pantalla, 2))
	else:
		pantalla._boton(pantalla.tr("BORRAR_DEFINITIVO"), func() -> void:
			var resultado: Error = Guardado.borrar_progreso(Ajustes.ruta) if pantalla.persistir or Ajustes.ruta != Guardado.RUTA else OK
			Sonido.sfx(&"glitch")
			pantalla._abrir(pantalla.tr("OPCIONES_BORRAR"))
			var hecho: Label = Label.new()
			hecho.text = pantalla.tr("BORRAR_HECHO" if resultado == OK else "BORRAR_FALLO")
			hecho.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pantalla._caja.add_child(hecho)
			pantalla._boton(pantalla.tr("VOLVER_MENU"), pantalla._menu)
			pantalla._atras_panel = pantalla._menu)


## V2.1: apartado «Código» (pequeño): un campo de texto para el teclado y, para el mando, un teclado en pantalla. Un código
## correcto deja pendiente la próxima partida (ModoPrueba) y lanza la cinemática de activación; uno incorrecto avisa con
## amabilidad (un pequeño glitch y nada más: sin castigo).
static var _mensaje_codigo: String = ""
static var _mensaje_codigo_bueno: bool = false


static func codigo_secreto(pantalla: PantallaPrincipal) -> void:
	# V2.2: dentro de una partida (no en el hub) es el mismo apartado que Pausa → «Código»: el modo prueba en vivo.
	if is_instance_valid(pantalla.flujo) and ModoPrueba.en_vivo_disponible(pantalla.flujo):
		PanelPausa.codigo_vivo(pantalla, raiz.bind(pantalla))
		return
	_seccion(pantalla, "OPCIONES_CODIGO")
	var ayuda: Label = Label.new()
	ayuda.text = pantalla.tr("CODIGO_AYUDA")
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	ayuda.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	pantalla._caja.add_child(ayuda)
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
	aviso.add_theme_color_override("font_color", Paleta.XP if _mensaje_codigo_bueno else DatosCodigos.HUD_COLOR)
	pantalla._caja.add_child(aviso)
	teclado.cambiado.connect(func(nuevo: String) -> void:
		campo.text = nuevo
		campo.caret_column = nuevo.length())
	campo.text_changed.connect(teclado.poner_texto)
	var enviar: Callable = _enviar_codigo.bind(pantalla, campo, aviso)
	campo.text_submitted.connect(enviar)
	teclado.enviado.connect(enviar)
	pantalla._boton(pantalla.tr("CODIGO_ENVIAR"), func() -> void: enviar.call(campo.text))
	pantalla._boton(pantalla.tr("VOLVER"), func() -> void:
		_mensaje_codigo = ""
		raiz(pantalla))
	# Con mando el foco empieza en el teclado en pantalla (la cruceta lo recorre); con teclado, en el campo.
	if ControlHumano.mando_activo:
		teclado.foco_inicial()


static func _enviar_codigo(texto: String, pantalla: PantallaPrincipal, campo: LineEdit, aviso: Label) -> void:
	var resultado: StringName = ModoPrueba.intentar(texto, Ajustes.ruta, Ajustes.persistir)
	_mensaje_codigo_bueno = resultado in [&"ok", &"ya_activo"]
	match resultado:
		&"ok":
			_mensaje_codigo = pantalla.tr("CODIGO_ACTIVADO")
			Sonido.sfx(&"menu_aceptar")
			var cine: CineRoot = CineRoot.reproducir(pantalla)
			cine.terminada.connect(func(_saltada: bool) -> void:
				if is_instance_valid(pantalla._caja):
					codigo_secreto(pantalla), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
			return
		&"ya_activo":
			_mensaje_codigo = pantalla.tr("CODIGO_YA_ACTIVO")
			Sonido.sfx(&"menu_aceptar")
		&"en_curso":
			_mensaje_codigo = pantalla.tr("CODIGO_EN_CURSO")
			Sonido.sfx(&"compra_denegada")
		&"error":
			_mensaje_codigo = pantalla.tr("CODIGO_ERROR")
			Sonido.sfx(&"compra_denegada")
		_:
			_mensaje_codigo = pantalla.tr("CODIGO_INCORRECTO")
			Sonido.sfx(&"compra_denegada")
			Efectos.glitch(0.8, 0.18)
			Efectos.temblar_ui(campo)
			campo.clear()
			campo.text_changed.emit("")
	aviso.text = _mensaje_codigo
	aviso.add_theme_color_override("font_color", Paleta.XP if _mensaje_codigo_bueno else DatosCodigos.HUD_COLOR)


## Nodo que captura la siguiente entrada del dispositivo y emite `listo(evento)` (null = cancelada).
class Captura extends Node:
	signal listo(evento: InputEvent)
	var dispositivo: StringName = DatosControles.TECLADO
	var _restante: float = DatosControles.CAPTURA_SEGUNDOS
	var _hecho: bool = false

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		# V2.2: mientras se espera la tecla, el stick izquierdo no mueve el foco del menú.
		add_to_group(NavegadorStick.GRUPO_BLOQUEO)

	func _process(delta: float) -> void:
		_restante -= delta
		if _restante <= 0.0:
			terminar(null)

	func _input(evento: InputEvent) -> void:
		if _hecho:
			return
		var elegido: InputEvent = filtrar(evento)
		if evento is InputEventKey and evento.is_pressed() and not evento.is_echo() and es_escape(evento as InputEventKey):
			get_viewport().set_input_as_handled()
			terminar(null)
			return
		if elegido != null:
			get_viewport().set_input_as_handled()
			terminar(elegido)
		elif evento is InputEventKey or evento is InputEventMouseButton or evento is InputEventJoypadButton:
			# Nada más llega a los menús mientras se espera la tecla.
			get_viewport().set_input_as_handled()

	## Evento limpio que vale para el dispositivo (tecla o clic en teclado; botón o eje inclinado en el mando), o null.
	func filtrar(evento: InputEvent) -> InputEvent:
		if not evento.is_pressed() or evento.is_echo():
			if not evento is InputEventJoypadMotion:
				return null
		if dispositivo == DatosControles.TECLADO:
			if evento is InputEventKey:
				# B-026: sin código físico se usa el lógico; sin ninguno (KEY_NONE) o con Esc no vale.
				var codigo: Key = Ajustes.codigo_tecla(evento as InputEventKey)
				if codigo == KEY_NONE or es_escape(evento as InputEventKey):
					return null
				var tecla: InputEventKey = InputEventKey.new()
				tecla.physical_keycode = codigo
				return tecla
			if evento is InputEventMouseButton and (evento as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
				var raton: InputEventMouseButton = InputEventMouseButton.new()
				raton.button_index = (evento as InputEventMouseButton).button_index
				return raton
			return null
		if evento is InputEventJoypadButton:
			var boton_idx: int = (evento as InputEventJoypadButton).button_index
			if boton_idx == JOY_BUTTON_GUIDE:
				return null
			var boton: InputEventJoypadButton = InputEventJoypadButton.new()
			boton.button_index = boton_idx as JoyButton
			return boton
		if evento is InputEventJoypadMotion and absf((evento as InputEventJoypadMotion).axis_value) >= DatosControles.UMBRAL_EJE:
			var eje: InputEventJoypadMotion = InputEventJoypadMotion.new()
			eje.axis = (evento as InputEventJoypadMotion).axis
			eje.axis_value = signf((evento as InputEventJoypadMotion).axis_value)
			return eje
		return null

	## Esc cancela la captura, venga como tecla física o como lógica.
	static func es_escape(tecla: InputEventKey) -> bool:
		return tecla.physical_keycode == KEY_ESCAPE or tecla.keycode == KEY_ESCAPE

	func terminar(evento: InputEvent) -> void:
		if _hecho:
			return
		_hecho = true
		listo.emit(evento)
		queue_free()
