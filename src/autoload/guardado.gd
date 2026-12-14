extends Node

const RUTA: String = "user://guardado.json"
const VERSION: int = 3

## Fase 6: se emite tras cada escritura correcta (el menú muestra el aviso de guardado automático).
signal guardado(ruta: String)

var historia: Dictionary
var ajustes_iniciales: Dictionary
## V2-3: el guardado del disco es de una versión más nueva que el juego: no se toca ni se pisa (se avisa y se arranca limpio).
var version_futura: bool = false
## V2-3: rutas cuyo guardado antiguo no se pudo migrar: no se escriben mientras sigan con esa versión (se conserva el original).
var _sin_escribir: Dictionary = {}
## B-025: intentos y espera entre intentos al renombrar el .tmp sobre el guardado.
const RENOMBRAR_INTENTOS: int = 3
const RENOMBRAR_ESPERA_MS: int = 30
## Renombrado del .tmp al archivo final; las pruebas lo cambian para simular el fallo de Windows (B-025).
var renombrar: Callable = func(desde: String, hasta: String) -> Error: return DirAccess.rename_absolute(desde, hasta)


## V2.2 (errores sin cierre brusco): se emite cuando no se pudo escribir un guardado por un fallo del disco (lleno, sin
## permiso, bloqueado). Lo que había en memoria se conserva en `pendientes` y `reintentar_pendientes()` lo vuelve a intentar.
signal fallo_escritura(ruta: String, error: Error)
var pendientes: Dictionary = {}
## V2.2: motivo de la última lectura que no pudo usar el archivo ("corrupto" o "" si fue bien) y el del arranque (el menú
## lo enseña una vez con opciones; el original queda en `.bak`).
var ultimo_fallo: String = ""
var aviso_inicio: String = ""

# --- V2.3: ranuras de guardado (DatosRanuras) ---
## `RUTA` es «el guardado del juego»: desde V2.3 es el archivo de la ranura de campaña activa (`ruta_real`). El archivo
## antiguo `user://guardado.json` solo se lee una vez para migrarlo a la ranura 1 y no se vuelve a tocar.
signal ranura_cambiada(ranura: int)
var ranura_activa: int = 1
## Carpeta de las ranuras y archivo global (las pruebas usan los suyos).
var carpeta_ranuras: String = DatosRanuras.CARPETA
var ruta_global: String = DatosRanuras.GLOBAL
## Lo global en memoria: {"historia": {...}, "meta": {...}} (logros, contadores, récords, galería, Armería, Arcade).
var _global: Dictionary = {"historia": {}, "meta": {}}
## Resultado de la migración del guardado antiguo en este arranque: {} si no hubo; si la hubo, "prueba" (la partida que
## había era de prueba y pasó a la ranura PRUEBA) y "rescatada" (la partida normal anterior volvió desde su copia).
var migracion: Dictionary = {}


func _ready() -> void:
	var sin_disco: bool = "--bot" in OS.get_cmdline_user_args() or "--perf" in OS.get_cmdline_user_args()
	var fallo_migracion: String = ""
	if not sin_disco:
		cargar_global()
		migrar_ranuras()
		fallo_migracion = ultimo_fallo
	var datos: Dictionary = nuevo() if sin_disco else leer()
	aviso_inicio = ultimo_fallo if not ultimo_fallo.is_empty() else fallo_migracion
	historia = datos["historia"]
	ajustes_iniciales = datos["ajustes"]
	Juego.meta = datos["meta"]


func nuevo() -> Dictionary:
	return {
		"version": VERSION,
		"meta": {"datos": 0, "nodos": {}, "partidas": 0, "victorias": 0, "finales": [], "sobrecarga": false,
			# V2-3 (esquema v3): récords de los modos arcade (los usan fases posteriores).
			"records_arcade": {"infinito": [], "sprint": []}},
		"historia": {"dialogos_vistos": {}, "bit_en_hub": false, "intro_vista": false,
			"fragmentos": [], "series": [], "escondidos": {}, "escondidos_hub": [],
			# Fase X2: variantes, logros, récords, galería, cosméticos, encargos, contratos y hub que crece.
			"armas": [], "habilidades": [], "seleccion": {}, "logros": [], "contadores": {}, "records": {}, "vistos": [],
			"eventos_distintos": [], "cosmeticos": {"visor": "cian", "estela": "cian"}, "colores": [], "encargo": {},
			"contratos_activos": [], "contratos_desbloqueados": [], "premios_serie": [], "artefacto_inicial": "",
			"retirada_extra": 0, "hub_abiertas": [], "hub_nuevas": [], "visitas_hub": 0,
			# V2-3 (esquema v3): aspectos, personajes y armería vista en el Archivo (armas, módulos y legendarios descubiertos).
			"skins": [], "skin": {}, "personajes": [], "armeria_vista": []},
		"ajustes": {
			"vol_master": 0.8, "vol_musica": 0.7, "vol_sfx": 0.9, "pantalla_completa": true,
			"resolucion": "1280x720", "efectos_pantalla": true, "teclas": {},
			# Fase 6 (opciones): modo de ventana, V-Sync, sacudida 0-1, glitch/destellos, idioma, vibración y stick.
			"modo_pantalla": "completa", "vsync": true, "sacudida": 1.0, "destellos": true, "idioma": "es",
			"vibracion": true, "zona_muerta": 0.25, "sensibilidad": 1.0,
			# V2-2: mandos (DualSense/Xbox) y opciones gráficas (claves aditivas, sin cambiar VERSION).
			"iconos_mando": "auto", "auto_apuntado": false, "umbral_gatillo": 0.35, "zona_muerta_der": 0.25,
			"vibracion_fuerza": 1.0, "luz_mando": true, "ayuda_apuntado": false,
			"vsync_modo": "encendido", "fps_max": 0, "brillo_calidad": "alto", "particulas": 100,
			"luces_max": 40, "mostrar_fps": false,
			# V2.2 (rendimiento; aditivas, de serie = preset «alto», el aspecto de siempre). "preset" NO va aquí: si falta,
			# Ajustes lo detecta (primer arranque) o lo deduce de lo guardado (DatosGraficos).
			"destellos_luz": 10, "fondo_animado": "completo", "onda": true, "sombras": false,
			"escala_resolucion": 100, "brillo": 1.0, "gamma": 1.0, "renderizador": "auto",
			# V2.2 (listo para Steam; aditivas): buses de interfaz y voces, foco de la ventana, apuntado del stick derecho,
			# ataque fijo y Accesibilidad (por defecto = el juego de siempre).
			"vol_interfaz": 1.0, "vol_voces": 1.0, "silenciar_foco": true, "pausa_foco": true,
			# V2.6 (voces habladas; aditiva): sí = suenan las voces pregrabadas que existan; no = como siempre.
			"voces_habladas": true,
			"sensibilidad_apuntado": 1.0, "invertir_x": false, "invertir_y": false, "ataque_alternar": false,
			"tamano_texto": 100, "subtitulos": false, "subtitulos_tamano": 100, "subtitulos_fondo": false,
			"daltonismo": "apagado", "daltonismo_filtro": false, "reducir_destellos": false, "velocidad_juego": 100,
			"asistido_dano": 0, "asistido_invulnerable": false, "asistido_apuntado": false, "contraste_alto": false,
			"sin_inversion": false,
		},
		"partida": null,
		# V2-5 (aditivo, sin cambiar VERSION): partida del Arcade en curso; nunca pisa la de la historia.
		"partida_arcade": null,
	}


