extends RefCounted

func test_diez_mil_tiradas(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 248)
	var base: Estadisticas = Estadisticas.new()
	var gestor: GestorExploits = GestorExploits.new(base)
	Juego.partida["exploits"][&"ram_extra"] = 3
	var epicos: Array[int] = [0, 0]
	var clases: Dictionary = {}
	for lote: int in range(2):
		if lote == 1:
			base.modificar(&"prueba", &"suerte", 3)
			Juego.partida["artefactos"].append(&"semilla_rota")
		for tirada: int in range(5000):
			var opciones: Array[StringName] = gestor.ofrecer(Juego.rng)
			var vistos: Dictionary = {}
			if opciones.size() != 3 + lote:
				return "Cantidad incorrecta"
			for id: StringName in opciones:
				if vistos.has(id) or id == &"ram_extra":
					return "Repetición o nivel máximo"
				vistos[id] = true
				var rareza: String = DatosExploits.CATALOGO[id]["rareza"]
				clases[rareza] = true
				epicos[lote] += int(rareza == "E")
	return "" if clases.size() == 3 and epicos[1] * 3 > epicos[0] * 4 else "La suerte debe aumentar la proporción de épicos"

func test_retirada_y_eleccion_del_bot(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 701)
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	flujo.continuar(Juego.partida)
	var gestor: GestorExploits = flujo.sala.jugador.gestor
	gestor.aplicar(&"sobrecalentar")
	var opciones: Array[StringName] = [&"overclock", &"ping_alto", &"perforar"]
	var correcta: bool = ControlBot.elegir_exploit(gestor, opciones) == &"ping_alto"
	flujo.ofertas.assign(opciones)
	Juego.partida["retiradas"] = 1
	var recibidas: Array[StringName] = []
	flujo.elegir_exploit.connect(func(ids: Array[StringName]) -> void: recibidas.assign(ids))
	flujo.retirar_oferta()
	correcta = correcta and Juego.partida["retiradas"] == 0 and recibidas == flujo.ofertas and recibidas.size() == 3
	for id: StringName in flujo.ofertas:
		correcta = correcta and not id in opciones
	var ultimas: Array[StringName] = flujo.ofertas.duplicate()
	flujo.retirar_oferta()
	correcta = correcta and flujo.ofertas == ultimas
	flujo.free()
	return "" if correcta else "La re-tirada o la preferencia por sinergias falló"

func test_proporciones_de_rareza_y_afinidad(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 259)
	var gestor: GestorExploits = GestorExploits.new(Estadisticas.new())
	Juego.partida["exploits"][&"buffer_overflow"] = DatosExploits.MAXIMO
	var muestras: Dictionary = {"C": 0, "R": 0, "E": 0}
	var afines: int = 0
	var peso_afin: float = 0.0
	var peso_total: float = 0.0
	for id: StringName in DatosExploits.CATALOGO:
		var fila: Dictionary = DatosExploits.CATALOGO[id]
		if fila["rareza"] == "C" and id != &"buffer_overflow" and DatosExploits.permitido(id, gestor.clase):
			var peso: float = 1.0 + (DatosExploits.PESO_ETIQUETA if "ATQ" in fila["etiquetas"] else 0.0)
			peso_total += peso
			if "ATQ" in fila["etiquetas"]:
				peso_afin += peso
	for i: int in range(10000):
		var id: StringName = gestor.ofrecer(Juego.rng, 1)[0]
		var fila: Dictionary = DatosExploits.CATALOGO[id]
		muestras[fila["rareza"]] += 1
		afines += int(fila["rareza"] == "C" and "ATQ" in fila["etiquetas"])
	var correcto: bool = absf(muestras["R"] / 10000.0 - DatosExploits.PESO_RARO) < 0.015
	correcto = correcto and absf(muestras["E"] / 10000.0 - DatosExploits.PESO_EPICO) < 0.012
	return "" if correcto and absf(float(afines) / muestras["C"] - peso_afin / peso_total) < 0.014 else "Distribución de rarezas o afinidad"
