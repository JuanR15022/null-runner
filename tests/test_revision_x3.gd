extends RefCounted

## Revisión de Codex sobre la expansión (fase X3): B-011..B-017 y el comando rm al continuar.
## Principio: al continuar, la partida es exactamente la del último punto de control; nada se duplica ni se pierde.

const RUTA: String = "user://prueba_revision_x3.json"


func _limpiar() -> void:
	for ruta: String in [RUTA, RUTA + ".tmp", RUTA + ".bak"]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))


func _historia() -> Dictionary:
	return {"fragmentos": [], "series": [], "escondidos": {}, "escondidos_hub": [], "dialogos_vistos": {}}


## Partida (con o sin guardado) que continúa en `nodo` de la semilla dada.
func _partida(arbol: SceneTree, historia: Dictionary, persistir: bool) -> Partida:
	var flujo: Partida = Partida.new()
	flujo.ruta_guardado = RUTA
	flujo.persistir = persistir
	flujo.historia = historia
	flujo.inmortal = true
	arbol.root.add_child(flujo)
	return flujo


func _datos(hallado: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", hallado["semilla"])
	datos.merge({"zona": hallado["zona"], "sala": hallado["nodo"]["col"], "nodo": hallado["nodo"]["id"], "bits": 100, "datos": 20, "llaves": 2}, true)
	datos.merge(extra, true)
	return datos


## Entra en la sala, la despeja sin combate (oleadas vacías) y espera a que su premio y su guardado terminen.
func _despejar(flujo: Partida, arbol: SceneTree, datos: Dictionary) -> bool:
	flujo.continuar(datos)
	flujo.sala.oleadas.clear()
	var listo: bool = await EscenarioExploracion.esperar_despejada(flujo, arbol)
	return listo and await _estabilizar(flujo, arbol, null)


## Juega lo que quede pendiente (peleas extra, hackeo, minijuego, ofertas) hasta que el punto de control se guarde.
func _estabilizar(flujo: Partida, arbol: SceneTree, objeto: Interactuable) -> bool:
	for _paso: int in range(6000):
		if not flujo._guardar_pendiente:
			return true
		if not flujo.ofertas.is_empty():
			flujo.elegir(flujo.ofertas[0])
		var jugador: Jugador = flujo.sala.jugador
		if flujo.exploracion.minijuego_activo():
			jugador.global_position = flujo.exploracion.siguiente_baldosa().global_position
		elif flujo.exploracion.hackeo_activo() and objeto != null:
			jugador.global_position = objeto.global_position
		for nodo: Node in arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
			var enemigo: Enemigo = nodo as Enemigo
			if enemigo != null and enemigo.salud.vida > 0.0:
				enemigo.salud.invulnerabilidad = 0.0
				enemigo.salud.recibir(Golpe.new(enemigo.salud.maxima() * 10.0))
		await arbol.physics_frame
	return false


## Lo que la partida de la prueba genérica trae al empezar (B-023): monedas, llaves, vida por debajo del máximo,
## Empatía y un exploit inicial, para que todas las opciones con efecto se puedan elegir y se note lo que cambian.
func _extra_generico() -> Dictionary:
	var inicial: StringName = &""
	for id: StringName in DatosExploits.CATALOGO:
		if DatosExploits.CATALOGO[id]["rareza"] == "C" and DatosExploits.permitido(id, &"rompehielos"):
			inicial = id
			break
	# Una llave: abre las cerraduras y aún deja sitio (tope en mano, V2.5) para recoger la llave suelta.
	return {"bits": 100, "datos": 20, "llaves": 1, "vida": 50.0, "empatia": 1, "exploits": {String(inicial): 1}}


## Responde con decision_manual (como la pantalla, vía responder()): la opción del plan en cada pregunta con
## opciones y cierra los avisos. Apunta si el plan pidió una opción que no se ofrecía.
func _responder(flujo: Partida, estado: Dictionary) -> void:
	var vueltas: int = 0
	while flujo.esperando_respuesta() and vueltas < 50:
		vueltas += 1
		var opciones: Array = estado["opciones"]
		estado["opciones"] = []
		var eleccion: StringName = &""
		if not opciones.is_empty() and not estado["plan"].is_empty():
			eleccion = estado["plan"].pop_front()
			var ofrecidas: Array[StringName] = []
			for opcion: Dictionary in opciones:
				ofrecidas.append(StringName(opcion["id"]))
			if eleccion != &"" and not eleccion in ofrecidas:
				estado["no_ofrecida"] = true
		flujo.responder(eleccion)


## Juega lo pendiente respondiendo las preguntas hasta que el punto de control quede escrito.
func _estabilizar_respondiendo(flujo: Partida, arbol: SceneTree, estado: Dictionary) -> bool:
	for _paso: int in range(6000):
		_responder(flujo, estado)
		if not flujo._guardar_pendiente and not flujo.esperando_respuesta() and not flujo.exploracion.ocupada():
			return true
		EscenarioGuardado.paso(flujo, arbol)
		await arbol.physics_frame
	return false


## Partida de la prueba genérica: ruta explorar, decisión manual y la pantalla simulada con `estado`.
func _partida_generica(arbol: SceneTree, persistir: bool, estado: Dictionary) -> Partida:
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, persistir)
	flujo.ruta = &"explorar"
	flujo.decision_manual = true
	flujo.pregunta.connect(func(pasos: Array[Dictionary]) -> void:
		estado["opciones"] = pasos[-1].get("opciones", []) if not pasos.is_empty() else [])
	return flujo


