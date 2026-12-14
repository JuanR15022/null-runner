extends RefCounted

## V2-3: consumibles (1 ranura, hasta 2 cargas del mismo): recibir, usar cada uno (con su efecto), cofres y el bot.

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")


func test_ranura_y_cargas(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 1)
	if Consumibles.actual() != &"" or Consumibles.recibir(&"humo") != 1 or Consumibles.recibir(&"humo") != 2 or Consumibles.recibir(&"humo") != 2:
		return "Hasta 2 cargas del mismo"
	if Consumibles.cabe(&"humo") or not Consumibles.cabe(&"bomba_logica"):
		return "La ranura llena del mismo no cabe más; otro sí (lo cambia)"
	Consumibles.recibir(&"bomba_logica")
	if Consumibles.actual() != &"bomba_logica" or int(Juego.partida["consumible_cargas"]) != 1:
		return "Recibir otro cambia el de la ranura"
	return ""


func _escena(arbol: SceneTree) -> Node2D:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, &"hacha")
	return escena


func test_cada_consumible_hace_su_efecto(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol)
	var jugador: Jugador = escena.jugador
	var cerca: Enemigo = escena.blanco(Vector2(40, 0))
	var lejos: Enemigo = escena.blanco(Vector2(400, 0))
	await escena.esperar(arbol, 1)
	# Parche rápido: cura el 30 % (no se gasta con la vida llena).
	Consumibles.recibir(&"parche_rapido", 2)
	if Consumibles.usar(jugador) or int(Juego.partida["consumible_cargas"]) != 2:
		escena.free()
		return "El parche no se gasta con la vida llena"
	jugador.salud.vida = 10.0
	Consumibles.usar(jugador)
	if not is_equal_approx(jugador.salud.vida, 10.0 + jugador.salud.maxima() * DatosConsumibles.PARCHE_CURA) or int(Juego.partida["consumible_cargas"]) != 1:
		escena.free()
		return "Parche rápido: cura el 30 %"
	# Bomba lógica: 6× el golpe del arma de base a los de cerca.
	Consumibles.recibir(&"bomba_logica")
	Consumibles.usar(jugador)
	var esperado: float = DatosArmas.dano_relativo(DatosConsumibles.BOMBA_MULTIPLO, jugador.clase)
	if not is_equal_approx(escena.perdido(cerca), esperado) or escena.perdido(lejos) > 0.0 or Consumibles.actual() != &"":
		escena.free()
		return "Bomba lógica: %.1f a los de cerca (hizo %.1f)" % [esperado, escena.perdido(cerca)]
	# Congelar reloj: Lag fuerte a todos y las balas enemigas frenadas.
	var bala: Proyectil = Proyectil.new()
	bala.configurar(Vector2(200, 0), Vector2.LEFT, 100.0, Golpe.new(1.0), false)
	escena.add_child(bala)
	Consumibles.recibir(&"congelar_reloj")
	Consumibles.usar(jugador)
	if not (lejos.salud.estados.tiene(&"lag") and cerca.salud.estados.tiene(&"lag")) or not is_equal_approx(bala.rapidez, 100.0 * DatosConsumibles.RELOJ_BALAS):
		escena.free()
		return "Congelar reloj: Lag a todos y balas lentas"
	# Humo: 2 s invisible e invulnerable a balas, no al cuerpo a cuerpo.
	Consumibles.recibir(&"humo")
	Consumibles.usar(jugador)
	var vida: float = jugador.salud.vida
	var disparo: Proyectil = Proyectil.new()
	disparo.configurar(jugador.global_position + Vector2(-30, 0), Vector2.RIGHT, 300.0, Golpe.new(5.0), false)
	escena.add_child(disparo)
	await escena.esperar(arbol, 12)
	var esquiva: bool = jugador.humo > 0.0 and jugador.camuflaje > 0.0 and is_equal_approx(jugador.salud.vida, vida)
	jugador.salud.invulnerabilidad = 0.0
	var golpe: Golpe = Golpe.new(5.0)
	jugador.salud.recibir(golpe)
	var cuerpo: bool = jugador.salud.vida < vida
	var informe: Dictionary = Juego.partida.get("informe_armas", {}).get("consumibles", {})
	escena.free()
	if not esquiva or not cuerpo:
		return "Humo: las balas lo atraviesan y el cuerpo a cuerpo no"
	return "" if informe.size() == DatosConsumibles.IDS.size() else "El informe no contó los consumibles usados: %s" % str(informe)


func test_el_bot_usa_consumibles(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol)
	var jugador: Jugador = escena.jugador
	Consumibles.recibir(&"parche_rapido")
	var sano: bool = not Consumibles.quiere_bot(jugador)
	jugador.salud.vida = jugador.salud.maxima() * 0.2
	var herido: bool = Consumibles.quiere_bot(jugador)
	Consumibles.recibir(&"bomba_logica")
	for i: int in range(DatosConsumibles.BOT_BOMBA_ENEMIGOS):
		escena.blanco(Vector2(30, -30 + i * 20))
	var rodeado: bool = Consumibles.quiere_bot(jugador)
	escena.free()
	return "" if sano and herido and rodeado else "El bot cura con poca vida y tira la bomba rodeado"


func test_cofres_sueltan_consumibles(arbol: SceneTree) -> String:
	# En muchas semillas, alrededor del 20 % de los cofres deja un consumible.
	var con: int = 0
	var total: int = 120
	for semilla: int in range(total):
		Juego.iniciar_partida(&"rompehielos", semilla)
		Juego.partida["sala"] = 1
		Juego.partida["nodo"] = 1
		var flujo: Partida = Partida.new()
		flujo.persistir = false
		flujo.historia = {}
		arbol.root.add_child(flujo)
		flujo.continuar(Juego.partida)
		var cofre: Interactuable = Interactuable.new()
		cofre.tipo = &"cofre"
		cofre.position = flujo.sala.jugador.position
		flujo.sala.add_child(cofre)
		flujo.armeria.tras_cofre(cofre)
		con += int(Consumibles.actual() != &"")
		flujo.free()
	var fraccion: float = float(con) / total
	return "" if absf(fraccion - DatosConsumibles.PROB_COFRE) < 0.08 else "Los cofres dan consumible al %.0f %%" % (fraccion * 100.0)
