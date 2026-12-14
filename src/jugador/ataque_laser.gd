extends AccionClase

## Láser (Script-Kiddie): rayo continuo. Cada pulso (cadencia) daña al primer enemigo de la línea; el daño por segundo
## sube de 20 a 45 si no se suelta el ataque. Multihilo: más rayos en abanico. Perforar: atraviesa más enemigos.
## Rebote: salta a enemigos cercanos con la mitad del daño.

## Segundos seguidos disparando (sube el daño) y tiempo desde el último pulso.
var sostenido: float = 0.0
var _desde_pulso: float = INF
var _visible: float = 0.0
var _tramos: Array[PackedVector2Array] = []


func avanzar(jugador: Jugador, delta: float) -> void:
	_desde_pulso += delta
	_visible = maxf(0.0, _visible - delta)
	var periodo: float = 1.0 / maxf(0.01, float(jugador.datos_combate()["cadencia"]) * jugador.estadisticas.obtener(&"cadencia"))
	if _desde_pulso > periodo * 2.0:
		sostenido = 0.0
	elif jugador.control != null and jugador.control.ataque_pulsado:
		sostenido = minf(DatosArmas.LASER_RAMPA, sostenido + delta)


## Daño por segundo actual según cuánto se lleva disparando.
func dano_por_segundo(jugador: Jugador) -> float:
	var base: float = float(jugador.datos_combate()["dano"])
	return lerpf(base, DatosArmas.LASER_DANO_MAXIMO, clampf(sostenido / DatosArmas.LASER_RAMPA, 0.0, 1.0))


func ejecutar(jugador: Jugador) -> void:
	_desde_pulso = 0.0
	_visible = DatosArmas.LASER_VISIBLE
	_tramos.clear()
	var dano: float = dano_por_segundo(jugador) / maxf(0.01, float(jugador.datos_combate()["cadencia"]))
	var rayos: int = maxi(1, roundi(jugador.estadisticas.obtener(&"proyectiles")))
	for indice: int in range(rayos):
		var desvio: float = (indice - (rayos - 1) * 0.5) * DatosArmas.LASER_SEPARACION
		disparar_rayo(jugador, jugador.frente.rotated(desvio), dano)
	var tono_rampa: float = lerpf(0.95, 1.35, clampf(sostenido / DatosArmas.LASER_RAMPA, 0.0, 1.0))
	if jugador.figura != null:
		jugador.figura.retroceso(jugador.frente, 1.0, 0.06)
	Efectos.disparar(&"arma_laser", jugador.get_parent(), jugador.global_position + jugador.frente * DatosArte.BOCA_CANON, jugador.frente, null, tono_rampa)


## Un rayo: recorta contra las paredes, daña a los primeros enemigos de la línea y rebota.
func disparar_rayo(jugador: Jugador, rumbo: Vector2, dano: float) -> int:
	var desde: Vector2 = jugador.global_position
	var hasta: Vector2 = desde + rumbo * DatosArmas.LASER_ALCANCE
	var rayo: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(desde, hasta, DatosCombate.MUNDO)
	var choque: Dictionary = jugador.get_world_2d().direct_space_state.intersect_ray(rayo)
	if not choque.is_empty():
		hasta = choque["position"]
		Interactuable.golpear_grietas(jugador.get_tree(), hasta, DatosArmas.LASER_ANCHO, false)
	var alcanzados: Array[Enemigo] = []
	for enemigo: Enemigo in jugador.mejoras.enemigos():
		var punto: Vector2 = GestorCombate.punto_segmento(enemigo.global_position, desde, hasta)
		if enemigo.global_position.distance_to(punto) <= DatosArmas.LASER_ANCHO + DatosEnemigos.RADIO:
			alcanzados.append(enemigo)
	alcanzados.sort_custom(func(a: Enemigo, b: Enemigo) -> bool: return desde.distance_squared_to(a.global_position) < desde.distance_squared_to(b.global_position))
	var limite: int = 1 + jugador.gestor.nivel(&"perforar")
	var tocados: Array[int] = []
	var ultimo: Enemigo
	for enemigo: Enemigo in alcanzados:
		if tocados.size() >= limite:
			break
		_golpear(jugador, enemigo, dano, rumbo)
		tocados.append(enemigo.get_instance_id())
		ultimo = enemigo
		if enemigo.bloquea_golpe(_golpe_prueba(jugador, rumbo)):
			hasta = enemigo.global_position
			break
	if tocados.size() >= limite and ultimo != null:
		hasta = ultimo.global_position
	_tramos.append(PackedVector2Array([desde, hasta]))
	Efectos.particulas(&"rayo", hasta)
	Efectos.destello_luz(jugador.get_parent(), hasta, Paleta.JUGADOR, 1.0, 1.2, 0.1)
	var saltos: int = jugador.gestor.nivel(&"rebote")
	var origen: Enemigo = ultimo
	while saltos > 0 and origen != null and is_instance_valid(origen):
		saltos -= 1
		var vecino: Enemigo = jugador.mejoras.cercano(origen.global_position, DatosArmas.LASER_REBOTE_RADIO, tocados)
		if vecino == null:
			break
		_tramos.append(PackedVector2Array([origen.global_position, vecino.global_position]))
		_golpear(jugador, vecino, dano * DatosArmas.LASER_REBOTE_FACTOR, origen.global_position.direction_to(vecino.global_position))
		tocados.append(vecino.get_instance_id())
		origen = vecino
	return tocados.size()


