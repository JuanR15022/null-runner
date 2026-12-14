extends Node

## Ajustes (fase 6): volumen por bus, modo de ventana, resolución, V-Sync, sacudida, glitch/destellos, idioma, vibración,
## zona muerta y sensibilidad del stick, y remapeo de teclas y botones del mando. Cada cambio se aplica y se guarda al
## instante (`cambiar`). Las asignaciones guardadas van en `valores["teclas"]` como {acción: {"teclado": "k:65", "mando": "jb:0"}}.

## Se emite tras cambiar un ajuste (el idioma rehace los textos de la pantalla abierta).
signal cambiado(clave: String)

var valores: Dictionary
## Archivo donde se guardan (las pruebas usan otro) y si se guardan.
var ruta: String = Guardado.RUTA
var persistir: bool = true
## Asignaciones por defecto (las de project.godot): {acción: {"teclado": ["k:65"], "mando": ["ja:0:-1", ...]}}.
var _defecto: Dictionary = {}


func _ready() -> void:
	valores = Guardado.ajustes_iniciales
	descartar_tipos_invalidos(valores)
	# V2.2 (gráficos): ¿primer arranque? (ni guardado ni archivo de ajustes): decide si se detecta el preset por la GPU.
	var primer_arranque: bool = not FileAccess.file_exists(ruta) and not FileAccess.file_exists(ruta_ajustes())
	# V2.2: los ajustes de esta máquina viven en user://ajustes.json (fuera de la nube); si aún no existe, se migran
	# desde el guardado. En --bot y --perf, los de serie (no se lee ni se escribe nada).
	if not ("--bot" in OS.get_cmdline_user_args() or "--perf" in OS.get_cmdline_user_args()):
		cargar_archivo()
	_cargar_traducciones()
	_guardar_defectos()
	# Archivos anteriores a la fase 6: solo tenían pantalla_completa.
	if not bool(valores.get("pantalla_completa", true)) and String(valores.get("modo_pantalla", "completa")) == "completa":
		valores["modo_pantalla"] = "ventana"
	if not valores.has("vsync_modo"):
		valores["vsync_modo"] = "encendido" if bool(valores.get("vsync", true)) else "apagado"
	_preparar_graficos(primer_arranque)
	var idioma: String = String(valores.get("idioma", "es"))
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--idioma="):
			idioma = argumento.get_slice("=", 1)
	TranslationServer.set_locale(idioma if idioma in DatosControles.IDIOMAS else "es")
	aplicar_teclas()
	# Con --windowed, --perf o --bot manda la línea de órdenes: no se fuerza el modo de ventana guardado (B-026).
	aplicar(not omitir_ventana(OS.get_cmdline_args(), OS.get_cmdline_user_args()))
	print(InfoGpu.linea_log(InfoGpu.detectar()))


## ¿Hay que dejar la ventana como la pidió la línea de órdenes? (--windowed / -w del motor, o los modos --perf y --bot).
static func omitir_ventana(motor: PackedStringArray, usuario: PackedStringArray) -> bool:
	return "--windowed" in motor or "-w" in motor or "--perf" in usuario or "--bot" in usuario


func _cargar_traducciones() -> void:
	for idioma: String in ["es", "en"]:
		if not ResourceLoader.exists("res://i18n/textos.%s.translation" % idioma):
			printerr("Falta la traducción ", idioma, ". Ejecuta Godot con --headless --import.")


