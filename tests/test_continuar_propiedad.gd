extends RefCounted

## Propiedad del guardado (fase X4): para 30 semillas un bot de prueba juega una partida sala a sala (combate,
## objetos con todas sus preguntas, tienda, jefe con su decisión) y tras cada sala: guardar → recargar 3 veces.
## El guardado completo (meta, historia y partida; no lleva marcas de tiempo del sistema) es idéntico las 3 veces,
## el disco es el punto de control que hay en memoria y, al continuar, la memoria es exactamente lo del disco.
## Entre todas las semillas tiene que haber puntos de control en los 11 tipos de sala.
## Revisión X4 (P3-1, 2, 4): si en la sala hubo algo que guardar (objeto, compra, grieta, decisión del jefe) se espera
## el punto de control que escribe la propia partida (no se fuerza); la vida se compara exacta al guardar y, tras
## recargar, solo con lo que regenera el exploit en ese tiempo; las semillas pares juegan con decisión manual
## (responden las preguntas como la pantalla). Tras recargar, todo lo usado sigue usado (P3-3).

const RUTA: String = "user://prueba_propiedad_guardado.json"
const SEMILLAS: int = 30
## Salas por partida: el sector 1 entero (8 columnas, más algún desvío), su jefe y la entrada del sector 2.
const SALAS: int = 11
const RECARGAS: int = 3
const TIPOS: Array[StringName] = [&"combate", &"elite", &"desafio", &"jefe", &"tienda", &"evento", &"tesoro", &"boveda", &"memoria", &"atajo", &"oculta"]
## Meta con la que juega el bot: regenerar al despejar (para notar curaciones de más) y un exploit inicial.
const NODOS: Dictionary = {"defensa_regenerar_sala": 1, "ataque_exploit_inicial": 1}
const RUTAS: Array[StringName] = [&"explorar", &"azar"]
const POLITICAS: Array[StringName] = [&"empatia", &"control", &"azar"]


func test_guardar_y_recargar_tres_veces_es_identico(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	var partida_antes: Dictionary = Juego.partida.duplicate(true)
	var cubiertos: Dictionary = {}
	var fallas: Array[String] = []
	for semilla: int in range(1, SEMILLAS + 1):
		var motivo: String = await _jugar(arbol, semilla, cubiertos)
		if motivo != "":
			fallas.append("semilla %d: %s" % [semilla, motivo])
		if fallas.size() >= 3:
			break
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(estado)
	Juego.partida = partida_antes
	if fallas.is_empty():
		for tipo: StringName in TIPOS:
			if not cubiertos.has(tipo):
				fallas.append("ningún punto de control en una sala de tipo %s (cubiertos: %s)" % [tipo, cubiertos.keys()])
	return "" if fallas.is_empty() else "\n".join(fallas)


func _nueva(arbol: SceneTree, semilla: int) -> Partida:
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA)
	flujo.ruta = RUTAS[semilla % RUTAS.size()]
	flujo.politica = POLITICAS[semilla % POLITICAS.size()]
	# P3-4: la mitad de las semillas con decisión manual (preguntas respondidas como lo haría la pantalla).
	flujo.decision_manual = semilla % 2 == 0
	var pendientes: Array = []
	flujo.set_meta(&"preguntas", pendientes)
	flujo.pregunta.connect(func(pasos: Array[Dictionary]) -> void:
		pendientes.append(pasos[-1].get("opciones", []) if not pasos.is_empty() else []))
	return flujo


## Responde (como la pantalla) la pregunta pendiente: una opción no bloqueada al azar, o cierra el aviso.
## Con decisión manual, el jefe espera a que se decida: se toma la opción de la política.
func _responder(flujo: Partida, azar: RandomNumberGenerator) -> void:
	var preguntas: Array = flujo.get_meta(&"preguntas", [])
	var vueltas: int = 0
	while flujo.esperando_respuesta() and vueltas < 50:
		vueltas += 1
		var opciones: Array = preguntas.pop_back() if not preguntas.is_empty() else []
		preguntas.clear()
		var libres: Array[StringName] = []
		for opcion: Dictionary in opciones:
			if not opcion.has("bloqueo"):
				libres.append(StringName(opcion["id"]))
		flujo.responder(libres[azar.randi_range(0, libres.size() - 1)] if not libres.is_empty() else &"")
	if flujo.decision_manual and is_instance_valid(flujo.sala) and flujo.sala.tipo == &"jefe" and flujo._despejada_ya:
		var id: StringName = DatosJefes.DECISIONES[int(Juego.partida["zona"]) - 1]
		if not Juego.partida["decisiones"].has(String(id)):
			flujo.decidir(id, flujo.opcion_automatica(id))


