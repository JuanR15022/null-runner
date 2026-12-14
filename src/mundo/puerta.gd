class_name Puerta
extends Node2D

const ICONOS: Dictionary = {"exploit": "ICONO_EXPLOIT", "bits": "ICONO_BITS", "reparacion": "ICONO_REPARACION", "artefacto": "ICONO_ARTEFACTO", "portal": "ICONO_PORTAL"}
var premio: StringName
## Tipo del nodo de destino en el mapa del sector (vacío en el hub y en el portal).
var tipo: StringName = &""
var abierta: bool = false
var _prevision: Label
var _etiqueta: Label
## Sprite de la puerta (cerrada / abriendo / abierta) o del portal; null: se dibuja el marcador.
var figura: Figura
var _luz: PointLight2D
var _pulso_portal: float = 0.0
## V2-1: rótulo (iconos o texto) debajo de la puerta en vez de encima: en las filas de arriba lo taparía la HUD.
var rotulo_abajo: bool = false
var _iconos: Array[Sprite2D] = []
## V2-pulido: lado que pide la regla de las filas (el rótulo vuelve a él cuando la HUD lo deja libre), si el rótulo
## está oculto porque la HUD lo tapa por los dos lados y su opacidad (fundido).
var _abajo_preferido: bool = false
var _oculto_hud: bool = false
var _alfa_rotulo: float = 1.0

## ¿El rótulo de la puerta de esta casilla va debajo? (filas de arriba de la sala).
static func rotulo_debajo(celda: Vector2i) -> bool:
	return celda.y < DatosArte.PUERTA_ROTULO_FILAS_ARRIBA

## Texto de la puerta: tipo de destino y premio.
static func rotulo(destino: StringName, recompensa: StringName) -> String:
	var partes: PackedStringArray = []
	if destino != &"" and DatosMapa.ICONOS.has(destino):
		partes.append(TranslationServer.translate(DatosMapa.ICONOS[destino]))
	if ICONOS.has(recompensa):
		partes.append(TranslationServer.translate(ICONOS[recompensa]))
	return " ".join(partes)

func _ready() -> void:
	_etiqueta = Label.new()
	_etiqueta.text = rotulo(tipo, premio)
	_etiqueta.scale = Vector2.ONE * 0.65
	_abajo_preferido = rotulo_abajo
	RotulosMundo.preparar(_etiqueta)
	_etiqueta.position = _pos_etiqueta_local(rotulo_abajo)
	add_child(_etiqueta)
	var sprite_id: StringName = id_sprite(premio, int(Juego.partida.get("zona", 1)), get_parent() is Sala and (get_parent() as Sala).tipo == &"hub")
	figura = Figura.crear(self, sprite_id, Puerta.pie_figura(sprite_id))
	if figura != null:
		# Fase 4B: en el suelo (encima de los tiles, debajo de los personajes); con -1 quedaba tapada por el TileMap.
		figura.z_index = DatosArte.Z_SUELO
		move_child(figura, 0)
		_poner_iconos()
	_luz = Luces.crear(self, &"puerta_cerrada")
	_pintar_estado()


## Sprite de la puerta según la zona (el portal tiene el suyo).
static func id_sprite(recompensa: StringName, zona: int, hub: bool) -> StringName:
	if recompensa == &"portal":
		return &"portal_hub"
	return &"puerta_hub" if hub else StringName("puerta_zona%d" % clampi(zona, 1, 3))


## V2.1: píxeles bajo el centro de la casilla donde apoya el sprite. La puerta (de frente) apoya en el borde de abajo de su
## casilla; el portal es un óvalo en el suelo y se centra en ella.
static func pie_figura(sprite_id: StringName) -> float:
	return DatosArte.PIE_PORTAL if sprite_id == &"portal_hub" else DatosSala.TILE * 0.5


## Iconos del tipo de nodo de destino y del premio sobre la puerta (sustituyen al texto si están los dos).
func _poner_iconos() -> void:
	var texturas: Array[Texture2D] = []
	if tipo != &"":
		texturas.append(Arte.icono(tipo, 16, "nodos"))
	if premio != &"portal":
		texturas.append(Arte.icono(premio, 16, "recompensas"))
	var completos: bool = not texturas.is_empty() and not texturas.has(null)
	if completos:
		for indice: int in range(texturas.size()):
			var icono: Sprite2D = Sprite2D.new()
			icono.texture = texturas[indice]
			icono.position = Vector2((indice - (texturas.size() - 1) * 0.5) * 17.0, Puerta.alto_iconos(rotulo_abajo))
			icono.z_as_relative = false
			icono.z_index = DatosArte.Z_ROTULOS
			add_child(icono)
			_iconos.append(icono)
	_etiqueta.visible = not completos


func _pintar_estado() -> void:
	if _etiqueta == null:
		return
	modulate = Color.WHITE if figura != null else (Paleta.XP if abierta else Color.DIM_GRAY)
	_etiqueta.modulate = Paleta.XP if abierta else Color.DIM_GRAY
	if is_instance_valid(_luz):
		var datos: Dictionary = DatosArte.LUCES[&"puerta" if abierta else &"puerta_cerrada"]
		_luz.color = datos["color"]
		_luz.energy = float(datos["energia"])
		_luz.set_meta(&"prioridad", int(datos["prioridad"]))

