class_name NavegadorStick
extends Node

## V2.2 · el stick IZQUIERDO navega el foco en todos los menús (uno solo para todos, hijo de PantallaPrincipal).
## Causa del fallo que arregla: `ui_*` tiene el eje del stick con zona muerta 0,25, pero el foco de Godot solo se mueve con
## un eje si el evento está «pulsado» (|valor| >= 0,5) Y la acción acaba de pulsarse en ese mismo fotograma. Un stick real
## sube por pasos (0,1 -> 0,3 -> 0,7): la acción se activa al pasar 0,25 y al llegar a 0,5 ya no es «recién pulsada», así
## que no navegaba nunca (solo un golpe seco de un fotograma, y una sola vez, sin repetición). Los deslizadores, en cambio,
## se movían a saltos con cada evento del eje.
## Ahora: PantallaPrincipal._input le pasa cada evento; los ejes del stick izquierdo no llegan a la interfaz mientras hay un
## control con foco (`filtrar`), y en `_process` (también en pausa) se lee el stick con zona muerta, eje dominante e
## histéresis y se manda `ui_left/right/up/down` como la cruceta, con repetición al mantenerlo (DatosControles.NAV_STICK_*).
## Una lista desplegable (OptionButton cerrada) cambia de opción con izquierda/derecha. No mueve nada mientras algo del
## grupo GRUPO_BLOQUEO espera una entrada (captura del remapeo); tras un bloqueo hay que soltar el stick. Sin foco y sin
## menú (en partida) no hace nada: el stick sigue moviendo a NULL.
## V2.5 (B-049 de nuevo, DualSense de Juan): el tiempo es real (con hit-stop, cámara lenta o la velocidad de juego de
## Accesibilidad la repetición iba lentísima o se congelaba); el umbral es radial (una diagonal también navega); el rebote
## del muelle al soltar no da un paso hacia atrás; la cruceta y las flechas repiten al mantenerlas con el mismo retardo y
## ritmo que el stick (Godot no repite los botones del mando; los ecos del teclado se ignoran); solo cuenta la cruceta del
## mando en uso (un segundo mando «fantasma» con un botón pulsado ya no bloquea el stick); al desconectar o conectar un
## mando se olvida el estado; y si hay un menú abierto sin ningún control con foco, la primera dirección o «aceptar» enfoca
## el último control con foco del panel (o el primero) en vez de no hacer nada.

## Nodos que, mientras existan, bloquean la navegación con el stick (p. ej. la captura de una tecla en Opciones).
const GRUPO_BLOQUEO: StringName = &"bloquea_navegador_stick"
## Un control con esta meta (o de una clase de CLASES_PROPIAS) lleva su propia navegación con el stick y se deja en paz.
const META_PROPIA: StringName = &"navegacion_stick_propia"
## VistaMapa ya repite sola leyendo el estado de `ui_*` (incluye el eje): si también la moviera este nodo, iría doble.
const CLASES_PROPIAS: Array[StringName] = [&"VistaMapa"]
const ACCIONES: Dictionary[Vector2i, StringName] = {Vector2i.LEFT: &"ui_left", Vector2i.RIGHT: &"ui_right",
	Vector2i.UP: &"ui_up", Vector2i.DOWN: &"ui_down"}

## El único navegador que actúa (el último que entró al árbol): si hubiera dos pantallas, no da pasos dobles.
static var activo: NavegadorStick

## Pasos dados (foco o lista) desde que se creó; para las pruebas y la pantalla «Probar mando».
var movimientos: int = 0
## Devuelve el control que debe tomar el foco si hay un menú abierto y nadie lo tiene (lo pone PantallaPrincipal).
var panel_abierto: Callable = Callable()
var _dir: Vector2i = Vector2i.ZERO
var _dir_digital: Vector2i = Vector2i.ZERO
var _reloj: float = 0.0
var _esperar_suelta: bool = false
## Última dirección del stick que se soltó y segundos (reales) desde entonces: para descartar el rebote del muelle.
var _soltada: Vector2i = Vector2i.ZERO
var _desde_suelta: float = 0.0
var _ticks: int = 0
var _ultimo_foco: WeakRef = null
## «Aceptar» bajado (desde su primera pulsación hasta soltarlo del todo) y el control que tenía el foco entonces.
var _aceptar_abajo: bool = false
var _aceptar_en: WeakRef = null


