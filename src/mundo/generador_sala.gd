class_name GeneradorSala
extends RefCounted

static func generar(tipo: StringName, zona: int, dificultad: int, rng: RandomNumberGenerator, tercera: bool = false, intentos: int = DatosZonas.INTENTOS) -> DatosSala:
	if tipo == &"jefe":
		return sala_jefe(zona, rng, tercera)
	# V2-5: la arena del modo Infinito.
	if tipo == &"arena":
		return sala_arena(zona, rng, intentos)
	for intento: int in range(intentos):
		var tamano: Vector2i = Vector2i(rng.randi_range(DatosZonas.SALA_MINIMA.x, DatosZonas.SALA_MAXIMA.x), rng.randi_range(DatosZonas.SALA_MINIMA.y, DatosZonas.SALA_MAXIMA.y))
		var arquetipo: int = rng.randi_range(0, DatosZonas.ARQUETIPOS - 1)
		if tipo == &"jefe":
			tamano = DatosZonas.SALA_JEFE
			arquetipo = -1
		elif tipo in DatosMapa.TRANQUILAS:
			tamano = DatosZonas.SALA_MINIMA
			arquetipo = -1
		var sala: DatosSala = _dibujar(tamano, arquetipo, rng, tercera, DatosZonas.peligros(zona, dificultad))
		if sala.valida():
			if tipo in [&"combate", &"elite", &"desafio"] and rng.randf() < DatosSecretos.PROB_GRIETA:
				tallar_oculta(sala, rng.randi_range(0, 1))
			return sala
		rng.seed = rng.randi()
	# Sala abierta sin obstáculos: siempre es válida; si no lo fuese, es un fallo del generador.
	var respaldo: DatosSala = _dibujar(DatosZonas.SALA_MINIMA, -1, rng, tercera)
	if not respaldo.valida():
		push_error("La sala de respaldo del generador es inválida.")
	return respaldo


## Sala de jefe fija de 40×26: el jefe aparece en el centro. Zona 2: cuatro pedestales de la Archivista.
## Zona 3: marcas centradas en las esquinas de la arena mínima de Arconte (simétricas respecto a su centro).
static func sala_jefe(zona: int, rng: RandomNumberGenerator, tercera: bool = false) -> DatosSala:
	var sala: DatosSala = _dibujar(DatosZonas.SALA_JEFE, -1, rng, tercera)
	var centro: Vector2i = DatosZonas.SALA_JEFE / 2
	sala.apariciones.assign([centro])
	sala.poner(centro, DatosSala.Tile.SUELO)
	# V2-1: los jefes cargan y saltan por toda la arena: su decoración es plana (marcas), no obstáculo.
	for indice: int in range(sala.rejilla.size()):
		if sala.rejilla[indice] == DatosSala.Tile.DECORACION:
			sala.rejilla[indice] = DatosSala.Tile.MARCA
	var interior: Vector2 = Vector2(DatosZonas.SALA_JEFE - Vector2i(2, 2))
	if zona == 2:
		# Los pedestales sí son sólidos (mueble: el sprite lo pone la sala); la Archivista salta junto a ellos.
		for esquina: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var punto: Vector2i = centro + Vector2i((interior * DatosJefes.PEDESTALES * esquina).round())
			sala.pedestales.append(punto)
			sala.poner(punto, DatosSala.Tile.MUEBLE)
			for paso: Vector2i in DatosSala.VECINOS_8:
				if sala.tile_en(punto + paso) == DatosSala.Tile.MARCA:
					sala.poner(punto + paso, DatosSala.Tile.SUELO)
	elif zona == 3:
		# El centro de la arena es la esquina común de cuatro casillas: las marcas van en las casillas
		# simétricas a ambos lados (centro - medio y centro + medio - 1).
		var medio: Vector2i = Vector2i((DatosJefes.ARENA_MINIMA / DatosSala.TILE * 0.5).ceil())
		for esquina: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			sala.poner(centro - medio + esquina * (medio * 2 - Vector2i.ONE), DatosSala.Tile.MARCA)
	if not sala.valida():
		push_error("La sala de jefe de la zona %d es inválida." % zona)
	return sala