## Usar → guardar → recargar: el disco es el punto de control en memoria (todos los campos), al continuar la partida,
## la historia y la meta son exactamente las del disco, y el objeto (o el artículo) no se puede volver a usar.
## `tipo` &"tienda" compra la ranura `plan[0]` en una tienda. Devuelve "NO_OFRECIDA" si el plan pidió una opción que no salió.
func _caso(arbol: SceneTree, tipo: StringName, datos_objeto: Dictionary, plan: Array[StringName], semilla_secretos: int = 0) -> String:
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.estado_limpio()
	var tienda: bool = tipo == &"tienda"
	var estado: Dictionary = {"opciones": [], "plan": plan.duplicate(), "no_ofrecida": false}
	var hallado: Dictionary = EscenarioExploracion.buscar(&"tienda" if tienda else &"combate")
	var flujo: Partida = _partida_generica(arbol, true, estado)
	if not await _despejar(flujo, arbol, _datos(hallado, _extra_generico())):
		flujo.free()
		return "%s: la sala no quedó despejada" % tipo
	# Sin daño del entorno (peligros del suelo) después del guardado: la vida en memoria es la del punto de control.
	flujo.sala.jugador.salud.invulnerable = true
	var celda: Vector2i = Vector2i.ZERO
	var objeto: Interactuable = null
	if tienda:
		if not flujo.comprar(plan[0]):
			flujo.free()
			return "tienda: no se pudo comprar %s" % plan[0]
	else:
		if semilla_secretos > 0:
			flujo.exploracion._rng = RandomNumberGenerator.new()
			flujo.exploracion._rng.seed = semilla_secretos
		objeto = EscenarioExploracion.poner(flujo, tipo, datos_objeto)
		celda = objeto.celda
		flujo.exploracion.interactuar(objeto)
		if objeto.tiene_cerradura():
			_responder(flujo, estado)
		if not objeto.usado:
			flujo.free()
			return "%s: no se pudo usar" % tipo
	var estable: bool = await _estabilizar_respondiendo(flujo, arbol, estado)
	# El punto de control se escribió en el último fotograma: solo ese fotograma de regeneración (revisión X4, P3-2).
	var tol_guardado: Dictionary = EscenarioGuardado.tolerancias(Juego.partida, 1.0 / Engine.physics_ticks_per_second)
	if estado["no_ofrecida"]:
		flujo.free()
		return "NO_OFRECIDA"
	var vida: float = flujo.sala.jugador.salud.vida
	var memoria: Dictionary = EscenarioGuardado.memoria_comparable(Juego.partida, flujo._punto_control, vida, tol_guardado)
	var memoria_partida: String = EscenarioGuardado.sin_foto(memoria)
	var memoria_historia: String = EscenarioGuardado.texto(Guardado.historia)
	var memoria_meta: String = EscenarioGuardado.texto(Juego.meta)
	var foto: String = EscenarioGuardado.texto(flujo._punto_control)
	flujo.free()
	var leido: Dictionary = Guardado.leer(RUTA)
	if not estable or not leido["partida"] is Dictionary:
		return "%s: el punto de control no se guardó" % tipo
	if EscenarioGuardado.texto(leido["partida"]) != foto:
		return "%s: el disco no es el punto de control en memoria\n%s\n%s" % [tipo, foto, EscenarioGuardado.texto(leido["partida"])]
	if EscenarioGuardado.sin_foto(leido["partida"]) != memoria_partida or not is_equal_approx(float(memoria["vida"]), float(leido["partida"]["vida"])):
		return "%s: el disco no coincide con la partida en memoria (vida %.3f / %.3f)\n%s\n%s" % [tipo, float(leido["partida"]["vida"]), vida,
			memoria_partida, EscenarioGuardado.sin_foto(leido["partida"])]
	if EscenarioGuardado.texto(leido["historia"]) != memoria_historia or EscenarioGuardado.texto(leido["meta"]) != memoria_meta:
		return "%s: la historia o la meta del disco no son las de memoria" % tipo
	var esperado: String = EscenarioGuardado.resumen(leido)
	var otro: Partida = _partida_generica(arbol, false, estado)
	var desde: int = Engine.get_physics_frames()
	otro.continuar(EscenarioGuardado.reiniciar(RUTA))
	otro.sala.jugador.salud.invulnerable = true
	var copia: Interactuable = null
	if not tienda:
		copia = otro.exploracion._poner(otro.sala, tipo, celda, datos_objeto)
		otro.exploracion.marcar_usados(otro.sala)
	await EscenarioExploracion.esperar_despejada(otro, arbol)
	var cobrado: bool = otro.comprar(plan[0]) if tienda else otro.exploracion.interactuar(copia)
	_responder(otro, estado)
	await arbol.physics_frame
	var tol: Dictionary = EscenarioGuardado.tolerancias(Juego.partida, EscenarioGuardado.segundos_desde(desde))
	var ahora: Dictionary = EscenarioGuardado.memoria_comparable(Juego.partida, leido["partida"], otro.sala.jugador.salud.vida, tol)
	var obtenido: String = EscenarioGuardado.resumen({"meta": Juego.meta, "historia": Guardado.historia, "partida": ahora})
	var sin_combate: bool = otro.sala.sin_combate
	var usado: bool = tienda or copia.usado
	otro.free()
	if not usado or cobrado:
		return "%s: se pudo volver a usar tras continuar" % tipo
	if not sin_combate:
		return "%s: la sala despejada volvió a tener combate" % tipo
	if esperado != obtenido:
		return "%s: continuar cambió la partida\n%s\n%s" % [tipo, esperado, obtenido]
	return ""


