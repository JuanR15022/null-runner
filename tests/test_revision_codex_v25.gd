extends RefCounted

## V2.5 · Revisión de otra familia (Codex, 20261130-011103-codex-9715), P2/P3 confirmados y arreglados:
## - Una ranura con la historia ilegible pero la partida Arcade válida no pierde el Arcade al guardar (P2 guardado n.º 1).
## - Un `.bak` válido de una copia o borrado anterior no se pisa con el archivo dañado (P2 guardado n.º 2).
## - Una partida de un mapa anterior que se recoloca deja armas del suelo, cofres y PROXY de la sala vieja (P2 generador).
## - El cierre de un modal no se traga la primera pulsación nueva del jugador (P2 dash al reanudar).
## - Esc/Atrás cierra la lista de opciones de una cerradura (P3 diálogo).
## - «Probar mando» dice «sin mando» al desconectarse el único (P3 prueba_mando).
## 2.ª ronda: el Sprint conserva su recorrido al recolocar por mapa (B-084) y la historia rescatada, su fecha (B-085).

const CARPETA: String = "user://prueba_revision_codex"


func _limpiar() -> void:
	if DirAccess.dir_exists_absolute(CARPETA):
		for archivo: String in DirAccess.get_files_at(CARPETA):
			DirAccess.remove_absolute(CARPETA.path_join(archivo))
		DirAccess.remove_absolute(CARPETA)
	for sufijo: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(CARPETA + sufijo):
			DirAccess.remove_absolute(CARPETA + sufijo)


func _texto(ruta: String, contenido: String) -> void:
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(contenido)
	archivo.close()


## Un archivo de guardado con la historia ilegible y un Arcade válido: al guardar la meta, el Arcade sigue ahí y el `.bak`
## con lo dañado queda solo la primera vez (un `.bak` anterior no se pisa).
func test_hueco_arcade_sobrevive_a_la_historia_ilegible(_arbol: SceneTree) -> String:
	_limpiar()
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var arcade: Dictionary = Juego.datos_iniciales(&"script_kiddie", 77)
	arcade["modo"] = String(DatosArcade.INFINITO)
	arcade["arcade"] = {"modo": String(DatosArcade.INFINITO), "oleada": 5, "puntos": 900}
	var bueno: Dictionary = Guardado.nuevo()
	bueno["partida_arcade"] = arcade
	var ruta: String = CARPETA.path_join("ranura_1.json")
	if Guardado.escribir(bueno, ruta) != OK:
		_limpiar()
		return "No pudo crear el guardado de prueba"
	# La historia se daña (el hueco `partida` deja de ser una partida válida) pero el Arcade sigue siendo legible.
	var roto: Dictionary = bueno.duplicate(true)
	roto["partida"] = "no es una partida"
	_texto(ruta, JSON.stringify(roto, "", true, true))
	var base: Dictionary = Guardado._base_con_partidas(ruta)
	var correcto: bool = base.get("partida_arcade") is Dictionary and int((base["partida_arcade"] as Dictionary)["arcade"]["oleada"]) == 5
	correcto = correcto and base.get("partida") == null
	# Sin `.bak` previo se guarda una copia de lo dañado; con uno previo no se pisa.
	var danado: String = FileAccess.get_file_as_string(ruta)
	Guardado._base_con_partidas(ruta)
	correcto = correcto and FileAccess.get_file_as_string(ruta + ".bak") == danado
	_texto(ruta + ".bak", "copia anterior buena")
	Guardado._base_con_partidas(ruta)
	correcto = correcto and FileAccess.get_file_as_string(ruta + ".bak") == "copia anterior buena"
	_limpiar()
	return "" if correcto else "Guardar con la historia ilegible perdió el Arcade o pisó el .bak anterior"


