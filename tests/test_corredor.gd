extends RefCounted


func test_script_error_falla_solo_su_prueba(_arbol: SceneTree) -> String:
	var salida: Array = []
	var codigo: int = OS.execute(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--log-file", "user://logs/prueba-corredor.log",
		"-s", "tests/casos_corredor/ejecutar.gd"], salida, true)
	var registro: String = str(salida[0]) if not salida.is_empty() else ""
	if codigo != 1 or not registro.contains("FALLA test_error_deliberado.gd / test_error_en_auxiliar: SCRIPT ERROR") \
			or not registro.contains("PASA test_error_deliberado.gd / test_siguiente_prueba_sana") \
			or not registro.contains("Pruebas: 1/2 | fallos: 1"):
		return "El subproceso debía señalar una sola falla (código %d). %s" % [codigo, registro]
	return ""
