extends RefCounted

## V2.1: código secreto (modo prueba). Código exacto/variantes, una sola partida, todo desbloqueado y al máximo, el guardado
## normal intacto, HUD, récords del Arcade, teclado en pantalla y cinemática de activación.

const RUTA: String = "user://prueba_codigo.json"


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


func test_codigo_exacto_y_variantes(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallo: String = ""
	for malo: String in ["JuanJose", " juanjose", "juanjose ", "JUANJOSE", "juan jose", "juanjos", ""]:
		if ModoPrueba.intentar(malo, RUTA, false) != &"incorrecto":
			fallo = "'%s' no debía valer" % malo
	if fallo.is_empty() and ModoPrueba.pendiente():
		fallo = "un código malo dejó pendiente la prueba"
	if fallo.is_empty() and ModoPrueba.intentar("juanjose", RUTA, false) != &"ok":
		fallo = "juanjose no se aceptó"
	if fallo.is_empty() and ModoPrueba.intentar("juanjose", RUTA, false) != &"ya_activo":
		fallo = "el segundo intento no avisó de que ya está activo"
	if fallo.is_empty() and FileAccess.get_file_as_string("res://src/datos/codigos.gd").contains("juanjose"):
		fallo = "el código está en claro en DatosCodigos"
	_fin(previo)
	return fallo


func test_pendiente_se_guarda_y_sobrevive(_arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallo: String = ""
	if ModoPrueba.intentar("juanjose", RUTA, true) != &"ok":
		fallo = "no se aceptó con guardado"
	elif not bool(Guardado.leer(RUTA)["historia"].get(DatosCodigos.CLAVE_PENDIENTE, false)):
		fallo = "el pendiente no quedó en el disco"
	_fin(previo)
	return fallo


func test_dura_una_sola_partida(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallo: String = ""
	ModoPrueba.intentar("juanjose", RUTA, false)
	var uno: Partida = _partida(arbol)
	uno.empezar(&"rootkit", 11, false)
	if not Juego.prueba or not bool(Juego.partida.get("modo_prueba", false)):
		fallo = "la primera partida no es de prueba"
	elif ModoPrueba.pendiente():
		fallo = "el código no se gastó al entrar en la sala"
	uno._finalizar(false)
	uno.free()
	if fallo.is_empty() and Juego.prueba:
		fallo = "la capa temporal sigue abierta tras acabar"
	var dos: Partida = _partida(arbol)
	dos.empezar(&"rootkit", 12, false)
	if fallo.is_empty() and (Juego.prueba or bool(Juego.partida.get("modo_prueba", false))):
		fallo = "la segunda partida también es de prueba"
	dos.free()
	_fin(previo)
	return fallo


func test_todo_desbloqueado_y_al_maximo(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	var normal_clases: int = DatosPersonajes.disponibles(Guardado.historia, Juego.meta).size()
	var normal_armas: int = DatosArmas.disponibles(Guardado.historia, &"rootkit", "armas").size()
	ModoPrueba.intentar("juanjose", RUTA, false)
	var flujo: Partida = _partida(arbol)
	flujo.empezar(&"daemonista", 21, false)
	var p: Dictionary = Juego.partida
	for clase: StringName in DatosClases.ORDEN:
		if not DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, clase):
			fallos.append("clase %s bloqueada" % clase)
	if DatosPersonajes.disponibles(Guardado.historia, Juego.meta).size() != DatosClases.ORDEN.size() or normal_clases >= DatosClases.ORDEN.size():
		fallos.append("no se abrieron las clases (antes %d)" % normal_clases)
	# V2.2: 13 de V2-4 + las 4 armas iniciales de los personajes nuevos (y las que traiga el botín).
	if DatosArmas.ARMAS.size() < 17:
		fallos.append("hay %d armas, se esperaban al menos 17" % DatosArmas.ARMAS.size())
	for id: StringName in DatosArmas.ARMAS:
		if not DatosArmas.desbloqueada(Guardado.historia, id):
			fallos.append("arma %s bloqueada" % id)
	for id: StringName in DatosArmas.HABILIDADES:
		if not DatosArmas.desbloqueada(Guardado.historia, id):
			fallos.append("habilidad %s bloqueada" % id)
	for id: StringName in DatosSkins.SKINS:
		if not DatosSkins.desbloqueada(Guardado.historia, Juego.meta, id):
			fallos.append("skin %s bloqueada" % id)
	for id: StringName in DatosContratos.CONTRATOS:
		if not Contratos.desbloqueado(Guardado.historia, id):
			fallos.append("contrato %s bloqueado" % id)
	if DatosHub.abiertas(Guardado.historia, Juego.meta).size() != DatosHub.ORDEN.size():
		fallos.append("el Sótano no está abierto entero")
	if not DatosMeta.sobrecarga_disponible():
		fallos.append("Sobrecarga no disponible")
	for id: StringName in DatosExploits.CATALOGO:
		var esperado: int = DatosCodigos.NIVEL_EXPLOITS if DatosExploits.permitido(id, &"daemonista") else 0
		if int(p["exploits"].get(id, 0)) != esperado:
			fallos.append("exploit %s: %d" % [id, int(p["exploits"].get(id, 0))])
	if p["artefactos"].size() != DatosArtefactos.CATALOGO.size():
		fallos.append("artefactos %d" % p["artefactos"].size())
	if StringName(p["arma_rareza"]) != DatosRarezasArma.LEGENDARIA or String(p["arma_legendario"]).is_empty() or p["arma_modulos"].is_empty():
		fallos.append("el arma no es legendaria con módulos")
	if not StringName(p["arma_legendario"]) in DatosRarezasArma.legendarios_para(StringName(p["arma"])):
		fallos.append("legendario incompatible con el arma")
	if int(p["llaves"]) != DatosSecretos.LLAVES_MAX or int(p["bits"]) < DatosCodigos.BITS or int(p["datos"]) < DatosCodigos.DATOS:
		fallos.append("llaves o moneda")
	if DatosMeta.gastado(p["meta_nodos"]) != DatosMeta.coste_total():
		fallos.append("árbol de PARCHE incompleto")
	var activas: int = flujo.sala.jugador.gestor.sinergias.activas.size()
	if activas != DatosSinergias.COMBOS.size():
		fallos.append("sinergias activas %d/%d" % [activas, DatosSinergias.COMBOS.size()])
	if normal_armas < 1:
		fallos.append("sin arma base")
	flujo._finalizar(false)
	flujo.free()
	# Todos los legendarios se pueden llevar (distintas semillas y armas).
	var vistos: Dictionary = {}
	for semilla: int in range(40):
		for clase: StringName in DatosClases.ORDEN:
			Juego.partida = Juego.datos_iniciales(clase, semilla)
			var armas: Array = DatosArmas.POR_CLASE[clase]["armas"]
			Juego.partida["arma"] = String(armas[semilla % armas.size()])
			ModoPrueba.aplicar(clase)
			vistos[Juego.partida["arma_legendario"]] = true
	if vistos.size() != DatosRarezasArma.LEGENDARIOS.size():
		fallos.append("legendarios vistos %d/6" % vistos.size())
	if DatosArmas.desbloqueada(Guardado.historia, &"consola") and Juego.prueba:
		fallos.append("la capa sigue abierta")
	_fin(previo)
	return "; ".join(fallos)


func test_guardado_normal_intacto(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Juego.meta["datos"] = 123
	Juego.meta["victorias"] = 1
	Guardado.historia["logros"] = ["a"]
	Guardado.historia["contadores"] = {"bajas": 7}
	ModoPrueba.intentar("juanjose", RUTA, true)
	Guardado.historia.erase(DatosCodigos.CLAVE_PENDIENTE)
	var meta_antes: String = EscenarioGuardado.texto(Juego.meta)
	var historia_antes: String = EscenarioGuardado.texto(Guardado.historia)
	Guardado.historia[DatosCodigos.CLAVE_PENDIENTE] = true
	var flujo: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
	flujo.empezar(&"rootkit", 31, false)
	# Mutaciones de la partida de prueba (en memoria) y guardado a mitad: el disco sigue limpio.
	Juego.meta["datos"] = 99999
	Juego.meta["partidas"] = 55
	Guardado.historia["logros"].append("intruso")
	Guardado.historia["contadores"]["bajas"] = 9999
	Guardado.guardar_meta(RUTA)
	flujo.marcar_punto_control()
	flujo.guardar_si_estable()
	Guardado.guardar_partida(Juego.partida, RUTA)
	var disco: Dictionary = Guardado.leer(RUTA)
	if EscenarioGuardado.texto(disco["meta"]) != meta_antes:
		fallos.append("la meta del disco cambió a mitad de la partida de prueba")
	if EscenarioGuardado.texto(disco["historia"]) != historia_antes:
		fallos.append("la historia del disco cambió a mitad de la partida de prueba")
	# V2.3 (B-054): la partida de prueba va a su archivo aparte; el hueco de la campaña no la recibe.
	if disco["partida"] != null:
		fallos.append("la partida de prueba se escribió en el hueco de la campaña")
	var de_prueba: Variant = Guardado.partida_prueba(RUTA)
	if not de_prueba is Dictionary or not bool((de_prueba as Dictionary).get("modo_prueba", false)):
		fallos.append("la partida de prueba no quedó en su archivo (marcada modo_prueba)")
	# Continuar: sigue siendo de prueba y no filtra.
	EscenarioGuardado.reiniciar(RUTA)
	var guardada: Variant = Guardado.partida_prueba(RUTA)
	flujo.free()
	Juego.prueba = false
	if guardada is Dictionary:
		var cont: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
		cont.continuar(guardada)
		if not cont.prueba or not Juego.prueba:
			fallos.append("al continuar dejó de ser de prueba")
		Juego.meta["datos"] = 4242
		cont._finalizar(true)
		cont.free()
	else:
		fallos.append("no había partida guardada para continuar")
	if EscenarioGuardado.texto(Juego.meta) != meta_antes:
		fallos.append("meta en memoria distinta tras acabar")
	if EscenarioGuardado.texto(Guardado.historia) != historia_antes:
		fallos.append("historia en memoria distinta tras acabar")
	var final_disco: Dictionary = Guardado.leer(RUTA)
	if EscenarioGuardado.texto(final_disco["meta"]) != meta_antes or EscenarioGuardado.texto(final_disco["historia"]) != historia_antes:
		fallos.append("el disco cambió tras acabar")
	if final_disco["partida"] != null or Guardado.partida_prueba(RUTA) != null:
		fallos.append("quedó partida guardada de prueba tras acabar")
	_fin(previo)
	return "; ".join(fallos)


## Revisión interna V2.1 (P2): borrar el progreso desde la pausa de una partida de prueba no se deshace al guardar ni al acabar.
func test_borrar_progreso_en_prueba_no_se_deshace(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	Juego.meta["datos"] = 123
	Guardado.historia["logros"] = ["a"]
	ModoPrueba.intentar("juanjose", RUTA, true)
	var flujo: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
	flujo.empezar(&"rootkit", 33, false)
	if Guardado.borrar_progreso(RUTA) != OK:
		fallos.append("no se pudo borrar el progreso")
	Guardado.guardar_partida(Juego.partida, RUTA)
	var disco: Dictionary = Guardado.leer(RUTA)
	if int(disco["meta"].get("datos", 0)) == 123 or not (disco["historia"].get("logros", []) as Array).is_empty():
		fallos.append("el progreso borrado volvió al disco al guardar")
	flujo.historia = Guardado.historia
	flujo._finalizar(true)
	flujo.free()
	if int(Juego.meta.get("datos", 0)) == 123 or not (Guardado.historia.get("logros", []) as Array).is_empty():
		fallos.append("el progreso borrado volvió a la memoria al acabar")
	if Juego.prueba:
		fallos.append("la capa quedó abierta")
	_fin(previo)
	return "; ".join(fallos)


## Revisión interna V2.1 (P3): continuar una partida de prueba guardada no gasta un código nuevo.
func test_continuar_prueba_no_gasta_otro_codigo(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	ModoPrueba.intentar("juanjose", RUTA, true)
	var flujo: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
	flujo.empezar(&"rootkit", 35, false)
	if ModoPrueba.pendiente():
		fallos.append("el código no se gastó al entrar en la primera sala")
	flujo.marcar_punto_control()
	Guardado.guardar_partida(Juego.partida, RUTA)
	EscenarioGuardado.reiniciar(RUTA)
	var guardada: Variant = Guardado.partida_prueba(RUTA)
	flujo.free()
	Juego.prueba = false
	if ModoPrueba.intentar("juanjose", RUTA, true) != &"ok":
		fallos.append("no aceptó un código nuevo")
	if guardada is Dictionary:
		var cont: Partida = _partida(arbol, DatosArcade.HISTORIA, true)
		cont.continuar(guardada)
		if not cont.prueba:
			fallos.append("al continuar dejó de ser de prueba")
		cont._finalizar(true)
		cont.free()
	else:
		fallos.append("no había partida guardada para continuar")
	if not ModoPrueba.pendiente():
		fallos.append("continuar la partida de prueba gastó el código nuevo")
	_fin(previo)
	return "; ".join(fallos)


func test_abandonar_antes_de_sala_conserva_el_codigo(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	ModoPrueba.intentar("juanjose", RUTA, false)
	var flujo: Partida = _partida(arbol)
	flujo.empezar(&"rootkit", 41, true)
	var activa: bool = Juego.prueba
	flujo.free()
	var fallo: String = ""
	if not activa:
		fallo = "el hub no es de prueba"
	elif Juego.prueba:
		fallo = "la capa sigue abierta tras abandonar"
	elif not ModoPrueba.pendiente():
		fallo = "el código se gastó sin entrar en una sala"
	_fin(previo)
	return fallo


func test_arcade_no_registra_records(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallos: PackedStringArray = []
	ModoPrueba.intentar("juanjose", RUTA, false)
	var records_antes: String = EscenarioGuardado.texto(Juego.meta.get("records_arcade", {}))
	var flujo: Partida = _partida(arbol, DatosArcade.INFINITO)
	var resumenes: Array[Dictionary] = []
	flujo.terminada.connect(func(_v: bool, r: Dictionary) -> void: resumenes.append(r))
	flujo.empezar(&"rootkit", 51, false)
	if flujo.modo.estructura() != &"arena":
		fallos.append("no es el Infinito")
	if RecordsArcade.registrar(Juego.meta, DatosArcade.INFINITO, {"puntos": 5, "oleada": 3}) != 0:
		fallos.append("registrar devolvió puesto en prueba")
	flujo._finalizar(false)
	flujo.free()
	var resumen: Dictionary = resumenes[0] if not resumenes.is_empty() else {}
	if not resumen.get("prueba", false) or int(resumen.get("puesto", 1)) != 0:
		fallos.append("el resumen no marca prueba/puesto 0")
	if EscenarioGuardado.texto(Juego.meta.get("records_arcade", {})) != records_antes:
		fallos.append("cambiaron los récords")
	_fin(previo)
	return "; ".join(fallos)


func test_hud_muestra_modo_prueba(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	ModoPrueba.intentar("juanjose", RUTA, false)
	var flujo: Partida = _partida(arbol)
	flujo.empezar(&"rootkit", 61, false)
	var hud: Hud = Hud.new()
	hud.sala = flujo.sala
	hud.flujo = flujo
	arbol.root.add_child(hud)
	await arbol.process_frame
	await arbol.process_frame
	var fallo: String = ""
	if hud._prueba == null or hud._prueba.text != TranslationServer.translate("HUD_MODO_PRUEBA"):
		fallo = "la HUD no muestra MODO PRUEBA"
	elif hud._prueba.text.is_empty():
		fallo = "texto vacío"
	else:
		var rect: Rect2 = hud._prueba.get_global_rect()
		var choca: bool = false
		for etiqueta: Label in [hud._ubicacion, hud._oleada, hud._premio, hud._reto]:
			if is_instance_valid(etiqueta) and not etiqueta.text.is_empty() and etiqueta.get_global_rect().intersects(rect):
				choca = true
		if choca:
			fallo = "MODO PRUEBA se pisa con la ubicación"
	hud.free()
	flujo._finalizar(false)
	flujo.free()
	var normal: Partida = _partida(arbol)
	normal.empezar(&"rootkit", 62, false)
	var hud2: Hud = Hud.new()
	hud2.sala = normal.sala
	hud2.flujo = normal
	arbol.root.add_child(hud2)
	await arbol.process_frame
	if fallo.is_empty() and hud2._prueba != null:
		fallo = "una partida normal muestra MODO PRUEBA"
	hud2.free()
	normal.free()
	_fin(previo)
	return fallo


func test_teclado_en_pantalla(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var teclado: TecladoPantalla = TecladoPantalla.new()
	arbol.root.add_child(teclado)
	await arbol.process_frame
	var enviados: Array[String] = []
	teclado.enviado.connect(func(t: String) -> void: enviados.append(t))
	var fallo: String = ""
	if teclado.botones.size() != 36:
		fallo = "teclas: %d" % teclado.botones.size()
	for letra: String in "juanjose":
		(teclado.botones[letra] as Button).pressed.emit()
	if fallo.is_empty() and teclado.texto != "juanjose":
		fallo = "escribió '%s'" % teclado.texto
	# Mando simulado: cuadrado borra, Start envía (con el foco dentro del teclado).
	teclado.foco_inicial()
	var cuadrado: InputEventJoypadButton = InputEventJoypadButton.new()
	cuadrado.button_index = JOY_BUTTON_X
	cuadrado.pressed = true
	teclado._input(cuadrado)
	if fallo.is_empty() and teclado.texto != "juanjos":
		fallo = "cuadrado no borró ('%s')" % teclado.texto
	teclado.escribir("e")
	var inicio: InputEventJoypadButton = InputEventJoypadButton.new()
	inicio.button_index = JOY_BUTTON_START
	inicio.pressed = true
	teclado._input(inicio)
	if fallo.is_empty() and (enviados.size() != 1 or enviados[0] != "juanjose"):
		fallo = "Start no envió el código"
	# Cruz sobre una tecla con el foco: el sistema de foco pulsa el botón.
	teclado.poner_texto("")
	teclado.foco_inicial()
	var cruz: InputEventJoypadButton = InputEventJoypadButton.new()
	cruz.button_index = JOY_BUTTON_A
	cruz.pressed = true
	arbol.root.push_input(cruz)
	await arbol.process_frame
	cruz = cruz.duplicate()
	cruz.pressed = false
	arbol.root.push_input(cruz)
	await arbol.process_frame
	if fallo.is_empty() and teclado.texto != "a":
		fallo = "cruz no escribió con el foco ('%s')" % teclado.texto
	if fallo.is_empty() and ModoPrueba.intentar(enviados[0], RUTA, false) != &"ok":
		fallo = "el código del teclado no se aceptó"
	teclado.free()
	_fin(previo)
	return fallo


func test_cinematica_segura_y_saltable(arbol: SceneTree) -> String:
	var previo: Dictionary = _inicio()
	var fallo: String = ""
	# V2.2: la animación nueva dura 4,5-5,5 s (ver test_codigo_vivo).
	if DatosCodigos.CINE_DURACION < 4.5 or DatosCodigos.CINE_DURACION > 5.5:
		fallo = "duración fuera de 4,5-5,5 s"
	# Headless: no construye nada y termina sola.
	var vacia: CineRoot = CineRoot.reproducir(arbol.root)
	var fin: Array[bool] = []
	vacia.terminada.connect(func(s: bool) -> void: fin.append(s))
	await arbol.process_frame
	await arbol.process_frame
	if fallo.is_empty() and (fin.size() != 1 or fin[0]):
		fallo = "en headless no terminó sola"
	# Construida: recorre la línea de tiempo entera.
	var cine: CineRoot = CineRoot.new()
	cine.construir = true
	arbol.root.add_child(cine)
	var cierres: Array[bool] = []
	cine.terminada.connect(func(s: bool) -> void: cierres.append(s))
	var pasos: int = 0
	while not cine.acabada and pasos < 2000:
		cine.avanzar(1.0 / 60.0)
		pasos += 1
	if fallo.is_empty() and (cierres.size() != 1 or cierres[0] or cine.absorbidos < 20):
		fallo = "la cinemática no acabó bien (absorbidos %d)" % cine.absorbidos
	# Saltarla: no antes de la gracia, sí después con aceptar.
	var saltable: CineRoot = CineRoot.new()
	saltable.construir = true
	arbol.root.add_child(saltable)
	var saltos: Array[bool] = []
	saltable.terminada.connect(func(s: bool) -> void: saltos.append(s))
	var aceptar: InputEventAction = InputEventAction.new()
	aceptar.action = &"ui_accept"
	aceptar.pressed = true
	saltable._input(aceptar)
	if fallo.is_empty() and not saltos.is_empty():
		fallo = "se saltó antes de la gracia"
	saltable.avanzar(CineRoot.GRACIA + 0.1)
	saltable._input(aceptar)
	if fallo.is_empty() and (saltos.size() != 1 or not saltos[0]):
		fallo = "no se pudo saltar"
	await arbol.process_frame
	_fin(previo)
	return fallo