var _limites_sala: Rect2 = Rect2()
var _desplazamiento_prevision_y: float = 0.0


func mostrar_prevision(premios: Array[StringName]) -> void:
	if _prevision != null or premios.is_empty():
		return
	var simbolos: PackedStringArray = []
	for id: StringName in premios:
		simbolos.append(tr(DatosMapa.ICONOS[id]) if DatosMapa.ICONOS.has(id) else tr(ICONOS.get(id, "")))
	_prevision = Label.new()
	_prevision.text = tr("ANTENA_PREVISION") % " ".join(simbolos)
	_prevision.scale = Vector2.ONE * 0.45
	_prevision.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	RotulosMundo.preparar(_prevision)
	add_child(_prevision)
	_posicionar_rotulos()


## Rectángulo (global) que ocupa el rótulo visible: iconos, texto y previsión (las pruebas lo comparan con la HUD).
func caja_rotulo() -> Rect2:
	return caja_lado(rotulo_abajo)


## V2-pulido: posiciones del texto, de los iconos y de la previsión de la antena encima o debajo de la puerta.
static func pos_etiqueta(abajo: bool) -> Vector2:
	return Vector2(-6, DatosArte.PUERTA_ROTULO_ALTO - DatosSala.TILE * 0.5) if abajo else Vector2(-6, -DatosArte.PUERTA_ROTULO_ALTO - 6.0)


func _pos_etiqueta_local(abajo: bool) -> Vector2:
	if _etiqueta == null:
		return Puerta.pos_etiqueta(abajo)
	_etiqueta.reset_size()
	var ancho: float = _etiqueta.get_combined_minimum_size().x * _etiqueta.scale.x
	var x: float = -ancho * 0.5 if ancho > 0.0 else -6.0
	var base: Vector2 = Puerta.pos_etiqueta(abajo)
	var pos: Vector2 = Vector2(x, base.y)
	if _limites_sala.size != Vector2.ZERO:
		var local_lim: Rect2 = Rect2(_limites_sala.position - global_position, _limites_sala.size)
		pos.x = clampf(pos.x, local_lim.position.x, maxf(local_lim.position.x, local_lim.end.x - ancho))
		var alto: float = _etiqueta.get_combined_minimum_size().y * _etiqueta.scale.y
		pos.y = clampf(pos.y, local_lim.position.y, maxf(local_lim.position.y, local_lim.end.y - alto))
	return pos


static func alto_iconos(abajo: bool) -> float:
	return DatosArte.PUERTA_ROTULO_ALTO * (1.0 if abajo else -1.0)


static func pos_prevision(abajo: bool) -> Vector2:
	return Vector2(-42, DatosArte.PUERTA_ROTULO_ALTO + DatosSala.TILE * 0.75 if abajo else -DatosArte.PUERTA_ROTULO_ALTO - 22.0)


func _pos_prevision_local(abajo: bool) -> Vector2:
	if _prevision == null:
		return Puerta.pos_prevision(abajo)
	_prevision.reset_size()
	var tam: Vector2 = _prevision.get_combined_minimum_size() * _prevision.scale
	var pos: Vector2 = Vector2(-tam.x * 0.5, Puerta.pos_prevision(abajo).y + _desplazamiento_prevision_y)
	if _limites_sala.size != Vector2.ZERO:
		var local_lim: Rect2 = Rect2(_limites_sala.position - global_position, _limites_sala.size)
		pos.x = clampf(pos.x, local_lim.position.x, maxf(local_lim.position.x, local_lim.end.x - tam.x))
		pos.y = clampf(pos.y, local_lim.position.y, maxf(local_lim.position.y, local_lim.end.y - tam.y))
	return pos


## Encaja etiqueta y previsión dentro de `limites` (interiores de sala) para que no se corten en las paredes.
func ajustar_limites(limites: Rect2) -> void:
	_limites_sala = limites
	_posicionar_rotulos()


func _posicionar_rotulos() -> void:
	if _etiqueta != null:
		_etiqueta.position = _pos_etiqueta_local(rotulo_abajo)
	for icono: Sprite2D in _iconos:
		icono.position.y = Puerta.alto_iconos(rotulo_abajo)
	if _prevision != null:
		_prevision.position = _pos_prevision_local(rotulo_abajo)


