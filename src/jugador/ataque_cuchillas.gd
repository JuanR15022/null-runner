extends AccionClase

## Cuchillas (Rootkit): arrojadizas que vuelven. Golpean una vez a cada enemigo a la ida y otra a la vuelta.
## Multihilo: más cuchillas en abanico. Perforar: más distancia. Rebote: antes de volver saltan a enemigos cercanos.

func ejecutar(jugador: Jugador) -> void:
	var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	for indice: int in range(cantidad):
		var desvio: float = (indice - (cantidad - 1) * 0.5) * DatosArmas.CUCHILLA_ABANICO
		lanzar(jugador, jugador.frente.rotated(desvio))
	Efectos.disparar(&"arma_cuchillas", jugador.get_parent(), jugador.global_position + jugador.frente * 8.0, jugador.frente, jugador.figura)


func lanzar(jugador: Jugador, rumbo: Vector2) -> Cuchilla:
	var cuchilla: Cuchilla = Cuchilla.new()
	cuchilla.jugador = jugador
	cuchilla.rumbo = rumbo
	cuchilla.distancia = jugador.estadisticas.obtener(&"distancia_cuchilla")
	cuchilla.saltos = jugador.gestor.nivel(&"rebote")
	cuchilla.dano = float(jugador.datos_combate()["dano"])
	jugador.get_parent().add_child(cuchilla)
	cuchilla.global_position = jugador.global_position
	return cuchilla


class Cuchilla extends Node2D:
	var jugador: Jugador
	var rumbo: Vector2 = Vector2.RIGHT
	var distancia: float = DatosArmas.CUCHILLA_DISTANCIA
	var saltos: int = 0
	var dano: float = 12.0
	## 0 = ida, 1 = saltos de rebote, 2 = vuelta.
	var tramo: int = 0
	var recorrido: float = 0.0
	var golpes: int = 0
	var _tocados: Array[int] = []
	var _destino: Vector2
	var _figura: Figura

	func _ready() -> void:
		z_index = DatosArte.Z_BALAS
		_figura = Figura.crear(self, &"cuchilla", Arte.pivote(&"cuchilla").y - Arte.origen(&"cuchilla").y)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(jugador) or jugador.salud.vida <= 0.0:
			queue_free()
			return
		var paso: float = DatosArmas.CUCHILLA_VELOCIDAD * delta
		var direccion: Vector2 = rumbo
		if tramo == 1:
			direccion = global_position.direction_to(_destino)
		elif tramo == 2:
			direccion = global_position.direction_to(jugador.global_position)
		var siguiente: Vector2 = global_position + direccion * paso
		if tramo == 0 and not AreaDano.visible_entre(self, global_position, siguiente):
			Interactuable.golpear_grietas(get_tree(), siguiente, DatosArmas.CUCHILLA_RADIO, false)
			_volver()
			return
		global_position = siguiente
		recorrido += paso
		_golpear_cercanos()
		match tramo:
			0:
				if recorrido >= distancia:
					_volver()
			1:
				if global_position.distance_to(_destino) <= paso:
					_volver()
			2:
				if global_position.distance_to(jugador.global_position) <= paso + DatosClases.RADIO:
					Efectos.particulas(&"chispas_cian", jugador.global_position)
					queue_free()
		queue_redraw()

	## Termina la ida: salta a un enemigo cercano si le quedan rebotes y si no, vuelve (otra ronda de golpes).
	func _volver() -> void:
		_tocados.clear()
		if saltos > 0:
			var vecino: Enemigo = jugador.mejoras.cercano(global_position, DatosExploits.REBOTE_RADIO)
			if vecino != null:
				saltos -= 1
				tramo = 1
				_destino = vecino.global_position
				Efectos.disparar(&"proyectil_rebote", get_parent(), global_position, rumbo)
				return
		tramo = 2

	func _golpear_cercanos() -> void:
		for enemigo: Enemigo in jugador.mejoras.enemigos():
			var id: int = enemigo.get_instance_id()
			if id in _tocados or global_position.distance_to(enemigo.global_position) > DatosArmas.CUCHILLA_RADIO + DatosEnemigos.RADIO:
				continue
			_tocados.append(id)
			var golpe: Golpe = jugador._crear_golpe(dano)
			golpe.direccion = rumbo if tramo == 0 else global_position.direction_to(jugador.global_position)
			enemigo.salud.recibir(golpe)
			golpes += 1

	func _draw() -> void:
		var giro: float = recorrido * 0.2
		if _figura != null:
			_figura.rotation = giro
			return
		draw_line(Vector2.from_angle(giro) * -5.0, Vector2.from_angle(giro) * 5.0, Paleta.JUGADOR, 2.0)
		draw_line(Vector2.from_angle(giro + PI / 2) * -3.0, Vector2.from_angle(giro + PI / 2) * 3.0, Paleta.JUGADOR, 1.5)
