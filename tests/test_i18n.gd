extends RefCounted

## V2.2 (listo para Steam): español e inglés completos. Ninguna clave vacía en es o en, ninguna clave duplicada, toda clave
## usada con tr("…") / translate("…") en src/ existe en i18n/textos.csv, y ningún texto visible escrito a pelo en el
## código (`.text = "…"` con letras; los formatos como "%d %%" no cuentan).

const CSV: String = "res://i18n/textos.csv"
## Literales que no son texto para traducir (nombres propios del motor, separadores).
const PERMITIDOS: Array[String] = ["Godot Engine"]


func _tabla() -> Dictionary:
	var tabla: Dictionary = {}
	var archivo: FileAccess = FileAccess.open(CSV, FileAccess.READ)
	if archivo == null:
		return tabla
	var cabecera: PackedStringArray = archivo.get_csv_line()
	tabla["__cabecera"] = cabecera
	var duplicadas: Array[String] = []
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() == 0 or (fila.size() == 1 and fila[0].is_empty()):
			continue
		if tabla.has(fila[0]):
			duplicadas.append(fila[0])
		tabla[fila[0]] = fila
	tabla["__duplicadas"] = duplicadas
	return tabla


func _scripts(carpeta: String) -> Array[String]:
	var lista: Array[String] = []
	for archivo: String in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd"):
			lista.append(carpeta.path_join(archivo))
	for sub: String in DirAccess.get_directories_at(carpeta):
		lista.append_array(_scripts(carpeta.path_join(sub)))
	return lista


func test_ninguna_clave_vacia_ni_duplicada(_arbol: SceneTree) -> String:
	var tabla: Dictionary = _tabla()
	var cabecera: PackedStringArray = tabla.get("__cabecera", PackedStringArray())
	if cabecera.size() < 3 or cabecera[1] != "es" or cabecera[2] != "en":
		return "cabecera del csv: %s" % str(cabecera)
	var vacias: Array[String] = []
	for clave: String in tabla:
		if clave.begins_with("__"):
			continue
		var fila: PackedStringArray = tabla[clave]
		if fila.size() < 3 or fila[1].strip_edges().is_empty() or fila[2].strip_edges().is_empty():
			vacias.append(clave)
	var fallos: PackedStringArray = []
	if not vacias.is_empty():
		fallos.append("vacías: %s" % ", ".join(vacias))
	if not (tabla["__duplicadas"] as Array).is_empty():
		fallos.append("duplicadas: %s" % str(tabla["__duplicadas"]))
	return "; ".join(fallos)


func test_toda_clave_usada_existe(_arbol: SceneTree) -> String:
	var tabla: Dictionary = _tabla()
	var patron: RegEx = RegEx.create_from_string("\\b(?:tr|translate)\\(\\s*\"([A-Z][A-Z0-9_]*)\"\\s*\\)")
	var faltan: Array[String] = []
	for ruta: String in _scripts("res://src"):
		var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
		for indice: int in range(lineas.size()):
			for encontrado: RegExMatch in patron.search_all(lineas[indice]):
				var clave: String = encontrado.get_string(1)
				if not tabla.has(clave):
					faltan.append("%s (%s:%d)" % [clave, ruta.get_file(), indice + 1])
	return "" if faltan.is_empty() else "claves sin fila en textos.csv: %s" % ", ".join(faltan)


func test_traducciones_cargadas_en_los_dos_idiomas(_arbol: SceneTree) -> String:
	var tabla: Dictionary = _tabla()
	var previo: String = TranslationServer.get_locale()
	var fallos: PackedStringArray = []
	for clave: String in ["OPCIONES_ACCESIBILIDAD", "CRED_IA", "ERROR_GUARDADO_LEER", "MANDO_DESCONECTADO", "OPCION_VOL_VOCES"]:
		var fila: PackedStringArray = tabla.get(clave, PackedStringArray())
		if fila.size() < 3:
			fallos.append("%s sin fila" % clave)
			continue
		for indice: int in [1, 2]:
			TranslationServer.set_locale(["", "es", "en"][indice])
			if TranslationServer.translate(clave) != fila[indice]:
				fallos.append("%s en %s no está importada (¿--import?)" % [clave, ["", "es", "en"][indice]])
	TranslationServer.set_locale(previo)
	return "; ".join(fallos)


func test_sin_textos_visibles_a_pelo(_arbol: SceneTree) -> String:
	# `.text = "…"`, `placeholder_text = "…"` o `tooltip_text = "…"` con un literal que tenga letras de verdad.
	var patron: RegEx = RegEx.create_from_string("(?:\\.text|placeholder_text|tooltip_text)\\s*=\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
	var formato: RegEx = RegEx.create_from_string("%[-+0-9.]*[sdfvxXc%]|\\\\[ntr\"\\\\]")
	var letras: RegEx = RegEx.create_from_string("[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]")
	var a_pelo: Array[String] = []
	for ruta: String in _scripts("res://src"):
		var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
		for indice: int in range(lineas.size()):
			var linea: String = lineas[indice]
			if linea.strip_edges().begins_with("#"):
				continue
			for encontrado: RegExMatch in patron.search_all(linea):
				var literal: String = encontrado.get_string(1)
				if literal in PERMITIDOS:
					continue
				if letras.search(formato.sub(literal, "", true)) != null:
					a_pelo.append("%s:%d «%s»" % [ruta.get_file(), indice + 1, literal])
	return "" if a_pelo.is_empty() else "texto visible sin tr(): %s" % ", ".join(a_pelo)
