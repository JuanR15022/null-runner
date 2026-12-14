class_name TipoMando
extends RefCounted

## Detección pura del tipo de mando conectado (V2-2): PlayStation, Xbox o genérico.


static func _parsear_id(valor: Variant) -> int:
	if valor is int:
		return valor
	if valor is float:
		return int(valor)
	if valor is String:
		var texto: String = (valor as String).strip_edges().to_lower()
		if texto.is_empty():
			return 0
		if texto.begins_with("0x"):
			return texto.hex_to_int()
		var hex_letras: bool = texto.contains("a") or texto.contains("b") or texto.contains("c") or texto.contains("d") or texto.contains("e") or texto.contains("f")
		if hex_letras or (texto.length() == 4 and texto.begins_with("0") and texto.is_valid_hex_number()):
			return texto.hex_to_int()
		if texto.is_valid_int():
			return texto.to_int()
		if texto.is_valid_hex_number():
			return texto.hex_to_int()
	return 0


static func tiene_xinput(info: Dictionary) -> bool:
	return info.has("xinput_index") and info["xinput_index"] != null and int(info["xinput_index"]) >= 0


## Devuelve &"playstation", &"xbox" o &"generico" a partir del nombre y del diccionario de Input.get_joy_info().
static func de_info(nombre: String, info: Dictionary) -> StringName:
	if tiene_xinput(info):
		return DatosControles.TIPO_XBOX
	var vendor: int = _parsear_id(info.get("vendor_id", 0))
	var product: int = _parsear_id(info.get("product_id", 0))
	if vendor == DatosControles.SONY_VENDOR_ID and (product == 0 or product in DatosControles.SONY_PRODUCT_IDS):
		return DatosControles.TIPO_PLAYSTATION
	var completo: String = (nombre + " " + String(info.get("raw_name", ""))).to_lower()
	for clave: String in DatosControles.NOMBRES_PLAYSTATION:
		if completo.contains(clave):
			return DatosControles.TIPO_PLAYSTATION
	for clave: String in DatosControles.NOMBRES_XBOX:
		if completo.contains(clave):
			return DatosControles.TIPO_XBOX
	if vendor == DatosControles.SONY_VENDOR_ID:
		return DatosControles.TIPO_PLAYSTATION
	return DatosControles.TIPO_GENERICO


## Consulta directa al dispositivo conectado en Godot.
static func de_dispositivo(device: int) -> StringName:
	if device < 0:
		return DatosControles.TIPO_GENERICO
	return de_info(Input.get_joy_name(device), Input.get_joy_info(device))


## Familia de iconos a mostrar en UI según el tipo detectado y el ajuste "iconos_mando".
static func familia_iconos(tipo: StringName, preferencia: String = "") -> StringName:
	var modo: String = preferencia
	if modo.is_empty():
		modo = String(Ajustes.valores.get("iconos_mando", "auto"))
	if modo == "playstation":
		return DatosControles.TIPO_PLAYSTATION
	if modo == "xbox":
		return DatosControles.TIPO_XBOX
	if tipo == DatosControles.TIPO_PLAYSTATION:
		return DatosControles.TIPO_PLAYSTATION
	return DatosControles.TIPO_XBOX
