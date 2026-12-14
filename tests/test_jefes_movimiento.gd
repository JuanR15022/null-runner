extends RefCounted

## V2.5 (bloque 6, jefes): movimiento propio por fase, patrones nuevos que lo usan, avisos visuales y sonoros antes de
## cualquier daño y ninguna ráfaga que se salte una fase.

const JUGADOR: PackedScene = preload("res://src/jugador/jugador.tscn")
## Recorrido mínimo (px) que cada fase de cada jefe hace en SEGUNDOS de pelea sin contar embestidas ni vueltas a su puesto.
const SEGUNDOS: int = 12
const RECORRIDO_MINIMO: float = 150.0
## Más que esto en un fotograma es un salto (teletransporte), no movimiento.
const SALTO_FOTOGRAMA: float = 10.0


func _preparar(arbol: SceneTree, guion: String, clase: StringName = &"rompehielos") -> Array:
	Juego.iniciar_partida(clase, 77)
	var jugador: Jugador = JUGADOR.instantiate() as Jugador
	jugador.clase = clase
	jugador.control = ControlFuente.new()
	jugador.position = Vector2(500, 300)
	arbol.root.add_child(jugador)
	jugador.salud.inmortal = true
	var jefe: Jefe = load(guion).new()
	jefe.objetivo = jugador
	jefe.position = Vector2(320, 200)
	arbol.root.add_child(jefe)
	return [jugador, jefe]


func _limpiar(arbol: SceneTree, jefe: Variant, jugador: Jugador, extra: Array[Node] = []) -> void:
	# Variant: el jefe puede haberse liberado ya (muerte natural) y un parámetro tipado rechaza objetos liberados.
	if is_instance_valid(jefe):
		(jefe as Jefe).free()
	jugador.free()
	for nodo: Node in extra:
		nodo.free()
	_quitar_amenazas(arbol)


func _quitar_amenazas(arbol: SceneTree) -> void:
	for nodo: Node in arbol.get_nodes_in_group(PatronJefe.GRUPO) + arbol.get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		nodo.free()


## Jefe listo en la fase pedida (sin pasar por la transición).
func _en_fase(jefe: Jefe, fase: int) -> void:
	jefe.fase = fase
	jefe.registro["fase"] = fase
	jefe.al_cambiar_fase()
	jefe.presentacion = 0.0
	jefe.salud.invulnerable = false


## Un golpe enorme desde la fase 1 deja al jefe en la fase 2 (con su transición), nunca muerto ni en la 3.
func test_rafaga_no_salta_fases(arbol: SceneTree) -> String:
	var fallos: Array[String] = []
	for id: StringName in DatosJefes.GUIONES:
		var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[id])
		var jugador: Jugador = piezas[0]
		var jefe: Jefe = piezas[1]
		jefe.presentacion = 0.0
		jefe.salud.invulnerable = false
		# Aquí se prueba el suelo de fase, no el tope de ritmo (test_tope_de_ritmo_y_blindaje prueba los dos juntos).
		jefe.sin_tope = true
		var golpe: Golpe = Golpe.new(jefe.salud.maxima() * 2.0)
		golpe.ejecutar = true
		jefe.salud.recibir(golpe)
		var umbral: float = jefe.salud.maxima() * DatosJefes.UMBRALES[0]
		if jefe.fase != 2 or jefe.salud.vida <= 0.0 or jefe.etapa != Jefe.Etapa.TRANSICION or jefe.salud.vida < umbral - 1.0:
			fallos.append("%s: fase %d, vida %.0f" % [id, jefe.fase, jefe.salud.vida])
		_limpiar(arbol, jefe, jugador)
	return "" if fallos.is_empty() else "Ráfaga letal desde F1: " + ", ".join(fallos)


