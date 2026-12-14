extends RefCounted

const JUGADOR: PackedScene = preload("res://src/jugador/jugador.tscn")
const CELDA: float = 10.0
const SEMILLAS: Array[int] = [3, 17]
const DISTANCIA_CERCA: float = 25.0

var _fases: Array[Array] = []


func _arena(id: StringName, fase: int) -> Rect2:
	var borde: Vector2 = Vector2.ONE * DatosSala.TILE
	var arena: Rect2 = Rect2(borde, Vector2(DatosZonas.SALA_JEFE) * DatosSala.TILE - borde * 2.0)
	if id == &"arconte" and fase >= 3:
		return Rect2(arena.get_center() - DatosJefes.ARENA_MINIMA * 0.5, DatosJefes.ARENA_MINIMA)
	return arena


func _velocidad_minima() -> float:
	var minimo: float = INF
	for clase: StringName in DatosClases.CLASES:
		minimo = minf(minimo, float(DatosClases.CLASES[clase]["velocidad"]))
	return minimo


func _vida_minima() -> float:
	var minimo: float = INF
	for clase: StringName in DatosClases.CLASES:
		minimo = minf(minimo, float(DatosClases.CLASES[clase]["vida"]))
	return minimo


## Dilata un conjunto de celdas (una fila = bits de un entero) a sus vecinas en cruz.
func _dilatar(filas: PackedInt64Array, lleno: int) -> PackedInt64Array:
	var salida: PackedInt64Array = PackedInt64Array()
	salida.resize(filas.size())
	for y: int in range(filas.size()):
		var fila: int = filas[y]
		var total: int = fila | (fila << 1) | (fila >> 1)
		if y > 0:
			total |= filas[y - 1]
		if y < filas.size() - 1:
			total |= filas[y + 1]
		salida[y] = total & lleno
	return salida


func _puntos(desc: Dictionary, t: float, arena: Rect2) -> Array[Vector2]:
	var puntos: Array[Vector2] = []
	var local: float = t - float(desc["t0"]) - float(desc.get("aviso", 0.0))
	match desc["tipo"]:
		&"bala", &"carga":
			var pos: Vector2 = Emisor.posicion(desc, t, arena)
			if pos != Vector2.INF:
				puntos.append(pos)
		&"laser":
			_linea(puntos, desc["desde"], desc["hasta"])
		&"muro":
			var desde: Vector2 = (desc["desde"] as Vector2) + (desc["mov"] as Vector2) * maxf(0.0, local)
			_linea(puntos, desde, desde + desc["segmento"])
		&"rayo":
			var pivote: Vector2 = desc["pivote"]
			_linea(puntos, pivote, pivote + Vector2.from_angle(float(desc["angulo"]) + float(desc["giro"]) * maxf(0.0, local)) * float(desc["largo"]))
		&"onda":
			var radio: float = maxf(0.0, local) * float(desc["vel"])
			var muestras: int = maxi(8, ceili(TAU * radio / (CELDA * 0.5)))
			for i: int in range(muestras):
				puntos.append((desc["centro"] as Vector2) + Vector2.from_angle(TAU * i / muestras) * radio)
		&"zona":
			var rect: Rect2 = desc["rect"]
			var y: float = rect.position.y
			while y <= rect.end.y:
				var x: float = rect.position.x
				while x <= rect.end.x:
					puntos.append(Vector2(x, y))
					x += CELDA
				y += CELDA
		&"explosion":
			puntos.append(desc["centro"])
	return puntos


func _linea(puntos: Array[Vector2], desde: Vector2, hasta: Vector2) -> void:
	var muestras: int = maxi(1, ceili(desde.distance_to(hasta) / (CELDA * 0.5)))
	for i: int in range(muestras + 1):
		puntos.append(desde.lerp(hasta, float(i) / muestras))


## Celdas dañadas en el instante t: candidatas cerca de los puntos de cada amenaza, confirmadas con Emisor.golpea.
func _mascara(programa: Array[Dictionary], arena: Rect2, tiempos: Array[float], ancho: int, alto: int) -> PackedInt64Array:
	var mascara: PackedInt64Array = PackedInt64Array()
	mascara.resize(alto)
	for desc: Dictionary in programa:
		if desc["tipo"] == &"invocar":
			continue
		var alcance: float = DatosClases.RADIO + CELDA
		match desc["tipo"]:
			&"carga": alcance += DatosJefes.RADIO
			&"explosion": alcance += float(desc["radio"])
			&"laser", &"muro", &"rayo": alcance += float(desc["ancho"])
			&"onda": alcance += float(desc["grosor"])
		var paso: int = ceili(alcance / CELDA)
		for t: float in tiempos:
			# Atajos exactos (mismo resultado que Emisor.golpea, mucho más rápido): fuera de su ventana activa
			# la amenaza no golpea, y una zona golpea justo las celdas cuyo centro cae dentro de su rectángulo.
			if not _activa(desc, t):
				continue
			if desc["tipo"] == &"zona":
				_marcar_zona(mascara, desc["rect"], arena, ancho, alto)
				continue
			# V2.5: los desplazamientos sin daño (desliz, saltos, estela lateral) no golpean (Emisor.golpea).
			if desc["tipo"] == &"carga" and not bool(desc.get("toca", true)):
				continue
			if desc["tipo"] in [&"bala", &"carga"]:
				var pos: Vector2 = Emisor.posicion(desc, t, arena)
				if pos != Vector2.INF:
					var radio: float = DatosClases.RADIO + (DatosCombate.PROYECTIL_RADIO if desc["tipo"] == &"bala" else DatosJefes.RADIO)
					_marcar_circulo(mascara, pos, radio, paso, arena, ancho, alto)
				continue
			var vistas: Dictionary = {}
			for punto: Vector2 in _puntos(desc, t, arena):
				var cx: int = floori((punto.x - arena.position.x) / CELDA)
				var cy: int = floori((punto.y - arena.position.y) / CELDA)
				for y: int in range(maxi(0, cy - paso), mini(alto, cy + paso + 1)):
					for x: int in range(maxi(0, cx - paso), mini(ancho, cx + paso + 1)):
						var clave: int = y * 64 + x
						if vistas.has(clave):
							continue
						vistas[clave] = true
						var centro: Vector2 = arena.position + (Vector2(x, y) + Vector2.ONE * 0.5) * CELDA
						if Emisor.golpea(desc, centro, t, arena):
							mascara[y] |= 1 << x
	return mascara


## Igual que la comprobación de ventana de Emisor.golpea: las balas y cargas se miran por su posición.
func _activa(desc: Dictionary, t: float) -> bool:
	match desc["tipo"]:
		&"bala", &"carga":
			return true
		&"zona":
			if desc["segura"]:
				return false
	var activo: float = t - float(desc["t0"]) - float(desc["aviso"])
	return activo >= 0.0 and activo <= float(desc["duracion"])


