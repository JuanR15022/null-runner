extends RefCounted

## Fase 8Q · Aguante (pruebas LENTAS, dentro del check): 12 partidas seguidas en el mismo proceso sin fugas, guardar y
## cargar 500 veces, guardados rotos (vacío, truncado, JSON inválido, versión futura), morir y subir de nivel en el
## mismo fotograma, matar al jefe durante un cambio de fase, pausa durante una transición y cambiar idioma y
## resolución en plena partida. Todas exigen además que no se registre ningún error ni aviso del motor.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const RUTA: String = "user://test_aguante.json"
const PARTIDAS: int = 12
## Vuelta de calentamiento (una partida por clase) antes de medir: la primera vez se cargan y se quedan en caché los
## sprites, sonidos y guiones de cada clase y de cada sala; eso no es una fuga.
const CALENTAMIENTO: int = 3
## Margen de la memoria estática entre la partida 2 y la 12 (pedido: ±10 %).
const MARGEN_MEMORIA: float = 0.10
## Revisión 8Q (P2-2): cada partida pelea de verdad en una sala de combate (puerta, transición, oleadas, IA, balas,
## botín) con el control del bot durante estos fotogramas de física antes de morir.
const FOTOGRAMAS_COMBATE: int = 360
## Objetos (OBJECT_COUNT) que puede crecer la última vuelta de una clase frente a la primera vuelta medida de la misma
## clase: medido, sube una sola vez 6 objetos hacia la 7.ª vuelta medida (una caché que se llena) y luego se queda plano
## 17 vueltas. Además las dos últimas vueltas de cada clase deben tener exactamente los mismos objetos (una fuga de
## aunque sea un objeto por partida falla).
const MARGEN_OBJETOS: int = 8


