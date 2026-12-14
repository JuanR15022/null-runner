extends SceneTree

## Uso: -- <carpeta con los informes del simulador> <ruta de BALANCE.md>
## Lee todos los .json de la carpeta (el grupo es lo que va antes del primer "__" del nombre), escribe el informe
## conservando la sección de cambios escrita a mano y muestra los objetivos por la salida.
func _initialize() -> void:
	# Diferido y con load(): AnalisisBalance usa datos que nombran autoloads (Juego), que aún no existen al compilar.
	call_deferred("_ejecutar")


func _ejecutar() -> void:
	var analisis: GDScript = load("res://src/bot/analisis_balance.gd") as GDScript
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	if argumentos.size() < 2:
		printerr("Uso: -- <carpeta> <BALANCE.md>")
		quit(2)
		return
	var carpeta: String = argumentos[0]
	var destino: String = argumentos[1]
	var lotes: Array = []
	var nombres: PackedStringArray = DirAccess.get_files_at(carpeta)
	nombres.sort()
	for nombre: String in nombres:
		if not nombre.ends_with(".json"):
			continue
		var leido: Variant = JSON.parse_string(FileAccess.get_file_as_string(carpeta.path_join(nombre)))
		if leido is Dictionary:
			lotes.append({"grupo": nombre.get_slice("__", 0), "informe": leido})
		else:
			printerr("Informe ilegible: ", nombre)
	if lotes.is_empty():
		printerr("No hay informes en ", carpeta)
		quit(1)
		return
	var anterior: String = FileAccess.get_file_as_string(destino) if FileAccess.file_exists(destino) else ""
	var archivo: FileAccess = FileAccess.open(destino, FileAccess.WRITE)
	if archivo == null:
		printerr("No se pudo escribir ", destino)
		quit(1)
		return
	archivo.store_string(analisis.call("markdown", lotes, analisis.call("extraer_cambios", anterior)))
	archivo.close()
	for fila: Dictionary in analisis.call("objetivos", lotes):
		var cumple: Variant = fila["cumple"]
		print("%-9s %s: %s" % ["SIN DATOS" if cumple == null else ("SI" if cumple else "NO"), fila["nombre"], fila["valor"]])
	print("Informe escrito en ", destino)
	# Fase 8R: comprobación dura: ninguna pelea de jefe pasa de DatosJefes.PELEA_MAXIMA.
	var largas: String = analisis.call("peleas_largas", lotes)
	if largas != "":
		printerr("Pelea de jefe demasiado larga: ", largas)
		quit(1)
		return
	quit(0)