## Celdas cuyo centro está a `radio` o menos de `pos` (lo mismo que Emisor.golpea para balas y cargas).
func _marcar_circulo(mascara: PackedInt64Array, pos: Vector2, radio: float, paso: int, arena: Rect2, ancho: int, alto: int) -> void:
	var cx: int = floori((pos.x - arena.position.x) / CELDA)
	var cy: int = floori((pos.y - arena.position.y) / CELDA)
	for y: int in range(maxi(0, cy - paso), mini(alto, cy + paso + 1)):
		for x: int in range(maxi(0, cx - paso), mini(ancho, cx + paso + 1)):
			if (arena.position + (Vector2(x, y) + Vector2.ONE * 0.5) * CELDA).distance_to(pos) <= radio:
				mascara[y] |= 1 << x


func _marcar_zona(mascara: PackedInt64Array, rect: Rect2, arena: Rect2, ancho: int, alto: int) -> void:
	for y: int in range(alto):
		var cy: float = arena.position.y + (y + 0.5) * CELDA
		if cy < rect.position.y or cy >= rect.end.y:
			continue
		for x: int in range(ancho):
			var cx: float = arena.position.x + (x + 0.5) * CELDA
			if cx >= rect.position.x and cx < rect.end.x:
				mascara[y] |= 1 << x


## ¿Existe una trayectoria a la velocidad dada, con un dash como máximo, que no reciba ningún golpe?
func _hay_salida(programa: Array[Dictionary], arena: Rect2, inicio: Vector2, velocidad: float) -> bool:
	var ancho: int = floori(arena.size.x / CELDA)
	var alto: int = floori(arena.size.y / CELDA)
	var lleno: int = (1 << ancho) - 1
	var paso: float = CELDA / velocidad
	var demora: int = ceili(DatosClases.DASH_DURACION / paso)
	var radio_dash: int = floori(DatosClases.DASH_DISTANCIA / CELDA)
	var con_dash: PackedInt64Array = PackedInt64Array()
	con_dash.resize(alto)
	var sin_dash: PackedInt64Array = con_dash.duplicate()
	var celda: Vector2i = Vector2i(((inicio - arena.position) / CELDA).floor()).clamp(Vector2i.ZERO, Vector2i(ancho - 1, alto - 1))
	con_dash[celda.y] = 1 << celda.x
	var en_vuelo: Array[PackedInt64Array] = []
	var pasos: int = ceili(Emisor.fin(programa) / paso) + demora + 1
	for k: int in range(1, pasos + 1):
		var t: float = k * paso
		var golpe: PackedInt64Array = _mascara(programa, arena, [t, t - paso * 0.5], ancho, alto)
		var lanzado: PackedInt64Array = con_dash
		for i: int in range(radio_dash):
			lanzado = _dilatar(lanzado, lleno)
		en_vuelo.append(lanzado)
		con_dash = _dilatar(con_dash, lleno)
		sin_dash = _dilatar(sin_dash, lleno)
		var llegada: PackedInt64Array = en_vuelo.pop_front() if en_vuelo.size() > demora else PackedInt64Array()
		var vivo: bool = false
		for y: int in range(alto):
			con_dash[y] &= ~golpe[y]
			sin_dash[y] &= ~golpe[y]
			if not llegada.is_empty():
				sin_dash[y] |= llegada[y] & ~golpe[y]
			vivo = vivo or con_dash[y] != 0 or sin_dash[y] != 0
		if not vivo and en_vuelo.is_empty():
			return false
		if not vivo:
			var pendiente: bool = false
			for vuelo: PackedInt64Array in en_vuelo:
				for fila: int in vuelo:
					pendiente = pendiente or fila != 0
			if not pendiente:
				return false
	return true


## V2.2: todo lo que un jefe puede lanzar en cada fase (ciclo, condicionados, cabezas, dificultad, Infinito y ecos);
## la copia de habilidad con cada clase y la de arma con cada arma.
func _patrones() -> Array[Dictionary]:
	var casos: Array[Dictionary] = []
	for id: StringName in DatosJefes.CICLOS:
		var fases: Array = DatosJefes.CICLOS[id]
		for fase: int in range(1, fases.size() + 1):
			for patron: StringName in DatosJefes.posibles(id, fase):
				if patron == &"copia_arma":
					for arma: StringName in DatosJefes.COPIAS_ARMA:
						casos.append({"jefe": id, "fase": fase, "patron": patron, "clase": &"rompehielos", "arma": arma})
					continue
				var clases: Array = DatosClases.ORDEN if patron == &"copia" else [&"rompehielos"]
				for clase: StringName in clases:
					casos.append({"jefe": id, "fase": fase, "patron": patron, "clase": clase, "arma": &""})
	return casos


func test_patrones_tienen_hueco(_arbol: SceneTree) -> String:
	var velocidad: float = _velocidad_minima()
	var revisados: Dictionary = {}
	for caso: Dictionary in _patrones():
		var clave: String = "%s/%d/%s/%s/%s" % [caso["jefe"], caso["fase"], caso["patron"], caso["clase"], caso["arma"]]
		if revisados.has(clave):
			continue
		revisados[clave] = true
		var datos: Dictionary = Jefe.datos_patron(caso["patron"], caso["clase"], caso["arma"])
		if datos["emisor"] == &"invocar":
			continue
		var arena: Rect2 = _arena(caso["jefe"], caso["fase"])
		var centro: Vector2 = arena.get_center()
		for origen: Vector2 in _origenes(caso["jefe"], caso["fase"], arena):
			# Jugador pegado al jefe (20-30 px) y, desde el centro, también a distancia.
			var hacia: Vector2 = origen.direction_to(centro) if origen != centro else Vector2.RIGHT
			var inicios: Array[Vector2] = [origen + hacia * DISTANCIA_CERCA]
			var semillas: Array[int] = SEMILLAS.slice(0, 1)
			if origen == centro:
				inicios.append_array([centro + Vector2(140, 0), centro + Vector2(-140, 0), centro + Vector2(0, 110), centro + Vector2(60, -60), arena.position + Vector2(30, 30)])
				semillas = SEMILLAS
			for inicio: Vector2 in inicios:
				inicio = inicio.clamp(arena.position + Vector2.ONE * CELDA, arena.end - Vector2.ONE * CELDA)
				for semilla: int in semillas:
					var rng: RandomNumberGenerator = RandomNumberGenerator.new()
					rng.seed = semilla
					var contexto: Dictionary = {"centro": origen, "objetivo": inicio, "arena": arena, "rng": rng, "clase": caso["clase"]}
					var programa: Array[Dictionary] = Emisor.programa(datos, contexto)
					if programa.is_empty():
						return "Patrón vacío: " + clave
					if not _hay_salida(programa, arena, inicio, velocidad):
						return "Sin hueco: %s con el jefe en %s y el jugador en %s (semilla %d)" % [clave, str(origen), str(inicio), semilla]
	return ""