func _jugar(arbol: SceneTree, semilla: int, cubiertos: Dictionary) -> String:
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.estado_limpio(NODOS)
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = semilla
	var flujo: Partida = _nueva(arbol, semilla)
	flujo.empezar(DatosClases.ORDEN[semilla % DatosClases.ORDEN.size()], semilla, false)
	for numero: int in range(SALAS):
		var donde: String = "sala %d (%s, zona %d)" % [numero, flujo.sala.tipo, int(Juego.partida["zona"])]
		var capturas: Array[Dictionary] = []
		var actual: Partida = flujo
		var capturar: Callable = func(_ruta: String) -> void: capturas.append(_captura(actual))
		Guardado.guardado.connect(capturar)
		var propio: Array[bool] = [false]
		var motivo: String = await _jugar_sala(flujo, arbol, azar, cubiertos, propio)
		if motivo == "":
			motivo = await _guardar(flujo, arbol, cubiertos, propio[0], capturas)
		Guardado.guardado.disconnect(capturar)
		var primero: String = EscenarioGuardado.resumen(Guardado.leer(RUTA))
		var usados: Array = Juego.partida.get("usados_sala", []).duplicate()
		flujo.free()
		for vez: int in range(RECARGAS):
			if motivo != "":
				break
			flujo = _nueva(arbol, semilla)
			motivo = await _recargar(flujo, arbol, primero, vez + 1, usados, azar)
			if motivo != "" or vez < RECARGAS - 1:
				flujo.free()
		if motivo != "":
			return donde + ": " + motivo
		if numero < SALAS - 1 and not await _salir(flujo, arbol, azar, cubiertos):
			flujo.free()
			return donde + ": no pudo pasar a la siguiente sala"
	flujo.free()
	return ""


## El bot juega la sala: despeja el combate, usa los objetos que quiere su ruta (rompiendo antes la grieta),
## compra en la tienda y resuelve todo lo pendiente (peleas extra, hackeos, minijuegos, ofertas y la decisión del jefe).
## `propio[0]` queda en true si hubo algo que el juego debe guardar por su cuenta (objeto, compra, grieta o decisión).
func _jugar_sala(flujo: Partida, arbol: SceneTree, azar: RandomNumberGenerator, cubiertos: Dictionary, propio: Array[bool]) -> String:
	var sala: Sala = flujo.sala
	var salud: Salud = sala.jugador.salud
	# Un poco de daño al entrar, para que se note cualquier curación repetida al recargar (B-021).
	salud.invulnerabilidad = 0.0
	salud.recibir(Golpe.new(salud.maxima() * 0.25))
	salud.invulnerable = true
	if sala.tipo == &"jefe":
		# La pelea de jefe tiene sus propias pruebas; aquí cuenta el premio, la decisión y su punto de control.
		sala.oleadas.clear()
		propio[0] = true
	if not await _resolver(flujo, arbol, azar):
		return "la sala no se despejó"
	for _pasada: int in range(4):
		var usado: bool = false
		for objeto: Interactuable in sala.interactuables.duplicate():
			if is_instance_valid(objeto) and objeto.tipo == &"grieta" and not objeto.roto_ya() and flujo.exploracion.bot_quiere(objeto):
				objeto.golpear(true)
				cubiertos[&"oculta"] = true
				propio[0] = true
		for objeto: Interactuable in sala.interactuables.duplicate():
			if not is_instance_valid(objeto) or objeto.usado or objeto.tipo in [&"grieta", &"baldosa", &"nodo"]:
				continue
			if not flujo.exploracion.bot_quiere(objeto) or (objeto.oculto and not _grieta_rota(sala)):
				continue
			if (objeto.tipo == &"boveda" or objeto.datos.get("cerradura", false)) and not flujo.exploracion.puede_abrir():
				continue
			flujo.exploracion.interactuar(objeto)
			usado = true
			propio[0] = propio[0] or objeto.usado
			if not await _resolver(flujo, arbol, azar):
				return "no se resolvió el objeto %s" % objeto.tipo
		if not usado:
			break
	if flujo.en_tienda:
		for ranura: StringName in flujo.tienda.articulos.keys():
			if azar.randf() < 0.7 and flujo.comprar(ranura):
				propio[0] = true
		if not await _resolver(flujo, arbol, azar):
			return "no se resolvieron las compras"
	return ""


