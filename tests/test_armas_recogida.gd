extends RefCounted

## V2.5 (bloque 2): un arma recogida (del suelo, de un cofre o comprada) entra UNA vez al inventario de dos ranuras y
## desaparece del mundo; con las dos ranuras llenas es un intercambio (la de la mano queda en el suelo una vez).

const RUTA: String = "res://logs/test_armas_recogida.json"
const ARMA: Dictionary = {"base": "martillo", "rareza": "rara", "modulos": ["eco"], "legendario": ""}
const OTRA: Dictionary = {"base": "hacha", "rareza": "rara", "modulos": ["iman"], "legendario": ""}


func _flujo(arbol: SceneTree, foto: Dictionary = {}) -> Partida:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {"tutorial_armas": true}
	flujo.ruta_guardado = RUTA
	arbol.root.add_child(flujo)
	if foto.is_empty():
		Juego.iniciar_partida(&"rompehielos", 31337)
		foto = Juego.partida.duplicate(true)
		foto["mapa_version"] = DatosMapa.VERSION
		foto["despejada"] = true
	flujo.continuar(foto)
	return flujo


## Armas de la sala: sin usar o, con `visibles`, las que se ven.
func _suelo(flujo: Partida, visibles: bool = false) -> Array[Interactuable]:
	var armas: Array[Interactuable] = []
	for objeto: Interactuable in flujo.sala.interactuables:
		if is_instance_valid(objeto) and objeto.tipo == &"arma" and (objeto.is_visible_in_tree() if visibles else not objeto.usado):
			armas.append(objeto)
	return armas


func _recogidas() -> int:
	var total: int = 0
	for cantidad: Variant in Juego.partida["informe_armas"].get("recogidas", {}).values():
		total += int(cantidad)
	return total


func _entrada(evento: InputEvent, pulsado: bool) -> void:
	evento.pressed = pulsado
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _crear_cofre(flujo: Partida) -> Interactuable:
	var tipo: StringName = flujo.sala.tipo
	flujo.persistir = true
	flujo.sala.tipo = &"combate"
	flujo.historia["tutorial_armas"] = false
	flujo.historia["tutorial_armas_repetir"] = true
	flujo.armeria.tutorial_iniciar(flujo.sala)
	flujo.sala.tipo = tipo
	flujo.persistir = false
	return _cofre_tutorial(flujo)


func _cofre_tutorial(flujo: Partida) -> Interactuable:
	for objeto: Interactuable in flujo.sala.interactuables:
		if objeto.tipo == &"cofre" and bool(objeto.datos.get("tutorial", false)):
			return objeto
	return null


## Sale por la primera puerta y espera a la sala siguiente; "" si salió.
func _salir(flujo: Partida, arbol: SceneTree) -> String:
	flujo.sala.despejada = true
	var antes: Sala = flujo.sala
	if not flujo.usar_puerta(0, true):
		return "no se pudo salir (despejada %s, tienda %s, ofertas %d, cambiando %s)" % [flujo.sala.despejada, flujo.en_tienda, flujo.ofertas.size(), flujo.cambiando()]
	for _paso: int in range(10):
		await arbol.process_frame
		if flujo.sala != antes and is_instance_valid(flujo.sala):
			return ""
	return "la sala siguiente no llegó"