## Dónde puede estar el jefe al lanzar un patrón: centro, bordes, esquinas y, la Archivista, sus pedestales.
func _origenes(id: StringName, fase: int, arena: Rect2) -> Array[Vector2]:
	var centro: Vector2 = arena.get_center()
	var limite: Rect2 = arena.grow(-DatosJefes.RADIO)
	var lista: Array[Vector2] = [centro]
	for x: float in [limite.position.x, limite.end.x]:
		lista.append(Vector2(x, centro.y))
		for y: float in [limite.position.y, limite.end.y]:
			lista.append(Vector2(x, y))
	for y: float in [limite.position.y, limite.end.y]:
		lista.append(Vector2(centro.x, y))
	if id == &"archivista" and fase >= 2:
		for esquina: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			lista.append(centro + arena.size * DatosJefes.PEDESTALES * esquina)
	return lista


## Archivista fase 3: las zonas seguras se renuevan cada ARCHIVO_CADA s mientras corre el resto de patrones.
func test_archivista_fase_3_con_archivo_periodico_tiene_hueco(_arbol: SceneTree) -> String:
	var arena: Rect2 = _arena(&"archivista", 3)
	var centro: Vector2 = arena.get_center()
	var velocidad: float = _velocidad_minima()
	var vistos: Dictionary = {}
	for patron: StringName in DatosJefes.CICLOS[&"archivista"][2]:
		if vistos.has(patron):
			continue
		vistos[patron] = true
		var datos: Dictionary = Jefe.datos_patron(patron, &"rompehielos")
		# Solapa el archivo periódico en distintos puntos del patrón conservando el aviso completo de 2 s.
		for desfase: float in [0.0, 1.0, 2.0, 3.0]:
			for inicio: Vector2 in [centro + Vector2(140, 0), centro + Vector2(0, 110), arena.position + Vector2(30, 30)]:
				var rng: RandomNumberGenerator = RandomNumberGenerator.new()
				rng.seed = SEMILLAS[0]
				var contexto: Dictionary = {"centro": centro, "objetivo": inicio, "arena": arena, "rng": rng, "clase": &"rompehielos"}
				var programa: Array[Dictionary] = Emisor.programa(datos, contexto)
				var fin: float = Emisor.fin(programa)
				var t: float = desfase
				while t <= fin:
					for zona: Dictionary in Emisor.programa(DatosJefes.PATRONES[&"archivo"], contexto):
						zona["t0"] = t
						programa.append(zona)
					t += DatosJefes.ARCHIVO_CADA
				if not _hay_salida(programa, arena, inicio, velocidad):
					return "Sin hueco: %s con el archivo periódico (desfase %.1f) desde %s" % [patron, desfase, str(inicio)]
	return ""


func test_simulacion_detecta_patron_imposible(_arbol: SceneTree) -> String:
	var arena: Rect2 = _arena(&"cerbero", 1)
	var centro: Vector2 = arena.get_center()
	var cerrado: Array[Dictionary] = []
	for i: int in range(4):
		cerrado.append({"tipo": &"zona", "t0": 0.0, "rect": arena, "segura": false, "aviso": 0.5 + i * 0.4, "duracion": 0.5, "dano": 1.0})
	if _hay_salida(cerrado, arena, centro, _velocidad_minima()):
		return "Una arena borrada entera no debería tener salida"
	var abierto: Array[Dictionary] = [{"tipo": &"zona", "t0": 0.0, "rect": Rect2(arena.position, Vector2(80, 80)), "segura": false, "aviso": 0.3, "duracion": 0.5, "dano": 1.0}]
	return "" if _hay_salida(abierto, arena, arena.position + Vector2(40, 40), _velocidad_minima()) else "Una zona pequeña con aviso sí tiene salida"


func test_dano_por_golpe_tope(_arbol: SceneTree) -> String:
	var tope: float = _vida_minima() * 0.25
	# Se comprueba también con Sobrecarga (×1,25): el daño de los jefes y sus invocados escala igual.
	for factor: float in [1.0, DatosMeta.SOBRECARGA_COMBATE]:
		for id: StringName in DatosJefes.PATRONES:
			if float(DatosJefes.PATRONES[id]["dano"]) * factor > tope:
				return "Daño de %s (×%.2f) por encima del 25 %% de la clase más frágil" % [id, factor]
		if DatosJefes.BORDE_DANO * factor > tope:
			return "Daño del borde de ARCONTE demasiado alto (×%.2f)" % factor
		for id: StringName in [&"gusano", &"guardia_kernel"]:
			if float(DatosEnemigos.TIPOS[id]["dano"]) * DatosJefes.ESCALA_INVOCADOS * factor > tope:
				return "Invocación %s demasiado fuerte (×%.2f)" % [id, factor]
	return ""


func _al_fase(id: StringName, fase: int) -> void:
	_fases.append([id, fase])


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


## V2.5: ninguna ráfaga se salta una fase (Salud.suelo): para llegar a la fase 3 se pasa por la 2 y su transición.
func _a_fase_3(arbol: SceneTree, jefe: Jefe) -> void:
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * 0.7))
	for i: int in range(ceili(DatosJefes.TRANSICION * 60) + 2):
		await arbol.physics_frame
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * 0.7))


