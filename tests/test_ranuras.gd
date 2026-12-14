extends RefCounted

## V2.3: ranuras de guardado y B-054 («Continuar» atrapado en el modo prueba).
## - El modo prueba nunca pisa la partida normal ni el progreso: activar → guardar → salir → Continuar vuelve a la normal.
## - La partida de prueba vive en la ranura PRUEBA; al acabarla, la ranura se vacía.
## - Ranuras de campaña independientes; logros, Armería y récords globales; copiar y borrar (con copia .bak).
## - Migración del guardado antiguo a la ranura 1 (y rescate de la partida normal si la que había era de prueba).
## - Resumen de las tarjetas e interfaz usable con acciones de mando (ui_left/right/up/down, aceptar y atrás).

const CARPETA: String = "user://prueba_ranuras"
const LEGADO: String = "user://prueba_ranuras_legado.json"
const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _limpiar() -> void:
	if DirAccess.dir_exists_absolute(CARPETA):
		for archivo: String in DirAccess.get_files_at(CARPETA):
			DirAccess.remove_absolute(CARPETA.path_join(archivo))
		DirAccess.remove_absolute(CARPETA)
	for archivo: String in [LEGADO, LEGADO + ".tmp", LEGADO + ".bak", Guardado.ruta_respaldo(LEGADO, 2), LEGADO + ".base"]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(archivo)


func _inicio() -> Dictionary:
	var previo: Dictionary = {"estado": EscenarioGuardado.copiar_estado(), "carpeta": Guardado.carpeta_ranuras,
		"global": Guardado.ruta_global, "activa": Guardado.ranura_activa, "memoria": Guardado._global.duplicate(true),
		"partida": Juego.partida.duplicate(true), "migracion": Guardado.migracion.duplicate(true)}
	_limpiar()
	Guardado.carpeta_ranuras = CARPETA
	Guardado.ruta_global = CARPETA.path_join("global.json")
	Guardado.cargar_global()
	EscenarioGuardado.estado_limpio()
	Juego.prueba = false
	PanelRanuras.muestra = {}
	return previo


func _fin(previo: Dictionary) -> void:
	Juego.prueba = false
	_limpiar()
	Guardado.carpeta_ranuras = previo["carpeta"]
	Guardado.ruta_global = previo["global"]
	Guardado.ranura_activa = previo["activa"]
	Guardado._global = previo["memoria"]
	Guardado.migracion = previo["migracion"]
	Guardado.version_futura = false
	EscenarioGuardado.restaurar_estado(previo["estado"])
	Juego.partida = previo["partida"]


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _accion(main: Node, nombre: StringName) -> void:
	var evento: InputEventAction = InputEventAction.new()
	evento.action = nombre
	evento.pressed = true
	main.get_viewport().push_input(evento)
	var suelta: InputEventAction = InputEventAction.new()
	suelta.action = nombre
	suelta.pressed = false
	main.get_viewport().push_input(suelta)


func _textos_botones(main: PantallaPrincipal) -> PackedStringArray:
	var textos: PackedStringArray = []
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if not nodo is PanelRanuras.TarjetaRanura:
			textos.append((nodo as Button).text)
	return textos


func _boton(main: PantallaPrincipal, texto: String) -> Button:
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if (nodo as Button).text == texto:
			return nodo as Button
	return null


func _foco(main: PantallaPrincipal) -> Control:
	return main.get_viewport().gui_get_focus_owner()


## Partida normal a medias guardada en la ranura activa (sin jugar: los datos iniciales con algo de avance).
func _guardar_partida_normal(clase: StringName = &"rootkit", zona: int = 2, sala: int = 6) -> Dictionary:
	Juego.iniciar_partida(clase, 4242)
	Juego.partida.merge({"zona": zona, "sala": sala, "nodo": sala, "nivel": 14, "bits": 276, "tiempo": 2701.5}, true)
	var partida: Dictionary = Juego.partida.duplicate(true)
	Guardado.guardar_partida(partida)
	return partida


# --- B-054: el modo prueba no pisa la partida normal ---

## El caso de Juan: jugar, activar el código, guardar, salir y pulsar Continuar. Tiene que volver la partida normal.
func test_activar_guardar_salir_y_continuar_vuelve_a_la_partida_normal(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Juego.meta["datos"] = 20
	Guardado.historia["logros"] = ["primer_jefe"]
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, Guardado.RUTA)
	flujo.empezar(&"rootkit", 501, false)
	var normal: String = EscenarioGuardado.texto(Guardado.leer()["partida"])
	var meta_antes: String = EscenarioGuardado.texto(Guardado.leer()["meta"])
	var historia_antes: String = EscenarioGuardado.texto(Guardado.leer()["historia"])
	if Guardado.leer()["partida"] == null:
		fallos.append("la partida normal no se guardó al entrar en la sala")
	if ModoPrueba.activar_en_vivo(flujo) != &"activado":
		fallos.append("no se activó el código en vivo")
	# Se juega con todo: moneda, meta y logros falsos, y varios guardados (punto de control y a mano).
	Juego.meta["datos"] = 99999
	Guardado.historia["logros"].append("intruso")
	flujo.marcar_punto_control()
	flujo.guardar_si_estable()
	Guardado.guardar_partida(Juego.partida)
	Guardado.guardar_meta()
	# Salir al menú (o cerrar el juego) y volver a abrir.
	flujo.free()
	var guardada: Variant = EscenarioGuardado.reiniciar(Guardado.RUTA)
	if not guardada is Dictionary:
		fallos.append("al volver no hay partida para Continuar")
	else:
		if ModoPrueba.marcada(guardada):
			fallos.append("Continuar lleva a la partida de prueba")
		if EscenarioGuardado.texto(guardada) != normal:
			fallos.append("la partida normal guardada cambió con el modo prueba")
		if (guardada["exploits"] as Dictionary).size() > 3:
			fallos.append("la partida normal guardada lleva los exploits del código")
	if EscenarioGuardado.texto(Guardado.leer()["meta"]) != meta_antes or EscenarioGuardado.texto(Guardado.leer()["historia"]) != historia_antes:
		fallos.append("el progreso guardado cambió con el modo prueba")
	if "intruso" in Guardado._global["historia"].get("logros", []):
		fallos.append("un logro de la partida de prueba llegó al archivo global")
	var prueba: Variant = Guardado.partida_prueba()
	if not prueba is Dictionary or not ModoPrueba.marcada(prueba):
		fallos.append("la partida de prueba no quedó en la ranura PRUEBA")
	if bool(Guardado.resumen_ranura(DatosRanuras.PRUEBA)["vacia"]) or bool(Guardado.resumen_ranura(1)["prueba"]):
		fallos.append("los resúmenes no separan la campaña de la PRUEBA")
	# Continuar de verdad: partida normal, sin capa de prueba.
	if guardada is Dictionary:
		var cont: Partida = EscenarioGuardado.nueva_partida(arbol, Guardado.RUTA)
		cont.continuar(guardada)
		if cont.prueba or Juego.prueba or ModoPrueba.encendido():
			fallos.append("al continuar la partida normal sigue en modo prueba")
		cont.free()
	_fin(previo)
	return "; ".join(fallos)


