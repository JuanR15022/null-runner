extends AccionClase

## V2.2 · Baliza (Geómetra): dispara un nodo que golpea como una bala (modo "proyectil": multihilo, perforar y rebote como
## la pistola) y además PLANTA una baliza en la línea de tiro (a BALIZA_DISTANCIA o sobre el primer enemigo). Cada baliza
## se enlaza con la anterior con un rayo que daña a quien lo cruce; como mucho BALIZA_MAXIMO (+ Malla densa) a la vez.

const GRUPO: StringName = &"balizas_geometra"


func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	for indice: int in range(cantidad):
		var desvio: float = (indice - (cantidad - 1) * 0.5) * DatosClases.SEPARACION_BALAS
		var bala: Proyectil = jugador._disparar(jugador.frente.rotated(desvio), float(jugador.datos_combate()["dano"]))
		bala.cambiar_sprite(&"baliza_nodo")
	# V2.5: el ataque repetido (eco, fork fantasma) dispara el nodo pero no planta: con el tope de balizas compartido,
	# la baliza del fantasma retiraba la buena y la legendaria hacía menos daño de frente que la común.
	if not jugador.ataque_repetido:
		plantar(jugador, Obus.apuntar(jugador, jugador.frente, DatosPersonajes.BALIZA_DISTANCIA))
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 1.2, 0.08)
	Efectos.disparar(&"arma_baliza", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)


## Planta una baliza en `pos` enlazada con la más reciente; retira la más vieja si se pasa del máximo.
static func plantar(jugador: Jugador, pos: Vector2) -> Baliza:
	var existentes: Array = jugador.get_tree().get_nodes_in_group(GRUPO).filter(func(nodo: Node) -> bool:
		return not nodo.is_queued_for_deletion() and (nodo as Baliza).jugador == jugador)
	existentes.sort_custom(func(a: Node, b: Node) -> bool: return (a as Baliza).orden < (b as Baliza).orden)
	var maximo: int = maximo_balizas(jugador)
	while existentes.size() >= maximo:
		var vieja: Baliza = existentes.pop_front() as Baliza
		vieja.retirar()
	var baliza: Baliza = Baliza.new()
	baliza.jugador = jugador
	baliza.anterior = existentes.back() as Baliza if not existentes.is_empty() else null
	baliza.orden = Baliza.contador
	Baliza.contador += 1
	baliza.add_to_group(GRUPO)
	jugador.get_parent().add_child(baliza)
	baliza.global_position = pos
	return baliza


static func maximo_balizas(jugador: Jugador) -> int:
	return DatosPersonajes.BALIZA_MAXIMO + roundi(jugador.gestor.valor(&"malla_densa"))


class Baliza extends Node2D:
	static var contador: int = 0
	var jugador: Jugador
	var anterior: Baliza
	var orden: int = 0
	var vida: float = DatosPersonajes.BALIZA_VIDA
	var golpes_dados: int = 0
	var _tic: float = DatosPersonajes.BALIZA_TICK
	var _sprite: AnimatedSprite2D

	func _ready() -> void:
		z_index = DatosArte.Z_SUELO
		if Arte.graficos():
			var conjunto: SpriteFrames = Arte.frames(&"baliza_nodo")
			if conjunto != null:
				_sprite = AnimatedSprite2D.new()
				_sprite.sprite_frames = conjunto
				_sprite.play()
				add_child(_sprite)

	func _physics_process(delta: float) -> void:
		avanzar(delta)

	func avanzar(delta: float) -> void:
		vida -= delta
		if vida <= 0.0 or not is_instance_valid(jugador):
			retirar()
			return
		_tic -= delta
		if _tic <= 0.0:
			_tic = DatosPersonajes.BALIZA_TICK
			enlazar()
		queue_redraw()

	## Hay enlace si la anterior sigue viva y está a menos de BALIZA_ENLACE_LARGO.
	func enlazada() -> bool:
		return anterior != null and is_instance_valid(anterior) and not anterior.is_queued_for_deletion() \
			and anterior.global_position.distance_to(global_position) <= DatosPersonajes.BALIZA_ENLACE_LARGO

	## Daña a los enemigos que cruzan el rayo hasta la anterior. Devuelve cuántos.
	func enlazar() -> int:
		if not enlazada():
			return 0
		var alcanzados: int = 0
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
			var enemigo: Node2D = nodo as Node2D
			var cercano: Vector2 = Geometry2D.get_closest_point_to_segment(enemigo.global_position, global_position, anterior.global_position)
			if cercano.distance_to(enemigo.global_position) > DatosPersonajes.BALIZA_ENLACE_ANCHO:
				continue
			var golpe: Golpe = Golpe.new(DatosArmas.dano_relativo(DatosPersonajes.BALIZA_ENLACE_MULTIPLO, &"geometra") * jugador.estadisticas.obtener(&"dano"), jugador)
			golpe.etiquetas.append(&"enlace")
			var salud: Salud = enemigo.get("salud") as Salud
			if salud != null and salud.recibir(golpe) > 0.0:
				alcanzados += 1
		golpes_dados += alcanzados
		return alcanzados

	func retirar() -> void:
		remove_from_group(&"balizas_geometra")
		queue_free()

	func _draw() -> void:
		var color: Color = DatosPersonajes.COLOR[&"geometra"]
		if enlazada():
			var hasta: Vector2 = anterior.global_position - global_position
			var pulso: float = 0.6 + 0.4 * sin(vida * 12.0)
			draw_line(Vector2.ZERO, hasta, Color(color, 0.5 * pulso), 3.0)
			draw_line(Vector2.ZERO, hasta, Color(1, 1, 1, 0.7 * pulso), 1.0)
		if _sprite == null:
			draw_rect(Rect2(-3, -3, 6, 6), color)

