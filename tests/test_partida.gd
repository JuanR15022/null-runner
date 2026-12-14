extends RefCounted

## V2-pulido: antes compartía Juego.meta y Guardado.historia con las demás pruebas: corrida sola, la victoria pagaba
## además el logro «primera victoria» (+50 datos) y fallaba; y dejaba ese logro en la historia global. Ahora usa una
## meta y una historia propias (con los logros ya cobrados, para medir solo el abono de la partida) y restaura la meta.
func test_puerta_transicion_y_abono_unico(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = (Guardado.nuevo()["meta"] as Dictionary).duplicate(true)
	var meta: Dictionary = Juego.meta.duplicate(true)
	var historia: Dictionary = (Guardado.nuevo()["historia"] as Dictionary).duplicate(true)
	for id: StringName in DatosLogros.LOGROS:
		historia["logros"].append(String(id))
	var correcto: bool = true
	for zona: int in [1, 3]:
		var flujo: Partida = Partida.new()
		flujo.persistir = false
		flujo.historia = historia
		arbol.root.add_child(flujo)
		var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 210)
		datos.merge({"zona": zona, "sala": 7, "datos": 9}, true)
		flujo.continuar(datos)
		var sala: Sala = flujo.sala
		sala.despejada = true
		sala.jugador.global_position = sala.puertas[0].global_position
		var golpe: Golpe = Golpe.new(2000)
		golpe.etiquetas.append(&"periodico")
		correcto = correcto and flujo.usar_puerta(0) and not flujo.usar_puerta(0)
		sala.jugador.salud.recibir(golpe)
		await arbol.process_frame
		correcto = correcto and Juego.partida["danos"].size() == 1
		if zona == 1:
			correcto = correcto and not flujo.acabada and Juego.partida["zona"] == 2 and Juego.partida["sala"] == 0 and flujo.sala.jugador.salud.vida > 0
		else:
			correcto = correcto and flujo.acabada and Juego.meta["datos"] == meta["datos"] + 9 and Juego.meta["victorias"] == meta["victorias"] + 1
		flujo.free()
	Juego.meta = meta_previa
	return "" if correcto else "Registro duplicado, zona siguiente o abono de victoria"

func test_entrada_cura_una_vez_y_prevision_de_cada_rama(arbol: SceneTree) -> String:
	for rama: int in range(3):
		var flujo: Partida = Partida.new()
		flujo.persistir = false
		arbol.root.add_child(flujo)
		var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 211)
		datos["artefactos"] = ["antena", "copia_seguridad"]
		datos["vida"] = 50
		flujo.continuar(datos)
		var sala: Sala = flujo.sala
		if rama >= sala.puertas.size():
			flujo.free()
			continue
		var correcto: bool = sala.jugador.salud.vida == 50 and sala.puertas.size() == sala.previsiones.size()
		# Con la antena cada puerta anuncia los tipos de sala que hay detrás de su destino.
		var prevista: Array = sala.previsiones[rama]
		sala.despejada = true
		sala.jugador.position = sala.puertas[rama].position
		correcto = correcto and flujo.usar_puerta(rama)
		await arbol.process_frame
		correcto = correcto and Array(flujo.sala.tipos_destino) == prevista and is_equal_approx(flujo.sala.jugador.salud.vida, 50.0 + flujo.sala.jugador.salud.maxima() * DatosArtefactos.COPIA_CURA)
		flujo.free()
		if not correcto:
			return "La previsión o la cura no corresponde a la rama %d" % rama
	return ""

func test_partida_normal_revivir_dos_veces(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	var historia_previa: Dictionary = Guardado.historia.duplicate(true)
	Juego.meta = (Guardado.nuevo()["meta"] as Dictionary).duplicate(true)
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.bot = true
	flujo.historia = (Guardado.nuevo()["historia"] as Dictionary).duplicate(true)
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(&"script_kiddie", 86)
	datos["exploits"] = {"segunda_vida": 1}
	datos["meta_nodos"] = {"defensa_reinicio": 1}
	flujo.continuar(datos)
	var salud: Salud = flujo.sala.jugador.salud
	var correcto: bool = not salud.inmortal
	for i: int in range(3):
		salud.invulnerabilidad = 0
		salud.recibir(Golpe.new(200))
		correcto = correcto and flujo.acabada == (i == 2)
	correcto = correcto and Juego.partida["segunda_vida_usada"] and Juego.partida["reinicio_usado"]
	flujo.free()
	Juego.meta = meta_previa
	Guardado.historia.clear()
	Guardado.historia.merge(historia_previa)
	return "" if correcto else "Segunda vida y reinicio deben agotarse en orden"
