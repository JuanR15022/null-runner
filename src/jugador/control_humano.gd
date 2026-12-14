class_name ControlHumano
extends ControlFuente

var _mando: bool = false
var _gatillo_ataque: bool = false
var _gatillo_habilidad: bool = false
## Giro (rad) que la ayuda de apuntado suave suma ahora mismo a la dirección del stick (suavizado en el tiempo).
var _ayuda_desfase: float = 0.0
## V2.2: con «ataque fijo» (ajuste ataque_alternar) una pulsación deja el ataque puesto y otra lo quita.
var _ataque_fijo: bool = false
var _ataque_crudo: bool = false
## V2.2: la rueda del ratón se movió desde la última lectura (cambiar de arma).
var _rueda_arma: bool = false
## V2.5 (B-048f): fotograma de física de la última lectura, lo que estaba pulsado entonces y lo consumido (acciones que
## cerraron un panel o saltaron una escena y siguen pulsadas: no cuentan hasta soltarlas). Lo marcan `_actualizar_consumo`
## (el juego estuvo parado) y `bloquear_acciones_del_modal` (al cerrar un panel).
var _ultimo_fotograma: int = -1
var _pulsadas_antes: Dictionary[StringName, bool] = {}
var _consumidas: Dictionary[StringName, bool] = {}

## Último dispositivo usado en todo el juego (para nombrar la tecla o el botón en los avisos).
static var mando_activo: bool = false
static var dispositivo_mando: int = -1
static var tipo_mando: StringName = DatosControles.TIPO_GENERICO
static var tipo_actual: StringName = DatosControles.TIPO_TECLADO
## Últimos valores por evento del mando en uso. Sirven también para los eventos simulados en headless.
static var valores_eje: Dictionary[int, float] = {}
## V2.5 (solo pruebas): mandos que se dan por conectados además de los de Input (sin pantalla no hay ninguno).
static var mandos_simulados: Array[int] = []
## V2.5 (B-048b): último valor «de referencia» de cada eje de stick y cuándo cambió de verdad (ms); una deriva no cambia.
static var _referencia_stick: Dictionary[int, float] = {}
static var _cambio_stick_ms: int = -100000
## V2.5 (B-048f): pulsaciones que cerraron un menú (o saltaron una escena) mientras el juego estaba parado: no cuentan en
## partida hasta soltarlas. Lo que ya estaba pulsado antes de parar (un ataque mantenido) sigue sin cortes.
const ACCIONES_CONSUMIBLES: Array[StringName] = [&"atacar", &"habilidad", &"dash", &"interactuar", &"usar_objeto", &"cambiar_arma"]


## Mandos conectados (los de Input y, en las pruebas, los simulados).
static func conectados() -> Array[int]:
	var lista: Array[int] = Input.get_connected_joypads()
	for dispositivo: int in mandos_simulados:
		if not dispositivo in lista:
			lista.append(dispositivo)
	return lista


## El mando físico conectado es la fuente de verdad, incluso cuando el eje está centrado.
static func leer_eje(cual: JoyAxis) -> float:
	if dispositivo_mando in Input.get_connected_joypads():
		return Input.get_joy_axis(dispositivo_mando, cual)
	return float(valores_eje.get(cual, 0.0))


## V2.5 (B-043, B-048e): al conectarse o desconectarse un mando se olvidan los ejes vistos; si no, un stick inclinado al
## desconectar quedaba «inclinado» para siempre (el menú navegaba solo y el ratón no recuperaba el control).
static func mando_conectado(dispositivo: int, _conectado: bool) -> void:
	if dispositivo == dispositivo_mando:
		limpiar_ejes()


static func limpiar_ejes() -> void:
	valores_eje.clear()
	_referencia_stick.clear()
	_cambio_stick_ms = -100000


