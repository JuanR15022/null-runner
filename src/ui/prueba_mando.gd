class_name PruebaMando
extends Label

## V2.5 · «Probar mando» (Opciones > Mando): diagnóstico en vivo para confirmar con un mando físico lo que las pruebas
## solo comprueban con eventos simulados (B-049 de nuevo). Muestra el mando en uso (nombre, GUID, índice y tipo de
## TipoMando), el valor crudo de los dos sticks y los gatillos y el que usa el juego (ControlHumano.leer_eje), los
## botones pulsados, la zona muerta aplicada, la dirección que ve NavegadorStick y sus pasos. Mientras está abierta
## escribe en DatosControles.PRUEBA_MANDO_LOG (rotado a mando.1.log al pasar de PRUEBA_MANDO_LOG_MAX): una línea al
## cambiar algo y otra cada PRUEBA_MANDO_LOG_PERIODO s. Sin mando dice «sin mando». Se cierra con B / Esc (Atrás).

const EJES: Array[JoyAxis] = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT,
	JOY_AXIS_TRIGGER_RIGHT]
const NOMBRES_DIR: Dictionary[Vector2i, String] = {Vector2i.ZERO: "PRUEBA_MANDO_DIR_CENTRO", Vector2i.UP: "PRUEBA_MANDO_DIR_ARRIBA",
	Vector2i.DOWN: "PRUEBA_MANDO_DIR_ABAJO", Vector2i.LEFT: "PRUEBA_MANDO_DIR_IZQUIERDA", Vector2i.RIGHT: "PRUEBA_MANDO_DIR_DERECHA"}

## Registro (las pruebas lo llevan a una carpeta propia).
static var ruta_log: String = DatosControles.PRUEBA_MANDO_LOG

var navegador: NavegadorStick
## Líneas escritas en el registro desde que se abrió (para las pruebas).
var lineas_log: int = 0
var _base_pasos: int = 0
var _registro: RegistroErrores
var _ultima_firma: String = ""
var _ultimo_ms: int = -100000


## Abre la pantalla dentro del panel de Opciones; Atrás y «Volver» regresan a Opciones > Mando.
static func abrir(pantalla: PantallaPrincipal) -> PruebaMando:
	pantalla._abrir(pantalla.tr("PRUEBA_MANDO"))
	var volver: Callable = PanelOpciones.controles.bind(pantalla, DatosControles.MANDO)
	pantalla._atras_panel = volver
	var ayuda: Label = Label.new()
	ayuda.text = pantalla.tr("PRUEBA_MANDO_AYUDA") % ProjectSettings.globalize_path(ruta_log)
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ayuda.custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	ayuda.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	pantalla._caja.add_child(ayuda)
	var prueba: PruebaMando = PruebaMando.new()
	prueba.navegador = pantalla.navegador_stick
	pantalla._caja.add_child(prueba)
	# Dos botones: subir y bajar entre ellos se ve en el foco y en el contador.
	pantalla._boton(pantalla.tr("PRUEBA_MANDO_REINICIAR"), prueba.reiniciar)
	pantalla._boton(pantalla.tr("VOLVER"), volver)
	return prueba


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	custom_minimum_size.x = DatosArte.OPCIONES_LISTA.x
	_base_pasos = navegador.movimientos if is_instance_valid(navegador) else 0
	_registro = RegistroErrores.new()
	_registro.ruta = ruta_log
	_registro.max_bytes = DatosControles.PRUEBA_MANDO_LOG_MAX
	_escribir("=== %s · NULL//RUNNER %s · %s · %s ===" % [Time.get_datetime_string_from_system(), PanelCreditos.version(),
		OS.get_name(), _lista_mandos()])
	ControlHumano.escuchar_conexion(_al_conectar)
	_actualizar()


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_al_conectar):
		Input.joy_connection_changed.disconnect(_al_conectar)
	_escribir("%s cerrada" % Time.get_time_string_from_system())


func _process(_delta: float) -> void:
	_actualizar()


## Pone a cero el contador de pasos del navegador.
func reiniciar() -> void:
	_base_pasos = navegador.movimientos if is_instance_valid(navegador) else 0
	Sonido.sfx(&"menu_aceptar")


## Lo que se ve ahora: mando, ejes crudos y del juego, botones, zona muerta, dirección del navegador y pasos.
func lectura() -> Dictionary:
	var conectados: Array[int] = ControlHumano.conectados()
	var dispositivo: int = ControlHumano.dispositivo_mando
	var real: bool = dispositivo >= 0 and dispositivo in Input.get_connected_joypads()
	var crudos: Array[float] = []
	var juego: Array[float] = []
	for eje: JoyAxis in EJES:
		crudos.append(Input.get_joy_axis(dispositivo, eje) if real else float(ControlHumano.valores_eje.get(eje, 0.0)))
		juego.append(ControlHumano.leer_eje(eje))
	var botones: Array[int] = []
	if dispositivo >= 0:
		for boton: int in range(JOY_BUTTON_SDL_MAX):
			if Input.is_joy_button_pressed(dispositivo, boton as JoyButton):
				botones.append(boton)
	var dir: Vector2i = navegador.direccion_actual() if is_instance_valid(navegador) else Vector2i.ZERO
	var pasos: int = (navegador.movimientos if is_instance_valid(navegador) else 0) - _base_pasos
	# V2.5 (revisión Codex, P3): si el único mando se desconecta, `dispositivo_mando` conserva su índice; la pantalla debe
	# decir «sin mando» al no quedar ninguno conectado.
	return {"conectados": conectados, "sin_mando": conectados.is_empty(), "dispositivo": dispositivo,
		"nombre": Input.get_joy_name(dispositivo) if real else "", "guid": Input.get_joy_guid(dispositivo) if real else "",
		"tipo": TipoMando.de_dispositivo(dispositivo) if real else ControlHumano.tipo_mando, "crudos": crudos, "juego": juego,
		"botones": botones, "zona": float(Ajustes.valores.get("zona_muerta", 0.25)), "umbral": NavegadorStick.umbral(),
		"dir": dir, "pasos": pasos}


