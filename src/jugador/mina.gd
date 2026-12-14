class_name Mina
extends Node2D

const GRUPO: StringName = &"minas"

var area: float = 1.0
var golpe: Golpe
## Cadena de minas: al explotar hace saltar a las de la cadena que tenga cerca.
var cadena: bool = false
var _edad: float = 0.0
var _explotada: bool = false
var _figura: Figura


func _ready() -> void:
	add_to_group(GRUPO)
	_figura = Figura.crear(self, &"mina_cadena" if cadena else &"mina", 4.0)
	if _figura != null:
		_figura.aparecer()
	Luces.crear(self, &"objeto", Vector2.ZERO, Paleta.JUGADOR)


## Mina del jugador con su golpe; con Trampa para osos aturde.
static func crear(jugador: Jugador, pos: Vector2, encadenada: bool = false) -> Mina:
	var mina: Mina = Mina.new()
	mina.area = jugador.estadisticas.obtener(&"area")
	mina.golpe = jugador._crear_golpe(DatosArmas.dano_habilidad(&"cadena_minas" if encadenada else &"camuflaje"))
	mina.cadena = encadenada
	var aturdir: float = jugador.gestor.valor(&"trampa_osos")
	if aturdir > 0.0:
		mina.golpe.agregar_estado(&"aturdido", aturdir)
	jugador.get_parent().add_child(mina)
	mina.global_position = pos
	return mina


## Minas que deja una habilidad: las de base más la de Trampa para osos.
static func cantidad(jugador: Jugador, base: int) -> int:
	return base + (DatosExploits.TRAMPA_MINAS if jugador.gestor.nivel(&"trampa_osos") > 0 else 0)


func _physics_process(delta: float) -> void:
	_edad += delta
	if _edad >= DatosClases.MINA_DURACION:
		queue_free()
		return
	queue_redraw()
	if _edad < DatosClases.MINA_ARMADO:
		return
	for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Node2D = nodo as Node2D
		if global_position.distance_to(enemigo.global_position) <= DatosClases.MINA_DISPARADOR:
			explotar()
			return


func explotar() -> void:
	if _explotada:
		return
	_explotada = true
	var impacto: AreaDano = AreaDano.new()
	impacto.golpe = golpe
	impacto.radio = DatosClases.MINA_RADIO * area
	add_child(impacto)
	impacto.golpear()
	Fx.lanzar(get_parent(), &"explosion", global_position, Vector2.RIGHT, impacto.radio / DatosArte.EXPLOSION_RADIO)
	Efectos.disparar(&"hab_mina_explota", get_parent(), global_position)
	if cadena:
		for nodo: Node in get_tree().get_nodes_in_group(GRUPO):
			var otra: Mina = nodo as Mina
			if otra != self and otra.cadena and not otra._explotada and global_position.distance_to(otra.global_position) <= DatosArmas.CADENA_ALCANCE:
				otra.explotar.call_deferred()
	queue_free()


func _draw() -> void:
	var color: Color = Paleta.JUGADOR if _edad >= DatosClases.MINA_ARMADO else Paleta.BORDE
	if _figura != null:
		_figura.modulate = Color.WHITE if _edad >= DatosClases.MINA_ARMADO else Color(0.6, 0.6, 0.6)
		if cadena:
			_dibujar_enlaces()
		return
	draw_circle(Vector2.ZERO, 5.0, Paleta.FONDO)
	draw_circle(Vector2.ZERO, 5.0, color, false, 1.0)
	draw_circle(Vector2.ZERO, 2.0, color)
	if cadena:
		draw_circle(Vector2.ZERO, 7.0, Color(color, 0.4), false, 1.0)


## Enlaces de la cadena de minas hacia las vecinas (cada par se dibuja una vez).
func _dibujar_enlaces() -> void:
	var enlace: Texture2D = Arte.fotograma(&"cadena_enlace", int(_edad * 8.0))
	if enlace == null or not is_inside_tree():
		return
	for nodo: Node in get_tree().get_nodes_in_group(GRUPO):
		var otra: Mina = nodo as Mina
		if otra == self or not otra.cadena or otra.get_instance_id() < get_instance_id():
			continue
		var hasta: Vector2 = to_local(otra.global_position)
		if hasta.length() > DatosArmas.CADENA_ALCANCE:
			continue
		draw_set_transform(Vector2.ZERO, hasta.angle())
		draw_texture_rect(enlace, Rect2(0, -enlace.get_height() * 0.5, hasta.length(), enlace.get_height()), false)
		draw_set_transform(Vector2.ZERO)
