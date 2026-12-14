class_name Interactuable
extends Node2D

## Objeto de sala con el que se interactúa (E / X) o que se rompe a golpes (GDD §14.2):
## cofre, terminal, grieta, altar, fragmento, llave, evento (también NPC escondido), boveda, baldosa y nodo (desafío proteger).
## Solo guarda su estado y se dibuja; la lógica vive en Exploracion. Arte (fase 4): sprite del manifiesto según el tipo
## (cofre / con cerradura / trampa, terminal, grieta de la zona, altar, fragmento, llave, NPC escondido o icono del evento,
## bóveda, baldosa de color y nodo a proteger); si no carga, el marcador dibujado.

signal roto(objeto: Interactuable)

const GRUPO: StringName = &"interactuables"
const GRUPO_GRIETAS: StringName = &"grietas"
const LETRAS: Dictionary[StringName, String] = {
	&"cofre": "C", &"terminal": ">", &"altar": "A", &"fragmento": "F", &"llave": "K", &"evento": "?",
	&"boveda": "B", &"baldosa": "", &"nodo": "N", &"grieta": "", &"arma": "W", &"comerciante": "$",
}
## V2-pulido: PROXY tiene sprite propio (tools/arte/gen_pulido.py); el tinte queda para su luz, haz y marcador.
const COMERCIANTE_SPRITE: StringName = &"proxy"
const COMERCIANTE_TINTE: Color = Color("#7dffb0")
const HAZ_ALTO: float = 34.0

var tipo: StringName = &"cofre"
var datos: Dictionary = {}
## V2.5: un arma usada (recogida, o ya recogida al continuar la partida) desaparece del mundo; antes solo dejaba de
## dibujar el haz y su sprite seguía en el suelo (parecía que no se había cogido o que estaba duplicada).
var usado: bool = false:
	set(valor):
		usado = valor
		if tipo == &"arma":
			visible = not valor
## Grieta marcada por la antena, el nodo de meta del mapa o el comando ls.
var revelado: bool = false
## Dentro de una sala oculta: solo se alcanza tras romper la grieta.
var oculto: bool = false
var celda: Vector2i = Vector2i(-1, -1)
var golpes: int = DatosSecretos.GRIETA_GOLPES
## Decisión ya tomada por el bot con la política azar.
var bot_decidido: int = -1
var _reloj: float = 0.0
var figura: Figura
var _icono: Sprite2D
var _usado_visto: bool = false
var _rotulo: Label
## V2.2: relojes del haz (partículas y destello de la legendaria) y si el jugador está cerca (rótulo visible).
var _reloj_particulas: float = 0.0
var _reloj_destello: float = 0.0
var cerca_jugador: bool = false


func _ready() -> void:
	add_to_group(GRUPO)
	if tipo == &"grieta":
		add_to_group(GRUPO_GRIETAS)
	OrdenDibujo.preparar(self, DatosArte.Z_SUELO if tipo in [&"baldosa", &"grieta"] else DatosArte.Z_ENTIDADES)
	_crear_arte()
	if figura != null and tipo not in [&"grieta", &"baldosa"]:
		figura.aparecer()


func animar_uso(efecto_id: StringName, fallo: bool = false) -> void:
	if fallo and figura != null:
		figura.temblar(2.0, 0.14)
	if is_inside_tree():
		Efectos.disparar(efecto_id, get_parent(), global_position, Vector2.UP, null if fallo else figura)


## Sprite del objeto (o icono del evento) y su luz.
func _crear_arte() -> void:
	var id: StringName = id_sprite()
	if id != &"":
		figura = Figura.crear(self, id, DatosSala.TILE * 0.5)
	if tipo == &"arma":
		_crear_arma()
	if tipo == &"cofre" and datos.has("arma_rareza"):
		_crear_cofre_arma()
	if figura == null and tipo == &"evento":
		var textura: Texture2D = Arte.icono(StringName(String(datos.get("evento", ""))), 16, "eventos")
		if textura == null:
			textura = Arte.icono(&"evento", 16, "nodos")
		if textura != null:
			_icono = Sprite2D.new()
			_icono.texture = textura
			add_child(_icono)
	_usado_visto = usado
	_actualizar_arte()
	match tipo:
		&"terminal", &"nodo":
			Luces.crear(self, &"objeto")
		&"altar":
			Luces.crear(self, &"peligro")
		&"cofre" when datos.has("arma_rareza"):
			# V2.2: la luz del cofre de arma va en el color de su rareza (la misma luz, sin otra extra).
			Luces.crear(self, &"recompensa", Vector2.ZERO, rareza_visible())
		&"cofre", &"boveda", &"fragmento", &"llave":
			Luces.crear(self, &"recompensa")
		&"evento", &"comerciante":
			Luces.crear(self, &"npc")
		&"arma":
			Luces.crear(self, &"recompensa", Vector2.ZERO, DatosRarezasArma.color(StringName(datos.get("arma", {}).get("rareza", "comun"))))


