extends RefCounted

const RUTA: String = "user://prueba_dialogos.json"


func test_progresion_por_visita_y_persistencia(_arbol: SceneTree) -> String:
	for npc: StringName in DatosDialogos.HUB:
		var historia: Dictionary = {}
		var partes: Array = DatosDialogos.HUB[npc]
		for visita: int in range(partes.size() + 2):
			var esperada: String = partes[mini(visita, partes.size() - 1)]
			if DatosDialogos.visitar_hub(npc, historia) != esperada:
				return "%s: la visita %d no muestra %s" % [npc, visita + 1, esperada]
	var original: Dictionary = Guardado.historia.duplicate(true)
	var meta: Dictionary = Juego.meta.duplicate(true)
	Guardado.historia["dialogos_vistos"] = {}
	DatosDialogos.visitar_hub(&"eco", Guardado.historia)
	DatosDialogos.visitar_hub(&"eco", Guardado.historia)
	DatosDialogos.visitar_hub(&"luci", Guardado.historia)
	var escrito: Error = Guardado.guardar_meta(RUTA)
	var leida: Dictionary = Guardado.leer(RUTA)["historia"]
	Guardado.historia.clear()
	Guardado.historia.merge(original)
	Juego.meta = meta
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	if escrito != OK:
		return "No se pudo guardar la historia"
	var correcto: bool = DatosDialogos.parte_hub(&"eco", leida) == "ECO_3" and DatosDialogos.parte_hub(&"luci", leida) == "LUCI_2"
	correcto = correcto and DatosDialogos.parte_hub(&"parche", leida) == "PARCHE_1"
	return "" if correcto else "Las visitas no se conservan al leer el guardado"


func test_claves_en_textos_es_y_en(_arbol: SceneTree) -> String:
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var textos: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3:
			textos[fila[0]] = fila
	var claves: Array[String] = DatosDialogos.claves()
	claves.append_array(GuionesCine.claves())
	claves.append_array(["HUB_HABLAR", "HUB_SOBRECARGA", "MENU_INTRO", "SALA_DESPEJADA", "NIVEL_SUBIDO", "MUERTE_SUB",
		"SOBRECARGA_DESBLOQUEADA", "FINAL_A_TITULO", "FINAL_B_TITULO", "HUB_CLASE", "VOLVER", "VOLVER_MENU"])
	var faltan: Array[String] = []
	for clave: String in claves:
		if not textos.has(clave) or textos[clave][1].strip_edges().is_empty() or textos[clave][2].strip_edges().is_empty():
			faltan.append(clave)
	if claves.size() < 100:
		return "Se recorrieron pocas claves: %d" % claves.size()
	return "" if faltan.is_empty() else "Faltan textos en es/en: %s" % str(faltan)


func test_caja_escribe_avanza_y_elige(arbol: SceneTree) -> String:
	var caja: Dialogo = Dialogo.new()
	arbol.root.add_child(caja)
	var elegidas: Array[StringName] = []
	caja.terminado.connect(func(opcion: StringName) -> void: elegidas.append(opcion))
	var pasos: Array[Dictionary] = [{"quien": &"eco", "texto": "ECO_1"}, {"quien": &"null", "texto": "DEC2_A_1"}]
	pasos.append_array(DatosDialogos.pasos_decision(&"trono", 0).slice(1))
	caja.mostrar(pasos)
	var correcto: bool = not caja.completo() and caja.linea_actual() == caja.tr("ECO_1")
	await arbol.process_frame
	await arbol.process_frame
	correcto = correcto and not caja.completo()
	caja.avanzar()
	correcto = correcto and caja.completo()
	caja.avanzar()
	correcto = correcto and caja.linea_actual() == caja.tr("DEC2_A_1")
	caja.saltar()
	var opciones: Array[Dictionary] = caja.opciones_visibles()
	correcto = correcto and opciones.size() == 2 and opciones[0].has("bloqueo") and not opciones[1].has("bloqueo")
	correcto = correcto and not caja.elegir(&"abrir") and caja.abierto()
	correcto = correcto and caja.elegir(&"tomar") and not caja.abierto() and elegidas == [&"tomar"]
	caja.free()
	return "" if correcto else "La caja no escribe, avanza, salta o respeta la opción tachada"


func test_texto_letra_a_letra_termina_solo_en_modo_auto(arbol: SceneTree) -> String:
	var caja: Dialogo = Dialogo.new()
	caja.auto = 0.2
	arbol.root.add_child(caja)
	var fin: Array[bool] = [false]
	caja.terminado.connect(func(_opcion: StringName) -> void: fin[0] = true)
	var pasos: Array[Dictionary] = [{"quien": &"luci", "texto": "LUCI_5"}]
	caja.mostrar(pasos)
	for i: int in range(600):
		await arbol.process_frame
		if fin[0]:
			break
	caja.free()
	return "" if fin[0] else "La línea automática no terminó"


## Revisión 3C (punto 2): el ataque no avanza una línea recién aparecida; E sí. Saltar no cuenta el ataque.
func test_ataque_no_salta_lineas_recien_aparecidas(arbol: SceneTree) -> String:
	var caja: Dialogo = Dialogo.new()
	caja.instantaneo = true
	arbol.root.add_child(caja)
	var pasos: Array[Dictionary] = [{"quien": &"eco", "texto": "ECO_1"}, {"quien": &"eco", "texto": "ECO_2"}]
	caja.mostrar(pasos)
	var ataque: InputEventAction = InputEventAction.new()
	ataque.action = &"atacar"
	ataque.pressed = true
	caja._input(ataque)
	var correcto: bool = caja.linea_actual() == caja.tr("ECO_1")
	caja._tiempo_linea = DatosDialogos.IGNORAR_ATAQUE + 0.01
	caja._input(ataque)
	correcto = correcto and caja.linea_actual() == caja.tr("ECO_2")
	var interactuar: InputEventAction = InputEventAction.new()
	interactuar.action = &"interactuar"
	interactuar.pressed = true
	caja._input(interactuar)
	correcto = correcto and not caja.abierto()
	caja.free()
	correcto = correcto and not FileAccess.get_file_as_string("res://src/ui/dialogo.gd").contains("is_action_pressed(\"atacar\")\n")
	return "" if correcto else "El ataque solo avanza tras 0,3 s; E avanza siempre"


## Revisión 3C (punto 8): el aviso de saltar nombra la tecla o el botón del dispositivo en uso.
func test_aviso_saltar_segun_dispositivo(arbol: SceneTree) -> String:
	var cine: Cinematica = Cinematica.new()
	arbol.root.add_child(cine)
	var tecla: InputEventKey = InputEventKey.new()
	tecla.pressed = true
	cine._input(tecla)
	var con_teclado: String = cine._aviso.text
	var correcto: bool = con_teclado != "" and con_teclado == cine.texto_saltar()
	var boton: InputEventJoypadButton = InputEventJoypadButton.new()
	boton.pressed = true
	cine._input(boton)
	correcto = correcto and cine._aviso.text != "" and cine._aviso.text != con_teclado and cine._aviso.text == cine.texto_saltar()
	cine._input(tecla)
	cine.free()
	return "" if correcto else "El aviso de saltar debe cambiar con el dispositivo"
