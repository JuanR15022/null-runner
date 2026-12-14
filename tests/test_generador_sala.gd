extends RefCounted

func test_dos_mil_semillas(_arbol: SceneTree) -> String:
	var vistos: Dictionary = {}
	var microsegundos: int = 0
	for semilla: int in range(2000):
		Juego.iniciar_partida(&"rompehielos", semilla)
		var zona: int = 1 + floori(semilla / 6.0) % 3
		var tipo: StringName = [&"combate", &"elite", &"jefe", &"tienda", &"entrada", &"hub"][semilla % 6]
		var rng: RandomNumberGenerator = Juego.rng_mundo(zona, 1)
		var inicio: int = Time.get_ticks_usec()
		var sala: DatosSala = GeneradorSala.generar(tipo, zona, semilla % 8, rng, semilla % 2 == 0)
		microsegundos += Time.get_ticks_usec() - inicio
		if not sala.valida() or sala.puertas.size() not in [2, 3]:
			return "Sala imposible con semilla %d" % semilla
		vistos[sala.arquetipo] = true
	var media: float = microsegundos / 2000000.0
	print("Generación: 2000 salas válidas; %.3f ms/sala" % media)
	return "" if media < 20 and vistos.size() >= 6 else "Tiempo o variedad insuficiente"

func test_inundacion_detecta_islas_y_umbral(_arbol: SceneTree) -> String:
	var sala: DatosSala = DatosSala.new(Vector2i(10, 8))
	sala.entrada = Vector2i(1, 1)
	sala.puertas = [Vector2i(2, 1)]
	sala.apariciones = [Vector2i(2, 2)]
	sala.pintar(Rect2i(4, 0, 1, 8), DatosSala.Tile.PARED)
	if sala.valida():
		return "Solo 4 de 9 columnas están conectadas"
	sala.pintar(Rect2i(4, 0, 1, 8), DatosSala.Tile.SUELO)
	sala.pintar(Rect2i(6, 0, 1, 8), DatosSala.Tile.HUECO)
	if not sala.valida():
		return "6 de 9 columnas están conectadas"
	sala.puertas[0].x = 8
	if sala.valida():
		return "Puerta aislada"
	sala.puertas[0].x = 2
	sala.apariciones[0].x = 8
	return "" if not sala.valida() else "Aparición aislada"

func test_mundo_independiente_del_combate(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 758)
	var primera: DatosSala = GeneradorSala.generar(&"jefe", 2, 7, Juego.rng_mundo(2, 7))
	Juego.rng.randi()
	var segunda: DatosSala = GeneradorSala.generar(&"jefe", 2, 7, Juego.rng_mundo(2, 7))
	return "" if primera.rejilla == segunda.rejilla and primera.tamano == Vector2i(40, 26) else "La sala cambió al consumir azar de combate"


func test_sala_de_respaldo_valida_sin_assert(_arbol: SceneTree) -> String:
	for tercera: bool in [false, true]:
		Juego.iniciar_partida(&"rootkit", 77)
		var sala: DatosSala = GeneradorSala.generar(&"combate", 1, 3, Juego.rng_mundo(1, 3), tercera, 0)
		# V2.5 (B4): con tres puertas la sala mínima crece hasta DatosZonas.alto_minimo_tres_puertas.
		var minima: Vector2i = Vector2i(DatosZonas.SALA_MINIMA.x, maxi(DatosZonas.SALA_MINIMA.y, DatosZonas.alto_minimo_tres_puertas() if tercera else 0))
		if sala.arquetipo != -1 or sala.tamano != minima or not sala.valida():
			return "El respaldo forzado (0 intentos) debe ser la sala mínima abierta y válida"
		if sala.puertas.size() != 2 + int(tercera) or not sala.alcanzable(sala.reserva):
			return "El respaldo debe conservar sus puertas y la reserva alcanzable"
	return ""

func test_tercera_puerta_siempre_conectada(_arbol: SceneTree) -> String:
	for semilla: int in range(300):
		Juego.iniciar_partida(&"rootkit", semilla)
		var tipo: StringName = [&"combate", &"elite", &"tienda"][semilla % 3]
		var sala: DatosSala = GeneradorSala.generar(tipo, 1 + semilla % 3, semilla % 8, Juego.rng_mundo(1, semilla))
		if sala.puertas.size() != 2 or sala.reserva == Vector2i(-1, -1) or not sala.alcanzable(sala.reserva):
			return "La casilla de la tercera puerta no está conectada (semilla %d, plano %d)" % [semilla, sala.arquetipo]
	return ""
