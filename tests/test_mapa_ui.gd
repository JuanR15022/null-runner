extends RefCounted

## V2.2: mapa del sector y minimapa (VistaMapa, MinimapaSala, PanelPausa.mapa_sector y el minimapa de la HUD): forma
## propia por tipo de nodo, navegación con cruceta y stick izquierdo siguiendo los caminos, posición actual, secretos
## descubiertos (y no los demás), niebla, leyenda, que cabe a 1280x720 y 1280x800, tamaños y modos del minimapa y el
## Arcade Infinito sin mapa.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _flujo(arbol: SceneTree, semilla: int = 77) -> Partida:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	flujo.empezar(&"rootkit", semilla, false)
	return flujo


func _vista(arbol: SceneTree, flujo: Partida) -> VistaMapa:
	var vista: VistaMapa = VistaMapa.crear(flujo, true)
	arbol.root.add_child(vista)
	vista.size = DatosMapa.VISTA_TAMANO
	vista.grab_focus()
	return vista


func _boton(indice: JoyButton) -> InputEventJoypadButton:
	var evento: InputEventJoypadButton = InputEventJoypadButton.new()
	evento.button_index = indice
	evento.pressed = true
	return evento


func _eje(valor: float) -> InputEventJoypadMotion:
	var evento: InputEventJoypadMotion = InputEventJoypadMotion.new()
	evento.axis = JOY_AXIS_LEFT_X
	evento.axis_value = valor
	return evento


func test_cada_tipo_tiene_forma_propia(_arbol: SceneTree) -> String:
	var tipos: Array[StringName] = DatosMapa.TIPOS.duplicate()
	tipos.append(&"desconocido")
	var vistas: Dictionary = {}
	for tipo: StringName in tipos:
		if not DatosMapa.FORMAS.has(tipo):
			return "El tipo %s no tiene forma" % tipo
		var forma: StringName = DatosMapa.FORMAS[tipo]
		if vistas.has(forma):
			return "%s y %s comparten la forma %s" % [tipo, vistas[forma], forma]
		vistas[forma] = tipo
		var puntos: PackedVector2Array = VistaMapa.puntos_forma(forma, Vector2.ZERO, 10.0)
		if puntos.size() < 3:
			return "La forma %s no tiene contorno" % forma
		if not (tipo in DatosMapa.LEYENDA_TIPOS):
			return "El tipo %s no sale en la leyenda" % tipo
	# Las formas son distintas de verdad (no solo de nombre): contornos diferentes.
	var huellas: Dictionary = {}
	for forma: StringName in vistas:
		var huella: String = var_to_str(VistaMapa.puntos_forma(forma, Vector2.ZERO, 10.0))
		if huellas.has(huella):
			return "Las formas %s y %s dibujan lo mismo" % [forma, huellas[huella]]
		huellas[huella] = forma
	return ""