## V2-pulido: rectángulo (global) que ocuparía el rótulo encima (`abajo` = false) o debajo de la puerta.
func caja_lado(abajo: bool) -> Rect2:
	var caja: Rect2 = Rect2()
	for icono: Sprite2D in _iconos:
		var lado: Vector2 = icono.texture.get_size() if icono.texture != null else Vector2.ZERO
		var propia: Rect2 = Rect2(Vector2(icono.position.x, Puerta.alto_iconos(abajo)) - lado * 0.5, lado)
		caja = propia if caja.size == Vector2.ZERO else caja.merge(propia)
	if _etiqueta != null and _etiqueta.visible:
		_etiqueta.reset_size()
		var texto: Rect2 = Rect2(_pos_etiqueta_local(abajo), _etiqueta.get_combined_minimum_size() * _etiqueta.scale)
		caja = texto if caja.size == Vector2.ZERO else caja.merge(texto)
	if _prevision != null and _prevision.visible:
		_prevision.reset_size()
		var prev: Rect2 = Rect2(_pos_prevision_local(abajo), _prevision.get_combined_minimum_size() * _prevision.scale)
		caja = prev if caja.size == Vector2.ZERO else caja.merge(prev)
	return global_transform * caja if caja.size != Vector2.ZERO else caja


## V2-pulido (regla general de márgenes con la HUD): el rótulo va en el lado preferido si su caja en pantalla no toca
## ninguna zona de la HUD; si no, en el otro; si los dos la tocan (la puerta queda casi fuera de la vista, bajo los
## paneles), se oculta. Devuelve 1 = debajo, 0 = encima, -1 = oculto. Pura, para las pruebas.
static func lado_rotulo(arriba: Rect2, abajo: Rect2, preferir_abajo: bool, zonas: Array[Rect2]) -> int:
	var libre_arriba: bool = true
	var libre_abajo: bool = true
	for zona: Rect2 in zonas:
		libre_arriba = libre_arriba and not zona.intersects(arriba)
		libre_abajo = libre_abajo and not zona.intersects(abajo)
	if preferir_abajo:
		return 1 if libre_abajo else (0 if libre_arriba else -1)
	return 0 if libre_arriba else (1 if libre_abajo else -1)


## V2-pulido: coloca el rótulo según la HUD (`lienzo`: transformación del mundo a la pantalla; `zonas`: Hud.zonas).
func ajustar_a_hud(lienzo: Transform2D, zonas: Array[Rect2]) -> void:
	if _etiqueta == null:
		return
	var lado: int = Puerta.lado_rotulo(lienzo * caja_lado(false), lienzo * caja_lado(true), _abajo_preferido, zonas)
	_oculto_hud = lado < 0
	if lado >= 0 and (lado == 1) != rotulo_abajo:
		_colocar_rotulo(lado == 1)


## V2.5 (B4): rectángulo (global) que la HUD no debe tapar: sprite, rótulo (iconos, texto y previsión) y la casilla de
## delante, desde la que se usa la puerta.
func caja_visible() -> Rect2:
	var caja: Rect2 = Rect2(global_position - Vector2(1.5, 0.5) * DatosSala.TILE, Vector2(2.0, 1.0) * DatosSala.TILE)
	if is_instance_valid(figura):
		var sprite: Rect2 = figura.caja()
		if sprite.size != Vector2.ZERO:
			caja = caja.merge(sprite)
	var letrero: Rect2 = caja_rotulo()
	return caja.merge(letrero) if letrero.size != Vector2.ZERO else caja


func rotulo_oculto() -> bool:
	return _oculto_hud


func _colocar_rotulo(abajo: bool) -> void:
	rotulo_abajo = abajo
	_posicionar_rotulos()


## Opacidad del rótulo (fundido al ocultarse bajo la HUD).
func _fundir_rotulo(delta: float) -> void:
	var objetivo: float = 0.0 if _oculto_hud else 1.0
	if is_equal_approx(_alfa_rotulo, objetivo):
		return
	_alfa_rotulo = move_toward(_alfa_rotulo, objetivo, delta * DatosArte.ROTULO_FUNDIDO)
	_etiqueta.self_modulate.a = _alfa_rotulo
	for icono: Sprite2D in _iconos:
		icono.self_modulate.a = _alfa_rotulo
	if _prevision != null:
		_prevision.self_modulate.a = _alfa_rotulo


func _process(delta: float) -> void:
	if _etiqueta != null and is_inside_tree() and (not Hud.zonas.is_empty() or _oculto_hud or not is_equal_approx(_alfa_rotulo, 1.0)):
		ajustar_a_hud(get_viewport().get_canvas_transform(), Hud.zonas)
		_fundir_rotulo(delta)
	if abierta and premio == &"portal" and Efectos.activados() and is_inside_tree():
		_pulso_portal += delta
		if _pulso_portal >= 1.4:
			_pulso_portal = 0.0
			Particulas.lanzar(get_parent(), &"puerta", global_position)


func abrir() -> void:
	var antes: bool = abierta
	abierta = true
	_pintar_estado()
	if not antes:
		if figura != null:
			figura.secuencia(&"abriendo", &"abierta")
		if is_inside_tree():
			Efectos.disparar(&"puerta_abrir", get_parent(), global_position, Vector2.UP, figura)

func cerrar() -> void:
	abierta = false
	_pintar_estado()
	if figura != null:
		figura.animar(&"cerrada")

func _draw() -> void:
	if figura != null:
		return
	draw_rect(Rect2(-11,-12,22,24), Paleta.FONDO)
	draw_rect(Rect2(-11,-12,22,24), Color.WHITE, false, 2.0)
