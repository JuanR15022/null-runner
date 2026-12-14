extends RefCounted

func test_compras_topes_y_guardado(_arbol: SceneTree) -> String:
	var inicial: Dictionary = Juego.meta
	var ruta: String = "res://logs/prueba_meta.json"
	Juego.meta = Guardado.nuevo()["meta"]
	var resultado: String = _probar_compras(ruta)
	Juego.meta = inicial
	DirAccess.remove_absolute(ruta)
	return resultado

func _probar_compras(ruta: String) -> String:
	if DatosMeta.COSTES.size() != 18 or DatosMeta.RAMAS.size() != 3:
		return "Tamaño del árbol"
	if DatosMeta.comprar(&"ataque_dano", ruta) or DatosMeta.alternar_sobrecarga(ruta):
		return "Acceso sin datos o sin finales"
	Juego.meta["datos"] = 420
	if DatosMeta.comprar(&"ataque_critico", ruta):
		return "El requisito anterior no se respeta"
	var guardada: Dictionary = Juego.datos_iniciales(&"rootkit", 58)
	if Guardado.guardar_partida(guardada, ruta) != OK:
		return "No pudo crear el punto de control"
	for coste: int in DatosMeta.COSTES[&"ataque_dano"]:
		var saldo: int = Juego.meta["datos"]
		if DatosMeta.coste(&"ataque_dano") != coste or not DatosMeta.comprar(&"ataque_dano", ruta):
			return "No pudo comprar el rango de %d datos" % coste
		if Juego.meta["datos"] != saldo - coste:
			return "Cobro incorrecto"
	var desde_disco: Dictionary = Guardado.leer(ruta)
	var leida: Dictionary = desde_disco["partida"]
	for clave: String in guardada:
		if leida[clave] != guardada[clave]:
			return "El punto de control cambió en %s" % clave
	Juego.meta = desde_disco["meta"]
	if DatosMeta.nivel(&"ataque_dano") != 3 or DatosMeta.comprar(&"ataque_dano", ruta):
		return "El nivel máximo no persiste"
	Juego.meta["victorias"] = 1
	if not DatosMeta.alternar_sobrecarga(ruta) or not Guardado.leer(ruta)["meta"]["sobrecarga"]:
		return "Sobrecarga no persistió"
	Juego.meta["datos"] = DatosMeta.COSTES[&"ataque_critico"][0]
	if DatosMeta.comprar(&"ataque_critico", "res://logs/no_existe/meta.json"):
		return "Compra confirmada aunque falló el guardado"
	return "" if Juego.meta["datos"] == DatosMeta.COSTES[&"ataque_critico"][0] and DatosMeta.nivel(&"ataque_critico") == 0 else "Compra no atómica"

func test_meta_en_partida_y_sobrecarga(arbol: SceneTree) -> String:
	var inicial: Dictionary = Juego.meta
	Juego.meta = Guardado.nuevo()["meta"]
	for id: StringName in DatosMeta.COSTES:
		Juego.meta["nodos"][id] = DatosMeta.COSTES[id].size()
	Juego.meta["victorias"] = 1
	Juego.meta["sobrecarga"] = true
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	flujo.empezar(&"rompehielos", 101)
	var jugador: Jugador = flujo.sala.jugador
	var estadisticas: Estadisticas = jugador.estadisticas
	var correcto: bool = jugador.salud.vida == jugador.salud.maxima() and jugador.salud.maxima() >= float(DatosClases.CLASES[&"rompehielos"]["vida"]) + 3.0 * DatosMeta.BONOS[&"defensa_vida"]
	correcto = correcto and estadisticas.obtener(&"epicos") > 0.0 and is_equal_approx(estadisticas.obtener(&"datos"), DatosCombate.ESTADISTICAS[&"datos"] * (1.0 + 3 * DatosMeta.BONOS[&"utilidad_datos"]) * DatosMeta.SOBRECARGA_DATOS)
	correcto = correcto and is_equal_approx(estadisticas.obtener(&"invulnerabilidad"), 0.9)
	correcto = correcto and int(Juego.partida["retiradas"]) == 2 and Juego.partida["exploits"].size() == 1 and Juego.partida["sobrecarga"]
	var exploit: StringName = Juego.partida["exploits"].keys()[0]
	correcto = correcto and DatosExploits.CATALOGO[exploit]["rareza"] == "C"
	flujo.sala._aparecer(&"escaner", Vector2(200, 200))
	for nodo: Node in flujo.sala.get_children():
		if nodo is Enemigo:
			var enemigo: Enemigo = nodo as Enemigo
			var escaner: Dictionary = DatosEnemigos.TIPOS[&"escaner"]
			correcto = correcto and is_equal_approx(enemigo.salud.maxima(), float(escaner["vida"]) * DatosMeta.SOBRECARGA_COMBATE)
			correcto = correcto and is_equal_approx(enemigo.golpe_base().dano, float(escaner["dano"]) * DatosMeta.SOBRECARGA_COMBATE)
	jugador.salud.recibir(Golpe.new(10000))
	correcto = correcto and is_equal_approx(jugador.salud.vida, jugador.salud.maxima() * DatosMeta.BONOS[&"defensa_reinicio"]) and Juego.partida["reinicio_usado"]
	flujo.free()
	Juego.meta = inicial
	return "" if correcto else "Mejoras iniciales, datos, reinicio o escalado de Sobrecarga"
