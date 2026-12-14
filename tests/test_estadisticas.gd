extends RefCounted

func test_modificadores_por_fuente(_arbol: SceneTree) -> String:
	var stats: Estadisticas = Estadisticas.new({&"dano": 10.0})
	stats.modificar(&"a", &"dano", 2.0, 1.5)
	stats.modificar(&"b", &"dano", 3.0, 2.0)
	if not is_equal_approx(stats.obtener(&"dano"), 45.0):
		return "Las sumas van antes de los multiplicadores"
	stats.quitar(&"a")
	return "" if is_equal_approx(stats.obtener(&"dano"), 26.0) else "No retiró la fuente"

func test_porcentajes_sumados_y_topes(_arbol: SceneTree) -> String:
	var stats: Estadisticas = Estadisticas.new({&"dano": 10.0})
	stats.modificar(&"uno", &"dano", 0, 1, 0.15)
	stats.modificar(&"dos", &"dano", 0, 1, 0.15)
	stats.modificar(&"uno", &"armadura", 0.9)
	return "" if is_equal_approx(stats.obtener(&"dano"), 13) and is_equal_approx(stats.obtener(&"armadura"), 0.6) else "Porcentajes o límites incorrectos"
