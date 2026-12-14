extends RefCounted

## V2.2 (guardado en la nube): los ajustes de la máquina (vídeo, audio, teclas) viven en su propio archivo (ajustes.json),
## fuera de la nube. Si no existe, se migran desde el guardado; el guardado antiguo sigue cargando intacto y conserva su
## copia de los ajustes; la escritura es atómica (.tmp y .bak) y un archivo roto cae a su .bak o a lo del guardado.

const GUARDADO: String = "user://test_ajustes_archivo.json"
const PROPIO: String = "user://test_ajustes_archivo.ajustes.json"


func _limpiar() -> void:
	for ruta: String in [GUARDADO, PROPIO]:
		for sufijo: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(ruta + sufijo):
				DirAccess.remove_absolute(ruta + sufijo)


func _preparar() -> Dictionary:
	_limpiar()
	var previo: Dictionary = {"valores": Ajustes.valores.duplicate(true), "ruta": Ajustes.ruta, "persistir": Ajustes.persistir,
		"archivo": Ajustes.archivo_ajustes}
	Ajustes.ruta = GUARDADO
	Ajustes.archivo_ajustes = PROPIO
	Ajustes.persistir = true
	return previo


func _restaurar(previo: Dictionary) -> void:
	Ajustes.valores.clear()
	Ajustes.valores.merge(previo["valores"])
	Ajustes.ruta = previo["ruta"]
	Ajustes.archivo_ajustes = previo["archivo"]
	Ajustes.persistir = previo["persistir"]
	Ajustes.aplicar_teclas()
	Ajustes.aplicar(false)
	TranslationServer.set_locale(String(Ajustes.valores.get("idioma", "es")))
	_limpiar()


func test_migracion_desde_el_guardado_antiguo(_arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	var fallos: PackedStringArray = []
	# Guardado de antes de la V2.2: ajustes dentro, sin claves nuevas y con progreso.
	var antiguo: Dictionary = Guardado.nuevo()
	antiguo["meta"]["datos"] = 77
	var ajustes_viejos: Dictionary = antiguo["ajustes"]
	for clave: String in ["vol_interfaz", "vol_voces", "tamano_texto", "daltonismo", "velocidad_juego", "pausa_foco"]:
		ajustes_viejos.erase(clave)
	ajustes_viejos["vol_musica"] = 0.25
	ajustes_viejos["teclas"] = {"dash": {"teclado": "k:%d" % KEY_K}}
	# Se escribe a mano: Guardado.escribir ya no acepta un esquema sin las claves nuevas.
	var viejo: FileAccess = FileAccess.open(GUARDADO, FileAccess.WRITE)
	viejo.store_string(JSON.stringify(antiguo, "", true, true))
	viejo.close()
	var texto_original: String = FileAccess.get_file_as_string(GUARDADO)
	# Arranque: lo que hace Ajustes._ready (valores del guardado y, sin archivo propio, se crea con ellos).
	var leido: Dictionary = Guardado.leer(GUARDADO)
	if int(leido["meta"]["datos"]) != 77:
		fallos.append("el guardado antiguo no carga")
	Ajustes.valores = leido["ajustes"]
	if Ajustes.cargar_archivo():
		fallos.append("leyó un archivo que no existía")
	if not FileAccess.file_exists(PROPIO):
		fallos.append("no creó ajustes.json")
	var propio: Dictionary = Ajustes.leer_archivo(PROPIO)
	if not is_equal_approx(float(propio.get("vol_musica", 0.0)), 0.25) or String(propio.get("teclas", {}).get("dash", {}).get("teclado", "")) != "k:%d" % KEY_K:
		fallos.append("migración: %s" % str(propio.get("teclas")))
	if int(propio.get("tamano_texto", 0)) != 100 or String(propio.get("daltonismo", "")) != "apagado":
		fallos.append("claves nuevas sin su valor de serie")
	if FileAccess.get_file_as_string(GUARDADO) != texto_original:
		fallos.append("migrar tocó el guardado")
	_restaurar(previo)
	return "; ".join(fallos)


func test_el_archivo_propio_manda_y_el_guardado_sigue_valido(_arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	var fallos: PackedStringArray = []
	Ajustes.valores = Guardado.nuevo()["ajustes"]
	Ajustes.cambiar("vol_sfx", 0.35)
	Ajustes.cambiar("tamano_texto", 130)
	Ajustes.cambiar("tamano_texto", 100)
	# El guardado tiene su copia (esquema válido para versiones anteriores) y el propio, lo mismo.
	var guardado: Dictionary = Guardado.leer(GUARDADO)
	if not Guardado._valido(guardado) or not is_equal_approx(float(guardado["ajustes"]["vol_sfx"]), 0.35):
		fallos.append("el guardado no conserva los ajustes")
	if not is_equal_approx(float(Ajustes.leer_archivo(PROPIO).get("vol_sfx", 0.0)), 0.35):
		fallos.append("el propio no se escribió")
	if not FileAccess.file_exists(PROPIO + ".bak") or FileAccess.file_exists(PROPIO + ".tmp"):
		fallos.append("escritura sin .bak o con .tmp suelto")
	# Otra máquina (la nube trae un guardado con otros ajustes): manda el archivo propio de esta.
	var nube: Dictionary = Guardado.leer(GUARDADO)
	nube["ajustes"]["vol_sfx"] = 0.9
	nube["ajustes"]["modo_pantalla"] = "sin_bordes"
	Guardado.escribir(nube, GUARDADO)
	Ajustes.valores = Guardado.leer(GUARDADO)["ajustes"]
	if not Ajustes.cargar_archivo() or not is_equal_approx(float(Ajustes.valores["vol_sfx"]), 0.35):
		fallos.append("los ajustes de la nube pisaron los de la máquina")
	# Un archivo roto cae a su .bak; tipos equivocados se ignoran.
	var roto: FileAccess = FileAccess.open(PROPIO, FileAccess.WRITE)
	roto.store_string("{roto")
	roto.close()
	Ajustes.valores = Guardado.nuevo()["ajustes"]
	if not Ajustes.cargar_archivo():
		fallos.append("no cayó al .bak")
	var raro: FileAccess = FileAccess.open(PROPIO, FileAccess.WRITE)
	raro.store_string(JSON.stringify({"version": 1, "ajustes": {"vol_sfx": "mucho", "tamano_texto": 150.0, "clave_futura": true}}))
	raro.close()
	Ajustes.valores = Guardado.nuevo()["ajustes"]
	Ajustes.cargar_archivo()
	if Ajustes.valores["vol_sfx"] is String or not Ajustes.valores["tamano_texto"] is int or int(Ajustes.valores["tamano_texto"]) != 150:
		fallos.append("tipos: %s / %s" % [str(Ajustes.valores["vol_sfx"]), str(Ajustes.valores["tamano_texto"])])
	_restaurar(previo)
	return "; ".join(fallos)


func test_sin_archivo_propio_en_otras_rutas(_arbol: SceneTree) -> String:
	var previo: Dictionary = _preparar()
	Ajustes.archivo_ajustes = ""
	var ruta: String = Ajustes.ruta_ajustes()
	Ajustes.ruta = Guardado.RUTA
	var real: String = Ajustes.ruta_ajustes()
	_restaurar(previo)
	if not ruta.is_empty():
		return "una ruta de pruebas crearía %s" % ruta
	return "" if real == Ajustes.RUTA_AJUSTES else "ruta real: %s" % real
