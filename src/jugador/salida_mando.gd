class_name SalidaMando
extends RefCounted

## Adaptador único de salida para mandos (V2-2): vibración y barra de luz (DualSense).
## Seguro en headless y si el motor/dispositivo no tiene soporte de luz.

static var llamadas_vibrar: int = 0
static var ultima_vibracion: Dictionary = {}
static var llamadas_parar: int = 0
static var llamadas_luz: int = 0
static var ultima_luz: Color = Color(-1, -1, -1, -1)
static var en_pausa: bool = false
static var forzar_sin_headless: bool = false
static var fn_vibrar: Callable = Callable()
static var fn_parar: Callable = Callable()
static var fn_tiene_luz: Callable = Callable()
static var fn_poner_luz: Callable = Callable()
static var _ultimo_color_enviado: Color = Color(-1, -1, -1, -1)
static var _ultimo_dispositivo_luz: int = -2


static func reiniciar_contadores() -> void:
	llamadas_vibrar = 0
	ultima_vibracion = {}
	llamadas_parar = 0
	llamadas_luz = 0
	ultima_luz = Color(-1, -1, -1, -1)
	_ultimo_color_enviado = Color(-1, -1, -1, -1)
	_ultimo_dispositivo_luz = -2


static func dispositivo_activo() -> int:
	if ControlHumano.dispositivo_mando >= 0:
		return ControlHumano.dispositivo_mando
	var conectados: Array[int] = Input.get_connected_joypads()
	return conectados[0] if not conectados.is_empty() else -1


## Vibra el mando activo según el motivo y la fuerza configurada; nunca en pausa ni con teclado activo.
static func vibrar(motivo: StringName, escala: float = 1.0) -> bool:
	if en_pausa or not bool(Ajustes.valores.get("vibracion", true)) or not ControlHumano.mando_activo:
		return false
	var fuerza_ajuste: float = clampf(float(Ajustes.valores.get("vibracion_fuerza", 1.0)), 0.0, 1.0)
	if fuerza_ajuste <= 0.0 or escala <= 0.0:
		return false
	var tabla: Dictionary[StringName, Array] = DatosControles.VIBRACION if DatosControles.VIBRACION.has(motivo) else DatosArte.VIBRACION_EXTRA
	if not tabla.has(motivo):
		return false
	var fila: Array = tabla[motivo]
	var debil: float = clampf(float(fila[0]) * fuerza_ajuste * escala, 0.0, 1.0)
	var fuerte: float = clampf(float(fila[1]) * fuerza_ajuste * escala, 0.0, 1.0)
	var duracion: float = float(fila[2])
	if debil <= 0.0 and fuerte <= 0.0:
		return false
	var device: int = dispositivo_activo()
	llamadas_vibrar += 1
	ultima_vibracion = {"device": device, "motivo": motivo, "debil": debil, "fuerte": fuerte, "duracion": duracion}
	if fn_vibrar.is_valid():
		fn_vibrar.call(device, debil, fuerte, duracion)
	elif device >= 0 and (forzar_sin_headless or DisplayServer.get_name() != "headless"):
		Input.start_joy_vibration(device, debil, fuerte, duracion)
	return true


## Vibración de explosión cercana escalada por distancia al jugador.
static func vibrar_explosion(pos_explosion: Vector2, pos_jugador: Vector2) -> bool:
	var distancia: float = pos_explosion.distance_to(pos_jugador)
	var factor: float = clampf(1.0 - distancia / DatosControles.VIBRACION_EXPLOSION_RADIO, 0.0, 1.0)
	if factor <= 0.05:
		return false
	return vibrar(&"explosion", factor)


static func parar_vibracion() -> void:
	llamadas_parar += 1
	if fn_parar.is_valid():
		fn_parar.call()
	elif forzar_sin_headless or DisplayServer.get_name() != "headless":
		for mando: int in Input.get_connected_joypads():
			Input.stop_joy_vibration(mando)


static func fijar_pausa(pausado: bool) -> void:
	if pausado and not en_pausa:
		parar_vibracion()
	en_pausa = pausado


static func tiene_luz(device: int) -> bool:
	if device < 0:
		return false
	if fn_tiene_luz.is_valid():
		return bool(fn_tiene_luz.call(device))
	if not forzar_sin_headless and DisplayServer.get_name() == "headless":
		return false
	if not Input.has_method(&"has_joy_light"):
		return false
	return bool(Input.call(&"has_joy_light", device))


## Aplica un color a la barra de luz del mando activo si el dispositivo tiene luz (no-op seguro en headless).
static func aplicar_luz(color: Color) -> bool:
	var device: int = dispositivo_activo()
	var final_color: Color = color if bool(Ajustes.valores.get("luz_mando", true)) else DatosControles.LUZ_APAGADA
	if not tiene_luz(device):
		return false
	if device == _ultimo_dispositivo_luz and _ultimo_color_enviado.is_equal_approx(final_color):
		return true
	_ultimo_dispositivo_luz = device
	_ultimo_color_enviado = final_color
	llamadas_luz += 1
	ultima_luz = final_color
	if fn_poner_luz.is_valid():
		fn_poner_luz.call(device, final_color)
	elif Input.has_method(&"set_joy_light"):
		Input.call(&"set_joy_light", device, final_color)
	return true


## Calcula el color esperado de la barra de luz según estado del juego.
static func color_objetivo(en_menu: bool, clase: StringName, vida_frac: float, tiempo: float, jefe_presentacion: StringName = &"") -> Color:
	if not bool(Ajustes.valores.get("luz_mando", true)):
		return DatosControles.LUZ_APAGADA
	if en_menu:
		return DatosControles.LUZ_MENU
	if jefe_presentacion != &"":
		return DatosControles.LUZ_JEFE.get(jefe_presentacion, DatosControles.LUZ_PELIGRO)
	if vida_frac > 0.0 and vida_frac < DatosControles.LUZ_VIDA_BAJA:
		var encendido: bool = int(floor(tiempo * DatosControles.LUZ_PARPADEO_HZ * 2.0)) % 2 == 0
		return DatosControles.LUZ_PELIGRO if encendido else DatosControles.LUZ_APAGADA
	return DatosControles.LUZ_CLASE.get(clase, DatosControles.LUZ_MENU)