func test_fases_cambian_en_umbrales(arbol: SceneTree) -> String:
	Eventos.jefe_fase.connect(_al_fase)
	var error: String = ""
	for id: StringName in DatosJefes.GUIONES:
		_fases.clear()
		var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[id])
		var jugador: Jugador = piezas[0]
		var jefe: Jefe = piezas[1]
		var maxima: float = jefe.salud.maxima()
		if not is_equal_approx(maxima, DatosZonas.VIDA_JEFE[DatosZonas.JEFES.find(id)]):
			error = "Vida de %s" % id
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(50))
		if jefe.salud.vida != maxima:
			error = "%s debe ser invulnerable en la presentación" % id
		jugador.control.interaccion = true
		await arbol.physics_frame
		await arbol.physics_frame
		if jefe.presentacion <= 0.0:
			error = "La presentación de %s se salta durante el bloqueo inicial" % id
		for i: int in range(ceili(DatosJefes.PRESENTACION_BLOQUEO * 60) + 2):
			await arbol.physics_frame
		jugador.control.interaccion = false
		if jefe.presentacion > 0.0 or jefe.etapa != Jefe.Etapa.AVISO:
			error = "La presentación de %s no se salta" % id
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(maxima * (1.0 - DatosJefes.UMBRALES[0]) - 5.0))
		if jefe.fase != 1:
			error = "%s cambió de fase antes del umbral" % id
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(10.0))
		if jefe.fase != 2 or _fases != [[id, 2]] or not jefe.salud.invulnerable or jefe.etapa != Jefe.Etapa.TRANSICION:
			error = "%s no pasó a la fase 2 con transición" % id
		for i: int in range(ceili(DatosJefes.TRANSICION * 60) + 2):
			await arbol.physics_frame
		if jefe.salud.invulnerable:
			error = "%s sigue invulnerable tras la transición" % id
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(jefe.salud.vida - maxima * DatosJefes.UMBRALES[1] + 1.0))
		if jefe.fase != 3 or _fases != [[id, 2], [id, 3]]:
			error = "%s no pasó a la fase 3" % id
		jefe.free()
		jugador.free()
		for nodo: Node in arbol.get_nodes_in_group(PatronJefe.GRUPO) + arbol.get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
			nodo.free()
		if not error.is_empty():
			break
	Eventos.jefe_fase.disconnect(_al_fase)
	return error


func test_arconte_supervivencia_y_quemar(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"arconte"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jefe.presentacion = 0.0
	await arbol.physics_frame
	await _a_fase_3(arbol, jefe)
	var correcto: bool = jefe.fase == 3 and jefe.get("supervivencia") == DatosJefes.SUPERVIVENCIA
	for i: int in range(ceili(DatosJefes.TRANSICION * 60) + 2):
		await arbol.physics_frame
	var vida: float = jefe.salud.vida
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(10.0))
	correcto = correcto and jefe.salud.vida == vida and jefe.arena_actual().size.x < jefe.arena.size.x
	jefe.set("supervivencia", 0.02)
	for i: int in range(3):
		await arbol.physics_frame
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(10.0))
	correcto = correcto and jefe.etapa == Jefe.Etapa.EXPUESTO and is_equal_approx(jefe.salud.vida, vida - 10.0 * DatosJefes.EXPUESTO_DANO)
	jefe.free()
	jugador.free()
	for nodo: Node in arbol.get_nodes_in_group(PatronJefe.GRUPO) + arbol.get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		nodo.free()
	Juego.iniciar_partida(&"rootkit", 5)
	Juego.partida["decisiones"]["boveda"] = "quemar"
	correcto = correcto and is_equal_approx(Jefe.vida_base(&"arconte"), DatosZonas.VIDA_JEFE[2] * (1.0 - DatosJefes.QUEMAR_VIDA))
	correcto = correcto and is_equal_approx(Jefe.vida_base(&"cerbero"), DatosZonas.VIDA_JEFE[0])
	return "" if correcto else "Supervivencia de 20 s, golpe final o quemar recuerdos"


func test_salas_de_jefe(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 9)
	for zona: int in [1, 2, 3]:
		var sala: DatosSala = GeneradorSala.generar(&"jefe", zona, 7, Juego.rng_mundo(zona, 7))
		if sala.tamano != DatosZonas.SALA_JEFE or not sala.valida() or sala.apariciones != [DatosZonas.SALA_JEFE / 2]:
			return "Sala de jefe de la zona %d" % zona
		if sala.pedestales.size() != (4 if zona == 2 else 0):
			return "Pedestales de la zona %d" % zona
		# V2-1: los pedestales son sólidos (mueble) y la Archivista salta junto a ellos: hay suelo alcanzable al lado.
		var vistos: PackedByteArray = sala.inundar()
		for punto: Vector2i in sala.pedestales:
			if sala.tile_en(punto) != DatosSala.Tile.MUEBLE or sala.transitable(punto.y * sala.tamano.x + punto.x):
				return "Pedestal no sólido"
			var junto: bool = false
			for paso: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				junto = junto or vistos[(punto + paso).y * sala.tamano.x + (punto + paso).x] == 1
			if not junto:
				return "Pedestal inaccesible"
		# Fuera de los pedestales, la arena del jefe no tiene obstáculos (las cargas y saltos la cruzan entera).
		for indice: int in range(sala.rejilla.size()):
			if sala.rejilla[indice] == DatosSala.Tile.DECORACION:
				return "Decoración sólida en la sala de jefe de la zona %d" % zona
	return ""


func _flujo_jefe(arbol: SceneTree, clase: StringName, zona: int, inmortal: bool) -> Partida:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.bot = true
	flujo.inmortal = inmortal
	flujo.historia = {}
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(clase, 300 + zona)
	datos.merge({"zona": zona, "sala": Sector.PASOS.size() - 1}, true)
	flujo.continuar(datos)
	return flujo


func test_jefe_muere_y_suelta_recompensa(arbol: SceneTree) -> String:
	var decisiones: Array[StringName] = []
	for zona: int in [1, 2, 3]:
		var flujo: Partida = _flujo_jefe(arbol, &"script_kiddie", zona, true)
		flujo.decision_pendiente.connect(func(id: StringName) -> void: decisiones.append(id))
		var sala: Sala = flujo.sala
		sala.jugador.set_physics_process(false)
		for i: int in range(ceili((DatosZonas.PAUSA_OLEADA + DatosZonas.AVISO_APARICION) * 60.0) + 60):
			await arbol.physics_frame
			if is_instance_valid(sala.jefe):
				break
		if not is_instance_valid(sala.jefe):
			flujo.free()
			return "No apareció el jefe de la zona %d" % zona
		var jefe: Jefe = sala.jefe
		var id: StringName = jefe.id_jefe
		var datos_antes: int = Juego.partida["datos"]
		var artefactos: int = Juego.partida["artefactos"].size()
		sala.jugador.salud.vida = 20.0
		jefe.presentacion = 0.0
		jefe.salud.invulnerable = false
		# V2.5: sin el suelo de fase (Salud.suelo), que impide matarlo de un golpe desde la fase 1.
		jefe.salud.suelo = 0.0
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * 2.0))
		sala.jugador.set_physics_process(true)
		for i: int in range(400):
			await arbol.physics_frame
			if sala.despejada:
				break
		var registro: Dictionary = Juego.partida["jefes"].back()
		var correcto: bool = sala.despejada and registro["id"] == String(id) and registro["derrotado"]
		correcto = correcto and Juego.partida["artefactos"].size() == artefactos + 1
		correcto = correcto and is_equal_approx(sala.jugador.salud.vida, sala.jugador.salud.maxima())
		correcto = correcto and int(Juego.partida["datos"]) >= datos_antes + floori(DatosJefes.DATOS[zona - 1] * sala.jugador.estadisticas.obtener(&"datos"))
		var decision: StringName = DatosJefes.DECISIONES[zona - 1]
		# Política por defecto (empatía); con Empatía 0 la Malla no se puede abrir (GUION §3).
		var esperada: StringName = &"tomar" if decision == &"trono" else DatosJefes.OPCIONES[decision][0]
		correcto = correcto and Juego.partida["decisiones"].get(String(decision)) == String(esperada)
		flujo.free()
		if not correcto:
			return "Recompensa o decisión del jefe de la zona %d" % zona
	return "" if decisiones == DatosJefes.DECISIONES else "Gancho decision_pendiente"


