extends RefCounted

## V2.2: código secreto EN VIVO (pausa → «Código»). Activar da todo al instante sin reiniciar la sala; desactivar vuelve
## exactamente a la foto (historia y Arcade, también tras ganar XP, moneda y recibir daño); la marca de prueba no vuelve
## atrás (sin récords, logros ni meta); guardar y continuar conserva la foto; panel de pausa con teclado y mando; línea de
## tiempo de la animación nueva (activación y reversa) y no-op en headless.

const RUTA: String = "user://prueba_codigo_vivo.json"
const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
## Claves de la partida que cambian con el modo prueba o con el combate (registro del informe) y no son el poder de NULL.
const FUERA_DE_FOTO: Array[String] = ["modo_prueba", DatosCodigos.CLAVE_ACTIVA, DatosCodigos.CLAVE_FOTO, "dano_por_tipo"]


func _inicio() -> Dictionary:
	var previo: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.estado_limpio()
	EscenarioGuardado.borrar(RUTA)
	Juego.prueba = false
	return previo


func _fin(previo: Dictionary) -> void:
	Juego.prueba = false
	EscenarioGuardado.borrar(RUTA)
	EscenarioGuardado.restaurar_estado(previo)


func _partida(arbol: SceneTree, modo: StringName = DatosArcade.HISTORIA, persistir: bool = false) -> Partida:
	var flujo: Partida = EscenarioGuardado.nueva_partida(arbol, RUTA, persistir)
	flujo.modo_juego = modo
	return flujo


## NULL con algo de partida encima: daño, recarga gastada, un dash usado, dos exploits y un artefacto.
func _jugar_un_poco(flujo: Partida) -> void:
	var jugador: Jugador = flujo.sala.jugador
	var dados: int = 0
	for id: StringName in DatosExploits.CATALOGO:
		if dados < 2 and DatosExploits.permitido(id, jugador.clase) and DatosExploits.EFECTOS.has(id):
			jugador.gestor.aplicar(id)
			dados += 1
	flujo._artefacto(&"bateria")
	jugador.salud.invulnerabilidad = 0.0
	jugador.salud.recibir(Golpe.new(jugador.salud.maxima() * 0.3))
	jugador.habilidad_restante = 1.5
	jugador.dash_disponibles = maxi(0, jugador.dash_maximo() - 1)
	jugador.dash_recarga = 0.4


## Estado comparable de la partida (sin las claves del modo prueba ni el registro de daño) y del jugador.
func _estado(flujo: Partida) -> Dictionary:
	var jugador: Jugador = flujo.sala.jugador
	var partida: Dictionary = Juego.partida.duplicate(true)
	for clave: String in FUERA_DE_FOTO:
		partida.erase(clave)
	var stats: Dictionary = {}
	var ids: Dictionary = {}
	for id: StringName in jugador.estadisticas._base:
		ids[id] = true
	for fuente: StringName in jugador.estadisticas._modificadores:
		for id: StringName in jugador.estadisticas._modificadores[fuente]:
			ids[id] = true
	for id: StringName in ids:
		stats[String(id)] = snappedf(jugador.estadisticas.obtener(id), 0.0001)
	var sinergias: Array = []
	for id: StringName in jugador.gestor.sinergias.activas:
		sinergias.append(String(id))
	sinergias.sort()
	return {
		"partida": EscenarioGuardado.texto(partida), "stats": EscenarioGuardado.texto(stats),
		"vida": snappedf(jugador.salud.vida, 0.0001), "escudos": jugador.salud.escudos,
		"habilidad": snappedf(jugador.habilidad_restante, 0.0001), "dash": jugador.dash_disponibles,
		"dash_recarga": snappedf(jugador.dash_recarga, 0.0001), "arma": EscenarioGuardado.texto(jugador.firmware.arma),
		"arma_base": String(jugador.arma), "modo_arma": String(jugador.gestor.modo), "sinergias": sinergias,
		"beta": String(jugador.mejoras.estado_beta),
	}


func _diferencias(antes: Dictionary, despues: Dictionary) -> PackedStringArray:
	var fallos: PackedStringArray = []
	for clave: String in antes:
		if str(antes[clave]) != str(despues.get(clave)):
			fallos.append("%s: %s -> %s" % [clave, str(antes[clave]).left(300), str(despues.get(clave)).left(300)])
	return fallos


