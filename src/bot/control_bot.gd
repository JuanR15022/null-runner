class_name ControlBot
extends ControlFuente

static func puntuar_exploit(gestor: GestorExploits, id: StringName) -> int:
	var fila: Dictionary = DatosExploits.CATALOGO[id]
	var puntos: int = gestor.sinergias.potencial(gestor.etiquetas(), fila["etiquetas"])
	puntos += DatosExploits.RAREZAS.find(fila["rareza"])
	return puntos + (DatosPrototipo.BOT_BONO_PRIORIDAD if id in [&"buffer_overflow", &"ram_extra", &"overclock"] else 0)

## Elige la oferta de más puntos. Con `azar` (fase 7B) cada opción suma un gusto al azar de hasta
## `DatosPrototipo.BOT_GUSTO_EXPLOIT` puntos: como una persona, no siempre coge lo mismo si no completa sinergia.
static func elegir_exploit(gestor: GestorExploits, opciones: Array[StringName], azar: RandomNumberGenerator = null) -> StringName:
	var elegido: StringName = opciones[0]
	var mejor: float = -INF
	for opcion: StringName in opciones:
		var puntos: float = puntuar_exploit(gestor, opcion) + (azar.randf() * DatosPrototipo.BOT_GUSTO_EXPLOIT if azar != null else 0.0)
		if puntos > mejor:
			mejor = puntos
			elegido = opcion
	return elegido

var navegacion: NavegacionSala
var habilidad: float = DatosPrototipo.BOT_HABILIDAD
var _reaccion: float = 0.0
## Devuelve la siguiente tarea fuera de combate ({"pos", "accion": usar/atacar/ir}); la da la Partida.
var planificador: Callable
## Regla de desafío "sin dash": el bot no esquiva con dash.
var sin_dash: bool = false
## Fase 6 (`--perf`): segundos entre consultas al planificador (0 = cada fotograma, como en las partidas del check).
## Recalcular la tarea en cada fotograma solo afecta al bot pero ensuciaba la medida de rendimiento.
var replanificar: float = 0.0
## Fase 7B (`--aprende`): conocimiento de los patrones del jefe de la sala (1 = los conoce del todo).
var experiencia: float = 1.0
var _plan: Dictionary = {}
var _plan_espera: float = 0.0
## V2.4: en `--escena=estres_dash`, el bot dispara dashes continuos cruzando oleadas densas de enemigos.
var modo_estres_dash: bool = false
var _estres_dash_reloj: float = 0.0