## V2-5: arena del Infinito: 44×28 con cobertura (arquetipos de DatosArcade), más decoración, peligros de su zona
## (cambian con la zona cada 10 oleadas) y apariciones también a media pared. Sin grieta ni secretos.
static func sala_arena(zona: int, rng: RandomNumberGenerator, intentos: int = DatosZonas.INTENTOS) -> DatosSala:
	for _intento: int in range(intentos):
		var arquetipo: int = DatosArcade.ARENA_ARQUETIPOS[rng.randi_range(0, DatosArcade.ARENA_ARQUETIPOS.size() - 1)]
		var sala: DatosSala = _dibujar(DatosArcade.ARENA_TAMANO, arquetipo, rng, false, DatosArcade.ARENA_PELIGROS + zona - 1)
		# El centro (la arena mínima de la fase 3 de ARCONTE) queda libre: sin muros ni peligros que la partan.
		sala.pintar(zona_central(sala), DatosSala.Tile.SUELO)
		for fraccion: Vector2 in DatosArcade.ARENA_APARICIONES:
			var punto: Vector2i = Vector2i((Vector2(sala.tamano) * fraccion).floor())
			if sala.tile_en(punto) in [DatosSala.Tile.SUELO, DatosSala.Tile.PELIGRO, DatosSala.Tile.DECORACION]:
				sala.poner(punto, DatosSala.Tile.SUELO)
				sala.apariciones.append(punto)
		var extras_arena: Array[Vector2i] = []
		extras_arena.assign(sala.puntos_clave())
		extras_arena.append(sala.tamano / 2)
		for _extra: int in range(DatosArcade.ARENA_DECORACIONES - DatosZonas.DECORACIONES):
			var punto: Vector2i = Vector2i(rng.randi_range(2, sala.tamano.x - 3), rng.randi_range(2, sala.tamano.y - 3))
			if _admite_decoracion(sala, punto, extras_arena):
				sala.poner(punto, DatosSala.Tile.DECORACION)
		if sala.valida():
			return sala
		rng.seed = rng.randi()
	var respaldo: DatosSala = _dibujar(DatosArcade.ARENA_TAMANO, -1, rng)
	if not respaldo.valida():
		push_error("La arena de respaldo del generador es inválida.")
	return respaldo


## Casillas del centro de una sala que cubren la arena mínima de los jefes (DatosJefes.ARENA_MINIMA).
static func zona_central(sala: DatosSala) -> Rect2i:
	var medio: Vector2i = Vector2i((DatosJefes.ARENA_MINIMA / DatosSala.TILE * 0.5).ceil())
	return Rect2i(sala.tamano / 2 - medio, medio * 2)


## Sala oculta pequeña tras una pared agrietada, en el centro del borde inferior o superior (GDD §14.2).
## Se prueba primero el lado pedido; si ninguno queda válido, la sala se queda sin secreto.
static func tallar_oculta(sala: DatosSala, lado: int) -> bool:
	var w: int = sala.tamano.x
	var h: int = sala.tamano.y
	var cx: int = floori(w * 0.5)
	var interior: Vector2i = DatosSecretos.OCULTA_TAMANO
	var mitad: int = floori(interior.x * 0.5)
	for intento: int in range(2):
		var abajo: bool = (lado + intento) % 2 == 0
		var dentro: Rect2i = Rect2i(cx - mitad, h - 1 - interior.y if abajo else 1, interior.x, interior.y)
		var muro_y: int = dentro.position.y - 1 if abajo else dentro.end.y
		var anillo: Rect2i = Rect2i(dentro.position.x - 1, mini(muro_y, dentro.position.y), interior.x + 2, interior.y + 1)
		var ocupado: bool = false
		for punto: Vector2i in sala.puertas + sala.apariciones + [sala.entrada, sala.reserva]:
			if anillo.grow(DatosZonas.PUERTA_MARGEN_DECO).has_point(punto):
				ocupado = true
		if ocupado:
			continue
		var copia: PackedByteArray = sala.rejilla.duplicate()
		sala.pintar(anillo, DatosSala.Tile.PARED)
		sala.pintar(dentro, DatosSala.Tile.SUELO)
		sala.grieta = Vector2i(cx, muro_y)
		sala.oculta = dentro
		sala.poner(sala.grieta, DatosSala.Tile.GRIETA)
		var frente: Vector2i = sala.grieta + (Vector2i.UP if abajo else Vector2i.DOWN)
		sala.poner(frente, DatosSala.Tile.SUELO)
		if sala.valida() and sala.oculta_valida():
			return true
		sala.rejilla = copia
		sala.grieta = Vector2i(-1, -1)
		sala.oculta = Rect2i()
	return false