func _grieta_rota(sala: Sala) -> bool:
	for objeto: Interactuable in sala.interactuables:
		if objeto.tipo == &"grieta" and objeto.roto_ya():
			return true
	return not sala.datos.tiene_oculta()


## Juega lo pendiente hasta que la sala esté estable (lo único que se puede guardar).
func _resolver(flujo: Partida, arbol: SceneTree, azar: RandomNumberGenerator) -> bool:
	for _paso: int in range(4000):
		_responder(flujo, azar)
		if flujo.punto_estable():
			return true
		EscenarioGuardado.paso(flujo, arbol)
		await arbol.physics_frame
	return false


## Lo que había en memoria en el instante de escribir un guardado (señal `Guardado.guardado`).
func _captura(flujo: Partida) -> Dictionary:
	return {"partida": Juego.partida.duplicate(true), "vida": flujo.sala.jugador.salud.vida if is_instance_valid(flujo.sala) else 0.0,
		"historia": Guardado.historia.duplicate(true), "meta": Juego.meta.duplicate(true), "fotograma": Engine.get_physics_frames()}


## Guardar: el disco es el punto de control en memoria y coincide con la partida, la historia y la meta que había
## en memoria al escribirlo (vida exacta). Si en la sala hubo algo que guardar (`propio`), el punto de control tiene
## que haberlo escrito la partida sola (P3-1); si no, se fuerza como haría una sala sin punto de control propio.
func _guardar(flujo: Partida, arbol: SceneTree, cubiertos: Dictionary, propio: bool, capturas: Array[Dictionary]) -> String:
	if propio:
		for _paso: int in range(10):
			if not flujo._guardar_pendiente:
				break
			await arbol.physics_frame
		if flujo._guardar_pendiente or capturas.is_empty():
			return "hubo algo que guardar en la sala y la partida no escribió su punto de control"
	else:
		capturas.clear()
		flujo.marcar_punto_control()
		if not flujo.guardar_si_estable():
			return "el punto de control no se guardó"
	var captura: Dictionary = capturas[-1]
	var leido: Dictionary = Guardado.leer(RUTA)
	if not leido["partida"] is Dictionary:
		return "el guardado no tiene partida"
	if not bool(leido["partida"].get("despejada", false)):
		return "el último guardado no es el punto de control de la sala despejada"
	if EscenarioGuardado.texto(leido["partida"]) != EscenarioGuardado.texto(flujo._punto_control):
		return "el disco no es el punto de control en memoria"
	var vida: float = float(leido["partida"]["vida"])
	var memoria: Dictionary = EscenarioGuardado.memoria_comparable(captura["partida"], leido["partida"], float(captura["vida"]))
	if EscenarioGuardado.sin_foto(leido["partida"]) != EscenarioGuardado.sin_foto(memoria):
		return "el disco no coincide con la partida en memoria\n%s\n%s" % [EscenarioGuardado.sin_foto(memoria), EscenarioGuardado.sin_foto(leido["partida"])]
	if not is_equal_approx(float(memoria["vida"]), vida) or not is_equal_approx(float(captura["vida"]), vida):
		return "vida en disco %.4f y en memoria %.4f" % [vida, float(captura["vida"])]
	if EscenarioGuardado.texto(leido["historia"]) != EscenarioGuardado.texto(captura["historia"]):
		return "la historia del disco no es la de memoria"
	if EscenarioGuardado.texto(leido["meta"]) != EscenarioGuardado.texto(captura["meta"]):
		return "la meta del disco no es la de memoria"
	# Después del último guardado no puede haber nada ganado sin guardar (si lo hubiera, quedaría pendiente).
	var tol: Dictionary = EscenarioGuardado.tolerancias(Juego.partida, EscenarioGuardado.segundos_desde(int(captura["fotograma"])))
	var despues: Dictionary = EscenarioGuardado.memoria_comparable(Juego.partida, captura["partida"], float(captura["vida"]), tol)
	if not flujo._guardar_pendiente and EscenarioGuardado.sin_foto(despues) != EscenarioGuardado.sin_foto(captura["partida"]):
		return "la partida cambió después del último punto de control sin marcarlo: %s" % _diferencias(captura["partida"], despues)
	cubiertos[flujo.sala.tipo] = true
	return ""