## Aplica volúmenes, zona muerta, límite de FPS y, con `con_ventana`, el V-Sync, el modo de ventana y la resolución.
func aplicar(con_ventana: bool = true) -> void:
	# V2.2: cinco buses (maestro, música, efectos, interfaz y voces; DatosSonido.BUSES).
	for bus: StringName in DatosSonido.BUSES:
		var indice: int = AudioServer.get_bus_index(bus)
		if indice < 0:
			AudioServer.add_bus()
			indice = AudioServer.bus_count - 1
			AudioServer.set_bus_name(indice, bus)
			if bus != DatosSonido.BUS_MAESTRO:
				AudioServer.set_bus_send(indice, DatosSonido.BUS_MAESTRO)
		var volumen: float = clampf(float(valores.get(DatosSonido.BUSES[bus], 1.0)), 0.0, 1.0)
		AudioServer.set_bus_volume_linear(indice, volumen)
	# V2.2: Accesibilidad (texto, contraste, filtro de daltonismo, velocidad de juego); con los valores de serie no cambia nada.
	Accesibilidad.aplicar()
	var zm_izq: float = clampf(float(valores.get("zona_muerta", 0.25)), DatosControles.ZONA_MUERTA_MIN, DatosControles.ZONA_MUERTA_MAX)
	var zm_der: float = clampf(float(valores.get("zona_muerta_der", 0.25)), DatosControles.ZONA_MUERTA_MIN, DatosControles.ZONA_MUERTA_MAX)
	for accion: StringName in [&"mover_izq", &"mover_der", &"mover_arriba", &"mover_abajo"]:
		if InputMap.has_action(accion):
			InputMap.action_set_deadzone(accion, zm_izq)
	for accion: StringName in [&"apuntar_izq", &"apuntar_der", &"apuntar_arriba", &"apuntar_abajo"]:
		if InputMap.has_action(accion):
			InputMap.action_set_deadzone(accion, zm_der)
	Engine.max_fps = maxi(0, int(valores.get("fps_max", 0)))
	aplicar_graficos()
	var modo: String = String(valores.get("modo_pantalla", "completa"))
	valores["pantalla_completa"] = modo == "completa"
	if DisplayServer.get_name() == "headless" or not con_ventana:
		return
	var vsync_modo: String = String(valores.get("vsync_modo", "encendido" if bool(valores.get("vsync", true)) else "apagado"))
	DisplayServer.window_set_vsync_mode(modo_vsync_de(vsync_modo))
	if modo == "completa":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var pantalla: int = DisplayServer.window_get_current_screen()
	if modo == "sin_bordes":
		# Ventana sin bordes del tamaño del monitor (cambia de programa sin el parpadeo de la pantalla completa).
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_size(DisplayServer.screen_get_size(pantalla))
		DisplayServer.window_set_position(DisplayServer.screen_get_position(pantalla))
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	# B-026: la ventana (con su barra de título) cabe siempre en el área útil del monitor; si la resolución guardada ya
	# no cabe (monitor más pequeño), se cambia por la mayor que sí cabe y se guarda así.
	var area: Rect2i = DisplayServer.screen_get_usable_rect(pantalla)
	var decoracion: Vector2i = decoracion_ventana()
	valores["resolucion"] = resolucion_valida(String(valores["resolucion"]), area.size - decoracion)
	var marco: Rect2i = encajar_ventana(resolucion_de(String(valores["resolucion"])), area, decoracion)
	DisplayServer.window_set_size(marco.size)
	DisplayServer.window_set_position(marco.position)


## Bordes y barra de título de la ventana (lo que mide de más con decoraciones), con un mínimo por si aún no se conocen.
static func decoracion_ventana() -> Vector2i:
	var medida: Vector2i = DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	return Vector2i(maxi(medida.x, DatosControles.VENTANA_DECORACION.x), maxi(medida.y, DatosControles.VENTANA_DECORACION.y))


## Tamaño y posición del área de cliente de una ventana de `tamano` dentro de `area` (área útil del monitor): el
## tamaño se recorta para que quepa con su decoración y la ventana se centra sin salirse (la barra de título a la vista).
static func encajar_ventana(tamano: Vector2i, area: Rect2i, decoracion: Vector2i) -> Rect2i:
	var cliente: Vector2i = Vector2i(clampi(tamano.x, 1, maxi(1, area.size.x - decoracion.x)), clampi(tamano.y, 1, maxi(1, area.size.y - decoracion.y)))
	var total: Vector2i = cliente + decoracion
	var esquina: Vector2i = area.position + Vector2i(Vector2(area.size - total) * 0.5)
	esquina = Vector2i(maxi(esquina.x, area.position.x), maxi(esquina.y, area.position.y))
	var borde: int = int(decoracion.x * 0.5)
	return Rect2i(esquina + Vector2i(borde, decoracion.y - borde), cliente)


## La resolución guardada si cabe en `maximo`; si no, la mayor de la lista que cabe.
static func resolucion_valida(guardada: String, maximo: Vector2i) -> String:
	var lista: Array[String] = resoluciones_para(maximo)
	return guardada if guardada in lista else lista.back()


static func resolucion_de(texto: String) -> Vector2i:
	var partes: PackedStringArray = texto.split("x")
	if partes.size() == 2 and partes[0].to_int() > 0 and partes[1].to_int() > 0:
		return Vector2i(partes[0].to_int(), partes[1].to_int())
	return Vector2i.ZERO


