extends RefCounted

## Fase 4B: el modo de capturas (`-- --perf --escena=...`) monta cada escena sin jugar a mano. En headless no se guarda
## ninguna imagen, pero cada escena debe montarse sin errores y mostrar lo que toca.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _montar(arbol: SceneTree, escena: String, extra: PackedStringArray = []) -> Array:
	var main: PantallaPrincipal = PRINCIPAL.instantiate() as PantallaPrincipal
	main.persistir = false
	arbol.root.add_child(main)
	var perf: ModoPerf = ModoPerf.new()
	perf.salir = false
	perf.argumentos = PackedStringArray(["--perf", "--escena=" + escena]) + extra
	main.add_child(perf)
	for fotograma: int in range(6):
		await arbol.physics_frame
	return [main, perf]


func _comprobar(escena: String, main: PantallaPrincipal, perf: ModoPerf) -> bool:
	if not perf.montada:
		return false
	match escena:
		"sala":
			return is_instance_valid(perf._flujo) and perf._flujo.sala.tipo == &"combate"
		"jefe":
			return is_instance_valid(perf._flujo) and perf._flujo.sala.tipo == &"jefe"
		"arcade":
			return is_instance_valid(perf._flujo) and perf._flujo.sala.tipo == &"arena" and perf._flujo.modo.arcade()
		"estres_dash":
			return is_instance_valid(perf._flujo) and is_instance_valid(perf._sala) and perf._sala.tipo == &"combate"
		"hub":
			return main.flujo.hub
		"mando":
			return main.flujo.sala.tipo == &"combate" and ControlHumano.mando_activo
		"minimapa":
			return main.flujo.sala.tipo == &"combate" and is_instance_valid(main._hud) and main._hud.tiene_minimapa()
		"dialogo":
			return is_instance_valid(main._dialogo) and main._dialogo.abierto()
		"cinematica_intro", "final_a", "final_b", "final_c", "poscreditos", "creditos":
			return is_instance_valid(main._cine)
		"cine_root", "cine_root_fuera":
			# V2.2: el código en vivo sobre NULL en una sala (en headless la cinemática acaba sola y vuelve el juego).
			return main.flujo.sala.tipo == &"combate" and Juego.prueba and ModoPrueba.encendido() == (escena == "cine_root") and not main.get_tree().paused
	return is_instance_valid(main._panel)


func test_cada_escena_se_monta(arbol: SceneTree) -> String:
	var historia: Dictionary = Guardado.historia.duplicate(true)
	var meta: Dictionary = Juego.meta.duplicate(true)
	var fallidas: PackedStringArray = []
	for escena: String in DatosArte.ESCENAS_CAPTURA:
		var montaje: Array = await _montar(arbol, escena)
		var main: PantallaPrincipal = montaje[0]
		if not _comprobar(escena, main, montaje[1]):
			fallidas.append(escena)
		main.free()
		arbol.paused = false
	Guardado.historia.clear()
	Guardado.historia.merge(historia)
	Juego.meta = meta
	return "" if fallidas.is_empty() else "No se montan: " + ", ".join(fallidas)


func test_opciones_de_zona_jefe_clase_y_arma(arbol: SceneTree) -> String:
	var montaje: Array = await _montar(arbol, "jefe", PackedStringArray(["--jefe=archivista", "--arma=escopeta"]))
	var perf: ModoPerf = montaje[1]
	var correcto: bool = perf.zona == 2 and perf.clase == &"script_kiddie" and int(Juego.partida["zona"]) == 2
	correcto = correcto and perf._flujo.sala.tipo == &"jefe" and perf._flujo.sala.jugador.arma == &"escopeta"
	(montaje[0] as Node).free()
	montaje = await _montar(arbol, "sala", PackedStringArray(["--zona=3", "--clase=rootkit"]))
	perf = montaje[1]
	correcto = correcto and int(Juego.partida["zona"]) == 3 and perf._flujo.sala.clase == &"rootkit" and perf._flujo.sala.tipo == &"combate"
	(montaje[0] as Node).free()
	arbol.paused = false
	return "" if correcto else "--jefe, --zona, --clase y --arma deben llegar a la escena montada"


func test_nodo_de_tipo_en_el_mapa(_arbol: SceneTree) -> String:
	var mapa: Dictionary = MapaSector.generar(1, Juego.rng_mundo(1, DatosMapa.FLUJO_MAPA))
	var tienda: int = ModoPerf.nodo_de_tipo(mapa, &"tienda")
	var combate: int = ModoPerf.nodo_de_tipo(mapa, &"combate")
	var correcto: bool = ModoPerf.nodo_de_tipo(mapa, &"jefe") == int(mapa["jefe"])
	correcto = correcto and mapa["nodos"][combate]["tipo"] == &"combate" and int(mapa["nodos"][combate]["col"]) >= 1
	correcto = correcto and mapa["nodos"][tienda]["tipo"] in [&"tienda", &"combate"]
	return "" if correcto else "nodo_de_tipo debe encontrar jefe, combate y tienda"