## Comprueba que el NULL de ahora tiene todo lo que da el código.
func _tiene_todo(flujo: Partida, fallos: PackedStringArray) -> void:
	var jugador: Jugador = flujo.sala.jugador
	var p: Dictionary = Juego.partida
	for id: StringName in DatosExploits.CATALOGO:
		var esperado: int = DatosCodigos.NIVEL_EXPLOITS if DatosExploits.permitido(id, jugador.clase) else 0
		if jugador.gestor.nivel(id) != esperado:
			fallos.append("exploit %s a %d" % [id, jugador.gestor.nivel(id)])
	if (p["artefactos"] as Array).size() != DatosArtefactos.CATALOGO.size():
		fallos.append("artefactos %d" % (p["artefactos"] as Array).size())
	if StringName(jugador.firmware.arma["rareza"]) != DatosRarezasArma.LEGENDARIA or String(jugador.firmware.arma["legendario"]).is_empty():
		fallos.append("el arma equipada no es legendaria")
	if int(p["llaves"]) != DatosSecretos.LLAVES_MAX or int(p["bits"]) < DatosCodigos.BITS or int(p["datos"]) < DatosCodigos.DATOS:
		fallos.append("llaves o moneda")
	if Consumibles.actual() != DatosCodigos.CONSUMIBLE:
		fallos.append("sin consumible")
	if DatosMeta.gastado(p["meta_nodos"]) != DatosMeta.coste_total():
		fallos.append("árbol de PARCHE incompleto")
	if not is_equal_approx(jugador.salud.vida, jugador.salud.maxima()):
		fallos.append("vida no llena")
	if jugador.habilidad_restante > 0.0 or jugador.dash_disponibles != jugador.dash_maximo():
		fallos.append("recargas no listas")
	if jugador.gestor.sinergias.activas.is_empty():
		fallos.append("sin sinergias")


