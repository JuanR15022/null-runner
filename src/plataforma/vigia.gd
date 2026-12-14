class_name Vigia
extends Node

## V2.2 (listo para Steam): lo que vigila la pantalla principal para que el juego nunca se cierre ni se quede colgado
## de golpe: pausa al perder el foco de la ventana y al desconectarse el mando en plena partida (con aviso), aviso
## claro si el guardado no se pudo leer (con opciones) o no se pudo escribir (se reintenta; la partida sigue en
## memoria), salta una cinemática que da errores, registro de errores rotado y la capa de plataforma (Steam/nula).
## La crea PantallaPrincipal.preparar_interfaz; en --bot, --perf y sin pantalla no pausa nada por foco.

var pantalla: PantallaPrincipal
## En las pruebas se activa a mano (sin pantalla no se instala el registro ni la plataforma).
var activa: bool = false
var registro: RegistroErrores
var _reintento: float = 0.0
var _aviso: Label
## Avisos ya enseñados (el del guardado ilegible, una vez por sesión).
var _avisado_guardado: bool = false


static func crear(dueno: PantallaPrincipal) -> Vigia:
	var vigia: Vigia = Vigia.new()
	vigia.name = "Vigia"
	vigia.pantalla = dueno
	vigia.activa = DisplayServer.get_name() != "headless" and not Accesibilidad.automatico()
	dueno.add_child(vigia)
	return vigia


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ControlHumano.escuchar_conexion(_mando_conectado)
	Guardado.fallo_escritura.connect(_fallo_guardado)
	if activa:
		registro = RegistroErrores.instalar(DatosPlataforma.REGISTRO_RUTA, InfoGpu.linea_log(InfoGpu.detectar()))
		Plataforma.iniciar()
		Plataforma.sincronizar_logros(Guardado.historia)
		Plataforma.sincronizar_estadisticas(Juego.meta)
		if not Guardado.aviso_inicio.is_empty():
			mostrar_aviso_guardado.call_deferred()


func _exit_tree() -> void:
	if registro != null:
		OS.remove_logger(registro)
		registro = null
	if activa:
		Plataforma.cerrar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT and activa and bool(Ajustes.valores.get("pausa_foco", true)):
		pausar(&"foco")


func _process(delta: float) -> void:
	Plataforma.procesar()
	if registro != null and registro.tomar_errores_cine() > 0:
		saltar_cinematicas()
	if not Guardado.pendientes.is_empty():
		_reintento -= delta
		if _reintento <= 0.0:
			_reintento = DatosPlataforma.REINTENTO_GUARDADO
			if Guardado.reintentar_pendientes() == 0:
				aviso(tr("ERROR_GUARDADO_OK"))


## Pausa la partida en curso como la tecla de pausa y deja un aviso con el motivo (foco, mando). Devuelve si pausó.
func pausar(motivo: StringName) -> bool:
	if not is_instance_valid(pantalla) or not is_instance_valid(pantalla.flujo) or pantalla.flujo.acabada:
		return false
	if get_tree().paused or pantalla.flujo.cambiando() or pantalla.modal_abierto():
		return false
	get_tree().paused = true
	pantalla._pausa_manual = true
	pantalla._mostrar_pausa()
	if motivo == &"mando" and is_instance_valid(pantalla._caja):
		var texto: Label = Label.new()
		texto.text = tr("MANDO_DESCONECTADO")
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texto.custom_minimum_size.x = 420
		texto.add_theme_color_override("font_color", DatosArte.COLOR_AVISO_AMBAR)
		pantalla._caja.add_child(texto)
		pantalla._caja.move_child(texto, 1)
	return true


func _mando_conectado(dispositivo: int, conectado: bool) -> void:
	if conectado or not ControlHumano.mando_activo or dispositivo != ControlHumano.dispositivo_mando:
		return
	if not pausar(&"mando"):
		aviso(tr("MANDO_DESCONECTADO"))


## Guardado ilegible al arrancar: se explica qué pasó y se dan opciones (seguir con uno nuevo o abrir la carpeta, donde
## queda la copia .bak). Nunca una pantalla negra.
func mostrar_aviso_guardado() -> void:
	if _avisado_guardado or not is_instance_valid(pantalla) or is_instance_valid(pantalla.flujo):
		return
	_avisado_guardado = true
	pantalla._abrir(tr("ERROR_GUARDADO_TITULO"))
	pantalla._atras_panel = pantalla._menu
	var texto: Label = Label.new()
	texto.text = tr("ERROR_GUARDADO_LEER")
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.x = 520
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pantalla._caja.add_child(texto)
	pantalla._boton(tr("ERROR_GUARDADO_SEGUIR"), pantalla._menu)
	pantalla._boton(tr("OPCIONES_CARPETA"), func() -> void: PanelOpciones.abrir_carpeta())


func _fallo_guardado(_ruta: String, error: Error) -> void:
	_reintento = DatosPlataforma.REINTENTO_GUARDADO
	aviso(tr("ERROR_GUARDADO_ESCRIBIR") % error_string(error))


## Aviso breve en la esquina inferior derecha (no bloquea ni quita el foco).
func aviso(texto: String) -> Label:
	if not is_instance_valid(pantalla) or not is_instance_valid(pantalla._interfaz):
		return null
	if is_instance_valid(_aviso):
		_aviso.queue_free()
	_aviso = Label.new()
	_aviso.text = texto
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.add_theme_color_override("font_color", DatosArte.COLOR_AVISO_AMBAR)
	_aviso.add_theme_color_override("font_outline_color", Paleta.FONDO)
	_aviso.add_theme_constant_override("outline_size", 4)
	pantalla._interfaz.add_child(_aviso)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_aviso.offset_left = -520.0
	_aviso.offset_right = -DatosArte.HUD_MARGEN
	_aviso.offset_top = -96.0
	_aviso.offset_bottom = -48.0
	var reloj: SceneTreeTimer = get_tree().create_timer(DatosPlataforma.AVISO_SEGUNDOS, true, false, true)
	# Por id, no capturando el nodo: si la pantalla se cierra antes, la lambda no recibe un objeto liberado.
	var id_aviso: int = _aviso.get_instance_id()
	reloj.timeout.connect(func() -> void:
		var este: Object = instance_from_id(id_aviso)
		if is_instance_valid(este):
			(este as Node).queue_free())
	return _aviso


## Salta las cinemáticas abiertas (una que da errores no deja el juego colgado). Devuelve cuántas saltó.
func saltar_cinematicas() -> int:
	var saltadas: int = 0
	for nodo: Node in get_tree().root.find_children("*", "", true, false):
		if (nodo is Cinematica or nodo is CineJefe or nodo is CineRoot) and not nodo.is_queued_for_deletion():
			nodo.call(&"saltar")
			saltadas += 1
	return saltadas