## Lee un guardado. `RUTA` es la ranura activa (con lo global encima); cualquier otra ruta, ese archivo tal cual.
func leer(ruta: String = RUTA) -> Dictionary:
	var datos: Dictionary = _leer_archivo(ruta_real(ruta))
	if ruta == RUTA:
		DatosRanuras.fusionar(datos, _global)
	return datos


func _leer_archivo(ruta: String) -> Dictionary:
	ultimo_fallo = ""
	var estado: Dictionary = _examinar_archivo(ruta)
	if not estado["datos"].is_empty():
		if _recuperar_temporal(estado["archivo"], ruta) != OK:
			return nuevo()
		_sin_escribir.erase(ruta)
		return estado["datos"]
	if estado["fallo"] == "futuro":
		version_futura = true
		print("Guardado de una versión más nueva que el juego: se conserva el original.")
	elif estado["fallo"] == "corrupto":
		ultimo_fallo = "corrupto"
		var anterior: int = _version_antigua(ruta)
		if anterior > 0:
			respaldo_version(ruta, anterior)
			_sin_escribir[ruta] = true
	_resguardar_ilegible(estado)
	return nuevo()


## Valida el mismo contenido que se usará al cargar. Si solo existe el temporal, lo inspecciona sin promoverlo.
func _examinar_archivo(ruta: String) -> Dictionary:
	var archivo: String = _archivo_existente(ruta)
	var estado: Dictionary = {"archivo": archivo, "ruta": ruta, "datos": {}, "fallo": ""}
	if not FileAccess.file_exists(archivo):
		return estado
	var lectura: FileAccess = FileAccess.open(archivo, FileAccess.READ)
	var json: JSON = JSON.new()
	if lectura == null:
		estado["fallo"] = "corrupto"
		return estado
	var contenido: String = lectura.get_as_text()
	lectura.close()
	if json.parse(contenido) != OK or not json.data is Dictionary:
		estado["fallo"] = "corrupto"
		return estado
	var version: Variant = json.data.get("version")
	if (version is int or version is float) and version > VERSION:
		estado["fallo"] = "futuro"
		return estado
	var datos: Dictionary = _migrar(json.data)
	if not _valido(datos):
		estado["fallo"] = "corrupto"
		return estado
	# JSON representa todos los números como float. Restauramos los contadores del esquema.
	datos["version"] = VERSION
	for clave: String in ["datos", "partidas", "victorias"]:
		datos["meta"][clave] = int(datos["meta"][clave])
	_normalizar_nodos(datos["meta"]["nodos"])
	_normalizar_ajustes(datos["ajustes"])
	_normalizar_partida(datos)
	_normalizar_arcade(datos)
	estado["datos"] = datos
	return estado


func _archivo_existente(ruta: String) -> String:
	return ruta if FileAccess.file_exists(ruta) else ruta + ".tmp"


func _recuperar_temporal(archivo: String, ruta: String) -> Error:
	return OK if archivo == ruta else DirAccess.rename_absolute(archivo, ruta)


func _resguardar_ilegible(estado: Dictionary) -> void:
	if String(estado["fallo"]).is_empty():
		return
	var respaldo: String = String(estado["ruta"]) + ".bak"
	if not FileAccess.file_exists(respaldo):
		DirAccess.copy_absolute(estado["archivo"], respaldo)


## Versión (1..VERSION-1) del guardado que hay en `ruta`, o 0 si no hay, no se lee o ya es la actual (o futura).
func _version_antigua(ruta: String) -> int:
	if not FileAccess.file_exists(ruta):
		return 0
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(ruta)) != OK or not json.data is Dictionary:
		return 0
	var version: Variant = json.data.get("version", 0)
	if not (version is int or version is float) or version < 0 or version >= VERSION:
		return 0
	return maxi(1, int(version))


## Ruta de la copia de un guardado de la versión `version` (`user://guardado.v2.bak`).
static func ruta_respaldo(ruta: String, version: int) -> String:
	return ruta.get_basename() + ".v%d.bak" % version


## V2-3: copia del guardado original antes de escribirlo migrado, una sola vez por versión (nunca pisa una anterior).
func respaldo_version(ruta: String, version: int) -> Error:
	var copia: String = ruta_respaldo(ruta, version)
	if FileAccess.file_exists(copia):
		return OK
	return DirAccess.copy_absolute(ruta, copia)


## Escribe un guardado. `RUTA` es la ranura activa (y lo global va además a su archivo).
func escribir(datos: Dictionary, ruta: String = RUTA) -> Error:
	if ruta != RUTA:
		return _escribir_archivo(datos, ruta)
	DirAccess.make_dir_recursive_absolute(carpeta_ranuras)
	# Lo global se une en memoria antes de escribir (si el disco falla, no se pierde: va con el reintento).
	if _valido(datos):
		DatosRanuras.fusionar(_global_como_datos(), DatosRanuras.extraer_global(datos))
	var resultado: Error = _escribir_archivo(datos, ruta_real(ruta))
	if resultado == OK:
		var global: Error = _escribir_global()
		if global != OK:
			fallo_escritura.emit(ruta_global, global)
	return resultado


