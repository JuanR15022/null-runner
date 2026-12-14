extends AccionClase

## V2-4 · Diapasón (Phreaker): proyectil lento que rebota en las paredes (DIAPASON_REBOTES, más los de Rebote) y, al
## parar (choque, último rebote o fin de su vida), deja un anillo de daño (DIAPASON_ANILLO_FACTOR del golpe). Proyectil:
## multihilo = más diapasones; perforar atraviesa enemigos.

func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	var dano: float = float(jugador.datos_combate()["dano"])
	for indice: int in range(cantidad):
		var desvio: float = (indice - (cantidad - 1) * 0.5) * DatosClases.SEPARACION_BALAS * 2.0
		lanzar(jugador, jugador.frente.rotated(desvio), dano)
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 1.6, 0.1)
	Efectos.disparar(&"arma_diapason", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)


static func lanzar(jugador: Jugador, rumbo: Vector2, dano: float) -> Diapason:
	var bala: Diapason = Diapason.new()
	var golpe: Golpe = jugador._crear_golpe(dano)
	bala.configurar(jugador.global_position, rumbo, DatosPersonajes.DIAPASON_VELOCIDAD * jugador.firmware.factor_bala(), golpe, true, DatosPersonajes.DIAPASON_DURACION)
	bala.perforaciones = jugador.gestor.nivel(&"perforar")
	bala.rebotes = DatosPersonajes.DIAPASON_REBOTES + jugador.gestor.nivel(&"rebote")
	bala.jugador = jugador
	bala.anillo = jugador._crear_golpe(dano * DatosPersonajes.DIAPASON_ANILLO_FACTOR)
	bala.sprite_id = &"diapason_bala"
	jugador.get_parent().add_child(bala)
	jugador.disparos_hechos += 1
	return bala


## Bala del diapasón: al retirarse deja el anillo (una vez).
class Diapason extends Proyectil:
	var jugador: Jugador
	var anillo: Golpe
	var anillo_hecho: bool = false

	func retirar() -> void:
		if not anillo_hecho:
			anillo_hecho = true
			soltar_anillo()
		super()

	## Se difiere: `retirar` puede llegar desde una señal de la física (no se pueden crear áreas en ese momento).
	func soltar_anillo() -> void:
		if not is_instance_valid(jugador) or anillo == null or not is_inside_tree():
			return
		var dueno: Jugador = jugador
		var padre: Node = get_parent()
		var pos: Vector2 = global_position
		var impacto: Golpe = anillo
		var crear: Callable = func() -> void: Diapason.anillo_en(dueno, padre, pos, impacto)
		crear.call_deferred()

	static func anillo_en(dueno: Jugador, padre: Node, pos: Vector2, impacto: Golpe) -> void:
		if not is_instance_valid(dueno) or not is_instance_valid(padre) or not padre.is_inside_tree():
			return
		var area: AreaDano = AreaDano.new()
		area.radio = DatosPersonajes.DIAPASON_ANILLO_RADIO * dueno.estadisticas.obtener(&"area")
		area.golpe = impacto
		padre.add_child(area)
		area.global_position = pos
		area.golpear()
		area.queue_free()
		Efectos.disparar(&"diapason_anillo", padre, pos)