## Resoluciones de ventana válidas para el monitor actual: caben, con la barra de título, en su área útil (sin pantalla: todas).
static func resoluciones() -> Array[String]:
	var maximo: Vector2i = Vector2i(100000, 100000)
	if DisplayServer.get_name() != "headless":
		maximo = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size - decoracion_ventana()
	return resoluciones_para(maximo)


## Resoluciones de DatosControles.RESOLUCIONES que caben en `maximo` (si no cabe ninguna, 1280x720).
static func resoluciones_para(maximo: Vector2i) -> Array[String]:
	var lista: Array[String] = []
	for opcion: Vector2i in DatosControles.RESOLUCIONES:
		if opcion.x <= maximo.x and opcion.y <= maximo.y:
			lista.append("%dx%d" % [opcion.x, opcion.y])
	if lista.is_empty():
		lista.append("1280x720")
	return lista


func guardar() -> Error:
	aplicar()
	if not persistir:
		return OK
	# V2.2: primero el archivo propio de los ajustes; el guardado conserva su copia (esquema y versiones anteriores).
	var propio: Error = escribir_archivo()
	var datos: Dictionary = Guardado.leer(ruta)
	datos["ajustes"] = valores
	var resultado: Error = Guardado.escribir(datos, ruta)
	return resultado if resultado != OK else propio


# --- V2.2: archivo propio de ajustes (user://ajustes.json) ---

const RUTA_AJUSTES: String = "user://ajustes.json"
const VERSION_AJUSTES: int = 1
## Claves que no están en el esquema del guardado (Guardado.nuevo()["ajustes"]) y su tipo: al leerlas también se comprueba.
const TIPOS_FUERA_ESQUEMA: Dictionary[String, int] = {"preset": TYPE_STRING, "minimapa_tamano": TYPE_STRING, "minimapa_visible": TYPE_STRING}
## Las pruebas lo cambian para no tocar el archivo real. Vacío: el de serie solo si `ruta` es el guardado real.
var archivo_ajustes: String = ""


## Archivo de ajustes de esta máquina ("" = ninguno: las pruebas con otro guardado no crean archivos sueltos).
func ruta_ajustes() -> String:
	if not archivo_ajustes.is_empty():
		return archivo_ajustes
	return RUTA_AJUSTES if ruta == Guardado.RUTA else ""


## Lee el archivo propio (o su .bak) sobre los valores actuales: cada clave conocida con su tipo; lo que falte o no
## valga se queda como está (que es lo del guardado: así se migra). Si no había archivo, lo crea. Devuelve si lo leyó.
func cargar_archivo() -> bool:
	var destino: String = ruta_ajustes()
	if destino.is_empty():
		return false
	var leidos: Dictionary = leer_archivo(destino)
	if leidos.is_empty():
		leidos = leer_archivo(destino + ".bak")
	if leidos.is_empty():
		if persistir:
			escribir_archivo()
		return false
	var esquema: Dictionary = Guardado.nuevo()["ajustes"]
	for clave: String in leidos:
		var valor: Variant = leidos[clave]
		if esquema.has(clave):
			var tipo: int = typeof(esquema[clave])
			var numero: bool = (tipo == TYPE_INT or tipo == TYPE_FLOAT) and (valor is int or valor is float) and is_finite(float(valor))
			if not numero and typeof(valor) != tipo:
				continue
		elif TIPOS_FUERA_ESQUEMA.has(clave) and typeof(valor) != TIPOS_FUERA_ESQUEMA[clave]:
			# B-051: fuera del esquema no había comprobación y un «preset» numérico rompía el arranque.
			continue
		valores[clave] = valor
	Guardado._normalizar_ajustes(valores)
	return true


## B-051: quita de `vals` las claves de fuera del esquema que no traen su tipo (los ajustes que vienen dentro del guardado
## no pasan por la comprobación de cargar_archivo); quien las lee usa entonces su valor de serie.
static func descartar_tipos_invalidos(vals: Dictionary) -> void:
	for clave: String in TIPOS_FUERA_ESQUEMA:
		if vals.has(clave) and typeof(vals[clave]) != TIPOS_FUERA_ESQUEMA[clave]:
			vals.erase(clave)


## Ajustes de un archivo propio ({} si no hay o no se puede leer).
static func leer_archivo(destino: String) -> Dictionary:
	if not FileAccess.file_exists(destino):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(destino)) != OK or not json.data is Dictionary:
		return {}
	var ajustes: Variant = (json.data as Dictionary).get("ajustes")
	return ajustes if ajustes is Dictionary else {}