## Recargar ("cerrar y abrir el juego" y continuar): el guardado sigue idéntico y la memoria es lo del disco.
func _recargar(flujo: Partida, arbol: SceneTree, primero: String, vez: int, usados: Array, azar: RandomNumberGenerator) -> String:
	var guardada: Variant = EscenarioGuardado.reiniciar(RUTA)
	if not guardada is Dictionary:
		return "recarga %d: no hay partida guardada" % vez
	var desde: int = Engine.get_physics_frames()
	flujo.continuar(guardada)
	flujo.sala.jugador.salud.invulnerable = true
	if not flujo.sala.sin_combate:
		return "recarga %d: la sala despejada volvió a tener combate" % vez
	if not await EscenarioExploracion.esperar_despejada(flujo, arbol):
		return "recarga %d: la sala no quedó despejada" % vez
	await arbol.physics_frame
	_responder(flujo, azar)
	# P3-3: lo usado sigue usado (también la grieta rota, que no vuelve a contar).
	for objeto: Interactuable in flujo.sala.interactuables:
		var clave: String = "%d,%d" % [objeto.celda.x, objeto.celda.y]
		if clave in usados and not (objeto.usado or objeto.roto_ya()):
			return "recarga %d: el objeto %s ya usado volvió sin usar" % [vez, objeto.tipo]
	var leido: Dictionary = Guardado.leer(RUTA)
	var resumen: String = EscenarioGuardado.resumen(leido)
	if resumen != primero:
		return "recarga %d cambió el guardado\n%s\n%s" % [vez, primero, resumen]
	var tol: Dictionary = EscenarioGuardado.tolerancias(Juego.partida, EscenarioGuardado.segundos_desde(desde))
	var ahora: Dictionary = EscenarioGuardado.memoria_comparable(Juego.partida, leido["partida"], flujo.sala.jugador.salud.vida, tol)
	var en_memoria: String = EscenarioGuardado.resumen({"meta": Juego.meta, "historia": Guardado.historia, "partida": ahora})
	if en_memoria != resumen:
		return "recarga %d: la partida en memoria no es la del disco\n%s\n%s" % [vez, resumen, en_memoria]
	return ""


## Sale por una puerta (prefiere tipos de sala que aún no tienen punto de control) y espera a entrar en la siguiente.
func _salir(flujo: Partida, arbol: SceneTree, azar: RandomNumberGenerator, cubiertos: Dictionary) -> bool:
	flujo.en_tienda = false
	var sala: Sala = flujo.sala
	var anterior: int = sala.get_instance_id()
	var nuevas: Array[int] = []
	for indice: int in range(sala.puertas.size()):
		if indice < sala.tipos_destino.size() and not cubiertos.has(sala.tipos_destino[indice]):
			nuevas.append(indice)
	var elegida: int = nuevas[azar.randi_range(0, nuevas.size() - 1)] if not nuevas.is_empty() else azar.randi_range(0, sala.puertas.size() - 1)
	sala.jugador.global_position = sala.puertas[elegida].global_position
	if not flujo.usar_puerta(elegida):
		return false
	for _paso: int in range(30):
		await arbol.process_frame
		if is_instance_valid(flujo.sala) and flujo.sala.get_instance_id() != anterior:
			return true
	return false


## Claves de la partida que difieren (para el mensaje de error).
func _diferencias(antes: Dictionary, ahora: Dictionary) -> String:
	var claves: Array[String] = []
	for clave: Variant in ahora:
		if not String(clave) in EscenarioGuardado.CAMPOS_FOTO and EscenarioGuardado.texto(antes.get(clave)) != EscenarioGuardado.texto(ahora[clave]):
			claves.append("%s: %s -> %s" % [clave, EscenarioGuardado.texto(antes.get(clave)), EscenarioGuardado.texto(ahora[clave])])
	return ", ".join(claves)
