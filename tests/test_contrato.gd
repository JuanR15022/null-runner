extends RefCounted

func test_contratos_fuente(_arbol: SceneTree) -> String:
	var carpetas: Array[String] = ["res://src"]
	var azar: RegEx = RegEx.new()
	azar.compile(r"(?<![\w.])(randf|randi|randf_range|randi_range|randomize)\s*\(")
	while not carpetas.is_empty():
		var ruta: String = carpetas.pop_back()
		for carpeta: String in DirAccess.get_directories_at(ruta):
			carpetas.append(ruta.path_join(carpeta))
		for archivo: String in DirAccess.get_files_at(ruta):
			var nombre: String = ruta.path_join(archivo)
			if archivo.ends_with(".gd"):
				var guion: String = FileAccess.get_file_as_string(nombre)
				if azar.search(guion) != null or ".shuffle(" in guion or ".pick_random(" in guion or ("RandomNumberGenerator.new(" in guion and archivo != "juego.gd"):
					return "Azar global en " + nombre
				if "Input." in guion and not archivo in ["control_humano.gd", "salida_mando.gd", "tipo_mando.gd"] and not ruta.begins_with("res://src/ui"):
					return "Entrada fuera del adaptador en " + nombre
			elif archivo.ends_with(".tscn"):
				if FileAccess.get_file_as_string(nombre).count("[node ") != 1:
					return "Escena con hijos en " + nombre
	return ""
