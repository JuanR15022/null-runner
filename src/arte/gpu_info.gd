class_name InfoGpu
extends RefCounted

## Información de la GPU en uso (V2-2) con funciones puras para pruebas y log seguro en headless.


## Lee el adaptador gráfico actual desde RenderingServer (en headless devuelve diccionario vacío marcado).
static func detectar() -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {"headless": true, "nombre": "", "vendor": "", "tipo": -1, "driver": ""}
	return {
		"headless": false,
		"nombre": RenderingServer.get_video_adapter_name(),
		"vendor": RenderingServer.get_video_adapter_vendor(),
		"tipo": int(RenderingServer.get_video_adapter_type()),
		"driver": RenderingServer.get_current_rendering_driver_name(),
	}


## Clave de traducción para el tipo de adaptador (RenderingDevice.DeviceType).
static func clave_tipo(tipo: int) -> String:
	match tipo:
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
			return "GPU_TIPO_DEDICADA"
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			return "GPU_TIPO_INTEGRADA"
		RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU:
			return "GPU_TIPO_VIRTUAL"
		RenderingDevice.DEVICE_TYPE_CPU:
			return "GPU_TIPO_CPU"
		_:
			return "GPU_TIPO_OTRA"


## ¿Parece gráfica integrada (tipo integrada o adaptador/fabricante Intel)? Pura sobre el diccionario recibido.
static func es_integrada(info: Dictionary) -> bool:
	if bool(info.get("headless", false)):
		return false
	var tipo: int = int(info.get("tipo", -1))
	if tipo == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return true
	var nombre: String = String(info.get("nombre", "")).to_lower()
	var vendor: String = String(info.get("vendor", "")).to_lower()
	return nombre.contains("intel") or vendor.contains("intel")


## V2-pulido: clave del registro de Windows donde queda la preferencia de GPU por ejecutable (tools/gpu_preferencia.ps1).
const CLAVE_PREFERENCIA: String = "HKCU\\Software\\Microsoft\\DirectX\\UserGpuPreferences"


## V2-pulido: ¿el valor de UserGpuPreferences pide alto rendimiento? ("GpuPreference=2;"). Pura, para las pruebas.
static func pide_alto_rendimiento(valor: String) -> bool:
	return valor.replace(" ", "").to_lower().contains("gpupreference=2")


## V2-pulido: valor de la preferencia de GPU de Windows para `ejecutable` (vacío sin pantalla, fuera de Windows o si
## no hay). Se lee con `reg query` (sin consola) solo al abrir Opciones → Gráficos.
static func preferencia_windows(ejecutable: String = "") -> String:
	if ejecutable.is_empty():
		ejecutable = OS.get_executable_path()
	if OS.get_name() != "Windows" or DisplayServer.get_name() == "headless" or ejecutable.is_empty():
		return ""
	var salida: Array = []
	if OS.execute("reg", ["query", CLAVE_PREFERENCIA, "/v", ejecutable.replace("/", "\\")], salida) != 0:
		return ""
	return valor_de_reg(salida[0] if not salida.is_empty() else "")


## V2-pulido: el dato (REG_SZ) de la salida de `reg query`, o vacío. Pura, para las pruebas.
static func valor_de_reg(salida: String) -> String:
	for linea: String in salida.split("\n"):
		var corte: int = linea.find("REG_SZ")
		if corte >= 0:
			return linea.substr(corte + "REG_SZ".length()).strip_edges()
	return ""


## V2-pulido: el aviso de gráfica integrada solo sale si se pidió alto rendimiento (preferencia de Windows) y aun así
## el juego corre en la integrada; si no se pidió (equipo solo con integrada, o elegido así), no se avisa.
static func avisar_integrada(info: Dictionary, pedido: bool) -> bool:
	return pedido and es_integrada(info)


## Texto legible para Opciones -> Gráficos ("—" en headless o sin datos).
static func resumen(info: Dictionary) -> String:
	if bool(info.get("headless", false)):
		return "—"
	var nombre: String = String(info.get("nombre", ""))
	if nombre.is_empty():
		return "—"
	var vendor: String = String(info.get("vendor", ""))
	if vendor.is_empty():
		vendor = "—"
	var driver: String = String(info.get("driver", ""))
	if driver.is_empty():
		driver = "—"
	var tipo_texto: String = TranslationServer.translate(clave_tipo(int(info.get("tipo", -1))))
	return TranslationServer.translate("GPU_RESUMEN") % [nombre, vendor, tipo_texto, driver]


## Línea segura para stdout al arrancar (nunca incluye ERROR ni WARNING).
static func linea_log(info: Dictionary) -> String:
	return "GPU: " + resumen(info)


## V2.2: preset recomendado para la GPU (pura, sobre el diccionario de `detectar`; `metodo` = método de render en uso).
## Renderizador de compatibilidad o render por software → bajo; integrada antigua (Intel HD/UHD...) → bajo; integrada
## moderna (Iris Xe, Arc integrada, Radeon de APU) o dedicada modesta → medio; dedicada → alto; sin datos → medio.
## Nunca recomienda «ultra» (se elige a mano). En headless devuelve el preset de serie (no se toca nada).
static func preset_recomendado(info: Dictionary, metodo: String = "") -> String:
	if bool(info.get("headless", false)):
		return DatosGraficos.PRESET_DEFECTO
	var nombre: String = String(info.get("nombre", "")).to_lower()
	var tipo: int = int(info.get("tipo", -1))
	if _contiene(nombre, DatosGraficos.GPU_SOFTWARE) or tipo == RenderingDevice.DEVICE_TYPE_CPU:
		return "bajo"
	if metodo == DatosGraficos.METODO_COMPATIBILIDAD:
		return "bajo"
	if nombre.is_empty():
		return DatosGraficos.PRESET_DESCONOCIDA
	if tipo == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		return "medio" if _contiene(nombre, DatosGraficos.GPU_MEDIA) else "alto"
	if _contiene(nombre, DatosGraficos.GPU_BAJA):
		return "bajo"
	if _contiene(nombre, DatosGraficos.GPU_MEDIA):
		return "medio"
	if tipo == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or es_integrada(info):
		return "medio"
	# Sin tipo (OpenGL no lo da): por el fabricante y el nombre de las dedicadas habituales.
	if nombre.contains("geforce") or nombre.contains("radeon rx") or nombre.contains("radeon pro") or nombre.contains("arc a") or nombre.contains("arc b"):
		return "alto"
	return DatosGraficos.PRESET_DESCONOCIDA


static func _contiene(nombre: String, patrones: Array[String]) -> bool:
	for patron: String in patrones:
		if nombre.contains(patron):
			return true
	return false