## V2-3: arma en el suelo: icono del arma en el color de su rareza, haz de luz y rótulo con el nombre.
## V2.2: icono real del arma teñido suave de su rareza; el rótulo solo al acercarse (la tarjeta va en la HUD).
func _crear_arma() -> void:
	var arma: Dictionary = datos.get("arma", {})
	var textura: Texture2D = Arte.icono(StringName(arma.get("base", "")), 16, "armas")
	if textura != null:
		_icono = Sprite2D.new()
		_icono.texture = textura
		_icono.self_modulate = Color.WHITE.lerp(DatosRarezasArma.color(StringName(arma.get("rareza", "comun"))), 0.35) * DatosArte.hdr(1.25)
		add_child(_icono)
	_crear_rotulo(DatosRarezasArma.nombre(arma))


## V2.2: cofre de arma: tinte, haz y rótulo «Cofre épico» con la rareza que guarda (se ve antes de abrirlo).
func _crear_cofre_arma() -> void:
	if figura != null:
		figura.self_modulate = Color.WHITE.lerp(rareza_visible(), 0.45)
	_crear_rotulo(TranslationServer.translate("COFRE_ARMA_ROTULO") % DatosRarezasArma.texto_rareza(StringName(String(datos["arma_rareza"])), "M"))
	_rotulo.visible = not usado


func _crear_rotulo(texto: String) -> void:
	_rotulo = Label.new()
	_rotulo.text = texto
	_rotulo.scale = Vector2.ONE * 0.4
	_rotulo.add_theme_color_override(&"font_color", rareza_visible())
	RotulosMundo.preparar(_rotulo, Color(rareza_visible(), DatosArte.ROTULO_BORDE_ALFA))
	_rotulo.reset_size()
	_rotulo.position = Vector2(-_rotulo.get_combined_minimum_size().x * _rotulo.scale.x * 0.5, -DatosSala.TILE * 1.8)
	_rotulo.visible = false
	add_child(_rotulo)


## V2.4: recoloca el rótulo evitando decoración, puertas, paredes y otros rótulos.
func recolocar(extras: Array[Rect2] = []) -> void:
	if not is_instance_valid(_rotulo) or not is_inside_tree():
		return
	_rotulo.reset_size()
	var ancho: float = _rotulo.get_combined_minimum_size().x * _rotulo.scale.x
	var sala: Sala = get_parent() as Sala
	if sala == null or sala.datos == null:
		_rotulo.position = Vector2(-ancho * 0.5, -DatosSala.TILE * 1.8)
		return
	var obs: Array[Rect2] = RotulosMundo.obstaculos_sala(sala, [self])
	obs.append_array(extras)
	var limites: Rect2 = RotulosMundo.limites_interiores(sala.datos)
	if limites.size != Vector2.ZERO:
		limites = Rect2(sala.global_position + limites.position, limites.size)
	var preferida: Vector2 = global_position + Vector2(-ancho * 0.5, -DatosSala.TILE * 2.0)
	RotulosMundo.colocar_libre(_rotulo, preferida, obs, limites, true)


## V2.2: rareza que enseña el objeto (arma del suelo o cofre de arma); vacía si no tiene.
func rareza_objeto() -> StringName:
	if tipo == &"arma":
		return StringName(String(datos.get("arma", {}).get("rareza", "comun")))
	if tipo == &"cofre" and datos.has("arma_rareza"):
		return StringName(String(datos["arma_rareza"]))
	return &""


