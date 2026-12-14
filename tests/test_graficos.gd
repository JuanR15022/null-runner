extends RefCounted


## Pruebas de opciones gráficas, exportación/detección de GPU y migración aditiva de guardado (V2-2).

const RUTA_TMP: String = "user://test_graficos_v22.json"


func _limpiar_tmp() -> void:
	for sufijo: String in ["", ".tmp", ".bak", ".v1.bak", ".v2.bak"]:
		var ruta_f: String = RUTA_TMP + sufijo
		if FileAccess.file_exists(ruta_f):
			DirAccess.remove_absolute(ruta_f)


func _snapshot_estado() -> Dictionary:
	return {
		"valores": Ajustes.valores.duplicate(true),
		"ruta": Ajustes.ruta,
		"persistir": Ajustes.persistir,
		"max_fps": Engine.max_fps,
	}


func _restaurar_estado(previo: Dictionary) -> void:
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.ruta = String(previo["ruta"])
	Ajustes.persistir = bool(previo["persistir"])
	Ajustes.aplicar(false)
	Engine.max_fps = int(previo["max_fps"])
	_limpiar_tmp()


func test_graficos_guardado_y_migracion(_arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot_estado()
	_limpiar_tmp()
	# Guardado antiguo sin claves V2-2 y con vsync bool antiguo.
	var viejo: Dictionary = Guardado.nuevo()
	viejo["version"] = 2
	for clave_nueva: String in ["iconos_mando", "auto_apuntado", "umbral_gatillo", "zona_muerta_der",
			"vibracion_fuerza", "luz_mando", "vsync_modo", "fps_max", "brillo_calidad", "particulas",
			"luces_max", "mostrar_fps"]:
		viejo["ajustes"].erase(clave_nueva)
	viejo["ajustes"]["vsync"] = false
	viejo["meta"]["datos"] = 42
	var f: FileAccess = FileAccess.open(RUTA_TMP, FileAccess.WRITE)
	if f == null:
		_restaurar_estado(previo)
		return "No se pudo crear guardado temporal"
	f.store_string(JSON.stringify(viejo, "", true, true))
	f.close()

	var leido: Dictionary = Guardado.leer(RUTA_TMP)
	if int(leido["meta"]["datos"]) != 42:
		_restaurar_estado(previo)
		return "El guardado antiguo perdió meta.datos al migrar"
	if String(leido["ajustes"].get("vsync_modo", "")) != "apagado":
		_restaurar_estado(previo)
		return "vsync=false antiguo debería migrar a vsync_modo='apagado' (fue %s)" % String(leido["ajustes"].get("vsync_modo", ""))
	for clave_def: String in ["iconos_mando", "vsync_modo", "fps_max", "brillo_calidad", "particulas", "luces_max", "mostrar_fps"]:
		if not leido["ajustes"].has(clave_def):
			_restaurar_estado(previo)
			return "Falta la clave aditiva %s al cargar guardado antiguo" % clave_def

	# Ida y vuelta de cambios gráficos.
	Ajustes.ruta = RUTA_TMP
	Ajustes.persistir = true
	Ajustes.valores = (leido["ajustes"] as Dictionary).duplicate(true)
	Ajustes.cambiar("vsync_modo", "adaptativo")
	Ajustes.cambiar("fps_max", 144)
	Ajustes.cambiar("brillo_calidad", "bajo")
	Ajustes.cambiar("particulas", 50)
	Ajustes.cambiar("luces_max", 20)
	Ajustes.cambiar("mostrar_fps", true)
	var recargado: Dictionary = Guardado.leer(RUTA_TMP)
	var aj: Dictionary = recargado["ajustes"]
	if String(aj["vsync_modo"]) != "adaptativo" or not bool(aj["vsync"]):
		_restaurar_estado(previo)
		return "No persistió vsync_modo='adaptativo' o no sincronizó vsync=true"
	if int(aj["fps_max"]) != 144 or String(aj["brillo_calidad"]) != "bajo" or int(aj["particulas"]) != 50 or int(aj["luces_max"]) != 20 or not bool(aj["mostrar_fps"]):
		_restaurar_estado(previo)
		return "No persistieron todos los ajustes gráficos en Guardado"
	_restaurar_estado(previo)
	return ""


func test_fps_max_y_vsync_modos(_arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot_estado()
	Ajustes.persistir = false
	Ajustes.valores["fps_max"] = 120
	Ajustes.aplicar(false)
	if Engine.max_fps != 120:
		_restaurar_estado(previo)
		return "Engine.max_fps debería ser 120 (fue %d)" % Engine.max_fps
	Ajustes.valores["fps_max"] = 0
	Ajustes.aplicar(false)
	if Engine.max_fps != 0:
		_restaurar_estado(previo)
		return "Engine.max_fps debería volver a 0 sin límite (fue %d)" % Engine.max_fps
	if Ajustes.modo_vsync_de("apagado") != DisplayServer.VSYNC_DISABLED:
		_restaurar_estado(previo)
		return "modo_vsync_de('apagado') incorrecto"
	if Ajustes.modo_vsync_de("encendido") != DisplayServer.VSYNC_ENABLED:
		_restaurar_estado(previo)
		return "modo_vsync_de('encendido') incorrecto"
	if Ajustes.modo_vsync_de("adaptativo") != DisplayServer.VSYNC_ADAPTIVE:
		_restaurar_estado(previo)
		return "modo_vsync_de('adaptativo') incorrecto"
	if Ajustes.modo_vsync_de("mailbox") != DisplayServer.VSYNC_MAILBOX:
		_restaurar_estado(previo)
		return "modo_vsync_de('mailbox') incorrecto"
	_restaurar_estado(previo)
	return ""


func test_particulas_y_luces_max_y_brillo(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot_estado()
	Ajustes.persistir = false
	Ajustes.valores["particulas"] = 50
	if Particulas.cantidad_escalada(20) != 10:
		_restaurar_estado(previo)
		return "Particulas.cantidad_escalada(20) al 50% debe dar 10"
	var p: Node2D = Particulas.crear(&"chispas_cian", true)
	if not p is CPUParticles2D:
		p.free()
		_restaurar_estado(previo)
		return "Particulas.crear(..., true) debe devolver CPUParticles2D"
	var cpu: CPUParticles2D = p as CPUParticles2D
	var esperado: int = Particulas.cantidad_escalada(int(DatosArte.PARTICULAS[&"chispas_cian"]["cantidad"]))
	if cpu.amount != esperado:
		cpu.free()
		_restaurar_estado(previo)
		return "CPUParticles2D.amount=%d no coincide con cantidad escalada=%d" % [cpu.amount, esperado]
	cpu.free()

	Ajustes.valores["luces_max"] = 20
	if Luces.tope() != 20:
		_restaurar_estado(previo)
		return "Luces.tope() debería ser 20"
	var padre: Node2D = Node2D.new()
	arbol.root.add_child(padre)
	var lista: Array = []
	for idx: int in range(30):
		var luz: PointLight2D = PointLight2D.new()
		luz.position = Vector2(float(idx) * 10.0, 0.0)
		padre.add_child(luz)
		lista.append(luz)
	var activas: int = Luces.repartir(lista, Vector2.ZERO)
	padre.free()
	if activas != 20:
		_restaurar_estado(previo)
		return "Luces.repartir debería activar exactamente 20 luces con luces_max=20 (activó %d)" % activas

	var env: Environment = Environment.new()
	Luces.aplicar_brillo(env, "bajo")
	var intensidad_baja: float = env.glow_intensity
	Luces.aplicar_brillo(env, "alto")
	if not env.glow_enabled or env.glow_intensity <= intensidad_baja:
		_restaurar_estado(previo)
		return "Luces.aplicar_brillo('alto') debe superar a 'bajo'"
	_restaurar_estado(previo)
	return ""


func test_info_gpu_headless_y_integrada(_arbol: SceneTree) -> String:
	var headless: Dictionary = InfoGpu.detectar()
	var resumen_hl: String = InfoGpu.resumen(headless)
	var log_hl: String = InfoGpu.linea_log(headless)
	if resumen_hl != "—" or not log_hl.begins_with("GPU: "):
		return "Resumen/log headless inesperado: '%s' / '%s'" % [resumen_hl, log_hl]
	if log_hl.contains("ERROR") or log_hl.contains("WARNING"):
		return "linea_log no puede contener ERROR ni WARNING: %s" % log_hl
	var dedicada: Dictionary = {
		"headless": false,
		"nombre": "NVIDIA GeForce RTX 4060 Laptop GPU",
		"vendor": "NVIDIA Corporation",
		"tipo": RenderingDevice.DEVICE_TYPE_DISCRETE_GPU,
		"driver": "d3d12",
	}
	if InfoGpu.es_integrada(dedicada):
		return "RTX dedicada marcada incorrectamente como integrada"
	var integrada: Dictionary = {
		"headless": false,
		"nombre": "Intel(R) UHD Graphics",
		"vendor": "Intel",
		"tipo": RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU,
		"driver": "d3d12",
	}
	if not InfoGpu.es_integrada(integrada):
		return "Intel integrada no detectada como integrada"
	var resumen_int: String = InfoGpu.resumen(integrada)
	if not resumen_int.contains("Intel") or not resumen_int.contains("d3d12"):
		return "Resumen GPU incompleto: %s" % resumen_int
	return ""


func test_opciones_graficos_navegables(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot_estado()
	Ajustes.persistir = false
	var escena: PackedScene = load("res://src/main.tscn") as PackedScene
	var pantalla: PantallaPrincipal = escena.instantiate() as PantallaPrincipal
	pantalla.persistir = false
	arbol.root.add_child(pantalla)
	await arbol.process_frame
	PanelOpciones.abrir(pantalla, pantalla._menu)
	PanelOpciones.graficos(pantalla)
	await arbol.process_frame
	var foco: Control = pantalla.get_viewport().gui_get_focus_owner()
	if foco == null or not pantalla._caja.is_ancestor_of(foco):
		pantalla.queue_free()
		_restaurar_estado(previo)
		return "PanelOpciones.graficos no dejó el foco dentro de la caja"
	var visitados: Array[Control] = []
	for _paso: int in range(12):
		var actual: Control = pantalla.get_viewport().gui_get_focus_owner()
		if actual == null:
			pantalla.queue_free()
			_restaurar_estado(previo)
			return "Se perdió el foco al navegar en Gráficos"
		if not actual in visitados:
			visitados.append(actual)
		var vecino: Control = actual.find_next_valid_focus()
		if vecino != null:
			vecino.grab_focus()
	pantalla.queue_free()
	await arbol.process_frame
	_restaurar_estado(previo)
	if visitados.size() < 4:
		return "Muy pocos controles navegables en Gráficos: %d" % visitados.size()
	return ""


## V2-pulido: el aviso de gráfica integrada solo sale si se pidió alto rendimiento (preferencia de Windows).
func test_aviso_integrada_solo_si_se_pidio_alto_rendimiento(_arbol: SceneTree) -> String:
	var integrada: Dictionary = {"headless": false, "nombre": "Intel(R) Iris(R) Xe Graphics", "vendor": "Intel",
		"tipo": RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, "driver": "d3d12"}
	var dedicada: Dictionary = {"headless": false, "nombre": "NVIDIA GeForce RTX 4060 Laptop GPU", "vendor": "NVIDIA",
		"tipo": RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, "driver": "d3d12"}
	var fallos: PackedStringArray = []
	if InfoGpu.avisar_integrada(integrada, false):
		fallos.append("avisa sin haber pedido alto rendimiento")
	if not InfoGpu.avisar_integrada(integrada, true):
		fallos.append("no avisa con alto rendimiento pedido e integrada en uso")
	if InfoGpu.avisar_integrada(dedicada, true):
		fallos.append("avisa con la dedicada en uso")
	if InfoGpu.avisar_integrada(InfoGpu.detectar(), true):
		fallos.append("avisa sin pantalla")
	for valor: String in ["GpuPreference=2;", "GpuPreference = 2;", "SwapEffectUpgradeEnable=1;GpuPreference=2;"]:
		if not InfoGpu.pide_alto_rendimiento(valor):
			fallos.append("no reconoce «%s»" % valor)
	for valor: String in ["", "GpuPreference=1;", "GpuPreference=0;"]:
		if InfoGpu.pide_alto_rendimiento(valor):
			fallos.append("toma «%s» por alto rendimiento" % valor)
	var salida: String = "\r\nHKEY_CURRENT_USER\\Software\\Microsoft\\DirectX\\UserGpuPreferences\r\n    C:\\juego\\NULL-RUNNER.exe    REG_SZ    GpuPreference=2;\r\n\r\n"
	if InfoGpu.valor_de_reg(salida) != "GpuPreference=2;":
		fallos.append("lee mal la salida de reg: «%s»" % InfoGpu.valor_de_reg(salida))
	if InfoGpu.valor_de_reg("ERROR: no se encuentra") != "":
		fallos.append("lee un valor donde no lo hay")
	if InfoGpu.preferencia_windows() != "":
		fallos.append("sin pantalla no debe consultar el registro")
	return "; ".join(fallos)