func _escribir_archivo(datos: Dictionary, ruta: String) -> Error:
	if not _valido(datos):
		return ERR_INVALID_DATA
	if FileAccess.file_exists(ruta):
		var anterior: JSON = JSON.new()
		if anterior.parse(FileAccess.get_file_as_string(ruta)) == OK and anterior.data is Dictionary:
			var version: Variant = anterior.data.get("version")
			if (version is int or version is float) and version > VERSION:
				return ERR_UNAVAILABLE
		var antigua: int = _version_antigua(ruta)
		if antigua > 0:
			if _sin_escribir.has(ruta):
				return ERR_UNAVAILABLE
			# Antes de pisar un guardado de una versión anterior queda su copia (`guardado.v<N>.bak`).
			var copia: Error = respaldo_version(ruta, antigua)
			if copia != OK:
				return copia
	var temporal: String = ruta + ".tmp"
	var archivo: FileAccess = FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		return _fallo_disco(datos, ruta, FileAccess.get_open_error())
	var serializable: Dictionary = datos.duplicate(true)
	if serializable["partida"] != null:
		# Los enteros de 64 bits no pueden pasar por el float del lector JSON.
		serializable["partida"]["semilla"] = str(int(serializable["partida"]["semilla"]))
	if serializable.get("partida_arcade") is Dictionary:
		serializable["partida_arcade"]["semilla"] = str(int(serializable["partida_arcade"]["semilla"]))
	archivo.store_string(JSON.stringify(serializable, "", true, true))
	archivo.flush()
	var resultado: Error = archivo.get_error()
	archivo.close()
	if resultado != OK:
		DirAccess.remove_absolute(temporal)
		return _fallo_disco(datos, ruta, resultado)
	# B-025: en Windows el renombrado falla si otro programa tiene el archivo abierto (antivirus, copia en la nube);
	# se reintenta y, si sigue fallando y el principal ya no existe, el .tmp completo es la única copia: se deja
	# en su sitio (leer() lo recupera). Solo se borra si el principal sigue intacto.
	for intento: int in range(RENOMBRAR_INTENTOS):
		if intento > 0:
			OS.delay_msec(RENOMBRAR_ESPERA_MS)
		resultado = renombrar.call(temporal, ruta)
		if resultado == OK:
			break
	if resultado != OK:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(temporal)
		return _fallo_disco(datos, ruta, resultado)
	pendientes.erase(ruta)
	guardado.emit(ruta)
	return resultado


## V2.2: un fallo del disco al escribir no pierde nada: los datos quedan pendientes (en memoria) y se avisa.
func _fallo_disco(datos: Dictionary, ruta: String, error: Error) -> Error:
	pendientes[ruta] = datos.duplicate(true)
	fallo_escritura.emit(ruta, error)
	return error


## V2.2: vuelve a escribir lo que no se pudo guardar. Devuelve cuántos quedan pendientes.
func reintentar_pendientes() -> int:
	var de_ranura: bool = false
	for ruta: String in pendientes.keys():
		var datos: Dictionary = pendientes[ruta]
		if escribir(datos, ruta) == OK and ruta.begins_with(carpeta_ranuras):
			de_ranura = true
	# V2.3: una ranura que por fin se escribió lleva también lo global (ya unido en memoria) a su archivo.
	if de_ranura:
		var global: Error = _escribir_global()
		if global != OK:
			fallo_escritura.emit(ruta_global, global)
	return pendientes.size()


## Fase 6 (opciones): borra el progreso (meta, historia y partida) dejando antes una copia `.bak` del archivo.
## Conserva los ajustes. Devuelve OK si quedó la copia (o no había nada que copiar) y el archivo nuevo.
## V2.3: con `RUTA` borra la ranura de campaña activa; lo global (logros, Armería, récords) es de la cuenta y se queda.
func borrar_progreso(ruta: String = RUTA) -> Error:
	var real: String = ruta_real(ruta)
	_sin_escribir.erase(real)
	if FileAccess.file_exists(real):
		var copia: Error = DirAccess.copy_absolute(real, real + ".bak")
		if copia != OK:
			return copia
	var limpio: Dictionary = nuevo()
	if ruta == RUTA:
		DatosRanuras.fusionar(limpio, _global)
	limpio["ajustes"] = Ajustes.valores
	var resultado: Error = escribir(limpio, ruta)
	if resultado == OK:
		# En los mismos diccionarios: el hub y la partida abiertos tienen la historia y la meta por referencia.
		_volcar_progreso(limpio)
		ModoPrueba.rebasar(Juego.meta, historia)
	return resultado


## Progreso que se escribe: el de memoria o, durante una partida de prueba, la instantánea de antes de empezarla
## (V2.1: nada de lo que pase en ella llega al disco). Los huecos de partida van vacíos.
func _base() -> Dictionary:
	var datos: Dictionary = {
		"version": VERSION, "meta": Juego.meta, "historia": historia,
		"ajustes": Ajustes.valores, "partida": null, "partida_arcade": null,
	}
	var capa: Dictionary = ModoPrueba.instantanea()
	if not capa.is_empty():
		datos["meta"] = capa["meta"]
		datos["historia"] = capa["historia"]
	return datos


## `hueco` (V2-5): "partida" (historia) o "partida_arcade" (Arcade); el otro hueco se conserva tal como está en el disco.
## V2.3 (B-054): una partida de prueba (marcada `modo_prueba`, o `de_prueba` al vaciar su hueco) NUNCA se escribe en el
## guardado de campaña: va al archivo de prueba (`ruta_prueba`), y en el de campaña solo se escribe el progreso (la
## instantánea), con sus dos huecos tal como estaban. Así «Continuar» sigue llevando a la partida normal.
func guardar_partida(partida_actual: Variant, ruta: String = RUTA, hueco: String = "partida", de_prueba: bool = false) -> Error:
	var prueba: bool = de_prueba or (partida_actual is Dictionary and bool((partida_actual as Dictionary).get("modo_prueba", false)))
	var datos: Dictionary = _base_con_partidas(ruta)
	if datos.is_empty():
		return ERR_UNAVAILABLE
	if not prueba:
		datos[hueco] = partida_actual
		if hueco == "partida":
			if partida_actual is Dictionary:
				datos["guardada_en"] = Time.get_unix_time_from_system()
			else:
				datos.erase("guardada_en")
		return escribir(datos, ruta)
	var resultado: Error = escribir(datos, ruta)
	if resultado != OK:
		return resultado
	return _guardar_prueba(partida_actual, ruta, hueco)


## Escribe (o vacía) un hueco del archivo de prueba; sin ninguna partida dentro, el archivo se quita.
func _guardar_prueba(partida_actual: Variant, ruta: String, hueco: String) -> Error:
	var destino: String = ruta_prueba(ruta)
	var datos: Dictionary = _base()
	for otro: String in DatosRanuras.HUECOS:
		datos[otro] = _hueco_archivo(destino, otro)
	datos[hueco] = partida_actual
	if datos["partida"] == null and datos["partida_arcade"] == null:
		pendientes.erase(destino)
		return DirAccess.remove_absolute(destino) if FileAccess.file_exists(destino) else OK
	if ruta == RUTA:
		DirAccess.make_dir_recursive_absolute(carpeta_ranuras)
	return _escribir_archivo(datos, destino)


## Guarda el progreso (meta e historia) sin tocar las partidas en curso.
func guardar_meta(ruta: String = RUTA) -> Error:
	var datos: Dictionary = _base_con_partidas(ruta)
	return ERR_UNAVAILABLE if datos.is_empty() else escribir(datos, ruta)


