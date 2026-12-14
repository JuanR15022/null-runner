extends RefCounted

func test_dano_centralizado(_arbol: SceneTree) -> String:
	var salud: Salud = Salud.new(Estadisticas.new({&"vida_max": 100.0, &"armadura": 0.25}))
	var golpe: Golpe = Golpe.new(20.0)
	golpe.critico = true
	if not is_equal_approx(salud.recibir(golpe), 26.25):
		return "El crítico debe aplicar su multiplicador y la armadura"
	salud.invulnerabilidad = 0.6
	if salud.recibir(golpe) != 0.0:
		return "Un objetivo invulnerable recibió daño"
	salud.avanzar(0.6)
	golpe.dano = 200.0
	if not is_equal_approx(salud.recibir(golpe), 262.5) or salud.vida != 0.0:
		return "El daño letal debe agotar la vida"
	return "" if salud.recibir(golpe) == 0.0 else "Un objetivo muerto recibió daño"

func test_escudo_y_quemadura(_arbol: SceneTree) -> String:
	var salud: Salud = Salud.new(Estadisticas.new())
	salud.escudos = 2
	salud.recibir(Golpe.new(9))
	if salud.escudos != 1 or salud.vida != 100:
		return "Un golpe debe gastar un escudo"
	salud.invulnerabilidad = 2
	salud.estados.aplicar(&"quemado")
	salud.avanzar(1)
	return "" if salud.vida == 96 and salud.escudos == 1 else "Quemado no atraviesa la protección"
