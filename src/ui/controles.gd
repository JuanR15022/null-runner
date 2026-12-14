class_name Controles
extends RefCounted

## Fuente única para iconos y nombres de teclas/botones en toda la UI (V2-2).
## Respeta el último dispositivo usado, el tipo de mando (PlayStation / Xbox / genérico), el ajuste `iconos_mando` y el remapeo.


static func familia_actual() -> StringName:
	if not ControlHumano.mando_activo:
		return DatosControles.TIPO_TECLADO
	return TipoMando.familia_iconos(ControlHumano.tipo_mando)


static func evento_de(accion: StringName, familia: StringName = &"") -> InputEvent:
	var fam: StringName = familia if familia != &"" else familia_actual()
	var disp: StringName = DatosControles.TECLADO if fam == DatosControles.TIPO_TECLADO else DatosControles.MANDO
	return Ajustes.asignacion(accion, disp)


static func texto_evento(evento: InputEvent, familia: StringName = &"") -> String:
	var fam: StringName = familia if familia != &"" else familia_actual()
	if evento == null:
		return TranslationServer.translate("SIN_ASIGNAR")
	if evento is InputEventKey:
		var tecla: InputEventKey = evento
		var codigo: Key = tecla.physical_keycode if tecla.physical_keycode != KEY_NONE else tecla.keycode
		if DisplayServer.get_name() != "headless" and tecla.physical_keycode != KEY_NONE:
			codigo = DisplayServer.keyboard_get_keycode_from_physical(tecla.physical_keycode)
		# Pulido v2.2: las teclas con nombre («Space», «Escape», «Enter»...) salían en inglés también en español.
		var nombre: String = OS.get_keycode_string(codigo)
		var clave: String = "TECLA_NOMBRE_" + nombre.to_upper().replace(" ", "_")
		var traducido: String = TranslationServer.translate(clave)
		return nombre if traducido == clave else traducido
	if evento is InputEventMouseButton:
		return TranslationServer.translate("RATON_%d" % (evento as InputEventMouseButton).button_index)
	if evento is InputEventJoypadButton:
		var indice: int = (evento as InputEventJoypadButton).button_index
		var tabla: Dictionary[int, String] = DatosControles.NOMBRES_BOTON_PS if fam == DatosControles.TIPO_PLAYSTATION else DatosControles.NOMBRES_BOTON_XBOX
		if tabla.has(indice):
			return TranslationServer.translate(tabla[indice])
		return TranslationServer.translate("MANDO_BOTON") % indice
	if evento is InputEventJoypadMotion:
		var eje: InputEventJoypadMotion = evento
		if eje.axis == JOY_AXIS_TRIGGER_LEFT:
			return TranslationServer.translate("BTN_PS_L2" if fam == DatosControles.TIPO_PLAYSTATION else "BTN_XBOX_LT")
		if eje.axis == JOY_AXIS_TRIGGER_RIGHT:
			return TranslationServer.translate("BTN_PS_R2" if fam == DatosControles.TIPO_PLAYSTATION else "BTN_XBOX_RT")
		var stick: String = TranslationServer.translate("STICK_IZQ") if eje.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] else TranslationServer.translate("STICK_DER")
		var flecha: String = ("→" if eje.axis_value > 0.0 else "←") if eje.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X] else ("↓" if eje.axis_value > 0.0 else "↑")
		return "%s %s" % [stick, flecha]
	return TranslationServer.translate("SIN_ASIGNAR")


static func texto_de(accion: StringName, familia: StringName = &"") -> String:
	var fam: StringName = familia if familia != &"" else familia_actual()
	var evento: InputEvent = evento_de(accion, fam)
	if evento != null:
		return texto_evento(evento, fam)
	return TranslationServer.translate("SIN_ASIGNAR")


static func _icono_id_de_evento(evento: InputEvent, fam: StringName) -> String:
	if evento is InputEventMouseButton:
		return String(DatosControles.ICONOS_RATON.get((evento as InputEventMouseButton).button_index, ""))
	if evento is InputEventJoypadButton:
		var tabla: Dictionary[int, String] = DatosControles.ICONOS_BOTON_PS if fam == DatosControles.TIPO_PLAYSTATION else DatosControles.ICONOS_BOTON_XBOX
		return String(tabla.get((evento as InputEventJoypadButton).button_index, ""))
	if evento is InputEventJoypadMotion:
		var tabla: Dictionary[int, String] = DatosControles.ICONOS_EJE_PS if fam == DatosControles.TIPO_PLAYSTATION else DatosControles.ICONOS_EJE_XBOX
		var movimiento: InputEventJoypadMotion = evento
		if tabla.has(movimiento.axis):
			return String(tabla[movimiento.axis])
		return icono_stick(movimiento, fam)
	return ""