## Una escritura de meta, Arcade o PRUEBA no cambia cuándo se guardó la partida de historia.
## Un archivo de una versión más nueva no se toca ({}). Uno ilegible se reemplaza por el progreso de memoria (el aviso
## del arranque ofrece «Seguir con un guardado nuevo»), dejando antes su copia `.bak` con el contenido dañado.
func _base_con_partidas(ruta: String) -> Dictionary:
	var real: String = ruta_real(ruta)
	var estado: Dictionary = _examinar_ranura(ranura_activa) if ruta == RUTA else _examinar_archivo(real)
	if estado["fallo"] == "futuro":
		return {}
	if estado["fallo"] == "corrupto" and not FileAccess.file_exists(real + ".bak") \
			and DirAccess.copy_absolute(estado["archivo"], real + ".bak") != OK:
		# V2.5 (revisión Codex, P2): un `.bak` válido de una copia o un borrado anterior no se pisa con lo dañado.
		return {}
	var anterior: Dictionary = estado["datos"]
	if not anterior.is_empty() and _recuperar_temporal(estado["archivo"], real) != OK:
		return {}
	estado["archivo"] = real
	var datos: Dictionary = _base()
	for hueco: String in DatosRanuras.HUECOS:
		datos[hueco] = anterior.get(hueco)
	# V2.5 (revisión Codex, P2): si el archivo de la ranura está dañado, el hueco ilegible se descarta pero el otro
	# (por ejemplo la partida Arcade) se conserva desde el archivo, como hacen `_hueco_archivo` y la v2.4.
	if estado["fallo"] == "corrupto":
		for hueco: String in DatosRanuras.HUECOS:
			if datos[hueco] == null:
				datos[hueco] = _hueco_archivo(String(estado["archivo"]), hueco)
	if datos["partida"] is Dictionary:
		datos["guardada_en"] = _fecha_historia(estado)
	return datos


func _fecha_historia(estado: Dictionary) -> float:
	var marca: Variant = estado["datos"].get("guardada_en")
	# V2.5 (revisión Codex, 2.ª ronda, B-085): de un archivo dañado del que se rescata la historia (estado sin datos), la
	# fecha sale del propio JSON si se puede leer; la fecha del archivo es la del último guardado de meta o Arcade y
	# haría que «Continuar» eligiera esta campaña antigua por delante de la última jugada.
	if estado["datos"].is_empty() and FileAccess.file_exists(String(estado["archivo"])):
		var json: JSON = JSON.new()
		if json.parse(FileAccess.get_file_as_string(String(estado["archivo"]))) == OK and json.data is Dictionary:
			marca = (json.data as Dictionary).get("guardada_en")
	if (marca is int or marca is float) and is_finite(float(marca)) and marca > 0:
		return float(marca)
	return float(FileAccess.get_modified_time(estado["archivo"]))


func _hueco_archivo(ruta: String, hueco: String) -> Variant:
	if not FileAccess.file_exists(ruta):
		return _leer_archivo(ruta).get(hueco) if FileAccess.file_exists(ruta + ".tmp") else null
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(ruta)) != OK or not json.data is Dictionary:
		return null
	var datos: Dictionary = json.data
	var version: Variant = datos.get("version")
	if (version is int or version is float) and int(version) == VERSION:
		var valor: Variant = datos.get(hueco)
		return valor if valor is Dictionary and partida_valida(valor) else null
	return _leer_archivo(ruta).get(hueco)


## Partida de prueba guardada (hueco "partida" o "partida_arcade") o null.
func partida_prueba(ruta: String = RUTA, hueco: String = "partida") -> Variant:
	var valor: Variant = _hueco_archivo(ruta_prueba(ruta), hueco)
	if valor is Dictionary:
		# Los números vuelven del JSON como float: se dejan como al leer un guardado (también el marcador del Arcade).
		var envuelta: Dictionary = {"partida": null, "partida_arcade": valor}
		_normalizar_arcade(envuelta)
	return valor


# --- V2.3: ranuras ---

## Archivo de una ranura: 1..DatosRanuras.CAMPANA (campaña) o DatosRanuras.PRUEBA.
func ruta_ranura(ranura: int) -> String:
	return carpeta_ranuras.path_join("prueba.json" if ranura == DatosRanuras.PRUEBA else "ranura_%d.json" % ranura)


## Archivo real de una ruta: `RUTA` es la ranura activa; cualquier otra ruta es ella misma.
func ruta_real(ruta: String) -> String:
	return ruta_ranura(ranura_activa) if ruta == RUTA else ruta


## Archivo de la partida de prueba que acompaña a un guardado: la ranura PRUEBA o, para otra ruta, `<ruta>.prueba.json`.
func ruta_prueba(ruta: String) -> String:
	return ruta_ranura(DatosRanuras.PRUEBA) if ruta == RUTA else ruta.get_basename() + ".prueba.json"


func _global_como_datos() -> Dictionary:
	return {"historia": _global["historia"], "meta": _global["meta"]}


## Lee el archivo global (y la ranura activa que recuerda). Sin archivo o ilegible: vacío (se rehace al guardar).
func cargar_global() -> void:
	_global = {"historia": {}, "meta": {}}
	ranura_activa = 1
	var json: JSON = JSON.new()
	if FileAccess.file_exists(ruta_global) and json.parse(FileAccess.get_file_as_string(ruta_global)) == OK and json.data is Dictionary:
		var datos: Dictionary = json.data
		for seccion: String in ["historia", "meta"]:
			if datos.get(seccion) is Dictionary:
				_global[seccion] = datos[seccion]
		var activa: Variant = datos.get("ranura_activa", 1)
		if (activa is int or activa is float) and _entero_entre(activa, 1, DatosRanuras.CAMPANA):
			ranura_activa = int(activa)
		return
	# Sin archivo global (borrado, ilegible o no se pudo escribir): se rehace con lo que guardan las ranuras, para que
	# una ranura nueva no deje los récords o los logros de las demás por debajo de un global vacío.
	for ranura: int in range(1, DatosRanuras.CAMPANA + 1):
		var guardada: Dictionary = datos_ranura(ranura)
		if not guardada.is_empty():
			DatosRanuras.fusionar(_global_como_datos(), DatosRanuras.extraer_global(guardada))