## Escritura atómica: .tmp, copia .bak del anterior y renombrado (como Guardado). OK si no hay archivo propio.
func escribir_archivo() -> Error:
	var destino: String = ruta_ajustes()
	if destino.is_empty():
		return OK
	var temporal: String = destino + ".tmp"
	var archivo: FileAccess = FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		return FileAccess.get_open_error()
	archivo.store_string(JSON.stringify({"version": VERSION_AJUSTES, "ajustes": valores}, "", true, true))
	archivo.flush()
	var resultado: Error = archivo.get_error()
	archivo.close()
	if resultado != OK:
		DirAccess.remove_absolute(temporal)
		return resultado
	if FileAccess.file_exists(destino):
		DirAccess.copy_absolute(destino, destino + ".bak")
	resultado = DirAccess.rename_absolute(temporal, destino)
	if resultado != OK and FileAccess.file_exists(destino):
		DirAccess.remove_absolute(temporal)
	return resultado


## Cambia un ajuste, lo aplica y lo guarda al instante.
func cambiar(clave: String, valor: Variant) -> Error:
	valores[clave] = valor
	if clave == "vsync":
		valores["vsync_modo"] = "encendido" if bool(valor) else "apagado"
	elif clave == "vsync_modo":
		valores["vsync"] = String(valor) != "apagado"
	elif clave == "idioma":
		TranslationServer.set_locale(String(valor) if String(valor) in DatosControles.IDIOMAS else "es")
	elif clave == "preset":
		# V2.2: elegir un preset pone todos sus valores; «personalizado» no cambia nada.
		if not poner_preset(valores, String(valor)):
			valores["preset"] = deducir_preset(valores)
	elif clave in DatosGraficos.CLAVES_PRESET:
		# V2.2: un ajuste suelto deja el preset que coincida o «Personalizado».
		valores["preset"] = deducir_preset(valores)
	var resultado: Error = guardar()
	cambiado.emit(clave)
	if clave == "preset":
		# El brillo (glow) del entorno lo reaplica quien escucha «brillo_calidad» (PantallaPrincipal).
		cambiado.emit("brillo_calidad")
	return resultado


static func modo_vsync_de(nombre: String) -> DisplayServer.VSyncMode:
	match nombre:
		"apagado":
			return DisplayServer.VSYNC_DISABLED
		"adaptativo":
			return DisplayServer.VSYNC_ADAPTIVE
		"mailbox":
			return DisplayServer.VSYNC_MAILBOX
		_:
			return DisplayServer.VSYNC_ENABLED


func luces_maximas() -> int:
	return clampi(int(valores.get("luces_max", DatosArte.LUCES_MAX)), 1, 200)


func escala_particulas() -> float:
	return clampf(float(valores.get("particulas", 100)) / 100.0, 0.1, 1.0)


# --- V2.2 · Gráficos: presets, escala de resolución, brillo/gamma y renderizador ---

## Destellos de luz breves vivos a la vez (0 = ninguno).
func destellos_maximos() -> int:
	return clampi(int(valores.get("destellos_luz", DatosArte.DESTELLOS_MAX)), 0, 64)


## Escala de resolución en % (50–100; 100 = nativa).
func escala_resolucion() -> int:
	return clampi(int(valores.get("escala_resolucion", DatosGraficos.ESCALA_NATIVA)), DatosGraficos.ESCALA_MIN, DatosGraficos.ESCALA_NATIVA)


## Brillo y gamma de la imagen final (1 = neutro).
func brillo_imagen() -> float:
	return clampf(float(valores.get("brillo", DatosGraficos.BRILLO_NEUTRO)), DatosGraficos.BRILLO_MIN, DatosGraficos.BRILLO_MAX)


func gamma_imagen() -> float:
	return clampf(float(valores.get("gamma", DatosGraficos.GAMMA_NEUTRO)), DatosGraficos.GAMMA_MIN, DatosGraficos.GAMMA_MAX)