## Continuar una partida de un mapa anterior (recolocada) no deja armas del suelo, cofres ni PROXY de la sala vieja.
func test_recolocar_mapa_limpia_armas_y_proxy(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, "res://logs/prueba_revision_codex.tmp", false)
	var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 909)
	datos.merge({"zona": 1, "sala": 4, "nodo": 4, "mapa_version": DatosMapa.VERSION - 1,
		"armas_sala": [{"arma": {}, "x": 3, "y": 3, "fuente": "cofre"}], "cofres_arma_sala": [{"x": 4, "y": 4, "rareza": "rara"}],
		"comerciante": {"zona": 1, "nodo": 4, "x": 7, "y": 2, "tienda": {"articulos": {}}}}, true)
	flujo.continuar(datos)
	var partida: Dictionary = Juego.partida
	var correcto: bool = int(partida["mapa_version"]) == DatosMapa.VERSION and (partida["armas_sala"] as Array).is_empty()
	correcto = correcto and (partida["cofres_arma_sala"] as Array).is_empty()
	var comerciante: Dictionary = partida.get("comerciante", {})
	correcto = correcto and not comerciante.has("nodo") and not comerciante.has("x") and not comerciante.has("tienda")
	flujo.free()
	return "" if correcto else "La recolocación de mapa dejó armas, cofres o PROXY de la sala anterior"


## Cerrar un modal marca el fotograma actual: una pulsación nueva del jugador justo después ya no se consume.
func test_cerrar_modal_no_consume_la_pulsacion_siguiente(arbol: SceneTree) -> String:
	var control: ControlHumano = ControlHumano.new()
	control._ultimo_fotograma = Engine.get_physics_frames() - 5
	control.bloquear_acciones_del_modal()
	var correcto: bool = control._ultimo_fotograma == Engine.get_physics_frames()
	# Una acción que no estaba pulsada al cerrar no queda consumida.
	correcto = correcto and not control.consumida(&"dash")
	await arbol.physics_frame
	control._actualizar_consumo()
	correcto = correcto and not control.consumida(&"dash")
	return "" if correcto else "El cierre del modal deja consumida una pulsación nueva"


## Esc/Atrás en la lista de opciones de una cerradura elige la salida explícita (la clave `salir`).
func test_escape_cierra_las_opciones_de_la_cerradura(arbol: SceneTree) -> String:
	var dialogo: Dialogo = Dialogo.new()
	arbol.root.add_child(dialogo)
	var elegido: Array[StringName] = []
	dialogo.terminado.connect(func(id: StringName) -> void: elegido.append(id))
	dialogo.mostrar([{"quien": &"sistema", "texto": "CERRADURA_COFRE", "opciones": [
		{"id": &"llave", "texto": "CERRADURA_LLAVE", "args": [1]},
		{"id": &"salir", "texto": "CERRADURA_SALIR"},
	]}])
	var evento: InputEventAction = InputEventAction.new()
	evento.action = "ui_cancel"
	evento.pressed = true
	dialogo._input(evento)
	var correcto: bool = elegido == [&"salir"] and not dialogo._abierto
	dialogo.free()
	return "" if correcto else "Esc no eligió la salida de la cerradura"


## Sin ningún mando conectado, «Probar mando» dice «sin mando» aunque el último dispositivo siga recordado.
func test_prueba_mando_sin_ninguno_conectado(arbol: SceneTree) -> String:
	# El registro de «Probar mando» va a la carpeta de la prueba, no a la del jugador (igual que test_prueba_mando).
	var ruta_guardada: String = PruebaMando.ruta_log
	PruebaMando.ruta_log = CARPETA + "/mando.log"
	var prueba: PruebaMando = PruebaMando.new()
	arbol.root.add_child(prueba)
	var previos: Array[int] = ControlHumano.mandos_simulados.duplicate()
	var previo_disp: int = ControlHumano.dispositivo_mando
	ControlHumano.mandos_simulados.assign([])
	ControlHumano.dispositivo_mando = 0
	await arbol.process_frame
	var d: Dictionary = prueba.lectura()
	var correcto: bool = bool(d["sin_mando"])
	ControlHumano.dispositivo_mando = previo_disp
	ControlHumano.mandos_simulados.assign(previos)
	prueba.queue_free()
	PruebaMando.ruta_log = ruta_guardada
	return "" if correcto else "Con el mando desconectado la pantalla no dice «sin mando»"


