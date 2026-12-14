extends RefCounted

## Altares corruptos (GDD §14.2): al menos 6 pactos; cada uno da su poder y deja su maldición.

func test_hay_al_menos_seis_pactos_con_texto(_arbol: SceneTree) -> String:
	if DatosSecretos.PACTOS.size() < 6:
		return "Hacen falta 6 pactos o más"
	for id: StringName in DatosSecretos.PACTOS:
		if TranslationServer.translate("PACTO_" + String(id).to_upper()) == "PACTO_" + String(id).to_upper():
			return "Falta el texto del pacto %s" % id
	return ""


func test_cada_pacto(arbol: SceneTree) -> String:
	for id: StringName in DatosSecretos.PACTOS:
		var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"exploits": {"overclock": 1}})
		var jugador: Jugador = flujo.sala.jugador
		jugador.salud.vida = jugador.salud.maxima() * 0.5
		var antes: Dictionary = Juego.partida.duplicate(true)
		var vida_max: float = jugador.salud.maxima()
		var velocidad: float = jugador.estadisticas.obtener(&"velocidad")
		var dashes: int = jugador.dash_maximo()
		var precio: int = Tienda.new().precio(&"curar")
		flujo.exploracion.aceptar_pacto(id)
		var correcto: bool = String(id) in Juego.partida["pactos_aceptados"]
		match id:
			&"furia":
				correcto = correcto and is_equal_approx(float(Juego.partida["dano_extra"]), 0.35) and jugador.salud.maxima() < vida_max
			&"epico_gratis":
				var epicos: int = 0
				for exploit: StringName in Juego.partida["exploits"]:
					epicos += int(DatosExploits.CATALOGO[exploit]["rareza"] == "E")
				correcto = correcto and epicos == 1 and Modificadores.pacto(&"inflacion") and Tienda.new().precio(&"curar") == precio * 2
			&"curacion_total":
				correcto = correcto and is_equal_approx(jugador.salud.vida, jugador.salud.maxima()) and Modificadores.activo(&"sin_curacion") and jugador.salud.sin_curacion
				var vida: float = jugador.salud.vida
				jugador.salud.vida -= 10.0
				jugador.salud.curar(50.0)
				correcto = correcto and is_equal_approx(jugador.salud.vida, vida - 10.0)
			&"prisa":
				correcto = correcto and jugador.estadisticas.obtener(&"velocidad") > velocidad and Modificadores.pacto(&"fragil")
				correcto = correcto and is_equal_approx(jugador.estadisticas.obtener(&"dano_recibido"), 1.0 + DatosSecretos.FRAGIL_DANO_RECIBIDO)
			&"botin":
				correcto = correcto and Juego.partida["bits"] == int(antes["bits"]) + 60 and Modificadores.activo(&"sin_bits")
				correcto = correcto and is_zero_approx(jugador.estadisticas.obtener(&"bits"))
			&"cerrajero":
				correcto = correcto and Juego.partida["llaves"] == 2 and jugador.dash_maximo() == dashes - 1
			&"ciclo":
				correcto = correcto and Juego.partida["nivel"] == int(antes["nivel"]) + 1 and is_equal_approx(Modificadores.escala_enemigos(), DatosSecretos.ENEMIGOS_DUROS)
		flujo.free()
		if not correcto:
			return "Pacto %s" % id
	return ""


func test_altar_acepta_o_rechaza_segun_la_ruta(arbol: SceneTree) -> String:
	var correcto: bool = true
	for ruta: StringName in [&"explorar", &"corta"]:
		var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
		flujo.ruta = ruta
		var altar: Interactuable = EscenarioExploracion.poner(flujo, &"altar", {"pacto": "botin"})
		correcto = correcto and flujo.exploracion.interactuar(altar) and altar.usado
		correcto = correcto and (Juego.partida.get("pactos_aceptados", []).size() == (1 if ruta == &"explorar" else 0))
		flujo.free()
	return "" if correcto else "El altar se usa una vez; explorar acepta y corta rechaza"