## Cada fase de cada jefe se mueve: en SEGUNDOS s de pelea simulada (jugador quieto lejos de las paredes) recorre al menos
## RECORRIDO_MINIMO px sin contar las embestidas (emisor «carga», también la copia del Rompehielos) ni lo que anda hacia su
## puesto (lo único que hacía antes de V2.5), y nunca sale de la arena (tampoco de la que encoge ARCONTE). Los
## desplazamientos de los patrones nuevos (desliz, saltos, estela) sí cuentan: son movimiento propio.
func test_jefes_se_mueven_en_cada_fase(arbol: SceneTree) -> String:
	var fallos: Array[String] = []
	for id: StringName in DatosJefes.GUIONES:
		for fase: int in range(1, 4):
			var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[id])
			var jugador: Jugador = piezas[0]
			var jefe: Jefe = piezas[1]
			jugador.set_physics_process(false)
			_en_fase(jefe, fase)
			var recorrido: float = 0.0
			for i: int in range(SEGUNDOS * 60):
				var antes: Vector2 = jefe.global_position
				var puesto: Vector2 = jefe.get("_puesto")
				var carga: bool = _embiste(jefe)
				await arbol.physics_frame
				if not jefe.arena_actual().grow(1.0).has_point(jefe.global_position):
					fallos.append("%s F%d salió de la arena (%s)" % [id, fase, str(jefe.global_position)])
					break
				var paso: Vector2 = jefe.global_position - antes
				if carga or _embiste(jefe) or paso.length() < 0.01:
					continue
				if puesto.distance_to(antes) > 0.5 and paso.normalized().dot(antes.direction_to(puesto)) > 0.95:
					continue
				recorrido += paso.length()
			if recorrido < RECORRIDO_MINIMO:
				fallos.append("%s F%d: %.0f px" % [id, fase, recorrido])
			_limpiar(arbol, jefe, jugador)
	return "" if fallos.is_empty() else "Recorrido propio en %d s (mínimo %.0f px): %s" % [SEGUNDOS, RECORRIDO_MINIMO, ", ".join(fallos)]


## El jefe está embistiendo (un patrón de emisor «carga», como antes de V2.5).
func _embiste(jefe: Jefe) -> bool:
	if jefe.etapa != Jefe.Etapa.EJECUCION or not jefe._hay_carga():
		return false
	return Jefe.datos_patron(jefe.patron, jefe.objetivo.clase, jefe.objetivo.arma)["emisor"] == &"carga"


func _muro(arbol: SceneTree, rect: Rect2) -> StaticBody2D:
	var cuerpo: StaticBody2D = StaticBody2D.new()
	cuerpo.collision_layer = DatosCombate.MUNDO
	cuerpo.position = rect.get_center()
	var forma: CollisionShape2D = CollisionShape2D.new()
	var caja: RectangleShape2D = RectangleShape2D.new()
	caja.size = rect.size
	forma.shape = caja
	cuerpo.add_child(forma)
	arbol.root.add_child(cuerpo)
	return cuerpo