## Texto de la pantalla para una lectura.
func texto(d: Dictionary) -> String:
	var lineas: PackedStringArray = []
	if bool(d["sin_mando"]):
		lineas.append(tr("PRUEBA_MANDO_SIN_MANDO"))
	else:
		var nombre: String = String(d["nombre"]) if not String(d["nombre"]).is_empty() else "—"
		lineas.append(tr("PRUEBA_MANDO_MANDO") % [nombre, int(d["dispositivo"]), String(d["tipo"])])
		lineas.append(tr("PRUEBA_MANDO_GUID") % [String(d["guid"]) if not String(d["guid"]).is_empty() else "—", str(d["conectados"])])
	var c: Array[float] = d["crudos"]
	var j: Array[float] = d["juego"]
	lineas.append(tr("PRUEBA_MANDO_STICKS") % [c[0], c[1], c[2], c[3]])
	lineas.append(tr("PRUEBA_MANDO_JUEGO") % [j[0], j[1], j[2], j[3]])
	lineas.append(tr("PRUEBA_MANDO_GATILLOS") % [c[4], c[5]])
	var nombres: PackedStringArray = []
	for boton: int in d["botones"]:
		var ev: InputEventJoypadButton = InputEventJoypadButton.new()
		ev.button_index = boton as JoyButton
		nombres.append("%s(%d)" % [Ajustes.nombre_evento(ev), boton])
	lineas.append(tr("PRUEBA_MANDO_BOTONES") % (", ".join(nombres) if not nombres.is_empty() else tr("PRUEBA_MANDO_NINGUNO")))
	lineas.append(tr("PRUEBA_MANDO_ZONA") % [float(d["zona"]), float(d["umbral"])])
	lineas.append(tr("PRUEBA_MANDO_NAVEGADOR") % [tr(String(NOMBRES_DIR.get(d["dir"], "PRUEBA_MANDO_DIR_CENTRO"))), int(d["pasos"])])
	return "\n".join(lineas)


## Línea del registro (sin traducir: es para quien lo lea).
static func linea_log(d: Dictionary) -> String:
	var c: Array[float] = d["crudos"]
	var j: Array[float] = d["juego"]
	return "%s disp=%d tipo=%s conectados=%s L=(%+.3f,%+.3f) R=(%+.3f,%+.3f) L2=%.3f R2=%.3f juegoL=(%+.3f,%+.3f) botones=%s zona=%.2f umbral=%.2f dir=%s pasos=%d" % [
		Time.get_time_string_from_system(), int(d["dispositivo"]), String(d["tipo"]), str(d["conectados"]), c[0], c[1], c[2], c[3],
		c[4], c[5], j[0], j[1], str(d["botones"]), float(d["zona"]), float(d["umbral"]), str(d["dir"]), int(d["pasos"])]


func _actualizar() -> void:
	var d: Dictionary = lectura()
	var nuevo: String = texto(d)
	if text != nuevo:
		text = nuevo
	# Firma con los ejes redondeados al cambio mínimo: el ruido del stick quieto no llena el registro.
	var paso: float = DatosControles.PRUEBA_MANDO_CAMBIO_EJE
	var redondeados: Array[float] = []
	for valor: float in d["crudos"]:
		redondeados.append(snappedf(valor, paso))
	var firma: String = "%d|%s|%s|%s|%d|%s" % [int(d["dispositivo"]), str(redondeados), str(d["botones"]), str(d["dir"]), int(d["pasos"]),
		str(d["conectados"])]
	var ahora: int = Time.get_ticks_msec()
	if firma != _ultima_firma or float(ahora - _ultimo_ms) >= DatosControles.PRUEBA_MANDO_LOG_PERIODO * 1000.0:
		_ultima_firma = firma
		_ultimo_ms = ahora
		_escribir(linea_log(d))


func _escribir(linea: String) -> void:
	if _registro == null:
		return
	_registro.escribir(linea)
	lineas_log += 1


func _al_conectar(dispositivo: int, conectado: bool) -> void:
	_escribir("%s %s %d %s" % [Time.get_time_string_from_system(), "conectado" if conectado else "desconectado", dispositivo,
		Input.get_joy_name(dispositivo) if conectado else ""])


static func _lista_mandos() -> String:
	var partes: PackedStringArray = []
	for dispositivo: int in Input.get_connected_joypads():
		partes.append("%d:%s [%s] %s" % [dispositivo, Input.get_joy_name(dispositivo), Input.get_joy_guid(dispositivo),
			str(Input.get_joy_info(dispositivo))])
	return "mandos: " + (", ".join(partes) if not partes.is_empty() else "ninguno")