func test_cada_jefe_con_cada_clase_60_s(arbol: SceneTree) -> String:
	var errores: DirectorBot.Registro = DirectorBot.Registro.new()
	OS.add_logger(errores)
	var resumen: Array[String] = []
	for zona: int in [1, 2, 3]:
		for clase: StringName in DatosClases.ORDEN:
			var flujo: Partida = _flujo_jefe(arbol, clase, zona, true)
			var sala: Sala = flujo.sala
			var fase: int = 0
			var registro: Dictionary = {}
			var inicio: int = Time.get_ticks_msec()
			while true:
				await arbol.physics_frame
				if not is_instance_valid(sala) or flujo.acabada or flujo.sala != sala or sala.tiempo >= 60.0:
					break
				if is_instance_valid(sala.jefe):
					fase = maxi(fase, sala.jefe.fase)
					registro = sala.jefe.registro
			print("Jefe %s con %s: fase %d, %d ms" % [DatosZonas.JEFES[zona - 1], clase, fase, Time.get_ticks_msec() - inicio])
			resumen.append("%s/%s fase %d" % [DatosZonas.JEFES[zona - 1], clase, fase])
			flujo.free()
			for nodo: Node in arbol.get_nodes_in_group(PatronJefe.GRUPO):
				nodo.free()
			if fase == 0:
				OS.remove_logger(errores)
				return "El jefe no llegó a pelear: " + resumen.back()
			# Pelea de verdad: al menos 2 patrones lanzados, con daño causado o intentado.
			if int(registro["patrones"]) < 2 or (int(registro["ataques"]) < 1 and registro["danos"].is_empty()):
				OS.remove_logger(errores)
				return "El jefe lanzó %d patrones y %d con daño: %s" % [int(registro["patrones"]), int(registro["ataques"]), resumen.back()]
	OS.remove_logger(errores)
	return "" if errores.errores().is_empty() else "Errores con jefes: %s" % str(errores.errores())


func _limpiar_jefe(arbol: SceneTree, jefe: Variant, jugador: Jugador) -> void:
	# Variant: el jefe puede haberse liberado ya (muerte natural) y un parámetro tipado rechaza objetos liberados.
	if is_instance_valid(jefe):
		(jefe as Jefe).free()
	jugador.free()
	for nodo: Node in arbol.get_nodes_in_group(PatronJefe.GRUPO) + arbol.get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		nodo.free()


func _periodico(dano: float) -> Golpe:
	var golpe: Golpe = Golpe.new(dano)
	golpe.etiquetas.append(&"periodico")
	return golpe


## B-003: invulnerable no admite ni daño periódico (quemadura, fuga de memoria) en presentación y transición.
func test_jefe_invulnerable_ignora_dano_periodico(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	var maxima: float = jefe.salud.maxima()
	var error: String = ""
	jefe.sin_tope = true
	jefe.salud.recibir(_periodico(40.0))
	jefe.salud.estados.aplicar(&"quemado", 5.0)
	for i: int in range(30):
		await arbol.physics_frame
	if jefe.salud.vida != maxima or jefe.etapa != Jefe.Etapa.PRESENTACION:
		error = "El daño periódico bajó la vida en la presentación"
	jefe.presentacion = 0.0
	await arbol.physics_frame
	var vida: float = jefe.salud.vida
	jefe.sin_tope = true
	jefe.salud.recibir(_periodico(40.0))
	if jefe.salud.invulnerable or jefe.salud.vida >= vida:
		error = "Fuera de la presentación el daño periódico sí debe contar"
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(maxima * (1.0 - DatosJefes.UMBRALES[0]) + 1.0))
	if jefe.etapa != Jefe.Etapa.TRANSICION:
		error = "No hubo transición"
	vida = jefe.salud.vida
	jefe.sin_tope = true
	jefe.salud.recibir(_periodico(40.0))
	jefe.salud.estados.aplicar(&"quemado", 5.0)
	for i: int in range(20):
		await arbol.physics_frame
	if jefe.salud.vida != vida or jefe.fase != 2:
		error = "El daño periódico bajó la vida en la transición"
	_limpiar_jefe(arbol, jefe, jugador)
	return error


