extends RefCounted

## V2.2 (listo para Steam): capa de plataforma. Sin Steam es nula (cero errores y avisos); con un «Steam» falso inyectado
## recibe los logros al desbloquearse y al re-sincronizar; cada logro tiene su API name único y store/logros.csv está al
## día; el registro de errores escribe cabecera y rota al pasar del máximo.


## Imita lo que usa la capa de GodotSteam: steamInitEx, setAchievement, storeStats, setStatInt, getPersonaName...
class SteamFalso extends Object:
	var logros: Array[String] = []
	var estadisticas: Dictionary = {}
	var guardados: int = 0
	var callbacks: int = 0
	var cerrado: bool = false
	var arranca: bool = true

	func steamInitEx() -> Dictionary:
		return {"status": 0 if arranca else 2, "verbal": "falso"}

	func setAchievement(nombre: String) -> bool:
		logros.append(nombre)
		return true

	func storeStats() -> bool:
		guardados += 1
		return true

	func setStatInt(nombre: String, valor: int) -> bool:
		estadisticas[nombre] = valor
		return true

	func getPersonaName() -> String:
		return "Jugadora"

	func run_callbacks() -> void:
		callbacks += 1

	func steamShutdown() -> void:
		cerrado = true


class Recolector extends Logger:
	var lineas: Array[String] = []
	var _mutex: Mutex = Mutex.new()

	func _log_error(_funcion: String, archivo: String, linea: int, _codigo: String, detalle: String, _notificar: bool, _tipo: int, _trazas: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		lineas.append("%s:%d %s" % [archivo, linea, detalle])
		_mutex.unlock()


func test_capa_nula_sin_errores(_arbol: SceneTree) -> String:
	var recolector: Recolector = Recolector.new()
	OS.add_logger(recolector)
	var fallos: PackedStringArray = []
	if Plataforma.iniciar():
		fallos.append("hay plataforma sin Steam")
	if Plataforma.nombre() != "nula" or Plataforma.desbloquear_logro(&"primer_jefe") or Plataforma.fijar_estadistica("STAT_PARTIDAS", 3):
		fallos.append("la nula hace algo")
	if Plataforma.sincronizar_logros({"logros": ["primer_jefe"]}) != 0 or not Plataforma.nombre_usuario().is_empty():
		fallos.append("sincronizar sin plataforma")
	Plataforma.procesar()
	Plataforma.cerrar()
	OS.remove_logger(recolector)
	if not recolector.lineas.is_empty():
		fallos.append("errores o avisos: %s" % recolector.lineas[0])
	return "; ".join(fallos)


func test_steam_simulado_recibe_los_logros(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var falso: SteamFalso = SteamFalso.new()
	if not Plataforma.iniciar(falso) or Plataforma.nombre() != "steam" or Plataforma.nombre_usuario() != "Jugadora":
		fallos.append("no inicia con el Steam falso")
	# Desbloquear en el juego lo manda a Steam una sola vez, con su API name.
	var historia: Dictionary = {"logros": [], "contadores": {}}
	var meta: Dictionary = Juego.meta
	Juego.meta = Juego.meta.duplicate(true)
	if not Logros.desbloquear(historia, &"primer_jefe"):
		fallos.append("el juego no lo desbloqueó")
	Logros.desbloquear(historia, &"primer_jefe")
	if falso.logros != ["ACH_PRIMER_JEFE"] or falso.guardados < 1:
		fallos.append("Steam recibió %s" % str(falso.logros))
	# Re-sincronizar al arrancar: los ya logrados que Steam no tenía.
	Plataforma.iniciar(falso)
	falso.logros.clear()
	var enviados: int = Plataforma.sincronizar_logros({"logros": ["primer_jefe", "final_a", "no_existe"]})
	if enviados != 2 or not "ACH_FINAL_A" in falso.logros:
		fallos.append("re-sincronizar: %d %s" % [enviados, str(falso.logros)])
	if Plataforma.sincronizar_estadisticas({"partidas": 12, "victorias": 2}) != 2 or int(falso.estadisticas.get("STAT_PARTIDAS", 0)) != 12:
		fallos.append("estadísticas")
	Plataforma.procesar()
	if falso.callbacks != 1:
		fallos.append("callbacks")
	Plataforma.cerrar()
	if not falso.cerrado or Plataforma.hay_plataforma():
		fallos.append("no cierra")
	# Un Steam que no arranca (cliente cerrado) deja la capa nula.
	var apagado: SteamFalso = SteamFalso.new()
	apagado.arranca = false
	if Plataforma.iniciar(apagado):
		fallos.append("Steam sin arrancar cuenta como plataforma")
	Plataforma.cerrar()
	Juego.meta = meta
	falso.free()
	apagado.free()
	return "; ".join(fallos)


func test_api_names_unicos_y_csv_al_dia(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var vistos: Dictionary = {}
	var formato: RegEx = RegEx.create_from_string("^[A-Z0-9_]{1,64}$")
	for id: StringName in DatosLogros.LOGROS:
		var api: String = DatosPlataforma.api_logro(id)
		if formato.search(api) == null:
			fallos.append("API name raro: %s" % api)
		if vistos.has(api):
			fallos.append("API name repetido: %s" % api)
		vistos[api] = true
	for id: StringName in DatosPlataforma.LOGROS_OCULTOS:
		if not DatosLogros.LOGROS.has(id):
			fallos.append("oculto que no existe: %s" % id)
	# store/logros.csv: una fila por logro con su API name, textos es/en y oculto (tools/gen_logros_steam.gd la regenera).
	var archivo: FileAccess = FileAccess.open("res://store/logros.csv", FileAccess.READ)
	if archivo == null:
		return "falta store/logros.csv"
	var cabecera: PackedStringArray = archivo.get_csv_line()
	if cabecera.size() < 6 or cabecera[0] != "api_name":
		fallos.append("cabecera %s" % str(cabecera))
	var filas: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 6:
			filas[fila[0]] = fila
	for id: StringName in DatosLogros.LOGROS:
		var fila: PackedStringArray = filas.get(DatosPlataforma.api_logro(id), PackedStringArray())
		if fila.is_empty():
			fallos.append("falta %s en store/logros.csv (corre tools/gen_logros_steam.gd)" % id)
		elif fila[2].is_empty() or fila[4].is_empty():
			fallos.append("%s sin nombre" % id)
	if filas.size() != DatosLogros.LOGROS.size():
		fallos.append("store/logros.csv tiene %d filas y hay %d logros" % [filas.size(), DatosLogros.LOGROS.size()])
	return "; ".join(fallos)


func test_registro_de_errores_con_cabecera_y_rotacion(_arbol: SceneTree) -> String:
	var ruta: String = "user://logs/test_errores.log"
	var rotado: String = "user://logs/test_errores.1.log"
	for archivo: String in [ruta, rotado]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(archivo)
	var fallos: PackedStringArray = []
	var registro: RegistroErrores = RegistroErrores.new()
	registro.ruta = ruta
	registro.max_bytes = 2048
	registro.escribir(registro.cabecera("GPU: prueba"))
	var cabecera: String = FileAccess.get_file_as_string(ruta)
	if not cabecera.contains(PanelCreditos.version()) or not cabecera.contains("GPU: prueba"):
		fallos.append("cabecera sin versión o GPU: %s" % cabecera)
	registro._log_error("funcion", "res://src/cine/cinematica.gd", 10, "ERR", "falló algo", false, Logger.ERROR_TYPE_SCRIPT, [])
	if registro.tomar_errores_cine() != 1 or registro.tomar_errores_cine() != 0:
		fallos.append("errores de cinemática")
	for vez: int in range(80):
		registro.escribir("línea de relleno número %d para pasar del máximo" % vez)
	if not FileAccess.file_exists(rotado):
		fallos.append("no rotó")
	var tamano: int = FileAccess.get_file_as_bytes(ruta).size()
	if tamano > 2048:
		fallos.append("pasa del máximo: %d" % tamano)
	for archivo: String in [ruta, rotado]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(archivo)
	return "; ".join(fallos)