func rareza_visible() -> Color:
	return DatosRarezasArma.color(rareza_objeto() if rareza_objeto() != &"" else DatosRarezasArma.COMUN)


func rotulo_texto() -> String:
	return _rotulo.text if is_instance_valid(_rotulo) else ""


func rotulo_visible() -> bool:
	return is_instance_valid(_rotulo) and _rotulo.visible


func tiene_cerradura() -> bool:
	return tipo == &"boveda" or (tipo == &"cofre" and datos.get("cerradura", false))


## Id del sprite según el tipo y sus datos (vacío si el tipo no tiene sprite).
func id_sprite() -> StringName:
	match tipo:
		&"cofre":
			if datos.get("trampa", false):
				return &"cofre_trampa"
			return &"cofre_cerradura" if datos.get("cerradura", false) else &"cofre"
		&"terminal":
			return &"terminal_hackeo"
		&"grieta":
			var sala: Sala = get_parent() as Sala
			var hub: bool = sala != null and sala.tipo == &"hub"
			return &"pared_grieta_hub" if hub else StringName("pared_grieta_zona%d" % clampi(int(Juego.partida.get("zona", 1)), 1, 3))
		&"altar":
			return &"altar_corrupto"
		&"fragmento":
			return DatosArte.SERIES_FRAGMENTO[absi(celda.x * 7 + celda.y * 13) % DatosArte.SERIES_FRAGMENTO.size()]
		&"llave":
			return &"llave"
		&"evento":
			return DatosArte.NPC_EVENTO.get(String(datos.get("evento", "")), &"")
		&"boveda":
			return &"boveda"
		&"baldosa":
			return &"baldosa_huevo"
		&"nodo":
			return &"nodo_proteger"
		&"comerciante":
			return COMERCIANTE_SPRITE
	return &""


func _actualizar_arte() -> void:
	if figura == null:
		return
	match tipo:
		&"cofre" when datos.get("trampa", false):
			figura.animar(&"dientes" if usado else &"cerrado")
		&"cofre", &"boveda":
			var abierto: StringName = &"abierta" if tipo == &"boveda" else &"abierto"
			if usado and not _usado_visto:
				figura.secuencia(&"abriendo", abierto)
			elif usado and figura.sprite.animation != &"abriendo":
				figura.animar(abierto)
			elif not usado:
				figura.animar(&"cerrada" if tipo == &"boveda" else &"cerrado")
		&"terminal":
			figura.animar(&"usada" if usado else &"activa")
		&"grieta":
			if roto_ya():
				if figura.sprite.animation != &"romper":
					figura.animar(&"romper", true)
			else:
				figura.animar(&"quieto")
				figura.modulate = Paleta.XP if revelado else Color.WHITE
		&"baldosa":
			figura.fijar(&"encendida" if datos.get("pisada", false) else &"apagada", int(datos.get("orden", 0)))
		&"nodo":
			figura.animar(&"danado" if float(datos.get("vida", 1.0)) < DatosSecretos.PROTEGER_VIDA * 0.5 else &"default")
		_:
			figura.modulate = Color(0.5, 0.5, 0.5) if usado and tipo in [&"altar", &"evento"] else Color.WHITE
	_usado_visto = usado


## Haz de luz vertical del arma en el suelo (V2.2: y del cofre de arma), en el color HDR de su rareza: alto, ancho,
## partículas y destello por rareza en datos (DatosRarezasArma.HAZ). El nombre de la rareza va además en el rótulo.
func _dibujar_haz() -> void:
	var rareza: StringName = rareza_objeto()
	var color: Color = DatosRarezasArma.color(rareza)
	var haz: Dictionary = DatosRarezasArma.haz(rareza)
	var ancho: float = float(haz["ancho"])
	var alto_total: float = float(haz["alto"])
	var pulso: float = 0.55 + 0.25 * sin(_reloj * 3.5)
	var destello: float = float(haz["destello"])
	if destello > 0.0 and fmod(_reloj, destello) < 0.25:
		pulso += 0.6 * (1.0 - fmod(_reloj, destello) / 0.25)
	for paso: int in range(6):
		var alto: float = alto_total * (1.0 - paso / 6.0)
		draw_rect(Rect2(-ancho * 0.5, -alto, ancho, alto), Color(color * DatosArte.hdr(1.3), pulso * 0.12))
	draw_rect(Rect2(-0.5, -alto_total, 1.0, alto_total), Color(color * DatosArte.hdr(1.6), pulso * 0.35))
	draw_circle(Vector2.ZERO, ancho + 2.0, Color(color, pulso * 0.35))
	draw_arc(Vector2.ZERO, ancho + 4.0, 0.0, TAU, 20, Color(color, pulso * 0.5), 1.0, true)