## Crea el navegador como hijo de `padre` (si ya lo tiene, lo devuelve).
static func instalar(padre: Node) -> NavegadorStick:
	for hijo: Node in padre.get_children(true):
		if hijo is NavegadorStick:
			return hijo as NavegadorStick
	var nuevo: NavegadorStick = NavegadorStick.new()
	nuevo.name = "NavegadorStick"
	padre.add_child(nuevo, false, Node.INTERNAL_MODE_FRONT)
	return nuevo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ControlHumano.escuchar_conexion(_al_conectar)
	get_viewport().gui_focus_changed.connect(_al_cambiar_foco)


func _enter_tree() -> void:
	activo = self


func _exit_tree() -> void:
	if activo == self:
		activo = null
	if Input.joy_connection_changed.is_connected(_al_conectar):
		Input.joy_connection_changed.disconnect(_al_conectar)


func _process(delta: float) -> void:
	avanzar(delta)


## Segundos reales de este fotograma: `delta` viene escalado por Engine.time_scale (hit-stop 0,05, cámara lenta,
## velocidad de juego); con escala 0 se mide con el reloj.
func tiempo_real(delta: float) -> float:
	var ahora: int = Time.get_ticks_usec()
	var medido: float = float(ahora - _ticks) / 1000000.0 if _ticks > 0 else 0.0
	_ticks = ahora
	if Engine.time_scale > 0.001:
		return delta / Engine.time_scale
	return clampf(medido, 0.0, DatosControles.NAV_PASO_MAXIMO)


## ¿Hay que quitarle este evento a la interfaz? Sí si es un eje del stick izquierdo y hay un menú con foco (lo lleva
## `avanzar`), un eco de una flecha (la repetición la lleva `avanzar` al mismo ritmo que el stick) o una dirección o
## «aceptar» que este nodo ya usó (cambiar una lista cerrada, enfocar un menú sin foco). El estado de Input y
## ControlHumano ya lo tienen.
func filtrar(evento: InputEvent) -> bool:
	if evento is InputEventJoypadMotion:
		var eje: JoyAxis = (evento as InputEventJoypadMotion).axis
		if eje != JOY_AXIS_LEFT_X and eje != JOY_AXIS_LEFT_Y:
			return false
		return _foco_navegable() != null
	if not (evento is InputEventKey or evento is InputEventJoypadButton) or not is_inside_tree() or activo != self:
		return false
	if _aceptar_mantenido(evento):
		return true
	var dir: Vector2i = direccion_de_evento(evento)
	var aceptar: bool = evento.is_action_pressed(&"ui_accept")
	var cancelar: bool = evento.is_action_pressed(&"ui_cancel")
	if dir == Vector2i.ZERO and not aceptar and not cancelar:
		return false
	if not evento.is_pressed():
		return false
	var foco: Control = _foco_navegable()
	# V2.5: un campo de una línea en edición (Godot 4.4+) se quedaba con Esc / Círculo (la primera pulsación solo dejaba de
	# editar) y con arriba/abajo (no salía del campo). Se deja de editar y el evento sigue: Atrás vuelve y el foco baja.
	if foco is LineEdit and (foco as LineEdit).is_editing() and not evento.is_echo() and (dir.y != 0 or cancelar):
		(foco as LineEdit).unedit()
		return false
	if cancelar:
		return false
	if evento.is_echo():
		return evento is InputEventKey and dir != Vector2i.ZERO and foco != null and not _es_texto(foco)
	if _foco_real() == null and not bloqueado():
		return _enfocar_defecto()
	if foco != null and dir.x != 0 and foco is OptionButton and not (foco as OptionButton).get_popup().visible:
		_cambiar_lista(foco as OptionButton, dir.x)
		return true
	return false


