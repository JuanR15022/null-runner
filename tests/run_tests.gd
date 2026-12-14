extends SceneTree

## Las pruebas que pasan de este tiempo se señalan para acelerarlas.
const LENTO_MS: int = 2000


class ContadorErroresScript extends Logger:
	var _cantidad: int = 0
	var _cerrojo: Mutex = Mutex.new()

	func _log_error(_funcion: String, _archivo: String, _linea: int, _codigo: String, _motivo: String,
			_avisa_editor: bool, tipo: int, _trazas: Array[ScriptBacktrace]) -> void:
		if tipo == Logger.ERROR_TYPE_SCRIPT:
			_cerrojo.lock()
			_cantidad += 1
			_cerrojo.unlock()

	func cantidad() -> int:
		_cerrojo.lock()
		var total: int = _cantidad
		_cerrojo.unlock()
		return total


func _initialize() -> void:
	call_deferred("_ejecutar", "res://tests")


func _ejecutar(directorio: String) -> void:
	var errores: ContadorErroresScript = ContadorErroresScript.new()
	OS.add_logger(errores)
	var total: int = 0
	var fallas: int = 0
	var archivos: PackedStringArray = DirAccess.get_files_at(directorio)
	# Opcional: -- --solo=test_armas,test_hub para correr solo esos archivos.
	var solo: PackedStringArray = []
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--solo="):
			solo = argumento.get_slice("=", 1).split(",")
	for archivo: String in archivos:
		if not archivo.begins_with("test_") or not archivo.ends_with(".gd"):
			continue
		if not solo.is_empty() and not archivo.get_basename() in solo:
			continue
		var errores_antes: int = errores.cantidad()
		var guion: GDScript = load(directorio.path_join(archivo)) as GDScript
		if guion == null or not guion.can_instantiate():
			total += 1
			print("FALLA ", archivo, " (carga)")
			fallas += 1
			continue
		var prueba: RefCounted = guion.new()
		if errores.cantidad() != errores_antes:
			total += 1
			fallas += 1
			print("FALLA ", archivo, " (SCRIPT ERROR durante la preparación)")
			continue
		var inicio: int = Time.get_ticks_msec()
		for metodo: Dictionary in guion.get_script_method_list():
			var nombre: String = metodo["name"]
			if not nombre.begins_with("test_"):
				continue
			total += 1
			var inicio_metodo: int = Time.get_ticks_msec()
			errores_antes = errores.cantidad()
			var resultado: Variant = await prueba.call(nombre, self)
			if errores.cantidad() != errores_antes:
				var detalle: String = ": " + resultado if resultado is String and not resultado.is_empty() else ""
				resultado = "SCRIPT ERROR durante la prueba" + detalle
			var tardanza: int = Time.get_ticks_msec() - inicio_metodo
			if tardanza >= LENTO_MS:
				print("Lento ", archivo, " / ", nombre, ": ", tardanza, " ms")
			if resultado is String and resultado.is_empty():
				print("PASA ", archivo, " / ", nombre)
			else:
				fallas += 1
				print("FALLA ", archivo, " / ", nombre, ": ", resultado)
		print("Tiempo ", archivo, ": ", Time.get_ticks_msec() - inicio, " ms")
	print("Pruebas: ", total - (min(total, fallas)), "/", total, " | fallos: ", fallas)
	OS.remove_logger(errores)
	quit(0 if total > 0 and fallas == 0 else 1)