## V2.2: partículas del haz (más cuanto más rara; ninguna con las partículas por debajo de HAZ_ESCALA_MINIMA, como en
## el preset bajo) y destello periódico de la legendaria. No-op sin pantalla.
func _avanzar_haz(delta: float) -> void:
	if not is_inside_tree() or not Efectos.activados():
		return
	var haz: Dictionary = DatosRarezasArma.haz(rareza_objeto())
	var ritmo: float = float(haz["particulas"])
	if ritmo > 0.0 and Ajustes.escala_particulas() >= DatosRarezasArma.HAZ_ESCALA_MINIMA:
		_reloj_particulas -= delta
		if _reloj_particulas <= 0.0:
			_reloj_particulas = 1.0 / ritmo
			Efectos.particulas(&"nivel" if DatosRarezasArma.orden(rareza_objeto()) >= 2 else &"chispas_cian", global_position + Vector2(0, -float(haz["alto"]) * 0.4))
	var destello: float = float(haz["destello"])
	if destello > 0.0:
		_reloj_destello -= delta
		if _reloj_destello <= 0.0:
			_reloj_destello = destello
			Efectos.disparar(&"arma_suelo_destello", get_parent(), global_position, Vector2.UP)


## V2.2: el rótulo del arma del suelo sale al acercarse (el del cofre de arma se ve siempre).
func _actualizar_cercania() -> void:
	if not is_inside_tree():
		return
	var jugador: Node2D = get_tree().get_first_node_in_group(DatosCombate.GRUPO_JUGADOR) as Node2D
	cerca_jugador = is_instance_valid(jugador) and jugador.global_position.distance_to(global_position) <= DatosRarezasArma.RADIO_TARJETA
	if is_instance_valid(_rotulo):
		var antes: bool = _rotulo.visible
		_rotulo.visible = not usado and (cerca_jugador or tipo == &"cofre")
		if _rotulo.visible and not antes:
			recolocar()


func roto_ya() -> bool:
	return tipo == &"grieta" and golpes <= 0


## Un golpe del jugador (3 rompen la grieta; una explosión la rompe de una vez).
func golpear(explosion: bool = false) -> void:
	if tipo != &"grieta" or golpes <= 0:
		return
	golpes = 0 if explosion else golpes - 1
	Efectos.disparar(&"grieta_golpe", get_parent(), global_position, Vector2.UP, figura)
	if figura != null:
		figura.temblar(2.0, 0.1)
	if golpes <= 0:
		usado = true
		Efectos.disparar(&"grieta_rompe", get_parent(), global_position, Vector2.UP, figura)
		roto.emit(self)
	queue_redraw()


## Grieta ya rota en el punto de control (al continuar): queda abierta sin efectos ni la señal `roto`.
func romper_sin_aviso() -> void:
	if tipo != &"grieta":
		return
	golpes = 0
	usado = true
	queue_redraw()


## Golpes del jugador a las grietas cercanas (desde AreaDano y Proyectil). Devuelve cuántas tocó.
static func golpear_grietas(arbol: SceneTree, punto: Vector2, radio: float, explosion: bool, rumbo: Vector2 = Vector2.ZERO, arco: float = TAU) -> int:
	var tocadas: int = 0
	var alcance: float = radio + DatosSala.TILE * 0.5
	for nodo: Node in arbol.get_nodes_in_group(GRUPO_GRIETAS):
		var grieta: Interactuable = nodo as Interactuable
		if grieta.roto_ya():
			continue
		var diferencia: Vector2 = grieta.global_position - punto
		if diferencia.length() > alcance:
			continue
		if arco < TAU and diferencia != Vector2.ZERO and absf(rumbo.angle_to(diferencia)) > arco * 0.5:
			continue
		grieta.golpear(explosion)
		tocadas += 1
	return tocadas


