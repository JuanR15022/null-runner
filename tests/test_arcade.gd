extends RefCounted

## V2-5: modo Arcade (Infinito y Sprint). Fórmula de oleadas creciente y acotada, tope de daño por golpe, tope de vivos,
## jefe cada 10, comerciante cada 5, puntuación y racha, récords (orden, top 10, empates, persistencia, modos aparte),
## el Arcade no toca la partida de la historia ni sus finales/diálogos, continuar en ambos modos (propiedad: guardar →
## recargar 3 veces idéntico), Sprint reproducible con semilla, datos al 50 %, menús con teclado y mando, y guardados
## viejos sin `partida_arcade`.

const RUTA: String = "user://prueba_arcade.json"
const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
## Partida de la historia que tiene que seguir intacta en su hueco mientras se juega el Arcade.
const RECARGAS: int = 3


# --- Ayudas ---

func _flujo(arbol: SceneTree, modo: StringName, persistir: bool = true) -> Partida:
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, persistir)
	flujo.modo_juego = modo
	return flujo


## Juega lo pendiente hasta que la sala quede despejada y estable.
func _despejar(flujo: Partida, arbol: SceneTree, maximo: int = 6000) -> bool:
	for _paso: int in range(maximo):
		while flujo.esperando_respuesta():
			flujo.responder(&"")
		if flujo._despejada_ya and flujo.sala.en_calma() and flujo.ofertas.is_empty():
			return true
		if is_instance_valid(flujo.sala) and is_instance_valid(flujo.sala.jugador):
			flujo.sala.jugador.salud.invulnerable = true
		EscenarioGuardado.paso(flujo, arbol)
		await arbol.physics_frame
		if flujo.acabada:
			return false
	return false


## Sale por la puerta `indice` (forzada) y espera a la sala siguiente.
func _salir(flujo: Partida, arbol: SceneTree, indice: int = 0) -> bool:
	flujo.cerrar_tienda()
	var anterior: int = flujo.sala.get_instance_id()
	if not flujo.usar_puerta(indice, true):
		return false
	for _paso: int in range(30):
		await arbol.process_frame
		if is_instance_valid(flujo.sala) and flujo.sala.get_instance_id() != anterior:
			return true
	return false


func _partida_historia() -> Dictionary:
	var historia: Dictionary = Juego.datos_iniciales(&"rootkit", 4242)
	historia["zona"] = 2
	historia["sala"] = 3
	historia["nodo"] = 3
	historia["bits"] = 77
	historia["decisiones"] = {"firewall": "liberar"}
	return historia


func _sin_trampas(main: PantallaPrincipal, nombre: String) -> String:
	var todos: Array[Control] = []
	for nodo: Node in main._panel.find_children("*", "Control", true, false):
		var control: Control = nodo as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree() and not (control is BaseButton and (control as BaseButton).disabled):
			todos.append(control)
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	if foco == null or not main._panel.is_ancestor_of(foco):
		return "%s: sin foco al abrir" % nombre
	var vistos: Array[Control] = [foco]
	var pendientes: Array[Control] = [foco]
	while not pendientes.is_empty():
		var actual: Control = pendientes.pop_back()
		var vecinos: Array[Control] = [actual.find_next_valid_focus(), actual.find_prev_valid_focus()]
		for lado: Side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
			vecinos.append(actual.find_valid_focus_neighbor(lado))
		for vecino: Control in vecinos:
			if vecino != null and main._panel.is_ancestor_of(vecino) and not vecino in vistos:
				vistos.append(vecino)
				pendientes.append(vecino)
	for control: Control in todos:
		if not control in vistos:
			return "%s: no se llega a %s" % [nombre, control.name]
	return ""


func _accion(main: Node, nombre: StringName) -> void:
	for pulsada: bool in [true, false]:
		var evento: InputEventAction = InputEventAction.new()
		evento.action = nombre
		evento.pressed = pulsada
		main.get_viewport().push_input(evento)


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


# --- Fórmulas ---