static func _dibujar(tamano: Vector2i, arquetipo: int, rng: RandomNumberGenerator, tercera: bool = false, peligros: int = 0) -> DatosSala:
	# V2.5 (B4): con la puerta de arriba bajada, tres puertas en la misma columna necesitan sitio para sus rótulos.
	if tercera:
		tamano.y = maxi(tamano.y, DatosZonas.alto_minimo_tres_puertas())
	var sala: DatosSala = DatosSala.new(tamano)
	sala.arquetipo = arquetipo
	var w: int = tamano.x
	var h: int = tamano.y
	var cx: int = floori(w * 0.5)
	var cy: int = floori(h * 0.5)
	var muro: int = DatosSala.Tile.PARED
	var hueco: int = DatosSala.Tile.HUECO
	sala.pintar(Rect2i(0, 0, w, 1), muro)
	sala.pintar(Rect2i(0, h - 1, w, 1), muro)
	sala.pintar(Rect2i(0, 1, 1, h - 2), muro)
	sala.pintar(Rect2i(w - 1, 1, 1, h - 2), muro)
	match arquetipo:
		0:
			for x: int in [6, w - 9]:
				for y: int in [5, h - 7]:
					sala.pintar(Rect2i(x, y, 2, 2), muro)
		1:
			var bloque_w: int = maxi(2, cx - 9)
			for x: int in [6, cx + 2]:
				for y: int in [4, cy + 2]:
					sala.pintar(Rect2i(x, y, bloque_w, cy - 6), muro)
		2:
			sala.pintar(Rect2i(cx - 4, cy - 3, 9, 6), hueco)
		3:
			sala.pintar(Rect2i(cx - 2, 1, 4, h - 2), hueco)
			sala.pintar(Rect2i(1, cy - 1, w - 2, 2), hueco)
			for y: int in [4, h - 7]:
				sala.pintar(Rect2i(cx - 2, y, 4, 3), DatosSala.Tile.SUELO)
			for x: int in [3, w - 6]:
				sala.pintar(Rect2i(x, cy - 1, 4, 2), DatosSala.Tile.SUELO)
		4:
			for x: int in range(7, w - 7, 7):
				var y: int = 1 if x % 2 else 6
				sala.pintar(Rect2i(x, y, 2, h - 7), muro)
		5:
			sala.pintar(Rect2i(cx, 1, 2, h - 2), muro)
			for y: int in [3, h - 6]:
				sala.pintar(Rect2i(cx, y, 2, 3), DatosSala.Tile.SUELO)
	sala.entrada = Vector2i(3, cy - 3)
	# V2.5 (B4): la puerta de arriba nace bajo el panel de acciones y el minimapa (DatosZonas.fila_puerta_arriba), no
	# detrás; la tercera queda a PUERTA_SEPARACION_ROTULOS de ella (rótulos enfrentados) y a PUERTA_SEPARACION_MIN de la de abajo.
	var arriba: int = DatosZonas.fila_puerta_arriba()
	var abajo: int = h - DatosZonas.PUERTA_BORDE_Y - 1
	sala.puertas.assign([
		Vector2i(w - DatosZonas.PUERTA_BORDE_X, arriba),
		Vector2i(w - DatosZonas.PUERTA_BORDE_X, abajo),
	])
	sala.reserva = Vector2i(w - DatosZonas.PUERTA_BORDE_X, clampi(cy, arriba + DatosZonas.PUERTA_SEPARACION_ROTULOS, abajo - DatosZonas.PUERTA_SEPARACION_MIN))
	if tercera:
		sala.puertas.append(sala.reserva)
	for x: int in [3, w - 5]:
		for y: int in [3, h - 4]:
			sala.apariciones.append(Vector2i(x + rng.randi_range(0, 1), y))
	for punto: Vector2i in sala.puertas + sala.apariciones + [sala.entrada, sala.reserva]:
		_despejar_anillo(sala, punto, 1 if punto in sala.apariciones else DatosZonas.PUERTA_MARGEN_DECO - 1)
	# V2.4: decoración sólida lejos de puertas, entrada y apariciones (PUERTA_MARGEN_DECO) para no tapar rótulos ni marcos.
	var extras: Array[Vector2i] = sala.puntos_clave()
	extras.append(tamano / 2)
	for indice: int in range(DatosZonas.DECORACIONES):
		var punto: Vector2i = Vector2i(rng.randi_range(2, w - 3), rng.randi_range(2, h - 3))
		var peligro: bool = indice < peligros and arquetipo >= 0
		if peligro:
			if not sala.transitable(punto.y * w + punto.x) or punto in extras or not _lejos_de_accesos(sala, punto):
				continue
			sala.poner(punto, DatosSala.Tile.PELIGRO)
		elif _admite_decoracion(sala, punto, extras):
			sala.poner(punto, DatosSala.Tile.DECORACION)
	return sala


static func _despejar_anillo(sala: DatosSala, centro: Vector2i, radio: int) -> void:
	for y: int in range(maxi(1, centro.y - radio), mini(sala.tamano.y - 1, centro.y + radio + 1)):
		for x: int in range(maxi(1, centro.x - radio), mini(sala.tamano.x - 1, centro.x + radio + 1)):
			sala.poner(Vector2i(x, y), DatosSala.Tile.SUELO)


static func _lejos_de_accesos(sala: DatosSala, punto: Vector2i) -> bool:
	var accesos: Array[Vector2i] = [sala.entrada, sala.reserva]
	accesos.append_array(sala.puertas)
	for clave: Vector2i in accesos:
		var margen: int = DatosZonas.PUERTA_MARGEN_ROTULO if clave in sala.puertas or clave == sala.reserva else DatosZonas.PUERTA_MARGEN_DECO
		if clave.x >= 0 and absi(clave.x - punto.x) <= margen and absi(clave.y - punto.y) <= margen:
			return false
	for ap: Vector2i in sala.apariciones:
		if absi(ap.x - punto.x) <= 1 and absi(ap.y - punto.y) <= 1:
			return false
	return true


static func _admite_decoracion(sala: DatosSala, punto: Vector2i, protegidos: Array[Vector2i]) -> bool:
	return _lejos_de_accesos(sala, punto) and sala.admite_objeto(punto, protegidos)