func _process(delta: float) -> void:
	_reloj += delta
	if figura != null or _icono != null:
		_actualizar_arte()
		if _icono != null:
			_icono.modulate = Color(0.5, 0.5, 0.5) if usado else Color.WHITE
			_icono.position.y = sin(_reloj * 3.0) * 1.5
		if tipo in [&"arma", &"cofre"] and rareza_objeto() != &"":
			_actualizar_cercania()
			if not usado:
				_avanzar_haz(delta)
		if tipo in [&"nodo", &"arma"] or (tipo == &"cofre" and datos.has("arma_rareza")):
			queue_redraw()
		return
	if tipo in [&"grieta", &"terminal", &"evento", &"fragmento", &"nodo"]:
		queue_redraw()


func _draw() -> void:
	if not usado and (tipo == &"arma" or (tipo == &"cofre" and datos.has("arma_rareza"))):
		_dibujar_haz()
	if figura != null or _icono != null:
		# La barra de vida del nodo a proteger se mantiene sobre el sprite.
		if tipo == &"nodo":
			var resto: float = float(datos.get("vida", 1.0)) / DatosSecretos.PROTEGER_VIDA
			draw_rect(Rect2(-8, -18, 16 * clampf(resto, 0.0, 1.0), 2), Paleta.JUGADOR)
		return
	var color: Color = Paleta.XP
	match tipo:
		&"grieta":
			var lado: float = DatosSala.TILE * 0.5
			# Grieta sutil con un parpadeo ocasional; marcada, brilla en lima.
			var brillo: float = 0.35 + (0.4 if fmod(_reloj, 3.1) < 0.12 else 0.0)
			var trazo: Color = Paleta.XP if revelado else Color(Paleta.TINTA, brillo)
			draw_polyline(PackedVector2Array([Vector2(-lado + 2, -lado + 3), Vector2(-1, -1), Vector2(2, 2), Vector2(lado - 3, lado - 2)]), trazo, 1.0)
			draw_line(Vector2(-1, -1), Vector2(-3, 4), trazo, 1.0)
			if revelado:
				draw_rect(Rect2(-lado, -lado, lado * 2, lado * 2), Color(Paleta.XP, 0.6), false, 1.0)
			return
		&"baldosa":
			var activa: bool = datos.get("pisada", false)
			draw_rect(Rect2(-7, -7, 14, 14), Color(Paleta.XP, 0.5) if activa else Color(Paleta.JUGADOR, 0.25))
			draw_rect(Rect2(-7, -7, 14, 14), Paleta.JUGADOR, false, 1.0)
			draw_string(ThemeDB.fallback_font, Vector2(-3, 4), str(int(datos.get("orden", 0)) + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Paleta.TINTA)
			return
		&"cofre":
			color = Color.GOLD if datos.get("cerradura", false) else Paleta.XP
		&"terminal":
			color = Color("#5dff8a")
		&"altar":
			color = Paleta.ENEMIGO
		&"fragmento":
			color = Paleta.JUGADOR
		&"evento":
			color = DatosMapa.COLORES[&"evento"]
		&"boveda":
			color = Color("#ffe08a")
		&"nodo":
			color = Paleta.JUGADOR
		&"llave":
			color = Color.GOLD
		&"arma":
			color = DatosRarezasArma.color(StringName(datos.get("arma", {}).get("rareza", "comun")))
		&"comerciante":
			color = COMERCIANTE_TINTE
	if usado:
		color = color.darkened(0.6)
	var pulso: float = 1.0 + 0.12 * sin(_reloj * 4.0)
	draw_rect(Rect2(Vector2(-6, -6) * pulso, Vector2(12, 12) * pulso), Paleta.FONDO)
	draw_rect(Rect2(Vector2(-6, -6) * pulso, Vector2(12, 12) * pulso), color, false, 1.5)
	var letra: String = LETRAS.get(tipo, "")
	if not letra.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(-3, 4), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, color)
	if tipo == &"nodo":
		var vida: float = float(datos.get("vida", 1.0)) / DatosSecretos.PROTEGER_VIDA
		draw_rect(Rect2(-8, -11, 16 * clampf(vida, 0.0, 1.0), 2), Paleta.JUGADOR)
