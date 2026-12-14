class_name Emisor
extends RefCounted

## Emisores de patrones de jefe. `programa()` convierte un patrón de DatosJefes en una lista de descripciones
## (diccionarios con "tipo" y "t0", el instante de emisión desde que empieza el patrón). Las mismas funciones
## geométricas (`posicion`, `golpea`) las usan el juego y la prueba de justicia, así que lo que se prueba es lo que se juega.
## Contexto: {"centro": Vector2, "objetivo": Vector2, "arena": Rect2, "rng": RandomNumberGenerator, "clase": StringName}.

const RUMBOS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN,
	Vector2(0.7071, 0.7071), Vector2(-0.7071, 0.7071), Vector2(0.7071, -0.7071), Vector2(-0.7071, -0.7071)]


static func programa(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	match datos["emisor"]:
		&"abanico": lista = abanico(datos, contexto)
		&"radial": lista = radial(datos, contexto)
		&"espiral": lista = espiral(datos, contexto)
		&"apuntado": lista = apuntado(datos, contexto)
		&"muro": lista = muro(datos, contexto)
		&"rejilla": lista = rejilla(datos, contexto)
		&"carga": lista = carga(datos, contexto)
		&"archivo": lista = archivo(datos, contexto)
		&"lluvia": lista = lluvia(datos, contexto)
		&"rayo": lista = rayo(datos, contexto)
		&"ondas": lista = ondas(datos, contexto)
		&"explosion": lista = explosion(datos, contexto)
		&"cron": lista = cron(datos, contexto)
		&"invocar": lista = [{"tipo": &"invocar", "t0": 0.0, "id": datos["id"], "cantidad": datos["cantidad"], "maximo": datos["maximo"]}]
		# V2.2 (variedad de ataques).
		&"celdas": lista = celdas(datos, contexto)
		&"fila": lista = fila(datos, contexto)
		&"ventisca": lista = ventisca(datos, contexto)
		&"pulso": lista = pulso(datos, contexto)
		&"marca": lista = marca(datos, contexto)
		# V2.5 (patrones que usan el movimiento).
		&"estela": lista = estela(datos, contexto)
		&"rebote": lista = rebote(datos, contexto)
		&"desliz": lista = desliz(datos, contexto)
		&"saltos": lista = saltos(datos, contexto)
	for desc: Dictionary in lista:
		desc["dano"] = float(datos.get("dano", 0.0))
		# V2.2: estado que aplica el golpe (&"" ninguno).
		desc["estado"] = StringName(datos.get("estado", &""))
	return lista


static func _apuntar(contexto: Dictionary) -> float:
	var hacia: Vector2 = (contexto["objetivo"] as Vector2) - (contexto["centro"] as Vector2)
	return Vector2.RIGHT.angle() if hacia == Vector2.ZERO else hacia.angle()


static func _bala(pos: Vector2, angulo: float, datos: Dictionary, t0: float) -> Dictionary:
	return {"tipo": &"bala", "t0": t0, "pos": pos, "dir": Vector2.from_angle(angulo), "vel": float(datos["velocidad"]),
		"vida": float(datos.get("vida", DatosJefes.VIDA_BALA)), "rebotes": int(datos.get("rebotes", 0))}


## Abanico: `balas` repartidas en `arco` hacia cada una de las `direcciones` (relativas a la puntería).
static func abanico(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var base: float = _apuntar(contexto)
	var cantidad: int = int(datos["balas"])
	for rafaga: int in range(int(datos["rafagas"])):
		for direccion: float in datos["direcciones"]:
			for i: int in range(cantidad):
				var fraccion: float = float(i) / (cantidad - 1) - 0.5 if cantidad > 1 else 0.0
				lista.append(_bala(contexto["centro"], base + direccion + fraccion * float(datos["arco"]), datos, rafaga * float(datos["cada"])))
	return lista


## Radial: anillos de `balas`, cada ráfaga girada medio paso; `hueco` balas omitidas frente al objetivo.
static func radial(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var cantidad: int = int(datos["balas"])
	var paso: float = TAU / cantidad
	var base: float = _apuntar(contexto)
	for rafaga: int in range(int(datos["rafagas"])):
		for i: int in range(cantidad):
			if i < int(datos.get("hueco", 0)):
				continue
			var angulo: float = base + paso * (i + 0.5 * (rafaga % 2) + 0.5)
			lista.append(_bala(contexto["centro"], angulo, datos, rafaga * float(datos["cada"])))
	return lista


static func espiral(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var brazos: int = int(datos["brazos"])
	var base: float = _apuntar(contexto) + PI / brazos
	var sentido: float = 1.0 if (contexto["rng"] as RandomNumberGenerator).randi_range(0, 1) == 0 else -1.0
	for k: int in range(int(datos["emisiones"])):
		for brazo: int in range(brazos):
			lista.append(_bala(contexto["centro"], base + sentido * k * float(datos["paso"]) + brazo * TAU / brazos, datos, k * float(datos["cada"])))
	return lista


static func apuntado(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var copia: Dictionary = datos.duplicate()
	copia["direcciones"] = [0.0]
	return abanico(copia, contexto)


## Muro con hueco: segmento que cruza la arena de un lado a otro; el hueco cae a la altura del objetivo ± media arena.
static func muro(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var arena: Rect2 = contexto["arena"]
	var rng: RandomNumberGenerator = contexto["rng"]
	var izquierda: bool = (contexto["objetivo"] as Vector2).x > arena.get_center().x
	var desde: Vector2 = Vector2(arena.position.x if izquierda else arena.end.x, arena.position.y)
	var margen: float = float(datos["hueco"]) / arena.size.y
	var hueco: float = rng.randf_range(margen, 1.0 - margen)
	var velocidad: float = float(datos["velocidad"])
	return [{"tipo": &"muro", "t0": 0.0, "desde": desde, "segmento": Vector2(0, arena.size.y),
		"mov": Vector2(velocidad if izquierda else -velocidad, 0), "hueco": hueco, "hueco_ancho": float(datos["hueco"]),
		"ancho": float(datos["ancho"]), "aviso": float(datos["aviso"]), "duracion": arena.size.x / velocidad}]


## Rejilla de láseres: columnas y filas que cruzan la arena; cada repetición se desplaza medio paso.
static func rejilla(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var arena: Rect2 = contexto["arena"]
	var columnas: int = int(datos["columnas"])
	var filas: int = int(datos["filas"])
	var aviso: float = float(datos["laser_aviso"])
	var encendido: float = float(datos["laser_duracion"])
	for repeticion: int in range(int(datos["repeticiones"])):
		var t0: float = repeticion * (aviso + encendido)
		var desfase: float = 0.25 if repeticion % 2 == 0 else 0.75
		for c: int in range(columnas):
			var x: float = arena.position.x + arena.size.x * (c + desfase) / columnas
			lista.append({"tipo": &"laser", "t0": t0, "desde": Vector2(x, arena.position.y), "hasta": Vector2(x, arena.end.y),
				"ancho": float(datos["ancho"]), "aviso": aviso, "duracion": encendido})
		for f: int in range(filas):
			var y: float = arena.position.y + arena.size.y * (f + desfase) / filas
			lista.append({"tipo": &"laser", "t0": t0, "desde": Vector2(arena.position.x, y), "hasta": Vector2(arena.end.x, y),
				"ancho": float(datos["ancho"]), "aviso": aviso, "duracion": encendido})
	return lista


## Carga del jefe en línea recta hacia el objetivo (las siguientes vuelven a apuntar al mismo punto).
static func carga(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var arena: Rect2 = (contexto["arena"] as Rect2).grow(-DatosJefes.RADIO)
	var desde: Vector2 = contexto["centro"]
	var blanco: Vector2 = contexto["objetivo"]
	var t0: float = 0.0
	var velocidad: float = float(datos["velocidad"])
	for i: int in range(int(datos["cargas"])):
		var rumbo: Vector2 = desde.direction_to(blanco)
		if rumbo == Vector2.ZERO:
			rumbo = Vector2.RIGHT
		var hasta: Vector2 = desde + rumbo * float(datos["distancia"])
		hasta = Vector2(clampf(hasta.x, arena.position.x, arena.end.x), clampf(hasta.y, arena.position.y, arena.end.y))
		var aviso: float = 0.0 if i == 0 else float(datos.get("pausa", 0.0))
		lista.append({"tipo": &"carga", "t0": t0, "desde": desde, "hasta": hasta, "vel": velocidad, "aviso": aviso})
		t0 += aviso + desde.distance_to(hasta) / velocidad
		desde = hasta
	return lista


## Archivo: la arena se divide en celdas; en cada bloque de 2 columnas queda una celda segura, el resto se borra.
static func archivo(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var arena: Rect2 = contexto["arena"]
	var rng: RandomNumberGenerator = contexto["rng"]
	var columnas: int = int(datos["columnas"])
	var filas: int = int(datos["filas"])
	var celda: Vector2 = arena.size / Vector2(columnas, filas)
	var seguras: Array[Vector2i] = []
	for bloque: int in range(0, columnas, 2):
		seguras.append(Vector2i(bloque + rng.randi_range(0, mini(1, columnas - bloque - 1)), rng.randi_range(0, filas - 1)))
	for c: int in range(columnas):
		for f: int in range(filas):
			var rect: Rect2 = Rect2(arena.position + celda * Vector2(c, f), celda)
			lista.append({"tipo": &"zona", "t0": 0.0, "rect": rect, "segura": Vector2i(c, f) in seguras,
				"aviso": float(datos["zona_aviso"]), "duracion": float(datos["zona_duracion"])})
	return lista


## Lluvia: balas que caen desde el borde superior en columnas separadas al menos `separacion`.
static func lluvia(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var arena: Rect2 = contexto["arena"]
	var rng: RandomNumberGenerator = contexto["rng"]
	var previa: float = -INF
	for i: int in range(int(datos["balas"])):
		var x: float = rng.randf_range(arena.position.x + DatosJefes.LLUVIA_MARGEN, arena.end.x - DatosJefes.LLUVIA_MARGEN)
		if absf(x - previa) < float(datos["separacion"]):
			x = fposmod(x - arena.position.x + arena.size.x * 0.5, arena.size.x - DatosJefes.LLUVIA_MARGEN * 2.0) + arena.position.x + DatosJefes.LLUVIA_MARGEN
		previa = x
		var bala: Dictionary = _bala(Vector2(x, arena.position.y + DatosJefes.LLUVIA_ALTURA), PI * 0.5, datos, i * float(datos["cada"]))
		bala["vida"] = arena.size.y / float(datos["velocidad"])
		lista.append(bala)
	return lista


## Rayo barrido: empieza a un lado del objetivo y gira `barrido` radianes en `duracion` segundos.
static func rayo(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var sentido: float = 1.0 if (contexto["rng"] as RandomNumberGenerator).randi_range(0, 1) == 0 else -1.0
	var barrido: float = float(datos["barrido"])
	return [{"tipo": &"rayo", "t0": 0.0, "pivote": contexto["centro"], "angulo": _apuntar(contexto) - sentido * barrido * 0.5,
		"giro": sentido * barrido / float(datos["duracion"]), "largo": float(datos["largo"]), "ancho": float(datos["ancho"]),
		"aviso": float(datos["aviso"]), "duracion": float(datos["duracion"])}]


## Ondas concéntricas: anillos que se expanden con un hueco; el primero mira al objetivo y cada uno gira `giro`.
static func ondas(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var sentido: float = 1.0 if (contexto["rng"] as RandomNumberGenerator).randi_range(0, 1) == 0 else -1.0
	var base: float = _apuntar(contexto)
	for k: int in range(int(datos["anillos"])):
		lista.append({"tipo": &"onda", "t0": k * float(datos["cada"]), "centro": contexto["centro"], "vel": float(datos["velocidad"]),
			"grosor": float(datos["grosor"]), "hueco_angulo": base + sentido * k * float(datos["giro"]), "hueco": float(datos["hueco"]),
			"aviso": 0.0, "duracion": float(datos["alcance"]) / float(datos["velocidad"])})
	return lista


static func explosion(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	return [{"tipo": &"explosion", "t0": 0.0, "centro": contexto["objetivo"], "radio": float(datos["radio"]),
		"aviso": float(datos["explosion_aviso"]), "duracion": float(datos["explosion_duracion"])}]


## V2-4: copia de `cron` (ARCONTE fase 2 contra la Daemonista): `procesos` explosiones con aviso, una cada `cada` s, en el
## sitio del jugador al lanzar y a sus lados (perpendicular a la puntería, a `separacion`).
static func cron(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var objetivo: Vector2 = contexto["objetivo"]
	var lado: Vector2 = Vector2.from_angle(_apuntar(contexto)).orthogonal()
	for i: int in range(int(datos["procesos"])):
		var desvio: Vector2 = Vector2.ZERO if i == 0 else lado * float(datos["separacion"]) * (1.0 if i % 2 == 1 else -1.0) * ceilf(i * 0.5)
		lista.append({"tipo": &"explosion", "t0": i * float(datos["cada"]), "centro": objetivo + desvio, "radio": float(datos["radio"]),
			"aviso": float(datos["explosion_aviso"]), "duracion": float(datos["explosion_duracion"])})
	return lista


## V2.2 — Celdas (páginas congeladas, casillas corruptas, suelo borrado): la arena en `columnas` × `filas`; se marcan la
## celda del objetivo y `celdas` más al azar (sin repetir). Cada una es una zona con aviso.
static func celdas(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var arena: Rect2 = contexto["arena"]
	var rng: RandomNumberGenerator = contexto["rng"]
	var columnas: int = int(datos["columnas"])
	var filas: int = int(datos["filas"])
	var celda: Vector2 = arena.size / Vector2(columnas, filas)
	var propia: Vector2i = Vector2i((((contexto["objetivo"] as Vector2) - arena.position) / celda).floor()).clamp(Vector2i.ZERO, Vector2i(columnas - 1, filas - 1))
	var elegidas: Array[Vector2i] = [propia]
	var intentos: int = 0
	while elegidas.size() < int(datos["celdas"]) + 1 and intentos < columnas * filas * 4:
		intentos += 1
		var otra: Vector2i = Vector2i(rng.randi_range(0, columnas - 1), rng.randi_range(0, filas - 1))
		if not otra in elegidas:
			elegidas.append(otra)
	for c: Vector2i in elegidas:
		lista.append({"tipo": &"zona", "t0": 0.0, "rect": Rect2(arena.position + celda * Vector2(c), celda), "segura": false,
			"aviso": float(datos["zona_aviso"]), "duracion": float(datos["zona_duracion"])})
	return lista


## V2.2 — Fila (estanterías que caen): una franja de `alto` a la altura del objetivo, partida en `tramos` que caen uno tras
## otro (cada `cada` s) desde el lado del jefe.
static func fila(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var arena: Rect2 = contexto["arena"]
	var alto: float = float(datos["alto"])
	var y: float = clampf((contexto["objetivo"] as Vector2).y - alto * 0.5, arena.position.y, arena.end.y - alto)
	var tramos: int = int(datos["tramos"])
	var ancho: float = arena.size.x / tramos
	var desde_izquierda: bool = (contexto["centro"] as Vector2).x <= arena.get_center().x
	for i: int in range(tramos):
		var indice: int = i if desde_izquierda else tramos - 1 - i
		lista.append({"tipo": &"zona", "t0": i * float(datos["cada"]), "rect": Rect2(arena.position.x + ancho * indice, y, ancho, alto),
			"segura": false, "aviso": float(datos["zona_aviso"]), "duracion": float(datos["zona_duracion"])})
	return lista


## V2.2 — Ventisca: balas que cruzan la arena de lado (desde el borde contrario al objetivo), separadas al menos `separacion`.
static func ventisca(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var arena: Rect2 = contexto["arena"]
	var rng: RandomNumberGenerator = contexto["rng"]
	var desde_izquierda: bool = (contexto["objetivo"] as Vector2).x > arena.get_center().x
	var x: float = arena.position.x + DatosJefes.LLUVIA_ALTURA if desde_izquierda else arena.end.x - DatosJefes.LLUVIA_ALTURA
	var previa: float = -INF
	for i: int in range(int(datos["balas"])):
		var y: float = rng.randf_range(arena.position.y + DatosJefes.LLUVIA_MARGEN, arena.end.y - DatosJefes.LLUVIA_MARGEN)
		if absf(y - previa) < float(datos["separacion"]):
			y = fposmod(y - arena.position.y + arena.size.y * 0.5, arena.size.y - DatosJefes.LLUVIA_MARGEN * 2.0) + arena.position.y + DatosJefes.LLUVIA_MARGEN
		previa = y
		var bala: Dictionary = _bala(Vector2(x, y), 0.0 if desde_izquierda else PI, datos, i * float(datos["cada"]))
		bala["vida"] = arena.size.x / float(datos["velocidad"])
		lista.append(bala)
	return lista


## V2.2 — Pulso: explosión con aviso centrada en el jefe (el índice de la Archivista).
static func pulso(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	return [{"tipo": &"explosion", "t0": 0.0, "centro": contexto["centro"], "radio": float(datos["radio"]),
		"aviso": float(datos["explosion_aviso"]), "duracion": float(datos["explosion_duracion"])}]


## V2.2 — Marca: explosión con aviso donde está el objetivo que, al cerrarse, invoca `cantidad` `id` (perros-proceso).
static func marca(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	return [{"tipo": &"explosion", "t0": 0.0, "centro": contexto["objetivo"], "radio": float(datos["radio"]),
		"aviso": float(datos["explosion_aviso"]), "duracion": float(datos["explosion_duracion"]),
		"invoca": datos["id"], "cantidad": int(datos["cantidad"]), "maximo": int(datos["maximo"])}]

## V2.5 — Tramo lateral: el jefe se desliza de lado (perpendicular a la puntería) hacia donde tenga más sitio, hasta
## «distancia» px, sin dañar al pasar.
static func _lateral(datos: Dictionary, contexto: Dictionary) -> Dictionary:
	var limite: Rect2 = (contexto["arena"] as Rect2).grow(-DatosJefes.RADIO)
	var desde: Vector2 = contexto["centro"]
	var lado: Vector2 = Vector2.from_angle(_apuntar(contexto)).orthogonal() * float(datos["distancia"])
	var a: Vector2 = (desde + lado).clamp(limite.position, limite.end)
	var b: Vector2 = (desde - lado).clamp(limite.position, limite.end)
	return {"tipo": &"carga", "t0": 0.0, "desde": desde, "hasta": a if desde.distance_to(a) >= desde.distance_to(b) else b,
		"vel": float(datos["velocidad"]), "aviso": 0.0, "toca": false}


## V2.5 — Estela: el jefe corre («cargas» tramos hacia el objetivo, o uno de lado con «rumbo» lateral) y deja a su paso,
## cada «separacion» px, charcos (explosiones de «radio») que se encienden «zona_aviso» s después de que pase y duran
## «zona_duracion» s. Con «toca» = false correr no daña (solo los charcos).
static func estela(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var tramos: Array[Dictionary] = []
	if StringName(datos.get("rumbo", &"objetivo")) == &"lateral":
		tramos.append(_lateral(datos, contexto))
	else:
		tramos = carga(datos, contexto)
	var separacion: float = float(datos["separacion"])
	for tramo: Dictionary in tramos:
		tramo["toca"] = bool(datos.get("toca", true))
		lista.append(tramo)
		var desde: Vector2 = tramo["desde"]
		var hasta: Vector2 = tramo["hasta"]
		var salida: float = float(tramo["t0"]) + float(tramo["aviso"])
		var recorrido: float = separacion * 0.5
		while recorrido <= desde.distance_to(hasta):
			lista.append({"tipo": &"explosion", "t0": salida + recorrido / float(tramo["vel"]), "centro": desde.move_toward(hasta, recorrido),
				"radio": float(datos["radio"]), "aviso": float(datos["zona_aviso"]), "duracion": float(datos["zona_duracion"])})
			recorrido += separacion
	return lista


## V2.5 — Rebote: embestida hacia el objetivo que rebota en las paredes de la arena («rebotes» como mucho) hasta recorrer
## «distancia» px. Cada tramo es una carga; la línea de aviso dibuja el recorrido entero.
static func rebote(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var limite: Rect2 = (contexto["arena"] as Rect2).grow(-DatosJefes.RADIO)
	var pos: Vector2 = (contexto["centro"] as Vector2).clamp(limite.position, limite.end)
	var rumbo: Vector2 = pos.direction_to(contexto["objetivo"])
	if rumbo == Vector2.ZERO:
		rumbo = Vector2.RIGHT
	var restante: float = float(datos["distancia"])
	var velocidad: float = float(datos["velocidad"])
	var t0: float = 0.0
	var rebotes: int = 0
	for paso: int in range(int(datos["rebotes"]) + 3):
		if restante <= 0.0 or rebotes > int(datos["rebotes"]):
			break
		var hasta_x: float = INF
		var hasta_y: float = INF
		if rumbo.x != 0.0:
			hasta_x = ((limite.end.x if rumbo.x > 0.0 else limite.position.x) - pos.x) / rumbo.x
		if rumbo.y != 0.0:
			hasta_y = ((limite.end.y if rumbo.y > 0.0 else limite.position.y) - pos.y) / rumbo.y
		var largo: float = minf(maxf(0.0, minf(hasta_x, hasta_y)), restante)
		var hasta: Vector2 = (pos + rumbo * largo).clamp(limite.position, limite.end)
		if largo > DatosJefes.REBOTE_MINIMO:
			lista.append({"tipo": &"carga", "t0": t0, "desde": pos, "hasta": hasta, "vel": velocidad, "aviso": 0.0})
			t0 += largo / velocidad
		restante -= largo
		if hasta_x <= largo + DatosJefes.REBOTE_MINIMO:
			rumbo.x = -rumbo.x
		if hasta_y <= largo + DatosJefes.REBOTE_MINIMO:
			rumbo.y = -rumbo.y
		rebotes += 1
		pos = hasta
	return lista


## V2.5 — Desliz: el jefe se desliza de lado (_lateral) y cada «cada» s dispara un abanico de «balas» en «arco» hacia el
## objetivo desde donde está en ese momento.
static func desliz(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var tramo: Dictionary = _lateral(datos, contexto)
	var lista: Array[Dictionary] = [tramo]
	var rafaga: Dictionary = datos.duplicate()
	rafaga.merge({"velocidad": datos["velocidad_bala"], "rafagas": 1, "cada": 0.0, "direcciones": [0.0]}, true)
	var desde: Vector2 = tramo["desde"]
	var hasta: Vector2 = tramo["hasta"]
	var velocidad: float = float(tramo["vel"])
	var viaje: float = desde.distance_to(hasta) / velocidad
	var t: float = 0.0
	while t <= viaje + 0.001:
		var local: Dictionary = contexto.duplicate()
		local["centro"] = desde.move_toward(hasta, t * velocidad)
		for bala: Dictionary in abanico(rafaga, local):
			bala["t0"] = t
			lista.append(bala)
		t += float(datos["cada"])
	return lista


## V2.5 — Saltos: «saltos» veces el jefe elige un punto de la arena (a «minimo» px o más del anterior y al alcance de su
## velocidad en el aviso), lo marca con una explosión de «radio» y «explosion_aviso» s y llega justo cuando estalla.
## Cada par (explosión, carga sin daño) lleva «salto»: el jefe los ajusta a suelo libre (Jefe._ajustar_saltos).
static func saltos(datos: Dictionary, contexto: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var limite: Rect2 = (contexto["arena"] as Rect2).grow(-DatosJefes.RADIO * 2.0)
	var rng: RandomNumberGenerator = contexto["rng"]
	var aviso: float = float(datos["explosion_aviso"])
	var velocidad: float = float(datos["velocidad"])
	var alcance: float = velocidad * aviso
	var pos: Vector2 = contexto["centro"]
	var t: float = 0.0
	for i: int in range(int(datos["saltos"])):
		var destino: Vector2 = pos
		for intento: int in range(DatosJefes.REUBICA_INTENTOS):
			destino = Vector2(rng.randf_range(limite.position.x, limite.end.x), rng.randf_range(limite.position.y, limite.end.y))
			destino = pos + (destino - pos).limit_length(alcance)
			if destino.distance_to(pos) >= float(datos["minimo"]):
				break
		lista.append({"tipo": &"explosion", "t0": t, "centro": destino, "radio": float(datos["radio"]), "aviso": aviso,
			"duracion": float(datos["explosion_duracion"]), "salto": i})
		lista.append({"tipo": &"carga", "t0": t, "desde": pos, "hasta": destino, "vel": velocidad,
			"aviso": maxf(0.0, aviso - pos.distance_to(destino) / velocidad), "toca": false, "salto": i})
		t += aviso + float(datos["pausa"])
		pos = destino
	return lista


## Momento en que ya no queda nada por emitir (el jefe pasa a la ventana).
static func duracion(lista: Array[Dictionary]) -> float:
	var total: float = 0.0
	for desc: Dictionary in lista:
		var cierre: float = float(desc["t0"])
		if desc["tipo"] == &"carga":
			cierre += float(desc["aviso"]) + (desc["desde"] as Vector2).distance_to(desc["hasta"]) / float(desc["vel"])
		elif desc["tipo"] != &"bala" and desc["tipo"] != &"invocar":
			cierre += float(desc["aviso"]) + float(desc["duracion"])
		total = maxf(total, cierre)
	return total


## Momento en que la última amenaza del patrón desaparece (para simular).
static func fin(lista: Array[Dictionary]) -> float:
	var total: float = duracion(lista)
	for desc: Dictionary in lista:
		if desc["tipo"] == &"bala":
			total = maxf(total, float(desc["t0"]) + float(desc["vida"]))
	return total


## Posición de una bala (con rebotes contra la arena) o del jefe durante una carga. Vector2.INF si ya no existe.
static func posicion(desc: Dictionary, t: float, arena: Rect2) -> Vector2:
	var local: float = t - float(desc["t0"])
	if desc["tipo"] == &"carga":
		var activo: float = local - float(desc["aviso"])
		var desde: Vector2 = desc["desde"]
		var hasta: Vector2 = desc["hasta"]
		var largo: float = desde.distance_to(hasta)
		if activo < 0.0 or largo <= 0.0 or activo * float(desc["vel"]) > largo:
			return Vector2.INF
		return desde.move_toward(hasta, activo * float(desc["vel"]))
	if local < 0.0 or local > float(desc["vida"]):
		return Vector2.INF
	var punto: Vector2 = (desc["pos"] as Vector2) + (desc["dir"] as Vector2) * float(desc["vel"]) * local
	if arena.has_point(punto):
		return punto
	var rebotes: int = int(desc["rebotes"])
	if rebotes <= 0:
		return Vector2.INF
	var x: Array[float] = _plegar(punto.x - arena.position.x, arena.size.x)
	var y: Array[float] = _plegar(punto.y - arena.position.y, arena.size.y)
	if x[1] + y[1] > rebotes:
		return Vector2.INF
	return arena.position + Vector2(x[0], y[0])


static func _plegar(valor: float, largo: float) -> Array[float]:
	var vueltas: int = floori(valor / largo)
	var resto: float = valor - vueltas * largo
	return [resto if vueltas % 2 == 0 else largo - resto, float(absi(vueltas))]


## ¿La descripción daña a un jugador (radio DatosClases.RADIO) en `pos` en el instante `t` del patrón?
static func golpea(desc: Dictionary, pos: Vector2, t: float, arena: Rect2) -> bool:
	var radio: float = DatosClases.RADIO
	var local: float = t - float(desc["t0"])
	match desc["tipo"]:
		&"bala":
			var bala: Vector2 = posicion(desc, t, arena)
			return bala != Vector2.INF and bala.distance_to(pos) <= DatosCombate.PROYECTIL_RADIO + radio
		&"carga":
			# V2.5: un desplazamiento sin daño (desliz, saltos, estela lateral) no golpea.
			if not bool(desc.get("toca", true)):
				return false
			var jefe: Vector2 = posicion(desc, t, arena)
			return jefe != Vector2.INF and jefe.distance_to(pos) <= DatosJefes.RADIO + radio
		&"invocar":
			return false
	var activo: float = local - float(desc["aviso"])
	if activo < 0.0 or activo > float(desc["duracion"]):
		return false
	match desc["tipo"]:
		&"muro":
			var desde: Vector2 = (desc["desde"] as Vector2) + (desc["mov"] as Vector2) * activo
			var segmento: Vector2 = desc["segmento"]
			var cercano: Vector2 = Geometry2D.get_closest_point_to_segment(pos, desde, desde + segmento)
			if cercano.distance_to(pos) > float(desc["ancho"]) + radio:
				return false
			var avance: float = (cercano - desde).length()
			var centro: float = float(desc["hueco"]) * segmento.length()
			return absf(avance - centro) > float(desc["hueco_ancho"]) * 0.5 - radio
		&"laser":
			var punto: Vector2 = Geometry2D.get_closest_point_to_segment(pos, desc["desde"], desc["hasta"])
			return punto.distance_to(pos) <= float(desc["ancho"]) + radio
		&"rayo":
			var pivote: Vector2 = desc["pivote"]
			var extremo: Vector2 = pivote + Vector2.from_angle(float(desc["angulo"]) + float(desc["giro"]) * activo) * float(desc["largo"])
			return Geometry2D.get_closest_point_to_segment(pos, pivote, extremo).distance_to(pos) <= float(desc["ancho"]) + radio
		&"onda":
			var diferencia: Vector2 = pos - (desc["centro"] as Vector2)
			var distancia: float = diferencia.length()
			var borde: float = activo * float(desc["vel"])
			if absf(distancia - borde) > float(desc["grosor"]) + radio:
				return false
			var margen: float = asin(minf(1.0, radio / maxf(distancia, radio)))
			return absf(angle_difference(float(desc["hueco_angulo"]), diferencia.angle())) > float(desc["hueco"]) * 0.5 - margen
		&"zona":
			return not desc["segura"] and (desc["rect"] as Rect2).has_point(pos)
		&"explosion":
			return pos.distance_to(desc["centro"]) <= float(desc["radio"])
	return false


## Rumbo para salir de la amenaza en el horizonte dado (ZERO si no hace falta). Lo usa el bot.
static func escape(desc: Dictionary, pos: Vector2, t: float, arena: Rect2, velocidad: float, horizonte: float) -> Vector2:
	var muestras: Array[float] = [0.0, horizonte * 0.33, horizonte * 0.66, horizonte]
	var amenaza: bool = false
	for s: float in muestras:
		amenaza = amenaza or golpea(desc, pos, t + s, arena)
	if not amenaza:
		return Vector2.ZERO
	var mejor: Vector2 = RUMBOS[0]
	var menos: int = 99
	for rumbo: Vector2 in RUMBOS:
		var golpes: int = 0
		for s: float in muestras:
			var destino: Vector2 = pos + rumbo * velocidad * s
			if not arena.has_point(destino) or golpea(desc, destino, t + s, arena):
				golpes += 1
		if golpes < menos:
			menos = golpes
			mejor = rumbo
	return mejor
