class_name Recogible
extends Area2D

signal artefacto()

var tipo: StringName = &"xp"
var objetivo: Jugador
var cantidad: int
var atraido: bool = false
## Sprite de la moneda o icono del artefacto (null: se dibuja el marcador).
var figura: Figura
var _icono: Sprite2D
var _tiempo: float = 0.0


func _ready() -> void:
	collision_layer = DatosCombate.RECOGIBLES
	collision_mask = 0
	monitoring = false
	add_to_group(&"xp_sala")
	var visual: Node2D
	if DatosArte.RECOGIBLES.has(tipo):
		figura = Figura.crear(self, DatosArte.RECOGIBLES[tipo], 3.0)
		if figura != null:
			# Las recompensas brillan (HDR → glow) para llamar la atención sobre el suelo.
			figura.modulate = DatosArte.hdr(DatosArte.RECOGIBLE_HDR)
			visual = figura.sprite
	elif tipo == &"artefacto":
		var textura: Texture2D = Arte.icono(&"artefacto", 16, "recompensas")
		if textura != null:
			_icono = Sprite2D.new()
			_icono.texture = textura
			add_child(_icono)
			visual = _icono
		Luces.crear(self, &"recompensa")
	if visual != null and Efectos.activados() and is_inside_tree():
		visual.position.y = -6.0
		var tween: Tween = create_tween()
		tween.tween_property(visual, ^"position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_tiempo += delta
	var distancia: float = global_position.distance_to(objetivo.global_position)
	if not atraido and distancia > objetivo.estadisticas.obtener(&"alcance_recoger"):
		var visual: Node2D = figura.sprite if figura != null else _icono
		if visual != null:
			visual.position.y = sin(_tiempo * 4.0) * 1.5
		return
	atraido = true
	global_position = global_position.move_toward(objetivo.global_position, DatosPrototipo.RECOGIDA_VELOCIDAD * delta)
	if distancia <= DatosPrototipo.RECOGIDA_RADIO:
		if tipo == &"artefacto":
			artefacto.emit()
		elif tipo == &"xp":
			Juego.ganar_xp(Juego.con_bono(tipo, cantidad, objetivo.estadisticas.obtener(tipo)))
		else:
			Juego.moneda(tipo, Juego.con_bono(tipo, cantidad, objetivo.estadisticas.obtener(tipo)))
		Efectos.disparar(StringName("recoger_" + String(tipo)), get_parent(), global_position)
		remove_from_group(&"xp_sala")
		queue_free()


func _draw() -> void:
	if figura != null or _icono != null:
		return
	var vertices: PackedVector2Array = PackedVector2Array([Vector2.UP * 4.0, Vector2.RIGHT * 3.0, Vector2.DOWN * 4.0, Vector2.LEFT * 3.0])
	var colores: Dictionary = {&"artefacto": Color.GOLD, &"xp": Paleta.XP, &"datos": Color.GOLD, &"bits": Paleta.JUGADOR}
	draw_colored_polygon(vertices, colores[tipo])