## Actualiza el dispositivo en uso con un evento; devuelve si es de mando. Emite señal solo cuando cambia.
static func detectar(evento: InputEvent) -> bool:
	var nuevo_mando: bool = mando_activo
	var nuevo_disp: int = dispositivo_mando
	var nuevo_tipo_mando: StringName = tipo_mando
	var nuevo_tipo_actual: StringName = tipo_actual
	if evento is InputEventJoypadButton and evento.is_pressed():
		nuevo_mando = true
		nuevo_disp = evento.device
		nuevo_tipo_mando = TipoMando.de_dispositivo(nuevo_disp)
		nuevo_tipo_actual = nuevo_tipo_mando
	elif evento is InputEventJoypadMotion:
		var eje: InputEventJoypadMotion = evento
		var umbral: float = float(Ajustes.valores.get("zona_muerta", 0.25))
		if eje.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			umbral = float(Ajustes.valores.get("umbral_gatillo", DatosControles.UMBRAL_GATILLO_DEFECTO))
		elif eje.axis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			umbral = float(Ajustes.valores.get("zona_muerta_der", 0.25))
		if absf(eje.axis_value) > umbral:
			nuevo_mando = true
			nuevo_disp = eje.device
			nuevo_tipo_mando = TipoMando.de_dispositivo(nuevo_disp)
			nuevo_tipo_actual = nuevo_tipo_mando
		if nuevo_disp != dispositivo_mando:
			limpiar_ejes()
		if eje.device == nuevo_disp:
			valores_eje[eje.axis] = eje.axis_value
			if eje.axis in DatosControles.ICONOS_STICK_LADO \
					and absf(eje.axis_value - float(_referencia_stick.get(eje.axis, 0.0))) > DatosControles.STICK_CAMBIO_MINIMO:
				_referencia_stick[eje.axis] = eje.axis_value
				_cambio_stick_ms = Time.get_ticks_msec()
	elif evento is InputEventMouseMotion and mando_activo and stick_inclinado() \
			and Time.get_ticks_msec() - _cambio_stick_ms < DatosControles.STICK_QUIETO_MS:
		# V2.1: un ratón que se mueve solo (touchpad o giroscopio emulados por Steam Input, un cable rozando) no le quita el
		# control al mando mientras un stick está inclinado: antes el stick derecho dejaba de apuntar y mandaba el cursor.
		# V2.5 (B-048b): solo si el stick se movió hace poco; una deriva quieta ya no le impide al ratón recuperar el control.
		pass
	elif evento is InputEventMouse or (evento is InputEventKey and evento.is_pressed()):
		nuevo_mando = false
		nuevo_tipo_actual = DatosControles.TIPO_TECLADO
	if evento is InputEventJoypadButton and nuevo_disp != dispositivo_mando:
		limpiar_ejes()
	if nuevo_mando != mando_activo or nuevo_disp != dispositivo_mando or nuevo_tipo_actual != tipo_actual:
		mando_activo = nuevo_mando
		dispositivo_mando = nuevo_disp
		tipo_mando = nuevo_tipo_mando
		tipo_actual = nuevo_tipo_actual
		Eventos.publicar_dispositivo_cambiado(tipo_actual)
	return mando_activo


## ¿Hay un stick (izquierdo o derecho) inclinado más allá de su zona muerta?
static func stick_inclinado() -> bool:
	var zm_izq: float = float(Ajustes.valores.get("zona_muerta", 0.25))
	var zm_der: float = float(Ajustes.valores.get("zona_muerta_der", 0.25))
	for eje: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		if absf(leer_eje(eje)) > zm_izq:
			return true
	for eje: JoyAxis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		if absf(leer_eje(eje)) > zm_der:
			return true
	return false


static func fijar_dispositivo(es_mando: bool, device: int = 0, tipo: StringName = &"") -> void:
	var nuevo_disp: int = device if es_mando else dispositivo_mando
	var nuevo_tipo_mando: StringName = tipo if tipo != &"" else (TipoMando.de_dispositivo(device) if es_mando else tipo_mando)
	var nuevo_tipo_actual: StringName = nuevo_tipo_mando if es_mando else DatosControles.TIPO_TECLADO
	var cambio: bool = es_mando != mando_activo or nuevo_tipo_actual != tipo_actual
	if nuevo_disp != dispositivo_mando:
		limpiar_ejes()
	mando_activo = es_mando
	dispositivo_mando = nuevo_disp
	tipo_mando = nuevo_tipo_mando
	tipo_actual = nuevo_tipo_actual
	if cambio:
		Eventos.publicar_dispositivo_cambiado(tipo_actual)