## Arranque: preset (primer arranque con pantalla → el recomendado para la GPU, guardado en el archivo de ajustes;
## ajustes de antes sin preset → el que coincide o «Personalizado», sin tocar nada) y, si hace falta, relanzar con el
## renderizador de compatibilidad.
func _preparar_graficos(primer_arranque: bool) -> void:
	var usuario: PackedStringArray = OS.get_cmdline_user_args()
	var detectar: bool = primer_arranque and Arte.graficos() and not ("--bot" in usuario or "--perf" in usuario)
	var tenia: bool = valores.has("preset")
	var metodo: String = RenderingServer.get_current_rendering_method()
	var elegido: String = preparar_preset(valores, detectar, InfoGpu.preset_recomendado(InfoGpu.detectar(), metodo))
	if detectar and not tenia:
		print("Gráficos: preset «%s» elegido para esta GPU (Opciones > Gráficos)." % elegido)
		if persistir:
			escribir_archivo()
	var relanzar: PackedStringArray = argumentos_relanzar(String(valores.get("renderizador", DatosGraficos.RENDERIZADOR_DEFECTO)),
		metodo, OS.get_cmdline_args(), usuario, not Arte.graficos(), OS.has_feature("template"))
	if not relanzar.is_empty():
		print("Gráficos: se reinicia con el renderizador de compatibilidad (OpenGL 3.3).")
		OS.set_restart_on_exit(true, relanzar)
		get_tree().quit.call_deferred()


## Aplica lo gráfico que no depende de la ventana: sombras de pared (salas nuevas) y escala de resolución.
func aplicar_graficos() -> void:
	Luces.oclusores = bool(valores.get("sombras", DatosArte.OCLUSORES))
	if Arte.graficos() and is_inside_tree():
		aplicar_escala(get_tree().root, escala_resolucion())


## Escala de resolución en una ventana: 100 → estiramiento canvas_items (render nativo, como siempre); menos → modo
## viewport (render a la resolución lógica del proyecto y escalado a la ventana). La disposición no cambia.
static func aplicar_escala(ventana: Window, escala: int) -> void:
	var modo: Window.ContentScaleMode = modo_escala(escala)
	if ventana.content_scale_mode != modo:
		ventana.content_scale_mode = modo


static func modo_escala(escala: int) -> Window.ContentScaleMode:
	return Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if escala >= DatosGraficos.ESCALA_NATIVA else Window.CONTENT_SCALE_MODE_VIEWPORT


## % real de render con la escala reducida para una ventana `tamano` (resolución lógica `logico`, aspecto expand).
static func escala_real(tamano: Vector2i, logico: Vector2i) -> int:
	if tamano.x <= 0 or tamano.y <= 0:
		return DatosGraficos.ESCALA_NATIVA
	var factor: float = maxf(float(logico.x) / float(tamano.x), float(logico.y) / float(tamano.y))
	return clampi(roundi(minf(1.0, factor) * 100.0), 1, DatosGraficos.ESCALA_NATIVA)


## Preset que coincide con los valores, o «personalizado». Las claves que falten valen lo de «alto» (lo de siempre).
static func deducir_preset(vals: Dictionary) -> String:
	var base: Dictionary = DatosGraficos.PRESETS[DatosGraficos.PRESET_DEFECTO]
	for nombre: String in DatosGraficos.PRESETS_ORDEN:
		var preset: Dictionary = DatosGraficos.PRESETS[nombre]
		var igual: bool = true
		for clave: String in DatosGraficos.CLAVES_PRESET:
			if not _mismo_valor(vals.get(clave, base[clave]), preset[clave]):
				igual = false
				break
		if igual:
			return nombre
	return DatosGraficos.PERSONALIZADO


