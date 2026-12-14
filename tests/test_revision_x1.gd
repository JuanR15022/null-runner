extends RefCounted

## Revisión de la fase X1: B-006 (recargar no repite), B-007 (atajo que acorta), B-008 (eventos con coste),
## B-010 (duración real de los efectos temporales) y los puntos P3 6–12.

const RUTA: String = "user://prueba_revision_x1.json"


func _limpiar() -> void:
	for ruta: String in [RUTA, RUTA + ".tmp"]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


## B-006: tras coger un fragmento, salir y continuar no lo repite (la partida guarda los objetos usados).
func test_recargar_no_repite_fragmentos(arbol: SceneTree) -> String:
	_limpiar()
	var hallado: Dictionary = EscenarioExploracion.buscar(&"memoria")
	var historia: Dictionary = {"fragmentos": [], "series": [], "escondidos": {}, "escondidos_hub": [], "dialogos_vistos": {}}
	var meta: Dictionary = Juego.meta.duplicate(true)
	var original: Dictionary = Guardado.historia.duplicate(true)
	var flujo: Partida = Partida.new()
	flujo.ruta_guardado = RUTA
	flujo.historia = historia
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", hallado["semilla"])
	datos.merge({"zona": hallado["zona"], "sala": hallado["nodo"]["col"], "nodo": hallado["nodo"]["id"]}, true)
	flujo.continuar(datos)
	# En el juego solo se interactúa con la sala despejada; el punto de control se guarda al quedar estable.
	await EscenarioExploracion.esperar_despejada(flujo, arbol)
	var fragmento: Interactuable = EscenarioExploracion.objetos(flujo, &"fragmento")[0]
	flujo.exploracion.interactuar(fragmento)
	await EscenarioExploracion.esperar_guardado(flujo, arbol)
	var tenidos: int = historia["fragmentos"].size()
	var guardada: Variant = Guardado.leer(RUTA)["partida"]
	flujo.free()
	var correcto: bool = tenidos == 1 and guardada is Dictionary and not (guardada as Dictionary).get("usados_sala", []).is_empty()
	var otro: Partida = Partida.new()
	otro.ruta_guardado = RUTA
	otro.persistir = false
	otro.historia = historia
	arbol.root.add_child(otro)
	otro.continuar(guardada)
	var repetido: Interactuable = EscenarioExploracion.objetos(otro, &"fragmento")[0]
	correcto = correcto and repetido.usado and not otro.exploracion.interactuar(repetido) and historia["fragmentos"].size() == 1
	otro.free()
	_limpiar()
	Guardado.historia.clear()
	Guardado.historia.merge(original)
	Juego.meta = meta
	return "" if correcto else "Continuar repitió el fragmento"


## B-007: el atajo salta una columna real y el camino con atajo es una sala más corto.
func test_atajo_acorta_el_camino(_arbol: SceneTree) -> String:
	var vistos: int = 0
	for semilla: int in range(300):
		Juego.iniciar_partida(&"rootkit", semilla * 31 + 7)
		var mapa: Dictionary = MapaSector.generar(1, Juego.rng_mundo(1, DatosMapa.FLUJO_MAPA), [&"atajo"])
		for id: int in mapa["nodos"]:
			var nodo: Dictionary = mapa["nodos"][id]
			if nodo["tipo"] != &"atajo":
				continue
			vistos += 1
			for salida: int in nodo["salidas"]:
				if mapa["nodos"][salida]["col"] - nodo["col"] != DatosMapa.ATAJO_SALTO:
					return "El atajo no salta una columna"
		if MapaSector.validar(mapa) != "" or MapaSector.camino_minimo(mapa) != DatosMapa.CAMINO_MINIMO - 1 or MapaSector.camino_minimo(mapa, false) != DatosMapa.CAMINO_MINIMO:
			return "Semilla %d: el atajo debe acortar una sala" % semilla
	return "" if vistos >= 300 else "Faltan atajos en el muestreo"


