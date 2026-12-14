extends AccionClase

## V2-4 · Módem (Phreaker): onda sónica en cono corto que atraviesa enemigos y los empuja; cada MODEM_CADA ondas, la
## onda aturde. Modo "rayo": multihilo = más conos en abanico; perforar = cada cono alcanza más enemigos; rebote = la onda
## salta a enemigos cercanos (MODEM_REBOTE_FACTOR del daño).

## Ondas lanzadas (la de MODEM_CADA aturde).
var ondas: int = 0
var _ultima_aturde: bool = false
var _visible: float = 0.0
var _conos: Array[Vector2] = []
var _saltos: Array[PackedVector2Array] = []


func avanzar(_jugador: Jugador, delta: float) -> void:
	_visible = maxf(0.0, _visible - delta)


## Alcance del cono (con el centinela del firmware).
func alcance(jugador: Jugador) -> float:
	return DatosPersonajes.MODEM_ALCANCE * jugador.estadisticas.obtener(&"area") * jugador.firmware.factor_bala()


func ejecutar(jugador: Jugador) -> void:
	# V2.5 (B-072): un ataque repetido (script_auto, eco, fork fantasma) no cuenta onda: copia la última del jugador.
	var aturde: bool = _ultima_aturde
	if not jugador.ataque_repetido:
		ondas += 1
		aturde = ondas % DatosPersonajes.MODEM_CADA == 0
		_ultima_aturde = aturde
	_visible = DatosPersonajes.MODEM_VISIBLE
	_conos.clear()
	_saltos.clear()
	var conos: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	var dano: float = float(jugador.datos_combate()["dano"])
	for indice: int in range(conos):
		var rumbo: Vector2 = jugador.frente.rotated((indice - (conos - 1) * 0.5) * DatosPersonajes.MODEM_SEPARACION)
		cono(jugador, rumbo, dano, aturde)
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 1.2, 0.07)
	Fx.pegar(jugador, &"onda_modem", jugador.frente, alcance(jugador) / DatosPersonajes.MODEM_ALCANCE)
	Efectos.disparar(&"modem_aturde" if aturde else &"arma_modem", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente)


## Un cono: daña a los MODEM_BLANCOS (+ perforar) enemigos más cercanos dentro y rebota desde el último. Devuelve a cuántos dio.
func cono(jugador: Jugador, rumbo: Vector2, dano: float, aturde: bool) -> int:
	var desde: Vector2 = jugador.global_position
	var largo: float = alcance(jugador)
	var semi: float = deg_to_rad(DatosPersonajes.MODEM_ARCO) * 0.5
	_conos.append(rumbo)
	var dentro: Array[Enemigo] = []
	for enemigo: Enemigo in jugador.mejoras.enemigos():
		var diferencia: Vector2 = enemigo.global_position - desde
		if diferencia.length() > largo + DatosEnemigos.RADIO:
			continue
		if diferencia.length() > DatosEnemigos.RADIO and absf(rumbo.angle_to(diferencia)) > semi:
			continue
		if AreaDano.visible_entre(jugador, desde, enemigo.global_position):
			dentro.append(enemigo)
	dentro.sort_custom(func(a: Enemigo, b: Enemigo) -> bool: return desde.distance_squared_to(a.global_position) < desde.distance_squared_to(b.global_position))
	var limite: int = DatosPersonajes.MODEM_BLANCOS + jugador.gestor.nivel(&"perforar")
	var tocados: Array[int] = []
	var ultimo: Enemigo
	for enemigo: Enemigo in dentro:
		if tocados.size() >= limite:
			break
		_golpear(jugador, enemigo, dano, desde.direction_to(enemigo.global_position), aturde)
		tocados.append(enemigo.get_instance_id())
		ultimo = enemigo
	Interactuable.golpear_grietas(jugador.get_tree(), desde, largo, false, rumbo, semi * 2.0)
	var saltos: int = jugador.gestor.nivel(&"rebote")
	var origen: Enemigo = ultimo
	while saltos > 0 and origen != null and is_instance_valid(origen):
		saltos -= 1
		var vecino: Enemigo = jugador.mejoras.cercano(origen.global_position, DatosPersonajes.MODEM_REBOTE_RADIO, tocados)
		if vecino == null:
			break
		_saltos.append(PackedVector2Array([origen.global_position, vecino.global_position]))
		_golpear(jugador, vecino, dano * DatosPersonajes.MODEM_REBOTE_FACTOR, origen.global_position.direction_to(vecino.global_position), false)
		tocados.append(vecino.get_instance_id())
		origen = vecino
	return tocados.size()


func _golpear(jugador: Jugador, enemigo: Enemigo, dano: float, rumbo: Vector2, aturde: bool) -> void:
	var golpe: Golpe = jugador._crear_golpe(dano)
	golpe.direccion = rumbo
	golpe.empuje *= DatosPersonajes.MODEM_EMPUJE
	if aturde:
		golpe.agregar_estado(&"aturdido", DatosPersonajes.MODEM_ATURDIDO)
	enemigo.salud.recibir(golpe)


func dibujar(jugador: Jugador) -> void:
	if _visible <= 0.0:
		return
	var alfa: float = clampf(_visible / DatosPersonajes.MODEM_VISIBLE, 0.0, 1.0)
	var color: Color = Color(Paleta.XP, alfa * 0.8)
	var largo: float = alcance(jugador)
	var semi: float = deg_to_rad(DatosPersonajes.MODEM_ARCO) * 0.5
	var avance: float = 1.0 - alfa
	for rumbo: Vector2 in _conos:
		var angulo: float = rumbo.angle()
		for onda: int in range(3):
			var radio: float = largo * clampf(avance + onda * 0.3, 0.15, 1.0)
			jugador.draw_arc(Vector2.ZERO, radio, angulo - semi, angulo + semi, 12, Color(color, color.a * (1.0 - onda * 0.25)), 1.5, true)
	for salto: PackedVector2Array in _saltos:
		jugador.draw_line(jugador.to_local(salto[0]), jugador.to_local(salto[1]), color, 1.5, true)