func leer(actor: CharacterBody2D) -> void:
	var jugador: Jugador = actor as Jugador
	objeto_nuevo = false
	# V2.2: dos ranuras: si la de reserva es mejor (DatosRarezasArma.valor), la pasa a la mano.
	cambiar_arma_nuevo = jugador != null and quiere_cambiar_arma(jugador.clase)
	_reaccion -= actor.get_physics_process_delta_time()
	var enemigo: Node2D = _prioridad(actor)
	if enemigo == null and planificador.is_valid():
		var tarea: Dictionary = _tarea(actor.get_physics_process_delta_time())
		if not tarea.is_empty():
			_seguir_tarea(jugador, tarea)
			return
	interaccion = false
	if _reaccion > 0.0:
		ataque_nuevo = false
		habilidad_nueva = false
		dash_nuevo = false
		if enemigo != null and not AreaDano.visible_entre(actor, actor.global_position, enemigo.global_position) and _esquivar(actor) == Vector2.ZERO:
			movimiento = navegacion.rumbo(actor, enemigo.global_position)
		return
	_reaccion = (1.0 - habilidad) * DatosPrototipo.BOT_REACCION
	var pos: Vector2 = actor.global_position
	movimiento = Vector2.ZERO
	ataque_pulsado = false
	ataque_nuevo = false
	habilidad_nueva = false
	dash_nuevo = false

	var esquiva: Vector2 = _esquivar(actor)
	if enemigo != null:
		var distancia: float = pos.distance_to(enemigo.global_position)
		var visible: bool = AreaDano.visible_entre(actor, pos, enemigo.global_position)
		var datos: Dictionary = jugador.datos_combate()
		punteria = pos.direction_to(enemigo.global_position)
		if punteria == Vector2.ZERO:
			punteria = jugador.frente
		if datos["a_distancia"]:
			var tiro: float = float(datos.get("distancia_bot", DatosPrototipo.BOT_DISTANCIA_TIRO))
			if not visible or distancia > tiro:
				movimiento = navegacion.rumbo(actor, enemigo.global_position)
			elif distancia < DatosPrototipo.BOT_DISTANCIA_PELIGRO:
				movimiento = -punteria
			ataque_pulsado = visible and distancia <= maxf(tiro, DatosPrototipo.BOT_DISTANCIA_TIRO)
			# V2-4: las habilidades de corto radio (tono 2600, ruido blanco, cron, sudo kill) esperan a su alcance.
			var limite_habilidad: float = float(datos["alcance_habilidad"]) if datos.get("alcance_estricto", false) else DatosPrototipo.BOT_DISTANCIA_TIRO
			habilidad_nueva = visible and distancia < limite_habilidad
		else:
			var alcance: float = jugador.estadisticas.obtener(&"alcance") * jugador.estadisticas.obtener(&"area")
			if not visible or distancia > alcance * DatosPrototipo.BOT_ALCANCE:
				movimiento = navegacion.rumbo(actor, enemigo.global_position)
			ataque_pulsado = visible and distancia <= alcance
			var alcance_habilidad: float = datos["alcance_habilidad"]
			habilidad_nueva = visible and distancia <= alcance_habilidad
		# V2.2: las habilidades que cuestan vida (doble o nada de Overflow) no se usan con poca vida.
		if habilidad_nueva and jugador.salud.vida < jugador.salud.maxima() * float(datos.get("vida_minima_bot", 0.0)):
			habilidad_nueva = false
		var rival: Enemigo = enemigo as Enemigo
		if visible and rival.tipo == &"cortafuegos" and rival.frente.dot(-punteria) >= 0:
			var flanco: Vector2 = rival.frente.orthogonal()
			if flanco.dot(-punteria) < 0:
				flanco = -flanco
			var rodeo: Vector2 = enemigo.global_position + flanco * DatosEnemigos.DISTANCIA_RODEO
			if navegacion.centro_libre(rodeo) == Vector2.INF:
				rodeo = enemigo.global_position - flanco * DatosEnemigos.DISTANCIA_RODEO
			# V2.5 (B-083): pegado al cortafuegos (a ~1 px) el rodeo (26 px) choca con el propio cuerpo, el bot da
			# vueltas más rápido de lo que gira el escudo (1,1 rad/s) y ninguno de los dos se hace daño: la sala se
			# atasca. A esta distancia el bot se aparta primero y flanquea desde fuera.
			if distancia <= DatosEnemigos.DISTANCIA_RODEO * 0.5:
				movimiento = navegacion.rumbo(actor, (enemigo.global_position - punteria * DatosEnemigos.DISTANCIA_RODEO))
				if movimiento.length() < 0.5:
					movimiento = -punteria
			else:
				movimiento = navegacion.rumbo(actor, rodeo)
		if not visible:
			punteria = movimiento if movimiento != Vector2.ZERO else punteria
	var jefe: Jefe = actor.get_tree().get_first_node_in_group(Jefe.GRUPO) as Jefe
	if jefe != null:
		_leer_jefe(jugador, jefe)
	# V2-3: consumibles: cura con poca vida, bomba con muchos cerca, reloj o humo con muchas balas; contra un jefe
	# gasta lo que lleve.
	objeto_nuevo = Consumibles.quiere_bot(jugador) or (jefe != null and jefe.presentacion <= 0.0 and Consumibles.actual() != &"")
	ataque_nuevo = ataque_pulsado and jugador._ataque_restante <= DatosClases.BUFFER
	if ataque_nuevo and jugador._ataque_restante > 0.0:
		ataque_pulsado = false
	if esquiva != Vector2.ZERO:
		movimiento = esquiva
		dash_nuevo = true
	if modo_estres_dash:
		_estres_dash_reloj -= actor.get_physics_process_delta_time()
		if _estres_dash_reloj <= 0.0:
			_estres_dash_reloj = DatosArte.ESTRES_DASH_CADA
			if enemigo != null:
				var hacia_enemigo: Vector2 = pos.direction_to(enemigo.global_position)
				movimiento = hacia_enemigo if hacia_enemigo != Vector2.ZERO else punteria
			elif movimiento == Vector2.ZERO:
				movimiento = punteria
			dash_nuevo = true
	_contramedidas(jugador, esquiva != Vector2.ZERO or (modo_estres_dash and dash_nuevo))
	if sin_dash:
		dash_nuevo = false


