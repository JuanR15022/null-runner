extends RefCounted

## V2-pulido: la HUD (insignias de habilidad, dash y objeto; ayuda de teclas) y los carteles del tutorial de la primera
## sala se rehacen al alternar teclado ↔ Xbox ↔ PlayStation solo con la señal Eventos.dispositivo_cambiado (sin llamar
## a la HUD a mano), y vuelven a lo de antes al volver al teclado.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const ACCIONES: Array[StringName] = [&"habilidad", &"dash", &"usar_objeto"]


func _foto(hud: Hud, flujo: Partida) -> Dictionary:
	var foto: Dictionary = {}
	for accion: StringName in ACCIONES:
		var tecla: TextureRect = hud._teclas_accion.get(accion)
		foto[accion] = tecla.texture if tecla != null else null
	var ayuda: Array[Texture2D] = []
	for hijo: Node in hud._fila_controles.get_children():
		if hijo is TextureRect and not hijo.is_queued_for_deletion():
			ayuda.append((hijo as TextureRect).texture)
	foto["ayuda"] = ayuda
	var textos: PackedStringArray = []
	for nodo: Node in flujo.get_tree().get_nodes_in_group(Partida.GRUPO_TUTORIAL):
		textos.append((nodo as Label).text)
	foto["tutorial"] = textos
	return foto


func test_hud_cambia_con_el_dispositivo(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = (Guardado.nuevo()["meta"] as Dictionary).duplicate(true)
	var iconos_previos: String = String(Ajustes.valores.get("iconos_mando", "auto"))
	Ajustes.valores["iconos_mando"] = "auto"
	var previo: Array = [ControlHumano.mando_activo, ControlHumano.dispositivo_mando, ControlHumano.tipo_mando]
	ControlHumano.fijar_dispositivo(false, 0, DatosControles.TIPO_TECLADO)
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 31, false)
	for _vez: int in range(3):
		await arbol.process_frame
	var hud: Hud = main._hud
	var fallos: PackedStringArray = []
	var fotos: Dictionary = {}
	for tipo: StringName in [DatosControles.TIPO_TECLADO, DatosControles.TIPO_XBOX, DatosControles.TIPO_PLAYSTATION]:
		ControlHumano.fijar_dispositivo(tipo != DatosControles.TIPO_TECLADO, 0, tipo)
		await arbol.process_frame
		fotos[tipo] = _foto(hud, main.flujo)
	ControlHumano.fijar_dispositivo(false, 0, DatosControles.TIPO_TECLADO)
	await arbol.process_frame
	var vuelta: Dictionary = _foto(hud, main.flujo)
	var teclado: Dictionary = fotos[DatosControles.TIPO_TECLADO]
	var xbox: Dictionary = fotos[DatosControles.TIPO_XBOX]
	var ps: Dictionary = fotos[DatosControles.TIPO_PLAYSTATION]
	for accion: StringName in ACCIONES:
		if teclado[accion] == null or xbox[accion] == null or ps[accion] == null:
			fallos.append("%s sin insignia en algún dispositivo" % accion)
		elif teclado[accion] == xbox[accion] or xbox[accion] == ps[accion] or teclado[accion] == ps[accion]:
			fallos.append("la insignia de %s no cambia con el dispositivo" % accion)
		if vuelta[accion] != teclado[accion]:
			fallos.append("la insignia de %s no vuelve al teclado" % accion)
	if (teclado["ayuda"] as Array).is_empty():
		fallos.append("sin ayuda de teclas en la primera sala")
	elif teclado["ayuda"] == xbox["ayuda"] or xbox["ayuda"] == ps["ayuda"]:
		fallos.append("la ayuda de teclas no cambia con el dispositivo")
	if (teclado["tutorial"] as PackedStringArray).is_empty():
		fallos.append("sin carteles del tutorial en la primera sala")
	elif teclado["tutorial"] == xbox["tutorial"] or xbox["tutorial"] == ps["tutorial"]:
		fallos.append("los carteles del tutorial no cambian con el dispositivo: %s / %s / %s" % [teclado["tutorial"], xbox["tutorial"], ps["tutorial"]])
	elif vuelta["tutorial"] != teclado["tutorial"]:
		fallos.append("los carteles del tutorial no vuelven al teclado")
	main.free()
	arbol.paused = false
	ControlHumano.fijar_dispositivo(bool(previo[0]), int(previo[1]), StringName(previo[2]))
	Ajustes.valores["iconos_mando"] = iconos_previos
	Juego.meta = meta_previa
	return "; ".join(fallos)