## Prueba genérica (B-023): cada objeto interactuable con cada opción con efecto (los 5 comandos de la terminal,
## los 7 pactos aceptados y uno rechazado, la bóveda), cada opción de cada evento, y las tres ranuras de la tienda.
func test_usar_guardar_recargar_no_duplica_ni_pierde(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	var vacio: Array[StringName] = []
	# V2.5 (B5): la cerradura pregunta cómo abrirla (aquí, con llave) antes de su propia pregunta.
	var boveda: Array[StringName] = [&"llave", &""]
	var casos: Array[Array] = [
		[&"cofre", {}, vacio], [&"cofre", {"cerradura": true}, _plan(&"llave")], [&"cofre", {"trampa": true}, vacio], [&"cofre", {"bits": true}, vacio],
		[&"boveda", {}, boveda], [&"fragmento", {}, vacio], [&"llave", {}, vacio], [&"altar", {"pacto": "furia"}, _plan(&"rechazar")],
	]
	for pacto: StringName in DatosSecretos.PACTOS:
		casos.append([&"altar", {"pacto": String(pacto)}, _plan(&"aceptar")])
	for comando: StringName in DatosSecretos.COMANDOS:
		casos.append([&"terminal", {}, _plan(comando)])
	for id: StringName in DatosEventos.EVENTOS:
		for opcion: Dictionary in DatosEventos.EVENTOS[id]["opciones"]:
			casos.append([&"evento", {"evento": String(id)}, _plan(StringName(opcion["id"]))])
	for ranura: StringName in [&"curar", &"exploit", &"artefacto"]:
		casos.append([&"tienda", {}, _plan(ranura)])
	var fallas: Array[String] = []
	for caso: Array in casos:
		var motivo: String = await _caso(arbol, caso[0], caso[1], caso[2])
		# Los comandos de la terminal salen al azar: se repite con otro azar de la sala hasta que salga el pedido.
		var semilla: int = 1
		while motivo == "NO_OFRECIDA" and semilla < 60:
			motivo = await _caso(arbol, caso[0], caso[1], caso[2], semilla)
			semilla += 1
		if motivo != "":
			fallas.append(motivo + " " + JSON.stringify(caso[1]) + " " + str(caso[2]))
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	return "" if fallas.is_empty() else "\n".join(fallas)


func _plan(opcion: StringName) -> Array[StringName]:
	var plan: Array[StringName] = [opcion]
	return plan


## B-011: abrir un cofre y luego conseguir lore en la misma sala guarda el cofre abierto con su botín.
func test_cofre_y_lore_en_la_misma_sala(arbol: SceneTree) -> String:
	_limpiar()
	var meta: Dictionary = Juego.meta.duplicate(true)
	var original: Dictionary = Guardado.historia.duplicate(true)
	var historia: Dictionary = _historia()
	var flujo: Partida = _partida(arbol, historia, true)
	var correcto: bool = await _despejar(flujo, arbol, _datos(EscenarioExploracion.buscar(&"memoria")))
	var cofre: Interactuable = EscenarioExploracion.poner(flujo, &"cofre", {"bits": true})
	var bits: int = int(Juego.partida["bits"])
	flujo.exploracion.interactuar(cofre)
	var fragmento: Interactuable = EscenarioExploracion.objetos(flujo, &"fragmento")[0]
	flujo.exploracion.interactuar(fragmento)
	correcto = correcto and await _estabilizar(flujo, arbol, null)
	var ganado: int = int(Juego.partida["bits"])
	var guardada: Variant = Guardado.leer(RUTA)["partida"]
	var celda: Vector2i = cofre.celda
	flujo.free()
	correcto = correcto and ganado > bits and guardada is Dictionary and int(guardada["bits"]) == ganado
	if correcto:
		var otro: Partida = _partida(arbol, historia, false)
		otro.continuar(guardada)
		var copia: Interactuable = otro.exploracion._poner(otro.sala, &"cofre", celda, {"bits": true})
		otro.exploracion.marcar_usados(otro.sala)
		var repetido: Interactuable = EscenarioExploracion.objetos(otro, &"fragmento")[0]
		correcto = copia.usado and repetido.usado and int(Juego.partida["bits"]) == ganado and historia["fragmentos"].size() == 1
		otro.free()
	_limpiar()
	Guardado.historia.clear()
	Guardado.historia.merge(original)
	Juego.meta = meta
	return "" if correcto else "El guardado por lore perdió el botín del cofre abierto antes"


## B-012: el evento sorpresa tras el combate es el mismo al continuar y, si ya se usó, no reaparece.
func test_evento_sorpresa_no_reaparece(arbol: SceneTree) -> String:
	_limpiar()
	var meta: Dictionary = Juego.meta.duplicate(true)
	var original: Dictionary = Guardado.historia.duplicate(true)
	var correcto: bool = false
	for semilla: int in range(1, 200):
		Juego.iniciar_partida(&"rompehielos", semilla)
		var mapa: Dictionary = MapaSector.generar(1, Juego.rng_mundo(1, DatosMapa.FLUJO_MAPA), MapaSector.garantizados(1, Juego.rng_mundo(0, DatosMapa.FLUJO_GARANTIAS)))
		var nodo: Dictionary = {}
		for id: int in mapa["nodos"]:
			if mapa["nodos"][id]["tipo"] == &"combate":
				nodo = mapa["nodos"][id]
				break
		if nodo.is_empty():
			continue
		var historia: Dictionary = _historia()
		var flujo: Partida = _partida(arbol, historia, true)
		await _despejar(flujo, arbol, _datos({"semilla": semilla, "zona": 1, "nodo": nodo}))
		var sorpresa: Dictionary = Juego.partida.get("evento_sorpresa", {})
		if sorpresa.is_empty():
			flujo.free()
			continue
		var evento: Interactuable = null
		for objeto: Interactuable in flujo.sala.interactuables:
			if objeto.tipo == &"evento":
				evento = objeto
		flujo.exploracion.interactuar(evento)
		await _estabilizar(flujo, arbol, evento)
		var vistos: int = Juego.partida.get("eventos", []).size()
		var guardada: Variant = Guardado.leer(RUTA)["partida"]
		flujo.free()
		var otro: Partida = _partida(arbol, historia, false)
		otro.continuar(guardada)
		var repetidos: Array[Interactuable] = EscenarioExploracion.objetos(otro, &"evento")
		correcto = repetidos.size() == 1 and repetidos[0].usado and String(repetidos[0].datos["evento"]) == String(sorpresa["evento"])
		correcto = correcto and not otro.exploracion.interactuar(repetidos[0]) and Juego.partida.get("eventos", []).size() == vistos
		await EscenarioExploracion.esperar_despejada(otro, arbol)
		correcto = correcto and EscenarioExploracion.objetos(otro, &"evento").size() == 1
		otro.free()
		break
	_limpiar()
	Guardado.historia.clear()
	Guardado.historia.merge(original)
	Juego.meta = meta
	return "" if correcto else "El evento sorpresa reapareció al continuar"


## B-013: continuar tras decidir ante un jefe conserva el tiempo de la pelea y la sala se suma una sola vez.
func test_continuar_tras_jefe_conserva_el_tiempo(arbol: SceneTree) -> String:
	_limpiar()
	var meta: Dictionary = Juego.meta.duplicate(true)
	var flujo: Partida = _partida(arbol, {}, true)
	flujo.decision_manual = true
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", 992)
	datos.merge({"zona": 1, "sala": DatosMapa.COLUMNA_JEFE, "nodo": DatosMapa.COLUMNA_JEFE, "tiempo": 50.0}, true)
	flujo.continuar(datos)
	flujo.sala.jefe = null
	flujo.sala.oleadas.clear()
	flujo.sala.tiempo = 100.0
	flujo._al_limpiar(true, {})
	var correcto: bool = flujo.decidir(&"bit", &"liberar")
	var guardada: Variant = Guardado.leer(RUTA)["partida"]
	flujo.free()
	correcto = correcto and guardada is Dictionary and is_equal_approx(float(guardada["tiempo"]), 150.0) and guardada["sala_registrada"]
	if correcto:
		var otro: Partida = _partida(arbol, {}, false)
		otro.continuar(guardada)
		correcto = Contratos.reloj_agotado(0.0) == false and is_equal_approx(float(Juego.partida["tiempo"]) + otro.sala.tiempo, 150.0)
		await EscenarioExploracion.esperar_despejada(otro, arbol)
		otro.sala.tiempo = 5.0
		otro.sala.jugador.global_position = otro.sala.puertas[0].global_position
		correcto = correcto and otro.usar_puerta(0)
		await arbol.process_frame
		correcto = correcto and is_equal_approx(float(Juego.partida["tiempo"]), 155.0) and int(Juego.partida["recorrido"].get("jefe", 0)) == 1
		correcto = correcto and Juego.partida["presupuestos"].size() == 1 and Juego.partida["danos"].size() == 1
		otro.free()
	_limpiar()
	Juego.meta = meta
	return "" if correcto else "Continuar tras el jefe debe conservar el tiempo de la pelea y sumar la sala una vez"


## B-014: la élite de un cofre trampa suelta su artefacto solo dentro del tope de artefactos opcionales del sector.
func test_cofre_trampa_respeta_el_tope(arbol: SceneTree) -> String:
	var fallas: Array[String] = []
	for usados: int in [0, DatosSecretos.ARTEFACTOS_OPCIONALES_SECTOR]:
		var historia: Dictionary = _historia()
		var flujo: Partida = _partida(arbol, historia, false)
		await _despejar(flujo, arbol, _datos(EscenarioExploracion.buscar(&"combate"), {"artefactos_sector": {"1": usados}}))
		var antes: int = Juego.partida["artefactos"].size()
		var cofre: Interactuable = EscenarioExploracion.poner(flujo, &"cofre", {"trampa": true})
		flujo.exploracion.interactuar(cofre)
		# Sin guardado: se marca el punto pendiente a mano para esperar a que la pelea y su botín terminen.
		flujo._guardar_pendiente = true
		var cerrado: bool = await _estabilizar_sin_guardado(flujo, arbol)
		var ganados: int = Juego.partida["artefactos"].size() - antes
		var contados: int = int(Juego.partida["artefactos_sector"].get("1", 0))
		var tope: int = DatosSecretos.ARTEFACTOS_OPCIONALES_SECTOR
		if not cerrado or ganados != mini(2, tope - usados) or contados != mini(tope, usados + 2):
			fallas.append("con %d usados: %d artefactos ganados, %d contados" % [usados, ganados, contados])
		flujo.free()
	return "" if fallas.is_empty() else "Cofre trampa fuera del tope: " + ", ".join(fallas)


func _estabilizar_sin_guardado(flujo: Partida, arbol: SceneTree) -> bool:
	for _paso: int in range(3000):
		if flujo.punto_estable() and flujo.sala.despejada:
			return true
		await _estabilizar_paso(flujo, arbol)
	return false


func _estabilizar_paso(flujo: Partida, arbol: SceneTree) -> void:
	if not flujo.ofertas.is_empty():
		flujo.elegir(flujo.ofertas[0])
	for nodo: Node in arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Enemigo = nodo as Enemigo
		if enemigo != null and enemigo.salud.vida > 0.0:
			enemigo.salud.invulnerabilidad = 0.0
			enemigo.salud.recibir(Golpe.new(enemigo.salud.maxima() * 10.0))
	await arbol.physics_frame


## B-015: Inflación y Sin tiendas no se pueden juntar (tablón, bot y guardado).
func test_inflacion_y_sin_tiendas_incompatibles(arbol: SceneTree) -> String:
	var seleccion: Array = ["inflacion"]
	var correcto: bool = not Contratos.alternar(seleccion, &"sin_tiendas", {}) and seleccion == ["inflacion"]
	correcto = correcto and Contratos.depurar(["sin_tiendas", "inflacion", "veloces"]) == ["sin_tiendas", "veloces"]
	for semilla: int in range(40):
		for indice: int in range(9):
			var elegidos: Array = DirectorBot.elegir_contratos(3, indice, semilla, true)
			if elegidos.size() != 3 or ("inflacion" in elegidos and "sin_tiendas" in elegidos):
				correcto = false
	var flujo: Partida = _partida(arbol, {}, false)
	flujo.continuar(_datos(EscenarioExploracion.buscar(&"combate"), {"contratos": ["inflacion", "sin_tiendas"]}))
	correcto = correcto and Juego.partida["contratos"] == ["inflacion"] and is_zero_approx(Contratos.bonus() - DatosContratos.CONTRATOS[&"inflacion"]["bonus"])
	flujo.free()
	var nueva: Partida = _partida(arbol, {}, false)
	nueva.todo_desbloqueado = true
	nueva.contratos_elegidos = ["sin_tiendas", "inflacion"]
	nueva.empezar(&"rompehielos", 7, false)
	correcto = correcto and Juego.partida["contratos"] == ["sin_tiendas"]
	nueva.free()
	return "" if correcto else "Inflación con Sin tiendas debe ser una combinación imposible"


## B-016: la verificación del explorador exige un comando ejecutado y un desafío cumplido (no basta intentarlo).
func test_explorador_exige_hackeo_y_desafio_cumplidos(_arbol: SceneTree) -> String:
	var partida: Dictionary = {"secretos": {"grietas": 1, "terminales": 1, "cofres": 1}, "eventos": [{"id": "fork"}],
		"desafios": [{"regla": "sin_dano", "cumplido": true}], "comandos": ["ls"]}
	var bueno: Dictionary = {"partidas": [partida], "eventos": {"fork": 1}}
	var correcto: bool = CoberturaInforme.exploracion(bueno) == ""
	var sin_comando: Dictionary = bueno.duplicate(true)
	sin_comando["partidas"][0]["comandos"] = []
	var fallado: Dictionary = bueno.duplicate(true)
	fallado["partidas"][0]["desafios"] = [{"regla": "sin_dano", "cumplido": false}]
	correcto = correcto and CoberturaInforme.exploracion(sin_comando) != "" and CoberturaInforme.exploracion(fallado) != ""
	return "" if correcto else "El explorador debe completar un hackeo y cumplir un desafío"


## B-017: la tanda de armas exige los contratos efectivos y que cada partida atacara y usara su habilidad.
## B-024 (revisión X3, punto 6): el informe de partida es válido con las 9 armas y las 9 habilidades, así que los
## casos sin ataques o sin habilidad solo pueden fallar por la comprobación de B-017 (y se mira el motivo).
func test_tanda_de_armas_exige_contratos_y_uso(_arbol: SceneTree) -> String:
	var partidas: Array = []
	var por_arma: Dictionary = {}
	var por_habilidad: Dictionary = {}
	var armas: Array[StringName] = DatosArmas.todas_armas()
	var habilidades: Array[StringName] = DatosArmas.todas_habilidades()
	if armas.size() != habilidades.size():
		return "La prueba espera tantas armas como habilidades (%d / %d)" % [armas.size(), habilidades.size()]
	for indice: int in range(armas.size()):
		partidas.append({"victoria": true, "arma": String(armas[indice]), "habilidad_clase": String(habilidades[indice]),
			"contratos": ["veloces", "furia", "niebla"], "ataques": 10, "habilidades_usadas": 2})
		por_arma[String(armas[indice])] = {"partidas": 1}
		por_habilidad[String(habilidades[indice])] = {"partidas": 1}
	var informe: Dictionary = {"inmortal": true, "revivir": {"solicitado": false}, "ruta": "corta", "politicas": ["empatia"], "sectores": 1,
		"contratos": 3, "partidas": partidas, "por_arma": por_arma, "por_habilidad": por_habilidad, "errores": [], "salas_atascadas": []}
	var esperado: Dictionary = {"inmortal": true, "revivir": false, "ruta": "corta", "decisiones": ["empatia"], "sectores": 1, "contratos": 3}
	var con_armas: Dictionary = esperado.duplicate()
	con_armas["armas"] = true
	var fallas: Array[String] = []
	# Primero, el informe completo pasa también con la exigencia de armas: si no, lo demás no prueba nada.
	for par: Array in [["sin armas", esperado], ["con armas", con_armas]]:
		var motivo: String = CoberturaInforme.cortas(informe, par[1])
		if motivo != "":
			fallas.append("el informe válido falla (%s): %s" % [par[0], motivo])
	var sin_contratos: Dictionary = informe.duplicate(true)
	sin_contratos["partidas"][0]["contratos"] = []
	if not CoberturaInforme.cortas(sin_contratos, esperado).begins_with("Una partida no llevó los 3 contratos"):
		fallas.append("sin contratos: " + CoberturaInforme.cortas(sin_contratos, esperado))
	var uso: String = "Una partida no usó su arma o su habilidad"
	for campo: String in ["ataques", "habilidades_usadas"]:
		var sin_uso: Dictionary = informe.duplicate(true)
		sin_uso["partidas"][1][campo] = 0
		var motivo: String = CoberturaInforme.cortas(sin_uso, con_armas)
		if not motivo.begins_with(uso):
			fallas.append("sin %s: '%s'" % [campo, motivo])
	var otro_numero: Dictionary = esperado.duplicate()
	otro_numero["contratos"] = 2
	if CoberturaInforme.cortas(informe, otro_numero) == "":
		fallas.append("otro número de contratos pasa")
	return "" if fallas.is_empty() else "La tanda de armas debe exigir contratos efectivos, ataques y habilidades por partida: " + "; ".join(fallas)


## P3: el comando rm sigue borrando su tipo de enemigo al continuar en la sala donde surtió efecto.
func test_rm_persiste_al_continuar(arbol: SceneTree) -> String:
	_limpiar()
	var meta: Dictionary = Juego.meta.duplicate(true)
	var hallado: Dictionary = EscenarioExploracion.buscar(&"combate")
	var flujo: Partida = _partida(arbol, {}, true)
	var datos: Dictionary = _datos(hallado)
	flujo.continuar(datos)
	var tipos: Dictionary = {}
	for mezcla: Array in flujo.sala.oleadas:
		for id: StringName in mezcla:
			tipos[id] = true
	var tipo: StringName = tipos.keys()[0]
	flujo.free()
	# La terminal de la sala anterior dejó apuntado el tipo: entra en la sala nueva (no reanudada).
	var nuevo: Partida = _partida(arbol, {}, true)
	datos["rm_tipo"] = String(tipo)
	Juego.continuar(datos)
	nuevo._entrar()
	var limpio: bool = _sin_tipo(nuevo.sala, tipo)
	var guardada: Variant = Guardado.leer(RUTA)["partida"]
	nuevo.free()
	var correcto: bool = limpio and guardada is Dictionary and String(guardada["rm_tipo"]) == "" and String(guardada["rm_sala"]) == String(tipo)
	if correcto:
		var otro: Partida = _partida(arbol, {}, false)
		otro.continuar(guardada)
		correcto = _sin_tipo(otro.sala, tipo)
		otro.free()
	_limpiar()
	Juego.meta = meta
	return "" if correcto else "Continuar anuló el comando rm en su sala"


func _sin_tipo(sala: Sala, tipo: StringName) -> bool:
	for mezcla: Array in sala.oleadas:
		if tipo in mezcla:
			return false
	return true