## V2.2 (variedad de ataques): contramedidas de los estados. Quemado: dash. Congelado: forcejear. Corrupción: quieto si
## nada amenaza; si hay que esquivar, compensa la inversión. (Silencio y marca: prioriza a quien los puso, en _prioridad;
## la sobrecarga se descarga sola al atacar.)
func _contramedidas(jugador: Jugador, amenazado: bool) -> void:
	var estados: Estados = jugador.salud.estados
	if estados.tiene(&"quemado") and jugador.dash_disponibles > 0:
		dash_nuevo = true
		if movimiento == Vector2.ZERO:
			movimiento = punteria.orthogonal()
	if estados.congelado() and movimiento == Vector2.ZERO:
		movimiento = punteria
	if estados.invertido():
		movimiento = -movimiento if amenazado or movimiento == Vector2.ZERO else Vector2.ZERO


## Fuera de combate: camina hasta la tarea; al llegar usa el objeto o la puerta, o golpea la grieta.
func _seguir_tarea(jugador: Jugador, tarea: Dictionary) -> void:
	var pos: Vector2 = jugador.global_position
	var objetivo: Vector2 = tarea["pos"]
	ataque_pulsado = false
	ataque_nuevo = false
	habilidad_nueva = false
	dash_nuevo = false
	interaccion = false
	var cerca: float = DatosPrototipo.BOT_TAREA_RADIO
	if tarea.has("puerta"):
		cerca = DatosZonas.RADIO_PUERTA * 0.6
	if pos.distance_to(objetivo) > cerca:
		movimiento = navegacion.rumbo(jugador, objetivo)
		return
	movimiento = Vector2.ZERO
	match tarea["accion"]:
		&"usar":
			interaccion = true
		&"atacar":
			var blanco: Node2D = tarea.get("objeto") as Node2D
			if is_instance_valid(blanco):
				punteria = pos.direction_to(blanco.global_position)
			ataque_pulsado = true
			ataque_nuevo = jugador._ataque_restante <= DatosClases.BUFFER

## Lo que el bot aprende de cada jefe: salta la presentación, busca el hueco del muro o la zona segura
## y se aparta de láseres, rayos, ondas y explosiones antes de que se enciendan.
func _leer_jefe(jugador: Jugador, jefe: Jefe) -> void:
	interaccion = jefe.presentacion > 0.0
	var pos: Vector2 = jugador.global_position
	var refugio: Vector2 = jefe.refugio(pos)
	if refugio != Vector2.INF and pos.distance_to(refugio) > DatosJefes.BOT_TOLERANCIA:
		movimiento = pos.direction_to(refugio)
	var velocidad: float = float(jugador.datos_combate()["velocidad"]) * jugador.estadisticas.obtener(&"velocidad")
	var horizonte: float = DatosJefes.BOT_HORIZONTE * habilidad * experiencia
	for nodo: Node in jugador.get_tree().get_nodes_in_group(PatronJefe.GRUPO):
		var amenaza: PatronJefe = nodo as PatronJefe
		var salida: Vector2 = amenaza.esquiva(pos, velocidad, horizonte)
		if salida != Vector2.ZERO:
			movimiento = salida
			dash_nuevo = amenaza.esquiva(pos, velocidad, horizonte * 0.3) != Vector2.ZERO
			return