## B-008: la sombra de espejo_roto tiene tu build; la escolta puede morir; el cron no tiene margen; el clon comparte vida.
func test_eventos_con_coste(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	var jugador: Jugador = flujo.sala.jugador
	jugador.gestor.aplicar(&"buffer_overflow")
	jugador.gestor.aplicar(&"troyano")
	jugador.gestor.aplicar(&"troyano")
	jugador.gestor.aplicar(&"troyano")
	var sombra: Enemigo = load(DatosEnemigos.GUIONES[&"sombra"]).new()
	sombra.objetivo = jugador
	sombra.process_mode = Node.PROCESS_MODE_DISABLED
	flujo.sala.add_child(sombra)
	var vida: bool = is_equal_approx(sombra.salud.maxima(), jugador.salud.maxima() * DatosEventos.SOMBRA_VIDA)
	var corrompe: int = 0
	for i: int in range(100):
		for efecto: Dictionary in sombra.golpe_base().estados:
			corrompe += int(efecto["id"] == &"corrupto")
	var con_build: bool = vida and sombra.escala_dano > 1.0 and corrompe > 20
	sombra.free()
	var espejo: Dictionary = DatosEventos.EVENTOS[&"espejo_roto"]["opciones"][0]["resultados"][0]["efectos"][0]
	con_build = con_build and espejo["oleadas"] == [["sombra"]]
	# Escolta: si muere, no hay premio.
	Sucesos.aplicar([{"t": "escolta"}], flujo, flujo.azar_premios)
	flujo.exploracion.al_salir({"tipo": &"evento"})
	Modificadores.entrar_sala()
	Modificadores.aplicar(jugador)
	var escolta: Node2D = jugador.get_node_or_null(^"Escolta")
	var bits: int = Juego.partida["bits"]
	var muere: bool = escolta != null
	if muere:
		escolta.salud.recibir(Golpe.new(DatosEventos.ESCOLTA_VIDA * 2.0))
		flujo.exploracion.al_salir({"tipo": &"combate"})
		muere = Juego.partida["bits"] == bits and not Modificadores.activo(&"escolta") and false in Juego.partida["escoltas"]
	# Cron sin margen: el límite es el camino justo hasta el jefe.
	Sucesos.aplicar([{"t": "cron"}], flujo, flujo.azar_premios)
	var col: int = int(flujo.nodo_actual().get("col", 0))
	var cron: bool = DatosEventos.CRON_MARGEN == 0 and int(Juego.partida["cron"]["limite"]) == DatosMapa.COLUMNA_JEFE - col
	# Fork: lo que golpea al clon lo recibe NULL.
	Sucesos.aplicar([{"t": "fork"}], flujo, flujo.azar_premios)
	var clon: Node2D = jugador.get_node(^"Clon")
	var antes: float = jugador.salud.vida
	jugador.salud.invulnerabilidad = 0.0
	var area: AreaDano = AreaDano.new()
	area.bando_jugador = false
	area.golpe = Golpe.new(10.0)
	area.radio = 4.0
	flujo.sala.add_child(area)
	area.global_position = clon.global_position
	area.golpear()
	area.queue_free()
	var compartida: bool = clon.salud == jugador.salud and jugador.salud.vida < antes
	flujo.free()
	if not (con_build and muere and cron and compartida):
		return "sombra=%s escolta=%s cron=%s clon=%s" % [con_build, muere, cron, compartida]
	return ""


## B-010: un efecto de "2 salas" dura dos salas de verdad, se gane en la sala que se gane.
func test_efectos_duran_lo_que_dicen(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	Sucesos.aplicar([{"t": "temporal", "id": "sin_dash", "salas": 2}], flujo, flujo.azar_premios)
	var activas: int = 0
	for sala: int in range(4):
		flujo.exploracion.al_salir({"tipo": &"combate"})
		Modificadores.entrar_sala()
		activas += int(Modificadores.activo(&"sin_dash"))
	flujo.free()
	return "" if activas == 2 else "sin_dash de 2 salas estuvo activo en %d salas" % activas


## P3-6: cumplir un desafío da oferta raro+ y llave; fallar no da nada extra (lo prueba también test_desafios).
func test_oferta_de_rareza_minima(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 8)
	var gestor: GestorExploits = GestorExploits.new(Estadisticas.new(), &"rompehielos")
	for i: int in range(500):
		for id: StringName in gestor.ofrecer(Juego.rng, 0, [], DatosSecretos.DESAFIO_RAREZA_MINIMA):
			if DatosExploits.CATALOGO[id]["rareza"] == "C":
				return "Una oferta raro+ incluyó un común"
	return ""


## P3-7: una partida de otra versión del mapa se recoloca al inicio del sector sin perder lo ganado.
func test_version_del_mapa(arbol: SceneTree) -> String:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(&"rootkit", 404)
	datos.merge({"zona": 2, "sala": 4, "nodo": 104, "bits": 77, "mapa_version": 1}, true)
	flujo.continuar(datos)
	var correcto: bool = int(Juego.partida["mapa_version"]) == DatosMapa.VERSION and int(Juego.partida["nodo"]) == 0
	correcto = correcto and int(Juego.partida["zona"]) == 2 and int(Juego.partida["bits"]) == 77 and is_instance_valid(flujo.sala)
	flujo.free()
	return "" if correcto else "Una partida de otra versión del mapa debe recolocarse"


## P3-8: el guardado valida las claves nuevas de la partida.
func test_guardado_valida_claves_nuevas(_arbol: SceneTree) -> String:
	var base: Dictionary = Guardado.nuevo()
	base["partida"] = Juego.datos_iniciales(&"rootkit", 3)
	if not Guardado._valido(base):
		return "La partida nueva debe ser válida"
	for roto: Array in [["comandos", "ls"], ["prestada", 3], ["rm_tipo", []], ["usados_sala", {}], ["llaves_sector", {"1": -2}], ["contratos", "x"], ["arma", 4]]:
		var copia: Dictionary = base.duplicate(true)
		copia["partida"][roto[0]] = roto[1]
		if Guardado._valido(copia):
			return "Se aceptó %s = %s" % roto
	return ""


## P3-9: la fuente de entropía no da ganancia media.
func test_apuesta_sin_ganancia_media(_arbol: SceneTree) -> String:
	var esperado: float = 0.0
	for resultado: Dictionary in DatosEventos.EVENTOS[&"fuente_entropia"]["opciones"][0]["resultados"]:
		esperado += float(resultado["prob"]) * (float(resultado["efectos"][0]["x"]) - 1.0)
	return "" if esperado <= 0.0001 else "Valor esperado de la apuesta: %.2f" % esperado


## P3-11: como mucho 2 artefactos de fuentes opcionales y 4 llaves por sector.
func test_topes_de_exploracion_por_sector(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	var artefactos: int = Juego.partida["artefactos"].size()
	for i: int in range(4):
		Sucesos.aplicar([{"t": "artefacto"}], flujo, flujo.azar_premios)
	var correcto: bool = Juego.partida["artefactos"].size() == artefactos + DatosSecretos.ARTEFACTOS_OPCIONALES_SECTOR
	for i: int in range(6):
		flujo.exploracion.sumar_llaves(1)
		flujo.exploracion.gastar_llave()
	correcto = correcto and int(Juego.partida["llaves_sector"]["1"]) == DatosSecretos.LLAVES_SECTOR
	flujo.exploracion.sumar_llaves(1)
	correcto = correcto and int(Juego.partida["llaves"]) == 0
	Juego.partida["zona"] = 2
	flujo.exploracion.sumar_llaves(1)
	correcto = correcto and int(Juego.partida["llaves"]) == 1 and flujo.exploracion.artefacto_opcional_permitido()
	flujo.free()
	return "" if correcto else "Topes de artefactos opcionales y llaves por sector"


## Bot: --arma/--habilidad_clase=rotar recorre todas las armas y habilidades (V2-4: 13 y 13 en 15 partidas con las 5
## clases); contratos deterministas.
func test_bot_rota_armas_y_contratos(_arbol: SceneTree) -> String:
	var director: DirectorBot = DirectorBot.new()
	var partidas: int = DatosClases.ORDEN.size() * 3
	director.argumentos = PackedStringArray(["--bot", "--partidas=%d" % partidas, "--arma=rotar", "--habilidad_clase=rotar", "--contratos=3", "--sectores=1", "--todo_desbloqueado"])
	if not director._configurar():
		director.free()
		return "Argumentos del bot rechazados"
	var armas: Dictionary = {}
	var habilidades: Dictionary = {}
	for indice: int in range(partidas):
		var clase: StringName = DatosClases.ORDEN[indice % DatosClases.ORDEN.size()]
		armas[director.variante(clase, "armas", "rotar", indice, 1)] = true
		habilidades[director.variante(clase, "habilidades", "rotar", indice, 1)] = true
	var contratos: Array = DirectorBot.elegir_contratos(3, 0, 1, true)
	var azar: StringName = director.variante(&"rootkit", "armas", "", 0, 1)
	var correcto: bool = armas.size() == DatosArmas.ARMAS.size() and habilidades.size() == DatosArmas.HABILIDADES.size() and contratos.size() == 3 and contratos == DirectorBot.elegir_contratos(3, 0, 1, true)
	correcto = correcto and azar in DatosArmas.POR_CLASE[&"rootkit"]["armas"]
	var malo: DirectorBot = DirectorBot.new()
	malo.argumentos = PackedStringArray(["--bot", "--arma=bazuca"])
	correcto = correcto and not malo._configurar()
	director.free()
	malo.free()
	return "" if correcto else "Rotación de armas, habilidades o contratos del bot"


## B-009: el informe del bot explorador debe mostrar grietas, terminales, cofres, eventos y desafíos.
func test_verificacion_del_explorador(_arbol: SceneTree) -> String:
	var partida: Dictionary = {"secretos": {"grietas": 1, "terminales": 2, "cofres": 1},
		"desafios": [{"regla": "horda", "cumplido": false}, {"regla": "sin_dano", "cumplido": true}], "comandos": ["ls"],
		"eventos": [{"id": "fork"}]}
	var bueno: Dictionary = {"partidas": [partida], "eventos": {"fork": 1}}
	var correcto: bool = CoberturaInforme.exploracion(bueno) == ""
	for clave: String in ["grietas", "terminales", "cofres"]:
		var copia: Dictionary = bueno.duplicate(true)
		copia["partidas"][0]["secretos"].erase(clave)
		correcto = correcto and CoberturaInforme.exploracion(copia) != ""
	var sin_desafio: Dictionary = bueno.duplicate(true)
	sin_desafio["partidas"][0]["desafios"] = []
	var sin_eventos: Dictionary = bueno.duplicate(true)
	sin_eventos["partidas"][0]["eventos"] = []
	sin_eventos["eventos"] = {}
	correcto = correcto and CoberturaInforme.exploracion(sin_desafio) != "" and CoberturaInforme.exploracion(sin_eventos) != ""
	return "" if correcto else "La verificación del explorador debe exigir grietas, terminales, cofres, eventos y desafíos"
