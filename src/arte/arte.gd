class_name Arte
extends RefCounted

## Cargador del arte (fase 4): lee los tres manifiestos una vez y crea por código, con caché, los SpriteFrames,
## iconos, retratos, texturas de UI y atlas. Nunca falla: si algo no existe devuelve null o un diccionario vacío y
## quien lo pide mantiene su marcador dibujado. Acepta "fotogramas" y "frames" (los manifiestos usan uno u otro).

static var _cargado: bool = false
static var _sprites: Dictionary = {}
static var _retratos: Dictionary = {}
static var _iconos: Dictionary = {}
static var _atlas: Dictionary = {}
static var _ui: Dictionary = {}
static var _frames: Dictionary = {}
static var _texturas: Dictionary = {}
static var _estilos: Dictionary = {}
static var _luz: Texture2D
## Problemas encontrados al leer los manifiestos (las pruebas los listan).
static var errores: PackedStringArray = []


## ¿Hay pantalla de verdad? En headless no se crean luces, partículas ni shaders.
static func graficos() -> bool:
	return DisplayServer.get_name() != "headless"


static func _cargar() -> void:
	if _cargado:
		return
	_cargado = true
	for ruta: String in DatosArte.MANIFIESTOS:
		var datos: Variant = leer_manifiesto(ruta)
		if not datos is Dictionary:
			errores.append("No se pudo leer " + ruta)
			continue
		_sprites.merge(datos.get("sprites", {}))
		_retratos.merge(datos.get("retratos", {}))
		_atlas.merge(datos.get("atlas", {}))
		_ui.merge(datos.get("ui", {}))
		var grupos: Dictionary = datos.get("iconos", {})
		for categoria: String in grupos:
			var actual: Dictionary = _iconos.get_or_add(categoria, {})
			actual.merge(grupos[categoria])


static func leer_manifiesto(ruta: String) -> Variant:
	if not FileAccess.file_exists(ruta):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(ruta))


static func sprites() -> Dictionary:
	_cargar()
	return _sprites


static func info(id: StringName) -> Dictionary:
	_cargar()
	return _sprites.get(String(id), {})


static func existe(id: StringName) -> bool:
	return frames(id) != null


static func textura(ruta: String) -> Texture2D:
	if ruta.is_empty():
		return null
	if _texturas.has(ruta):
		return _texturas[ruta]
	var cargada: Texture2D = null
	if ResourceLoader.exists(ruta):
		cargada = load(ruta) as Texture2D
	_texturas[ruta] = cargada
	return cargada


## Número de fotogramas de una animación del manifiesto ("fotogramas" o "frames").
static func fotogramas(animacion: Dictionary) -> int:
	return int(animacion.get("fotogramas", animacion.get("frames", 1)))


## SpriteFrames del sprite (una animación por cada una del manifiesto), o null si no carga.
static func frames(id: StringName) -> SpriteFrames:
	var clave: String = String(id)
	if _frames.has(clave):
		return _frames[clave]
	var datos: Dictionary = info(id)
	var resultado: SpriteFrames = _crear_frames(datos) if not datos.is_empty() else null
	_frames[clave] = resultado
	return resultado


static func _crear_frames(datos: Dictionary) -> SpriteFrames:
	var ancho: int = int(datos.get("ancho", 0))
	var alto: int = int(datos.get("alto", 0))
	var animaciones: Dictionary = datos.get("animaciones", {})
	if ancho <= 0 or alto <= 0 or animaciones.is_empty():
		return null
	var conjunto: SpriteFrames = SpriteFrames.new()
	conjunto.remove_animation(&"default")
	for nombre: String in animaciones:
		var animacion: Dictionary = animaciones[nombre]
		var hoja: Texture2D = textura(String(animacion.get("archivo", "")))
		if hoja == null:
			continue
		var cuantos: int = mini(fotogramas(animacion), floori(float(hoja.get_width()) / ancho))
		var fila: int = int(animacion.get("fila", 0))
		if cuantos <= 0 or (fila + 1) * alto > hoja.get_height():
			continue
		conjunto.add_animation(nombre)
		conjunto.set_animation_speed(nombre, float(animacion.get("fps", 8)))
		conjunto.set_animation_loop(nombre, bool(animacion.get("loop", true)))
		for indice: int in range(cuantos):
			var region: AtlasTexture = AtlasTexture.new()
			region.atlas = hoja
			region.region = Rect2(indice * ancho, fila * alto, ancho, alto)
			conjunto.add_frame(nombre, region)
	if conjunto.get_animation_names().is_empty():
		return null
	return conjunto