## (a) Teclado (E) y mando (X) en el mismo fotograma y mantenidos 8 pasos: una sola recogida y el arma desaparece.
func test_teclado_y_mando_en_el_mismo_fotograma_y_mantenidos(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var jugador: Jugador = flujo.sala.jugador
	var objeto: Interactuable = flujo.armeria.dejar_en_suelo(ARMA, jugador.global_position)
	jugador.global_position = objeto.global_position
	var tecla: InputEventKey = InputEventKey.new()
	tecla.physical_keycode = KEY_E
	var mando: InputEventJoypadButton = InputEventJoypadButton.new()
	mando.button_index = JOY_BUTTON_X
	_entrada(tecla, true)
	_entrada(mando, true)
	for _paso: int in range(8):
		await arbol.physics_frame
	_entrada(tecla, false)
	_entrada(mando, false)
	var fallo: String = ""
	if _recogidas() != 1 or DatosRarezasArma.equipada(Juego.partida) != ARMA or Juego.partida["arma_2"] == ARMA:
		fallo = "teclado y mando deben producir una sola recogida (%d)" % _recogidas()
	elif not _suelo(flujo, true).is_empty():
		fallo = "el arma recogida sigue visible en el suelo"
	flujo.free()
	return fallo


## (a) Doble pulsación con las dos ranuras llenas (E y luego X del mando dos pasos después, o un doble toque): la
## segunda no recoge de vuelta el arma que se acaba de soltar al lado (antes volvía a la mano y la nueva al suelo).
func test_doble_pulsacion_no_devuelve_el_arma_soltada(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var inicial: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	Juego.partida["arma_2"] = OTRA.duplicate(true)
	var jugador: Jugador = flujo.sala.jugador
	var objeto: Interactuable = flujo.armeria.dejar_en_suelo(ARMA, jugador.global_position)
	# Donde caerá la de la mano: el jugador queda entre las dos, al alcance de ambas.
	var caida: Vector2i = Exploracion.celda_libre(flujo.sala, objeto.celda + DatosRarezasArma.CAIDA_DESPLAZAMIENTO)
	var medio: Vector2 = (objeto.global_position + flujo.sala.to_global(flujo.sala.datos.centro(caida))) * 0.5
	jugador.global_position = medio
	if medio.distance_to(objeto.global_position) > DatosSecretos.RADIO_USO or medio.distance_to(flujo.sala.to_global(flujo.sala.datos.centro(caida))) > DatosSecretos.RADIO_USO:
		flujo.free()
		return "el escenario no deja al jugador al alcance de las dos armas"
	var tecla: InputEventKey = InputEventKey.new()
	tecla.physical_keycode = KEY_E
	var mando: InputEventJoypadButton = InputEventJoypadButton.new()
	mando.button_index = JOY_BUTTON_X
	_entrada(tecla, true)
	await arbol.physics_frame
	await arbol.physics_frame
	_entrada(tecla, false)
	_entrada(mando, true)
	await arbol.physics_frame
	await arbol.physics_frame
	_entrada(mando, false)
	await arbol.physics_frame
	var fallo: String = ""
	if _recogidas() != 1 or DatosRarezasArma.equipada(Juego.partida) != ARMA:
		fallo = "la segunda pulsación devolvió a la mano el arma soltada (%d recogidas, en la mano %s)" % [_recogidas(), DatosRarezasArma.equipada(Juego.partida).get("base", "")]
	elif _suelo(flujo, true).size() != 1 or _suelo(flujo, true)[0].datos["arma"] != inicial:
		fallo = "en el suelo debe quedar solo la que se llevaba en la mano"
	else:
		# Pasada la espera, la soltada se vuelve a coger con otra pulsación (el intercambio no la pierde).
		for _paso: int in range(ceili(DatosRarezasArma.RECOGER_ESPERA * Engine.physics_ticks_per_second) + 2):
			await arbol.physics_frame
		_entrada(tecla, true)
		# El jugador lee la pulsación en un paso y la partida la usa en el siguiente.
		for _paso: int in range(3):
			await arbol.physics_frame
		_entrada(tecla, false)
		if _recogidas() != 2 or DatosRarezasArma.equipada(Juego.partida) != inicial:
			fallo = "pasada la espera, el arma soltada debe poder recogerse otra vez"
	flujo.free()
	return fallo


## (b) Dos ranuras llenas: intercambio explícito. La de la mano queda en el suelo UNA vez, la segunda se conserva, la
## recogida desaparece, repetir la recogida del mismo objeto no hace nada y la soltada se puede volver a coger.
func test_intercambio_con_las_dos_ranuras_llenas(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var inicial: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	Juego.partida["arma_2"] = OTRA.duplicate(true)
	var objeto: Interactuable = flujo.armeria.dejar_en_suelo(ARMA, flujo.sala.jugador.global_position)
	var primera: bool = flujo.exploracion.interactuar(objeto)
	var repetida: bool = flujo.exploracion.interactuar(objeto)
	var suelo: Array[Interactuable] = _suelo(flujo, true)
	var fallo: String = ""
	if not primera or repetida or _recogidas() != 1 or suelo.size() != 1 or _suelo(flujo).size() != 1:
		fallo = "tras el intercambio debe verse una sola arma en el suelo (%d recogidas, %d visibles)" % [_recogidas(), suelo.size()]
	elif flujo.armeria.recoger(objeto) or _recogidas() != 1:
		fallo = "Armeria.recoger no debe procesar otra vez un arma ya cogida"
	elif suelo[0].datos["arma"] != inicial or Juego.partida["arma_2"] != OTRA or DatosRarezasArma.equipada(Juego.partida) != ARMA:
		fallo = "el intercambio debe soltar el arma de la mano y conservar la segunda"
	elif not flujo.exploracion.interactuar(suelo[0]) or DatosRarezasArma.equipada(Juego.partida) != inicial or _suelo(flujo, true).size() != 1:
		fallo = "el arma soltada se debe poder recuperar con otro intercambio"
	elif _suelo(flujo, true)[0].datos["arma"] != ARMA:
		fallo = "el segundo intercambio debe dejar en el suelo la que se llevaba"
	flujo.free()
	return fallo


## (d)+(e) Cofre: abrirlo dos veces no da dos armas; abierto y con el arma en el suelo, el punto de control lo guarda
## abierto; recogida y guardada, al continuar ni vuelve al suelo ni se duplica.
func test_cofre_abierto_y_recogida_en_puntos_de_control(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	await arbol.physics_frame
	await arbol.physics_frame
	var cofre: Interactuable = _crear_cofre(flujo)
	if cofre == null:
		flujo.free()
		return "falta el cofre del escenario"
	flujo.exploracion.interactuar(cofre)
	var segundo_uso: bool = flujo.exploracion.interactuar(cofre)
	var foto: Dictionary = flujo.foto_sala()
	flujo.free()
	flujo = _flujo(arbol, foto)
	cofre = _cofre_tutorial(flujo)
	if segundo_uso or cofre == null or not cofre.usado or _suelo(flujo).size() != 1:
		flujo.free()
		return "el cofre abierto debe conservar un solo botín pendiente"
	var arma: Interactuable = _suelo(flujo)[0]
	var esperada: Dictionary = arma.datos["arma"].duplicate(true)
	flujo.exploracion.interactuar(arma)
	await arbol.physics_frame
	await arbol.physics_frame
	flujo.persistir = true
	flujo.marcar_punto_control()
	var guardo: bool = flujo.guardar_si_estable()
	flujo.free()
	var leida: Dictionary = Guardado.leer(RUTA)
	var partida_leida: Dictionary = leida.get("partida") if leida.get("partida") is Dictionary else {}
	if not guardo or partida_leida.is_empty():
		return "no se pudo leer el punto de control de prueba"
	flujo = _flujo(arbol, partida_leida)
	cofre = _cofre_tutorial(flujo)
	var fallo: String = ""
	if cofre == null or not cofre.usado or DatosRarezasArma.equipada(Juego.partida) != esperada or _recogidas() != 1:
		fallo = "el cofre abierto y el arma equipada deben sobrevivir al guardado"
	elif not _suelo(flujo, true).is_empty() or not _suelo(flujo).is_empty():
		fallo = "el arma recogida reaparece al continuar"
	flujo.free()
	return fallo


## (c) El mapa solo avanza: no se vuelve a una sala. Al salir, el arma soltada en el intercambio se recicla en bits UNA
## vez (con aviso), no pasa a la sala siguiente y continuar allí no la recicla otra vez.
func test_salir_con_un_arma_soltada_la_recicla_una_vez(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var inicial: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	Juego.partida["arma_2"] = OTRA.duplicate(true)
	flujo.exploracion.interactuar(flujo.armeria.dejar_en_suelo(ARMA, flujo.sala.jugador.global_position))
	await arbol.physics_frame
	var bits: int = int(Juego.partida["bits"])
	var salida: String = await _salir(flujo, arbol)
	if salida != "":
		flujo.free()
		return salida
	var fallo: String = ""
	var esperados: int = bits + Armeria.bits_de(inicial, true)
	if int(Juego.partida["bits"]) != esperados or int(Juego.partida["informe_armas"].get("recicladas", {}).get("bits", 0)) != Armeria.bits_de(inicial, true):
		fallo = "el arma soltada debe reciclarse una vez al salir (%d bits, esperados %d)" % [int(Juego.partida["bits"]), esperados]
	elif not _suelo(flujo, true).is_empty() or not Juego.partida["armas_sala"].is_empty():
		fallo = "el arma soltada no debe pasar a la sala siguiente"
	else:
		var foto: Dictionary = Juego.partida.duplicate(true)
		flujo.free()
		flujo = _flujo(arbol, foto)
		if int(Juego.partida["bits"]) != esperados or not _suelo(flujo, true).is_empty():
			fallo = "continuar en la sala siguiente reciclo otra vez o devolvió el arma"
		elif DatosRarezasArma.equipada(Juego.partida) != ARMA or Juego.partida["arma_2"] != OTRA:
			fallo = "las dos ranuras deben seguir igual tras salir y continuar"
	flujo.free()
	return fallo


## (e) Abrir un cofre y salir sin recoger su arma: no se pierde en silencio (se recicla una vez) ni aparece en la siguiente.
func test_cofre_abierto_sin_recoger_al_salir(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	await arbol.physics_frame
	var cofre: Interactuable = _crear_cofre(flujo)
	if cofre == null or not flujo.exploracion.interactuar(cofre):
		flujo.free()
		return "no se pudo abrir el cofre del escenario"
	var suelo: Array[Interactuable] = _suelo(flujo)
	if suelo.size() != 1:
		flujo.free()
		return "el cofre debe dejar una sola arma (%d)" % suelo.size()
	var arma: Dictionary = suelo[0].datos["arma"]
	var bits: int = int(Juego.partida["bits"])
	var salida: String = await _salir(flujo, arbol)
	var fallo: String = salida
	if fallo == "" and int(Juego.partida["bits"]) != bits + Armeria.bits_de(arma, true):
		fallo = "el arma del cofre sin recoger debe reciclarse una vez al salir"
	elif fallo == "" and (not _suelo(flujo, true).is_empty() or _cofre_tutorial(flujo) != null):
		fallo = "ni el arma ni el cofre deben pasar a la sala siguiente"
	flujo.free()
	return fallo


## (f) Comprar un arma a PROXY usa el mismo intercambio (una vez, la de la mano al suelo) y se ve en la Armería.
func test_comprar_arma_a_proxy_usa_el_mismo_intercambio(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var inicial: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	Juego.partida["arma_2"] = OTRA.duplicate(true)
	Juego.partida["bits"] = 500
	var proxy: Tienda = flujo.armeria.comerciante
	proxy.comerciante = true
	proxy.articulos[&"arma"] = &"arma"
	proxy.armas[&"arma"] = ARMA.duplicate(true)
	flujo.abrir_tienda(proxy)
	var compra: bool = flujo.comprar(&"arma")
	var repetida: bool = flujo.comprar(&"arma")
	var suelo: Array[Interactuable] = _suelo(flujo, true)
	var correcto: bool = compra and not repetida and _recogidas() == 1 and suelo.size() == 1 and suelo[0].datos["arma"] == inicial \
		and Juego.partida["arma_2"] == OTRA and DatosRarezasArma.equipada(Juego.partida) == ARMA and "martillo" in flujo.historia["armeria_vista"]
	flujo.free()
	return "" if correcto else "la compra debe aplicar un solo intercambio y verse en la Armería"


## (b)+(d) Intercambio y luego guardar y continuar (por el archivo, como Continuar): la recogida no vuelve al suelo, la
## soltada sigue ahí UNA vez y se puede coger, y las dos ranuras quedan igual (nada se duplica ni se pierde).
func test_intercambio_guardado_y_continuar(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var inicial: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	Juego.partida["arma_2"] = OTRA.duplicate(true)
	flujo.exploracion.interactuar(flujo.armeria.dejar_en_suelo(ARMA, flujo.sala.jugador.global_position))
	# La sala se da por despejada en sus primeros pasos (sin eso no hay punto de control estable).
	await arbol.physics_frame
	await arbol.physics_frame
	flujo.persistir = true
	flujo.marcar_punto_control()
	var guardo: bool = flujo.guardar_si_estable()
	flujo.free()
	var leida: Dictionary = Guardado.leer(RUTA)
	var partida_leida: Dictionary = leida.get("partida") if leida.get("partida") is Dictionary else {}
	if not guardo or partida_leida.is_empty():
		return "no se pudo leer el punto de control de prueba"
	flujo = _flujo(arbol, partida_leida)
	var fallo: String = ""
	var suelo: Array[Interactuable] = _suelo(flujo, true)
	if DatosRarezasArma.equipada(Juego.partida) != ARMA or Juego.partida["arma_2"] != OTRA:
		fallo = "al continuar, las ranuras cambiaron"
	elif suelo.size() != 1 or _suelo(flujo).size() != 1 or suelo[0].datos["arma"] != inicial:
		fallo = "al continuar debe verse solo la soltada, una vez (%d visibles)" % suelo.size()
	elif not flujo.exploracion.interactuar(suelo[0]) or DatosRarezasArma.equipada(Juego.partida) != inicial or _suelo(flujo, true).size() != 1:
		fallo = "la soltada debe poder recogerse tras continuar (intercambio otra vez)"
	flujo.free()
	return fallo