func _escribir_global() -> Error:
	DirAccess.make_dir_recursive_absolute(ruta_global.get_base_dir())
	var temporal: String = ruta_global + ".tmp"
	var archivo: FileAccess = FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		return FileAccess.get_open_error()
	archivo.store_string(JSON.stringify({"version": DatosRanuras.VERSION_GLOBAL, "ranura_activa": ranura_activa,
		"historia": _global["historia"], "meta": _global["meta"]}, "", true, true))
	archivo.flush()
	var resultado: Error = archivo.get_error()
	archivo.close()
	if resultado != OK:
		DirAccess.remove_absolute(temporal)
		return resultado
	for intento: int in range(RENOMBRAR_INTENTOS):
		if intento > 0:
			OS.delay_msec(RENOMBRAR_ESPERA_MS)
		resultado = DirAccess.rename_absolute(temporal, ruta_global)
		if resultado == OK:
			break
	if resultado != OK:
		DirAccess.remove_absolute(temporal)
	return resultado


## Un hueco que no puede estar en una ranura de campaña (partida de prueba o de otro modo) se descarta como un Arcade
## ilegible: no invalida la historia ni la meta de la ranura.
func _examinar_ranura(ranura: int) -> Dictionary:
	var estado: Dictionary = _examinar_archivo(ruta_ranura(ranura))
	var datos: Dictionary = estado["datos"]
	if ranura != DatosRanuras.PRUEBA:
		for hueco: String in DatosRanuras.HUECOS:
			var partida: Variant = datos.get(hueco)
			if partida is Dictionary and (ModoPrueba.marcada(partida) or DatosArcade.REGLAS.get(StringName(partida["modo"]), {}).get("hueco") != hueco):
				datos[hueco] = null
	return estado


## Guardado de una ranura sin modificar el disco ni la campaña activa. {} si no hay o no se puede cargar.
func datos_ranura(ranura: int) -> Dictionary:
	return _examinar_ranura(ranura)["datos"]


## Resumen de una ranura para su tarjeta (DatosRanuras.resumen) con su número y si es la activa.
func resumen_ranura(ranura: int) -> Dictionary:
	var estado: Dictionary = _examinar_ranura(ranura)
	_resguardar_ilegible(estado)
	var resumen: Dictionary = DatosRanuras.resumen(estado["datos"])
	resumen["ranura"] = ranura
	resumen["activa"] = ranura == ranura_activa
	if ranura == DatosRanuras.PRUEBA:
		# La PRUEBA no es una campaña: de su archivo solo cuenta la partida (ni finales ni tiempo de ninguna campaña).
		resumen["vacia"] = not resumen["en_curso"] and not resumen["arcade_en_curso"]
		resumen["prueba"] = true
		resumen["activa"] = false
		resumen["tiempo"] = resumen["tiempo_partida"]
		resumen["finales"] = []
		resumen["root"] = 0
	elif not estado["datos"].is_empty():
		resumen["vacia"] = false
	resumen["ilegible"] = estado["fallo"]
	if not String(estado["fallo"]).is_empty():
		resumen["vacia"] = false
	return resumen


## ¿Alguna ranura de campaña tiene una partida de la historia a medias?
func hay_partida_en_curso() -> bool:
	return not ranuras_para_continuar().is_empty()


## Solo campañas con historia válida, de la última guardada a la más antigua. La activa gana los empates.
func ranuras_para_continuar() -> Array[int]:
	var fechas: Dictionary = {}
	var ranuras: Array[int] = []
	for ranura: int in range(1, DatosRanuras.CAMPANA + 1):
		var estado: Dictionary = _examinar_ranura(ranura)
		_resguardar_ilegible(estado)
		if estado["datos"].get("partida") is Dictionary:
			fechas[ranura] = _fecha_historia(estado)
			ranuras.append(ranura)
	ranuras.sort_custom(func(a: int, b: int) -> bool:
		if fechas[a] != fechas[b]:
			return fechas[a] > fechas[b]
		if a == ranura_activa or b == ranura_activa:
			return a == ranura_activa and a != b
		return a < b)
	return ranuras


## Carga y activa solo si el hueco sigue siendo utilizable en este instante.
func cargar_partida_ranura(ranura: int, hueco: String = "partida") -> Variant:
	if Juego.prueba or not _entero_entre(ranura, 1, DatosRanuras.CAMPANA):
		return null
	var estado: Dictionary = _examinar_ranura(ranura)
	_resguardar_ilegible(estado)
	var datos: Dictionary = estado["datos"]
	if not datos.get(hueco) is Dictionary or _recuperar_temporal(estado["archivo"], ruta_ranura(ranura)) != OK:
		return null
	_activar(ranura, datos)
	return datos[hueco]


## Cambia de ranura de campaña: la meta y la historia en memoria pasan a ser las suyas (en los mismos diccionarios, que
## otros objetos tienen por referencia). No se puede con una partida de prueba abierta.
func activar_ranura(ranura: int) -> Error:
	if not _entero_entre(ranura, 1, DatosRanuras.CAMPANA):
		return ERR_INVALID_PARAMETER
	if Juego.prueba:
		return ERR_BUSY
	var estado: Dictionary = _examinar_ranura(ranura)
	_resguardar_ilegible(estado)
	if estado["fallo"] != "":
		return ERR_FILE_CORRUPT
	var datos: Dictionary = estado["datos"]
	if datos.is_empty():
		datos = nuevo()
	else:
		var resultado: Error = _recuperar_temporal(estado["archivo"], ruta_ranura(ranura))
		if resultado != OK:
			return resultado
	_activar(ranura, datos)
	return OK


func _activar(ranura: int, datos: Dictionary) -> void:
	ranura_activa = ranura
	DatosRanuras.fusionar(datos, _global)
	_volcar_progreso(datos)
	# Si no se pudo anotar cuál es la ranura activa, el cambio vale igual (ya está en memoria): se avisa como cualquier
	# fallo de escritura y al volver a abrir el juego se empezará en la ranura que hubiera anotada.
	var resultado: Error = _escribir_global()
	if resultado != OK:
		fallo_escritura.emit(ruta_global, resultado)
	ranura_cambiada.emit(ranura)


func _volcar_progreso(datos: Dictionary) -> void:
	historia.clear()
	historia.merge(datos["historia"])
	Juego.meta.clear()
	Juego.meta.merge(datos["meta"])


## Copia una ranura de campaña sobre otra (de la de destino queda antes una copia `.bak`).
func copiar_ranura(origen: int, destino: int) -> Error:
	if origen == destino or not _entero_entre(origen, 1, DatosRanuras.CAMPANA) or not _entero_entre(destino, 1, DatosRanuras.CAMPANA):
		return ERR_INVALID_PARAMETER
	var estado: Dictionary = _examinar_ranura(origen)
	if estado["datos"].is_empty():
		return ERR_DOES_NOT_EXIST
	var hasta: String = ruta_ranura(destino)
	var anterior: String = _archivo_existente(hasta)
	if FileAccess.file_exists(anterior):
		var copia: Error = DirAccess.copy_absolute(anterior, hasta + ".bak")
		if copia != OK:
			return copia
	var resultado: Error = DirAccess.copy_absolute(estado["archivo"], hasta)
	if resultado == OK:
		_sin_escribir.erase(hasta)
		pendientes.erase(hasta)
		if destino == ranura_activa and not Juego.prueba:
			_volcar_progreso(leer())
	return resultado