## El movimiento no atraviesa paredes: con el jefe y el jugador dentro de una jaula de muros más pequeña que la arena, el
## jefe no sale de ella al moverse (las cargas cruzan la arena en línea recta, como siempre: la sala de jefe no tiene
## obstáculos fuera de los pedestales).
func test_movimiento_no_atraviesa_paredes(arbol: SceneTree) -> String:
	var jaula: Rect2 = Rect2(Vector2(200, 120), Vector2(300, 220))
	var fallos: Array[String] = []
	for id: StringName in DatosJefes.GUIONES:
		for fase: int in range(1, 4):
			var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[id])
			var jugador: Jugador = piezas[0]
			var jefe: Jefe = piezas[1]
			jugador.position = Vector2(420, 260)
			jugador.set_physics_process(false)
			var muros: Array[Node] = []
			for rect: Rect2 in [Rect2(jaula.position - Vector2(16, 16), Vector2(jaula.size.x + 32, 16)),
					Rect2(Vector2(jaula.position.x - 16, jaula.end.y), Vector2(jaula.size.x + 32, 16)),
					Rect2(jaula.position - Vector2(16, 0), Vector2(16, jaula.size.y)),
					Rect2(Vector2(jaula.end.x, jaula.position.y), Vector2(16, jaula.size.y))]:
				muros.append(_muro(arbol, rect))
			_en_fase(jefe, fase)
			var dentro: Rect2 = jaula.grow(-DatosEnemigos.RADIO + 1.0)
			for i: int in range(8 * 60):
				var carga: bool = jefe.etapa == Jefe.Etapa.EJECUCION and jefe._hay_carga()
				var antes: Vector2 = jefe.global_position
				await arbol.physics_frame
				# Las cargas y los saltos a un pedestal (teletransporte) no son movimiento: tras ellos vuelve a empezar dentro.
				if carga or (jefe.etapa == Jefe.Etapa.EJECUCION and jefe._hay_carga()) or antes.distance_to(jefe.global_position) > SALTO_FOTOGRAMA:
					jefe.global_position = jefe.global_position.clamp(dentro.position, dentro.end)
					continue
				if not dentro.has_point(jefe.global_position):
					fallos.append("%s F%d atravesó un muro (%s)" % [id, fase, str(jefe.global_position)])
					break
			_limpiar(arbol, jefe, jugador, muros)
	return "" if fallos.is_empty() else ", ".join(fallos)


## Cada fase 2 y 3 de cada jefe tiene al menos un patrón que no puede salir en la fase anterior y que usa el movimiento
## (embiste, corre, se desliza o salta: DatosJefes.EMISORES_CARGA).
func test_cada_fase_tiene_patron_nuevo_con_movimiento(_arbol: SceneTree) -> String:
	var fallos: Array[String] = []
	for id: StringName in DatosJefes.CICLOS:
		for fase: int in [2, 3]:
			var anteriores: Array[StringName] = DatosJefes.posibles(id, fase - 1)
			var hay: bool = false
			for patron: StringName in DatosJefes.CICLOS[id][fase - 1]:
				if not patron in anteriores and DatosJefes.PATRONES[patron]["emisor"] in DatosJefes.EMISORES_CARGA:
					hay = true
			if not hay:
				fallos.append("%s F%d" % [id, fase])
	return "" if fallos.is_empty() else "Sin patrón nuevo que use el movimiento: " + ", ".join(fallos)


## Todos los patrones que un jefe puede usar en cada fase: al empezar su aviso suenan (sonido existente) y hasta que el
## aviso acaba no hay ninguna bala, amenaza ni daño; el patrón se ejecuta justo al acabar el aviso.
func test_avisos_suenan_y_nada_dana_antes(arbol: SceneTree) -> String:
	var fallos: Array[String] = []
	var paso: float = 1.0 / 60.0
	for id: StringName in DatosJefes.GUIONES:
		for fase: int in range(1, 4):
			var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[id])
			var jugador: Jugador = piezas[0]
			var jefe: Jefe = piezas[1]
			jugador.set_physics_process(false)
			jefe.set_physics_process(false)
			_en_fase(jefe, fase)
			for patron: StringName in DatosJefes.posibles(id, fase):
				var datos: Dictionary = Jefe.datos_patron(patron, jugador.clase, jugador.arma)
				var sonido: StringName = Jefe.sonido_aviso(datos)
				if not ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % sonido):
					fallos.append("%s: el sonido %s no existe" % [patron, sonido])
				Sonido._fotograma_sfx = -1
				var vida: float = jugador.salud.vida
				var lanzados: int = int(jefe.registro["patrones"])
				jefe.iniciar_aviso(patron)
				if not Sonido.sono_en_este_fotograma():
					fallos.append("%s F%d %s sin sonido de aviso" % [id, fase, patron])
				var t: float = 0.0
				while jefe.etapa == Jefe.Etapa.AVISO and t < 5.0:
					if not arbol.get_nodes_in_group(PatronJefe.GRUPO).is_empty() or not arbol.get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS).is_empty() \
							or int(jefe.registro["patrones"]) != lanzados or jugador.salud.vida < vida:
						fallos.append("%s F%d %s actuó durante el aviso (%.2f s)" % [id, fase, patron, t])
						break
					jefe._avanzar(paso)
					t += paso
				if jefe.etapa == Jefe.Etapa.AVISO or t < float(datos["aviso"]) - paso * 0.5 or t > float(datos["aviso"]) + paso * 1.5:
					fallos.append("%s F%d %s: se ejecutó a %.2f s con %.2f s de aviso" % [id, fase, patron, t, float(datos["aviso"])])
				jefe.limpiar_patrones()
				_quitar_amenazas(arbol)
				jefe.etapa = Jefe.Etapa.VENTANA
				jefe.global_position = Vector2(320, 200)
			_limpiar(arbol, jefe, jugador)
	return "" if fallos.is_empty() else ", ".join(fallos)