## El código puesto en Opciones (pendiente): la partida de prueba que empieza no reemplaza la partida normal a medias,
## y al acabarla la ranura PRUEBA queda vacía.
func test_codigo_pendiente_no_reemplaza_la_partida_a_medias(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	_guardar_partida_normal()
	var normal: String = EscenarioGuardado.texto(Guardado.leer()["partida"])
	if ModoPrueba.intentar("juanjose", Guardado.RUTA, true) != &"ok":
		fallos.append("no aceptó el código")
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, Guardado.RUTA)
	flujo.empezar(&"script_kiddie", 77, false)
	if not flujo.prueba:
		fallos.append("la partida no empezó en modo prueba")
	flujo.marcar_punto_control()
	flujo.guardar_si_estable()
	var disco: Dictionary = Guardado.leer()
	if EscenarioGuardado.texto(disco["partida"]) != normal:
		fallos.append("la partida de prueba pisó la partida normal a medias")
	if bool(disco["historia"].get(DatosCodigos.CLAVE_PENDIENTE, false)):
		fallos.append("el código gastado sigue pendiente en el disco")
	var prueba: Variant = Guardado.partida_prueba()
	if not prueba is Dictionary or String(prueba["clase"]) != "script_kiddie":
		fallos.append("la partida de prueba no está en la ranura PRUEBA")
	flujo._finalizar(false)
	flujo.free()
	if Guardado.partida_prueba() != null or FileAccess.file_exists(Guardado.ruta_ranura(DatosRanuras.PRUEBA)):
		fallos.append("la ranura PRUEBA no quedó vacía al acabar la partida de prueba")
	if EscenarioGuardado.texto(Guardado.leer()["partida"]) != normal:
		fallos.append("acabar la partida de prueba borró la partida normal")
	_fin(previo)
	return "; ".join(fallos)


## Desactivar el código devuelve el poder exacto de la foto y nada de lo hecho con él llega a la campaña.
func test_desactivar_restaura_la_foto_y_la_campana_no_cambia(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, Guardado.RUTA)
	flujo.empezar(&"rompehielos", 502, false)
	Juego.partida["vida"] = flujo.sala.jugador.salud.vida
	var poder: Dictionary = {}
	for clave: String in DatosCodigos.FOTO_CLAVES:
		if Juego.partida.has(clave):
			poder[clave] = EscenarioGuardado.texto(Juego.partida[clave])
	var disco_antes: String = EscenarioGuardado.resumen(Guardado.leer())
	ModoPrueba.activar_en_vivo(flujo)
	Juego.moneda(&"bits", 500)
	if ModoPrueba.desactivar_en_vivo(flujo) != &"desactivado":
		fallos.append("no se pudo desactivar")
	for clave: String in poder:
		if EscenarioGuardado.texto(Juego.partida.get(clave)) != poder[clave]:
			fallos.append("tras desactivar, %s no es el de la foto" % clave)
	if EscenarioGuardado.resumen(Guardado.leer()) != disco_antes:
		fallos.append("activar y desactivar cambió el guardado de la campaña")
	flujo.free()
	_fin(previo)
	return "; ".join(fallos)


# --- Ranuras ---