## Borra una ranura (campaña o PRUEBA). El archivo no se destruye: queda como `<archivo>.bak`. Lo global se conserva.
func borrar_ranura(ranura: int) -> Error:
	if ranura != DatosRanuras.PRUEBA and not _entero_entre(ranura, 1, DatosRanuras.CAMPANA):
		return ERR_INVALID_PARAMETER
	var ruta: String = ruta_ranura(ranura)
	var archivo: String = _archivo_existente(ruta)
	if FileAccess.file_exists(archivo):
		var copia: Error = DirAccess.copy_absolute(archivo, ruta + ".bak")
		if copia != OK:
			return copia
		# Quitar también el temporal evita que la siguiente lectura resucite la ranura.
		if archivo == ruta and FileAccess.file_exists(ruta + ".tmp"):
			var temporal: Error = DirAccess.remove_absolute(ruta + ".tmp")
			if temporal != OK:
				return temporal
		var resultado: Error = DirAccess.remove_absolute(archivo)
		if resultado != OK:
			return resultado
	_sin_escribir.erase(ruta)
	pendientes.erase(ruta)
	if ranura == ranura_activa and not Juego.prueba:
		_volcar_progreso(leer())
	return OK


## Migración (una vez): el guardado antiguo (`user://guardado.json`) pasa a la ranura 1 y lo global a su archivo. El
## archivo antiguo no se toca. B-054: si la partida que había era de prueba (el fallo de «Continuar»), pasa a la ranura
## PRUEBA y en la ranura 1 queda la partida normal de antes del código, rescatada de la copia por versión
## (`guardado.v<N>.bak`) si desde entonces no se acabó ninguna partida. Devuelve: hecha, nada (no hay antiguo), ya
## (ya hay ranuras) o ilegible (el antiguo no se pudo leer: se deja como está).
func migrar_ranuras(legado: String = RUTA) -> StringName:
	migracion = {}
	if FileAccess.file_exists(ruta_global) or FileAccess.file_exists(ruta_ranura(1)):
		return &"ya"
	if not FileAccess.file_exists(legado) and not FileAccess.file_exists(legado + ".tmp"):
		return &"nada"
	var futura_antes: bool = version_futura
	version_futura = false
	var datos: Dictionary = _leer_archivo(legado)
	var ilegible: bool = version_futura or not ultimo_fallo.is_empty()
	version_futura = version_futura or futura_antes
	# Si solo quedaba un `.tmp` que no se pudo recuperar, no hay nada legible que migrar (no se crea una ranura vacía).
	if ilegible or not FileAccess.file_exists(legado):
		return &"ilegible"
	var prueba: Dictionary = {}
	for hueco: String in DatosRanuras.HUECOS:
		prueba[hueco] = null
		if datos.get(hueco) is Dictionary and bool((datos[hueco] as Dictionary).get("modo_prueba", false)):
			prueba[hueco] = datos[hueco]
			datos[hueco] = null
	var rescatada: bool = false
	if prueba["partida"] != null:
		var anterior: Variant = _partida_de_respaldo(legado, datos)
		if anterior is Dictionary:
			datos["partida"] = anterior
			rescatada = true
	# El código que hubiera quedado pendiente no pasa a la campaña.
	(datos["historia"] as Dictionary).erase(DatosCodigos.CLAVE_PENDIENTE)
	DirAccess.make_dir_recursive_absolute(carpeta_ranuras)
	# Primero la partida de prueba y al final la ranura 1, que es la marca de «migración hecha»: si algo falla antes,
	# no queda marca y se vuelve a intentar entera en el próximo arranque (el guardado antiguo sigue intacto).
	var con_prueba: bool = prueba["partida"] != null or prueba["partida_arcade"] != null
	if con_prueba:
		var aparte: Dictionary = datos.duplicate(true)
		for hueco: String in DatosRanuras.HUECOS:
			aparte[hueco] = prueba[hueco]
		if _escribir_archivo(aparte, ruta_ranura(DatosRanuras.PRUEBA)) != OK:
			return &"ilegible"
	if _escribir_archivo(datos, ruta_ranura(1)) != OK:
		return &"ilegible"
	ranura_activa = 1
	_global = DatosRanuras.extraer_global(datos)
	# Si el global no se pudiera escribir ahora, `cargar_global` lo rehace con las ranuras en el próximo arranque.
	var global: Error = _escribir_global()
	if global != OK:
		fallo_escritura.emit(ruta_global, global)
	migracion = {"prueba": con_prueba, "rescatada": rescatada}
	print("Guardado migrado a la ranura 1%s%s." % [" (la partida de prueba pasó a la ranura PRUEBA)" if con_prueba else "",
		" (partida normal rescatada de la copia)" if rescatada else ""])
	return &"hecha"


## Partida normal (no de prueba) de la copia por versión más reciente del guardado antiguo, si desde esa copia no se
## acabó ninguna partida (mismas partidas y victorias: la partida de la copia seguía a medias cuando el modo prueba la pisó).
func _partida_de_respaldo(legado: String, actual: Dictionary) -> Variant:
	for version: int in range(VERSION - 1, 0, -1):
		var copia: String = ruta_respaldo(legado, version)
		if not FileAccess.file_exists(copia):
			continue
		var json: JSON = JSON.new()
		if json.parse(FileAccess.get_file_as_string(copia)) != OK or not json.data is Dictionary:
			continue
		var datos: Dictionary = _migrar(json.data)
		if not _valido(datos) or not datos["partida"] is Dictionary:
			continue
		if bool((datos["partida"] as Dictionary).get("modo_prueba", false)):
			continue
		if int(datos["meta"]["partidas"]) != int(actual["meta"]["partidas"]) or int(datos["meta"]["victorias"]) != int(actual["meta"]["victorias"]):
			continue
		_normalizar_partida(datos)
		return datos["partida"]
	return null

func _valido(datos: Dictionary) -> bool:
	var version: Variant = datos.get("version")
	if not (version is int or version is float) or version != VERSION:
		return false
	var esquema: Dictionary = nuevo()
	for seccion: String in ["meta", "historia", "ajustes"]:
		if not datos.get(seccion) is Dictionary:
			return false
		for clave: String in esquema[seccion]:
			var valor: Variant = datos[seccion].get(clave)
			var tipo: int = typeof(esquema[seccion][clave])
			if tipo == TYPE_INT or tipo == TYPE_FLOAT:
				if not (valor is int or valor is float) or not is_finite(float(valor)):
					return false
			elif typeof(valor) != tipo:
				return false
	for id: StringName in datos["meta"]["nodos"]:
		if DatosMeta.COSTES.has(id) and not _entero_entre(datos["meta"]["nodos"][id], 0, DatosMeta.COSTES[id].size()):
			return false
	if not datos.has("partida"):
		return false
	# V2-5: el hueco del Arcade (si lo hay) cumple lo mismo que el de la historia.
	if datos.get("partida_arcade") != null and not (datos["partida_arcade"] is Dictionary and partida_valida(datos["partida_arcade"])):
		return false
	if datos["partida"] == null:
		return true
	if not datos["partida"] is Dictionary:
		return false
	return partida_valida(datos["partida"])