## 2.ª ronda (B-084): la recolocación por versión de mapa no devuelve a la entrada una partida del Sprint (su recorrido no
## usa MapaSector), pero sí olvida lo que la sala guardaba por casilla. La historia sí se recoloca al inicio del sector.
func test_recolocar_mapa_conserva_el_recorrido_del_sprint(arbol: SceneTree) -> String:
	var fallos: Array[String] = []
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, "res://logs/prueba_revision_codex.tmp", false)
	var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 910)
	datos.merge({"modo": String(DatosArcade.SPRINT), "arcade": MarcadorArcade.nuevo(DatosArcade.SPRINT),
		"zona": Modo.zona_sprint(910), "sala": 3, "nodo": 3, "visitados": [0, 1, 2, 3], "despejada": true,
		"mapa_version": DatosMapa.VERSION - 1, "usados_sala": ["3,3"], "armas_sala": [{"arma": {}, "x": 0, "y": 0}]}, true)
	flujo.continuar(datos)
	var partida: Dictionary = Juego.partida
	if int(partida["sala"]) != 3 or int(partida["nodo"]) != 3 or (partida["visitados"] as Array).size() != 4:
		fallos.append("el Sprint volvió a la entrada (sala %d, nodo %d)" % [int(partida["sala"]), int(partida["nodo"])])
	# Lo guardado por casilla no se pierde: el arma del suelo vuelve en una casilla libre de la sala nueva (aquí, la
	# esquina (0, 0), que es pared).
	var armas: Array = partida["armas_sala"]
	if int(partida["mapa_version"]) != DatosMapa.VERSION or not (partida["usados_sala"] as Array).is_empty() \
			or partida.has("recolocar_sala") or armas.size() != 1 \
			or Vector2i(int(armas[0]["x"]), int(armas[0]["y"])) == Vector2i.ZERO:
		fallos.append("el Sprint no recolocó lo guardado por casilla (%s)" % str(armas))
	flujo.free()
	# El Infinito (arena sin puertas) no cambia nada: el puesto de PROXY del descanso sigue con su surtido.
	flujo = EscenarioGuardado.nueva_partida(arbol, "res://logs/prueba_revision_codex.tmp", false)
	datos = Juego.datos_iniciales(&"rootkit", 912)
	datos.merge({"modo": String(DatosArcade.INFINITO), "arcade": MarcadorArcade.nuevo(DatosArcade.INFINITO),
		"zona": ArenaInfinita.zona(1), "sala": 0, "nodo": 1, "despejada": true, "mapa_version": DatosMapa.VERSION - 1,
		"comerciante": {"zona": ArenaInfinita.zona(1), "nodo": 1, "x": 7, "y": 5, "tienda": {"articulos": {}}}}, true)
	flujo.continuar(datos)
	var puesto: Dictionary = Juego.partida.get("comerciante", {})
	if int(Juego.partida["nodo"]) != 1 or int(puesto.get("nodo", -1)) != 1 or not puesto.has("tienda") or int(puesto.get("x", -1)) != 7:
		fallos.append("el Infinito perdió su tramo o el puesto de PROXY (%s)" % str(puesto))
	flujo.free()
	flujo = EscenarioGuardado.nueva_partida(arbol, "res://logs/prueba_revision_codex.tmp", false)
	datos = Juego.datos_iniciales(&"rootkit", 911)
	datos.merge({"zona": 1, "sala": 4, "nodo": 4, "mapa_version": DatosMapa.VERSION - 1}, true)
	flujo.continuar(datos)
	if int(Juego.partida["sala"]) != 0 or int(Juego.partida["nodo"]) != 0:
		fallos.append("la historia de un mapa anterior no se recolocó al inicio del sector")
	flujo.free()
	return "; ".join(fallos)


## 2.ª ronda (B-085): si el archivo está dañado (aquí la meta) y se rescata la historia, su `guardada_en` es la del JSON, no la
## fecha del archivo (que movería esta campaña por delante de la última jugada en «Continuar»).
func test_historia_rescatada_conserva_su_fecha(_arbol: SceneTree) -> String:
	_limpiar()
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var bueno: Dictionary = Guardado.nuevo()
	bueno["partida"] = Juego.datos_iniciales(&"script_kiddie", 78)
	bueno["guardada_en"] = 1000.0
	var ruta: String = CARPETA.path_join("ranura_1.json")
	var roto: Dictionary = bueno.duplicate(true)
	roto["meta"] = "dañada"
	_texto(ruta, JSON.stringify(roto, "", true, true))
	var estado: Dictionary = Guardado._examinar_archivo(ruta)
	var base: Dictionary = Guardado._base_con_partidas(ruta)
	var correcto: bool = estado["fallo"] == "corrupto" and base.get("partida") is Dictionary
	correcto = correcto and is_equal_approx(float(base.get("guardada_en", 0.0)), 1000.0)
	_limpiar()
	return "" if correcto else "La historia rescatada perdió su fecha (fallo %s, guardada_en %s)" % [estado["fallo"], str(base.get("guardada_en"))]
