class_name RegistroErrores
extends Logger

## V2.2 (errores sin cierre brusco): registro propio de errores y avisos del motor en user://logs/errores.log, con una
## cabecera por sesión (versión del juego, del motor, sistema y GPU) y rotación a errores.1.log al pasar de ~200 KB.
## Lo instala Vigia al arrancar normal (no en --bot, --perf ni en las pruebas, que tienen sus propios registros). Además
## cuenta los errores que vienen de las cinemáticas (src/cine/): Vigia salta la escena en vez de dejarla colgada.

var ruta: String = DatosPlataforma.REGISTRO_RUTA
var max_bytes: int = DatosPlataforma.REGISTRO_MAX_BYTES
var _mutex: Mutex = Mutex.new()
var _errores_cine: int = 0
var _lineas: int = 0
## Un error al escribir el propio registro no vuelve a entrar aquí (sin bucles).
var _escribiendo: bool = false


## Crea el registro, escribe la cabecera de la sesión y lo engancha al motor. Devuelve el registro.
static func instalar(destino: String = DatosPlataforma.REGISTRO_RUTA, gpu: String = "") -> RegistroErrores:
	var registro: RegistroErrores = RegistroErrores.new()
	registro.ruta = destino
	registro.escribir(registro.cabecera(gpu))
	OS.add_logger(registro)
	return registro


func cabecera(gpu: String) -> String:
	var motor: Dictionary = Engine.get_version_info()
	return "=== %s · NULL//RUNNER %s · Godot %s · %s · %s ===" % [Time.get_datetime_string_from_system(), PanelCreditos.version(),
		String(motor.get("string", "")), OS.get_name(), gpu if not gpu.is_empty() else "GPU: —"]


func _log_error(funcion: String, archivo: String, linea: int, codigo: String, detalle: String, _notificar: bool, tipo: int, _trazas: Array[ScriptBacktrace]) -> void:
	var nombre: String = "WARNING" if tipo == Logger.ERROR_TYPE_WARNING else ("SCRIPT ERROR" if tipo == Logger.ERROR_TYPE_SCRIPT else "ERROR")
	var texto: String = "%s %s %s:%d %s %s" % [Time.get_time_string_from_system(), nombre, archivo, linea, funcion, detalle if not detalle.is_empty() else codigo]
	_mutex.lock()
	if tipo != Logger.ERROR_TYPE_WARNING and archivo.contains("src/cine/"):
		_errores_cine += 1
	_mutex.unlock()
	escribir(texto)


## Errores de cinemáticas desde la última consulta (y se ponen a cero).
func tomar_errores_cine() -> int:
	_mutex.lock()
	var cuantos: int = _errores_cine
	_errores_cine = 0
	_mutex.unlock()
	return cuantos


func lineas_escritas() -> int:
	return _lineas


## Añade una línea; si el archivo pasa del máximo, lo rota (errores.1.log) antes de escribir.
func escribir(texto: String) -> void:
	_mutex.lock()
	if _escribiendo:
		_mutex.unlock()
		return
	_escribiendo = true
	var carpeta: String = ruta.get_base_dir()
	if not DirAccess.dir_exists_absolute(carpeta):
		DirAccess.make_dir_recursive_absolute(carpeta)
	if FileAccess.file_exists(ruta):
		var tamano: int = 0
		var lectura: FileAccess = FileAccess.open(ruta, FileAccess.READ)
		if lectura != null:
			tamano = lectura.get_length()
			lectura.close()
		if tamano + texto.length() > max_bytes:
			var rotado: String = ruta.get_basename() + ".1." + ruta.get_extension()
			if FileAccess.file_exists(rotado):
				DirAccess.remove_absolute(rotado)
			DirAccess.rename_absolute(ruta, rotado)
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.READ_WRITE if FileAccess.file_exists(ruta) else FileAccess.WRITE)
	if archivo != null:
		archivo.seek_end()
		archivo.store_line(texto)
		archivo.close()
		_lineas += 1
	_escribiendo = false
	_mutex.unlock()
