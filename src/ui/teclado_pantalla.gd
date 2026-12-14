class_name TecladoPantalla
extends VBoxContainer

## V2.1: teclado en pantalla simple para escribir un código con mando (también vale con ratón). Rejilla a-z y 0-9 más
## «borrar» y «aceptar»; se mueve con la cruceta o el stick (navegación de foco de la interfaz) y escribe con aceptar (cruz).
## Atajos del mando: cuadrado (X en Xbox) borra y Start/Options envía. Sin estado del juego: solo guarda `texto` y avisa.

signal cambiado(texto: String)
signal enviado(texto: String)

var texto: String = ""
var botones: Dictionary = {}
var boton_borrar: Button
var boton_aceptar: Button
var _ayuda: Label


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	for fila_texto: String in DatosCodigos.TECLAS:
		var fila: HBoxContainer = _nueva_fila()
		for indice: int in range(fila_texto.length()):
			var caracter: String = fila_texto.substr(indice, 1)
			botones[caracter] = _tecla(fila, caracter, escribir.bind(caracter))
		if fila_texto == DatosCodigos.TECLAS[DatosCodigos.TECLAS.size() - 1]:
			boton_borrar = _tecla(fila, tr("TECLADO_BORRAR"), borrar, 2.0)
			boton_aceptar = _tecla(fila, tr("TECLADO_ACEPTAR"), enviar, 2.5)
	_ayuda = Label.new()
	_ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.add_theme_color_override("font_color", Paleta.BORDE.lerp(Paleta.TINTA, 0.6))
	add_child(_ayuda)
	Eventos.dispositivo_cambiado.connect(_refrescar_ayuda)
	_refrescar_ayuda()


func _exit_tree() -> void:
	if Eventos.dispositivo_cambiado.is_connected(_refrescar_ayuda):
		Eventos.dispositivo_cambiado.disconnect(_refrescar_ayuda)


func _nueva_fila() -> HBoxContainer:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 4)
	add_child(fila)
	return fila


func _tecla(fila: HBoxContainer, rotulo: String, accion: Callable, ancho: float = 1.0) -> Button:
	var boton: Button = Button.new()
	boton.text = rotulo
	boton.focus_mode = Control.FOCUS_ALL
	boton.custom_minimum_size = Vector2(DatosCodigos.TECLA_TAMANO.x * ancho + (ancho - 1.0) * 4.0, DatosCodigos.TECLA_TAMANO.y)
	boton.pressed.connect(accion)
	fila.add_child(boton)
	return boton


## Pone el foco en la primera tecla (con mando: así la cruceta ya mueve por el teclado).
func foco_inicial() -> void:
	if botones.has("a"):
		(botones["a"] as Button).grab_focus()


func poner_texto(nuevo: String) -> void:
	texto = nuevo.substr(0, DatosCodigos.LARGO_MAX)


func escribir(caracter: String) -> void:
	if texto.length() >= DatosCodigos.LARGO_MAX:
		Sonido.sfx(&"compra_denegada")
		return
	texto += caracter
	Sonido.sfx(&"menu_mover", null, 1.2)
	cambiado.emit(texto)


func borrar() -> void:
	if texto.is_empty():
		return
	texto = texto.left(texto.length() - 1)
	Sonido.sfx(&"menu_atras")
	cambiado.emit(texto)


func enviar() -> void:
	enviado.emit(texto)


func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree() or not evento is InputEventJoypadButton or not evento.is_pressed() or evento.is_echo():
		return
	var foco: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if foco == null or not is_ancestor_of(foco):
		return
	match (evento as InputEventJoypadButton).button_index:
		JOY_BUTTON_X:
			get_viewport().set_input_as_handled()
			borrar()
		JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			enviar()


## Ayuda con los nombres de los botones del mando activo (cruz/cuadrado/Options en PlayStation; A/X/Menú en Xbox).
func _refrescar_ayuda(_tipo: StringName = &"") -> void:
	if not is_instance_valid(_ayuda):
		return
	_ayuda.text = texto_ayuda()


func texto_ayuda() -> String:
	var familia: StringName = Controles.familia_actual()
	if familia == DatosControles.TIPO_TECLADO:
		return tr("TECLADO_AYUDA_TECLADO")
	var nombres: Array[String] = []
	for boton: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START, JOY_BUTTON_B]:
		var evento: InputEventJoypadButton = InputEventJoypadButton.new()
		evento.button_index = boton
		nombres.append(Controles.texto_evento(evento, familia))
	return tr("TECLADO_AYUDA_MANDO") % nombres