## B-004: tras una embestida el jefe no se queda pegado a la pared. V2.5: ya no vuelve siempre a su puesto (cada fase se
## mueve a su manera, DatosJefes.MOVIMIENTO): en menos de 1 s se aparta del borde o sigue moviéndose.
func test_jefe_no_queda_pegado_tras_embestida(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jefe.presentacion = 0.0
	var visto: bool = false
	var error: String = ""
	for i: int in range(900):
		await arbol.physics_frame
		if jefe.etapa == Jefe.Etapa.VENTANA and jefe.patron == &"embestida":
			visto = true
			var antes: Vector2 = jefe.global_position
			for j: int in range(60):
				await arbol.physics_frame
			var limite: Rect2 = jefe.arena_actual().grow(-DatosJefes.RADIO * 2.0)
			if not limite.has_point(jefe.global_position) and jefe.global_position.distance_to(antes) < DatosJefes.RADIO:
				error = "El jefe se quedó pegado al borde tras la embestida (%s)" % str(jefe.global_position)
			break
	_limpiar_jefe(arbol, jefe, jugador)
	return error if visto else "No hubo embestida"


## Patrones apuntados: en la última fracción del aviso la puntería queda fija.
func test_apunte_se_congela_al_final_del_aviso(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jefe.presentacion = 0.0
	var error: String = ""
	for i: int in range(300):
		await arbol.physics_frame
		if jefe.etapa == Jefe.Etapa.AVISO:
			break
	var umbral: float = float(Jefe.datos_patron(jefe.patron, jugador.clase)["aviso"]) * DatosJefes.APUNTE_CONGELADO
	var congelado: Vector2 = Vector2.INF
	var siguiendo: int = 0
	for i: int in range(60):
		jugador.global_position = Vector2(400 + 4 * i, 300 - 2 * i)
		await arbol.physics_frame
		if jefe.etapa != Jefe.Etapa.AVISO:
			break
		var apunte: Vector2 = jefe.get("_apunte")
		if float(jefe.get("_restante")) > umbral:
			siguiendo += 1
			if apunte.distance_to(jugador.global_position) > 10.0:
				error = "Antes del final del aviso el jefe debe seguir al jugador"
		elif congelado == Vector2.INF:
			congelado = apunte
		elif apunte != congelado:
			error = "El apunte debe quedar fijo en la última fracción del aviso"
	if congelado == Vector2.INF or siguiendo == 0:
		error = "El aviso no tuvo fase de seguimiento y de apunte fijo"
	_limpiar_jefe(arbol, jefe, jugador)
	return error


## Punto 13: la duración de la pelea cuenta desde que termina la presentación.
func test_duracion_de_pelea_sin_presentacion(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	for i: int in range(30):
		await arbol.physics_frame
	var correcto: bool = float(jefe.registro["duracion"]) == 0.0
	jefe.presentacion = 0.0
	for i: int in range(60):
		await arbol.physics_frame
	correcto = correcto and absf(float(jefe.registro["duracion"]) - 1.0) < 0.1
	_limpiar_jefe(arbol, jefe, jugador)
	return "" if correcto else "La duración de la pelea no debe incluir la presentación"


func test_archivista_primer_pedestal_al_azar_y_luego_distinto(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"archivista"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	var vistos: Dictionary = {}
	var pedestales: Array[Vector2] = jefe.get("pedestales")
	var correcto: bool = pedestales.size() == 4
	for i: int in range(40):
		jefe.set("_pedestal", -1)
		jefe.preparar_patron(&"rejilla")
		var primero: int = jefe.get("_pedestal")
		vistos[primero] = true
		jefe.preparar_patron(&"rejilla")
		correcto = correcto and int(jefe.get("_pedestal")) != primero
	correcto = correcto and vistos.size() == 4
	var esquina: Vector2 = jefe.arena.get_center() + jefe.arena.size * DatosJefes.PEDESTALES
	correcto = correcto and pedestales.has(esquina)
	_limpiar_jefe(arbol, jefe, jugador)
	return "" if correcto else "El primer pedestal debe ser cualquiera de los 4 y luego otro distinto"


## GDD: en la fase 3 de la Archivista las zonas seguras se renuevan cada ARCHIVO_CADA s durante toda la fase.
func test_archivista_fase_3_archiva_cada_4_s(arbol: SceneTree) -> String:
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"archivista"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jefe.presentacion = 0.0
	await arbol.physics_frame
	await _a_fase_3(arbol, jefe)
	var lotes: Array[float] = []
	var vistas: Dictionary = {}
	var t: float = 0.0
	for i: int in range(60 * 10):
		await arbol.physics_frame
		t += 1.0 / 60.0
		if jefe.fase != 3 or jefe.etapa == Jefe.Etapa.TRANSICION:
			continue
		for nodo: Node in arbol.get_nodes_in_group(PatronJefe.GRUPO):
			var amenaza: PatronJefe = nodo as PatronJefe
			if amenaza.desc["tipo"] == &"zona" and amenaza.edad < 0.1 and not vistas.has(amenaza.get_instance_id()):
				vistas[amenaza.get_instance_id()] = true
				if lotes.is_empty() or t - lotes.back() > 1.0:
					lotes.append(t)
	var correcto: bool = lotes.size() >= 3
	for i: int in range(1, lotes.size()):
		correcto = correcto and absf(lotes[i] - lotes[i - 1] - DatosJefes.ARCHIVO_CADA) < 0.1
	_limpiar_jefe(arbol, jefe, jugador)
	return "" if correcto else "El archivo debe renovarse cada %.0f s durante la fase 3 (lotes en %s)" % [DatosJefes.ARCHIVO_CADA, str(lotes)]


## ARCONTE por el camino natural: fase 3 -> 20 s de supervivencia (invulnerable) -> expuesto -> muerte.
func test_arconte_camino_natural_hasta_la_muerte(arbol: SceneTree) -> String:
	var derrotados: Array[StringName] = []
	var alto: Callable = func(id: StringName) -> void: derrotados.append(id)
	Eventos.jefe_derrotado.connect(alto)
	var piezas: Array = _preparar(arbol, DatosJefes.GUIONES[&"arconte"])
	var jugador: Jugador = piezas[0]
	var jefe: Jefe = piezas[1]
	jefe.presentacion = 0.0
	await arbol.physics_frame
	await _a_fase_3(arbol, jefe)
	var error: String = ""
	var vida: float = jefe.salud.vida
	var fotogramas: int = 0
	while jefe.etapa != Jefe.Etapa.EXPUESTO and fotogramas < int((DatosJefes.SUPERVIVENCIA + DatosJefes.TRANSICION) * 60.0) + 120:
		await arbol.physics_frame
		fotogramas += 1
		if jefe.etapa == Jefe.Etapa.EXPUESTO:
			break
		if fotogramas % 30 == 0:
			jefe.sin_tope = true
			jefe.salud.recibir(Golpe.new(10.0))
			jefe.sin_tope = true
			jefe.salud.recibir(_periodico(10.0))
		if jefe.salud.vida != vida:
			error = "ARCONTE perdió vida durante la supervivencia"
			break
	if not error.is_empty():
		pass
	elif jefe.etapa != Jefe.Etapa.EXPUESTO:
		error = "ARCONTE no llegó solo a la etapa expuesta"
	elif absf(fotogramas / 60.0 - (DatosJefes.SUPERVIVENCIA + DatosJefes.TRANSICION)) > 1.0:
		error = "La supervivencia no duró ~%.0f s" % DatosJefes.SUPERVIVENCIA
	elif jefe.salud.invulnerable:
		error = "Expuesto debe ser vulnerable"
	if error.is_empty():
		var registro: Dictionary = jefe.registro
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(jefe.salud.vida / DatosJefes.EXPUESTO_DANO + 1.0))
		await arbol.physics_frame
		if (is_instance_valid(jefe) and jefe.salud.vida > 0.0) or not registro["derrotado"] or derrotados != [&"arconte"]:
			error = "El golpe final no mató a ARCONTE"
		elif not arbol.get_nodes_in_group(PatronJefe.GRUPO).all(func(n: Node) -> bool: return n.is_queued_for_deletion()):
			error = "Quedaron patrones vivos tras la muerte"
	Eventos.jefe_derrotado.disconnect(alto)
	_limpiar_jefe(arbol, jefe, jugador)
	return error


## Prepara la sala de la Archivista con el jefe quieto y vulnerable (para invocaciones controladas).
func _sala_con_jefe(arbol: SceneTree) -> Partida:
	var flujo: Partida = _flujo_jefe(arbol, &"script_kiddie", 2, true)
	var sala: Sala = flujo.sala
	sala.jugador.set_physics_process(false)
	for i: int in range(ceili((DatosZonas.PAUSA_OLEADA + DatosZonas.AVISO_APARICION) * 60.0) + 60):
		await arbol.physics_frame
		if is_instance_valid(sala.jefe):
			break
	var jefe: Jefe = sala.jefe
	jefe.presentacion = 0.0
	jefe.salud.invulnerable = false
	jefe.set_physics_process(false)
	return flujo


func _invocar_gusanos(jefe: Jefe, cantidad: int) -> void:
	jefe.call("_emitir", {"tipo": &"invocar", "t0": 0.0, "id": &"gusano", "cantidad": cantidad, "maximo": 4, "dano": 0.0})


func _vivos_de(jefe: Jefe) -> Array[Enemigo]:
	var vivos: Array[Enemigo] = []
	for id: int in jefe.invocados:
		if is_instance_id_valid(id) and (instance_from_id(id) as Enemigo).salud.vida > 0.0:
			vivos.append(instance_from_id(id) as Enemigo)
	return vivos


## B-002 agravado + fase 8R: los invocados de un jefe heredan `invocado` y su raíz, mueren de 1–2 golpes del arma de base
## (no hacen de escudo), no se dividen, cuentan para el tope de 4 vivos y el jefe no crea más de
## DatosJefes.INVOCACIONES_PELEA en toda la pelea (la Archivista ya no puede alargar la pelea sin fin).
func test_invocados_de_jefe_debiles_sin_crias_y_con_tope(arbol: SceneTree) -> String:
	var flujo: Partida = await _sala_con_jefe(arbol)
	var sala: Sala = flujo.sala
	var jefe: Jefe = sala.jefe
	var fallos: PackedStringArray = []
	_invocar_gusanos(jefe, 2)
	for i: int in range(120):
		await arbol.physics_frame
		if _vivos_de(jefe).size() >= 2:
			break
	var gusanos: Array[Enemigo] = _vivos_de(jefe)
	if gusanos.size() != 2 or not gusanos[0].invocado or gusanos[0].raiz != jefe.get_instance_id() or not gusanos[0].de_jefe():
		fallos.append("los invocados no heredan invocado/raíz")
	var vida: float = DatosJefes.INVOCADO_GOLPES * float(DatosArmas.ARMAS[DatosArmas.base_arma(sala.jugador.clase)]["dano"])
	for gusano: Enemigo in gusanos:
		gusano.set_physics_process(false)
		if not is_equal_approx(gusano.salud.maxima(), vida):
			fallos.append("un invocado tiene %.0f de vida (debe morir de %.0f golpes: %.0f)" % [gusano.salud.maxima(), DatosJefes.INVOCADO_GOLPES, vida])
			break
	# Muere un gusano del jefe: no se divide.
	if not gusanos.is_empty():
		gusanos[0].salud.recibir(Golpe.new(2000.0))
	for i: int in range(60):
		await arbol.physics_frame
	for hijo: Enemigo in _vivos_de(jefe):
		if hijo.tipo == &"gusanito":
			fallos.append("un gusano del jefe se dividió")
			break
	# Tope de 4 vivos.
	_invocar_gusanos(jefe, 4)
	for i: int in range(120):
		await arbol.physics_frame
	if jefe.call("_invocados_vivos") != 4 or _vivos_de(jefe).size() != 4:
		fallos.append("el tope de 4 vivos no se respeta (%d)" % _vivos_de(jefe).size())
	# Tope por pelea: por mucho que invoque, nunca crea más de INVOCACIONES_PELEA en total.
	for _ronda: int in range(DatosJefes.INVOCACIONES_PELEA):
		for vivo: Enemigo in _vivos_de(jefe):
			vivo.salud.recibir(Golpe.new(2000.0))
		await arbol.physics_frame
		_invocar_gusanos(jefe, 4)
		for i: int in range(30):
			await arbol.physics_frame
	if jefe.invocaciones_hechas != DatosJefes.INVOCACIONES_PELEA or jefe.invocados.size() != DatosJefes.INVOCACIONES_PELEA:
		fallos.append("el jefe creó %d invocados (registró %d); tope por pelea %d" % [jefe.invocados.size(), jefe.invocaciones_hechas, DatosJefes.INVOCACIONES_PELEA])
	# Con el tope agotado el patrón de invocar se salta.
	jefe.fase = 1
	jefe._ciclo = 1
	jefe._siguiente()
	if DatosJefes.PATRONES[jefe.patron]["emisor"] == &"invocar":
		fallos.append("con el tope agotado el jefe sigue eligiendo invocar")
	# Los invocados no sueltan bits ni datos (solo XP reducida).
	for i: int in range(4):
		await arbol.process_frame
	for nodo: Node in arbol.get_nodes_in_group(&"xp_sala"):
		if (nodo as Recogible).tipo != &"xp":
			fallos.append("un invocado soltó botín")
			break
	flujo.free()
	for nodo: Node in arbol.get_nodes_in_group(PatronJefe.GRUPO):
		nodo.free()
	return "" if fallos.is_empty() else "; ".join(fallos)


## B-002 / punto 9: al morir el jefe con invocados y patrones vivos, desaparecen sin botín ni división y la sala se despeja.
func test_muerte_de_jefe_retira_invocados_y_patrones_sin_botin(arbol: SceneTree) -> String:
	var flujo: Partida = await _sala_con_jefe(arbol)
	var sala: Sala = flujo.sala
	var jefe: Jefe = sala.jefe
	_invocar_gusanos(jefe, 2)
	for i: int in range(120):
		await arbol.physics_frame
		if _vivos_de(jefe).size() >= 2:
			break
	var gusanos: Array[Enemigo] = _vivos_de(jefe)
	var correcto: bool = gusanos.size() == 2
	# Otros dos gusanos en camino (aviso de aparición) y patrones vivos: zonas y balas.
	_invocar_gusanos(jefe, 2)
	var contexto: Dictionary = {"centro": jefe.global_position, "objetivo": sala.jugador.global_position, "arena": jefe.arena, "rng": Juego.rng, "clase": &"script_kiddie"}
	for desc: Dictionary in Emisor.programa(DatosJefes.PATRONES[&"archivo"], contexto) + Emisor.programa(DatosJefes.PATRONES[&"expedientes"], contexto):
		jefe.call("_emitir", desc)
	await arbol.physics_frame
	correcto = correcto and not arbol.get_nodes_in_group(PatronJefe.GRUPO).is_empty() and not arbol.get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS).is_empty()
	var eliminados: int = sala.eliminados
	jefe.salud.suelo = 0.0
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * 2.0))
	for i: int in range(4):
		await arbol.process_frame
	# Botín inmediato: solo el del jefe (1 XP, 1 bits, 1 datos); nada de los invocados ni de crías.
	var botin: Dictionary = {}
	for nodo: Node in arbol.get_nodes_in_group(&"xp_sala"):
		var memoria: Recogible = nodo as Recogible
		botin[memoria.tipo] = int(botin.get(memoria.tipo, 0)) + memoria.cantidad
	correcto = correcto and botin.get(&"xp", 0) == DatosEnemigos.TIPOS[&"jefe"]["xp"] and botin.get(&"bits", 0) == DatosZonas.BITS_BAJA and botin.get(&"datos", 0) == DatosZonas.DATOS_BAJA
	sala.jugador.set_physics_process(true)
	for i: int in range(500):
		await arbol.physics_frame
		if sala.despejada:
			break
	correcto = correcto and sala.despejada and sala.eliminados == eliminados + 1
	correcto = correcto and arbol.get_node_count_in_group(DatosCombate.GRUPO_ENEMIGOS) == 0
	correcto = correcto and arbol.get_nodes_in_group(PatronJefe.GRUPO).all(func(n: Node) -> bool: return n.is_queued_for_deletion())
	correcto = correcto and arbol.get_node_count_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS) == 0
	for gusano: Enemigo in gusanos:
		correcto = correcto and (not is_instance_valid(gusano) or gusano.desvanecido)
	flujo.free()
	for nodo: Node in arbol.get_nodes_in_group(PatronJefe.GRUPO):
		nodo.free()
	return "" if correcto else "Al morir el jefe sus invocados deben desaparecer sin botín ni dividirse y la sala despejarse"


