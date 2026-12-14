extends SceneTree

## V2.2: genera store/logros.csv (la tabla para crear los logros en Steamworks) a partir de DatosLogros, DatosPlataforma
## y los textos LOGRO_<ID> / DESC_LOGRO_<ID> de i18n/textos.csv. Volver a correrlo cada vez que cambien los logros:
##   ./tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tools/gen_logros_steam.gd
## Columnas: api_name, id, nombre_es, descripcion_es, nombre_en, descripcion_en, oculto (1/0), icono (archivo de 256x256).

const SALIDA: String = "res://store/logros.csv"


func _initialize() -> void:
	var textos: Dictionary = _textos()
	var lineas: PackedStringArray = ["api_name,id,nombre_es,descripcion_es,nombre_en,descripcion_en,oculto,icono"]
	for id: StringName in DatosLogros.LOGROS:
		var clave: String = String(id).to_upper()
		var nombre: PackedStringArray = textos.get("LOGRO_" + clave, PackedStringArray(["", "", ""]))
		var descripcion: PackedStringArray = textos.get("DESC_LOGRO_" + clave, PackedStringArray(["", "", ""]))
		var campos: Array[String] = [DatosPlataforma.api_logro(id), String(id), nombre[1], descripcion[1], nombre[2], descripcion[2],
			"1" if id in DatosPlataforma.LOGROS_OCULTOS else "0", "logro_%s.png" % String(id)]
		var celdas: PackedStringArray = []
		for campo: String in campos:
			celdas.append(_celda(campo))
		lineas.append(",".join(celdas))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA.get_base_dir()))
	var archivo: FileAccess = FileAccess.open(SALIDA, FileAccess.WRITE)
	if archivo == null:
		printerr("No se pudo escribir ", SALIDA)
		quit(1)
		return
	archivo.store_string("\n".join(lineas) + "\n")
	archivo.close()
	print("store/logros.csv: ", DatosLogros.LOGROS.size(), " logros")
	quit(0)


func _textos() -> Dictionary:
	var tabla: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return tabla
	archivo.get_csv_line()
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3:
			tabla[fila[0]] = fila
	return tabla


static func _celda(texto: String) -> String:
	if texto.contains(",") or texto.contains("\"") or texto.contains("\n"):
		return "\"" + texto.replace("\"", "\"\"") + "\""
	return texto