## Las amenazas de los patrones nuevos avisan con su forma (zona o explosión con aviso) antes de dañar.
func test_amenazas_nuevas_avisan_antes_de_danar(_arbol: SceneTree) -> String:
	var arena: Rect2 = Rect2(Vector2(16, 8), DatosJefes.ARENA_DEFECTO)
	for patron: StringName in [&"carrera_ignea", &"reindexar", &"borrado_en_marcha"]:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 5
		var contexto: Dictionary = {"centro": arena.get_center(), "objetivo": arena.get_center() + Vector2(150, 60), "arena": arena, "rng": rng, "clase": &"rompehielos"}
		for desc: Dictionary in Emisor.programa(DatosJefes.PATRONES[patron], contexto):
			if desc["tipo"] == &"explosion" and float(desc["aviso"]) < 0.5:
				return "%s: una zona sin aviso suficiente" % patron
			if desc["tipo"] == &"explosion" and Emisor.golpea(desc, desc["centro"], float(desc["t0"]) + float(desc["aviso"]) * 0.9, arena):
				return "%s: una zona daña antes de acabar su aviso" % patron
	return ""


## Desplazamientos sin daño (desliz, saltos, estela lateral) no golpean; la carrera ígnea sí embiste.
func test_desplazamientos_sin_dano_no_golpean(_arbol: SceneTree) -> String:
	var arena: Rect2 = Rect2(Vector2(16, 8), DatosJefes.ARENA_DEFECTO)
	for patron: StringName in [&"fichas_en_vuelo", &"deriva", &"reindexar", &"borrado_en_marcha", &"carrera_ignea"]:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 3
		var contexto: Dictionary = {"centro": arena.get_center(), "objetivo": arena.get_center() + Vector2(150, 60), "arena": arena, "rng": rng, "clase": &"rompehielos"}
		for desc: Dictionary in Emisor.programa(DatosJefes.PATRONES[patron], contexto):
			if desc["tipo"] != &"carga":
				continue
			var mitad: float = float(desc["t0"]) + float(desc["aviso"]) + (desc["desde"] as Vector2).distance_to(desc["hasta"]) / float(desc["vel"]) * 0.5
			var donde: Vector2 = Emisor.posicion(desc, mitad, arena)
			var golpea: bool = donde != Vector2.INF and Emisor.golpea(desc, donde, mitad, arena)
			if golpea != (patron == &"carrera_ignea"):
				return "%s: el desplazamiento %s" % [patron, "golpea" if golpea else "no golpea"]
	return ""