func test_ranuras_de_campana_independientes(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var historia: Dictionary = Guardado.historia
	var meta: Dictionary = Juego.meta
	Juego.meta["datos"] = 50
	Guardado.historia["fragmentos"] = ["recuerdos_2"]
	_guardar_partida_normal()
	if Guardado.activar_ranura(2) != OK or Guardado.ranura_activa != 2:
		fallos.append("no se pudo activar la ranura 2")
	if not is_same(historia, Guardado.historia) or not is_same(meta, Juego.meta):
		fallos.append("cambiar de ranura cambió los diccionarios compartidos de historia o meta")
	if int(Juego.meta["datos"]) != 0 or not (Guardado.historia["fragmentos"] as Array).is_empty() or Guardado.leer()["partida"] != null:
		fallos.append("la ranura 2 nueva heredó la campaña de la 1")
	Juego.meta["datos"] = 7
	Guardado.guardar_meta()
	Guardado.activar_ranura(1)
	if int(Juego.meta["datos"]) != 50 or (Guardado.historia["fragmentos"] as Array).size() != 1 or not Guardado.leer()["partida"] is Dictionary:
		fallos.append("al volver a la ranura 1 no está su campaña")
	if int(Guardado.datos_ranura(2)["meta"]["datos"]) != 7:
		fallos.append("la ranura 2 no guardó lo suyo")
	# La ranura activa se recuerda al volver a abrir el juego.
	Guardado.activar_ranura(3)
	Guardado.cargar_global()
	if Guardado.ranura_activa != 3:
		fallos.append("no se recuerda la ranura activa")
	if Guardado.activar_ranura(DatosRanuras.CAMPANA + 1) == OK or Guardado.activar_ranura(DatosRanuras.PRUEBA) == OK:
		fallos.append("se pudo activar una ranura que no es de campaña")
	if not Guardado.hay_partida_en_curso():
		fallos.append("hay_partida_en_curso no ve la partida de la ranura 1")
	_fin(previo)
	return "; ".join(fallos)


func test_logros_armeria_y_records_son_globales(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Guardado.historia["logros"] = ["primer_jefe"]
	Guardado.historia["armeria_vista"] = ["laser"]
	Guardado.historia["contadores"] = {"gato": 3}
	Guardado.historia["records"] = {"mejor_tiempo": 900.0, "max_bajas": 40}
	Juego.meta["records_arcade"] = {"infinito": [{"puntos": 10}], "sprint": []}
	Juego.meta["nodos"] = {"ataque_dano": 1}
	Guardado.guardar_meta()
	Guardado.activar_ranura(2)
	if not "primer_jefe" in Guardado.historia["logros"] or not "laser" in Guardado.historia["armeria_vista"]:
		fallos.append("los logros o la Armería no llegan a la ranura 2")
	if int(Guardado.historia["contadores"].get("gato", 0)) != 3 or (Juego.meta["records_arcade"]["infinito"] as Array).size() != 1:
		fallos.append("los contadores o los récords del Arcade no llegan a la ranura 2")
	if not (Juego.meta["nodos"] as Dictionary).is_empty():
		fallos.append("el árbol de PARCHE (campaña) pasó a la ranura 2")
	Guardado.historia["logros"].append("sinergias_4")
	Guardado.historia["contadores"]["gato"] = 5
	Guardado.historia["records"]["mejor_tiempo"] = 950.0
	Guardado.historia["records"]["max_bajas"] = 55
	Guardado.guardar_meta()
	Guardado.activar_ranura(1)
	if not "sinergias_4" in Guardado.historia["logros"] or int(Guardado.historia["contadores"]["gato"]) != 5:
		fallos.append("lo ganado en la ranura 2 no vuelve a la 1")
	if float(Guardado.historia["records"]["mejor_tiempo"]) != 900.0 or int(Guardado.historia["records"]["max_bajas"]) != 55:
		fallos.append("de cada récord no queda el mejor (%s)" % str(Guardado.historia["records"]))
	# Borrar el progreso (Opciones) borra la campaña de la ranura activa; lo global se conserva.
	if Guardado.borrar_progreso() != OK:
		fallos.append("no se pudo borrar el progreso")
	if not (Juego.meta["nodos"] as Dictionary).is_empty() or not "primer_jefe" in Guardado.historia["logros"]:
		fallos.append("borrar el progreso no dejó la campaña limpia con los logros")
	if not FileAccess.file_exists(Guardado.ruta_ranura(1) + ".bak"):
		fallos.append("borrar el progreso no dejó copia .bak de la ranura")
	if not "laser" in Guardado.leer()["historia"]["armeria_vista"]:
		fallos.append("tras borrar, la Armería global no está en el disco")
	_fin(previo)
	return "; ".join(fallos)


func test_copiar_y_borrar_ranuras(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Juego.meta["datos"] = 33
	_guardar_partida_normal()
	var original: String = EscenarioGuardado.resumen(Guardado.datos_ranura(1))
	if Guardado.copiar_ranura(1, 3) != OK or EscenarioGuardado.resumen(Guardado.datos_ranura(3)) != original:
		fallos.append("la copia de la ranura 1 a la 3 no es idéntica")
	if Guardado.copiar_ranura(2, 4) == OK or Guardado.copiar_ranura(1, 1) == OK or Guardado.copiar_ranura(1, DatosRanuras.PRUEBA) == OK:
		fallos.append("se pudo copiar desde una ranura vacía, sobre sí misma o a la PRUEBA")
	# Copiar sobre una ocupada deja copia de la reemplazada.
	Guardado.activar_ranura(2)
	Juego.meta["datos"] = 5
	Guardado.guardar_meta()
	if Guardado.copiar_ranura(1, 2) != OK or not FileAccess.file_exists(Guardado.ruta_ranura(2) + ".bak"):
		fallos.append("copiar sobre una ranura ocupada no dejó su copia .bak")
	if int(Juego.meta["datos"]) != 33:
		fallos.append("copiar sobre la ranura activa no actualizó la memoria")
	if Guardado.borrar_ranura(2) != OK or not Guardado.datos_ranura(2).is_empty() or not bool(Guardado.resumen_ranura(2)["vacia"]):
		fallos.append("la ranura 2 no quedó vacía al borrarla")
	if int(Juego.meta["datos"]) != 0:
		fallos.append("borrar la ranura activa no limpió la memoria")
	if not FileAccess.file_exists(Guardado.ruta_ranura(2) + ".bak"):
		fallos.append("borrar no dejó copia .bak")
	if EscenarioGuardado.resumen(Guardado.datos_ranura(1)) != original:
		fallos.append("copiar o borrar otras ranuras cambió la ranura 1")
	_fin(previo)
	return "; ".join(fallos)


# --- Migración ---

## Escribe un guardado antiguo en LEGADO con la partida dada y, si se pide, su copia v2 con otra partida.
func _legado(partida_actual: Variant, partida_copia: Variant, partidas_copia: int = 0) -> void:
	var datos: Dictionary = Guardado.nuevo()
	datos["meta"]["datos"] = 20
	datos["historia"]["logros"] = ["primer_jefe", "sinergias_4"]
	datos["historia"]["armeria_vista"] = ["laser"]
	datos["historia"]["intro_vista"] = true
	if partida_copia != null:
		var copia: Dictionary = datos.duplicate(true)
		copia["meta"]["partidas"] = partidas_copia
		copia["partida"] = partida_copia
		Guardado.escribir(copia, LEGADO + ".base")
		var texto: String = FileAccess.get_file_as_string(LEGADO + ".base").replace("\"version\":3", "\"version\":2")
		var archivo: FileAccess = FileAccess.open(Guardado.ruta_respaldo(LEGADO, 2), FileAccess.WRITE)
		archivo.store_string(texto)
		archivo.close()
		DirAccess.remove_absolute(LEGADO + ".base")
	datos["partida"] = partida_actual
	Guardado.escribir(datos, LEGADO)


func _partida(clase: StringName, prueba: bool) -> Dictionary:
	var partida: Dictionary = Juego.datos_iniciales(clase, 99)
	partida["modo_prueba"] = prueba
	if not prueba:
		partida.merge({"zona": 2, "sala": 6, "nodo": 6, "nivel": 14}, true)
	return partida


func test_migracion_rescata_la_partida_normal_y_aparta_la_de_prueba(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	_legado(_partida(&"script_kiddie", true), _partida(&"rootkit", false))
	var antes: String = FileAccess.get_file_as_string(LEGADO)
	var copia_antes: String = FileAccess.get_file_as_string(Guardado.ruta_respaldo(LEGADO, 2))
	if Guardado.migrar_ranuras(LEGADO) != &"hecha":
		fallos.append("la migración no se hizo")
	if not bool(Guardado.migracion.get("prueba", false)) or not bool(Guardado.migracion.get("rescatada", false)):
		fallos.append("la migración no anota la prueba apartada y el rescate: %s" % str(Guardado.migracion))
	var ranura: Dictionary = Guardado.datos_ranura(1)
	if ranura.is_empty() or not ranura["partida"] is Dictionary:
		fallos.append("la ranura 1 no tiene partida tras migrar")
	elif String(ranura["partida"]["clase"]) != "rootkit" or int(ranura["partida"]["nivel"]) != 14 or ModoPrueba.marcada(ranura["partida"]):
		fallos.append("la ranura 1 no tiene la partida normal rescatada")
	if not ranura.is_empty() and (int(ranura["meta"]["datos"]) != 20 or not "primer_jefe" in ranura["historia"]["logros"]):
		fallos.append("la ranura 1 no tiene el progreso del guardado antiguo")
	var prueba: Variant = Guardado.partida_prueba()
	if not prueba is Dictionary or String(prueba["clase"]) != "script_kiddie" or not ModoPrueba.marcada(prueba):
		fallos.append("la partida de prueba no pasó a la ranura PRUEBA")
	if FileAccess.get_file_as_string(LEGADO) != antes or FileAccess.get_file_as_string(Guardado.ruta_respaldo(LEGADO, 2)) != copia_antes:
		fallos.append("la migración tocó el guardado antiguo o su copia")
	if not "sinergias_4" in Guardado._global["historia"].get("logros", []) or not FileAccess.file_exists(Guardado.ruta_global):
		fallos.append("lo global no se sembró con el guardado antiguo")
	# El juego arranca en la ranura 1 con la partida normal lista para Continuar.
	var leido: Dictionary = Guardado.leer()
	if Guardado.ranura_activa != 1 or not leido["partida"] is Dictionary or ModoPrueba.marcada(leido["partida"]):
		fallos.append("tras migrar, Continuar no lleva a la partida normal")
	if Guardado.migrar_ranuras(LEGADO) != &"ya":
		fallos.append("la migración se repite")
	_fin(previo)
	return "; ".join(fallos)


func test_migracion_sin_rescate_y_normal(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	# La copia es de antes de acabar otra partida (partidas distintas): su partida ya no estaba a medias; no se rescata.
	_legado(_partida(&"script_kiddie", true), _partida(&"rootkit", false), 3)
	if Guardado.migrar_ranuras(LEGADO) != &"hecha" or Guardado.datos_ranura(1).is_empty():
		fallos.append("no migró el guardado con partida de prueba")
	elif Guardado.datos_ranura(1)["partida"] != null or bool(Guardado.migracion.get("rescatada", true)):
		fallos.append("rescató una partida que ya se había acabado")
	if not Guardado.partida_prueba() is Dictionary:
		fallos.append("la partida de prueba no pasó a la ranura PRUEBA (sin rescate)")
	# Un guardado antiguo normal: su partida pasa tal cual a la ranura 1 y no hay ranura PRUEBA.
	_limpiar()
	Guardado.cargar_global()
	_legado(_partida(&"rompehielos", false), null)
	if Guardado.migrar_ranuras(LEGADO) != &"hecha":
		fallos.append("no migró el guardado normal")
	var ranura: Dictionary = Guardado.datos_ranura(1)
	if ranura.is_empty() or not ranura["partida"] is Dictionary or String(ranura["partida"]["clase"]) != "rompehielos":
		fallos.append("la partida normal no pasó a la ranura 1")
	if FileAccess.file_exists(Guardado.ruta_ranura(DatosRanuras.PRUEBA)) or bool(Guardado.migracion.get("prueba", true)):
		fallos.append("apareció una ranura PRUEBA sin partida de prueba")
	# Sin guardado antiguo no hay nada que migrar.
	_limpiar()
	Guardado.cargar_global()
	if Guardado.migrar_ranuras(LEGADO) != &"nada":
		fallos.append("migró sin guardado antiguo")
	_fin(previo)
	return "; ".join(fallos)


# --- Resumen e interfaz ---

func test_resumen_de_la_tarjeta(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	if not bool(DatosRanuras.resumen({})["vacia"]) or not bool(DatosRanuras.resumen(Guardado.nuevo())["vacia"]):
		fallos.append("una ranura sin archivo o recién creada no sale vacía")
	var datos: Dictionary = Guardado.nuevo()
	datos["partida"] = _partida(&"rootkit", false)
	datos["partida"]["tiempo"] = 600.0
	datos["historia"][DatosRanuras.CLAVE_TIEMPO] = 3000.0
	datos["historia"]["fragmentos"] = ["recuerdos_1", "recuerdos_2"]
	datos["meta"]["finales"] = ["a"]
	var resumen: Dictionary = DatosRanuras.resumen(datos)
	if bool(resumen["vacia"]) or not bool(resumen["en_curso"]) or String(resumen["clase"]) != "rootkit":
		fallos.append("resumen sin la partida en curso")
	if int(resumen["zona"]) != 2 or int(resumen["sala"]) != 6 or int(resumen["jefes_vencidos"]) != 1 or String(resumen["jefe"]) != "archivista":
		fallos.append("resumen con sector, jefes o jefe actual mal: %s" % str(resumen))
	var esperado: float = float(DatosZonas.PASOS.size() + 6) / float(DatosZonas.PASOS.size() * DatosZonas.ESCALA.size())
	if not is_equal_approx(float(resumen["intrusion"]), esperado) or not is_equal_approx(float(resumen["tiempo"]), 3600.0):
		fallos.append("intrusión o tiempo mal")
	if int(resumen["fragmentos"]) != 2 or resumen["finales"] != ["a"] or int(resumen["fragmentos_total"]) != DatosLore.todos().size():
		fallos.append("fragmentos o finales mal")
	# Acceso root: 0 sin nada, 100 con todo, y sube con cada parte.
	var meta: Dictionary = Guardado.nuevo()["meta"]
	var historia: Dictionary = Guardado.nuevo()["historia"]
	if DatosRanuras.acceso_root(meta, historia) != 0:
		fallos.append("acceso root sin progreso no es 0")
	meta["finales"] = ["a"]
	var con_final: int = DatosRanuras.acceso_root(meta, historia)
	meta["finales"] = DatosFinales.FINALES.duplicate()
	meta["nodos"] = DatosMeta.arbol_parcial(1.0)
	historia["fragmentos"] = DatosLore.todos()
	var todos: Array = []
	for clase: StringName in DatosPersonajes.DESBLOQUEO:
		todos.append(String(clase))
	historia["personajes"] = todos
	if con_final <= 0 or con_final >= 100 or DatosRanuras.acceso_root(meta, historia) != 100:
		fallos.append("acceso root no va de un final (%d) a 100 con todo (%d)" % [con_final, DatosRanuras.acceso_root(meta, historia)])
	if not is_equal_approx(DatosRanuras.PESO_FINALES + DatosRanuras.PESO_LORE + DatosRanuras.PESO_ARBOL + DatosRanuras.PESO_PERSONAJES, 1.0):
		fallos.append("los pesos del acceso root no suman 1")
	if DatosRanuras.reloj(3725.0) != "1 h 02 min" or DatosRanuras.reloj(65.0) != "1 min 05 s":
		fallos.append("reloj mal: %s / %s" % [DatosRanuras.reloj(3725.0), DatosRanuras.reloj(65.0)])
	return "; ".join(fallos)


## El tiempo de cada partida acabada se suma al de la campaña (las de prueba no).
func test_tiempo_jugado_se_acumula(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, Guardado.RUTA, false)
	flujo.empezar(&"rootkit", 503, false)
	Juego.partida["tiempo"] = 120.0
	flujo._finalizar(false)
	flujo.free()
	if float(Guardado.historia.get(DatosRanuras.CLAVE_TIEMPO, 0.0)) < 120.0:
		fallos.append("el tiempo de la partida no se sumó a la campaña")
	_fin(previo)
	return "; ".join(fallos)


func test_pantalla_de_ranuras_con_mando(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Guardado.historia["intro_vista"] = true
	_guardar_partida_normal()
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	arbol.root.add_child(main)
	await _esperar(arbol)
	# Menú: Jugar abre la selección de partida.
	var menu: PackedStringArray = _textos_botones(main)
	if menu.size() < 2 or menu[0] != main.tr("MENU_CONTINUAR") or menu[1] != main.tr("MENU_JUGAR"):
		fallos.append("el menú no empieza por Continuar y Jugar: %s" % ", ".join(menu))
	_accion(main, &"ui_down")
	await _esperar(arbol, 1)
	_accion(main, &"ui_accept")
	await _esperar(arbol)
	var tarjetas: Array[PanelRanuras.TarjetaRanura] = PanelRanuras.tarjetas(main)
	if tarjetas.size() != DatosRanuras.CAMPANA:
		fallos.append("la pantalla no tiene una tarjeta por ranura de campaña (%d)" % tarjetas.size())
		main.free()
		_fin(previo)
		return "; ".join(fallos)
	if (main._caja.get_child(0) as Label).text != main.tr("RANURAS_TITULO") or _foco(main) != tarjetas[0]:
		fallos.append("la pantalla no abre con el foco en la ranura en uso")
	# Textos de las tarjetas: traducidos y con los indicadores.
	var llena: Dictionary = tarjetas[0].renglones
	if String(llena["titulo"]) != main.tr("RANURA_N") % 1 or String(llena["etiqueta"]) != main.tr("RANURA_ACTIVA"):
		fallos.append("la tarjeta 1 no dice su número o que está en uso")
	if not String(llena["personaje"]).contains(main.tr("CLASE_ROOTKIT")) or not String(llena["ubicacion"]).contains(main.tr("ZONA_2")):
		fallos.append("la tarjeta 1 no dice personaje o sector: %s" % str(llena))
	if String(llena["root"]).is_empty() or (llena["datos"] as PackedStringArray).size() < 4 or not (llena["datos"] as PackedStringArray)[0].contains(main.tr("ARCHIVISTA")):
		fallos.append("la tarjeta 1 no tiene acceso root, jefe, tiempo, fragmentos y finales: %s" % str(llena))
	for tarjeta: PanelRanuras.TarjetaRanura in tarjetas:
		for clave: String in tarjeta.renglones:
			var textos: PackedStringArray = tarjeta.renglones[clave] if tarjeta.renglones[clave] is PackedStringArray else PackedStringArray([String(tarjeta.renglones[clave])])
			for texto: String in textos:
				if texto.begins_with("RANURA_") or texto.contains("%d") or texto.contains("%s"):
					fallos.append("texto sin traducir o sin formatear en una tarjeta: %s" % texto)
	if String(tarjetas[1].renglones["personaje"]) != main.tr("RANURA_VACIA"):
		fallos.append("la ranura 2 no sale vacía")
	# Navegación: derecha e izquierda entre tarjetas, abajo a Volver y arriba otra vez a las tarjetas.
	_accion(main, &"ui_right")
	await _esperar(arbol, 1)
	if _foco(main) != tarjetas[1]:
		fallos.append("ui_right no pasa a la ranura 2")
	_accion(main, &"ui_left")
	await _esperar(arbol, 1)
	if _foco(main) != tarjetas[0]:
		fallos.append("ui_left no vuelve a la ranura 1")
	_accion(main, &"ui_down")
	await _esperar(arbol, 1)
	if not _foco(main) is Button or (_foco(main) as Button).text != main.tr("VOLVER"):
		fallos.append("ui_down no baja a Volver")
	_accion(main, &"ui_up")
	await _esperar(arbol, 1)
	if not _foco(main) is PanelRanuras.TarjetaRanura:
		fallos.append("ui_up no vuelve a las tarjetas")
	# Aceptar en la ranura 1 (con «Jugar»): sus acciones.
	tarjetas[0].grab_focus()
	_accion(main, &"ui_accept")
	await _esperar(arbol)
	var acciones: PackedStringArray = _textos_botones(main)
	if acciones != PackedStringArray([main.tr("RANURA_CONTINUAR"), main.tr("RANURA_NUEVA"), main.tr("RANURA_COPIAR"), main.tr("RANURA_BORRAR"), main.tr("VOLVER")]):
		fallos.append("acciones de la ranura: %s" % ", ".join(acciones))
	if not _foco(main) is Button or (_foco(main) as Button).text != main.tr("RANURA_CONTINUAR"):
		fallos.append("las acciones no abren con el foco en Continuar")
	# Copiar a la ranura 3 con el mando: Copiar → (ranura 2, ranura 3) → aceptar.
	_accion(main, &"ui_down")
	_accion(main, &"ui_down")
	await _esperar(arbol, 1)
	_accion(main, &"ui_accept")
	await _esperar(arbol)
	_accion(main, &"ui_down")
	await _esperar(arbol, 1)
	if not _foco(main) is Button or (_foco(main) as Button).text != main.tr("RANURA_DESTINO_VACIA") % 3:
		fallos.append("en Copiar no se llega a la ranura 3 con ui_down")
	_accion(main, &"ui_accept")
	await _esperar(arbol)
	if Guardado.datos_ranura(3).is_empty() or not Guardado.datos_ranura(3)["partida"] is Dictionary:
		fallos.append("copiar con el mando no copió la ranura 1 a la 3")
	tarjetas = PanelRanuras.tarjetas(main)
	if tarjetas.size() != DatosRanuras.CAMPANA or _foco(main) != tarjetas[2]:
		fallos.append("tras copiar no vuelve a la pantalla con el foco en la ranura copiada")
	# Borrar la ranura 3: confirmación con el foco en Volver; Atrás no borra; «Sí, borrar» sí.
	_accion(main, &"ui_accept")
	await _esperar(arbol)
	_boton(main, main.tr("RANURA_BORRAR")).pressed.emit()
	await _esperar(arbol)
	if not _foco(main) is Button or (_foco(main) as Button).text != main.tr("VOLVER"):
		fallos.append("la confirmación de borrar no abre con el foco en Volver")
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	if Guardado.datos_ranura(3).is_empty() or _boton(main, main.tr("RANURA_BORRAR")) == null:
		fallos.append("Atrás en la confirmación borró o no volvió a las acciones")
	else:
		_boton(main, main.tr("RANURA_BORRAR")).pressed.emit()
		await _esperar(arbol)
		_accion(main, &"ui_down")
		await _esperar(arbol, 1)
		_accion(main, &"ui_accept")
		await _esperar(arbol)
		if not Guardado.datos_ranura(3).is_empty():
			fallos.append("«Sí, borrar» con el mando no borró la ranura 3")
	# Atrás desde la pantalla vuelve al menú.
	_accion(main, &"ui_cancel")
	await _esperar(arbol)
	if _boton(main, main.tr("MENU_JUGAR")) == null:
		fallos.append("Atrás no vuelve al menú")
	# «Continuar» lleva directo a la partida normal, sin otra pulsación.
	_boton(main, main.tr("MENU_CONTINUAR")).pressed.emit()
	await _esperar(arbol)
	if not is_instance_valid(main.flujo) or main.flujo.hub or main.flujo.prueba or String(Juego.partida.get("clase", "")) != "rootkit":
		fallos.append("Continuar no continúa la partida normal de la ranura 1")
	main.free()
	arbol.paused = false
	_fin(previo)
	return "; ".join(fallos)


## La ranura PRUEBA aparece solo si hay partida de prueba, va marcada y se continúa o se borra sin tocar la campaña.
func test_ranura_prueba_en_la_pantalla(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Guardado.historia["intro_vista"] = true
	_guardar_partida_normal()
	var normal: String = EscenarioGuardado.texto(Guardado.leer()["partida"])
	Guardado.guardar_partida(_partida(&"script_kiddie", true))
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	arbol.root.add_child(main)
	await _esperar(arbol)
	PanelRanuras.abrir(main)
	await _esperar(arbol)
	var tarjetas: Array[PanelRanuras.TarjetaRanura] = PanelRanuras.tarjetas(main)
	if tarjetas.size() != DatosRanuras.CAMPANA + 1 or String(tarjetas[-1].renglones["titulo"]) != main.tr("RANURA_PRUEBA"):
		fallos.append("no hay tarjeta PRUEBA con una partida de prueba guardada")
	else:
		if String(tarjetas[-1].renglones["etiqueta"]) != main.tr("RANURA_NO_CUENTA") or not String(tarjetas[-1].renglones["root"]).is_empty():
			fallos.append("la tarjeta PRUEBA no va marcada como que no cuenta")
		tarjetas[-1].grab_focus()
		_accion(main, &"ui_accept")
		await _esperar(arbol)
		var acciones: PackedStringArray = _textos_botones(main)
		if acciones != PackedStringArray([main.tr("RANURA_PRUEBA_CONTINUAR"), main.tr("RANURA_PRUEBA_BORRAR"), main.tr("VOLVER")]):
			fallos.append("acciones de la PRUEBA: %s" % ", ".join(acciones))
		_accion(main, &"ui_accept")
		await _esperar(arbol)
		if not is_instance_valid(main.flujo) or not main.flujo.prueba or not Juego.prueba or String(Juego.partida.get("clase", "")) != "script_kiddie":
			fallos.append("no se continuó la partida de prueba")
		main._menu()
		await _esperar(arbol)
		if Juego.prueba:
			fallos.append("al salir al menú la capa de prueba quedó abierta")
	if EscenarioGuardado.texto(Guardado.leer()["partida"]) != normal:
		fallos.append("continuar la partida de prueba cambió la partida de campaña")
	# Borrarla desde la pantalla: desaparece la tarjeta y la campaña sigue igual.
	PanelRanuras.hacer_borrado(main, DatosRanuras.PRUEBA)
	await _esperar(arbol)
	if PanelRanuras.tarjetas(main).size() != DatosRanuras.CAMPANA or Guardado.partida_prueba() != null:
		fallos.append("borrar la partida de prueba no quitó su tarjeta")
	if EscenarioGuardado.texto(Guardado.leer()["partida"]) != normal:
		fallos.append("borrar la partida de prueba cambió la campaña")
	main.free()
	arbol.paused = false
	_fin(previo)
	return "; ".join(fallos)


## V2.3 (punto 3): la intro sale al crear una ranura nueva y no al entrar en una que ya la vio.
func test_la_intro_sale_al_crear_una_ranura(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Guardado.historia["intro_vista"] = true
	Juego.meta["datos"] = 10
	Guardado.guardar_meta()
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	arbol.root.add_child(main)
	await _esperar(arbol)
	# Ranura 1 (ya vio la intro): directo al Sótano.
	PanelRanuras.entrar(main, 1)
	await _esperar(arbol)
	if is_instance_valid(main._cine) or not is_instance_valid(main.flujo) or not main.flujo.hub:
		fallos.append("entrar en una ranura que ya vio la intro no va directo al Sótano")
	main._menu()
	await _esperar(arbol)
	# Ranura 2 (nueva): primero la intro; al saltarla, el Sótano, y queda vista solo en esa ranura.
	PanelRanuras.abrir(main)
	await _esperar(arbol)
	PanelRanuras.elegir(main, 2)
	await _esperar(arbol)
	if not is_instance_valid(main._cine) or main._cine.pasos.size() != GuionesCine.intro().size():
		fallos.append("crear una ranura nueva no reproduce la intro")
	else:
		Input.action_press("interactuar")
		for _i: int in range(240):
			await arbol.process_frame
			if is_instance_valid(main.flujo) and main.flujo.hub:
				break
		Input.action_release("interactuar")
		if not is_instance_valid(main.flujo) or not main.flujo.hub:
			fallos.append("tras saltar la intro no se llega al Sótano de la ranura nueva")
	if Guardado.ranura_activa != 2 or not bool(Guardado.datos_ranura(2).get("historia", {}).get("intro_vista", false)):
		fallos.append("la intro no quedó vista en la ranura nueva")
	main.free()
	arbol.paused = false
	_fin(previo)
	return "; ".join(fallos)


# --- Revisión de otra familia (Gemini 4 Neon, 26 nov) ---

## Sin archivo global (borrado, ilegible o que no se pudo escribir) se rehace con las ranuras: entrar y guardar en una
## ranura nueva no deja los récords del Arcade ni los logros de las demás por debajo de un global vacío.
func test_global_perdido_se_rehace_y_los_records_del_arcade_se_mezclan(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Guardado.historia["logros"] = ["primer_jefe"]
	RecordsArcade.registrar(Juego.meta, DatosArcade.INFINITO, {"puntos": 500, "oleada": 12, "clase": "rootkit", "semilla": "1", "fecha": "2026-11-26"})
	Guardado.guardar_meta()
	DirAccess.remove_absolute(Guardado.ruta_global)
	Guardado.cargar_global()
	if not "primer_jefe" in Guardado._global["historia"].get("logros", []):
		fallos.append("el global no se rehízo con los logros de la ranura 1")
	Guardado.activar_ranura(2)
	if (RecordsArcade.tabla(Juego.meta, DatosArcade.INFINITO) as Array).size() != 1:
		fallos.append("la ranura 2 no ve el récord del Arcade de la cuenta")
	RecordsArcade.registrar(Juego.meta, DatosArcade.INFINITO, {"puntos": 900, "oleada": 20, "clase": "ping", "semilla": "2", "fecha": "2026-11-26"})
	Guardado.guardar_meta()
	Guardado.activar_ranura(1)
	var tabla: Array = RecordsArcade.tabla(Juego.meta, DatosArcade.INFINITO)
	if tabla.size() != 2 or int(tabla[0]["puntos"]) != 900 or int(tabla[1]["puntos"]) != 500:
		fallos.append("los récords del Arcade de las dos ranuras no quedaron mezclados y ordenados: %s" % str(tabla))
	if int(RecordsArcade.todos(Juego.meta).get(RecordsArcade.CLAVE_MEJOR_OLEADA, 0)) != 20:
		fallos.append("la mejor oleada no es la mayor de las dos ranuras")
	# Releer y volver a guardar no duplica filas (los números vuelven del JSON como float).
	Guardado.guardar_meta()
	Guardado.activar_ranura(2)
	Guardado.activar_ranura(1)
	if (RecordsArcade.tabla(Juego.meta, DatosArcade.INFINITO) as Array).size() != 2:
		fallos.append("guardar y releer duplicó filas de récords")
	# La tabla mezclada no pasa del máximo.
	var muchos: Dictionary = {"infinito": []}
	for indice: int in range(DatosArcade.RECORDS_MAX + 5):
		(muchos["infinito"] as Array).append({"puntos": 1000 - indice, "semilla": str(indice)})
	var destino: Dictionary = {"infinito": [{"puntos": 5000, "semilla": "x"}], "sprint_mejor_tiempo": 90.0}
	DatosRanuras.fusionar_arcade(destino, muchos)
	DatosRanuras.fusionar_arcade(destino, {"sprint_mejor_tiempo": 80.0, "infinito_mejor_oleada": 7})
	if (destino["infinito"] as Array).size() != DatosArcade.RECORDS_MAX or int(destino["infinito"][0]["puntos"]) != 5000:
		fallos.append("la tabla mezclada no se recorta al máximo con el mejor delante")
	if float(destino["sprint_mejor_tiempo"]) != 80.0 or int(destino["infinito_mejor_oleada"]) != 7:
		fallos.append("de las marcas sueltas no queda la mejor")
	_fin(previo)
	return "; ".join(fallos)


## Un guardado de ranura que falló en el disco y se reintenta lleva también lo global a su archivo.
func test_reintento_de_un_guardado_fallido_escribe_tambien_el_global(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var renombrar: Callable = Guardado.renombrar
	var pendientes: Dictionary = Guardado.pendientes.duplicate()
	Guardado.pendientes.clear()
	Guardado.historia["logros"] = ["primer_jefe"]
	Guardado.renombrar = func(_desde: String, _hasta: String) -> Error: return ERR_FILE_CANT_WRITE
	if Guardado.guardar_meta() == OK or not Guardado.pendientes.has(Guardado.ruta_ranura(1)):
		fallos.append("el fallo de disco simulado no dejó el guardado pendiente")
	if FileAccess.file_exists(Guardado.ruta_global):
		fallos.append("se escribió el global aunque la ranura falló")
	Guardado.renombrar = renombrar
	if Guardado.reintentar_pendientes() != 0 or Guardado.datos_ranura(1).is_empty():
		fallos.append("el reintento no escribió la ranura")
	Guardado.cargar_global()
	if not FileAccess.file_exists(Guardado.ruta_global) or not "primer_jefe" in Guardado._global["historia"].get("logros", []):
		fallos.append("el reintento no llevó el logro al archivo global")
	Guardado.pendientes = pendientes
	_fin(previo)
	return "; ".join(fallos)


## Borrar el progreso limpia la historia y la meta en los mismos diccionarios (el hub y la partida los tienen por referencia).
func test_borrar_progreso_conserva_las_referencias(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var historia: Dictionary = Guardado.historia
	var meta: Dictionary = Juego.meta
	Juego.meta["datos"] = 90
	Guardado.guardar_meta()
	var fallo: String = ""
	if Guardado.borrar_progreso() != OK or not is_same(historia, Guardado.historia) or not is_same(meta, Juego.meta) or int(meta["datos"]) != 0:
		fallo = "borrar el progreso cambió los diccionarios compartidos o no los limpió"
	_fin(previo)
	return fallo


## La tarjeta PRUEBA no enseña finales ni tiempo de ninguna campaña; el jefe «vencido» solo sale con su sala despejada;
## y la partida de prueba del Arcade vuelve con su marcador en enteros.
func test_tarjeta_prueba_jefe_y_arcade_de_prueba(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Juego.meta["finales"] = ["a"]
	Guardado.historia[DatosRanuras.CLAVE_TIEMPO] = 5000.0
	Guardado.historia["intro_vista"] = true
	var de_prueba: Dictionary = _partida(&"script_kiddie", true)
	de_prueba["tiempo"] = 46.0
	Guardado.guardar_partida(de_prueba)
	var resumen: Dictionary = Guardado.resumen_ranura(DatosRanuras.PRUEBA)
	if not (resumen["finales"] as Array).is_empty() or not is_equal_approx(float(resumen["tiempo"]), 46.0) or bool(resumen["activa"]):
		fallos.append("la tarjeta PRUEBA lleva finales o tiempo de la campaña: %s" % str(resumen))
	# Sala del jefe del sector 2 sin despejar: «Jefe: La Archivista»; despejada: «Vencido: La Archivista».
	var nodo: Node = Node.new()
	arbol.root.add_child(nodo)
	for despejada: bool in [false, true]:
		var datos: Dictionary = Guardado.nuevo()
		datos["partida"] = _partida(&"rootkit", false)
		datos["partida"].merge({"sala": DatosZonas.PASOS.size() - 1, "despejada": despejada}, true)
		var uno: Dictionary = DatosRanuras.resumen(datos)
		uno["ranura"] = 1
		uno["activa"] = true
		var tarjeta: PanelRanuras.TarjetaRanura = PanelRanuras.TarjetaRanura.new()
		tarjeta.preparar(nodo, uno)
		var linea: String = (tarjeta.renglones["datos"] as PackedStringArray)[0]
		var esperada: String = nodo.tr("RANURA_JEFE_VENCIDO" if despejada else "RANURA_JEFE") % nodo.tr("ARCHIVISTA")
		if linea != esperada:
			fallos.append("jefe de la tarjeta (despejada=%s): «%s» en vez de «%s»" % [despejada, linea, esperada])
		tarjeta.free()
	nodo.free()
	# Arcade de prueba: al leerlo, su marcador vuelve en enteros.
	var arcade: Dictionary = _partida(&"script_kiddie", true)
	arcade["modo"] = String(DatosArcade.INFINITO)
	arcade["arcade"] = {"modo": String(DatosArcade.INFINITO), "oleada": 7, "puntos": 1200}
	Guardado.guardar_partida(arcade, Guardado.RUTA, "partida_arcade")
	var leida: Variant = Guardado.partida_prueba(Guardado.RUTA, "partida_arcade")
	if not leida is Dictionary or not leida["arcade"]["oleada"] is int or int(leida["arcade"]["oleada"]) != 7:
		fallos.append("el marcador del Arcade de prueba no vuelve en enteros")
	if Guardado.leer()["partida_arcade"] != null:
		fallos.append("el Arcade de prueba se escribió en la ranura de campaña")
	_fin(previo)
	return "; ".join(fallos)


## Un guardado antiguo de una versión futura no se migra ni se toca, y la migración se puede repetir cuando falla.
func test_migracion_de_un_guardado_futuro_no_toca_nada(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var futuro: Dictionary = Guardado.nuevo()
	futuro["version"] = Guardado.VERSION + 1
	var archivo: FileAccess = FileAccess.open(LEGADO, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(futuro))
	archivo.close()
	var antes: String = FileAccess.get_file_as_string(LEGADO)
	if Guardado.migrar_ranuras(LEGADO) != &"ilegible":
		fallos.append("migró un guardado de una versión futura")
	if FileAccess.file_exists(Guardado.ruta_ranura(1)) or FileAccess.file_exists(Guardado.ruta_global) or FileAccess.get_file_as_string(LEGADO) != antes:
		fallos.append("la migración fallida dejó archivos o tocó el guardado antiguo")
	if not Guardado.migracion.is_empty():
		fallos.append("la migración fallida se anotó como hecha")
	# Solo queda un `.tmp` roto del guardado antiguo: no se crea una ranura vacía.
	_limpiar()
	Guardado.cargar_global()
	var roto: FileAccess = FileAccess.open(LEGADO + ".tmp", FileAccess.WRITE)
	roto.store_string("{esto no es json")
	roto.close()
	if Guardado.migrar_ranuras(LEGADO) != &"ilegible" or FileAccess.file_exists(Guardado.ruta_ranura(1)):
		fallos.append("un .tmp roto del guardado antiguo creó una ranura vacía")
	_fin(previo)
	return "; ".join(fallos)
