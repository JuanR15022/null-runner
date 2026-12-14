extends RefCounted

func test_coste_y_disponibilidad(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 912)
	for zona: int in range(1, 4):
		for paso: int in range(1, 7):
			var oleadas: Array[Array] = GeneradorOleadas.generar(&"combate", zona, paso, Juego.rng_mundo(zona, paso))
			if oleadas.size() < DatosZonas.OLEADAS_MIN or oleadas.size() > DatosZonas.OLEADAS_MAX:
				return "Cantidad de oleadas"
			var suma: int = 0
			for mezcla: Array in oleadas:
				if mezcla.is_empty():
					return "Oleada vacía"
				for tipo: StringName in mezcla:
					if not DatosEnemigos.GUIONES.has(tipo) or not DatosZonas.PESOS[zona - 1].has(tipo):
						return "Enemigo ajeno a la zona"
					suma += DatosZonas.COSTES[tipo]
			if suma != GeneradorOleadas.presupuesto(zona, paso):
				return "Presupuesto incorrecto"
	return ""

func test_reutilizar_apariciones(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 912)
	var sala: Sala = Sala.new()
	sala.clase = &"rootkit"
	sala.control = ControlFuente.new()
	arbol.root.add_child(sala)
	sala.oleadas = [[&"escaner", &"centinela", &"escaner"]]
	sala.datos.apariciones.resize(1)
	sala._preparar_oleada()
	var cantidad: int = 0
	for hijo: Node in sala.get_children():
		if hijo is AvisoAparicion and hijo.position == sala.datos.centro(sala.datos.apariciones[0]):
			cantidad += 1
	sala.free()
	return "" if cantidad == 3 else "La oleada perdió avisos al reciclar puntos"
