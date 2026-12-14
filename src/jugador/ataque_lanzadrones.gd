extends AccionClase

## V2.2 · Lanzadrones (arma de botín, tipo invocadora): cada ataque suelta un pulso pequeño delante y despliega un dron
## que sigue a NULL y dispara solo al enemigo más cercano durante DRON_DURACION (máx. DRON_MAXIMO a la vez: el más viejo
## se apaga). Sus balas son golpes de ataque (exploits, estados, críticos) con perforar y rebote.

var drones: Array[Dron] = []


func ejecutar(jugador: Jugador) -> void:
	var pulso: AreaDano = AreaDano.new()
	pulso.radio = DatosArmasBotin.DRON_PULSO_RADIO * jugador.estadisticas.obtener(&"area")
	pulso.golpe = jugador._crear_golpe(float(jugador.datos_combate()["dano"]) * DatosArmasBotin.DRON_PULSO_FACTOR)
	jugador.add_child(pulso)
	pulso.position = jugador.frente * DatosArmasBotin.DRON_DISTANCIA
	pulso.golpear()
	pulso.queue_free()
	var vivos: Array[Dron] = []
	for dron: Dron in drones:
		if is_instance_valid(dron) and not dron.is_queued_for_deletion():
			vivos.append(dron)
	drones = vivos
	while drones.size() >= DatosArmasBotin.DRON_MAXIMO:
		drones.pop_front().apagar()
	var nuevo: Dron = Dron.new()
	nuevo.jugador = jugador
	nuevo.dano = float(jugador.datos_combate()["dano"])
	nuevo.angulo = jugador.frente.angle()
	jugador.get_parent().add_child(nuevo)
	nuevo.global_position = jugador.global_position + jugador.frente * DatosArmasBotin.DRON_DISTANCIA
	drones.append(nuevo)
	Efectos.disparar(&"dron_despliega", jugador.get_parent(), nuevo.global_position, jugador.frente)


class Dron extends Node2D:
	var jugador: Jugador
	var restante: float = DatosArmasBotin.DRON_DURACION
	var espera: float = 0.0
	var disparos: int = 0
	var angulo: float = 0.0
	## Daño por bala (el del arma al desplegarlo: si NULL cambia de arma, el dron sigue con el suyo).
	var dano: float = 0.0
	var _figura: Figura

	func _ready() -> void:
		_figura = Figura.crear(self, &"proceso", 4.0)
		if _figura != null:
			_figura.modulate = Color("#7dffb0")
			_figura.aparecer()

	func apagar() -> void:
		if is_inside_tree():
			Efectos.particulas(&"dash", global_position)
		queue_free()

	func _physics_process(delta: float) -> void:
		restante -= delta
		if restante <= 0.0 or not is_instance_valid(jugador) or jugador.salud.vida <= 0.0:
			apagar()
			return
		# Orbita cerca de NULL (sigue al jugador sin estorbar).
		angulo += delta * 2.0
		var destino: Vector2 = jugador.global_position + Vector2.RIGHT.rotated(angulo) * DatosArmasBotin.DRON_DISTANCIA
		global_position = global_position.lerp(destino, clampf(delta * 6.0, 0.0, 1.0))
		espera -= delta
		if espera > 0.0:
			return
		var objetivo: Enemigo = jugador.mejoras.cercano(global_position, DatosArmasBotin.DRON_RADIO)
		if objetivo == null:
			return
		espera = DatosArmasBotin.DRON_INTERVALO / maxf(0.01, jugador.estadisticas.obtener(&"cadencia"))
		var rumbo: Vector2 = global_position.direction_to(objetivo.global_position)
		var bala: Proyectil = Proyectil.new()
		bala.configurar(global_position, rumbo, DatosArmasBotin.DRON_BALA, jugador._crear_golpe(dano), true)
		bala.perforaciones = jugador.gestor.nivel(&"perforar")
		bala.rebotes = jugador.gestor.nivel(&"rebote")
		get_parent().add_child(bala)
		disparos += 1
		if _figura != null:
			_figura.mirar(rumbo)
		Efectos.disparar(&"dron_dispara", get_parent(), global_position, rumbo)

	func _draw() -> void:
		if _figura != null:
			return
		draw_rect(Rect2(-3, -3, 6, 6), Paleta.FONDO)
		draw_rect(Rect2(-3, -3, 6, 6), Color("#7dffb0"), false, 1.0)