## V2.1: glifo del stick (L/R) inclinado en la dirección de un eje; vacío si el eje no es de stick.
static func icono_stick(movimiento: InputEventJoypadMotion, familia: StringName) -> String:
	var lado: String = DatosControles.ICONOS_STICK_LADO.get(movimiento.axis, "")
	if lado.is_empty():
		return ""
	var positivo: bool = movimiento.axis_value > 0.0
	var vertical: bool = movimiento.axis in [JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_Y]
	var direccion: String = ("abajo" if positivo else "arriba") if vertical else ("der" if positivo else "izq")
	var prefijo: String = "ps" if familia == DatosControles.TIPO_PLAYSTATION else "xbox"
	return "%s_%s_%s" % [prefijo, lado, direccion]


static func _cargar_icono(id_icono: String, tamano: int) -> Texture2D:
	if id_icono.is_empty():
		return null
	var tex: Texture2D = Arte.icono(StringName(id_icono), tamano, "mandos") if tamano >= 32 else null
	if tex == null:
		tex = Arte.ui(StringName(id_icono))
	if tex == null:
		tex = Arte.icono(StringName(id_icono), tamano, "mandos")
	return tex


## Devuelve {"textura": Texture2D, "letra": String} para una acción y familia. Nunca deja texto vacío si falta el icono.
static func icono_de(accion: StringName, familia: StringName = &"", tamano: int = 16) -> Dictionary:
	var fam: StringName = familia if familia != &"" else familia_actual()
	var disp: StringName = DatosControles.TECLADO if fam == DatosControles.TIPO_TECLADO else DatosControles.MANDO
	var actual: InputEvent = evento_de(accion, fam)
	if actual != null:
		var id_icono: String = _icono_id_de_evento(actual, fam)
		var tex: Texture2D = _cargar_icono(id_icono, tamano)
		if tex != null:
			return {"textura": tex, "letra": ""}
		if fam == DatosControles.TIPO_TECLADO and Ajustes.por_defecto(accion, disp) and DatosArte.CONTROLES.has(accion):
			var def_teclado: String = String(DatosArte.CONTROLES[accion].get("teclado", ""))
			if def_teclado.begins_with("tecla:"):
				return {"textura": Arte.ui(&"tecla_vacia"), "letra": def_teclado.get_slice(":", 1)}
		return {"textura": Arte.ui(&"tecla_vacia"), "letra": texto_evento(actual, fam)}
	var fila: Dictionary = DatosArte.CONTROLES.get(accion, {})
	var id_def: String = String(fila.get("teclado" if fam == DatosControles.TIPO_TECLADO else "mando", ""))
	if id_def.begins_with("tecla:"):
		return {"textura": Arte.ui(&"tecla_vacia"), "letra": id_def.get_slice(":", 1)}
	var tex_def: Texture2D = _cargar_icono(id_def, tamano)
	if tex_def != null:
		return {"textura": tex_def, "letra": ""}
	return {"textura": Arte.ui(&"tecla_vacia"), "letra": texto_de(accion, fam)}


## Texto dinámico para los carteles de la primera sala según el dispositivo y remapeo actual.
static func texto_tutorial(clave: String) -> String:
	match clave:
		"TUTORIAL_MOVER":
			if ControlHumano.mando_activo:
				# V2-pulido: la cruceta ya no mueve en juego (arriba = usar objeto): solo el stick izquierdo.
				return TranslationServer.translate("TUTORIAL_MOVER_DIN") % TranslationServer.translate("STICK_IZQ")
			var teclas: PackedStringArray = [texto_de(&"mover_arriba"), texto_de(&"mover_izq"), texto_de(&"mover_abajo"), texto_de(&"mover_der")]
			return TranslationServer.translate("TUTORIAL_MOVER_DIN") % "".join(teclas)
		"TUTORIAL_ATACAR":
			return TranslationServer.translate("TUTORIAL_ATACAR_DIN") % texto_de(&"atacar")
		"TUTORIAL_DASH":
			return TranslationServer.translate("TUTORIAL_DASH_DIN") % texto_de(&"dash")
		"TUTORIAL_HABILIDAD":
			return TranslationServer.translate("TUTORIAL_HABILIDAD_DIN") % texto_de(&"habilidad")
		# V2.2: tutorial de armas (tercer cartel: el botón de cambiar entre las dos ranuras).
		"TUTORIAL_ARMAS_3":
			return TranslationServer.translate("TUTORIAL_ARMAS_3") % texto_de(&"cambiar_arma")
	return TranslationServer.translate(clave)