## Primer fotograma de una animación como textura suelta (iconos de moneda, partículas...).
static func fotograma(id: StringName, indice: int = 0, animacion: StringName = &"") -> Texture2D:
	var conjunto: SpriteFrames = frames(id)
	if conjunto == null:
		return null
	var nombre: StringName = animacion if animacion != &"" and conjunto.has_animation(animacion) else conjunto.get_animation_names()[0]
	var total: int = conjunto.get_frame_count(nombre)
	return conjunto.get_frame_texture(nombre, clampi(indice, 0, total - 1)) if total > 0 else null


## Pivote (pies) en píxeles del fotograma; por defecto, el centro inferior.
static func pivote(id: StringName) -> Vector2:
	var datos: Dictionary = info(id)
	var lista: Array = datos.get("pivote", [])
	if lista.size() >= 2:
		return Vector2(float(lista[0]), float(lista[1]))
	return Vector2(float(datos.get("ancho", 16)) * 0.5, float(datos.get("alto", 16)))


## Punto de origen de un FX (mano, boca del cañón); por defecto, el centro.
static func origen(id: StringName) -> Vector2:
	var datos: Dictionary = info(id)
	var lista: Array = datos.get("origen", [])
	if lista.size() >= 2:
		return Vector2(float(lista[0]), float(lista[1]))
	return Vector2(float(datos.get("ancho", 16)), float(datos.get("alto", 16))) * 0.5


static func sombra(id: StringName) -> Texture2D:
	return textura(String(info(id).get("sombra", "")))


## Icono de 16 o 32 px. Sin categoría busca en todas (en el orden de DatosArte.CATEGORIAS_ICONOS).
static func icono(id: StringName, tamano: int = 16, categoria: String = "") -> Texture2D:
	_cargar()
	var clave: String = String(id)
	var categorias: Array[String] = DatosArte.CATEGORIAS_ICONOS
	if not categoria.is_empty():
		categorias = [categoria]
	for nombre: String in categorias:
		var grupo: Dictionary = _iconos.get(nombre, {})
		if grupo.has(clave):
			var rutas: Dictionary = grupo[clave]
			var ruta: String = String(rutas.get(str(tamano), rutas.get("16", "")))
			var cargada: Texture2D = textura(ruta)
			if cargada != null:
				return cargada
	return null


static func iconos(categoria: String) -> Dictionary:
	_cargar()
	return _iconos.get(categoria, {})


## Icono de una habilidad de clase (algunos ids no coinciden con el del icono).
static func icono_habilidad(id: StringName, tamano: int = 16) -> Texture2D:
	return icono(StringName(DatosArte.ICONOS_HABILIDAD.get(id, String(id))), tamano, "habilidades")


## Icono de un exploit (los exclusivos de clase están en su propia categoría).
static func icono_exploit(id: StringName, tamano: int = 16) -> Texture2D:
	var normal: Texture2D = icono(id, tamano, "exploits")
	return normal if normal != null else icono(id, tamano, "exploits_clase")


## Retrato 96×96 (normal o hablando). Si no hay variante "habla", la normal.
static func retrato(id: StringName, habla: bool = false) -> Texture2D:
	_cargar()
	# V2-pulido: PROXY tiene retrato propio; si faltara su manifiesto, el de PARCHE.
	if id == &"proxy" and not _retratos.has("proxy"):
		id = &"parche"
	var datos: Dictionary = _retratos.get(String(id), {})
	if datos.is_empty():
		if DatosArte.RETRATOS_SUSTITUTOS.has(id):
			var sustituto: Array = DatosArte.RETRATOS_SUSTITUTOS[id]
			return icono(StringName(sustituto[1]), 32, String(sustituto[0]))
		return textura("res://assets/retratos/%s.png" % id)
	var elegido: Texture2D = textura(String(datos.get("habla" if habla else "normal", "")))
	return elegido if elegido != null else textura(String(datos.get("normal", "")))