func _prioridad(actor: Node2D) -> Node2D:
	var mejor: Node2D = null
	var minimo: float = INF
	# V2.2: quien te silenció o te marcó va primero (golpearlo rompe el estado).
	var estados: Estados = (actor as Jugador).salud.estados if actor is Jugador else null
	var fuentes: Array[int] = []
	if estados != null:
		fuentes = [estados.fuente_de(&"silencio"), estados.fuente_de(&"marcado")]
	for nodo: Node in actor.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Node2D = nodo as Node2D
		var costo: float = actor.global_position.distance_to(enemigo.global_position)
		if enemigo.get_instance_id() in fuentes:
			costo -= DatosPrototipo.BOT_DISTANCIA_TIRO
		if not AreaDano.visible_entre(actor, actor.global_position, enemigo.global_position):
			costo += DatosPrototipo.BOT_DISTANCIA_TIRO
		# Fase 8R: con jefe, sus invocados van después (no se gasta la pelea en ellos).
		if enemigo is Enemigo and (enemigo as Enemigo).de_jefe():
			costo += DatosJefes.BOT_INVOCADO_LEJOS
		if costo < minimo:
			mejor = enemigo
			minimo = costo
	return mejor


func _esquivar(actor: Node2D) -> Vector2:
	var ventana: float = DatosPrototipo.BOT_HORIZONTE_BALA * habilidad
	if ventana <= 0.0:
		return Vector2.ZERO
	var pos: Vector2 = actor.global_position
	for nodo: Node in actor.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Enemigo = nodo as Enemigo
		if enemigo.aviso_restante > 0 and enemigo.aviso_restante < ventana:
			var rumbo: Vector2 = enemigo.esquiva(pos)
			if rumbo != Vector2.ZERO:
				return _salida_libre(actor, rumbo)
	for nodo: Node in actor.get_tree().get_nodes_in_group(&"peligros"):
		var peligro: Peligro = nodo as Peligro
		if peligro.tiempo >= peligro.aviso - ventana:
			var salida: Vector2 = peligro.esquiva(pos)
			if salida != Vector2.ZERO:
				return _salida_libre(actor, salida)
	var radio: float = DatosClases.RADIO + DatosCombate.PROYECTIL_RADIO
	for nodo: Node in actor.get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		var bala: Proyectil = nodo as Proyectil
		var hacia: Vector2 = pos - bala.global_position
		var tiempo: float = hacia.dot(bala.rumbo) / bala.rapidez
		if tiempo <= 0.0 or tiempo > ventana:
			continue
		var perpendicular: Vector2 = bala.rumbo.orthogonal()
		if absf(hacia.dot(perpendicular)) > radio or not AreaDano.visible_entre(actor, bala.global_position, pos):
			continue
		if hacia.dot(perpendicular) < 0.0:
			perpendicular = -perpendicular
		return _salida_libre(actor, perpendicular)
	return Vector2.ZERO

func seleccionar_oferta(opciones: Array[StringName], partida: Partida) -> void:
	var gestor: GestorExploits = partida.sala.jugador.gestor
	var elegido: StringName = elegir_exploit(gestor, opciones, partida.rng_bot())
	if partida.puede_retirar() and puntuar_exploit(gestor, elegido) < DatosZonas.BOT_RETIRADA:
		partida.retirar_oferta()
	else:
		partida.elegir(elegido)

## V2.2: el bot cambia a la segunda ranura si vale más que la de la mano (no alterna sin motivo: tras cambiar, la de la
## mano es la mejor).
static func quiere_cambiar_arma(clase: StringName) -> bool:
	var segunda: Dictionary = Juego.partida.get("arma_2", {})
	if segunda.is_empty():
		return false
	return DatosRarezasArma.valor(segunda, clase) > DatosRarezasArma.valor(DatosRarezasArma.equipada(Juego.partida), clase)