func test_navegacion_con_cruceta_y_stick_sigue_los_caminos(arbol: SceneTree) -> String:
	var previo: Array = [ControlHumano.mando_activo, ControlHumano.dispositivo_mando, ControlHumano.tipo_mando]
	var flujo: Partida = _flujo(arbol)
	var vista: VistaMapa = _vista(arbol, flujo)
	await _esperar(arbol)
	var mapa: Dictionary = vista.mapa
	var fallos: PackedStringArray = []
	if vista.foco != vista.actual or not vista.has_focus():
		fallos.append("el foco no empieza en la posición actual")
	# Cruceta: a la derecha va a una salida; a la izquierda vuelve por un camino.
	var antes: int = vista.foco
	vista._gui_input(_boton(JOY_BUTTON_DPAD_RIGHT))
	if not vista.foco in mapa["nodos"][antes]["salidas"]:
		fallos.append("cruceta derecha no siguió una salida (%d -> %d)" % [antes, vista.foco])
	var medio: int = vista.foco
	vista._gui_input(_boton(JOY_BUTTON_DPAD_LEFT))
	if not vista.foco in MapaSector.entradas(mapa, medio):
		fallos.append("cruceta izquierda no volvió por un camino")
	# Recorrido largo al azar: el foco siempre es un nodo y cada paso horizontal sigue un camino.
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = 5
	var botones: Array[JoyButton] = [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]
	var llego_jefe: bool = false
	for _paso: int in range(80):
		var desde: int = vista.foco
		var boton: JoyButton = botones[azar.randi_range(0, 3) if azar.randf() < 0.6 else 0]
		vista._gui_input(_boton(boton))
		if not mapa["nodos"].has(vista.foco):
			fallos.append("el foco se perdió")
			break
		if vista.foco != desde and boton in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT]:
			var conectado: bool = vista.foco in mapa["nodos"][desde]["salidas"] or desde in mapa["nodos"][vista.foco]["salidas"]
			if not conectado:
				fallos.append("paso %d -> %d sin camino" % [desde, vista.foco])
				break
		llego_jefe = llego_jefe or vista.foco == int(mapa["jefe"])
	if not llego_jefe:
		fallos.append("navegando a la derecha nunca se llegó al jefe")
	# Stick izquierdo: inclinar mueve una vez, mantener repite tras la espera; soltar para.
	vista.foco = vista.actual
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_XBOX)
	Input.parse_input_event(_eje(1.0))
	await _esperar(arbol, 2)
	var tras_stick: int = vista.foco
	if not tras_stick in mapa["nodos"][vista.actual]["salidas"]:
		fallos.append("el stick izquierdo no movió el foco por una salida (%d)" % tras_stick)
	await _esperar(arbol, 2)
	if vista.foco != tras_stick:
		fallos.append("el stick repitió sin esperar")
	vista._repetir_navegacion(DatosMapa.NAV_RETARDO + 0.01)
	if vista.foco == tras_stick or not vista.foco in mapa["nodos"][tras_stick]["salidas"]:
		fallos.append("mantener el stick no repitió por un camino")
	Input.parse_input_event(_eje(0.0))
	await _esperar(arbol, 2)
	var quieto: int = vista.foco
	vista._repetir_navegacion(1.0)
	if vista.foco != quieto:
		fallos.append("el foco siguió moviéndose con el stick suelto")
	# Ratón: pasar por encima enfoca.
	var raton: InputEventMouseMotion = InputEventMouseMotion.new()
	raton.position = vista.posicion(mapa["nodos"][int(mapa["jefe"])])
	vista._gui_input(raton)
	if vista.foco != int(mapa["jefe"]):
		fallos.append("pasar el ratón por encima no enfoca")
	vista.free()
	flujo.free()
	ControlHumano.fijar_dispositivo(bool(previo[0]), int(previo[1]), StringName(previo[2]))
	return "; ".join(fallos)