## Una partida en curso con todas sus claves en rango (la de la historia o la del Arcade).
func partida_valida(partida: Dictionary) -> bool:
	var semilla: Variant = partida.get("semilla")
	if not (semilla is int or (semilla is float and is_finite(semilla)) or (semilla is String and semilla.is_valid_int())):
		return false
	if not partida.get("clase") is String or not partida.get("exploits") is Dictionary:
		return false
	if not partida.get("artefactos") is Array or not partida.get("decisiones") is Dictionary:
		return false
	for clave: String in ["vida", "nivel", "xp", "bits", "datos", "zona", "sala"]:
		var valor: Variant = partida.get(clave)
		if not (valor is int or valor is float) or not is_finite(float(valor)):
			return false
	if partida["vida"] <= 0 or not _entero_entre(partida["nivel"], 1, DatosClases.NIVEL_MAXIMO):
		return false
	if not DatosClases.CLASES.has(partida["clase"]):
		return false
	if not _entero_entre(partida["zona"], 1, DatosZonas.ESCALA.size()) or not _entero_entre(partida["sala"], 0, Sector.PASOS.size() - 1):
		return false
	for id: String in partida["exploits"]:
		if DatosExploits.CATALOGO.has(id) and not _entero_entre(partida["exploits"][id], 1, DatosExploits.MAXIMO):
			return false
	for id: Variant in partida["artefactos"]:
		if not (id is String or id is StringName):
			return false
	if not partida.get("meta_nodos", {}) is Dictionary:
		return false
	for id: StringName in partida.get("meta_nodos", {}):
		if DatosMeta.COSTES.has(id) and not _entero_entre(partida["meta_nodos"][id], 0, DatosMeta.COSTES[id].size()):
			return false
	for clave: String in ["sobrecarga", "segunda_vida_usada", "reinicio_usado", "modo_prueba"]:
		if not partida.get(clave, false) is bool:
			return false
	if not _entero_entre(partida.get("rama", 0), 0, DatosZonas.PUERTAS_BASE) or not partida.get("sinergias_activadas", []) is Array:
		return false
	for campo: String in ["elecciones", "dano_por_tipo"]:
		if not partida.get(campo, {}) is Dictionary:
			return false
		for valor: Variant in partida.get(campo, {}).values():
			if not (valor is int or valor is float) or not is_finite(float(valor)) or valor < 0:
				return false
	if not partida.get("presupuestos", []) is Array or not partida.get("danos", []) is Array or not partida.get("recompensa", "") is String:
		return false
	for clave: String in ["tiempo", "compras", "eliminados", "resto_xp", "resto_bits", "resto_datos", "firewall_restante", "retiradas", "empatia", "control"]:
		var numero: Variant = partida.get(clave, 0)
		if not (numero is int or numero is float) or not is_finite(float(numero)):
			return false
	if not _entero_entre(partida.get("nodo", 0), 0, 1000) or not _entero_entre(partida.get("llaves", 0), 0, DatosSecretos.LLAVES_MAX_LEGADO):
		return false
	for clave: String in ["visitados", "pactos", "revelado", "eventos_vistos", "eventos", "desafios"]:
		if not partida.get(clave, []) is Array:
			return false
	for clave: String in ["recorrido", "efectos", "secretos", "cron"]:
		if not partida.get(clave, {}) is Dictionary:
			return false
	# Estos valores se convierten a enteros al cargar. Se validan antes de normalizar.
	for valor: Variant in partida.get("visitados", []):
		if not _numero_finito(valor):
			return false
	for clave: String in ["recorrido", "efectos", "secretos"]:
		for valor: Variant in partida.get(clave, {}).values():
			if not _numero_finito(valor):
				return false
	for clave: String in ["zona", "limite", "salas"]:
		if not _numero_finito(partida.get("cron", {}).get(clave, 0)):
			return false
	for clave: String in ["dano_extra", "vida_extra", "banco", "radio_zona", "fork_zona"]:
		var numero: Variant = partida.get(clave, 0)
		if not (numero is int or numero is float) or not is_finite(float(numero)):
			return false
	for clave: String in ["sudo", "despejada", "sala_registrada"]:
		if not partida.get(clave, false) is bool:
			return false
	if not partida.get("arma", "") is String or not partida.get("habilidad_clase", "") is String or not partida.get("contratos", []) is Array:
		return false
	# Claves de exploración y de la fase X2 (revisión X1, punto 8).
	for clave: String in ["comandos", "crones", "escoltas", "minijuegos", "pactos_aceptados", "usados_sala", "efectos_sala", "vistos", "jefes_sin_dano"]:
		if not partida.get(clave, []) is Array:
			return false
	for clave: String in ["evento_sorpresa", "tienda_sala", "sorteo_sala"]:
		if not partida.get(clave, {}) is Dictionary:
			return false
	for clave: String in ["prestada", "rm_tipo", "rm_sala"]:
		if not partida.get(clave, "") is String:
			return false
	for clave: String in ["llaves_sector", "artefactos_sector"]:
		if not partida.get(clave, {}) is Dictionary:
			return false
		for valor: Variant in partida.get(clave, {}).values():
			if not _entero_entre(valor, 0, 1000):
				return false
	for clave: String in ["mapa_version", "dano_hecho", "ataques", "habilidades_usadas"]:
		var numero: Variant = partida.get(clave, 0)
		if not (numero is int or numero is float) or not is_finite(float(numero)) or numero < 0:
			return false
	# V2-3 (esquema v3): arma con rareza, consumible, comerciante y modo.
	for clave: String in ["modo", "arma_rareza", "arma_legendario", "consumible", "arma_inicial"]:
		if not partida.get(clave, "") is String:
			return false
	for clave: String in ["arma_modulos", "armas_sala", "cofres_arma_sala"]:
		if not partida.get(clave, []) is Array:
			return false
	for clave: String in ["comerciante", "informe_armas", "arma_2"]:
		if not partida.get(clave, {}) is Dictionary:
			return false
	if not _entero_entre(partida.get("consumible_cargas", 0), 0, DatosConsumibles.CARGAS_MAX) or not _entero_entre(partida.get("reforjas", 0), 0, 1000):
		return false
	return not partida.has("rng_combate") or (partida["rng_combate"] is String and partida["rng_combate"].is_valid_int())


