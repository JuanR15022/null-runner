extends RefCounted

func test_acumulacion_y_caducidad(_arbol: SceneTree) -> String:
	var estados: Estados = Estados.new()
	for indice: int in range(7):
		estados.aplicar(&"quemado")
	if not is_equal_approx(estados.avanzar(1.0), 20.0):
		return "Quemado debe limitarse a cinco acumulaciones"
	if not is_equal_approx(estados.avanzar(3.0), 40.0) or estados.avanzar(1.0) != 0.0:
		return "Quemado hizo daño fuera de su duración"
	estados.aplicar(&"lag")
	if not is_equal_approx(estados.factor_velocidad(), 0.6):
		return "Lag debe reducir la velocidad"
	estados.aplicar(&"lag")
	estados.aplicar(&"lag")
	if estados.factor_velocidad() != 0.0:
		return "La tercera aplicación de Lag debe congelar"
	estados.avanzar(1.0)
	estados.aplicar(&"aturdido", 0.5)
	if estados.factor_velocidad() != 0.0:
		return "El aturdimiento debe detener al objetivo"
	estados.avanzar(0.5)
	return "" if estados.factor_velocidad() == 1.0 else "El control debe caducar"


func test_corrupto_aumenta_dano_temporalmente(_arbol: SceneTree) -> String:
	var salud: Salud = Salud.new(Estadisticas.new())
	salud.estados.aplicar(&"corrupto")
	if not is_equal_approx(salud.recibir(Golpe.new(10.0)), 12.0):
		return "Corrupto debe aumentar 20 % el daño recibido"
	salud.avanzar(4.0)
	return "" if salud.recibir(Golpe.new(10.0)) == 10.0 else "Corrupto debe caducar tras 4 s"
