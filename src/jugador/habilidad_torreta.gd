extends AccionClase

## Torreta desplegable (Script-Kiddie): 8 s disparando al enemigo más cercano. Hereda tus exploits de ataque:
## sus balas son golpes de ataque (estados, críticos, arco) con perforar, rebote y multihilo.

func ejecutar(jugador: Jugador) -> void:
	var torreta: TorretaDesplegable = TorretaDesplegable.new()
	torreta.jugador = jugador
	jugador.get_parent().add_child(torreta)
	torreta.global_position = Sala.libre_para(jugador, jugador.global_position)
	Efectos.disparar(&"hab_torreta", jugador.get_parent(), torreta.global_position, Vector2.UP, jugador.figura)


class TorretaDesplegable extends Node2D:
	var jugador: Jugador
	var restante: float = DatosArmas.TORRETA_DURACION
	var espera: float = 0.0
	var disparos: int = 0
	var _figura: Figura

	func _ready() -> void:
		_figura = Figura.crear(self, &"torreta_desplegable", 6.0)
		if _figura != null:
			_figura.secuencia(&"desplegar", &"activa")
		Luces.crear(self, &"objeto", Vector2.ZERO, Paleta.JUGADOR)

	func _physics_process(delta: float) -> void:
		restante -= delta
		if restante <= 0.0 or not is_instance_valid(jugador):
			Efectos.particulas(&"dash", global_position)
			Sonido.sfx(&"teletransporte", global_position, 1.3)
			queue_free()
			return
		espera -= delta
		if espera > 0.0:
			return
		var objetivo: Enemigo = jugador.mejoras.cercano(global_position, DatosArmas.TORRETA_RADIO)
		if objetivo == null:
			return
		espera = DatosArmas.TORRETA_INTERVALO / maxf(0.01, jugador.estadisticas.obtener(&"cadencia"))
		var rumbo: Vector2 = global_position.direction_to(objetivo.global_position)
		if _figura != null:
			_figura.mirar(rumbo)
		var cantidad: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
		for indice: int in range(cantidad):
			var bala: Proyectil = Proyectil.new()
			var desvio: float = (indice - (cantidad - 1) * 0.5) * DatosClases.SEPARACION_BALAS
			bala.configurar(global_position, rumbo.rotated(desvio), DatosClases.BALA_VELOCIDAD, jugador._crear_golpe(DatosArmas.dano_habilidad(&"torreta_desplegable")), true)
			bala.perforaciones = jugador.gestor.nivel(&"perforar")
			bala.rebotes = jugador.gestor.nivel(&"rebote")
			get_parent().add_child(bala)
			disparos += 1
		Efectos.disparar(&"hab_torreta_disparo", get_parent(), global_position, rumbo, _figura)
		queue_redraw()

	func _draw() -> void:
		if _figura != null:
			return
		draw_rect(Rect2(-5, -5, 10, 10), Paleta.FONDO)
		draw_rect(Rect2(-5, -5, 10, 10), Paleta.JUGADOR, false, 1.5)
		draw_circle(Vector2.ZERO, 2.0, Paleta.JUGADOR)
