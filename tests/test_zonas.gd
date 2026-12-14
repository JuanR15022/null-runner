extends RefCounted

func test_peligros_avisan_y_actuan_por_zona(arbol: SceneTree) -> String:
	for zona: int in range(1, 4):
		Juego.iniciar_partida(&"rootkit", 70)
		Juego.partida["zona"] = zona
		var sala: Sala = Sala.new()
		sala.clase = &"rootkit"
		sala.control = ControlFuente.new()
		sala.datos = GeneradorSala.generar(&"entrada", zona, 1, Juego.rng)
		var punto: Vector2i = sala.datos.entrada
		sala.datos.poner(punto, DatosSala.Tile.PELIGRO)
		arbol.root.add_child(sala)
		sala.set_physics_process(false)
		var peligro: Peligro = arbol.get_first_node_in_group(&"peligros")
		peligro.set_physics_process(false)
		var vida: float = sala.jugador.salud.vida
		peligro._physics_process(peligro.aviso / 2)
		var correcto: bool = sala.jugador.salud.vida == vida and not sala.jugador.salud.estados.tiene(&"lag")
		correcto = correcto and peligro.forma == (Peligro.Forma.LASER if zona == 1 else Peligro.Forma.BALDOSA)
		peligro._physics_process(peligro.aviso / 2 + 0.01)
		correcto = correcto and (sala.jugador.salud.estados.tiene(&"lag") == (zona == 2)) and ((sala.jugador.salud.vida < vida) == (zona != 2))
		peligro._physics_process(peligro.duracion)
		correcto = correcto and peligro.tiempo < 0 and peligro.esquiva(sala.jugador.global_position) == Vector2.ZERO
		sala.free()
		if not correcto:
			return "Aviso, efecto o reposo del peligro en zona %d" % zona
	return ""

func test_presupuesto_introduccion_y_escalado(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 124)
	var anterior: int = 0
	var escala_anterior: float = 0.0
	for zona: int in range(1, 4):
		for indice: int in [1, 2, 4, 5, 6]:
			var presupuesto: int = GeneradorOleadas.presupuesto(zona, indice)
			if presupuesto <= anterior or (anterior > 0 and presupuesto - anterior > 2):
				return "Salto de presupuesto"
			anterior = presupuesto
			# Fase 7B: el escalado sube sin saltos: cada sala escala más que la anterior y como mucho un 35 % (también al
			# cambiar de sector), y nunca pasa del techo. B-029 (punto 9): sin repetir aquí la fórmula de DatosZonas.
			var escala: float = DatosZonas.escala(zona, indice)
			if escala > DatosBalance.ESCALA_TECHO or DatosZonas.escala_dano(zona, indice) > escala:
				return "Escalado por encima del techo o daño que escala más que la vida"
			if escala_anterior > 0.0 and (escala <= escala_anterior or escala > escala_anterior * (1.0 + DatosBalance.CURVA_SALTO)):
				return "Salto de escalado entre salas seguidas"
			escala_anterior = escala
			for semilla: int in range(15):
				var oleadas: Array[Array] = GeneradorOleadas.generar(&"combate", zona, indice, Juego.rng_mundo(zona, semilla))
				var nuevo: StringName = DatosZonas.presentado(zona, indice)
				if nuevo != &"" and oleadas[0] != [nuevo]:
					return "La primera aparición no enseña al enemigo por separado"
				for oleada: Array in oleadas:
					for id: StringName in oleada:
						if id in DatosZonas.pendientes(zona, indice):
							return "Un tipo nuevo aparece antes de su presentación"
	return ""

func test_maximo_de_tipos_a_distancia_y_presentaciones(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 125)
	for zona: int in range(1, 4):
		var presentados: Array[StringName] = []
		for sala: int in range(1, 7):
			if DatosZonas.presentado(zona, sala) != &"":
				presentados.append(DatosZonas.presentado(zona, sala))
		if presentados.size() != DatosZonas.PRESENTACION[zona - 1].size():
			return "La tabla de presentaciones debe estar ordenada por sala"
		for sala: int in range(1, 7):
			for semilla: int in range(60):
				var oleadas: Array[Array] = GeneradorOleadas.generar(&"combate", zona, sala, Juego.rng_mundo(zona, semilla))
				var suma: int = 0
				for oleada: Array in oleadas:
					var distancia: Array[StringName] = []
					for id: StringName in oleada:
						suma += DatosZonas.COSTES[id]
						if id in DatosZonas.A_DISTANCIA and id not in distancia:
							distancia.append(id)
					if distancia.size() > DatosZonas.MAX_TIPOS_DISTANCIA[zona - 1]:
						return "Demasiados tipos a distancia a la vez en la zona %d" % zona
				if suma != GeneradorOleadas.presupuesto(zona, sala):
					return "La regla de distancia no debe dejar presupuesto sin gastar"
	return ""

func test_peligro_no_se_marca_si_no_se_aplico(arbol: SceneTree) -> String:
	for zona: int in [2, 3]:
		Juego.iniciar_partida(&"rootkit", 71)
		Juego.partida["zona"] = zona
		var sala: Sala = Sala.new()
		sala.clase = &"rootkit"
		sala.control = ControlFuente.new()
		sala.datos = GeneradorSala.generar(&"entrada", zona, 1, Juego.rng)
		sala.datos.poner(sala.datos.entrada, DatosSala.Tile.PELIGRO)
		arbol.root.add_child(sala)
		sala.set_physics_process(false)
		var peligro: Peligro = arbol.get_first_node_in_group(&"peligros")
		peligro.set_physics_process(false)
		var ajuste: Dictionary = DatosZonas.PELIGROS[zona - 1]
		var correcto: bool = is_equal_approx(peligro.golpe.dano, ajuste["dano"])
		var vida: float = sala.jugador.salud.vida
		sala.jugador.salud.invulnerabilidad = 5.0
		peligro._physics_process(peligro.aviso + 0.01)
		correcto = correcto and not peligro._impactado and sala.jugador.salud.vida == vida and not sala.jugador.salud.estados.tiene(&"lag")
		sala.jugador.salud.invulnerabilidad = 0.0
		peligro._physics_process(0.01)
		correcto = correcto and peligro._impactado and ((sala.jugador.salud.vida < vida) == (ajuste["dano"] > 0.0)) and (sala.jugador.salud.estados.tiene(&"lag") == (ajuste["estado"] == &"lag"))
		sala.free()
		if not correcto:
			return "El peligro de la zona %d debe esperar a que el daño o el estado se apliquen" % zona
	return ""

func test_dano_de_peligro_escala_por_zona(_arbol: SceneTree) -> String:
	var anterior: float = -1.0
	for zona: int in range(1, 4):
		var ajuste: Dictionary = DatosZonas.PELIGROS[zona - 1]
		if ajuste["estado"] == &"" and float(ajuste["dano"]) <= anterior:
			return "El daño de los peligros debe crecer con la zona"
		if ajuste["estado"] == &"":
			anterior = ajuste["dano"]
	return ""
