class_name ProcesoKamikaze
extends Node2D

## V2-4 (habilidad `cron` de la Daemonista): proceso que busca al marcado o al enemigo más cercano y explota al llegar
## (o al acabarse su vida). Cuenta como invocación: su golpe sale de `GestorCombate.golpe_invocacion`.

var jugador: Jugador
var dano: float = 0.0
var rumbo: Vector2 = Vector2.RIGHT
var vida: float = DatosPersonajes.CRON_VIDA
var explotado: bool = false
var _figura: Figura


static func crear(dueno: Jugador, pos: Vector2, direccion: Vector2, golpe_dano: float) -> ProcesoKamikaze:
	var nodo: ProcesoKamikaze = ProcesoKamikaze.new()
	nodo.jugador = dueno
	nodo.rumbo = direccion.normalized() if direccion != Vector2.ZERO else Vector2.RIGHT
	nodo.dano = golpe_dano
	nodo.add_to_group(DatosPersonajes.GRUPO_KAMIKAZES)
	dueno.get_parent().add_child(nodo)
	nodo.global_position = pos
	return nodo


func _ready() -> void:
	z_index = DatosArte.Z_ENTIDADES
	_figura = Figura.crear(self, &"proceso_kamikaze", 3.0)
	if _figura != null:
		_figura.aparecer()


func _physics_process(delta: float) -> void:
	avanzar(delta)


func avanzar(delta: float) -> void:
	if explotado or not is_instance_valid(jugador):
		return
	vida -= delta
	var objetivo: Enemigo = null
	if jugador.procesos != null:
		objetivo = jugador.procesos.marcado_cercano(global_position, DatosPersonajes.CRON_BUSQUEDA)
	if objetivo == null:
		objetivo = jugador.mejoras.cercano(global_position, DatosPersonajes.CRON_BUSQUEDA)
	if objetivo != null:
		rumbo = global_position.direction_to(objetivo.global_position)
		if global_position.distance_to(objetivo.global_position) <= DatosPersonajes.CRON_DETONAR:
			explotar()
			return
	global_position += rumbo * DatosPersonajes.CRON_VELOCIDAD * delta
	if _figura != null:
		_figura.mirar(rumbo)
	if vida <= 0.0:
		explotar()
	queue_redraw()


func explotar() -> void:
	if explotado:
		return
	explotado = true
	if is_instance_valid(jugador):
		var area: AreaDano = AreaDano.new()
		area.radio = DatosPersonajes.CRON_RADIO * jugador.estadisticas.obtener(&"area")
		area.golpe = jugador.mejoras.golpe_invocacion(dano)
		add_child(area)
		area.golpear()
		area.queue_free()
		Efectos.disparar(&"cron_explota", get_parent(), global_position)
	queue_free()


func _draw() -> void:
	if _figura != null:
		return
	draw_circle(Vector2.ZERO, 3.5, DatosPersonajes.COLOR_MARCA)
	draw_line(Vector2.ZERO, -rumbo * 6.0, Color(DatosPersonajes.COLOR_MARCA, 0.5), 2.0)