func _entero_entre(valor: Variant, minimo: int, maximo: int) -> bool:
	return (valor is int or valor is float) and valor >= minimo and valor <= maximo and valor == int(valor)


func _numero_finito(valor: Variant) -> bool:
	return (valor is int or valor is float) and is_finite(float(valor))


func _normalizar_nodos(nodos: Dictionary) -> void:
	for id: StringName in nodos:
		if DatosMeta.COSTES.has(id):
			nodos[id] = int(nodos[id])


func _normalizar_ajustes(ajustes: Dictionary) -> void:
	for clave: String in ["fps_max", "particulas", "luces_max", "tamano_texto", "subtitulos_tamano", "velocidad_juego", "asistido_dano"]:
		if ajustes.has(clave) and ajustes[clave] is float:
			ajustes[clave] = int(ajustes[clave])

## V2-5: el hueco del Arcade se normaliza igual que el de la historia.
func _normalizar_arcade(datos: Dictionary) -> void:
	if not datos.get("partida_arcade") is Dictionary:
		datos["partida_arcade"] = null
		return
	var copia: Dictionary = {"partida": datos["partida_arcade"]}
	_normalizar_partida(copia)
	var estado: Variant = (datos["partida_arcade"] as Dictionary).get("arcade")
	if estado is Dictionary:
		for clave: String in ["oleada", "puntos", "bajas", "elites", "jefes", "inicio", "salas", "salas_perfectas", "exploits_inicio", "compras_comerciante"]:
			if (estado as Dictionary).get(clave) is float:
				estado[clave] = int(estado[clave])


func _normalizar_partida(datos: Dictionary) -> void:
	if datos["partida"] == null:
		return
	var actual: Dictionary = datos["partida"]
	_normalizar_nodos(actual.get("meta_nodos", {}))
	for clave: String in ["nivel", "xp", "bits", "datos", "zona", "sala", "retiradas", "empatia", "control",
			"nodo", "llaves", "banco", "radio_zona", "fork_zona", "mapa_version", "ataques", "habilidades_usadas"]:
		if actual.get(clave) is float:
			actual[clave] = int(actual[clave])
	for indice: int in range(actual.get("visitados", []).size()):
		actual["visitados"][indice] = int(actual["visitados"][indice])
	for id: String in actual.get("efectos", {}):
		actual["efectos"][id] = int(actual["efectos"][id])
	for id: String in actual.get("recorrido", {}):
		actual["recorrido"][id] = int(actual["recorrido"][id])
	for id: String in actual.get("secretos", {}):
		actual["secretos"][id] = int(actual["secretos"][id])
	for clave: String in ["llaves_sector", "artefactos_sector"]:
		for id: String in actual.get(clave, {}):
			actual[clave][id] = int(actual[clave][id])
	for clave: String in ["zona", "limite", "salas"]:
		if actual.get("cron", {}).has(clave):
			actual["cron"][clave] = int(actual["cron"][clave])
	for id: String in actual["exploits"].keys():
		if not DatosExploits.CATALOGO.has(id):
			actual["exploits"].erase(id)
			continue
		actual["exploits"][id] = int(actual["exploits"][id])
	for indice: int in range(actual["artefactos"].size() - 1, -1, -1):
		if not DatosArtefactos.CATALOGO.has(actual["artefactos"][indice]):
			actual["artefactos"].remove_at(indice)
	if actual.has("eliminados"):
		actual["eliminados"] = int(actual["eliminados"])
	for clave: String in ["consumible_cargas", "reforjas"]:
		actual[clave] = int(actual.get(clave, 0))
	if not DatosRarezasArma.RAREZAS.has(StringName(actual.get("arma_rareza", ""))):
		actual["arma_rareza"] = String(DatosRarezasArma.COMUN)
	if actual.get("semilla") is String and actual["semilla"].is_valid_int():
		actual["semilla"] = int(actual["semilla"])
	elif actual.get("semilla") is float:
		actual["semilla"] = int(actual["semilla"])

func _migrar(datos: Dictionary) -> Dictionary:
	var version: Variant = datos.get("version", 0)
	if not _entero_entre(version, 0, VERSION):
		return {}
	if version == 0:
		datos["version"] = 1
	if int(datos["version"]) == 1:
		# v1 → v2: la fila lineal de 8 salas pasa a ser la columna vertebral del mapa (nodo = sala).
		datos["version"] = 2
		if datos.get("partida") is Dictionary and datos["partida"].has("sala"):
			var lineal: Dictionary = datos["partida"]
			if not _entero_entre(lineal["sala"], 0, Sector.PASOS.size() - 1):
				return {}
			var sala: int = int(lineal["sala"])
			lineal["nodo"] = sala
			var vistos: Array = []
			for anterior: int in range(sala):
				vistos.append(anterior)
			lineal["visitados"] = vistos
	if int(datos["version"]) == 2:
		# V2-3: v2 → v3 solo añade claves (arma con rareza, consumible, comerciante, aspectos, récords arcade):
		# se completan abajo con sus valores por defecto; nada existente se borra ni cambia de significado.
		datos["version"] = 3
	var base: Dictionary = nuevo()
	datos.merge(base)
	if datos.get("ajustes") is Dictionary:
		var ajustes: Dictionary = datos["ajustes"]
		if not ajustes.has("vsync_modo") and ajustes.has("vsync") and ajustes["vsync"] is bool:
			ajustes["vsync_modo"] = "encendido" if bool(ajustes["vsync"]) else "apagado"
	for seccion: String in ["meta", "ajustes", "historia"]:
		if datos[seccion] is Dictionary:
			datos[seccion].merge(base[seccion])
	if datos["partida"] is Dictionary:
		var curso: Dictionary = datos["partida"]
		if not curso.get("clase") is String or not DatosClases.CLASES.has(curso["clase"]) or not curso.has("semilla"):
			return {}
		curso.merge(Juego.datos_iniciales(curso["clase"], 0))
	# V2-5: un hueco del Arcade ilegible se descarta (no invalida la historia ni la meta).
	if datos.get("partida_arcade") is Dictionary:
		var arcade: Dictionary = datos["partida_arcade"]
		if not arcade.get("clase") is String or not DatosClases.CLASES.has(arcade["clase"]) or not arcade.has("semilla"):
			datos["partida_arcade"] = null
		else:
			arcade.merge(Juego.datos_iniciales(arcade["clase"], 0))
			if not partida_valida(arcade):
				datos["partida_arcade"] = null
	elif datos.get("partida_arcade") != null:
		datos["partida_arcade"] = null
	return datos
