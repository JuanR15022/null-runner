class_name PlataformaSteam
extends RefCounted

## V2.2: implementación Steam de la capa de plataforma, sobre GodotSteam (GDExtension o módulo). Solo existe si en tiempo
## de ejecución hay un singleton `Steam`; todas las llamadas van por `call` y comprueban antes `has_method`, así el
## proyecto compila y corre sin el plugin, y una versión de GodotSteam con otra API no rompe nada (el método que falte
## se salta). Los nombres de la API usados (steamInitEx / steamInit, setAchievement, storeStats, setStatInt, getPersonaName,
## run_callbacks, steamShutdown) son los de GodotSteam 4.x: verificar con la versión que se instale (docs/STEAM.md).

var _steam: Object


static func disponible() -> bool:
	return Engine.has_singleton(DatosPlataforma.STEAM_SINGLETON)


static func singleton() -> Object:
	return Engine.get_singleton(DatosPlataforma.STEAM_SINGLETON) if disponible() else null


## Crea la implementación sobre `steam` (el singleton o un objeto falso) y la inicia. null si no hay o no arranca.
static func crear(steam: Object) -> PlataformaSteam:
	if steam == null:
		return null
	var nueva: PlataformaSteam = PlataformaSteam.new()
	nueva._steam = steam
	return nueva if nueva._iniciar() else null


## Inicia Steam: steamInitEx (devuelve {"status": 0} si va bien) o, en versiones viejas, steamInit ({"status": 1}).
func _iniciar() -> bool:
	var respuesta: Variant = null
	var correcto: int = 0
	if _steam.has_method(&"steamInitEx"):
		respuesta = _steam.call(&"steamInitEx")
	elif _steam.has_method(&"steamInit"):
		respuesta = _steam.call(&"steamInit")
		correcto = 1
	else:
		return false
	if respuesta is Dictionary:
		return int((respuesta as Dictionary).get("status", -1)) == correcto
	return respuesta is bool and bool(respuesta)


func desbloquear(nombre_api: String) -> bool:
	if not _steam.has_method(&"setAchievement"):
		return false
	var hecho: Variant = _steam.call(&"setAchievement", nombre_api)
	if _steam.has_method(&"storeStats"):
		_steam.call(&"storeStats")
	return not (hecho is bool) or bool(hecho)


func fijar_estadistica(nombre_api: String, valor: int) -> bool:
	if not _steam.has_method(&"setStatInt"):
		return false
	var hecho: Variant = _steam.call(&"setStatInt", nombre_api, valor)
	if _steam.has_method(&"storeStats"):
		_steam.call(&"storeStats")
	return not (hecho is bool) or bool(hecho)


func nombre_usuario() -> String:
	return String(_steam.call(&"getPersonaName")) if _steam.has_method(&"getPersonaName") else ""


func procesar() -> void:
	if _steam.has_method(&"run_callbacks"):
		_steam.call(&"run_callbacks")


func cerrar() -> void:
	if _steam != null and _steam.has_method(&"steamShutdown"):
		_steam.call(&"steamShutdown")
	_steam = null