func test_activar_en_vivo_da_todo_sin_reiniciar_la_sala(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var flujo: Partida = _partida(arbol)
	flujo.empezar(&"daemonista", 101, false)
	_jugar_un_poco(flujo)
	var sala: Sala = flujo.sala
	var jugador: Jugador = sala.jugador
	var vida_max: float = jugador.salud.maxima()
	if ModoPrueba.intentar_en_vivo("JuanJose", flujo) != &"incorrecto" or Juego.prueba:
		fallos.append("un código malo hizo algo")
	if ModoPrueba.intentar_en_vivo("juanjose", flujo) != &"activado":
		fallos.append("no se activó en vivo")
	if flujo.sala != sala or sala.jugador != jugador:
		fallos.append("la sala o NULL se rehicieron")
	if not Juego.prueba or not flujo.prueba or not ModoPrueba.marcada() or not ModoPrueba.encendido() or not ModoPrueba.tiene_foto():
		fallos.append("la partida no quedó en modo prueba con foto")
	_tiene_todo(flujo, fallos)
	if jugador.gestor.sinergias.activas.size() != DatosSinergias.COMBOS.size():
		fallos.append("sinergias %d/%d" % [jugador.gestor.sinergias.activas.size(), DatosSinergias.COMBOS.size()])
	if jugador.salud.maxima() <= vida_max:
		fallos.append("el árbol de PARCHE no subió la vida máxima")
	if ModoPrueba.activar_en_vivo(flujo) != &"ya_activo":
		fallos.append("activar dos veces no avisó")
	flujo._finalizar(false)
	flujo.free()
	# En el hub no se puede.
	var hub: Partida = _partida(arbol)
	hub.empezar(&"rootkit", 102, true)
	if ModoPrueba.intentar_en_vivo("juanjose", hub) != &"no_disponible" or Juego.prueba:
		fallos.append("el código en vivo funcionó en el hub")
	hub.free()
	_fin(previo)
	return "; ".join(fallos)


func _restaura_exacto(arbol: SceneTree, modo: StringName, clase: StringName, semilla: int) -> PackedStringArray:
	var fallos: PackedStringArray = []
	var flujo: Partida = _partida(arbol, modo)
	flujo.empezar(clase, semilla, false)
	_jugar_un_poco(flujo)
	Juego.partida["vida"] = flujo.sala.jugador.salud.vida
	var antes: Dictionary = _estado(flujo)
	if ModoPrueba.activar_en_vivo(flujo) != &"activado":
		fallos.append("%s: no se activó" % modo)
	var jugador: Jugador = flujo.sala.jugador
	# Jugar con el modo activo: XP (sube de nivel), moneda, daño, recarga gastada.
	Juego.ganar_xp(Juego.xp_siguiente() * 3)
	Juego.moneda(&"bits", 321)
	Juego.moneda(&"datos", 45)
	jugador.salud.invulnerabilidad = 0.0
	jugador.salud.recibir(Golpe.new(40.0))
	jugador.habilidad_restante = 3.0
	if _estado(flujo) == antes:
		fallos.append("%s: nada cambió con el modo activo (prueba inválida)" % modo)
	if ModoPrueba.intentar_en_vivo("juanjose", flujo) != &"desactivado":
		fallos.append("%s: escribir el código otra vez no lo apagó" % modo)
	for diferencia: String in _diferencias(antes, _estado(flujo)):
		fallos.append("%s: %s" % [modo, diferencia])
	if not ModoPrueba.marcada() or not Juego.prueba or ModoPrueba.encendido() or ModoPrueba.tiene_foto():
		fallos.append("%s: la marca de prueba no se quedó (o el modo siguió encendido)" % modo)
	# Se puede volver a encender (y apagar) en la misma partida.
	if ModoPrueba.alternar_en_vivo(flujo) != &"activado" or ModoPrueba.alternar_en_vivo(flujo) != &"desactivado":
		fallos.append("%s: el interruptor no vuelve a encender y apagar" % modo)
	for diferencia: String in _diferencias(antes, _estado(flujo)):
		fallos.append("%s (2ª vez): %s" % [modo, diferencia])
	flujo._finalizar(false)
	flujo.free()
	return fallos


func test_desactivar_restaura_exacto_historia_y_arcade(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	fallos.append_array(_restaura_exacto(arbol, DatosArcade.HISTORIA, &"rootkit", 111))
	fallos.append_array(_restaura_exacto(arbol, DatosArcade.HISTORIA, &"script_kiddie", 112))
	fallos.append_array(_restaura_exacto(arbol, DatosArcade.INFINITO, &"daemonista", 113))
	fallos.append_array(_restaura_exacto(arbol, DatosArcade.SPRINT, &"phreaker", 114))
	_fin(previo)
	return "; ".join(fallos)


func test_marca_permanente_sin_records_logros_ni_meta(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	for modo: StringName in [DatosArcade.HISTORIA, DatosArcade.INFINITO]:
		var flujo: Partida = _partida(arbol, modo)
		var resumenes: Array[Dictionary] = []
		flujo.terminada.connect(func(_v: bool, r: Dictionary) -> void: resumenes.append(r))
		flujo.empezar(&"rootkit", 121, false)
		var meta_antes: String = EscenarioGuardado.texto(Juego.meta)
		var historia_antes: String = EscenarioGuardado.texto(Guardado.historia)
		ModoPrueba.activar_en_vivo(flujo)
		ModoPrueba.desactivar_en_vivo(flujo)
		if RecordsArcade.registrar(Juego.meta, DatosArcade.INFINITO, {"puntos": 5, "oleada": 3}) != 0:
			fallos.append("%s: registró un récord con la partida marcada" % modo)
		Juego.partida["datos"] = 777
		flujo._finalizar(true)
		flujo.free()
		var resumen: Dictionary = resumenes[0] if not resumenes.is_empty() else {}
		if not resumen.get("prueba", false) or not (resumen.get("logros_nuevos", ["x"]) as Array).is_empty():
			fallos.append("%s: el fin no dice que es de prueba o dio logros" % modo)
		if EscenarioGuardado.texto(Juego.meta) != meta_antes:
			fallos.append("%s: la meta cambió (datos, partidas, victorias, récords o finales)" % modo)
		if EscenarioGuardado.texto(Guardado.historia) != historia_antes:
			fallos.append("%s: la historia cambió (logros o contadores)" % modo)
		if Juego.prueba:
			fallos.append("%s: la capa quedó abierta" % modo)
	_fin(previo)
	return "; ".join(fallos)


func test_guardar_y_continuar_conserva_la_foto(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Juego.meta["datos"] = 50
	var flujo: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
	flujo.empezar(&"rompehielos", 131, false)
	_jugar_un_poco(flujo)
	Juego.partida["vida"] = flujo.sala.jugador.salud.vida
	var poder_antes: Dictionary = {}
	for clave: String in DatosCodigos.FOTO_CLAVES:
		if Juego.partida.has(clave):
			poder_antes[clave] = EscenarioGuardado.texto(Juego.partida[clave])
	var meta_antes: String = EscenarioGuardado.texto(Juego.meta)
	ModoPrueba.activar_en_vivo(flujo)
	Juego.meta["datos"] = 99999
	Guardado.guardar_partida(Juego.partida, RUTA)
	var disco: Dictionary = Guardado.leer(RUTA)
	if EscenarioGuardado.texto(disco["meta"]) != meta_antes:
		fallos.append("la meta del disco cambió con el modo activo")
	# V2.3 (B-054): la de prueba va a su archivo; la de campaña sigue siendo la normal de antes del código.
	if not disco["partida"] is Dictionary or ModoPrueba.marcada(disco["partida"]):
		fallos.append("la partida de campaña guardada se perdió o quedó marcada como de prueba")
	var de_prueba: Variant = Guardado.partida_prueba(RUTA)
	if not de_prueba is Dictionary or not ModoPrueba.marcada(de_prueba) or not ModoPrueba.tiene_foto(de_prueba):
		fallos.append("la partida guardada no lleva la marca o la foto")
	EscenarioGuardado.reiniciar(RUTA)
	var guardada: Variant = Guardado.partida_prueba(RUTA)
	flujo.free()
	if guardada is Dictionary:
		var cont: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
		cont.continuar(guardada)
		if not cont.prueba or not Juego.prueba or not ModoPrueba.encendido():
			fallos.append("al continuar no sigue en modo prueba")
		if cont.sala.jugador.gestor.sinergias.activas.is_empty() or (Juego.partida["artefactos"] as Array).size() != DatosArtefactos.CATALOGO.size():
			fallos.append("al continuar NULL no tiene todo")
		if ModoPrueba.desactivar_en_vivo(cont) != &"desactivado":
			fallos.append("tras continuar no se pudo apagar")
		for clave: String in poder_antes:
			if EscenarioGuardado.texto(Juego.partida.get(clave)) != poder_antes[clave]:
				fallos.append("tras continuar y apagar, %s distinto" % clave)
		if not ModoPrueba.marcada() or not cont.prueba:
			fallos.append("tras apagar dejó de ser de prueba")
		cont._finalizar(true)
		cont.free()
	else:
		fallos.append("no había partida guardada")
	if EscenarioGuardado.texto(Juego.meta) != meta_antes:
		fallos.append("la meta en memoria cambió al acabar")
	_fin(previo)
	return "; ".join(fallos)


# --- Panel de la pausa ---

func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _boton(main: PantallaPrincipal, clave: String) -> Button:
	if not is_instance_valid(main._caja):
		return null
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if (nodo as Button).text == main.tr(clave):
			return nodo
	return null


func _pausar(main: PantallaPrincipal) -> void:
	main.get_tree().paused = true
	main._pausa_manual = true
	main._mostrar_pausa()


func _teclado(main: PantallaPrincipal) -> TecladoPantalla:
	var lista: Array[Node] = main._caja.find_children("*", "TecladoPantalla", true, false)
	return lista[0] as TecladoPantalla if not lista.is_empty() else null


func _boton_joy(boton: JoyButton) -> InputEventJoypadButton:
	var evento: InputEventJoypadButton = InputEventJoypadButton.new()
	evento.button_index = boton
	evento.pressed = true
	return evento


func test_panel_pausa_con_teclado_y_mando(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 141, false)
	await _esperar(arbol)
	_pausar(main)
	await _esperar(arbol)
	var entrar: Button = _boton(main, "PAUSA_CODIGO")
	if entrar == null:
		fallos.append("falta «Código» en la pausa de la partida")
		main.free()
		arbol.paused = false
		_fin(previo)
		return "; ".join(fallos)
	# Con mando: el foco empieza en el teclado en pantalla y la cruceta lo recorre.
	ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_PLAYSTATION)
	entrar.pressed.emit()
	await _esperar(arbol)
	var teclado: TecladoPantalla = _teclado(main)
	if teclado == null or main.get_viewport().gui_get_focus_owner() != teclado.botones.get("a"):
		fallos.append("con mando el foco no empieza en el teclado")
	if not main._atras_panel.is_valid():
		fallos.append("el panel no tiene Atrás")
	var derecha: InputEventAction = InputEventAction.new()
	derecha.action = &"ui_right"
	derecha.pressed = true
	main.get_viewport().push_input(derecha)
	await _esperar(arbol, 1)
	if teclado != null and main.get_viewport().gui_get_focus_owner() != teclado.botones.get("b"):
		fallos.append("la cruceta no mueve el foco por el teclado")
	# Código malo: aviso amable, nada cambia.
	if teclado != null:
		for letra: String in "juan":
			(teclado.botones[letra] as Button).pressed.emit()
		teclado._input(_boton_joy(JOY_BUTTON_START))
		await _esperar(arbol)
	if Juego.prueba or ModoPrueba.marcada():
		fallos.append("un código malo activó el modo prueba")
	if main._caja == null or main._caja.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return (n as Label).text == main.tr("CODIGO_INCORRECTO")).is_empty():
		fallos.append("sin aviso de código incorrecto")
	# Código bueno con el mando (cruz en cada tecla, Start envía): se activa al instante y se ve la cinemática.
	teclado = _teclado(main)
	if teclado != null:
		teclado.poner_texto("")
		for letra: String in "juanjose":
			(teclado.botones[letra] as Button).pressed.emit()
		teclado.foco_inicial()
		teclado._input(_boton_joy(JOY_BUTTON_START))
	if not ModoPrueba.encendido() or not Juego.prueba:
		fallos.append("el código bueno no lo activó al instante")
	if not arbol.paused:
		fallos.append("la cinemática no se ve con el juego en pausa")
	await _esperar(arbol, 4)
	if arbol.paused:
		fallos.append("el juego no vuelve tras la cinemática")
	if not is_instance_valid(main._hud) or main._hud._prueba == null or main._hud._prueba.text != main.tr("HUD_MODO_PRUEBA"):
		fallos.append("la HUD no dice MODO PRUEBA")
	ControlHumano.fijar_dispositivo(false)
	# Con teclado: el interruptor lo apaga (y la HUD pasa al rótulo discreto).
	_pausar(main)
	await _esperar(arbol)
	_boton(main, "PAUSA_CODIGO").pressed.emit()
	await _esperar(arbol)
	var interruptor: CheckButton = null
	for nodo: Node in main._caja.find_children("*", "CheckButton", true, false):
		interruptor = nodo as CheckButton
	if interruptor == null or not interruptor.button_pressed:
		fallos.append("sin interruptor «Modo prueba: sí» con el modo activo")
	else:
		interruptor.button_pressed = false
	await _esperar(arbol, 4)
	if ModoPrueba.encendido() or not ModoPrueba.marcada():
		fallos.append("el interruptor no lo apagó (o se quitó la marca)")
	if arbol.paused:
		fallos.append("el juego no vuelve tras la reversa")
	if not is_instance_valid(main._hud) or main._hud._prueba == null or main._hud._prueba.text != main.tr("HUD_PARTIDA_PRUEBA"):
		fallos.append("la HUD no dice PARTIDA DE PRUEBA tras apagarlo")
	# Escribirlo con el teclado (campo de texto + Enter) lo vuelve a encender.
	_pausar(main)
	await _esperar(arbol)
	_boton(main, "PAUSA_CODIGO").pressed.emit()
	await _esperar(arbol)
	var campos: Array[Node] = main._caja.find_children("*", "LineEdit", true, false)
	if campos.is_empty():
		fallos.append("sin campo de texto")
	else:
		var campo: LineEdit = campos[0] as LineEdit
		campo.text = "juanjose"
		campo.text_submitted.emit(campo.text)
		await _esperar(arbol, 4)
		if not ModoPrueba.encendido():
			fallos.append("el campo de texto no lo volvió a encender")
	main.free()
	arbol.paused = false
	# En el Sótano no hay «Código» en la pausa (sigue en Opciones, para la próxima partida).
	var hub: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	hub._nuevo_flujo()
	hub.flujo.empezar(&"rompehielos", 142, true)
	await _esperar(arbol)
	_pausar(hub)
	await _esperar(arbol)
	if _boton(hub, "PAUSA_CODIGO") != null:
		fallos.append("«Código» en la pausa del Sótano")
	hub.free()
	arbol.paused = false
	Sonido.atenuar(&"pausa", false)
	_fin(previo)
	return "; ".join(fallos)


# --- Animación ---

func test_linea_de_tiempo_en_datos(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	if DatosCodigos.CINE_DURACION < 4.5 or DatosCodigos.CINE_DURACION > 5.5:
		fallos.append("activación fuera de 4,5-5,5 s")
	if DatosCodigos.CINE_FUERA_DURACION < 1.6 or DatosCodigos.CINE_FUERA_DURACION > 2.0:
		fallos.append("reversa fuera de 1,6-2 s")
	if not is_equal_approx(CineRoot.GRACIA, DatosCodigos.CINE_GRACIA) or CineRoot.GRACIA > 0.5:
		fallos.append("gracia")
	var anterior: float = -1.0
	for fase: StringName in [&"corte", &"torrente", &"espiral", &"climax", &"texto", &"bajada"]:
		var tramo: Vector2 = DatosCodigos.CINE_FASES[fase]
		if tramo.x < anterior or tramo.y <= tramo.x or tramo.y > DatosCodigos.CINE_DURACION:
			fallos.append("fase %s mal colocada" % fase)
		anterior = tramo.x
	for fase: StringName in DatosCodigos.CINE_FUERA_FASES:
		if (DatosCodigos.CINE_FUERA_FASES[fase] as Vector2).y > DatosCodigos.CINE_FUERA_DURACION:
			fallos.append("fase de reversa %s se pasa" % fase)
	return "; ".join(fallos)


func test_animacion_sobre_null_y_saltable(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var flujo: Partida = _partida(arbol)
	flujo.empezar(&"rootkit", 151, false)
	ModoPrueba.activar_en_vivo(flujo)
	var estado: Dictionary = _estado(flujo)
	var jugador: Jugador = flujo.sala.jugador
	# Headless: no construye nada y termina sola; el estado ya estaba aplicado.
	var vacia: CineRoot = CineRoot.reproducir(arbol.root, jugador)
	var fin: Array[bool] = []
	vacia.terminada.connect(func(s: bool) -> void: fin.append(s))
	await _esperar(arbol)
	if fin.size() != 1 or fin[0]:
		fallos.append("en headless no terminó sola")
	# Construida sobre NULL: recorre la línea de tiempo (dibujando) y la figura real vuelve al acabar.
	var cine: CineRoot = CineRoot.new()
	cine.construir = true
	cine.objetivo = jugador
	arbol.root.add_child(cine)
	# Solo avanza con los pasos de la prueba (sin el reloj real de _process): la duración se mide exacta.
	cine.set_process(false)
	var cierres: Array[bool] = []
	cine.terminada.connect(func(s: bool) -> void: cierres.append(s))
	var oculta: bool = jugador.figura != null and not jugador.figura.visible
	var elevada: float = 0.0
	var pasos: int = 0
	while not cine.acabada and pasos < 2000:
		cine.avanzar(1.0 / 60.0)
		elevada = maxf(elevada, cine.elevacion() if not cine.acabada else 0.0)
		pasos += 1
		if pasos % 40 == 0:
			await arbol.process_frame
	var sub_vivo: String = cine.subtitulo_clave()
	if cierres.size() != 1 or cierres[0]:
		fallos.append("la activación no acabó sola")
	if absf(cine.tiempo - DatosCodigos.CINE_DURACION) > 0.05:
		fallos.append("duró %.2f s" % cine.tiempo)
	if cine.absorbidos < 20 or cine.tandas < 4:
		fallos.append("absorbidos %d, tandas %d" % [cine.absorbidos, cine.tandas])
	if elevada <= 0.0:
		fallos.append("NULL no se elevó")
	if jugador.figura != null and (not oculta or not jugador.figura.visible):
		fallos.append("la figura real no se ocultó o no volvió")
	# Saltar: no antes de la gracia; después sí, con aceptar, y el estado sigue siendo el final.
	var saltable: CineRoot = CineRoot.new()
	saltable.construir = true
	saltable.objetivo = jugador
	arbol.root.add_child(saltable)
	var saltos: Array[bool] = []
	saltable.terminada.connect(func(s: bool) -> void: saltos.append(s))
	var aceptar: InputEventAction = InputEventAction.new()
	aceptar.action = &"pausa"
	aceptar.pressed = true
	saltable._input(aceptar)
	if not saltos.is_empty():
		fallos.append("se saltó antes de la gracia")
	saltable.avanzar(CineRoot.GRACIA + 0.05)
	saltable._input(aceptar)
	if saltos.size() != 1 or not saltos[0]:
		fallos.append("no se pudo saltar")
	if jugador.figura != null and not jugador.figura.visible:
		fallos.append("saltar no devolvió la figura")
	for diferencia: String in _diferencias(estado, _estado(flujo)):
		fallos.append("la cinemática cambió el estado: " + diferencia)
	# Reversa: corta (≤ 2 s), los iconos salen y acaba sola.
	var fuera: CineRoot = CineRoot.new()
	fuera.construir = true
	fuera.reversa = true
	fuera.objetivo = jugador
	arbol.root.add_child(fuera)
	fuera.set_process(false)
	pasos = 0
	while not fuera.acabada and pasos < 2000:
		fuera.avanzar(1.0 / 60.0)
		pasos += 1
		if pasos % 30 == 0:
			await arbol.process_frame
	if fuera.tiempo > 2.0 + 0.05 or fuera.absorbidos < 10:
		fallos.append("reversa: %.2f s, %d iconos" % [fuera.tiempo, fuera.absorbidos])
	if fuera.subtitulo_clave() != "CINE_ROOT_SUB_FUERA" or sub_vivo != "CINE_ROOT_SUB_VIVO":
		fallos.append("subtítulos")
	# Sin NULL (Opciones): retrato en el centro, mismo final.
	var menu: CineRoot = CineRoot.new()
	menu.construir = true
	arbol.root.add_child(menu)
	while not menu.acabada:
		menu.avanzar(0.1)
	if menu.subtitulo_clave() != "CINE_ROOT_SUB":
		fallos.append("subtítulo de Opciones")
	await _esperar(arbol)
	flujo._finalizar(false)
	flujo.free()
	_fin(previo)
	return "; ".join(fallos)


# --- Retoques del arquitecto (v2.2) ---

## Opciones → «Código» abierto dentro de una partida (no hub) es el modo en vivo; desde el menú, el de siempre.
func test_opciones_en_partida_usa_el_modo_en_vivo(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var persistir_previo: bool = Ajustes.persistir
	Ajustes.persistir = false
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 161, false)
	await _esperar(arbol)
	_pausar(main)
	PanelOpciones.abrir(main, main._mostrar_pausa)
	await _esperar(arbol)
	PanelOpciones.codigo_secreto(main)
	await _esperar(arbol)
	var titulo: Label = main._caja.get_child(0) as Label
	if titulo == null or titulo.text != main.tr("PAUSA_CODIGO"):
		fallos.append("Opciones → Código en partida no abre el apartado en vivo")
	main._atras_panel.call()
	await _esperar(arbol)
	if (main._caja.get_child(0) as Label).text != main.tr("OPCIONES"):
		fallos.append("Atrás no vuelve a Opciones")
	PanelOpciones.codigo_secreto(main)
	await _esperar(arbol)
	var campo: LineEdit = main._caja.find_children("*", "LineEdit", true, false)[0] as LineEdit
	campo.text_submitted.emit("juanjose")
	if not ModoPrueba.encendido() or ModoPrueba.pendiente():
		fallos.append("desde Opciones en partida no se activó en vivo (o quedó pendiente)")
	await _esperar(arbol, 4)
	main._menu()
	await _esperar(arbol)
	PanelOpciones.abrir(main, main._menu)
	PanelOpciones.codigo_secreto(main)
	await _esperar(arbol)
	campo = main._caja.find_children("*", "LineEdit", true, false)[0] as LineEdit
	campo.text_submitted.emit("juanjose")
	if not ModoPrueba.pendiente():
		fallos.append("desde el menú ya no deja pendiente la próxima partida")
	await _esperar(arbol, 4)
	main.free()
	arbol.paused = false
	Sonido.atenuar(&"pausa", false)
	Ajustes.persistir = persistir_previo
	Guardado.historia.erase(DatosCodigos.CLAVE_PENDIENTE)
	_fin(previo)
	return "; ".join(fallos)


## Durante la animación la HUD se oculta y vuelve al acabar o saltar; el título va centrado a ~42 % y cabe a 1280x720 y
## 1280x800 también con «tamaño de texto» grande.
func test_hud_oculta_y_titulo_centrado_que_cabe(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var flujo: Partida = _partida(arbol)
	flujo.empezar(&"rootkit", 171, false)
	var hud: Hud = Hud.new()
	hud.sala = flujo.sala
	hud.flujo = flujo
	arbol.root.add_child(hud)
	for reversa: bool in [false, true]:
		var cine: CineRoot = CineRoot.new()
		cine.construir = true
		cine.reversa = reversa
		cine.objetivo = flujo.sala.jugador
		cine.ocultar = [hud]
		arbol.root.add_child(cine)
		cine.set_process(false)
		if hud.visible:
			fallos.append("la HUD sigue visible durante la animación")
		cine.avanzar(1.0)
		if reversa:
			cine.saltar()
		else:
			while not cine.acabada:
				cine.avanzar(0.1)
		if not hud.visible:
			fallos.append("la HUD no vuelve al %s" % ("saltar" if reversa else "acabar"))
	var tamano_previo: Variant = Ajustes.valores.get("tamano_texto", 100)
	var medidor: CineRoot = CineRoot.new()
	for tamano: int in [100, 200]:
		Ajustes.valores["tamano_texto"] = tamano
		for pantalla: Vector2 in [Vector2(1280, 720), Vector2(1280, 800)]:
			for claves: Array in [["CINE_ROOT_GRANTED", "CINE_ROOT_SUB_VIVO"], ["CINE_ROOT_REVOKED", "CINE_ROOT_SUB_FUERA"], ["CINE_ROOT_GRANTED", "CINE_ROOT_SUB"]]:
				var caja: Dictionary = medidor.disposicion_texto(pantalla, TranslationServer.translate(claves[0]), TranslationServer.translate(claves[1]))
				var limites: Rect2 = Rect2(Vector2.ZERO, pantalla)
				for parte: String in ["titulo", "sub"]:
					var rect: Rect2 = caja[parte]
					if not limites.encloses(rect) or rect.position.x < DatosCodigos.CINE_TEXTO_MARGEN - 0.5:
						fallos.append("%s %s no cabe a %s con texto %d%%" % [claves[0], parte, pantalla, tamano])
					if absf(rect.get_center().x - pantalla.x * 0.5) > 1.0:
						fallos.append("%s %s no está centrado" % [claves[0], parte])
				var centro_y: float = (caja["titulo"] as Rect2).get_center().y
				if absf(centro_y - pantalla.y * DatosCodigos.CINE_TITULO_ALTO) > 2.0:
					fallos.append("título a %.0f px (esperado ~42 %%)" % centro_y)
				if tamano == 200 and int(caja["letra"]) <= CineRoot.LETRA_TITULO and (caja["titulo"] as Rect2).size.x < pantalla.x * 0.6:
					fallos.append("el tamaño de texto no agranda el título")
	medidor.free()
	Ajustes.valores["tamano_texto"] = tamano_previo
	await _esperar(arbol)
	hud.free()
	flujo._finalizar(false)
	flujo.free()
	_fin(previo)
	return "; ".join(fallos)


## Al activar y al desactivar en vivo se escribe ya la partida guardada con la marca (aunque se cierre sin punto de control).
func test_guardado_forzado_al_activar_y_desactivar(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var flujo: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
	flujo.empezar(&"rompehielos", 181, false)
	var meta_antes: String = EscenarioGuardado.texto(Juego.meta)
	ModoPrueba.activar_en_vivo(flujo)
	var campana: Variant = Guardado.leer(RUTA)["partida"]
	if not campana is Dictionary or ModoPrueba.marcada(campana):
		fallos.append("al activar, la partida de campaña guardada se perdió o quedó marcada")
	var disco: Variant = Guardado.partida_prueba(RUTA)
	if not disco is Dictionary or not ModoPrueba.marcada(disco) or ModoPrueba.encendido(disco) or ModoPrueba.tiene_foto(disco):
		fallos.append("al activar no se guardó la marca (con el modo apagado y sin foto)")
	elif (disco["exploits"] as Dictionary).size() == (Juego.partida["exploits"] as Dictionary).size():
		fallos.append("el guardado forzado lleva el poder del código")
	if EscenarioGuardado.texto(Guardado.leer(RUTA)["meta"]) != meta_antes:
		fallos.append("el guardado forzado cambió la meta")
	# "Cerrar el juego" sin punto de control y continuar: sigue siendo de prueba.
	EscenarioGuardado.reiniciar(RUTA)
	var guardada: Variant = Guardado.partida_prueba(RUTA)
	flujo.free()
	if guardada is Dictionary:
		var cont: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
		cont.continuar(guardada)
		if not cont.prueba or not Juego.prueba or not ModoPrueba.marcada():
			fallos.append("tras cerrar sin punto de control dejó de ser de prueba")
		ModoPrueba.activar_en_vivo(cont)
		Guardado.guardar_partida(null, RUTA, "partida", true)
		if ModoPrueba.desactivar_en_vivo(cont) != &"desactivado":
			fallos.append("no se pudo apagar")
		var tras: Variant = Guardado.partida_prueba(RUTA)
		if not tras is Dictionary or not ModoPrueba.marcada(tras) or ModoPrueba.tiene_foto(tras):
			fallos.append("al desactivar no se guardó la marca")
		cont._finalizar(false)
		cont.free()
	else:
		fallos.append("no había partida guardada")
	_fin(previo)
	return "; ".join(fallos)
