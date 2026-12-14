class_name Plataforma
extends RefCounted

## V2.2 (listo para Steam): capa de plataforma. Interfaz mínima para la tienda en la que corra el juego: iniciar,
## hay_plataforma, desbloquear_logro, fijar_estadistica, nombre_usuario, procesar y cerrar. Por defecto es «nula» (no
## hace nada y nunca da errores ni avisos). Si en tiempo de ejecución existe el singleton `Steam` de GodotSteam, usa
## PlataformaSteam (src/plataforma/steam.gd), que llama a Steam por `call` (el proyecto compila sin el plugin).
## Las pruebas inyectan un objeto falso con `iniciar(objeto)`.

## Implementación activa (null = nula).
static var _activa: PlataformaSteam
static var _iniciada: bool = false
## Logros enviados (los que la plataforma aceptó) en esta sesión: no se repiten.
static var _enviados: Dictionary = {}


## Inicia la capa. Con `steam` (pruebas) usa ese objeto como si fuera el singleton de Steam. Devuelve si hay plataforma.
static func iniciar(steam: Object = null) -> bool:
	cerrar()
	_iniciada = true
	if steam != null:
		_activa = PlataformaSteam.crear(steam)
	elif PlataformaSteam.disponible():
		_activa = PlataformaSteam.crear(PlataformaSteam.singleton())
	return hay_plataforma()


static func hay_plataforma() -> bool:
	return _activa != null


static func nombre() -> String:
	return "steam" if hay_plataforma() else "nula"


## Desbloquea un logro del juego (id de DatosLogros) en la plataforma. Devuelve si la plataforma lo aceptó.
static func desbloquear_logro(id: StringName) -> bool:
	if _activa == null or _enviados.has(id):
		return false
	var hecho: bool = _activa.desbloquear(DatosPlataforma.api_logro(id))
	if hecho:
		_enviados[id] = true
	return hecho


## Vuelve a enviar los logros ya conseguidos (al arrancar: los ganados sin Steam o en otra máquina). Devuelve cuántos.
static func sincronizar_logros(historia: Dictionary) -> int:
	var enviados: int = 0
	for id: Variant in historia.get("logros", []):
		if DatosLogros.LOGROS.has(StringName(str(id))) and desbloquear_logro(StringName(str(id))):
			enviados += 1
	return enviados


## Estadística entera (si existe en Steamworks). Devuelve si se aceptó.
static func fijar_estadistica(nombre_api: String, valor: int) -> bool:
	return _activa != null and _activa.fijar_estadistica(nombre_api, valor)


## Envía las estadísticas de DatosPlataforma.STEAM_ESTADISTICAS sacadas de la meta. Devuelve cuántas aceptó.
static func sincronizar_estadisticas(meta: Dictionary) -> int:
	var aceptadas: int = 0
	for nombre_api: String in DatosPlataforma.STEAM_ESTADISTICAS:
		if fijar_estadistica(nombre_api, int(meta.get(DatosPlataforma.STEAM_ESTADISTICAS[nombre_api], 0))):
			aceptadas += 1
	return aceptadas


## Nombre del jugador en la plataforma ("" sin plataforma).
static func nombre_usuario() -> String:
	return _activa.nombre_usuario() if _activa != null else ""


## Cada fotograma (callbacks de Steam).
static func procesar() -> void:
	if _activa != null:
		_activa.procesar()


static func cerrar() -> void:
	if _activa != null:
		_activa.cerrar()
	_activa = null
	_iniciada = false
	_enviados.clear()