static func _mismo_valor(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	if a is bool or b is bool:
		return typeof(a) == typeof(b) and a == b
	return str(a) == str(b)


## Pone en `vals` los valores del preset y su nombre (nada más). False si no existe.
static func poner_preset(vals: Dictionary, nombre: String) -> bool:
	if not DatosGraficos.PRESETS.has(nombre):
		return false
	vals.merge(DatosGraficos.PRESETS[nombre], true)
	vals["preset"] = nombre
	return true


## Preset al arrancar. Si ya hay uno válido, se respeta. Si no: con `detectar` (primer arranque) se pone el
## `recomendado` con sus valores; si no, se deduce de los valores guardados sin cambiarlos. Devuelve el preset.
static func preparar_preset(vals: Dictionary, detectar: bool, recomendado: String) -> String:
	var actual: String = String(vals.get("preset", ""))
	if DatosGraficos.PRESETS.has(actual) or actual == DatosGraficos.PERSONALIZADO:
		return actual
	if detectar and poner_preset(vals, recomendado):
		return recomendado
	vals["preset"] = deducir_preset(vals)
	return String(vals["preset"])


## Línea de órdenes para arrancar con `renderizador`: la del proceso sin sus argumentos de render, los del
## renderizador pedido y, detrás de `--`, los de usuario con la marca de relanzado (una sola vez). Fuera del .exe
## exportado añade `--path` (la consola del editor sin él abriría el gestor de proyectos).
static func argumentos_renderizador(renderizador: String, motor: PackedStringArray, usuario: PackedStringArray, exportado: bool, ruta_proyecto: String = "") -> PackedStringArray:
	var salida: PackedStringArray = []
	var compatibilidad: bool = renderizador == "compatibilidad"
	var saltar: bool = false
	for argumento: String in motor:
		if saltar:
			saltar = false
			continue
		if argumento in ["--rendering-method", "--rendering-driver"] or (compatibilidad and argumento == "--gpu-index"):
			saltar = true
			continue
		salida.append(argumento)
	if not exportado and not "--path" in salida:
		salida.append_array(["--path", ruta_proyecto if not ruta_proyecto.is_empty() else ProjectSettings.globalize_path("res://")])
	if compatibilidad:
		salida.append_array(DatosGraficos.ARGS_COMPATIBILIDAD)
	salida.append("--")
	salida.append_array(usuario)
	if not DatosGraficos.ARG_RELANZADO in usuario:
		salida.append(DatosGraficos.ARG_RELANZADO)
	return salida


## V2.2: argumentos para relanzar al arrancar con el renderizador guardado, o vacío si no hace falta o no se debe.
## Solo se relanza HACIA compatibilidad (nunca a Vulkan solo: si Vulkan no abre no hay bucle), una vez (marca
## --relanzado), y nunca sin pantalla, con --bot/--perf, en pruebas (`-s`) ni si ya se corre en compatibilidad.
static func argumentos_relanzar(renderizador: String, metodo_actual: String, motor: PackedStringArray, usuario: PackedStringArray, headless: bool, exportado: bool) -> PackedStringArray:
	var nada: PackedStringArray = []
	if headless or renderizador != "compatibilidad" or metodo_actual.is_empty() or metodo_actual == DatosGraficos.METODO_COMPATIBILIDAD:
		return nada
	if DatosGraficos.ARG_RELANZADO in usuario or "-s" in motor or "--script" in motor:
		return nada
	for argumento: String in usuario:
		for marca: String in DatosGraficos.ARGS_SIN_RELANZAR:
			if argumento.begins_with(marca):
				return nada
	return argumentos_renderizador(renderizador, motor, usuario, exportado)


## ¿El proceso corre con el renderizador que piden los ajustes? (Opciones avisa «se aplicará al reiniciar».)
static func renderizador_vigente(renderizador: String, metodo_actual: String) -> bool:
	var compatibilidad: bool = metodo_actual == DatosGraficos.METODO_COMPATIBILIDAD
	match renderizador:
		"compatibilidad":
			return compatibilidad
		"vulkan":
			return not compatibilidad
		_:
			return true


## Reinicia el juego con el renderizador pedido (Opciones). Los ajustes ya están guardados.
func reiniciar_con(renderizador: String) -> void:
	OS.set_restart_on_exit(true, argumentos_renderizador(renderizador, OS.get_cmdline_args(), OS.get_cmdline_user_args(), OS.has_feature("template")))
	get_tree().quit()


# --- Remapeo ---

## Texto que identifica un evento ("k:65" tecla física, "m:1" ratón, "jb:0" botón y "ja:5:1" eje del mando). "" si no vale.
static func serializar(evento: InputEvent) -> String:
	if evento is InputEventKey:
		var codigo: Key = codigo_tecla(evento as InputEventKey)
		return "k:%d" % codigo if codigo != KEY_NONE else ""
	if evento is InputEventMouseButton:
		return "m:%d" % (evento as InputEventMouseButton).button_index
	if evento is InputEventJoypadButton:
		return "jb:%d" % (evento as InputEventJoypadButton).button_index
	if evento is InputEventJoypadMotion:
		var eje: InputEventJoypadMotion = evento
		return "ja:%d:%d" % [eje.axis, 1 if eje.axis_value > 0.0 else -1]
	return ""


## Código de una tecla: el físico y, si no lo tiene, el lógico (KEY_NONE si no tiene ninguno).
static func codigo_tecla(tecla: InputEventKey) -> Key:
	return tecla.physical_keycode if tecla.physical_keycode != KEY_NONE else tecla.keycode


static func deserializar(texto: String) -> InputEvent:
	var partes: PackedStringArray = texto.split(":")
	if partes.size() < 2 or not partes[1].is_valid_int():
		return null
	match partes[0]:
		"k":
			# "k:0" (KEY_NONE) no es una tecla: guardados antiguos con ese valor vuelven a la de serie (B-026).
			if partes[1].to_int() <= 0:
				return null
			var tecla: InputEventKey = InputEventKey.new()
			tecla.physical_keycode = partes[1].to_int() as Key
			return tecla
		"m":
			var raton: InputEventMouseButton = InputEventMouseButton.new()
			raton.button_index = partes[1].to_int() as MouseButton
			return raton
		"jb":
			var boton: InputEventJoypadButton = InputEventJoypadButton.new()
			boton.button_index = partes[1].to_int() as JoyButton
			return boton
		"ja":
			if partes.size() != 3 or not partes[2].is_valid_int():
				return null
			# V2.1: un eje que no existe (guardados antiguos o a mano) dejaría el stick muerto: vuelve el de serie.
			if partes[1].to_int() < 0 or partes[1].to_int() >= JOY_AXIS_SDL_MAX:
				return null
			var eje: InputEventJoypadMotion = InputEventJoypadMotion.new()
			eje.axis = partes[1].to_int() as JoyAxis
			eje.axis_value = 1.0 if partes[2].to_int() > 0 else -1.0
			return eje
	return null


## Dispositivo de un evento: teclado (tecla o ratón), mando (botón o eje) o vacío.
static func dispositivo(evento: InputEvent) -> StringName:
	if evento is InputEventKey or evento is InputEventMouseButton:
		return DatosControles.TECLADO
	if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
		return DatosControles.MANDO
	return &""


static func reasignables() -> Array[StringName]:
	var lista: Array[StringName] = DatosControles.ACCIONES.duplicate()
	lista.append_array(DatosControles.ACCIONES_MANDO)
	return lista


func _guardar_defectos() -> void:
	for accion: StringName in reasignables():
		var fila: Dictionary = {}
		if not InputMap.has_action(accion):
			_defecto[accion] = fila
			continue
		for disp: StringName in [DatosControles.TECLADO, DatosControles.MANDO]:
			var eventos_disp: Array[String] = []
			for actual: InputEvent in InputMap.action_get_events(accion):
				if dispositivo(actual) == disp:
					var clave: String = serializar(actual)
					if not clave.is_empty():
						eventos_disp.append(clave)
			if not eventos_disp.is_empty():
				fila[String(disp)] = eventos_disp
		_defecto[accion] = fila


## Evento asignado a una acción para un dispositivo (el primero), o null.
func asignacion(accion: StringName, disp: StringName) -> InputEvent:
	if not InputMap.has_action(accion):
		return null
	for actual: InputEvent in InputMap.action_get_events(accion):
		if dispositivo(actual) == disp:
			return actual
	return null


## Asigna `nuevo` a la acción. Si otra acción ya lo usa hay conflicto: con `intercambiar` la otra se queda con la
## asignación anterior de esta (ninguna acción se queda sin tecla); sin él no se cambia nada.
## Devuelve {"ok": bool, "conflicto": acción en conflicto o &""}.
func asignar(accion: StringName, nuevo: InputEvent, intercambiar: bool = true) -> Dictionary:
	var disp: StringName = dispositivo(nuevo)
	var resultado: Dictionary = {"ok": false, "conflicto": &""}
	if disp == &"" or not accion in reasignables() or (accion in DatosControles.ACCIONES_MANDO and disp != DatosControles.MANDO):
		return resultado
	# B-026: una tecla sin código (KEY_NONE) dejaría la acción inservible ("k:0").
	if nuevo is InputEventKey and codigo_tecla(nuevo as InputEventKey) == KEY_NONE:
		return resultado
	# El botón PS / Guide abre la pausa y no es remapeable.
	if nuevo is InputEventJoypadButton and (nuevo as InputEventJoypadButton).button_index == JOY_BUTTON_GUIDE:
		return resultado
	var clave: String = serializar(nuevo)
	for otra: StringName in reasignables():
		var suyo: InputEvent = asignacion(otra, disp)
		if otra != accion and suyo != null and serializar(suyo) == clave:
			resultado["conflicto"] = otra
			break
	var previo: InputEvent = asignacion(accion, disp)
	if resultado["conflicto"] != &"":
		if not intercambiar or previo == null:
			return resultado
		_poner(resultado["conflicto"], disp, previo.duplicate() as InputEvent)
	_poner(accion, disp, nuevo)
	resultado["ok"] = true
	valores["teclas"] = teclas_actuales()
	guardar()
	cambiado.emit("teclas")
	return resultado


## Vuelve a las asignaciones de project.godot.
func restaurar() -> Error:
	_poner_defectos()
	valores["teclas"] = {}
	var resultado: Error = guardar()
	cambiado.emit("teclas")
	return resultado


func _poner_defectos() -> void:
	for accion: StringName in _defecto:
		for disp: String in _defecto[accion]:
			var disp_sn: StringName = StringName(disp)
			for actual: InputEvent in InputMap.action_get_events(accion):
				if dispositivo(actual) == disp_sn:
					InputMap.action_erase_event(accion, actual)
			var lista: Array = _defecto[accion][disp]
			for clave: Variant in lista:
				var original: InputEvent = deserializar(String(clave))
				if original != null:
					InputMap.action_add_event(accion, original)


## ¿La acción conserva en ese dispositivo la asignación de serie?
func por_defecto(accion: StringName, disp: StringName) -> bool:
	var actual: InputEvent = asignacion(accion, disp)
	var lista: Array = _defecto.get(accion, {}).get(String(disp), [])
	var original: String = String(lista[0]) if not lista.is_empty() else ""
	return (actual == null and original.is_empty()) or (actual != null and serializar(actual) == original)


## Acciones que se han quedado sin asignación en algún dispositivo (debe estar siempre vacío).
func sin_asignar() -> Array[StringName]:
	var lista: Array[StringName] = []
	for accion: StringName in reasignables():
		for disp: StringName in [DatosControles.TECLADO, DatosControles.MANDO]:
			var actual: InputEvent = asignacion(accion, disp)
			var vacia: bool = actual == null or (actual is InputEventKey and codigo_tecla(actual as InputEventKey) == KEY_NONE)
			if _defecto.get(accion, {}).has(String(disp)) and vacia and not accion in lista:
				lista.append(accion)
	return lista


## Asignaciones distintas de las de serie (lo que se guarda).
func teclas_actuales() -> Dictionary:
	var resultado: Dictionary = {}
	for accion: StringName in reasignables():
		var fila: Dictionary = {}
		for disp: StringName in [DatosControles.TECLADO, DatosControles.MANDO]:
			var actual: InputEvent = asignacion(accion, disp)
			var lista: Array = _defecto.get(accion, {}).get(String(disp), [])
			var original: String = String(lista[0]) if not lista.is_empty() else ""
			if actual != null and serializar(actual) != original:
				fila[String(disp)] = serializar(actual)
		if not fila.is_empty():
			resultado[String(accion)] = fila
	return resultado


## Aplica las asignaciones guardadas sobre las de serie (primero vuelven las de serie: lo guardado es solo la diferencia).
func aplicar_teclas() -> void:
	_poner_defectos()
	var guardadas: Variant = valores.get("teclas", {})
	if not guardadas is Dictionary:
		return
	for accion: String in guardadas:
		if not StringName(accion) in reasignables() or not guardadas[accion] is Dictionary:
			continue
		for disp: String in guardadas[accion]:
			var nuevo: InputEvent = deserializar(String(guardadas[accion][disp]))
			if nuevo != null and String(dispositivo(nuevo)) == disp:
				_poner(StringName(accion), StringName(disp), nuevo)


func _poner(accion: StringName, disp: StringName, nuevo: InputEvent) -> void:
	for actual: InputEvent in InputMap.action_get_events(accion):
		if dispositivo(actual) == disp:
			InputMap.action_erase_event(accion, actual)
	InputMap.action_add_event(accion, nuevo)


## Nombre legible de la asignación de una acción ("E", "Clic izq.", "Cruz", "R2"...).
func nombre_asignacion(accion: StringName, disp: StringName) -> String:
	var fam: StringName = DatosControles.TIPO_TECLADO if disp == DatosControles.TECLADO else TipoMando.familia_iconos(ControlHumano.tipo_mando)
	return Controles.texto_de(accion, fam)


func nombre_evento(actual: InputEvent) -> String:
	var fam: StringName = DatosControles.TIPO_TECLADO if dispositivo(actual) == DatosControles.TECLADO else TipoMando.familia_iconos(ControlHumano.tipo_mando)
	return Controles.texto_evento(actual, fam)