func test_oleadas_crecientes_y_acotadas(_arbol: SceneTree) -> String:
	var anterior: int = 0
	for oleada: int in range(1, 260):
		var actual: int = ArenaInfinita.presupuesto(oleada)
		if actual < anterior:
			return "el presupuesto baja en la oleada %d" % oleada
		if ArenaInfinita.escala(oleada) < ArenaInfinita.escala(maxi(1, oleada - 1)):
			return "la escala baja en la oleada %d" % oleada
		anterior = actual
	if ArenaInfinita.presupuesto(1000) != ArenaInfinita.presupuesto(DatosArcade.OLEADA_MAX) or ArenaInfinita.presupuesto(0) != ArenaInfinita.presupuesto(1):
		return "la fórmula no está acotada a 1–%d" % DatosArcade.OLEADA_MAX
	if ArenaInfinita.presupuesto(DatosArcade.OLEADA_MAX) <= ArenaInfinita.presupuesto(1):
		return "el presupuesto no crece"
	if not is_equal_approx(ArenaInfinita.escala(11), 1.0 + DatosArcade.ESCALA_POR_OLEADA * 10):
		return "la escala no es +6 % por oleada"
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for oleada: int in [1, 2, 6, 7, 13, 14, 29, 57, 199, 200, 350]:
		rng.seed = oleada
		var mezcla: Array[StringName] = ArenaInfinita.mezcla(oleada, rng)
		if mezcla.is_empty():
			return "oleada %d vacía" % oleada
		if ArenaInfinita.es_jefe(oleada):
			continue
		var coste: int = 0
		for id: StringName in mezcla:
			coste += int(DatosZonas.COSTES[String(id)])
			var abierta: bool = false
			for indice: int in range(DatosArcade.APERTURA_ZONAS.size()):
				abierta = abierta or (oleada >= DatosArcade.APERTURA_ZONAS[indice] and DatosZonas.PESOS[indice].has(String(id)))
			if not abierta:
				return "oleada %d con %s de una zona aún cerrada" % [oleada, id]
		if coste > ArenaInfinita.presupuesto(oleada):
			return "oleada %d gasta %d de %d" % [oleada, coste, ArenaInfinita.presupuesto(oleada)]
	if ArenaInfinita.elites(DatosArcade.ELITES_DESDE - 1) != 0 or ArenaInfinita.elites(DatosArcade.ELITES_DESDE) < 1 or ArenaInfinita.elites(500) > DatosArcade.ELITES_MAX:
		return "élites fuera de regla"
	return ""


func test_jefe_cada_10_y_comerciante_cada_5(_arbol: SceneTree) -> String:
	var esperados: Array[StringName] = [&"cerbero", &"archivista", &"arconte", &"cerbero"]
	for vuelta: int in range(esperados.size()):
		var oleada: int = (vuelta + 1) * DatosArcade.JEFE_CADA
		if not ArenaInfinita.es_jefe(oleada) or ArenaInfinita.jefe(oleada) != esperados[vuelta]:
			return "la oleada %d no es de %s" % [oleada, esperados[vuelta]]
		# El jefe es el de la zona de su arena (la zona rota cada 10: 1 → 2 → 3 → 1).
		if DatosZonas.JEFES[ArenaInfinita.zona(oleada) - 1] != ArenaInfinita.jefe(oleada):
			return "el jefe de la oleada %d no es el de su zona" % oleada
		if ArenaInfinita.mezcla(oleada, RandomNumberGenerator.new()) != [&"jefe"]:
			return "la oleada %d no es solo el jefe" % oleada
	for oleada: int in range(1, 100):
		if ArenaInfinita.es_jefe(oleada) != (oleada % 10 == 0) or ArenaInfinita.comerciante(oleada) != (oleada % 5 == 0) or ArenaInfinita.exploit(oleada) != (oleada % 3 == 0):
			return "reglas de cada 10/5/3 mal en la oleada %d" % oleada
	if [ArenaInfinita.zona(1), ArenaInfinita.zona(10), ArenaInfinita.zona(11), ArenaInfinita.zona(21), ArenaInfinita.zona(31)] != [1, 1, 2, 3, 1]:
		return "la zona de la arena no rota cada 10"
	if ArenaInfinita.jefe_vida(40) <= ArenaInfinita.jefe_vida(10) or ArenaInfinita.jefe_dano(40) <= ArenaInfinita.jefe_dano(10):
		return "los jefes repetidos no escalan"
	# Cada sala de la arena son las oleadas hasta el siguiente comerciante.
	Juego.iniciar_partida(&"rompehielos", 5)
	Juego.partida["arcade"] = {"inicio": 15}
	var modo: Modo = Modo.de(DatosArcade.INFINITO)
	var sala: Sala = Sala.new()
	sala.tipo = &"arena"
	var plan: Array[Array] = modo.oleadas(sala, 2, 0, RandomNumberGenerator.new())
	sala.free()
	if plan.size() != DatosArcade.COMERCIANTE_CADA or plan[-1] != [&"jefe"]:
		return "la sala de las oleadas 16–20 no acaba en el jefe: %s" % str(plan)
	return ""