## Recoge errores y avisos del motor mientras dura una prueba.
class Registro extends Logger:
	var lineas: Array[String] = []
	var _mutex: Mutex = Mutex.new()

	func _log_error(_funcion: String, archivo: String, linea: int, codigo: String, detalle: String, _notificar: bool, tipo: int, _trazas: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		lineas.append("%s %s:%d %s %s" % ["WARNING" if tipo == Logger.ERROR_TYPE_WARNING else "ERROR", archivo, linea, codigo, detalle])
		_mutex.unlock()

	func primera() -> String:
		_mutex.lock()
		var texto: String = lineas[0] if not lineas.is_empty() else ""
		_mutex.unlock()
		return texto


## Estado global que tocan las partidas (se restaura al acabar cada prueba).
func _foto_global() -> Dictionary:
	return {"meta": Juego.meta.duplicate(true), "historia": Guardado.historia.duplicate(true), "partida": Juego.partida.duplicate(true),
		"ajustes": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "ruta": Ajustes.ruta}


func _restaurar_global(foto: Dictionary, arbol: SceneTree) -> void:
	Juego.meta = foto["meta"]
	Guardado.historia.clear()
	Guardado.historia.merge(foto["historia"])
	Juego.partida = foto["partida"]
	Ajustes.valores.clear()
	Ajustes.valores.merge(foto["ajustes"])
	Ajustes.persistir = foto["persistir"]
	Ajustes.ruta = foto["ruta"]
	TranslationServer.set_locale(String(Ajustes.valores.get("idioma", "es")))
	Ajustes.aplicar(false)
	arbol.paused = false
	Engine.time_scale = 1.0
	Efectos.limpiar_filtros(0.0)
	Sonido.atenuar(&"pausa", false)
	for archivo: String in [RUTA, RUTA + ".bak", RUTA + ".tmp"]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(archivo)


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _fisica(arbol: SceneTree, veces: int) -> void:
	for _vez: int in range(veces):
		await arbol.physics_frame


func _accion(main: Node, nombre: StringName) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = nombre
	evento.pressed = true
	main.get_viewport().push_input(evento)
	var suelta: InputEventAction = InputEventAction.new()
	suelta.action = nombre
	suelta.pressed = false
	main.get_viewport().push_input(suelta)


## Golpes letales hasta acabar la partida (segunda vida y reinicio incluidos).
func _matar(flujo: Partida) -> void:
	for _intento: int in range(4):
		if flujo.acabada or not is_instance_valid(flujo.sala):
			return
		var salud: Salud = flujo.sala.jugador.salud
		salud.invulnerabilidad = 0.0
		salud.inmortal = false
		salud.recibir(Golpe.new(salud.maxima() * 10.0))


func _medir() -> Dictionary:
	return {
		"nodos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"huerfanos": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"memoria": float(Performance.get_monitor(Performance.MEMORY_STATIC)),
	}


## Última medida de la prueba de 12 partidas (docs/QA.md copia estos números de la salida).
var medidas: Array[Dictionary] = []


func test_doce_partidas_seguidas_sin_fugas(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto_global()
	var registro: Registro = Registro.new()
	OS.add_logger(registro)
	var fallos: PackedStringArray = []
	var main: PantallaPrincipal = _principal(arbol)
	# Misma semilla en todas: las partidas solo se distinguen por la clase.
	main._semilla_fija = "8128"
	await _esperar(arbol)
	main._jugar(DatosClases.ORDEN[0])
	await _esperar(arbol, 3)
	medidas.clear()
	# V2-4: rota por las clases que se pueden elegir en este guardado (las que se ganan jugando no salen en el portal).
	var jugables: Array[StringName] = DatosPersonajes.disponibles(Guardado.historia, Juego.meta)
	for vuelta: int in range(CALENTAMIENTO + PARTIDAS):
		var clase: StringName = jugables[vuelta % jugables.size()]
		if not main.flujo.hub:
			fallos.append("partida %d: no empieza en el Sótano" % (vuelta + 1))
			break
		main._empezar_seleccion(clase, &"", &"")
		await _fisica(arbol, 5)
		# Revisión 8Q (P2-2): de la entrada a la primera sala de combate por una puerta (transición real) y pelea con el bot.
		var combate: String = await _pelear_en_sala_de_combate(arbol, main)
		if combate != "":
			fallos.append("partida %d: %s" % [vuelta + 1, combate])
			break
		# Tras la pelea puede quedar una elección de exploit o un panel (el árbol en pausa): se cierran y se vuelve a matar.
		for _vez: int in range(30):
			_matar(main.flujo)
			await arbol.process_frame
			if main.flujo.acabada:
				break
			if not main.flujo.ofertas.is_empty():
				main._elegir(main.flujo.ofertas[0])
			main._limpiar_panel()
			arbol.paused = false
		if not main.flujo.acabada:
			var sala_viva: bool = is_instance_valid(main.flujo.sala)
			fallos.append("partida %d: no termina al morir (pausa %s, ofertas %s, sala %s, vida %s, retirada %s)" % [vuelta + 1, arbol.paused,
				main.flujo.ofertas, main.flujo.sala.tipo if sala_viva else "—", main.flujo.sala.jugador.salud.vida if sala_viva else -1.0,
				main.flujo.sala.jugador.salud.retirada if sala_viva else false])
			break
		main._volver_hub()
		# Lo liberado con queue_free se va en los fotogramas siguientes.
		await _esperar(arbol, 6)
		if vuelta >= CALENTAMIENTO:
			medidas.append(_medir())
	main.free()
	await _esperar(arbol, 2)
	OS.remove_logger(registro)
	_restaurar_global(foto, arbol)
	if fallos.is_empty() and medidas.size() == PARTIDAS:
		# Revisión 8Q (P2-2): se compara cada clase consigo misma (misma semilla y clase = misma partida): su primera
		# vuelta medida contra su última (la 1.ª con la 10.ª, la 2.ª con la 11.ª y la 3.ª con la 12.ª).
		var clases: int = jugables.size()
		var serie: PackedStringArray = []
		for medida: Dictionary in medidas:
			serie.append(str(medida["objetos"]))
		print("Aguante: objetos tras cada vuelta medida: ", ", ".join(serie))
		for indice: int in range(clases):
			var primera: Dictionary = medidas[indice]
			var ultima: Dictionary = medidas[PARTIDAS - clases + indice]
			var clase: StringName = jugables[(CALENTAMIENTO + indice) % clases]
			print("Aguante 12 partidas (tras %d de calentamiento), %s, vuelta %d → %d: nodos %d → %d, huérfanos %d → %d, objetos %d → %d, memoria estática %.1f → %.1f MB" % [CALENTAMIENTO,
				clase, indice + 1, PARTIDAS - clases + indice + 1, primera["nodos"], ultima["nodos"], primera["huerfanos"], ultima["huerfanos"],
				primera["objetos"], ultima["objetos"], primera["memoria"] / 1048576.0, ultima["memoria"] / 1048576.0])
			if ultima["nodos"] > primera["nodos"]:
				fallos.append("%s: los nodos crecen en el Sótano: %d → %d" % [clase, primera["nodos"], ultima["nodos"]])
			if ultima["huerfanos"] > primera["huerfanos"]:
				fallos.append("%s: los huérfanos crecen: %d → %d" % [clase, primera["huerfanos"], ultima["huerfanos"]])
			if ultima["objetos"] > primera["objetos"] + MARGEN_OBJETOS:
				fallos.append("%s: los objetos crecen: %d → %d" % [clase, primera["objetos"], ultima["objetos"]])
			var penultima: Dictionary = medidas[PARTIDAS - 2 * clases + indice]
			if ultima["objetos"] != penultima["objetos"]:
				fallos.append("%s: los objetos siguen creciendo al final: %d → %d" % [clase, penultima["objetos"], ultima["objetos"]])
			if absf(ultima["memoria"] - primera["memoria"]) > primera["memoria"] * MARGEN_MEMORIA:
				fallos.append("%s: la memoria estática varía más del 10 %%: %.1f → %.1f MB" % [clase, primera["memoria"] / 1048576.0, ultima["memoria"] / 1048576.0])
	if not registro.lineas.is_empty():
		fallos.append("%d errores o avisos: %s" % [registro.lineas.size(), registro.primera()])
	return "" if fallos.is_empty() else "; ".join(fallos)


## Revisión 8Q (P2-2): NULL cruza la primera puerta de la entrada, entra en una sala de combate (transición de verdad)
## y pelea con el control del bot (oleadas, IA, balas, botín y, si sube de nivel, la elección de exploit).
func _pelear_en_sala_de_combate(arbol: SceneTree, main: PantallaPrincipal) -> String:
	var flujo: Partida = main.flujo
	if not is_instance_valid(flujo.sala) or flujo.sala.puertas.is_empty():
		return "la entrada no tiene puertas"
	for _espera: int in range(120):
		if flujo.sala.despejada:
			break
		await arbol.physics_frame
	var entrada: Sala = flujo.sala
	entrada.jugador.global_position = entrada.puertas[0].global_position
	if not flujo.usar_puerta(0):
		return "no se pudo usar la puerta de la entrada"
	for _espera: int in range(120):
		await arbol.process_frame
		if is_instance_valid(flujo.sala) and flujo.sala != entrada:
			break
	var sala: Sala = flujo.sala
	if not is_instance_valid(sala) or sala == entrada or not sala.tipo in [&"combate", &"elite", &"desafio"]:
		return "la puerta no llevó a una sala de combate"
	var control: ControlBot = ControlBot.new()
	control.navegacion = sala.navegacion
	sala.jugador.control = control
	sala.jugador.salud.inmortal = true
	var enemigos: int = 0
	for _cuadro: int in range(FOTOGRAMAS_COMBATE):
		if not flujo.ofertas.is_empty():
			main._elegir(flujo.ofertas[0])
		if flujo.en_tienda or arbol.paused:
			main._limpiar_panel()
			arbol.paused = false
		enemigos = maxi(enemigos, arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS).size())
		await arbol.physics_frame
		if not is_instance_valid(flujo.sala) or flujo.sala != sala:
			break
	# Si despejó la sala, se cierran la elección de exploit y los paneles antes de morir.
	for _vez: int in range(10):
		if not flujo.ofertas.is_empty():
			main._elegir(flujo.ofertas[0])
		main._limpiar_panel()
		arbol.paused = false
		await arbol.process_frame
	if enemigos == 0:
		return "en la sala de combate no apareció ningún enemigo"
	if is_instance_valid(sala) and sala.jugador.ataques_hechos <= 0:
		return "el bot no atacó en la sala de combate"
	return ""


func test_guardar_y_cargar_500_veces_sin_corrupcion(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto_global()
	var registro: Registro = Registro.new()
	OS.add_logger(registro)
	var fallo: String = ""
	var datos: Dictionary = Guardado.nuevo()
	for vuelta: int in range(500):
		var partida: Dictionary = Juego.datos_iniciales(DatosClases.ORDEN[vuelta % 3], 9_000_000_000_000_000 + vuelta)
		partida.merge({"zona": 1 + vuelta % 3, "sala": vuelta % Sector.PASOS.size(), "nivel": 1 + vuelta % DatosClases.NIVEL_MAXIMO,
			"bits": vuelta * 3, "exploits": {"virus": 1 + vuelta % DatosExploits.MAXIMO}, "tiempo": vuelta * 1.25}, true)
		datos["meta"]["datos"] = vuelta
		datos["meta"]["partidas"] = vuelta / 2
		datos["historia"]["fragmentos"] = ["f%d" % vuelta]
		datos["partida"] = partida if vuelta % 5 != 0 else null
		if Guardado.escribir(datos, RUTA) != OK:
			fallo = "vuelta %d: no se pudo escribir" % vuelta
			break
		var leido: Dictionary = Guardado.leer(RUTA)
		var partida_leida: Variant = leido["partida"]
		if int(leido["meta"]["datos"]) != vuelta or leido["historia"]["fragmentos"] != ["f%d" % vuelta]:
			fallo = "vuelta %d: meta o historia distintas al cargar" % vuelta
		elif (partida_leida == null) != (vuelta % 5 == 0):
			fallo = "vuelta %d: la partida aparece o desaparece" % vuelta
		elif partida_leida != null and (int(partida_leida["semilla"]) != 9_000_000_000_000_000 + vuelta
				or int(partida_leida["zona"]) != 1 + vuelta % 3 or int(partida_leida["exploits"]["virus"]) != 1 + vuelta % DatosExploits.MAXIMO
				or not is_equal_approx(float(partida_leida["tiempo"]), vuelta * 1.25)):
			fallo = "vuelta %d: la partida cargada no es la guardada" % vuelta
		elif FileAccess.file_exists(RUTA + ".tmp") or FileAccess.file_exists(RUTA + ".bak"):
			fallo = "vuelta %d: quedan .tmp o .bak tras un guardado correcto" % vuelta
		if fallo != "":
			break
		# Punto fijo: lo cargado se vuelve a guardar y se vuelve a cargar idéntico.
		if vuelta % 50 == 0:
			Guardado.escribir(leido, RUTA)
			if JSON.stringify(Guardado.leer(RUTA), "", true) != JSON.stringify(leido, "", true):
				fallo = "vuelta %d: guardar lo cargado cambia el archivo" % vuelta
				break
	OS.remove_logger(registro)
	_restaurar_global(foto, arbol)
	if fallo == "" and not registro.lineas.is_empty():
		fallo = "%d errores o avisos: %s" % [registro.lineas.size(), registro.primera()]
	return fallo


func test_guardados_rotos_arrancan_limpios_con_bak(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto_global()
	var bueno: Dictionary = Guardado.nuevo()
	bueno["meta"]["datos"] = 321
	bueno["partida"] = Juego.datos_iniciales(&"rootkit", 55)
	var texto_bueno: String = JSON.stringify(bueno, "", true, true)
	var futuro: Dictionary = bueno.duplicate(true)
	futuro["version"] = Guardado.VERSION + 1
	var casos: Dictionary = {
		"vacío": "",
		"truncado a la mitad": texto_bueno.substr(0, texto_bueno.length() / 2),
		"JSON inválido": "{\"version\": 2, \"meta\": {oops",
		"versión futura": JSON.stringify(futuro),
	}
	var fallos: PackedStringArray = []
	for nombre: String in casos:
		var registro: Registro = Registro.new()
		OS.add_logger(registro)
		for archivo: String in [RUTA, RUTA + ".bak", RUTA + ".tmp"]:
			if FileAccess.file_exists(archivo):
				DirAccess.remove_absolute(archivo)
		var archivo_roto: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
		archivo_roto.store_string(casos[nombre])
		archivo_roto.close()
		# Arranque: lo mismo que hace Guardado._ready, y luego el menú principal.
		var datos: Dictionary = Guardado.leer(RUTA)
		if datos["partida"] != null or int(datos["meta"]["datos"]) != 0 or int(datos["version"]) != Guardado.VERSION:
			fallos.append("%s: no arranca con un guardado nuevo" % nombre)
		if not FileAccess.file_exists(RUTA + ".bak") or FileAccess.get_file_as_string(RUTA + ".bak") != casos[nombre]:
			fallos.append("%s: no deja el .bak con el contenido original" % nombre)
		Guardado.historia.clear()
		Guardado.historia.merge(datos["historia"])
		Juego.meta = datos["meta"]
		var main: PantallaPrincipal = _principal(arbol)
		await _esperar(arbol, 3)
		var botones: int = 0
		if is_instance_valid(main._caja):
			for hijo: Node in main._caja.get_children():
				botones += int(hijo is Button)
		if botones == 0:
			fallos.append("%s: el menú principal no aparece" % nombre)
		# Tras arrancar se puede jugar y guardar encima sin perder el .bak.
		main._jugar(DatosClases.ORDEN[0])
		await _esperar(arbol, 2)
		if not is_instance_valid(main.flujo) or not main.flujo.hub:
			fallos.append("%s: no se llega al Sótano" % nombre)
		main.free()
		await _esperar(arbol, 2)
		if nombre != "versión futura" and Guardado.guardar_partida(null, RUTA) != OK:
			fallos.append("%s: no se puede guardar encima" % nombre)
		if nombre == "versión futura" and Guardado.guardar_partida(null, RUTA) != ERR_UNAVAILABLE:
			fallos.append("versión futura: se sobrescribe un guardado más nuevo")
		OS.remove_logger(registro)
		if not registro.lineas.is_empty():
			fallos.append("%s: %d errores o avisos: %s" % [nombre, registro.lineas.size(), registro.primera()])
		_restaurar_global(foto, arbol)
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_morir_y_subir_de_nivel_en_el_mismo_fotograma(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto_global()
	var registro: Registro = Registro.new()
	OS.add_logger(registro)
	var fallos: PackedStringArray = []
	for orden: String in ["nivel y muerte", "muerte y nivel"]:
		var main: PantallaPrincipal = _principal(arbol)
		await _esperar(arbol)
		main._nuevo_flujo()
		main.flujo.empezar(&"script_kiddie", 4242, false)
		await _fisica(arbol, 10)
		var nivel: int = int(Juego.partida["nivel"])
		if orden == "nivel y muerte":
			Juego.ganar_xp(Juego.xp_siguiente() * 3)
			_matar(main.flujo)
		else:
			_matar(main.flujo)
			Juego.ganar_xp(Juego.xp_siguiente() * 3)
		await _esperar(arbol, 4)
		if not main.flujo.acabada:
			fallos.append("%s: la partida no acaba" % orden)
		var titulo: Label = main._caja.get_child(0) as Label if is_instance_valid(main._caja) and main._caja.get_child_count() > 0 else null
		if titulo == null or titulo.text != main.tr("HUD_MUERTE"):
			fallos.append("%s: no sale la pantalla de muerte (la elección de exploit la tapa)" % orden)
		if orden == "muerte y nivel" and int(Juego.partida["nivel"]) != nivel:
			fallos.append("muerte y nivel: sube de nivel después de morir")
		if not arbol.paused:
			fallos.append("%s: la pantalla de muerte no pausa" % orden)
		main._volver_hub()
		await _esperar(arbol, 3)
		if arbol.paused or not main.flujo.hub:
			fallos.append("%s: no se vuelve al Sótano jugable" % orden)
		main.free()
		await _esperar(arbol, 2)
	OS.remove_logger(registro)
	_restaurar_global(foto, arbol)
	if not registro.lineas.is_empty():
		fallos.append("%d errores o avisos: %s" % [registro.lineas.size(), registro.primera()])
	return "" if fallos.is_empty() else "; ".join(fallos)


## Partida en la sala del jefe del sector 1 con el jugador inmortal y la presentación terminada.
func _sala_jefe(arbol: SceneTree) -> Array:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(&"rompehielos", 777)
	datos.merge({"zona": 1, "sala": Sector.PASOS.size() - 1}, true)
	flujo.continuar(datos)
	flujo.sala.jugador.salud.inmortal = true
	var jefe: Jefe = null
	for _vez: int in range(600):
		await arbol.physics_frame
		for nodo: Node in arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
			if nodo is Jefe:
				jefe = nodo as Jefe
		if jefe != null and jefe.etapa != Jefe.Etapa.PRESENTACION:
			break
	return [flujo, jefe]


## La sala del jefe se despeja cuando acaba su caída y se recogen sus memorias (como mucho 15 s de juego).
func _hasta_despejar(arbol: SceneTree, flujo: Partida) -> void:
	for _vez: int in range(900):
		if flujo.sala.despejada:
			return
		await arbol.physics_frame


func test_matar_al_jefe_durante_un_cambio_de_fase(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto_global()
	var registro: Registro = Registro.new()
	OS.add_logger(registro)
	var fallos: PackedStringArray = []
	var derrotas: Array[StringName] = []
	var fases: Array = []
	var al_derrotar: Callable = func(id: StringName) -> void: derrotas.append(id)
	var al_cambiar: Callable = func(id: StringName, fase: int) -> void: fases.append([id, fase])
	Eventos.jefe_derrotado.connect(al_derrotar)
	Eventos.jefe_fase.connect(al_cambiar)
	# 1) Golpe que cruza el umbral y, en el mismo fotograma, otro letal (y uno periódico): la transición los bloquea.
	var piezas: Array = await _sala_jefe(arbol)
	var flujo: Partida = piezas[0]
	var jefe: Jefe = piezas[1]
	if flujo.sala.tipo != &"jefe" or jefe == null or jefe.etapa == Jefe.Etapa.PRESENTACION:
		fallos.append("no se llegó a pelear con el jefe (prueba inválida)")
	else:
		var maxima: float = jefe.salud.maxima()
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(jefe.salud.vida - maxima * DatosJefes.UMBRALES[0] + 1.0))
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(maxima * 10.0))
		var quemadura: Golpe = Golpe.new(maxima * 10.0)
		quemadura.etiquetas.append(&"periodico")
		jefe.sin_tope = true
		jefe.salud.recibir(quemadura)
		if jefe.fase != 2 or jefe.etapa != Jefe.Etapa.TRANSICION or jefe.salud.vida <= 0.0:
			fallos.append("el golpe letal en la transición no se bloquea (fase %d, vida %.0f)" % [jefe.fase, jefe.salud.vida])
		await _fisica(arbol, ceili(DatosJefes.TRANSICION * Engine.physics_ticks_per_second) + 5)
		if jefe.salud.invulnerable:
			fallos.append("el jefe sigue invulnerable tras la transición")
		# V2.5: un golpe letal al salir de la transición lo deja en la fase 3 (Salud.suelo: ninguna ráfaga se salta una
		# fase); al salir de esa transición, el golpe letal lo mata una sola vez y la sala se despeja.
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(maxima * 10.0))
		if jefe.fase != 3 or jefe.salud.vida <= 0.0:
			fallos.append("el golpe letal en la fase 2 se salta la fase 3 (fase %d, vida %.0f)" % [jefe.fase, jefe.salud.vida])
		await _fisica(arbol, ceili(DatosJefes.TRANSICION * Engine.physics_ticks_per_second) + 5)
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(maxima * 10.0))
		await _hasta_despejar(arbol, flujo)
		if derrotas.size() != 1 or not flujo.sala.despejada or flujo.acabada:
			fallos.append("tras la transición el jefe no muere bien (derrotas %d, despejada %s)" % [derrotas.size(), flujo.sala.despejada])
	flujo.free()
	# 2) Un solo golpe que cruza los dos umbrales y mata. V2.5: ya no mata ni se salta fases (Salud.suelo): deja al jefe en la
	# fase 2, con su transición; en la fase 3, sin suelo, un golpe letal lo mata una sola vez y limpia sus patrones.
	derrotas.clear()
	fases.clear()
	piezas = await _sala_jefe(arbol)
	flujo = piezas[0]
	jefe = piezas[1]
	if jefe == null or jefe.etapa == Jefe.Etapa.PRESENTACION:
		fallos.append("segunda pelea: no se llegó al jefe (prueba inválida)")
	else:
		jefe.sin_tope = true
		jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * 10.0))
		if derrotas.size() != 0 or fases != [[jefe.id_jefe, 2]] or jefe.salud.vida <= 0.0:
			fallos.append("golpe que cruza las fases: derrotas %d, fases %s (debe quedar en la fase 2)" % [derrotas.size(), str(fases)])
		for fase: int in [2, 3]:
			await _fisica(arbol, ceili(DatosJefes.TRANSICION * Engine.physics_ticks_per_second) + 5)
			jefe.sin_tope = true
			jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * 10.0))
		await _hasta_despejar(arbol, flujo)
		if derrotas.size() != 1 or fases.size() != 2 or not flujo.sala.despejada:
			fallos.append("golpe que cruza las fases y mata: derrotas %d, fases %s, despejada %s" % [derrotas.size(), str(fases), flujo.sala.despejada])
		if not arbol.get_nodes_in_group(PatronJefe.GRUPO).is_empty():
			fallos.append("quedan patrones del jefe tras su muerte")
	flujo.free()
	await _esperar(arbol, 2)
	Eventos.jefe_derrotado.disconnect(al_derrotar)
	Eventos.jefe_fase.disconnect(al_cambiar)
	OS.remove_logger(registro)
	_restaurar_global(foto, arbol)
	if not registro.lineas.is_empty():
		fallos.append("%d errores o avisos: %s" % [registro.lineas.size(), registro.primera()])
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_pausa_durante_una_transicion(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto_global()
	var registro: Registro = Registro.new()
	OS.add_logger(registro)
	var fallos: PackedStringArray = []
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rootkit", 3131, false)
	await _fisica(arbol, 5)
	for vez: int in range(3):
		var sala: Sala = main.flujo.sala
		sala.despejada = true
		sala.jugador.global_position = sala.puertas[0].global_position
		if not main.flujo.usar_puerta(0):
			fallos.append("salto %d: no se puede usar la puerta (prueba inválida)" % vez)
			break
		# Pausa (y mapa) pulsados en pleno cambio de sala: se ignoran.
		_accion(main, &"pausa")
		_accion(main, &"mapa")
		if arbol.paused or main._pausa_manual or main._mapa_abierto:
			fallos.append("salto %d: la pausa o el mapa se abren durante la transición" % vez)
		await _esperar(arbol, 3)
		if main.flujo.sala == sala or main.flujo.cambiando():
			fallos.append("salto %d: la sala nueva no entra" % vez)
		# Una tienda o una elección de exploit pausan a propósito: se cierran como lo haría el jugador.
		if main.flujo.en_tienda:
			main._salir_tienda()
		while not main.flujo.ofertas.is_empty():
			main._elegir(main.flujo.ofertas[0])
		await _esperar(arbol)
		if arbol.paused or is_instance_valid(main._velo_pausa):
			fallos.append("salto %d: la sala nueva (%s) entra en pausa o con velo" % [vez, main.flujo.sala.tipo])
		# Después sí se pausa y se reanuda con normalidad.
		_accion(main, &"pausa")
		await _esperar(arbol)
		if not arbol.paused or not main._pausa_manual:
			fallos.append("salto %d: la pausa no se abre tras la transición" % vez)
		_accion(main, &"pausa")
		await _esperar(arbol)
		if arbol.paused:
			fallos.append("salto %d: la pausa no se cierra" % vez)
		# Pausa abierta justo antes de la puerta: al reanudar se puede salir.
		await _fisica(arbol, 3)
	main.free()
	await _esperar(arbol, 2)
	OS.remove_logger(registro)
	_restaurar_global(foto, arbol)
	if not registro.lineas.is_empty():
		fallos.append("%d errores o avisos: %s" % [registro.lineas.size(), registro.primera()])
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_cambiar_idioma_y_resolucion_en_plena_partida(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto_global()
	var registro: Registro = Registro.new()
	OS.add_logger(registro)
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 5151, false)
	await _fisica(arbol, 10)
	var tiempo: float = main.flujo.sala.tiempo
	for cambio: Array in [["idioma", "en"], ["resolucion", "1920x1080"], ["modo_pantalla", "ventana"], ["resolucion", "1280x720"],
			["modo_pantalla", "completa"], ["idioma", "es"]]:
		if Ajustes.cambiar(cambio[0], cambio[1]) != OK:
			fallos.append("no se aplica %s = %s" % cambio)
		await _fisica(arbol, 5)
		if cambio[0] == "idioma" and TranslationServer.get_locale() != cambio[1]:
			fallos.append("el idioma no cambia a " + String(cambio[1]))
	# Con la pausa abierta también.
	_accion(main, &"pausa")
	await _esperar(arbol)
	Ajustes.cambiar("idioma", "en")
	await _esperar(arbol)
	Ajustes.cambiar("idioma", "es")
	_accion(main, &"pausa")
	await _fisica(arbol, 10)
	if main.flujo.acabada or not is_instance_valid(main.flujo.sala) or main.flujo.sala.tiempo <= tiempo:
		fallos.append("la partida no sigue tras los cambios")
	if arbol.paused:
		fallos.append("la partida queda en pausa")
	main.free()
	await _esperar(arbol, 2)
	OS.remove_logger(registro)
	_restaurar_global(foto, arbol)
	if not registro.lineas.is_empty():
		fallos.append("%d errores o avisos: %s" % [registro.lineas.size(), registro.primera()])
	return "" if fallos.is_empty() else "; ".join(fallos)
