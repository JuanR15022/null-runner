class_name Invocacion
extends Node2D

var gestor: GestorCombate
var dron: bool
var indice: int
var restante: float = DatosInvocaciones.TORRETA_DURACION
var disparo: float = 0.0
var _figura: Figura


func _ready() -> void:
	_figura = Figura.crear(self, &"dron" if dron else &"torreta", 4.0)
	if _figura != null:
		_figura.aparecer()
	Efectos.disparar(&"exploit_dron" if dron else &"exploit_torreta", get_parent(), global_position)
	if not dron and Efectos.activados():
		Luces.crear(self, &"jugador")

func _physics_process(delta: float) -> void:
	if dron:
		var fase: float = gestor.edad * DatosInvocaciones.ORBITA_RITMO + TAU * indice / maxi(1, gestor.exploits.nivel(&"dron"))
		global_position = gestor.jugador.global_position + Vector2.from_angle(fase) * DatosInvocaciones.ORBITA_RADIO
	else:
		restante -= delta
		if restante <= 0.0:
			Particulas.lanzar(get_parent(), &"dash", global_position)
			queue_free()
			return
	disparo -= delta
	if disparo > 0.0:
		return
	var objetivo: Enemigo = gestor.cercano(global_position, DatosInvocaciones.RADIO)
	if objetivo == null:
		return
	disparo = DatosInvocaciones.DRON_INTERVALO if dron else DatosInvocaciones.TORRETA_INTERVALO
	var dano: float = gestor.relativo(DatosInvocaciones.DRON_MULTIPLO if dron else DatosInvocaciones.TORRETA_MULTIPLO)
	var rumbo: Vector2 = global_position.direction_to(objetivo.global_position)
	var bala: Proyectil = Proyectil.new()
	var golpe: Golpe = gestor.golpe_invocacion(dano)
	bala.configurar(global_position, rumbo, DatosClases.BALA_VELOCIDAD, golpe, true)
	get_parent().add_child(bala)
	if _figura != null:
		_figura.pulso(Vector2(1.18, 0.85), 0.1)
	Particulas.lanzar(get_parent(), &"chispas_cian", global_position)
	Sonido.sfx(&"disparo", global_position, 1.38 if dron else 1.18)
	if gestor.exploits.sinergias.tiene(&"enjambre"):
		Efectos.disparar(&"sinergia_enjambre", get_parent(), global_position, rumbo)

func _draw() -> void:
	if _figura != null:
		return
	draw_circle(Vector2.ZERO, 4.0, Paleta.JUGADOR, dron)
	draw_circle(Vector2.ZERO, 6.0, Paleta.JUGADOR, false, 1.0)