## V2.5 (B5): nodos con cerradura aún sin visitar a los que se puede llegar desde el nodo actual del sector.
static func cerraduras_por_delante(partida: Partida) -> int:
	var mapa: Dictionary = partida.mapa_sector()
	if mapa.is_empty():
		return 0
	var origen: int = int(Juego.partida.get("nodo", 0))
	var visitados: Array = Juego.partida.get("visitados", [])
	var cuenta: int = 0
	for id: int in MapaSector.alcanzables(mapa, origen):
		if id != origen and not id in visitados and MapaSector.tiene_cerradura(MapaSector.buscar(mapa, id)):
			cuenta += 1
	return cuenta


## Política simple de compra (tienda y comerciante PROXY): curar, exploits por puntos, artefacto, un arma mejor que la
## suya (más rareza o módulos), consumible si la ranura está vacía, llave si tiene por delante más cerraduras de las que
## puede abrir (no en la ruta corta), subir rareza y, si le sobran bits, reforjar.
func visitar_tienda(partida: Partida) -> void:
	var tienda: Tienda = partida.tienda_actual()
	var gestor: GestorExploits = partida.sala.jugador.gestor
	partida.comprar(&"curar")
	var compra: Array[StringName] = []
	for id: StringName in tienda.articulos:
		if tienda.categoria(id) == &"exploit":
			compra.append(id)
	while not compra.is_empty():
		var mejor: StringName = compra[0]
		for id: StringName in compra:
			if ControlBot.puntuar_exploit(gestor, tienda.articulos[id]) > ControlBot.puntuar_exploit(gestor, tienda.articulos[mejor]):
				mejor = id
		partida.comprar(mejor)
		compra.erase(mejor)
	partida.comprar(&"artefacto")
	var arma_mejor: StringName = &""
	for id: StringName in tienda.articulos:
		if tienda.categoria(id) == &"arma" and tienda.armas.has(id):
			var actual: Dictionary = tienda.armas[arma_mejor] if arma_mejor != &"" else DatosRarezasArma.equipada(Juego.partida)
			if DatosRarezasArma.puntos(tienda.armas[id]) > DatosRarezasArma.puntos(actual):
				arma_mejor = id
	if arma_mejor != &"":
		partida.comprar(arma_mejor)
	if Consumibles.actual() == &"":
		partida.comprar(&"consumible")
	# V2.5 (B5): compra llave solo si delante tiene más cerraduras de las que ya puede abrir (llaves y sudo).
	if partida.ruta != &"corta" and cerraduras_por_delante(partida) > int(Juego.partida.get("llaves", 0)) + int(Juego.partida.get("sudo", false)):
		partida.comprar(&"llave")
	partida.comprar(&"mejorar")
	if int(Juego.partida.get("bits", 0)) >= tienda.precio(&"reforjar") + DatosTienda.BOT_RESERVA_REFORJA:
		partida.comprar(&"reforjar")
	partida.cerrar_tienda()

func _salida_libre(actor: Node2D, rumbo: Vector2) -> Vector2:
	for opcion: Vector2 in [rumbo, rumbo.orthogonal(), -rumbo.orthogonal(), -rumbo]:
		var destino_esquiva: Vector2 = actor.global_position + opcion * DatosPrototipo.BOT_DISTANCIA_PELIGRO
		if AreaDano.visible_entre(actor, actor.global_position, destino_esquiva):
			return opcion
	return rumbo


## Tarea del planificador; con `replanificar` > 0 se reutiliza la última mientras siga valiendo.
func _tarea(delta: float) -> Dictionary:
	if replanificar <= 0.0:
		return planificador.call()
	_plan_espera -= delta
	var objeto: Variant = _plan.get("objeto")
	var caducado: bool = objeto != null and (not is_instance_valid(objeto) or (objeto is Interactuable and (objeto as Interactuable).usado))
	if _plan_espera <= 0.0 or _plan.is_empty() or caducado:
		_plan = planificador.call()
		_plan_espera = replanificar
	return _plan