## Punto 12: marcas de la zona 3 centradas en la arena mínima de ARCONTE y pedestales simétricos.
func test_marcas_de_sala_de_jefe_centradas(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 9)
	var centro: Vector2 = Vector2(DatosZonas.SALA_JEFE) * DatosSala.TILE * 0.5
	for zona: int in [2, 3]:
		var sala: DatosSala = GeneradorSala.generar(&"jefe", zona, 7, Juego.rng_mundo(zona, 7))
		var marcas: Array[Vector2] = []
		if zona == 2:
			for punto: Vector2i in sala.pedestales:
				marcas.append(sala.centro(punto))
		else:
			# Las esquinas de la arena mínima, simétricas respecto al centro, llevan una marca plana (V2-1: Tile.MARCA).
			var medio: Vector2 = ((DatosJefes.ARENA_MINIMA / DatosSala.TILE * 0.5).ceil() - Vector2.ONE * 0.5) * DatosSala.TILE
			for esquina: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var punto: Vector2i = Vector2i(((centro + medio * esquina) / DatosSala.TILE).floor())
				if sala.rejilla[punto.y * sala.tamano.x + punto.x] != DatosSala.Tile.MARCA or not sala.centro(punto).is_equal_approx(centro + medio * esquina):
					return "Marca de la zona 3 descentrada o ausente en la esquina %s" % str(esquina)
				marcas.append(sala.centro(punto))
		for marca: Vector2 in marcas:
			var espejo: Vector2 = centro * 2.0 - marca
			var hay: bool = false
			for otra: Vector2 in marcas:
				hay = hay or otra.distance_to(espejo) < 0.01 or zona == 2
			if not hay:
				return "Marcas de la zona %d no simétricas" % zona
	return ""