## La embestida con rebote se queda en la arena, rebota y recorre su distancia; los saltos llegan justo cuando estalla su marca.
func test_rebote_y_saltos(_arbol: SceneTree) -> String:
	var arena: Rect2 = Rect2(Vector2(16, 8), DatosJefes.ARENA_DEFECTO)
	var limite: Rect2 = arena.grow(-DatosJefes.RADIO + 0.5)
	var datos: Dictionary = DatosJefes.PATRONES[&"embestida_rebote"]
	for objetivo: Vector2 in [arena.end - Vector2(20, 20), arena.position + Vector2(20, 200), arena.get_center() + Vector2(0, 150)]:
		var contexto: Dictionary = {"centro": arena.get_center(), "objetivo": objetivo, "arena": arena, "rng": RandomNumberGenerator.new(), "clase": &"rompehielos"}
		var tramos: Array[Dictionary] = Emisor.programa(datos, contexto)
		var largo: float = 0.0
		for tramo: Dictionary in tramos:
			if not limite.has_point(tramo["desde"]) or not limite.has_point(tramo["hasta"]):
				return "La embestida con rebote sale de la arena"
			largo += (tramo["desde"] as Vector2).distance_to(tramo["hasta"])
		if tramos.size() < 2 or largo > float(datos["distancia"]) + 1.0:
			return "La embestida con rebote no rebota (%d tramos, %.0f px)" % [tramos.size(), largo]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var contexto_saltos: Dictionary = {"centro": arena.get_center(), "objetivo": arena.get_center(), "arena": arena, "rng": rng, "clase": &"rompehielos"}
	var marcas: Dictionary = {}
	var llegadas: Dictionary = {}
	for desc: Dictionary in Emisor.programa(DatosJefes.PATRONES[&"reindexar"], contexto_saltos):
		if desc["tipo"] == &"explosion":
			marcas[desc["salto"]] = float(desc["t0"]) + float(desc["aviso"])
		else:
			llegadas[desc["salto"]] = float(desc["t0"]) + float(desc["aviso"]) + (desc["desde"] as Vector2).distance_to(desc["hasta"]) / float(desc["vel"])
	if marcas.size() != int(DatosJefes.PATRONES[&"reindexar"]["saltos"]):
		return "Faltan saltos"
	for i: int in marcas:
		if absf(float(marcas[i]) - float(llegadas[i])) > 0.02:
			return "El salto %d llega a %.2f s y su marca estalla a %.2f s" % [i, llegadas[i], marcas[i]]
	return ""