func _golpe_prueba(jugador: Jugador, rumbo: Vector2) -> Golpe:
	var golpe: Golpe = Golpe.new(0.0, jugador)
	golpe.direccion = rumbo
	return golpe


func _golpear(jugador: Jugador, enemigo: Enemigo, dano: float, rumbo: Vector2) -> void:
	var golpe: Golpe = jugador._crear_golpe(dano)
	golpe.direccion = rumbo
	golpe.empuje = 0.0
	enemigo.salud.recibir(golpe)


func dibujar(jugador: Jugador) -> void:
	if _visible <= 0.0:
		return
	var color: Color = Color(Paleta.JUGADOR, clampf(_visible / DatosArmas.LASER_VISIBLE, 0.3, 1.0))
	if _dibujar_sprites(jugador, color.a):
		return
	for tramo: PackedVector2Array in _tramos:
		jugador.draw_line(jugador.to_local(tramo[0]), jugador.to_local(tramo[1]), color, 1.5 + sostenido, true)


## Rayo con los sprites (segmentos repetidos de 16 px, punta y boca del emisor); al máximo de daño, la versión gorda.
func _dibujar_sprites(jugador: Jugador, alfa: float) -> bool:
	var maximo: bool = sostenido >= DatosArmas.LASER_RAMPA
	var cuadro: int = int(Time.get_ticks_msec() / 60.0)
	var segmento: Texture2D = Arte.fotograma(&"laser_segmento_max" if maximo else &"laser_segmento", cuadro)
	var punta: Texture2D = Arte.fotograma(&"laser_punta_max" if maximo else &"laser_punta", cuadro)
	var boca: Texture2D = Arte.fotograma(&"laser_origen", cuadro)
	if segmento == null or punta == null:
		return false
	var tinte: Color = Color(1, 1, 1, alfa)
	var alto: float = segmento.get_height()
	for tramo: PackedVector2Array in _tramos:
		var desde: Vector2 = jugador.to_local(tramo[0])
		var hasta: Vector2 = jugador.to_local(tramo[1])
		var largo: float = desde.distance_to(hasta)
		jugador.draw_set_transform(desde, (hasta - desde).angle())
		var x: float = 0.0
		var ancho: float = segmento.get_width()
		while x < largo - ancho:
			jugador.draw_texture_rect(segmento, Rect2(x, -alto * 0.5, ancho, alto), false, tinte)
			x += ancho
		jugador.draw_texture_rect(punta, Rect2(maxf(0.0, largo - punta.get_width()), -punta.get_height() * 0.5, punta.get_width(), punta.get_height()), false, tinte)
		if boca != null:
			jugador.draw_texture_rect(boca, Rect2(-boca.get_width() * 0.5, -boca.get_height() * 0.5, boca.get_width(), boca.get_height()), false, tinte)
	jugador.draw_set_transform(Vector2.ZERO)
	return true