func test_puntuacion_y_racha(_arbol: SceneTree) -> String:
	var estado: Dictionary = MarcadorArcade.nuevo(DatosArcade.INFINITO)
	if MarcadorArcade.baja(estado) != DatosArcade.PUNTOS_BAJA:
		return "una baja a ×1 no vale %d" % DatosArcade.PUNTOS_BAJA
	for _vez: int in range(200):
		MarcadorArcade.baja(estado)
	if not is_equal_approx(float(estado["racha"]), DatosArcade.RACHA_MAX):
		return "la racha no topa en ×%.1f" % DatosArcade.RACHA_MAX
	var antes: int = int(estado["puntos"])
	MarcadorArcade.baja(estado, true)
	if int(estado["puntos"]) - antes != roundi((DatosArcade.PUNTOS_BAJA + DatosArcade.PUNTOS_ELITE) * DatosArcade.RACHA_MAX):
		return "la élite no suma con el multiplicador"
	MarcadorArcade.dano(estado)
	if not is_equal_approx(float(estado["racha"]), DatosArcade.RACHA_MAX - DatosArcade.RACHA_CAIDA):
		return "la racha no cae al recibir daño"
	for _vez: int in range(10):
		MarcadorArcade.dano(estado)
	if not is_equal_approx(float(estado["racha"]), DatosArcade.RACHA_MIN) or float(estado["racha_max"]) != DatosArcade.RACHA_MAX:
		return "la racha baja de ×1 o pierde su máximo"
	antes = int(estado["puntos"])
	MarcadorArcade.baja(estado, false, true)
	MarcadorArcade.oleada(estado, 10)
	if int(estado["jefes"]) != 1 or int(estado["oleada"]) != 10 or int(estado["puntos"]) - antes < DatosArcade.PUNTOS_JEFE + DatosArcade.PUNTOS_OLEADA:
		return "jefe u oleada no puntúan"
	# Sprint: menos tiempo es mejor; bonus sin daño y por sala perfecta; nunca negativo.
	if MarcadorArcade.puntos_sprint(500.0, 0, false) <= MarcadorArcade.puntos_sprint(600.0, 0, false):
		return "en el Sprint más tiempo no puede dar más puntos"
	if MarcadorArcade.puntos_sprint(600.0, 2, true) != MarcadorArcade.puntos_sprint(600.0, 0, false) + 2 * DatosArcade.SPRINT_BONUS_PERFECTA + DatosArcade.SPRINT_BONUS_SIN_DANO:
		return "bonus del Sprint mal sumados"
	if MarcadorArcade.puntos_sprint(1.0e7, 0, false) != 0:
		return "puntos del Sprint negativos"
	return ""