## V2.5: una pulsación de «aceptar» que se mantiene no activa el botón al que llega el foco navegando. Mientras sigue
## abajo pueden llegar más pulsaciones sin suelta entre medias (un mando duplicado por Steam Input o DS4Windows, A y Enter
## a la vez, un driver que repite): el botón nuevo se armaba con ellas y se activaba al soltar (la tienda se cerraba con
## «Seguir» al bajar con la cruceta y A mantenido). Solo cuenta la pulsación que empezó con el foco en ese control.
## Devuelve si hay que tragarse el evento.
func _aceptar_mantenido(evento: InputEvent) -> bool:
	if not evento.is_action(&"ui_accept", true):
		return false
	if not evento.is_pressed():
		if not Input.is_action_pressed(&"ui_accept"):
			_aceptar_abajo = false
		return false
	if evento.is_echo():
		return false
	var foco: Control = _foco_real()
	if not _aceptar_abajo:
		_aceptar_abajo = true
		_aceptar_en = weakref(foco) if foco != null else null
		return false
	var origen: Control = _aceptar_en.get_ref() as Control if _aceptar_en != null else null
	return foco != origen


## Dirección `ui_*` de un evento de tecla o botón (sin ejes), o cero.
static func direccion_de_evento(evento: InputEvent) -> Vector2i:
	if evento is InputEventJoypadMotion:
		return Vector2i.ZERO
	for dir: Vector2i in ACCIONES:
		if InputMap.has_action(ACCIONES[dir]) and evento.is_action(ACCIONES[dir], true):
			return dir
	return Vector2i.ZERO


## Inclinación del stick izquierdo (-1..1 por eje) del mando en uso (ControlHumano.leer_eje).
static func stick() -> Vector2:
	return Vector2(ControlHumano.leer_eje(JOY_AXIS_LEFT_X), ControlHumano.leer_eje(JOY_AXIS_LEFT_Y))


## Inclinación mínima para mover: la de DatosControles o la zona muerta de Opciones si es mayor.
static func umbral() -> float:
	var zona: float = clampf(float(Ajustes.valores.get("zona_muerta", 0.25)), DatosControles.ZONA_MUERTA_MIN, DatosControles.ZONA_MUERTA_MAX)
	return maxf(DatosControles.NAV_STICK_UMBRAL, zona)


## Dirección (eje dominante) del stick con histéresis: la que ya iba se mantiene mientras su eje no baje de
## `umbral - histeresis` y el otro no la supere por más de la histéresis; una nueva necesita que la inclinación total
## (radial, V2.5) pase el umbral.
static func direccion(valor: Vector2, actual: Vector2i, minimo: float, histeresis: float) -> Vector2i:
	var ax: float = absf(valor.x)
	var ay: float = absf(valor.y)
	if actual != Vector2i.ZERO:
		var horizontal: bool = actual.x != 0
		var propio: float = ax if horizontal else ay
		var otro: float = ay if horizontal else ax
		var signo: float = signf(valor.x) if horizontal else signf(valor.y)
		var esperado: float = float(actual.x) if horizontal else float(actual.y)
		if is_equal_approx(signo, esperado) and propio >= maxf(0.0, minimo - histeresis) and otro <= propio + histeresis:
			return actual
	if valor.length() < minimo:
		return Vector2i.ZERO
	if ax >= ay:
		return Vector2i(int(signf(valor.x)), 0)
	return Vector2i(0, int(signf(valor.y)))


