extends AccionClase

## V2.2 · Bombardeo (Artillera): marca una zona delante (aviso visible BOMBARDEO_AVISO s) y le caen BOMBARDEO_OBUSES
## obuses en puntos al azar dentro (Juego.rng), uno cada BOMBARDEO_INTERVALO s. Fuego de cobertura suma obuses.

func ejecutar(jugador: Jugador) -> void:
	var zona: ZonaBombardeo = ZonaBombardeo.new()
	zona.golpe = jugador._crear_golpe(DatosArmas.dano_habilidad(&"bombardeo"))
	zona.radio = DatosPersonajes.BOMBARDEO_RADIO * jugador.estadisticas.obtener(&"area")
	zona.radio_obus = DatosPersonajes.BOMBARDEO_RADIO_OBUS * jugador.estadisticas.obtener(&"area")
	zona.obuses = DatosPersonajes.BOMBARDEO_OBUSES + roundi(jugador.gestor.valor(&"fuego_cobertura"))
	var centro: Vector2 = Obus.apuntar(jugador, jugador.frente, DatosPersonajes.BOMBARDEO_DISTANCIA, PI / 4.0)
	jugador.get_parent().add_child(zona)
	zona.global_position = centro
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(0.9, 1.15), 0.14)
	Efectos.disparar(&"hab_bombardeo", jugador.get_parent(), centro, Vector2.UP, jugador.figura)


class ZonaBombardeo extends Node2D:
	var golpe: Golpe
	var radio: float = DatosPersonajes.BOMBARDEO_RADIO
	var radio_obus: float = DatosPersonajes.BOMBARDEO_RADIO_OBUS
	var obuses: int = DatosPersonajes.BOMBARDEO_OBUSES
	var caidos: int = 0
	var _reloj: float = 0.0

	func _ready() -> void:
		z_index = DatosArte.Z_SUELO

	func _physics_process(delta: float) -> void:
		avanzar(delta)

	## Un paso: aviso y, después, un obús cada intervalo (las pruebas lo llaman directo).
	func avanzar(delta: float) -> void:
		_reloj += delta
		queue_redraw()
		var debidos: int = floori((_reloj - DatosPersonajes.BOMBARDEO_AVISO) / DatosPersonajes.BOMBARDEO_INTERVALO) + 1
		while caidos < mini(debidos, obuses):
			_caer()
		if caidos >= obuses:
			queue_free()

	func _caer() -> void:
		caidos += 1
		var angulo: float = Juego.rng.randf() * TAU
		var distancia: float = sqrt(Juego.rng.randf()) * (radio - radio_obus * 0.5)
		var obus: Obus = Obus.new()
		obus.golpe = golpe
		obus.radio = radio_obus
		obus.receta = &"bombardeo_obus"
		get_parent().add_child(obus)
		obus.global_position = global_position + Vector2.from_angle(angulo) * maxf(0.0, distancia)
		obus.origen = obus.global_position
		obus.destino = obus.global_position
		obus.estallar()

	func _draw() -> void:
		var color: Color = DatosPersonajes.COLOR[&"artillera"]
		var carga: float = clampf(_reloj / DatosPersonajes.BOMBARDEO_AVISO, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radio, Color(color, 0.08 + 0.1 * carga))
		draw_arc(Vector2.ZERO, radio, 0.0, TAU, 32, Color(color, 0.8), 1.5)
		draw_arc(Vector2.ZERO, radio * carga, 0.0, TAU, 32, Color(color, 0.5), 1.0)
		draw_line(Vector2(-6, 0), Vector2(6, 0), color, 1.0)
		draw_line(Vector2(0, -6), Vector2(0, 6), color, 1.0)