func test_records_orden_top_empates_y_modos(_arbol: SceneTree) -> String:
	var meta: Dictionary = Guardado.nuevo()["meta"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	for indice: int in range(14):
		RecordsArcade.registrar(meta, DatosArcade.INFINITO, {"puntos": rng.randi_range(0, 5000), "oleada": indice, "fecha": "2026-11-%02d" % (indice + 1)})
	var tabla: Array = RecordsArcade.tabla(meta, DatosArcade.INFINITO)
	if tabla.size() != DatosArcade.RECORDS_MAX:
		return "la tabla no se queda en el top %d" % DatosArcade.RECORDS_MAX
	for indice: int in range(1, tabla.size()):
		if int(tabla[indice]["puntos"]) > int(tabla[indice - 1]["puntos"]):
			return "la tabla no está ordenada"
	if not RecordsArcade.tabla(meta, DatosArcade.SPRINT).is_empty():
		return "los récords del Infinito se mezclan con los del Sprint"
	# Empates: gana el más antiguo.
	var vacia: Dictionary = Guardado.nuevo()["meta"]
	RecordsArcade.registrar(vacia, DatosArcade.SPRINT, {"puntos": 900, "tiempo": 500.0, "fecha": "antiguo"})
	var puesto: int = RecordsArcade.registrar(vacia, DatosArcade.SPRINT, {"puntos": 900, "tiempo": 480.0, "fecha": "nuevo"})
	var sprint: Array = RecordsArcade.tabla(vacia, DatosArcade.SPRINT)
	if puesto != 2 or String(sprint[0]["fecha"]) != "antiguo":
		return "en un empate el nuevo pasó delante del antiguo"
	if RecordsArcade.mejor_tiempo(vacia) != 480.0:
		return "el Sprint no guarda su mejor tiempo"
	var ultimo: int = int(tabla[-1]["puntos"])
	if RecordsArcade.registrar(meta, DatosArcade.INFINITO, {"puntos": maxi(0, ultimo - 1)}) != 0:
		return "entra en la tabla un récord peor que el décimo"
	var batir: Dictionary = RecordsArcade.a_batir(meta, DatosArcade.INFINITO, int(tabla[2]["puntos"]) - 40)
	if int(batir.get("puesto", 0)) != 3 or int(batir.get("faltan", 0)) != 41:
		return "récord a batir mal calculado: %s" % str(batir)
	# Persistencia: la meta con los récords pasa por el disco igual.
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.borrar(RUTA)
	Juego.meta = meta
	var escrito: Error = Guardado.guardar_partida(null, RUTA)
	var leido: Dictionary = Guardado.leer(RUTA)
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	if escrito != OK or EscenarioGuardado.texto(leido["meta"]["records_arcade"]) != EscenarioGuardado.texto(meta["records_arcade"]):
		return "los récords no persisten"
	if RecordsArcade.miles(1240) != "1.240" or RecordsArcade.miles(1234567) != "1.234.567":
		return "separador de miles"
	return ""


# --- En juego ---

func test_tope_de_dano_por_golpe(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.estado_limpio()
	var tope: float = ArenaInfinita.tope_golpe()
	var fragil: float = INF
	for id: StringName in DatosClases.CLASES:
		fragil = minf(fragil, float(DatosClases.CLASES[id]["vida"]))
	var fallo: String = ""
	if tope <= 0.0 or tope > fragil * 0.35 + 0.001:
		fallo = "el tope (%.1f) pasa del 35 %% de la clase más frágil" % tope
	for modo: StringName in [DatosArcade.INFINITO, DatosArcade.SPRINT, DatosArcade.HISTORIA]:
		if fallo != "":
			break
		var flujo: Partida = _flujo(arbol, modo, false)
		flujo.inmortal = false
		flujo.empezar(&"script_kiddie", 3, false)
		var salud: Salud = flujo.sala.jugador.salud
		salud.vida = salud.maxima()
		salud.invulnerabilidad = 0.0
		var recibido: float = salud.recibir(Golpe.new(10000.0))
		if modo == DatosArcade.HISTORIA and recibido < salud.maxima() * 0.5:
			fallo = "la historia no debe tener tope de daño"
		elif modo != DatosArcade.HISTORIA and (recibido > tope + 0.001 or recibido <= 0.0):
			fallo = "%s: un golpe quitó %.1f (tope %.1f)" % [modo, recibido, tope]
		flujo.free()
	EscenarioGuardado.restaurar_estado(estado)
	return fallo


func test_tope_de_vivos(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.estado_limpio()
	var flujo: Partida = _flujo(arbol, DatosArcade.INFINITO, false)
	flujo.empezar(&"rompehielos", 11, false)
	var sala: Sala = flujo.sala
	var grande: Array[StringName] = []
	for _vez: int in range(DatosArcade.TOPE_VIVOS * 2):
		grande.append(&"escaner")
	sala.oleadas.clear()
	sala.oleadas.append(grande)
	sala.oleada = 0
	sala._espera = 0.0
	var maximo: int = 0
	var fallo: String = ""
	for paso: int in range(900):
		maximo = maxi(maximo, sala._vivos + sala._en_vista)
		if maximo > DatosArcade.TOPE_VIVOS:
			fallo = "hay %d enemigos a la vez (tope %d)" % [maximo, DatosArcade.TOPE_VIVOS]
			break
		# Primero se deja que se llene; luego se van matando y entran los refuerzos de la cola.
		if paso > 30:
			EscenarioGuardado.paso(flujo, arbol)
		else:
			for hijo: Node in sala.get_children():
				if hijo is AvisoAparicion:
					(hijo as AvisoAparicion)._restante = 0.0
		sala.jugador.salud.invulnerable = true
		await arbol.physics_frame
		if sala.eliminados >= grande.size():
			break
	if fallo == "" and maximo < DatosArcade.TOPE_VIVOS:
		fallo = "la oleada grande no llegó al tope (%d)" % maximo
	if fallo == "" and sala.eliminados < grande.size():
		fallo = "los refuerzos de la cola no entraron (%d de %d)" % [sala.eliminados, grande.size()]
	flujo.free()
	EscenarioGuardado.restaurar_estado(estado)
	return fallo


func test_datos_al_50_y_sin_tocar_la_historia(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.estado_limpio()
	Guardado.historia["dialogos_vistos"] = {"parche": 2}
	# Los logros del Arcade ya conseguidos: así solo se cuentan los datos de la partida.
	for id: StringName in DatosLogros.LOGROS:
		if DatosLogros.LOGROS[id].get("arcade", false):
			Guardado.historia.get_or_add("logros", []).append(String(id))
	Juego.meta["finales"] = ["a"]
	Juego.meta["partidas"] = 4
	Juego.meta["victorias"] = 1
	var historia: Dictionary = _partida_historia()
	Guardado.guardar_partida(historia, RUTA)
	var fallo: String = ""
	for modo: StringName in DatosArcade.MODOS:
		var flujo: Partida = _flujo(arbol, modo)
		flujo.empezar(&"rompehielos", 21, true)
		if flujo.hub or not flujo.modo.arcade():
			fallo = "%s empezó en el hub o sin modo Arcade" % modo
		var meta_antes: int = int(Juego.meta["datos"])
		Juego.partida["datos"] = 101
		Juego.partida["decisiones"] = {}
		flujo._cerrar_con_final()
		var ganados: int = int(Juego.meta["datos"]) - meta_antes
		if fallo == "" and ganados != floori(101 * DatosArcade.DATOS_FACTOR):
			fallo = "%s pagó %d datos de 101 (se esperaba el 50 %%)" % [modo, ganados]
		var leido: Dictionary = Guardado.leer(RUTA)
		if fallo == "" and EscenarioGuardado.texto(leido["partida"]) != EscenarioGuardado.texto(historia):
			fallo = "%s tocó la partida de la historia" % modo
		if fallo == "" and leido["partida_arcade"] != null:
			fallo = "%s acabada sigue en su hueco" % modo
		if fallo == "" and (Juego.meta["finales"] != ["a"] or int(Juego.meta["partidas"]) != 4 or int(Juego.meta["victorias"]) != 1 or Juego.meta.get("sobrecarga", false)):
			fallo = "%s cambió finales, partidas, victorias o Sobrecarga" % modo
		if fallo == "" and EscenarioGuardado.texto(Guardado.historia["dialogos_vistos"]) != EscenarioGuardado.texto({"parche": 2}):
			fallo = "%s avanzó diálogos de la historia" % modo
		if fallo == "" and RecordsArcade.tabla(Juego.meta, modo).size() != 1:
			fallo = "%s no apuntó su récord" % modo
		flujo.free()
		if fallo != "":
			break
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	return fallo


func test_sprint_reproducible_con_semilla(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.estado_limpio()
	var vistas: Array[String] = []
	for semilla: int in [314, 314, 2718]:
		var flujo: Partida = _flujo(arbol, DatosArcade.SPRINT, false)
		flujo.empezar(&"script_kiddie", semilla, false)
		var huella: Dictionary = {"mapa": flujo.mapa_sector(), "zona": Juego.partida["zona"], "rejilla": Array(flujo.sala.datos.rejilla),
			"oleadas": flujo.sala.oleadas, "arma": DatosRarezasArma.equipada(Juego.partida), "nivel": Juego.partida["nivel"]}
		vistas.append(var_to_str(huella))
		var correcto: bool = int(Juego.partida["nivel"]) == DatosArcade.SPRINT_NIVEL and String(Juego.partida["arma_rareza"]) == String(DatosArcade.SPRINT_RAREZA)
		correcto = correcto and flujo.mapa_sector()["nodos"].size() == 8 and flujo.ofertas.size() > 0
		flujo.free()
		if not correcto:
			EscenarioGuardado.restaurar_estado(estado)
			return "el Sprint no empieza en nivel %d con arma rara, 6 columnas y exploits a elegir" % DatosArcade.SPRINT_NIVEL
	EscenarioGuardado.restaurar_estado(estado)
	if vistas[0] != vistas[1]:
		return "la misma semilla dio otro Sprint"
	if vistas[0] == vistas[2]:
		return "dos semillas distintas dieron el mismo Sprint"
	return ""


## Propiedad del punto de control del Sprint (como tests/test_continuar_propiedad.gd): al entrar en cada sala el disco es
## el punto de control en memoria; recargar 3 veces no lo cambia y la memoria tras continuar es lo del disco. La
## partida de la historia sigue intacta en su hueco.
func test_continuar_sprint_propiedad(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	var fallo: String = ""
	for semilla: int in [5, 6, 7]:
		fallo = await _sprint_semilla(arbol, semilla)
		if fallo != "":
			fallo = "semilla %d: %s" % [semilla, fallo]
			break
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	return fallo


func _sprint_semilla(arbol: SceneTree, semilla: int) -> String:
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.estado_limpio()
	var historia: Dictionary = _partida_historia()
	Guardado.guardar_partida(historia, RUTA)
	var flujo: Partida = _flujo(arbol, DatosArcade.SPRINT)
	flujo.empezar(DatosClases.ORDEN[semilla % DatosClases.ORDEN.size()], semilla, false)
	for columna: int in range(DatosArcade.SPRINT_SALAS.size() - 1):
		var motivo: String = await _recargar(flujo, arbol, historia)
		flujo.free()
		if motivo != "":
			return "sala %d: %s" % [columna, motivo]
		flujo = _flujo(arbol, DatosArcade.SPRINT)
		flujo.continuar(Guardado.leer(RUTA)["partida_arcade"])
		if int(Juego.partida["sala"]) != columna:
			flujo.free()
			return "al continuar volvió a la columna %d en vez de la %d" % [Juego.partida["sala"], columna]
		if not await _despejar(flujo, arbol):
			flujo.free()
			return "la sala %d no se despejó" % columna
		if not await _salir(flujo, arbol, semilla % flujo.sala.puertas.size()):
			flujo.free()
			return "no pudo salir de la sala %d" % columna
	# La última sala es el jefe: despejarla acaba el Sprint con victoria y récord.
	var acabado: Array[bool] = [false]
	flujo.terminada.connect(func(victoria: bool, _resumen: Dictionary) -> void: acabado[0] = victoria)
	flujo.sala.oleadas.clear()
	await _despejar(flujo, arbol)
	for _paso: int in range(10):
		await arbol.physics_frame
	flujo.free()
	if not acabado[0]:
		return "despejar la sala del jefe no acabó el Sprint con victoria"
	var leido: Dictionary = Guardado.leer(RUTA)
	if EscenarioGuardado.texto(leido["partida"]) != EscenarioGuardado.texto(historia) or leido["partida_arcade"] != null:
		return "al acabar, los huecos del guardado no son los esperados"
	if RecordsArcade.tabla(Juego.meta, DatosArcade.SPRINT).is_empty():
		return "el Sprint acabado no dejó récord"
	return ""


## Tras entrar en una sala: el disco es el punto de control; recargar 3 veces deja el guardado idéntico.
func _recargar(flujo: Partida, arbol: SceneTree, historia: Dictionary) -> String:
	var leido: Dictionary = Guardado.leer(RUTA)
	if not leido["partida_arcade"] is Dictionary:
		return "no hay partida del Arcade en su hueco"
	if EscenarioGuardado.texto(leido["partida"]) != EscenarioGuardado.texto(historia):
		return "el Arcade tocó la partida de la historia"
	if EscenarioGuardado.texto(leido["partida_arcade"]) != EscenarioGuardado.texto(flujo._punto_control):
		return "el disco no es el punto de control en memoria"
	var primero: String = EscenarioGuardado.texto(leido)
	for vez: int in range(RECARGAS):
		var otra: Partida = _flujo(arbol, DatosArcade.SPRINT)
		EscenarioGuardado.reiniciar(RUTA)
		otra.continuar(Guardado.leer(RUTA)["partida_arcade"])
		await arbol.physics_frame
		var ahora: Dictionary = Guardado.leer(RUTA)
		var memoria: String = EscenarioGuardado.texto(otra._punto_control)
		otra.free()
		if EscenarioGuardado.texto(ahora) != primero:
			return "la recarga %d cambió el guardado" % (vez + 1)
		if memoria != EscenarioGuardado.texto(ahora["partida_arcade"]):
			return "recarga %d: la memoria no es lo del disco" % (vez + 1)
	return ""


## Infinito: el punto de control llega al acabar cada 5 oleadas (con el comerciante); continuar empieza en la oleada
## siguiente con la vida, la build, los puntos y la racha guardados.
func test_continuar_infinito(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.estado_limpio()
	var historia: Dictionary = _partida_historia()
	Guardado.guardar_partida(historia, RUTA)
	var flujo: Partida = _flujo(arbol, DatosArcade.INFINITO)
	flujo.empezar(&"rootkit", 99, false)
	var fallo: String = ""
	if flujo.sala.tipo != &"arena" or flujo.sala.datos.tamano != DatosArcade.ARENA_TAMANO or flujo.sala.oleadas.size() != DatosArcade.COMERCIANTE_CADA:
		fallo = "la primera sala no es una arena de %d oleadas" % DatosArcade.COMERCIANTE_CADA
	if fallo == "" and not await _despejar(flujo, arbol):
		fallo = "la primera sala de la arena no se despejó"
	var marcador: Dictionary = Juego.partida.get("arcade", {})
	if fallo == "" and int(marcador.get("oleada", 0)) != DatosArcade.COMERCIANTE_CADA:
		fallo = "tras la sala la oleada es %d" % int(marcador.get("oleada", 0))
	var comerciante: bool = false
	for objeto: Interactuable in flujo.sala.interactuables:
		comerciante = comerciante or objeto.tipo == &"comerciante"
	if fallo == "" and not comerciante:
		fallo = "no llegó el comerciante tras la oleada %d" % DatosArcade.COMERCIANTE_CADA
	if fallo == "" and int(marcador.get("puntos", 0)) < DatosArcade.COMERCIANTE_CADA * DatosArcade.PUNTOS_OLEADA:
		fallo = "puntos de oleada sin sumar"
	if fallo == "" and not await _salir(flujo, arbol):
		fallo = "no pasó a la siguiente sala de la arena"
	if fallo == "":
		Juego.partida["arcade"]["racha"] = 1.5
		var memoria: Dictionary = Juego.partida.duplicate(true)
		var vida: float = flujo.sala.jugador.salud.vida
		var leido: Dictionary = Guardado.leer(RUTA)
		var disco: Dictionary = leido["partida_arcade"] if leido["partida_arcade"] is Dictionary else {}
		if EscenarioGuardado.texto(leido["partida"]) != EscenarioGuardado.texto(historia):
			fallo = "el Infinito tocó la partida de la historia"
		elif int(disco.get("arcade", {}).get("oleada", -1)) != DatosArcade.COMERCIANTE_CADA or int(disco.get("arcade", {}).get("puntos", -1)) != int(memoria["arcade"]["puntos"]):
			fallo = "el punto de control no lleva la oleada y los puntos: %s" % str(disco.get("arcade", {}))
		else:
			flujo.free()
			flujo = _flujo(arbol, DatosArcade.INFINITO)
			flujo.continuar(Guardado.leer(RUTA)["partida_arcade"])
			if flujo.modo.primera_oleada() != DatosArcade.COMERCIANTE_CADA + 1 or flujo.sala.tipo != &"arena":
				fallo = "al continuar no empieza en la oleada %d" % (DatosArcade.COMERCIANTE_CADA + 1)
			elif not is_equal_approx(flujo.sala.jugador.salud.vida, vida) or EscenarioGuardado.texto(Juego.partida["exploits"]) != EscenarioGuardado.texto(memoria["exploits"]):
				fallo = "al continuar cambió la vida o la build"
			elif int(Juego.partida["arcade"]["puntos"]) != int(memoria["arcade"]["puntos"]) or not is_equal_approx(float(Juego.partida["arcade"]["racha"]), float(disco["arcade"]["racha"])):
				fallo = "al continuar cambiaron los puntos o la racha"
	flujo.free()
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	return fallo


# --- Guardado ---

func test_guardado_viejo_sin_partida_arcade(_arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	var fallo: String = ""
	var casos: Array[Dictionary] = []
	var v3: Dictionary = Guardado.nuevo()
	v3.erase("partida_arcade")
	v3["partida"] = _partida_historia()
	v3["meta"]["datos"] = 321
	casos.append(v3)
	var v2: Dictionary = v3.duplicate(true)
	v2["version"] = 2
	v2["meta"].erase("records_arcade")
	casos.append(v2)
	var roto: Dictionary = v3.duplicate(true)
	roto["partida_arcade"] = {"clase": "no_existe"}
	casos.append(roto)
	for indice: int in range(casos.size()):
		EscenarioGuardado.borrar(RUTA)
		for respaldo: int in range(1, Guardado.VERSION):
			if FileAccess.file_exists(Guardado.ruta_respaldo(RUTA, respaldo)):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(Guardado.ruta_respaldo(RUTA, respaldo)))
		var serializable: Dictionary = casos[indice].duplicate(true)
		serializable["partida"]["semilla"] = str(serializable["partida"]["semilla"])
		var archivo: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
		archivo.store_string(JSON.stringify(serializable))
		archivo.close()
		var leido: Dictionary = Guardado.leer(RUTA)
		if leido.get("partida_arcade", "falta") != null or not leido["partida"] is Dictionary or int(leido["meta"]["datos"]) != 321:
			fallo = "el guardado %d no carga bien sin partida del Arcade" % indice
			break
		if not leido["meta"].get("records_arcade") is Dictionary or RecordsArcade.tabla(leido["meta"], DatosArcade.INFINITO).size() != 0:
			fallo = "el guardado %d no tiene las tablas de récords vacías" % indice
			break
		if int(leido["partida"]["zona"]) != 2 or String(leido["partida"].get("modo", "")) != "historia":
			fallo = "el guardado %d perdió la partida de la historia" % indice
			break
	EscenarioGuardado.borrar(RUTA)
	for respaldo: int in range(1, Guardado.VERSION):
		if FileAccess.file_exists(Guardado.ruta_respaldo(RUTA, respaldo)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Guardado.ruta_respaldo(RUTA, respaldo)))
	EscenarioGuardado.restaurar_estado(estado)
	return fallo


# --- Menús ---

func test_menus_arcade_con_teclado_y_mando(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.estado_limpio()
	RecordsArcade.registrar(Juego.meta, DatosArcade.SPRINT, {"puntos": 1234, "tiempo": 512.0, "clase": "rootkit", "arma": {"base": "dagas", "rareza": "rara"}, "semilla": "7", "fecha": "2026-11-24"})
	var modo_previo: StringName = PanelArcade.modo_elegido
	PanelArcade.modo_elegido = DatosArcade.INFINITO
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await _esperar(arbol)
	var fallos: PackedStringArray = []
	main._arcade()
	await _esperar(arbol)
	var error: String = _sin_trampas(main, "arcade")
	if error != "":
		fallos.append(error)
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	if not foco is PanelArcade.TarjetaModo or (foco as PanelArcade.TarjetaModo).modo != DatosArcade.INFINITO:
		fallos.append("al abrir el foco no está en la tarjeta del Infinito")
	_accion(main, &"ui_right")
	await _esperar(arbol)
	foco = main.get_viewport().gui_get_focus_owner()
	if not foco is PanelArcade.TarjetaModo or PanelArcade.modo_elegido != DatosArcade.SPRINT:
		fallos.append("ui_right no pasa a la tarjeta del Sprint")
	var tabla_sprint: bool = false
	for nodo: Node in main._panel.find_children("*", "Label", true, false):
		tabla_sprint = tabla_sprint or (nodo as Label).text.contains("1.234")
	if not tabla_sprint:
		fallos.append("la tabla del Sprint no muestra su récord")
	_accion(main, &"ui_accept")
	await _esperar(arbol)
	# V2.2: el selector de personaje nuevo (título SELECTOR_TITULO) con destino Arcade.
	var fichas_arcade: Array[Node] = main._caja.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is SelectorPersonaje.Ficha)
	var es_selector: bool = main._caja.get_child(0) is Label and (main._caja.get_child(0) as Label).text == main.tr("SELECTOR_TITULO")
	if not es_selector or fichas_arcade.size() != 1 or (fichas_arcade[0] as SelectorPersonaje.Ficha).destino != &"arcade":
		fallos.append("ui_accept en la tarjeta no abre el selector de clase")
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	if not main._caja.get_child(0) is Label or (main._caja.get_child(0) as Label).text != main.tr("ARCADE_TITULO"):
		fallos.append("Atrás en el selector no vuelve al Arcade")
	# El selector completo empieza la partida del modo elegido (la arena o el Sprint), sin hub.
	main._empezar_seleccion(&"rompehielos", &"", &"", &"arcade")
	await _esperar(arbol)
	if not is_instance_valid(main.flujo) or main.flujo.hub or not main.flujo.modo.arcade() or main.flujo.modo.id != DatosArcade.SPRINT:
		fallos.append("el selector del Arcade no empezó un Sprint")
	else:
		var con_hud: bool = false
		for hijo: Node in main._hud._raiz.get_children():
			con_hud = con_hud or hijo is HudArcade
		if not con_hud:
			fallos.append("la partida del Arcade no tiene su HUD")
	main._menu()
	await _esperar(arbol)
	main._arcade()
	await _esperar(arbol)
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	if not main._caja.get_child(0) is Button or (main._caja.get_child(0) as Button).text != main.tr("MENU_JUGAR"):
		fallos.append("Atrás en el Arcade no vuelve al menú")
	main.free()
	arbol.paused = false
	PanelArcade.modo_elegido = modo_previo
	EscenarioGuardado.restaurar_estado(estado)
	return "" if fallos.is_empty() else "; ".join(fallos)