## Una reubicación avisa (destino marcado y sonido) y el jefe espera el aviso antes de moverse.
func test_reubica_avisa_antes_de_moverse(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"archivista"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jugador.set_physics_process(false)
	_en_fase(jefe, 3)
	jefe.etapa = Jefe.Etapa.VENTANA
	jefe.set("_restante", 10.0)
	Sonido._fotograma_sfx = -1
	jefe.iniciar_reubica()
	var error: String = ""
	if jefe.reubica_destino == Vector2.INF or jefe.reubica_aviso <= 0.0 or not Sonido.sono_en_este_fotograma():
		error = "La reubicación no avisa"
	var inicio: Vector2 = jefe.global_position
	var espera: int = floori(jefe.reubica_aviso * 60.0) - 1
	for i: int in range(espera):
		await arbol.physics_frame
	if error.is_empty() and jefe.global_position.distance_to(inicio) > 0.5:
		error = "El jefe se movió durante el aviso de la reubicación"
	for i: int in range(120):
		await arbol.physics_frame
	if error.is_empty() and jefe.global_position.distance_to(inicio) < DatosJefes.RADIO:
		error = "El jefe no se reubicó"
	_limpiar(arbol, jefe, jugador)
	return error


## Una reubicación que no puede llegar (un muro en medio) se da por acabada: el jefe vuelve a atacar en vez de quedarse
## esperando para siempre en la ventana.
func test_reubica_atascada_no_congela_al_jefe(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"archivista"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jugador.set_physics_process(false)
	_en_fase(jefe, 3)
	# Jaula cerrada alrededor del jefe: cualquier destino fuera de ella es inalcanzable.
	var centro: Vector2 = jefe.global_position
	var muros: Array[Node] = []
	for rect: Rect2 in [Rect2(centro + Vector2(-40, -40), Vector2(80, 10)), Rect2(centro + Vector2(-40, 30), Vector2(80, 10)),
			Rect2(centro + Vector2(-40, -30), Vector2(10, 60)), Rect2(centro + Vector2(30, -30), Vector2(10, 60))]:
		muros.append(_muro(arbol, rect))
	jefe.etapa = Jefe.Etapa.VENTANA
	jefe.set("_restante", 0.1)
	jefe.reubica_destino = centro + Vector2(200, 0)
	jefe.reubica_aviso = 0.2
	jefe.set("_reubica_tiempo", 0.2 + 200.0 / float(jefe.movimiento()["velocidad_reubica"]) * DatosJefes.REUBICA_HOLGURA)
	var lanzados: int = int(jefe.registro["patrones"])
	var usados: int = 0
	for i: int in range(6 * 60):
		await arbol.physics_frame
		usados = 0
		for veces: int in (jefe.registro.get("usados", {}) as Dictionary).values():
			usados += veces
		if usados > 0:
			break
	var error: String = ""
	if usados == 0 or jefe.reubica_destino != Vector2.INF:
		error = "El jefe se quedó atascado en la reubicación (destino %s, patrones %d)" % [str(jefe.reubica_destino), lanzados]
	_limpiar(arbol, jefe, jugador, muros)
	return error


## El bot se aparta de lado en el aviso de un abanico estrecho apuntado a él (y de una embestida), pero no en el de uno
## ancho (de ese no se sale de lado: busca el hueco entre balas).
func test_bot_se_aparta_de_conos_estrechos(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jugador.set_physics_process(false)
	jefe.set_physics_process(false)
	_en_fase(jefe, 1)
	var fallos: Array[String] = []
	for caso: Array in [[&"aliento", true], [&"conos", true], [&"embestida", true], [&"conos_dos", false], [&"radial", false]]:
		jefe.iniciar_aviso(caso[0])
		var rumbo: Vector2 = jefe.esquiva(jugador.global_position)
		if (rumbo != Vector2.ZERO) != bool(caso[1]):
			fallos.append("%s: %s" % [caso[0], "no se aparta" if caso[1] else "se aparta"])
		elif rumbo != Vector2.ZERO and absf(rumbo.dot(jefe.global_position.direction_to(jugador.global_position))) > 0.1:
			fallos.append("%s: no se aparta de lado" % caso[0])
		jefe.limpiar_patrones()
	var copia: Dictionary = Jefe.datos_patron(&"copia", &"script_kiddie", &"pistola")
	if Jefe.apunta_al_jugador(copia):
		fallos.append("la copia de script_kiddie (abanico ancho) no debe esquivarse de lado")
	_quitar_amenazas(arbol)
	_limpiar(arbol, jefe, jugador)
	return "" if fallos.is_empty() else ", ".join(fallos)


## Tope de ritmo («blindaje»): una lluvia de golpes enormes durante 10 s no quita más que el cupo (TOPE_RESERVA s de
## tope) más el tope por segundo y el exceso a TOPE_EXCESO; los golpes recortados salen marcados (número atenuado, barra
## teñida) y el jefe entra en presión; el suelo de fase sigue mandando (ninguna fase se salta).
func test_tope_de_ritmo_y_blindaje(arbol: SceneTree) -> String:
	var fallos: Array[String] = []
	for id: StringName in DatosJefes.GUIONES:
		var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[id])
		var jugador: Jugador = piezas[0]
		var jefe: Jefe = piezas[1]
		jugador.set_physics_process(false)
		jefe.set_physics_process(false)
		_en_fase(jefe, 3)
		jefe.salud.suelo = 0.0
		var maxima: float = jefe.salud.maxima()
		var ritmo: float = maxima * float(DatosJefes.TOPE_RITMO[id][2])
		if not is_equal_approx(jefe.salud.tope_ritmo, ritmo):
			fallos.append("%s: tope %.1f, esperado %.1f" % [id, jefe.salud.tope_ritmo, ritmo])
		jefe.salud.cupo = jefe.salud.tope_reserva
		var paso: float = 1.0 / 60.0
		var segundos: float = 10.0
		var golpe_grande: float = maxima * 0.004
		var quitado: float = 0.0
		for i: int in range(roundi(segundos / paso)):
			var golpe: Golpe = Golpe.new(golpe_grande)
			var antes: float = jefe.salud.vida
			jefe.salud.recibir(golpe)
			quitado += antes - jefe.salud.vida
			jefe.salud.avanzar(paso)
		var bruto: float = golpe_grande * roundi(segundos / paso)
		var entero: float = ritmo * (segundos + DatosJefes.TOPE_RESERVA)
		var esperado: float = entero + (bruto - entero) * DatosJefes.TOPE_EXCESO
		if quitado > esperado + 1.0 or quitado < entero:
			fallos.append("%s: quitó %.0f de %.0f (tope %.0f)" % [id, quitado, bruto, esperado])
		# Un golpe recortado se marca, enciende el blindaje y la presión (ritmo y daño de sus patrones).
		# Un golpe algo por encima del cupo enciende el blindaje pero no la presión; un exceso grande (más de
		# PRESION_UMBRAL s de tope) enciende la presión (ritmo y daño de sus patrones).
		jefe.salud.cupo = 0.0
		jefe.blindaje = 0.0
		jefe.presion = 0.0
		jefe.set("_exceso", 0.0)
		var ritmo_antes: float = jefe.ritmo()
		jefe.salud.recibir(Golpe.new(ritmo * 0.5))
		if jefe.blindaje <= 0.0 or jefe.presion > 0.0:
			fallos.append("%s: un golpe algo recortado debe encender el blindaje y no la presión" % id)
		jefe.salud.recibir(Golpe.new(ritmo * (DatosJefes.PRESION_UMBRAL + 1.0)))
		if jefe.presion <= 0.0 or jefe.ritmo() >= ritmo_antes:
			fallos.append("%s: un exceso grande no enciende la presión" % id)
		_limpiar(arbol, jefe, jugador)
	# El suelo de fase manda sobre el tope: un golpe enorme en la F1 deja al jefe en el umbral, no por debajo.
	var piezas2: Array = _preparar(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jefe2: Jefe = piezas2[1]
	jefe2.presentacion = 0.0
	jefe2.salud.invulnerable = false
	jefe2.salud.cupo = jefe2.salud.maxima()
	jefe2.salud.recibir(Golpe.new(jefe2.salud.maxima() * 2.0))
	if jefe2.fase != 2 or jefe2.salud.vida < jefe2.salud.maxima() * DatosJefes.UMBRALES[0] - 1.0:
		fallos.append("el suelo de fase no manda con el tope (fase %d, vida %.0f)" % [jefe2.fase, jefe2.salud.vida])
	_limpiar(arbol, jefe2, piezas2[0])
	return "" if fallos.is_empty() else ", ".join(fallos)


## El blindaje se ve: el número de un golpe recortado sale atenuado y la barra del jefe se tiñe (HUD).
func test_blindaje_se_ve(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jugador.set_physics_process(false)
	_en_fase(jefe, 3)
	jefe.salud.cupo = 0.0
	var vistos: Array[Golpe] = []
	jefe.salud.danado.connect(func(_c: float, g: Golpe) -> void: vistos.append(g))
	jefe.salud.recibir(Golpe.new(50.0))
	var error: String = ""
	if vistos.is_empty() or not vistos[0].blindado:
		error = "El golpe recortado no llega marcado a quien pinta el número"
	elif tr("JEFE_BLINDAJE") == "JEFE_BLINDAJE":
		error = "Falta el texto JEFE_BLINDAJE"
	_limpiar(arbol, jefe, jugador)
	return error
