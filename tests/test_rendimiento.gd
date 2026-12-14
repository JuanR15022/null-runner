extends RefCounted

## V2.2 · Rendimiento y gráficos: presets (valores, «Personalizado», detección por GPU con datos simulados, ajustes
## existentes intactos), escala de resolución, brillo/gamma neutros, límite de FPS, relanzado con el renderizador de
## compatibilidad (funciones puras), pools (números de daño, formas de bala) y recorte de luces fuera de pantalla.


func _copia_ajustes() -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "max_fps": Engine.max_fps,
		"oclusores": Luces.oclusores}


func _restaurar(previo: Dictionary) -> void:
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.persistir = bool(previo["persistir"])
	Ajustes.aplicar(false)
	Engine.max_fps = int(previo["max_fps"])
	Luces.oclusores = bool(previo["oclusores"])


func test_presets_ponen_sus_valores_y_se_reconocen(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	for nombre: String in DatosGraficos.PRESETS_ORDEN:
		var vals: Dictionary = Guardado.nuevo()["ajustes"]
		if not Ajustes.poner_preset(vals, nombre):
			fallos.append("%s no se pudo poner" % nombre)
			continue
		for clave: String in DatosGraficos.CLAVES_PRESET:
			if str(vals[clave]) != str(DatosGraficos.PRESETS[nombre][clave]):
				fallos.append("%s: %s = %s" % [nombre, clave, vals[clave]])
		if String(vals["preset"]) != nombre or Ajustes.deducir_preset(vals) != nombre:
			fallos.append("%s no se reconoce (%s)" % [nombre, Ajustes.deducir_preset(vals)])
		# Cada valor de un preset está en la lista de su opción (si no, el desplegable no lo mostraría).
		var preset: Dictionary = DatosGraficos.PRESETS[nombre]
		if not int(preset["luces_max"]) in DatosGraficos.LUCES_OPCIONES or not int(preset["particulas"]) in DatosGraficos.PARTICULAS_OPCIONES \
				or not int(preset["destellos_luz"]) in DatosGraficos.DESTELLOS_OPCIONES or not String(preset["brillo_calidad"]) in DatosGraficos.BRILLO_OPCIONES \
				or not String(preset["fondo_animado"]) in DatosGraficos.FONDO_OPCIONES \
				or not DatosArte.GLOW_PERFILES.has(String(preset["brillo_calidad"])):
			fallos.append("%s usa un valor que no está en su lista de opciones" % nombre)
	if Ajustes.poner_preset({}, "imposible"):
		fallos.append("acepta un preset que no existe")
	# Alto es el aspecto de siempre: los valores de serie del guardado son exactamente el preset Alto.
	if Ajustes.deducir_preset(Guardado.nuevo()["ajustes"]) != "alto":
		fallos.append("los ajustes de serie no son el preset Alto")
	if Guardado.nuevo()["ajustes"].has("preset"):
		fallos.append("«preset» no debe ir en los ajustes de serie (se detecta o se deduce al arrancar)")
	# Ultra es lo de hoy o más; Bajo apaga lo caro.
	var ultra: Dictionary = DatosGraficos.PRESETS["ultra"]
	var alto: Dictionary = DatosGraficos.PRESETS["alto"]
	if int(ultra["luces_max"]) < int(alto["luces_max"]) or int(ultra["particulas"]) < int(alto["particulas"]) or ultra["fondo_animado"] != "completo":
		fallos.append("Ultra baja algo respecto a Alto")
	var bajo: Dictionary = DatosGraficos.PRESETS["bajo"]
	if bool(DatosArte.GLOW_PERFILES[String(bajo["brillo_calidad"])]["activo"]) or bool(bajo["onda"]) or int(bajo["escala_resolucion"]) >= 100:
		fallos.append("Bajo deja glow, onda o la escala nativa")
	return "; ".join(fallos)


func test_ajuste_suelto_deja_personalizado_y_preset_lo_corrige(_arbol: SceneTree) -> String:
	var previo: Dictionary = _copia_ajustes()
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	Ajustes.cambiar("preset", "alto")
	Ajustes.cambiar("luces_max", 20)
	if String(Ajustes.valores["preset"]) != DatosGraficos.PERSONALIZADO:
		fallos.append("tocar las luces en Alto debería dejar «personalizado» (%s)" % Ajustes.valores["preset"])
	Ajustes.cambiar("preset", "medio")
	if String(Ajustes.valores["preset"]) != "medio" or int(Ajustes.valores["luces_max"]) != 20 or String(Ajustes.valores["brillo_calidad"]) != "medio":
		fallos.append("elegir Medio no puso sus valores")
	# Volver a dejar a mano los valores de un preset lo reconoce otra vez.
	Ajustes.cambiar("particulas", 50)
	Ajustes.cambiar("particulas", 75)
	if String(Ajustes.valores["preset"]) != "medio":
		fallos.append("volver a los valores de Medio no lo reconoce (%s)" % Ajustes.valores["preset"])
	# Elegir «personalizado» en la lista no cambia nada.
	var antes: Dictionary = Ajustes.valores.duplicate(true)
	Ajustes.cambiar("preset", DatosGraficos.PERSONALIZADO)
	for clave: String in DatosGraficos.CLAVES_PRESET:
		if str(antes[clave]) != str(Ajustes.valores[clave]):
			fallos.append("«personalizado» cambió %s" % clave)
	# Lo que no gobierna un preset no lo cambia (V-Sync, FPS, brillo, gamma, renderizador).
	Ajustes.valores["fps_max"] = 144
	Ajustes.valores["gamma"] = 1.2
	Ajustes.cambiar("preset", "bajo")
	if int(Ajustes.valores["fps_max"]) != 144 or not is_equal_approx(float(Ajustes.valores["gamma"]), 1.2):
		fallos.append("el preset tocó el límite de FPS o la gamma")
	if Luces.oclusores:
		fallos.append("Bajo no debería encender las sombras de pared")
	Ajustes.cambiar("preset", "ultra")
	if not Luces.oclusores:
		fallos.append("Ultra debería encender las sombras de pared (salas nuevas)")
	_restaurar(previo)
	return "; ".join(fallos)


## Datos simulados de GPU → preset recomendado.
func test_deteccion_por_tipo_de_gpu(_arbol: SceneTree) -> String:
	var discreta: int = RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	var integrada: int = RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	var casos: Array[Array] = [
		[{"nombre": "NVIDIA GeForce RTX 4060 Laptop GPU", "vendor": "NVIDIA", "tipo": discreta}, "forward_plus", "alto"],
		[{"nombre": "AMD Radeon RX 6600", "vendor": "AMD", "tipo": discreta}, "forward_plus", "alto"],
		[{"nombre": "Intel(R) Iris(R) Xe Graphics", "vendor": "Intel", "tipo": integrada}, "forward_plus", "medio"],
		[{"nombre": "AMD Radeon(TM) Graphics", "vendor": "AMD", "tipo": integrada}, "forward_plus", "medio"],
		[{"nombre": "Intel(R) Arc(TM) Graphics", "vendor": "Intel", "tipo": integrada}, "forward_plus", "medio"],
		[{"nombre": "Intel(R) UHD Graphics 620", "vendor": "Intel", "tipo": integrada}, "forward_plus", "bajo"],
		[{"nombre": "Intel(R) HD Graphics 4000", "vendor": "Intel", "tipo": integrada}, "forward_plus", "bajo"],
		[{"nombre": "NVIDIA GeForce MX250", "vendor": "NVIDIA", "tipo": discreta}, "forward_plus", "medio"],
		[{"nombre": "llvmpipe (LLVM 15.0.7, 256 bits)", "vendor": "Mesa", "tipo": -1}, "gl_compatibility", "bajo"],
		[{"nombre": "NVIDIA GeForce RTX 4060 Laptop GPU", "vendor": "NVIDIA", "tipo": discreta}, "gl_compatibility", "bajo"],
		[{"nombre": "NVIDIA GeForce RTX 4060 Laptop GPU/PCIe/SSE2", "vendor": "NVIDIA Corporation", "tipo": -1}, "forward_plus", "alto"],
		[{"nombre": "", "vendor": "", "tipo": -1}, "forward_plus", "medio"],
		[{"nombre": "Tarjeta desconocida 9000", "vendor": "Nadie", "tipo": -1}, "forward_plus", "medio"],
	]
	var fallos: PackedStringArray = []
	for caso: Array in casos:
		var info: Dictionary = (caso[0] as Dictionary).duplicate()
		info["headless"] = false
		var obtenido: String = InfoGpu.preset_recomendado(info, String(caso[1]))
		if obtenido != String(caso[2]):
			fallos.append("%s (%s) → %s, se esperaba %s" % [info["nombre"], caso[1], obtenido, caso[2]])
		if obtenido == "ultra":
			fallos.append("la detección nunca debe elegir Ultra")
	if InfoGpu.preset_recomendado(InfoGpu.detectar()) != DatosGraficos.PRESET_DEFECTO:
		fallos.append("sin pantalla debe quedarse el preset de serie")
	return "; ".join(fallos)


## Ajustes guardados antes de la V2.2 (sin "preset"): se deduce sin tocar valores; el primer arranque usa la GPU.
func test_no_pisa_ajustes_existentes(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	# Guardado de Juan de serie (claves V2.2 completadas por la lectura): es Alto y nada cambia aunque la GPU diga otra cosa.
	var de_serie: Dictionary = Guardado.nuevo()["ajustes"]
	var copia: Dictionary = de_serie.duplicate(true)
	if Ajustes.preparar_preset(de_serie, false, "bajo") != "alto":
		fallos.append("unos ajustes de serie sin preset deberían deducirse como Alto")
	de_serie.erase("preset")
	if de_serie != copia:
		fallos.append("deducir el preset cambió valores guardados")
	# Ajustes tocados a mano (luces 20, partículas 50): «personalizado», intactos.
	var tocados: Dictionary = Guardado.nuevo()["ajustes"]
	tocados["luces_max"] = 20
	tocados["particulas"] = 50.0
	var antes: Dictionary = tocados.duplicate(true)
	if Ajustes.preparar_preset(tocados, false, "medio") != DatosGraficos.PERSONALIZADO:
		fallos.append("ajustes sueltos sin preset deberían quedar «personalizado»")
	tocados.erase("preset")
	if tocados != antes:
		fallos.append("deducir «personalizado» cambió valores")
	# Ajustes muy antiguos sin las claves V2.2: valen lo de Alto (lo de siempre).
	var antiguos: Dictionary = {"vol_master": 0.8, "brillo_calidad": "alto", "particulas": 100, "luces_max": 40}
	if Ajustes.preparar_preset(antiguos, false, "bajo") != "alto" or antiguos.has("fondo_animado"):
		fallos.append("ajustes antiguos sin claves V2.2 no se deducen como Alto sin añadir nada")
	# Con un preset ya guardado no se detecta otra vez.
	var con_preset: Dictionary = Guardado.nuevo()["ajustes"]
	con_preset["preset"] = "ultra"
	Ajustes.poner_preset(con_preset, "ultra")
	if Ajustes.preparar_preset(con_preset, true, "bajo") != "ultra" or int(con_preset["luces_max"]) != 60:
		fallos.append("un preset guardado se cambió por la detección")
	# Primer arranque: el recomendado con sus valores.
	var nuevo: Dictionary = Guardado.nuevo()["ajustes"]
	if Ajustes.preparar_preset(nuevo, true, "medio") != "medio" or String(nuevo["brillo_calidad"]) != "medio":
		fallos.append("el primer arranque no aplicó el preset detectado")
	# Un guardado v2 sin las claves V2.2 carga con sus valores de serie (aditivas).
	var ruta: String = "user://test_rendimiento_v22.json"
	var viejo: Dictionary = Guardado.nuevo()
	viejo["version"] = 2
	for clave: String in ["destellos_luz", "fondo_animado", "onda", "sombras", "escala_resolucion", "brillo", "gamma", "renderizador"]:
		viejo["ajustes"].erase(clave)
	viejo["ajustes"]["luces_max"] = 60
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(viejo))
	archivo.close()
	var leido: Dictionary = Guardado.leer(ruta)
	for sufijo: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(ruta + sufijo):
			DirAccess.remove_absolute(ruta + sufijo)
	var aj: Dictionary = leido["ajustes"]
	if not aj.has("escala_resolucion") or int(aj["escala_resolucion"]) != 100 or not is_equal_approx(float(aj["gamma"]), 1.0) or String(aj["renderizador"]) != "auto":
		fallos.append("las claves V2.2 no se completan con sus valores de serie al leer un guardado viejo")
	if int(aj["luces_max"]) != 60 or aj.has("preset"):
		fallos.append("la lectura cambió las luces guardadas o inventó un preset")
	if Ajustes.preparar_preset(aj, false, "bajo") != DatosGraficos.PERSONALIZADO:
		fallos.append("Alto con 60 luces debería quedar «personalizado»")
	return "; ".join(fallos)


func test_escala_de_resolucion(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	if Ajustes.modo_escala(100) != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS or Ajustes.modo_escala(67) != Window.CONTENT_SCALE_MODE_VIEWPORT:
		fallos.append("modo de escala incorrecto")
	var casos: Array[Array] = [[Vector2i(1920, 1080), Vector2i(1280, 720), 67], [Vector2i(2560, 1440), Vector2i(1280, 720), 50],
		[Vector2i(1280, 720), Vector2i(1280, 720), 100], [Vector2i(1920, 1200), Vector2i(1280, 800), 67],
		[Vector2i(1366, 768), Vector2i(1280, 720), 94], [Vector2i(3840, 2160), Vector2i(1280, 720), 33]]
	for caso: Array in casos:
		var real: int = Ajustes.escala_real(caso[0] as Vector2i, caso[1] as Vector2i)
		if real != int(caso[2]):
			fallos.append("escala real de %s = %d (esperado %d)" % [caso[0], real, caso[2]])
	# Se aplica a la ventana y se puede volver atrás; la disposición (tamaño lógico) no cambia.
	var raiz: Window = arbol.root
	var modo: Window.ContentScaleMode = raiz.content_scale_mode
	var logico: Vector2 = raiz.get_visible_rect().size
	Ajustes.aplicar_escala(raiz, 67)
	var reducido: bool = raiz.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT
	var mismo_logico: bool = raiz.get_visible_rect().size.is_equal_approx(logico)
	Ajustes.aplicar_escala(raiz, 100)
	var nativo: bool = raiz.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	raiz.content_scale_mode = modo
	if not reducido or not nativo:
		fallos.append("aplicar_escala no cambia el modo de la ventana")
	if not mismo_logico:
		fallos.append("la escala reducida cambió el tamaño lógico (la disposición)")
	var previo: Dictionary = _copia_ajustes()
	Ajustes.valores["escala_resolucion"] = 10
	if Ajustes.escala_resolucion() != DatosGraficos.ESCALA_MIN:
		fallos.append("la escala no se recorta a su mínimo")
	_restaurar(previo)
	return "; ".join(fallos)


func test_brillo_y_gamma_neutros_por_defecto(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var serie: Dictionary = Guardado.nuevo()["ajustes"]
	if not is_equal_approx(float(serie["brillo"]), DatosGraficos.BRILLO_NEUTRO) or not is_equal_approx(float(serie["gamma"]), DatosGraficos.GAMMA_NEUTRO):
		fallos.append("brillo/gamma de serie no son neutros")
	if not Efectos.imagen_neutra(1.0, 1.0) or Efectos.imagen_neutra(1.1, 1.0) or Efectos.imagen_neutra(1.0, 0.9):
		fallos.append("imagen_neutra mal")
	var previo: Dictionary = _copia_ajustes()
	var forzado: bool = Efectos.forzar
	Ajustes.persistir = false
	Ajustes.valores["brillo"] = 1.0
	Ajustes.valores["gamma"] = 1.0
	if Efectos.aplicar_imagen():
		fallos.append("con valores neutros no debe haber capa")
	Efectos.forzar = true
	Ajustes.cambiar("gamma", 1.3)
	var capa: ColorRect = Efectos.get("_rect_imagen") as ColorRect
	if capa == null or not capa.visible:
		fallos.append("con gamma 1,3 debería haber capa visible")
	elif capa.get_parent() is CanvasLayer and (capa.get_parent() as CanvasLayer).layer != DatosGraficos.CAPA_IMAGEN:
		fallos.append("la capa de imagen no va encima de todo")
	Ajustes.cambiar("gamma", 1.0)
	if capa != null and capa.visible:
		fallos.append("al volver a neutro la capa sigue visible")
	Efectos.forzar = forzado
	# Fuera de rango se recorta.
	Ajustes.valores["brillo"] = 9.0
	if not is_equal_approx(Ajustes.brillo_imagen(), DatosGraficos.BRILLO_MAX):
		fallos.append("brillo sin recortar")
	_restaurar(previo)
	return "; ".join(fallos)


func test_limite_de_fps(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	for pedido: int in [30, 60, 90, 120, 144, 165, 240]:
		if not pedido in DatosGraficos.LIMITES_FPS:
			fallos.append("falta %d en la lista" % pedido)
	if not 0 in DatosGraficos.LIMITES_FPS:
		fallos.append("falta «sin límite»")
	var previo: Dictionary = _copia_ajustes()
	Ajustes.persistir = false
	for limite: int in DatosGraficos.LIMITES_FPS:
		Ajustes.cambiar("fps_max", limite)
		if Engine.max_fps != limite:
			fallos.append("fps_max %d → Engine.max_fps %d" % [limite, Engine.max_fps])
	# El límite de FPS no es parte de un preset.
	Ajustes.cambiar("preset", "alto")
	Ajustes.cambiar("fps_max", 60)
	if String(Ajustes.valores["preset"]) != "alto":
		fallos.append("cambiar los FPS dejó el preset en «%s»" % Ajustes.valores["preset"])
	_restaurar(previo)
	return "; ".join(fallos)


func test_relanzado_con_compatibilidad(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var motor: PackedStringArray = ["--rendering-method", "forward_plus", "--gpu-index", "1", "--windowed"]
	var usuario: PackedStringArray = ["--idioma=en"]
	var args: PackedStringArray = Ajustes.argumentos_relanzar("compatibilidad", "forward_plus", motor, usuario, false, true)
	var esperado: PackedStringArray = ["--windowed", "--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3", "--", "--idioma=en", "--relanzado"]
	if args != esperado:
		fallos.append("argumentos de relanzado: %s" % str(args))
	# Fuera del .exe exportado añade --path para no abrir el gestor de proyectos.
	var dev: PackedStringArray = Ajustes.argumentos_renderizador("compatibilidad", PackedStringArray(), PackedStringArray(), false, "C:/juego")
	if dev.find("--path") < 0 or dev[dev.find("--path") + 1] != "C:/juego":
		fallos.append("sin --path fuera del exportado: %s" % str(dev))
	# A Vulkan: se quitan los argumentos de compatibilidad y se conserva el --gpu-index.
	var a_vulkan: PackedStringArray = Ajustes.argumentos_renderizador("vulkan", PackedStringArray(["--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3", "--gpu-index", "1"]), PackedStringArray(["--relanzado"]), true)
	if "gl_compatibility" in a_vulkan or "opengl3" in a_vulkan or not "--gpu-index" in a_vulkan or a_vulkan.count("--relanzado") != 1:
		fallos.append("argumentos hacia Vulkan: %s" % str(a_vulkan))
	var sin: Array[Array] = [
		["vulkan", "forward_plus", PackedStringArray(), PackedStringArray(), false, "pide Vulkan"],
		["auto", "forward_plus", PackedStringArray(), PackedStringArray(), false, "automático"],
		["compatibilidad", "gl_compatibility", PackedStringArray(), PackedStringArray(), false, "ya en compatibilidad"],
		["compatibilidad", "forward_plus", PackedStringArray(), PackedStringArray(), true, "headless"],
		["compatibilidad", "forward_plus", PackedStringArray(), PackedStringArray(["--relanzado"]), false, "ya relanzado"],
		["compatibilidad", "forward_plus", PackedStringArray(), PackedStringArray(["--bot", "--partidas=1"]), false, "bot"],
		["compatibilidad", "forward_plus", PackedStringArray(), PackedStringArray(["--perf"]), false, "perf"],
		["compatibilidad", "forward_plus", PackedStringArray(["-s", "tests/run_tests.gd"]), PackedStringArray(), false, "pruebas"],
		["compatibilidad", "forward_plus", PackedStringArray(), PackedStringArray(["--sin-relanzar"]), false, "--sin-relanzar"],
		["compatibilidad", "", PackedStringArray(), PackedStringArray(), false, "sin método de render"],
	]
	for caso: Array in sin:
		if not Ajustes.argumentos_relanzar(String(caso[0]), String(caso[1]), caso[2] as PackedStringArray, caso[3] as PackedStringArray, bool(caso[4]), true).is_empty():
			fallos.append("relanza cuando no debe: %s" % caso[5])
	if not Ajustes.renderizador_vigente("auto", "forward_plus") or not Ajustes.renderizador_vigente("auto", "gl_compatibility") \
			or Ajustes.renderizador_vigente("compatibilidad", "forward_plus") or not Ajustes.renderizador_vigente("compatibilidad", "gl_compatibility") \
			or Ajustes.renderizador_vigente("vulkan", "gl_compatibility") or not Ajustes.renderizador_vigente("vulkan", "forward_plus"):
		fallos.append("renderizador_vigente mal")
	# Este proceso (pruebas, headless) nunca se relanza aunque el ajuste lo pida.
	if not Ajustes.argumentos_relanzar("compatibilidad", RenderingServer.get_current_rendering_method(), OS.get_cmdline_args(), OS.get_cmdline_user_args(), DisplayServer.get_name() == "headless", OS.has_feature("template")).is_empty():
		fallos.append("las pruebas se relanzarían")
	return "; ".join(fallos)


func test_pool_de_numeros_de_dano(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var forzado: bool = Efectos.forzar
	var contenedor_previo: Node = Efectos.contenedor if is_instance_valid(Efectos.contenedor) else null
	var sala: Node2D = Node2D.new()
	arbol.root.add_child(sala)
	Efectos.forzar = true
	Efectos.contenedor = sala
	Efectos.numero_dano(Vector2(10, 10), 12.0, false)
	Efectos.numero_dano(Vector2(20, 10), 30.0, true)
	var etiquetas: Array[Node] = sala.find_children("*", "Label", false, false)
	if etiquetas.size() != 2:
		fallos.append("se esperaban 2 números (hay %d)" % etiquetas.size())
	for nodo: Node in etiquetas:
		Efectos.soltar_numero(nodo as Label)
	if sala.find_children("*", "Label", false, false).size() != 2:
		fallos.append("soltar un número lo borró en vez de guardarlo")
	Efectos.numero_dano(Vector2(5, 5), 7.0, false)
	var visibles: int = 0
	for nodo: Node in sala.find_children("*", "Label", false, false):
		if (nodo as Label).visible:
			visibles += 1
			if (nodo as Label).text != Efectos.tr("NUMERO_DANO") % 7 or not is_equal_approx((nodo as Label).modulate.a, 1.0):
				fallos.append("el número reutilizado no se reinició")
	if sala.find_children("*", "Label", false, false).size() != 2 or visibles != 1:
		fallos.append("no se reutilizó una etiqueta del pool")
	# Otra sala: el pool se vacía (las de la sala anterior se van con ella).
	var otra: Node2D = Node2D.new()
	arbol.root.add_child(otra)
	var nueva: Label = Efectos.numero_libre(otra)
	if nueva.get_parent() != otra:
		fallos.append("el pool dio una etiqueta de otra sala")
	Efectos.forzar = forzado
	Efectos.contenedor = contenedor_previo
	sala.free()
	otra.free()
	return "; ".join(fallos)


func test_formas_de_bala_compartidas(_arbol: SceneTree) -> String:
	var a: CircleShape2D = Proyectil.forma_circulo(3.0)
	var b: CircleShape2D = Proyectil.forma_circulo(3.0)
	var c: CircleShape2D = Proyectil.forma_circulo(4.5)
	if a != b or a == c or not is_equal_approx(a.radius, 3.0) or not is_equal_approx(c.radius, 4.5):
		return "las formas por radio no se comparten bien"
	return ""


func test_luces_fuera_de_pantalla_no_gastan_tope(arbol: SceneTree) -> String:
	var padre: Node2D = Node2D.new()
	arbol.root.add_child(padre)
	var lista: Array = []
	for indice: int in range(6):
		var luz: PointLight2D = PointLight2D.new()
		luz.texture_scale = 0.25
		# Tres dentro de la vista (0..300) y tres muy lejos.
		luz.position = Vector2(50.0 + 100.0 * indice, 50.0) if indice < 3 else Vector2(5000.0 + 100.0 * indice, 50.0)
		luz.set_meta(&"prioridad", 10 if indice >= 3 else 1)
		padre.add_child(luz)
		lista.append(luz)
	var lienzo: RID = arbol.root.world_2d.canvas
	var activas: int = Luces.repartir(lista, Vector2.ZERO, 3, Rect2(0, 0, 400, 300), lienzo)
	var fallos: PackedStringArray = []
	if activas != 3:
		fallos.append("deberían encenderse las 3 visibles (%d)" % activas)
	for indice: int in range(6):
		var esperada: bool = indice < 3
		if (lista[indice] as PointLight2D).enabled != esperada:
			fallos.append("luz %d encendida=%s" % [indice, (lista[indice] as PointLight2D).enabled])
	# Sin vista (como antes) manda la prioridad: las lejanas de prioridad alta ganan.
	Luces.repartir(lista, Vector2.ZERO, 3)
	if not (lista[3] as PointLight2D).enabled or (lista[0] as PointLight2D).enabled:
		fallos.append("sin vista el reparto cambió")
	padre.free()
	return "; ".join(fallos)


## Las claves de texto que Gráficos arma por prefijo existen en es y en.
func test_textos_de_graficos(_arbol: SceneTree) -> String:
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var claves: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() == 3 and not fila[1].is_empty() and not fila[2].is_empty():
			claves[fila[0]] = true
	var necesarias: Array[String] = ["OPCION_PRESET", "GRAFICOS_DETECTAR", "GRAFICOS_DETECTADO", "GRAFICOS_RECOMENDADO", "OPCION_RENDERIZADOR",
		"GRAFICOS_REINICIO", "GRAFICOS_REINICIAR", "OPCION_ESCALA", "ESCALA_NATIVA", "ESCALA_REDUCIDA", "OPCION_BRILLO_IMAGEN", "OPCION_GAMMA",
		"GRAFICOS_PATRON_AYUDA", "GRAFICOS_IMAGEN_RESTABLECER", "OPCION_DESTELLOS_LUZ", "OPCION_FONDO_ANIMADO",
		"OPCION_ONDA", "OPCION_SOMBRAS", "GRAFICOS_CALIDAD", "GRAFICOS_IMAGEN", "GRAFICOS_DETALLE"]
	for preset: String in DatosGraficos.PRESETS_ORDEN + [DatosGraficos.PERSONALIZADO]:
		necesarias.append("PRESET_" + preset.to_upper())
	for valor: String in DatosGraficos.RENDERIZADORES:
		necesarias.append("RENDERIZADOR_" + valor.to_upper())
	for valor: String in DatosGraficos.FONDO_OPCIONES:
		necesarias.append("FONDO_" + valor.to_upper())
	for valor: String in DatosGraficos.BRILLO_OPCIONES:
		necesarias.append("BRILLO_" + valor.to_upper())
	var faltan: PackedStringArray = []
	for clave: String in necesarias:
		if not claves.has(clave):
			faltan.append(clave)
	return "" if faltan.is_empty() else "Faltan textos: " + ", ".join(faltan)


func test_modo_perf_lee_preset_y_escala(_arbol: SceneTree) -> String:
	var previo: Dictionary = _copia_ajustes()
	var perf: ModoPerf = ModoPerf.new()
	perf.argumentos = PackedStringArray(["--preset=bajo", "--escala=0.5", "--informe=user://logs/perf-test.json"])
	perf.configurar(false)
	var fallos: PackedStringArray = []
	if perf.preset != "bajo" or String(Ajustes.valores["brillo_calidad"]) != "apagado":
		fallos.append("--preset=bajo no se aplicó")
	if Ajustes.escala_resolucion() != 50:
		fallos.append("--escala=0.5 dio %d" % Ajustes.escala_resolucion())
	var medias: Dictionary = perf.medias()
	if not medias.is_empty():
		fallos.append("sin fotogramas no hay medias")
	perf.free()
	_restaurar(previo)
	return "; ".join(fallos)


## V2.4: los efectos en ráfaga (hit-stop, pools de partículas/FX/destellos/estelas, SFX y resumen de estrés) se acotan y reciclan.
func test_optimizaciones_dash_y_pools(arbol: SceneTree) -> String:
	var previo_forzar: bool = Efectos.forzar
	Efectos.forzar = true
	Efectos._ultimo_fin_impacto = 0
	var efectos_nodos: Node = arbol.root.get_node("Efectos")
	var antes_scale: float = Engine.time_scale
	# Tope del hit-stop encadenado (nunca supera HIT_STOP_TOPE_MS desde el inicio).
	efectos_nodos.call("_iniciar_impacto", 40.0)
	var limite: int = Efectos._inicio_impacto + ceili(DatosCombate.HIT_STOP_TOPE_MS)
	efectos_nodos.call("_iniciar_impacto", 500.0)
	if Efectos._fin_impacto > limite:
		Engine.time_scale = antes_scale
		Efectos.forzar = previo_forzar
		return "Hit-stop encadenado excedió el tope: %d > %d" % [Efectos._fin_impacto, limite]
	while Efectos._pausa_impacto != null:
		await arbol.process_frame
	Engine.time_scale = antes_scale
	# Enfriamiento tras acabar: un nuevo hit-stop inmediato se omite.
	efectos_nodos.call("_iniciar_impacto", 40.0)
	var ignorado: bool = Efectos._pausa_impacto == null
	Efectos._ultimo_fin_impacto = 0
	Efectos.forzar = previo_forzar
	if not ignorado:
		return "El enfriamiento tras hit-stop no evitó el encadenado inmediato"
	# Resumen de tiempos de ModoPerf incluye frame_medio_ms y tirones (>33.33 ms).
	var lista: PackedFloat32Array = PackedFloat32Array([0.010, 0.012, 0.040, 0.014, 0.050])
	var res: Dictionary = ModoPerf.resumen(lista)
	if int(res.get("tirones_33ms", -1)) != 2 or not res.has("frame_medio_ms"):
		return "ModoPerf.resumen no contó bien tirones o media: %s" % str(res)
	# Escenario estres_dash arranca con el bot en modo estrés y ~30 enemigos.
	var perf: ModoPerf = ModoPerf.new()
	perf.salir = false
	perf.argumentos = PackedStringArray(["--perf", "--escena=estres_dash", "--segundos=0.5"])
	arbol.root.add_child(perf)
	await arbol.process_frame
	var falla: String = ""
	if not perf.montada or not is_instance_valid(perf._sala) or not (perf._sala.jugador.control as ControlBot).modo_estres_dash:
		falla = "estres_dash no se montó con modo_estres_dash"
	elif perf._sala._enemigos.size() < 20:
		falla = "estres_dash arrancó con pocos enemigos: %d" % perf._sala._enemigos.size()
	perf.free()
	return falla