## Textura de una pieza de UI ("panel_normal", "barra_vida_marco"...).
static func ui(id: StringName) -> Texture2D:
	return textura(String(info_ui(id).get("ruta", "")))


static func info_ui(id: StringName) -> Dictionary:
	_cargar()
	return _ui.get(String(id), {})


## StyleBox 9-patch de una pieza de UI (escalada ×UI_ESCALA para la interfaz a 1280×720). Null si no carga.
static func estilo(id: StringName, escala: int = DatosArte.UI_ESCALA) -> StyleBoxTexture:
	var clave: String = "%s@%d" % [id, escala]
	if _estilos.has(clave):
		return _estilos[clave]
	var resultado: StyleBoxTexture = null
	var hoja: Texture2D = ui(id)
	if hoja != null:
		resultado = StyleBoxTexture.new()
		# Fase 6: el marco se dibuja a escala entera (píxeles iguales en todos los paneles); antes iba a 1:1 y se veía
		# como un hilo fino con el relleno estirado.
		var pixel: int = mini(DatosArte.UI_PIXEL, escala)
		var escalada: Texture2D = escalar(hoja, pixel)
		if escalada == hoja:
			pixel = 1
		resultado.texture = escalada
		var margenes: Array = info_ui(id).get("nine_patch", [])
		if margenes.size() == 4:
			resultado.texture_margin_left = float(margenes[0]) * pixel
			resultado.texture_margin_top = float(margenes[1]) * pixel
			resultado.texture_margin_right = float(margenes[2]) * pixel
			resultado.texture_margin_bottom = float(margenes[3]) * pixel
			resultado.content_margin_left = float(margenes[0]) * escala
			resultado.content_margin_top = float(margenes[1]) * escala * 0.5
			resultado.content_margin_right = float(margenes[2]) * escala
			resultado.content_margin_bottom = float(margenes[3]) * escala * 0.5
		# Los centros con dibujo (rejilla del mapa, renglones del Archivo) se repiten en vez de estirarse.
		var mosaico: Vector2i = DatosArte.NINE_PATCH_MOSAICO.get(id, Vector2i.ZERO)
		resultado.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT if mosaico.x == 1 else StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		resultado.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT if mosaico.y == 1 else StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	_estilos[clave] = resultado
	return resultado


## Copia de una textura ampliada ×factor sin filtrar (con caché). Sin pantalla o sin imagen devuelve la original.
static func escalar(hoja: Texture2D, factor: int) -> Texture2D:
	if hoja == null or factor <= 1 or not graficos():
		return hoja
	var clave: String = "%s@x%d" % [hoja.resource_path if not hoja.resource_path.is_empty() else str(hoja.get_instance_id()), factor]
	if _texturas.has(clave):
		return _texturas[clave]
	var imagen: Image = hoja.get_image()
	if imagen == null or imagen.is_empty():
		return hoja
	imagen = imagen.duplicate() as Image
	if imagen.is_compressed():
		imagen.decompress()
	imagen.resize(imagen.get_width() * factor, imagen.get_height() * factor, Image.INTERPOLATE_NEAREST)
	var resultado: ImageTexture = ImageTexture.create_from_image(imagen)
	_texturas[clave] = resultado
	return resultado


## Tarjeta de exploit vertical (fase 6): el arte de 64×88 a escala DatosArte.TARJETA_ESCALA, sin estirar nunca a lo
## ancho (el hueco del icono y los adornos de la rareza quedan intactos) y estirando solo la franja lisa del cuerpo.
## Devuelve null si la pieza no carga.
static func estilo_tarjeta(id: StringName) -> StyleBoxTexture:
	var clave: String = "tarjeta:%s" % id
	if _estilos.has(clave):
		return _estilos[clave]
	var hoja: Texture2D = ui(id)
	var resultado: StyleBoxTexture = null
	if hoja != null:
		var pixel: int = DatosArte.TARJETA_ESCALA
		var escalada: Texture2D = escalar(hoja, pixel)
		if escalada == hoja:
			pixel = 1
		resultado = StyleBoxTexture.new()
		resultado.texture = escalada
		var mitad: float = floorf(hoja.get_width() * 0.5)
		resultado.texture_margin_left = mitad * pixel
		resultado.texture_margin_right = (hoja.get_width() - mitad) * pixel
		resultado.texture_margin_top = float(DatosArte.TARJETA_FRANJA.x) * pixel
		resultado.texture_margin_bottom = float(hoja.get_height() - DatosArte.TARJETA_FRANJA.y) * pixel
		var hueco: Array = info_ui(id).get("hueco_icono", [16, 6, 32, 32])
		resultado.content_margin_left = DatosArte.TARJETA_MARGEN * pixel
		resultado.content_margin_right = DatosArte.TARJETA_MARGEN * pixel
		resultado.content_margin_top = float(hueco[1]) * pixel
		resultado.content_margin_bottom = DatosArte.TARJETA_MARGEN * pixel
		resultado.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		resultado.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	_estilos[clave] = resultado
	return resultado


