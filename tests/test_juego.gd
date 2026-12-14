extends RefCounted

func test_semilla_reproducible(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 123456)
	var primera: Array[int] = [Juego.rng.randi(), Juego.rng.randi(), Juego.rng.randi()]
	Juego.iniciar_partida(&"rootkit", 98765)
	var distinta: Array[int] = [Juego.rng.randi(), Juego.rng.randi(), Juego.rng.randi()]
	Juego.iniciar_partida(&"rootkit", 123456)
	var segunda: Array[int] = [Juego.rng.randi(), Juego.rng.randi(), Juego.rng.randi()]
	return "" if primera == segunda and primera != distinta else "La semilla no controla la secuencia"

func test_xp_y_niveles(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 42)
	Juego.ganar_xp(9)
	if Juego.partida["nivel"] != 1:
		return "Subió antes del umbral"
	Juego.ganar_xp(20)
	return "" if Juego.partida["nivel"] == 3 and Juego.partida["xp"] == 3 else "Se perdió XP entre niveles"

func test_nivel_maximo(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 1)
	Juego.ganar_xp(100000)
	Juego.ganar_xp(100)
	return "" if Juego.partida["nivel"] == DatosClases.NIVEL_MAXIMO and Juego.partida["xp"] == 0 else "No respeta el nivel máximo"

func test_semilla_de_mundo_sin_colisiones(_arbol: SceneTree) -> String:
	var vistas: Dictionary = {}
	for semilla: int in range(50):
		for zona: int in range(1, 6):
			for sala: int in range(-1, 39):
				vistas[Juego.semilla_mundo(semilla, zona, sala)] = true
	if vistas.size() != 10000:
		return "Colisiones de semilla de mundo: %d únicas de 10000" % vistas.size()
	if Juego.semilla_mundo(1, 2, 3) == Juego.semilla_mundo(2, 1, 3) or Juego.semilla_mundo(1, 1, 2) == Juego.semilla_mundo(1, 2, 1):
		return "Semilla 1 zona 2 no debe igualar semilla 2 zona 1"
	Juego.iniciar_partida(&"rootkit", 5)
	var generador: RandomNumberGenerator = Juego.rng_mundo(2, 3)
	return "" if generador.seed == Juego.semilla_mundo(5, 2, 3) else "rng_mundo debe usar semilla_mundo"