## Zona muerta radial pura para sticks analógicos.
static func zona_muerta_radial(vector: Vector2, zona: float) -> Vector2:
	var z: float = clampf(zona, 0.0, 0.95)
	var magnitud: float = vector.length()
	if magnitud <= z:
		return Vector2.ZERO
	return vector.normalized() * clampf((magnitud - z) / maxf(0.001, 1.0 - z), 0.0, 1.0)


## V2.2: avisa a `al_cambiar(dispositivo, conectado)` cuando se conecta o desconecta un mando (la entrada solo se lee
## desde el adaptador; Vigia lo usa para pausar si se va el mando en uso).
static func escuchar_conexion(al_cambiar: Callable) -> void:
	if not Input.joy_connection_changed.is_connected(al_cambiar):
		Input.joy_connection_changed.connect(al_cambiar)


## V2.2: stick derecho con la inversión de ejes (invertir_x / invertir_y) y la sensibilidad de apuntado (multiplica la
## inclinación antes de la zona muerta: con más, se apunta inclinando menos). Con los valores de serie, sin cambios.
static func ajustar_apuntado(stick: Vector2, ajustes: Dictionary) -> Vector2:
	var salida: Vector2 = stick
	if bool(ajustes.get("invertir_x", false)):
		salida.x = -salida.x
	if bool(ajustes.get("invertir_y", false)):
		salida.y = -salida.y
	var sensibilidad: float = clampf(float(ajustes.get("sensibilidad_apuntado", 1.0)), DatosControles.SENSIBILIDAD_APUNTADO_MIN, DatosControles.SENSIBILIDAD_APUNTADO_MAX)
	return (salida * sensibilidad).limit_length(1.0) if not is_equal_approx(sensibilidad, 1.0) else salida


## Histéresis para gatillos analógicos (L2/R2): evita rebotes en el umbral.
static func evaluar_gatillo(valor: float, estaba_activo: bool, umbral: float, histeresis: float = DatosControles.HISTERESIS_GATILLO) -> bool:
	var u: float = clampf(umbral, DatosControles.UMBRAL_GATILLO_MIN, DatosControles.UMBRAL_GATILLO_MAX)
	if estaba_activo:
		return valor >= maxf(0.02, u - histeresis)
	return valor >= u