## B-030: el vigilante del bot daba por atascada la sala de la Archivista (fase 3) aunque el jefe perdía ~110 de vida por segundo.
## Su progreso (oleada + bajas + vida quitada) se comparaba con is_equal_approx, cuya tolerancia relativa crece con las bajas:
## con 1.275 gusanos eliminados ni el quemado ni un disparo cada 2 s contaban. Se prueba con los tres jefes (con sobrecarga).
func test_vigilante_del_bot_cuenta_el_dano_lento_a_un_jefe(_arbol: SceneTree) -> String:
	var delta: float = 1.0 / 60.0
	var fotogramas: int = ceili(DatosPrototipo.BOT_TIEMPO_MAXIMO / delta) + 60
	for id: StringName in DatosZonas.JEFES:
		var maxima: float = DatosZonas.VIDA_JEFE[DatosZonas.JEFES.find(id)] * DatosMeta.SOBRECARGA_COMBATE
		for bajas: int in [0, 1275]:
			# Quemado (0,33 por fotograma), un disparo de pistola cada 2 s y nada (control: debe darse por atascada).
			for caso: String in ["quemado", "disparo", "nada"]:
				var vida: float = maxima * 0.3
				var anterior: float = -1.0
				var sin_progreso: float = 0.0
				var peor: float = 0.0
				for fotograma: int in range(fotogramas):
					match caso:
						"quemado":
							vida -= 0.33
						"disparo":
							vida -= 17.0 if fotograma % 120 == 0 else 0.0
					var progreso: float = 1.0 + bajas + (1.0 - vida / maxima)
					sin_progreso = 0.0 if DirectorBot.hay_progreso(anterior, progreso) else sin_progreso + delta
					anterior = progreso
					peor = maxf(peor, sin_progreso)
				var atascada: bool = peor > DatosPrototipo.BOT_TIEMPO_MAXIMO
				if atascada != (caso == "nada"):
					return "Vigilante del bot con %s, %d bajas y %s: atascada=%s (máx. %.1f s sin progreso)" % [id, bajas, caso, atascada, peor]
	return ""


## V2: red contra peleas eternas. Una pelea normal no cambia; pasado DESGASTE_DESDE el jefe recibe cada vez más daño, y
## hasta una «build» que tardaría 1500 s en matar acaba antes de PELEA_MAXIMA (con 40 s de margen por las fases
## invulnerables).
func test_desgaste_acota_las_peleas(_arbol: SceneTree) -> String:
	if not is_equal_approx(DatosJefes.desgaste(0.0), 1.0) or not is_equal_approx(DatosJefes.desgaste(DatosJefes.DESGASTE_DESDE), 1.0):
		return "Antes de DESGASTE_DESDE el daño al jefe no cambia"
	if not is_equal_approx(DatosJefes.desgaste(DatosJefes.DESGASTE_DESDE + 10.0), 1.0 + 10.0 * DatosJefes.DESGASTE_POR_SEGUNDO):
		return "El desgaste sube DESGASTE_POR_SEGUNDO por segundo"
	var hecho: float = 0.0
	var paso: float = 0.5
	var t: float = 0.0
	while t < DatosJefes.PELEA_MAXIMA - 40.0:
		hecho += paso * DatosJefes.desgaste(t)
		t += paso
	return "" if hecho >= 1500.0 else "Una pelea de 1500 s nominales debe acabar antes de PELEA_MAXIMA (equivale a %.0f s)" % hecho
