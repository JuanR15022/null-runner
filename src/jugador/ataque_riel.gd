extends AccionClase

## V2.2 · Cañón de riel (arma de botín, tipo carga): al atacar empieza a cargar; mientras se mantiene el ataque la carga
## sube (RIEL_CARGA s hasta el máximo). Al soltar, o al llegar al máximo, dispara un rayo que atraviesa a TODOS los
## enemigos de la línea (hasta la pared o un escudo de frente) con el daño según la carga (RIEL_MINIMO sin cargar) y un
## retroceso fuerte. Multihilo = más rayos en abanico; rebote = el rayo salta a 1/2/3 enemigos cercanos al final.

var cargando: bool = false
var carga: float = 0.0
## Factor del ataque que empezó la carga (módulo carga, eco...): se aplica al soltar.
var _factor: float = 1.0
var _visible: float = 0.0
var _tramos: Array[PackedVector2Array] = []
var disparos: int = 0


func ejecutar(jugador: Jugador) -> void:
	# V2.5 (B-072): un ataque repetido (script_auto, eco, fork fantasma) suelta un disparo sin cargar y deja la carga
	# del jugador como estaba. Antes no hacía nada si el jugador cargaba y, si no, empezaba una carga con su factor
	# (AUTO_DANO, FANTASMA_FACTOR) que se quedaba el siguiente disparo del jugador.
	if jugador.ataque_repetido:
		var estaba_cargando: bool = cargando
		var carga_previa: float = carga
		var factor_previo: float = _factor
		carga = 0.0
		_factor = jugador._factor_ataque
		disparar(jugador)
		cargando = estaba_cargando
		carga = carga_previa
		_factor = factor_previo
		return
	if cargando:
		return
	cargando = true
	carga = 0.0
	_factor = jugador._factor_ataque
	Efectos.disparar(&"riel_carga", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)


func avanzar(jugador: Jugador, delta: float) -> void:
	_visible = maxf(0.0, _visible - delta)
	if not cargando:
		return
	carga += delta * maxf(0.01, jugador.estadisticas.obtener(&"cadencia"))
	var suelto: bool = jugador.control == null or not jugador.control.ataque_pulsado
	if suelto or carga >= DatosArmasBotin.RIEL_CARGA:
		disparar(jugador)


func fraccion() -> float:
	return clampf(carga / DatosArmasBotin.RIEL_CARGA, 0.0, 1.0)


## Suelta el disparo con la carga actual. Devuelve los enemigos tocados.
func disparar(jugador: Jugador) -> int:
	cargando = false
	var dano: float = float(jugador.datos_combate()["dano"]) * lerpf(DatosArmasBotin.RIEL_MINIMO, 1.0, fraccion())
	carga = 0.0
	_tramos.clear()
	_visible = DatosArmasBotin.RIEL_VISIBLE
	var previo: float = jugador._factor_ataque
	jugador._factor_ataque = _factor
	var rayos: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	var tocados: int = 0
	for indice: int in range(rayos):
		var desvio: float = (indice - (rayos - 1) * 0.5) * DatosArmas.LASER_SEPARACION
		tocados += _rayo(jugador, jugador.frente.rotated(desvio), dano)
	jugador._factor_ataque = previo
	_factor = 1.0
	disparos += 1
	if not jugador.ataque_repetido:
		jugador.retroceder(DatosArmasBotin.RIEL_RETROCESO)
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 4.0, 0.16)
	if jugador.is_inside_tree():
		Efectos.disparar(&"riel_dispara", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)
		Efectos.sacudir(DatosArmasBotin.RIEL_SACUDIDA, DatosArmasBotin.SACUDIDA_DURACION * 1.5)
	return tocados


func _rayo(jugador: Jugador, rumbo: Vector2, dano: float) -> int:
	var desde: Vector2 = jugador.global_position
	var hasta: Vector2 = desde + rumbo * DatosArmasBotin.RIEL_ALCANCE
	if jugador.is_inside_tree():
		var consulta: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(desde, hasta, DatosCombate.MUNDO)
		var choque: Dictionary = jugador.get_world_2d().direct_space_state.intersect_ray(consulta)
		if not choque.is_empty():
			hasta = choque["position"]
			Interactuable.golpear_grietas(jugador.get_tree(), hasta, DatosArmasBotin.RIEL_ANCHO, false)
	var alcanzados: Array[Enemigo] = []
	for enemigo: Enemigo in jugador.mejoras.enemigos():
		var punto: Vector2 = GestorCombate.punto_segmento(enemigo.global_position, desde, hasta)
		if enemigo.global_position.distance_to(punto) <= DatosArmasBotin.RIEL_ANCHO + DatosEnemigos.RADIO:
			alcanzados.append(enemigo)
	alcanzados.sort_custom(func(a: Enemigo, b: Enemigo) -> bool: return desde.distance_squared_to(a.global_position) < desde.distance_squared_to(b.global_position))
	var tocados: Array[int] = []
	var ultimo: Enemigo
	for enemigo: Enemigo in alcanzados:
		var golpe: Golpe = jugador._crear_golpe(dano)
		golpe.direccion = rumbo
		if enemigo.bloquea_golpe(golpe):
			hasta = enemigo.global_position
			enemigo.salud.recibir(golpe)
			tocados.append(enemigo.get_instance_id())
			ultimo = enemigo
			break
		enemigo.salud.recibir(golpe)
		tocados.append(enemigo.get_instance_id())
		ultimo = enemigo
	_tramos.append(PackedVector2Array([desde, hasta]))
	var saltos: int = jugador.gestor.nivel(&"rebote")
	var origen: Enemigo = ultimo
	while saltos > 0 and origen != null and is_instance_valid(origen):
		saltos -= 1
		var vecino: Enemigo = jugador.mejoras.cercano(origen.global_position, DatosArmas.LASER_REBOTE_RADIO, tocados)
		if vecino == null:
			break
		var salto: Golpe = jugador._crear_golpe(dano * DatosArmas.LASER_REBOTE_FACTOR)
		salto.direccion = origen.global_position.direction_to(vecino.global_position)
		_tramos.append(PackedVector2Array([origen.global_position, vecino.global_position]))
		vecino.salud.recibir(salto)
		tocados.append(vecino.get_instance_id())
		origen = vecino
	return tocados.size()


func dibujar(jugador: Jugador) -> void:
	if cargando:
		# Carga: un anillo que se cierra en la boca del cañón (más brillante cuanto más cargado).
		var boca: Vector2 = jugador.frente * DatosArte.BOCA_CANON
		var f: float = fraccion()
		jugador.draw_arc(boca, 2.0 + 6.0 * (1.0 - f), 0.0, TAU, 16, Color(Paleta.JUGADOR, 0.4 + 0.6 * f), 1.0 + f, true)
	if _visible <= 0.0:
		return
	var alfa: float = clampf(_visible / DatosArmasBotin.RIEL_VISIBLE, 0.0, 1.0)
	for tramo: PackedVector2Array in _tramos:
		jugador.draw_line(jugador.to_local(tramo[0]), jugador.to_local(tramo[1]), Color(Paleta.JUGADOR * DatosArte.hdr(1.6), alfa), 1.0 + 4.0 * alfa, true)
		jugador.draw_line(jugador.to_local(tramo[0]), jugador.to_local(tramo[1]), Color(Paleta.TINTA, alfa), 1.0, true)