func recibir_evento(evento: InputEvent) -> void:
	_mando = detectar(evento)
	# V2.2: la rueda del ratón (arriba o abajo) cambia de arma.
	if evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed 			and (evento as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_rueda_arma = true


func _valor_eje(eje: JoyAxis) -> float:
	return leer_eje(eje)


## V2.5 (B-048f): si el juego estuvo parado desde la última lectura (pausa, diálogo, escena), lo que se pulsó mientras
## tanto (la pulsación que cerró el menú) queda consumido hasta soltarlo.
func _actualizar_consumo() -> void:
	var fotograma: int = Engine.get_physics_frames()
	var parado: bool = _ultimo_fotograma >= 0 and fotograma - _ultimo_fotograma > 1
	_ultimo_fotograma = fotograma
	for accion: StringName in ACCIONES_CONSUMIBLES:
		var pulsada: bool = InputMap.has_action(accion) and Input.is_action_pressed(accion)
		if parado and pulsada and not bool(_pulsadas_antes.get(accion, false)):
			_consumidas[accion] = true
		elif not pulsada and not (InputMap.has_action(accion) and Input.is_action_just_pressed(accion)):
			_consumidas.erase(accion)
		_pulsadas_antes[accion] = pulsada


## ¿La acción está consumida (se pulsó para cerrar un menú y aún no se soltó)?
func consumida(accion: StringName) -> bool:
	return _consumidas.has(accion)


## Stick analógico según las asignaciones de mando de las cuatro acciones (respeta el remapeo: sticks cambiados,
## ejes invertidos o movimiento en la cruceta); lo digital (teclas, cruceta) sale de Input.get_vector.
func _leer_stick(a_izq: StringName, a_der: StringName, a_arr: StringName, a_abj: StringName) -> Vector2:
	var digital: Vector2 = Input.get_vector(a_izq, a_der, a_arr, a_abj, 0.0)
	var analogico: Vector2 = Vector2(eje_hacia(a_der) - eje_hacia(a_izq), eje_hacia(a_abj) - eje_hacia(a_arr))
	return analogico if analogico.length_squared() > digital.length_squared() else digital


## Cuánto empuja la acción su eje de mando asignado (0..1, en el sentido de la asignación; 0 si es un botón).
static func eje_hacia(accion: StringName) -> float:
	var mejor: float = 0.0
	if not InputMap.has_action(accion):
		return mejor
	for ev: InputEvent in InputMap.action_get_events(accion):
		if ev is InputEventJoypadMotion:
			var mov: InputEventJoypadMotion = ev
			var sentido: float = 1.0 if mov.axis_value >= 0.0 else -1.0
			mejor = maxf(mejor, leer_eje(mov.axis) * sentido)
	return mejor


func _eje_de_accion(accion: StringName) -> int:
	var ev: InputEvent = Ajustes.asignacion(accion, DatosControles.MANDO)
	if ev is InputEventJoypadMotion:
		return (ev as InputEventJoypadMotion).axis
	return -1


func _accion_digital_pulsada(accion: StringName) -> bool:
	var eje_mando: int = _eje_de_accion(accion)
	if eje_mando >= 0 and absf(_valor_eje(eje_mando as JoyAxis)) > 0.05:
		for ev: InputEvent in InputMap.action_get_events(accion):
			if ev is InputEventJoypadButton and dispositivo_mando >= 0 and Input.is_joy_button_pressed(dispositivo_mando, (ev as InputEventJoypadButton).button_index):
				return true
			if ev is InputEventKey and Input.is_physical_key_pressed((ev as InputEventKey).physical_keycode):
				return true
			if ev is InputEventMouseButton and Input.is_mouse_button_pressed((ev as InputEventMouseButton).button_index):
				return true
		return false
	return Input.is_action_pressed(accion)


func _objetivo_auto_apuntado(actor: CharacterBody2D) -> Vector2:
	var mejor_pos: Vector2 = Vector2.ZERO
	var mejor_dist: float = DatosControles.AUTO_APUNTADO_RADIO * DatosControles.AUTO_APUNTADO_RADIO
	var encontrado: bool = false
	for nodo: Node in actor.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Node2D = nodo as Node2D
		if not is_instance_valid(enemigo):
			continue
		var d2: float = actor.global_position.distance_squared_to(enemigo.global_position)
		if d2 <= mejor_dist:
			mejor_dist = d2
			mejor_pos = enemigo.global_position
			encontrado = true
	if encontrado:
		var dir: Vector2 = mejor_pos - actor.global_position
		if dir.length_squared() > 0.0:
			return dir.normalized()
	return Vector2.ZERO


## V2.1 · ayuda de apuntado suave: giro (rad) que hay que sumar a `dir` (dirección del stick) para pegarse al enemigo más
## cercano a esa dirección dentro de un cono pequeño. Es 0 en el borde del cono y llega a su máximo en el centro, así no hay saltos.
## `objetivos` son posiciones globales de enemigos y `origen` la del jugador.
static func desfase_ayuda_suave(origen: Vector2, dir: Vector2, objetivos: Array[Vector2]) -> float:
	var cono: float = deg_to_rad(DatosControles.AYUDA_SUAVE_CONO)
	var alcance2: float = DatosControles.AYUDA_SUAVE_ALCANCE * DatosControles.AYUDA_SUAVE_ALCANCE
	var mejor: float = 0.0
	var mejor_angulo: float = cono
	var base: float = dir.angle()
	for pos: Vector2 in objetivos:
		var hacia: Vector2 = pos - origen
		if hacia.length_squared() < 1.0 or hacia.length_squared() > alcance2:
			continue
		var dif: float = angle_difference(base, hacia.angle())
		if absf(dif) < mejor_angulo:
			mejor_angulo = absf(dif)
			var fuerza: float = 1.0 - (mejor_angulo / cono) * (mejor_angulo / cono)
			mejor = dif * fuerza
	return mejor


func _aplicar_ayuda_suave(actor: CharacterBody2D, dir: Vector2) -> Vector2:
	var objetivos: Array[Vector2] = []
	for nodo: Node in actor.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Node2D = nodo as Node2D
		if is_instance_valid(enemigo) and enemigo.is_inside_tree() and not enemigo.is_queued_for_deletion():
			objetivos.append(enemigo.global_position)
	var meta: float = desfase_ayuda_suave(actor.global_position, dir, objetivos)
	var delta: float = 1.0 / float(maxi(1, Engine.physics_ticks_per_second))
	var paso: float = (meta - _ayuda_desfase) * (1.0 - exp(-DatosControles.AYUDA_SUAVE_RAPIDEZ * delta))
	_ayuda_desfase += clampf(paso, -DatosControles.AYUDA_SUAVE_GIRO_MAX * delta, DatosControles.AYUDA_SUAVE_GIRO_MAX * delta)
	return dir.rotated(_ayuda_desfase)


## V2.5: al cerrar un panel (tienda, pausa...) las acciones de juego que siguen pulsadas no cuentan hasta soltarlas.
## El estado de Input llega al jugador en el siguiente paso físico: B es Atrás y también atacar, así que salir de la
## tienda con B lanzaba un ataque (y una interacción remapeada al mismo botón volvía a abrir a PROXY).
## Usa el mismo consumo que B-048f (`consumida`): un solo mecanismo para «la pulsación que cerró el panel».
func bloquear_acciones_del_modal() -> void:
	interaccion = false
	_rueda_arma = false
	# V2.5 (revisión Codex, P2): el cierre del panel ya bloquea lo que sigue pulsado; se marca el fotograma actual para que
	# el heurístico de «juego parado» (`_actualizar_consumo`) no tome por pulsación del menú una pulsación nueva del jugador
	# (p. ej. un dash justo al reanudar con Start, antes del primer paso de física).
	_ultimo_fotograma = Engine.get_physics_frames()
	for accion: StringName in ACCIONES_CONSUMIBLES:
		if InputMap.has_action(accion) and (Input.is_action_pressed(accion) or Input.is_action_just_pressed(accion)):
			_consumidas[accion] = true


func leer(actor: CharacterBody2D) -> void:
	_actualizar_consumo()
	interaccion = not consumida(&"interactuar") and Input.is_action_just_pressed("interactuar")
	objeto_nuevo = not consumida(&"usar_objeto") and Input.is_action_just_pressed("usar_objeto")
	# V2.2: dos ranuras de arma (acción remapeable cambiar_arma y la rueda).
	cambiar_arma_nuevo = not consumida(&"cambiar_arma") and (_rueda_arma or (InputMap.has_action(&"cambiar_arma") and Input.is_action_just_pressed(&"cambiar_arma")))
	_rueda_arma = false
	var zm_izq: float = clampf(float(Ajustes.valores.get("zona_muerta", 0.25)), DatosControles.ZONA_MUERTA_MIN, DatosControles.ZONA_MUERTA_MAX)
	var mov_crudo: Vector2 = _leer_stick(&"mover_izq", &"mover_der", &"mover_arriba", &"mover_abajo")
	movimiento = zona_muerta_radial(mov_crudo, zm_izq)

	var umbral: float = clampf(float(Ajustes.valores.get("umbral_gatillo", DatosControles.UMBRAL_GATILLO_DEFECTO)), DatosControles.UMBRAL_GATILLO_MIN, DatosControles.UMBRAL_GATILLO_MAX)
	var eje_atq: int = _eje_de_accion(&"atacar")
	var previo_atq: bool = _gatillo_ataque
	_gatillo_ataque = evaluar_gatillo(maxf(0.0, _valor_eje(eje_atq as JoyAxis)) if eje_atq >= 0 else 0.0, previo_atq, umbral)
	var digital_atq: bool = _accion_digital_pulsada(&"atacar")
	ataque_pulsado = _gatillo_ataque or digital_atq
	ataque_nuevo = (_gatillo_ataque and not previo_atq) or (Input.is_action_just_pressed("atacar") and (eje_atq < 0 or absf(_valor_eje(eje_atq as JoyAxis)) <= 0.05 or digital_atq))

	var eje_hab: int = _eje_de_accion(&"habilidad")
	var previo_hab: bool = _gatillo_habilidad
	_gatillo_habilidad = evaluar_gatillo(maxf(0.0, _valor_eje(eje_hab as JoyAxis)) if eje_hab >= 0 else 0.0, previo_hab, umbral)
	var digital_hab: bool = _accion_digital_pulsada(&"habilidad")
	habilidad_nueva = (_gatillo_habilidad and not previo_hab) or (Input.is_action_just_pressed("habilidad") and (eje_hab < 0 or absf(_valor_eje(eje_hab as JoyAxis)) <= 0.05 or digital_hab))
	if consumida(&"habilidad"):
		habilidad_nueva = false

	# V2.2 (accesibilidad): ataque fijo; sin el ajuste, como siempre.
	# Cambia con el flanco de subida de la pulsación real (un toque de un fotograma no lo pone y lo quita a la vez).
	var crudo_atq: bool = ataque_pulsado
	if consumida(&"atacar"):
		ataque_nuevo = false
		ataque_pulsado = false
	elif bool(Ajustes.valores.get("ataque_alternar", false)):
		if crudo_atq and not _ataque_crudo:
			_ataque_fijo = not _ataque_fijo
			ataque_nuevo = _ataque_fijo
		else:
			ataque_nuevo = false
		ataque_pulsado = _ataque_fijo
	else:
		_ataque_fijo = false
	_ataque_crudo = crudo_atq

	dash_nuevo = Input.is_action_just_pressed("dash") and not consumida(&"dash")

	if _mando or mando_activo:
		if Input.is_action_just_pressed("auto_apuntado"):
			var nuevo_auto: bool = not bool(Ajustes.valores.get("auto_apuntado", false))
			Ajustes.cambiar("auto_apuntado", nuevo_auto)
			Eventos.publicar_aviso("AUTO_APUNTADO_ON" if nuevo_auto else "AUTO_APUNTADO_OFF")
			if movimiento.length_squared() > 0.0:
				punteria = movimiento.normalized()
		# Sensibilidad del stick (Opciones): con más, se llega a la velocidad máxima inclinando menos.
		movimiento = (movimiento * clampf(float(Ajustes.valores.get("sensibilidad", 1.0)), DatosControles.SENSIBILIDAD_MIN, DatosControles.SENSIBILIDAD_MAX)).limit_length(1.0)
		var zm_der: float = clampf(float(Ajustes.valores.get("zona_muerta_der", 0.25)), DatosControles.ZONA_MUERTA_MIN, DatosControles.ZONA_MUERTA_MAX)
		var stick: Vector2 = zona_muerta_radial(ajustar_apuntado(_leer_stick(&"apuntar_izq", &"apuntar_der", &"apuntar_arriba", &"apuntar_abajo"), Ajustes.valores), zm_der)
		apuntando_stick = stick.length_squared() > 0.0
		if apuntando_stick:
			punteria = stick.normalized()
			if bool(Ajustes.valores.get("ayuda_apuntado", false)) and is_instance_valid(actor) and actor.is_inside_tree():
				punteria = _aplicar_ayuda_suave(actor, punteria)
			else:
				_ayuda_desfase = 0.0
		elif (bool(Ajustes.valores.get("auto_apuntado", false)) or Accesibilidad.auto_apuntado()) and is_instance_valid(actor) and actor.is_inside_tree():
			_ayuda_desfase = 0.0
			var auto_dir: Vector2 = _objetivo_auto_apuntado(actor)
			if auto_dir != Vector2.ZERO:
				punteria = auto_dir
			elif movimiento.length_squared() > 0.0:
				punteria = movimiento.normalized()
		else:
			_ayuda_desfase = 0.0
			if movimiento.length_squared() > 0.0:
				punteria = movimiento.normalized()
	else:
		apuntando_stick = false
		_ayuda_desfase = 0.0
		var hacia_cursor: Vector2 = actor.get_global_mouse_position() - actor.global_position
		if hacia_cursor.length_squared() > 0.0:
			punteria = hacia_cursor.normalized()
			# V2.2: el auto-apuntado del modo asistido también ayuda con el ratón (se pega suave al enemigo del cono).
			if Accesibilidad.auto_apuntado() and actor.is_inside_tree():
				punteria = _aplicar_ayuda_suave(actor, punteria)