## Un paso del navegador; devuelve cuántos movimientos hizo (0 o 1).
func avanzar(delta: float) -> int:
	var real: float = tiempo_real(delta)
	if _aceptar_abajo and not Input.is_action_pressed(&"ui_accept"):
		# La suelta no pasó por `filtrar` (se la quedó otro nodo): se da por soltado.
		_aceptar_abajo = false
	var valor: Vector2 = stick()
	var nueva: Vector2i = direccion(valor, _dir, umbral(), DatosControles.NAV_STICK_HISTERESIS)
	# Rebote: al soltar, el muelle cruza un instante al lado contrario (sin llegar al fondo); eso no es una dirección nueva.
	if nueva == Vector2i.ZERO and _dir != Vector2i.ZERO:
		_soltada = _dir
		_desde_suelta = 0.0
	else:
		_desde_suelta += real
	if nueva != Vector2i.ZERO and nueva == -_soltada and _desde_suelta < DatosControles.NAV_STICK_REBOTE \
			and valor.length() < DatosControles.NAV_STICK_REBOTE_FUERZA:
		nueva = Vector2i.ZERO
	var digital: Vector2i = direccion_digital()
	var foco: Control = _foco_navegable()
	if bloqueado():
		# Capturando una tecla: no mueve; si el stick estaba inclinado, hay que soltarlo antes.
		_esperar_suelta = nueva != Vector2i.ZERO
		_dir = nueva
		_dir_digital = digital
		return 0
	if foco == null:
		# Menú abierto sin foco (V2.5): el primer empujón enfoca su control. En partida no hay menú: el stick mueve a NULL.
		if nueva != Vector2i.ZERO and nueva != _dir and not _esperar_suelta and _foco_real() == null and _enfocar_defecto():
			_dir = nueva
			_reloj = DatosControles.NAV_STICK_RETARDO
			return 1
		_esperar_suelta = nueva != Vector2i.ZERO
		_dir = nueva
		_dir_digital = digital
		return 0
	if digital != Vector2i.ZERO:
		# La cruceta o las flechas: el primer paso lo da Godot (o `filtrar`); aquí solo la repetición, al ritmo del stick.
		# El stick espera para no duplicar el paso.
		_dir = nueva
		if digital != _dir_digital:
			_dir_digital = digital
			_reloj = DatosControles.NAV_STICK_RETARDO
			return 0
		if _es_texto(foco):
			return 0
		return _repetir(foco, digital, real)
	if _dir_digital != Vector2i.ZERO:
		# Se soltó la cruceta con el stick aún inclinado: sin salto inmediato, sigue tras el retardo.
		_dir_digital = Vector2i.ZERO
		_reloj = DatosControles.NAV_STICK_RETARDO
	if _esperar_suelta:
		_esperar_suelta = nueva != Vector2i.ZERO
		_dir = nueva
		return 0
	if nueva == Vector2i.ZERO:
		_dir = nueva
		return 0
	if nueva != _dir:
		_dir = nueva
		_reloj = DatosControles.NAV_STICK_RETARDO
		return _mover(foco, nueva)
	return _repetir(foco, nueva, real)


func _repetir(foco: Control, dir: Vector2i, real: float) -> int:
	_reloj -= real
	if _reloj > 0.0:
		return 0
	_reloj += DatosControles.NAV_STICK_REPETICION
	if _reloj <= 0.0:
		_reloj = DatosControles.NAV_STICK_REPETICION
	return _mover(foco, dir)


## Dirección que ve ahora (la cruceta o las flechas si están pulsadas; si no, el stick), para «Probar mando».
func direccion_actual() -> Vector2i:
	return _dir_digital if _dir_digital != Vector2i.ZERO else _dir


## ¿Hay algo esperando una entrada (captura del remapeo)?
func bloqueado() -> bool:
	return is_inside_tree() and get_tree().get_first_node_in_group(GRUPO_BLOQUEO) != null


## ¿Está pulsada alguna dirección de `ui_*` por tecla o por la cruceta del mando en uso? Los ejes no cuentan.
static func digital_pulsado() -> bool:
	return direccion_digital() != Vector2i.ZERO


## Dirección `ui_*` pulsada ahora por tecla o por un botón del mando en uso (V2.5: no de cualquier mando conectado).
static func direccion_digital() -> Vector2i:
	for dir: Vector2i in ACCIONES:
		var accion: StringName = ACCIONES[dir]
		if not InputMap.has_action(accion):
			continue
		for ev: InputEvent in InputMap.action_get_events(accion):
			if ev is InputEventKey:
				var tecla: InputEventKey = ev
				if (tecla.physical_keycode != KEY_NONE and Input.is_physical_key_pressed(tecla.physical_keycode)) or (tecla.keycode != KEY_NONE and Input.is_key_pressed(tecla.keycode)):
					return dir
			elif ev is InputEventJoypadButton and ControlHumano.dispositivo_mando >= 0:
				if Input.is_joy_button_pressed(ControlHumano.dispositivo_mando, (ev as InputEventJoypadButton).button_index):
					return dir
	return Vector2i.ZERO