## Atlas de tiles de un ambiente ("zona1".."zona3", "hub", "hub_extra"): {"ruta", "celda", "piezas", "autotile", "peligro"}.
static func atlas(id: StringName) -> Dictionary:
	_cargar()
	return _atlas.get(String(id), {})


static func ambientes() -> PackedStringArray:
	_cargar()
	return PackedStringArray(_atlas.keys())


## Sprite del jugador según clase y arma: la variante del arma si existe, si no la de base.
static func id_jugador(clase: StringName, arma: StringName = &"") -> StringName:
	var propio: StringName = StringName("null_%s_%s" % [clase, arma])
	if arma != &"" and not info(propio).is_empty():
		return propio
	return StringName("null_%s" % clase)


## Sprite de un jefe en su fase (CERBERO pierde cabezas; el resto tiene un solo sprite).
static func id_jefe(id: StringName, fase: int) -> StringName:
	var propio: StringName = StringName("%s_%d" % [id, fase])
	return propio if not info(propio).is_empty() else id


## Textura radial de las luces (generada por código una vez).
static func textura_luz() -> Texture2D:
	if _luz != null:
		return _luz
	var gradiente: GradientTexture2D = GradientTexture2D.new()
	gradiente.width = DatosArte.LUZ_TEXTURA
	gradiente.height = DatosArte.LUZ_TEXTURA
	gradiente.fill = GradientTexture2D.FILL_RADIAL
	gradiente.fill_from = Vector2(0.5, 0.5)
	gradiente.fill_to = Vector2(1.0, 0.5)
	var degradado: Gradient = Gradient.new()
	degradado.set_color(0, Color.WHITE)
	degradado.set_color(1, Color(1, 1, 1, 0))
	degradado.add_point(0.45, Color(1, 1, 1, 0.45))
	gradiente.gradient = degradado
	_luz = gradiente
	return _luz


## Ids obligatorios del juego que no tienen sprite o icono (vacío = todo cubierto). Lo usa la prueba de cobertura.
static func faltantes() -> PackedStringArray:
	var lista: PackedStringArray = []
	for clase: StringName in DatosClases.CLASES:
		if not existe(id_jugador(clase)):
			lista.append("clase " + String(clase))
		for arma: StringName in DatosArmas.POR_CLASE[clase]["armas"]:
			if icono(arma, 16, "armas") == null:
				lista.append("icono arma " + String(arma))
		for poder: StringName in DatosArmas.POR_CLASE[clase]["habilidades"]:
			if icono_habilidad(poder) == null:
				lista.append("icono habilidad " + String(poder))
	for tipo: StringName in DatosEnemigos.GUIONES:
		if tipo != &"sombra" and not existe(tipo):
			lista.append("enemigo " + String(tipo))
	for jefe: StringName in DatosZonas.JEFES:
		for fase: int in range(1, DatosJefes.UMBRALES.size() + 2):
			if not existe(id_jefe(jefe, fase)):
				lista.append("jefe %s fase %d" % [jefe, fase])
	for id: String in DatosExploits.CATALOGO:
		if icono_exploit(StringName(id)) == null:
			lista.append("icono exploit " + id)
	for id: StringName in DatosArtefactos.CATALOGO:
		if icono(id, 16, "artefactos") == null:
			lista.append("icono artefacto " + String(id))
	for id: StringName in DatosDialogos.PERSONAJES:
		if not id in DatosArte.RETRATOS_SIN_ARTE and retrato(id) == null:
			lista.append("retrato " + String(id))
	return lista