func test_posicion_actual_visitados_y_detalle(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var vista: VistaMapa = _vista(arbol, flujo)
	var fallos: PackedStringArray = []
	if vista.estado_de(vista.actual) != &"actual" or vista.progreso() != Vector2i(1, DatosMapa.CAMINO_MINIMO):
		fallos.append("posición actual o progreso al empezar")
	var salida: int = int(vista.mapa["nodos"][0]["salidas"][0])
	if vista.estado_de(salida) != &"disponible":
		fallos.append("la salida del nodo actual no está disponible")
	Juego.partida["visitados"] = [0]
	Juego.partida["nodo"] = salida
	vista.refrescar(flujo)
	if vista.estado_de(0) != &"visitado" or vista.estado_de(salida) != &"actual" or vista.progreso().x != 2:
		fallos.append("tras avanzar: visitado, actual o progreso")
	if not Vector2i(0, salida) in vista._camino:
		fallos.append("el camino recorrido no se marca")
	var datos: Dictionary = vista.detalle(salida)
	if String(datos["estado"]) != TranslationServer.translate("MAPA_ESTADO_ACTUAL") or (datos["lineas"] as PackedStringArray).is_empty():
		fallos.append("detalle del nodo actual: %s" % str(datos))
	var jefe: Dictionary = vista.detalle(int(vista.mapa["jefe"]))
	if jefe["tipo"] != &"jefe":
		fallos.append("el jefe no se señala")
	vista.free()
	flujo.free()
	return "; ".join(fallos)


func _sala_con_grieta(arbol: SceneTree) -> Partida:
	for semilla: int in range(1, 300):
		Juego.iniciar_partida(&"rootkit", semilla)
		var datos: DatosSala = GeneradorSala.generar(&"combate", 1, 1, Juego.rng_mundo(1, 1))
		if datos.tiene_oculta():
			var otro: Partida = Partida.new()
			otro.persistir = false
			otro.historia = {"fragmentos": [], "series": [], "escondidos": {}, "escondidos_hub": []}
			arbol.root.add_child(otro)
			var inicio: Dictionary = Juego.datos_iniciales(&"rompehielos", semilla)
			inicio.merge({"sala": 1, "nodo": 1}, true)
			otro.continuar(inicio)
			if otro.sala.datos.tiene_oculta():
				return otro
			otro.free()
	return null


func test_secretos_descubiertos_si_y_los_demas_no(arbol: SceneTree) -> String:
	var flujo: Partida = _sala_con_grieta(arbol)
	if flujo == null:
		return "No se encontró una sala con grieta"
	var fallos: PackedStringArray = []
	var vista: VistaMapa = _vista(arbol, flujo)
	var secreto: String = TranslationServer.translate("MAPA_DET_SECRETO")
	var nodo: int = int(Juego.partida["nodo"])
	var datos: DatosSala = flujo.sala.datos
	if secreto in (vista.detalle(nodo)["lineas"] as PackedStringArray) or bool(vista.marcas.get(nodo, {}).get("secreto", false)):
		fallos.append("la sala secreta sale antes de descubrirla")
	if MinimapaSala.casilla_visible(datos, datos.secreto(), MinimapaSala.oculta_descubierta(flujo.sala)):
		fallos.append("el minimapa de la sala enseña la sala oculta sin descubrir")
	var grieta: Interactuable = null
	for objeto: Interactuable in flujo.sala.interactuables:
		if objeto.tipo == &"grieta":
			grieta = objeto
	grieta.romper_sin_aviso()
	vista.refrescar(flujo)
	if not secreto in (vista.detalle(nodo)["lineas"] as PackedStringArray) or not bool(vista.marcas.get(nodo, {}).get("secreto", false)):
		fallos.append("la sala secreta descubierta no se marca en su nodo")
	for otro: int in vista.mapa["nodos"]:
		if otro != nodo and bool(vista.marcas.get(otro, {}).get("secreto", false)):
			fallos.append("otro nodo (%d) sale con secreto" % otro)
	if not MinimapaSala.casilla_visible(datos, datos.secreto(), MinimapaSala.oculta_descubierta(flujo.sala)):
		fallos.append("el minimapa de la sala no enseña la sala oculta descubierta")
	# Las marcas viven en la partida (aditivo) y sobreviven a un guardado en JSON; de otro sector no se usan.
	var copia: Variant = JSON.parse_string(JSON.stringify(Juego.partida["mapa_marcas"]))
	Juego.partida["mapa_marcas"] = copia
	if not bool(VistaMapa.marcas_sector().get(nodo, {}).get("secreto", false)):
		fallos.append("las marcas no sobreviven al JSON")
	Juego.partida["mapa_marcas"]["zona"] = 99
	if not VistaMapa.marcas_sector().is_empty():
		fallos.append("marcas de otro sector en este")
	# Un minimapa de sala se dibuja sin errores con la sala descubierta.
	var mini: MinimapaSala = MinimapaSala.new()
	mini.sala = flujo.sala
	mini.size = Vector2(200, 124)
	arbol.root.add_child(mini)
	await _esperar(arbol)
	if mini._textura == null:
		fallos.append("el minimapa de la sala no preparó su dibujo")
	mini.free()
	vista.free()
	flujo.free()
	return "; ".join(fallos)


func test_niebla(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var vista: VistaMapa = _vista(arbol, flujo)
	var fallos: PackedStringArray = []
	var elite: int = DatosMapa.COLUMNA_ELITE
	if vista.tipo_visible(elite) or vista.tipo_mostrado(elite) != &"desconocido" or vista.detalle(elite)["tipo"] != &"desconocido":
		fallos.append("la élite se ve a través de la niebla")
	if not vista.tipo_visible(1) or vista.tipo_mostrado(1) == &"desconocido":
		fallos.append("la columna siguiente queda bajo la niebla")
	if vista.tipo_mostrado(int(vista.mapa["jefe"])) != &"jefe":
		fallos.append("el jefe no se señala bajo la niebla")
	Juego.partida["artefactos"].append(&"antena")
	vista.refrescar(flujo)
	for id: int in vista.mapa["nodos"]:
		if not vista.tipo_visible(id):
			fallos.append("con la antena el nodo %d sigue oculto" % id)
			break
	await _esperar(arbol)
	vista.free()
	flujo.free()
	return "; ".join(fallos)


func _vistas(raiz: Node) -> Array[VistaMapa]:
	var lista: Array[VistaMapa] = []
	for nodo: Node in raiz.find_children("*", "Control", true, false):
		if nodo is VistaMapa:
			lista.append(nodo as VistaMapa)
	return lista


## Textos de menos de 12 px reales o paneles fuera de la pantalla.
func _revisar(main: PantallaPrincipal, vista_rect: Rect2, nombre: String) -> PackedStringArray:
	var fallos: PackedStringArray = []
	var fondo: Control = main._caja.get_parent().get_parent() as Control
	if not vista_rect.grow(1.0).encloses(Tema.rect_real(fondo)):
		fallos.append("%s: el panel se sale %s" % [nombre, str(Tema.rect_real(fondo))])
	for nodo: Node in main._panel.find_children("*", "Control", true, false):
		var control: Control = nodo as Control
		if not control.is_visible_in_tree() or not control is Label or (control as Label).text.strip_edges().is_empty():
			continue
		var real: float = control.get_theme_font_size(&"font_size") * control.get_global_transform().get_scale().y
		if real < DatosAccesibilidad.FUENTE_MINIMA - 0.01:
			fallos.append("%s: «%s» a %.1f px" % [nombre, (control as Label).text, real])
	return fallos


func test_pantalla_leyenda_foco_y_cabe(arbol: SceneTree) -> String:
	var tamano: Vector2i = arbol.root.size
	var fallos: PackedStringArray = []
	for resolucion: Vector2i in [Vector2i(1280, 720), Vector2i(1280, 800)]:
		arbol.root.size = resolucion
		await _esperar(arbol, 1)
		var main: PantallaPrincipal = PRINCIPAL.instantiate()
		main.persistir = false
		arbol.root.add_child(main)
		await _esperar(arbol)
		main._nuevo_flujo()
		main.flujo.empezar(&"rompehielos", 21, false)
		await _esperar(arbol, 3)
		arbol.paused = true
		main._mapa_abierto = true
		PanelPausa.mapa_sector(main, false)
		await _esperar(arbol, 4)
		var vista_rect: Rect2 = Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size)
		var vistas: Array[VistaMapa] = _vistas(main._panel)
		if vistas.size() != 1:
			fallos.append("sin vista del mapa")
			main.free()
			continue
		var vista: VistaMapa = vistas[0]
		if main.get_viewport().gui_get_focus_owner() != vista:
			fallos.append("%s: el foco no está en el mapa" % str(resolucion))
		fallos.append_array(_revisar(main, vista_rect, "mapa %s" % str(resolucion)))
		var leyenda: Control = main._panel.find_child("Leyenda", true, false) as Control
		var detalle: Control = main._panel.find_child("Detalle", true, false) as Control
		if leyenda == null or detalle == null or leyenda.visible or not detalle.visible:
			fallos.append("leyenda plegada y detalle a la vista al abrir")
		else:
			var pulsar: InputEventAction = InputEventAction.new()
			pulsar.action = &"interactuar"
			pulsar.pressed = true
			vista._gui_input(pulsar)
			await _esperar(arbol, 2)
			if not leyenda.visible or detalle.visible:
				fallos.append("la leyenda no se despliega")
			var muestras: int = 0
			for hijo: Node in leyenda.find_children("*", "Control", true, false):
				muestras += int(hijo is VistaMapa.IconoLeyenda)
			if muestras != DatosMapa.LEYENDA_TIPOS.size() + DatosMapa.LEYENDA_MARCAS.size():
				fallos.append("la leyenda tiene %d muestras" % muestras)
			fallos.append_array(_revisar(main, vista_rect, "leyenda %s" % str(resolucion)))
			vista._gui_input(pulsar)
			if leyenda.visible:
				fallos.append("la leyenda no se pliega")
		# El detalle sigue al foco.
		var nombre: Label = detalle.find_child("Nombre", true, false) as Label if detalle != null else null
		vista._gui_input(_boton(JOY_BUTTON_DPAD_RIGHT))
		if nombre == null or nombre.text != String(vista.detalle(vista.foco)["nombre"]):
			fallos.append("el detalle no sigue al foco")
		main.free()
		arbol.paused = false
		await _esperar(arbol, 1)
	arbol.root.size = tamano
	await _esperar(arbol, 1)
	return "; ".join(fallos)


func test_minimapa_tamanos_y_modos(arbol: SceneTree) -> String:
	var persistir: bool = Ajustes.persistir
	Ajustes.persistir = false
	var previos: Array = [Ajustes.valores.get("minimapa_tamano", null), Ajustes.valores.get("minimapa_visible", null)]
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 33, false)
	await _esperar(arbol, 3)
	var hud: Hud = main._hud
	var fallos: PackedStringArray = []
	Ajustes.valores.erase("minimapa_tamano")
	Ajustes.valores.erase("minimapa_visible")
	main.flujo.sala.despejada = false
	hud._actualizar_minimapa()
	if hud.tiene_minimapa():
		fallos.append("de serie el minimapa sale sin despejar la sala")
	main.flujo.sala.despejada = true
	hud._actualizar_minimapa()
	if not hud.tiene_minimapa() or hud._minimapa.custom_minimum_size != DatosArte.HUD_MINIMAPA:
		fallos.append("de serie, al despejar: visible y de tamaño normal")
	for tamano: String in DatosMapa.MINIMAPA_TAMANOS:
		Ajustes.valores["minimapa_tamano"] = tamano
		hud._actualizar_minimapa()
		if hud._minimapa.custom_minimum_size != DatosMapa.MINIMAPA_MEDIDAS[tamano]:
			fallos.append("tamaño %s: %s" % [tamano, str(hud._minimapa.custom_minimum_size)])
	Ajustes.valores["minimapa_tamano"] = "normal"
	main.flujo.sala.despejada = false
	Ajustes.valores["minimapa_visible"] = "siempre"
	hud._actualizar_minimapa()
	if not hud.tiene_minimapa():
		fallos.append("con «siempre» no se ve en combate")
	# Acción minimapa: sector -> ampliado -> sala -> sector.
	hud.alternar_minimapa_ampliado()
	if hud._minimapa.custom_minimum_size != DatosArte.HUD_MINIMAPA_AMPLIADO or not hud._minimapa.visible:
		fallos.append("no se amplía")
	hud.alternar_minimapa_ampliado()
	if hud._minimapa.visible or not hud._minimapa_sala.visible:
		fallos.append("no pasa al minimapa de la sala")
	await _esperar(arbol, 2)
	hud.alternar_minimapa_ampliado()
	if not hud._minimapa.visible or hud._minimapa_sala.visible or hud._minimapa.custom_minimum_size != DatosArte.HUD_MINIMAPA:
		fallos.append("no vuelve al minimapa del sector")
	# El minimapa marca la posición actual y los vecinos alcanzables.
	if hud._minimapa.estado_de(int(Juego.partida["nodo"])) != &"actual":
		fallos.append("el minimapa no marca la posición actual")
	main.free()
	arbol.paused = false
	for indice: int in range(2):
		var clave: String = ["minimapa_tamano", "minimapa_visible"][indice]
		if previos[indice] == null:
			Ajustes.valores.erase(clave)
		else:
			Ajustes.valores[clave] = previos[indice]
	Ajustes.persistir = persistir
	return "; ".join(fallos)


func test_arcade_infinito_sin_mapa(arbol: SceneTree) -> String:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.modo_juego = DatosArcade.INFINITO
	main.flujo.persistir = false
	main.flujo.empezar(&"rompehielos", 9, false)
	await _esperar(arbol, 3)
	var fallos: PackedStringArray = []
	if main.flujo.modo.tiene_mapa():
		fallos.append("el Infinito dice tener mapa")
	if is_instance_valid(main._hud) and (main._hud.tiene_minimapa() or is_instance_valid(main._hud._minimapa)):
		fallos.append("el Infinito tiene minimapa")
	for accion: StringName in [&"mapa", &"minimapa"]:
		var evento: InputEventAction = InputEventAction.new()
		evento.action = accion
		evento.pressed = true
		main._unhandled_input(evento)
		await _esperar(arbol, 1)
		var con_mapa: bool = is_instance_valid(main._panel) and not _vistas(main._panel).is_empty()
		if main._mapa_abierto or con_mapa:
			fallos.append("la acción %s abrió el mapa en el Infinito" % accion)
	main.free()
	arbol.paused = false
	return "; ".join(fallos)