## Control con foco al que se le puede mandar la navegación, o null (sin foco, oculto o con navegación propia).
func _foco_navegable() -> Control:
	if not is_inside_tree() or activo != self:
		return null
	var foco: Control = _foco_real()
	if foco == null or foco.has_meta(META_PROPIA):
		return null
	var guion: Script = foco.get_script() as Script
	if guion != null and guion.get_global_name() in CLASES_PROPIAS:
		return null
	return foco


## Control con el foco de verdad (visible y fuera de un panel que se va), o null.
func _foco_real() -> Control:
	if not is_inside_tree():
		return null
	var foco: Control = get_viewport().gui_get_focus_owner()
	if foco == null or not foco.is_visible_in_tree() or foco.focus_mode == Control.FOCUS_NONE or foco.is_queued_for_deletion():
		return null
	return foco


## Red de seguridad (V2.5): hay un menú abierto y nadie tiene el foco. Enfoca el último control enfocado de ese menú o su
## primer control enfocable. Devuelve si enfocó algo.
func _enfocar_defecto() -> bool:
	if not panel_abierto.is_valid():
		return false
	var raiz: Control = panel_abierto.call() as Control
	var destino: Control = control_defecto(raiz, _ultimo_foco.get_ref() as Control if _ultimo_foco != null else null)
	if destino == null:
		return false
	destino.set_meta(&"silencio_foco", true)
	destino.grab_focus()
	destino.remove_meta(&"silencio_foco")
	movimientos += 1
	return true


## Control que debe recibir el foco dentro de `raiz`: `recordado` si sigue ahí y se puede enfocar; si no, el primero.
static func control_defecto(raiz: Control, recordado: Control = null) -> Control:
	if raiz == null or not is_instance_valid(raiz) or raiz.is_queued_for_deletion() or not raiz.is_visible_in_tree():
		return null
	if recordado != null and is_instance_valid(recordado) and raiz.is_ancestor_of(recordado) and enfocable(recordado):
		return recordado
	for nodo: Node in raiz.find_children("*", "Control", true, false):
		if enfocable(nodo as Control):
			return nodo as Control
	return null


## ¿Se le puede dar el foco con el mando (visible, FOCUS_ALL y no desactivado)?
static func enfocable(control: Control) -> bool:
	if control == null or not control.is_visible_in_tree() or control.focus_mode != Control.FOCUS_ALL or control.is_queued_for_deletion():
		return false
	return not (control is BaseButton and (control as BaseButton).disabled)


static func _es_texto(control: Control) -> bool:
	return control is LineEdit or control is TextEdit


func _al_cambiar_foco(control: Control) -> void:
	if control != null:
		_ultimo_foco = weakref(control)


## Un mando se conectó o se desconectó: se olvida lo que se veía (ejes, dirección y la espera de soltar).
func _al_conectar(dispositivo: int, conectado: bool) -> void:
	ControlHumano.mando_conectado(dispositivo, conectado)
	_dir = Vector2i.ZERO
	_dir_digital = Vector2i.ZERO
	_soltada = Vector2i.ZERO
	_esperar_suelta = false


func _mover(foco: Control, dir: Vector2i) -> int:
	if foco is OptionButton and dir.x != 0 and not (foco as OptionButton).get_popup().visible:
		if not _cambiar_lista(foco as OptionButton, dir.x):
			return 0
		movimientos += 1
		return 1
	if foco is LineEdit and (foco as LineEdit).is_editing() and dir.y != 0:
		(foco as LineEdit).unedit()
	var accion: StringName = ACCIONES[dir]
	for pulsada: bool in [true, false]:
		var evento: InputEventAction = InputEventAction.new()
		evento.action = accion
		evento.pressed = pulsada
		get_viewport().push_input(evento)
	movimientos += 1
	return 1


## Pasa la lista a la opción anterior/siguiente activa (sin dar la vuelta) y avisa como si se hubiera elegido.
static func _cambiar_lista(lista: OptionButton, paso: int) -> bool:
	var indice: int = lista.selected + paso
	while indice >= 0 and indice < lista.item_count:
		if not lista.is_item_disabled(indice) and not lista.is_item_separator(indice):
			lista.select(indice)
			lista.item_selected.emit(indice)
			return true
		indice += paso
	return false
