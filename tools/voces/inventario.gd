extends SceneTree

## V2.6: inventario de las líneas que pueden tener voz hablada. Recorre los datos reales del juego (DatosInventarioVoces) y
## escribe logs/voces_inventario.json para el generador de voces: por línea, clave (= nombre del archivo en minúsculas),
## personaje, contexto, texto en español y caracteres; las líneas con formato (%d, %s) van aparte. Imprime el resumen por
## contexto y por personaje. Desde un APPDATA aislado:
##   ./tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tools/voces/inventario.gd

const SALIDA: String = "res://logs/voces_inventario.json"


func _initialize() -> void:
	call_deferred("_generar")


func _generar() -> void:
	# Los autoloads están disponibles después del arranque; los datos se cargan en ese momento (usan autoloads).
	var datos: GDScript = load("res://src/datos/inventario_voces.gd") as GDScript
	if datos == null or not datos.can_instantiate():
		printerr("No se pudo cargar el inventario")
		quit(1)
		return
	var inventario: Dictionary = datos.call("construir")
	var lineas: Array = inventario["lineas"]
	var resumen: Dictionary = inventario["resumen"]
	var total_caracteres: int = 0
	for fila: Dictionary in lineas:
		total_caracteres += int(fila["caracteres"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA.get_base_dir()))
	var archivo: FileAccess = FileAccess.open(SALIDA, FileAccess.WRITE)
	if archivo == null:
		printerr("No se pudo escribir ", SALIDA)
		quit(1)
		return
	archivo.store_string(JSON.stringify({
		"version": 1,
		"carpeta": "res://assets/voces/<idioma>/<clave en minusculas>.ogg",
		"total_lineas": lineas.size(),
		"total_caracteres": total_caracteres,
		"lineas": lineas,
		"con_formato": inventario["con_formato"],
		"resumen": resumen,
	}, "\t", false))
	archivo.close()
	print("== Inventario de voces: %d líneas, %d caracteres (%d con formato, aparte) -> %s ==" % [lineas.size(), total_caracteres, (inventario["con_formato"] as Array).size(), SALIDA])
	_tabla("Por contexto", resumen["por_contexto"])
	_tabla("Por personaje", resumen["por_personaje"])
	quit(0)


func _tabla(titulo: String, tabla: Dictionary) -> void:
	print("-- ", titulo, " (líneas / caracteres) --")
	var claves: Array = tabla.keys()
	claves.sort_custom(func(a: String, b: String) -> bool: return int(tabla[a]["caracteres"]) > int(tabla[b]["caracteres"]))
	for clave: String in claves:
		print("  %-20s %5d %8d" % [clave, int(tabla[clave]["lineas"]), int(tabla[clave]["caracteres"])])
