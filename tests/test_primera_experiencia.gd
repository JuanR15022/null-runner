extends RefCounted

## Fase 7B, primera experiencia: desde el menú de un guardado nuevo hasta estar peleando (primer enemigo en la sala)
## en ≤ 30 s. Se juega la pantalla de verdad (sin ventana): "Nueva partida", la intro saltada manteniendo E, el
## Sótano andando hasta el portal (el bot camina por la navegación de la sala), el selector de clase, arma y habilidad
## aceptando lo que viene marcado, la sala de entrada con sus carteles y la puerta. Al tiempo simulado se le suma el
## de una persona que juega por primera vez (reacción y lectura, constantes de abajo). El arranque del motor se mide
## aparte (docs/PLAYTEST.md).

## Segundos de una persona en cada decisión de menú (leer y pulsar) y en reaccionar al aviso de saltar la intro.
const DECISION: float = 1.5
const REACCION: float = 1.0
## Segundos leyendo los carteles de controles de la primera sala.
const CARTELES: float = 3.0
const OBJETIVO: float = DatosBalance.PRIMERA_PELEA
const FOTOGRAMAS_MAX: int = 60 * 60


func test_de_abrir_a_pelear_en_30_segundos(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.estado_limpio()
	var pantalla: PantallaPrincipal = PantallaPrincipal.new()
	pantalla.persistir = false
	arbol.root.add_child(pantalla)
	var tramos: Dictionary = {}
	var motivo: String = await _recorrer(pantalla, arbol, tramos)
	Input.action_release("interactuar")
	arbol.paused = false
	pantalla.free()
	EscenarioGuardado.restaurar_estado(estado)
	var simulado: float = 0.0
	for clave: String in tramos:
		simulado += float(tramos[clave])
	var humano: float = REACCION + DECISION * 4 + CARTELES
	var total: float = simulado + humano
	print("Primera experiencia: %.1f s (juego %.1f s %s + persona %.1f s)" % [total, simulado, JSON.stringify(tramos), humano])
	if motivo != "":
		return motivo
	return "" if total <= OBJETIVO else "De abrir a pelear tarda %.1f s (objetivo %.0f s)" % [total, OBJETIVO]


## "Una más": tras morir, de la pantalla de muerte a tener el control otra vez en el Sótano (con la partida nueva
## preparada) en < 3 s, contando una decisión de la persona (pulsar "Volver al Sótano").
func test_reinicio_tras_morir_en_menos_de_3_segundos(arbol: SceneTree) -> String:
	var estado: Dictionary = EscenarioGuardado.copiar_estado()
	EscenarioGuardado.estado_limpio()
	var pantalla: PantallaPrincipal = PantallaPrincipal.new()
	pantalla.persistir = false
	arbol.root.add_child(pantalla)
	var motivo: String = await _recorrer(pantalla, arbol, {})
	var reinicio: float = -1.0
	if motivo == "":
		var salud: Salud = pantalla.flujo.sala.jugador.salud
		salud.invulnerabilidad = 0.0
		salud.recibir(Golpe.new(salud.maxima() * 10.0))
		var muerte: float = await _esperar(arbol, func() -> bool: return _boton_texto(pantalla, pantalla.tr("VOLVER_HUB")) != null)
		var volver: Button = _boton_texto(pantalla, pantalla.tr("VOLVER_HUB"))
		if muerte < 0.0 or volver == null:
			motivo = "No salió la pantalla de muerte con el botón de volver al Sótano"
		else:
			volver.pressed.emit()
			var hub: float = await _esperar(arbol, func() -> bool: return is_instance_valid(pantalla.flujo) and pantalla.flujo.hub and is_instance_valid(pantalla.flujo.sala) and not arbol.paused and not pantalla.flujo.acabada)
			reinicio = muerte + hub + DECISION if hub >= 0.0 else -1.0
			if hub < 0.0:
				motivo = "Volver al Sótano no dejó una partida nueva con el control"
	arbol.paused = false
	pantalla.free()
	EscenarioGuardado.restaurar_estado(estado)
	print("Reinicio tras morir: %.1f s (con %.1f s de decisión)" % [reinicio, DECISION])
	if motivo != "":
		return motivo
	return "" if reinicio < DatosBalance.REINICIO_MAXIMO else "Reiniciar tras morir tarda %.1f s" % reinicio


func _boton_texto(pantalla: PantallaPrincipal, texto: String) -> Button:
	for boton: Node in pantalla.find_children("*", "Button", true, false):
		if (boton as Button).text == texto and (boton as Button).is_visible_in_tree():
			return boton as Button
	return null


## Avanza fotogramas hasta que `condicion` se cumpla; devuelve los segundos simulados o -1 si no llegó.
func _esperar(arbol: SceneTree, condicion: Callable) -> float:
	var segundos: float = 0.0
	for _paso: int in range(FOTOGRAMAS_MAX):
		if condicion.call():
			return segundos
		await arbol.process_frame
		segundos += 1.0 / 60.0
	return -1.0


func _boton_con_foco(pantalla: PantallaPrincipal) -> Button:
	return pantalla.get_viewport().gui_get_focus_owner() as Button


## El bot de la navegación toma el mando del jugador en la sala actual y va a la puerta que elija la política.
func _andar_a_la_puerta(pantalla: PantallaPrincipal) -> void:
	var control: ControlBot = ControlBot.new()
	control.navegacion = pantalla.flujo.sala.navegacion
	control.habilidad = 1.0
	control.planificador = pantalla.flujo.tarea_bot
	pantalla.flujo.sala.control = control
	pantalla.flujo.sala.jugador.control = control


func _recorrer(pantalla: PantallaPrincipal, arbol: SceneTree, tramos: Dictionary) -> String:
	var nueva: Button = null
	for boton: Node in pantalla.find_children("*", "Button", true, false):
		if (boton as Button).text == pantalla.tr("MENU_JUGAR"):
			nueva = boton
	if nueva == null:
		return "No está el botón de nueva partida en el menú"
	nueva.pressed.emit()
	# Intro (primera vez): se mantiene E hasta que se salta.
	Input.action_press("interactuar")
	var intro: float = await _esperar(arbol, func() -> bool: return is_instance_valid(pantalla.flujo) and pantalla.flujo.hub and is_instance_valid(pantalla.flujo.sala))
	Input.action_release("interactuar")
	if intro < 0.0:
		return "La intro no se pudo saltar o no se llegó al Sótano"
	tramos["intro_saltada"] = intro
	# Sótano: andar hasta el portal; al usarlo se abre el selector.
	await arbol.process_frame
	_andar_a_la_puerta(pantalla)
	var portal: float = await _esperar(arbol, func() -> bool: return _boton_con_foco(pantalla) != null and arbol.paused)
	if portal < 0.0:
		return "No se llegó al portal del Sótano"
	tramos["sotano_al_portal"] = portal
	# Selector: clase, arma y habilidad con lo que viene marcado.
	for pantalla_selector: int in range(3):
		var boton: Button = _boton_con_foco(pantalla)
		if boton == null:
			return "El selector no tiene un botón marcado (paso %d)" % pantalla_selector
		boton.pressed.emit()
		await arbol.process_frame
	var entrada: float = await _esperar(arbol, func() -> bool: return is_instance_valid(pantalla.flujo) and not pantalla.flujo.hub and is_instance_valid(pantalla.flujo.sala) and not arbol.paused)
	if entrada < 0.0:
		return "El selector no empezó la partida"
	tramos["selector_a_sala"] = entrada
	# Primera sala (entrada con carteles): a la puerta y a la primera sala de combate hasta ver un enemigo.
	_andar_a_la_puerta(pantalla)
	var anterior: int = pantalla.flujo.sala.get_instance_id()
	var cruzar: float = await _esperar(arbol, func() -> bool: return is_instance_valid(pantalla.flujo.sala) and pantalla.flujo.sala.get_instance_id() != anterior)
	if cruzar < 0.0:
		return "No se salió de la primera sala"
	tramos["primera_sala_a_puerta"] = cruzar
	var pelea: float = await _esperar(arbol, func() -> bool: return arbol.get_node_count_in_group(DatosCombate.GRUPO_ENEMIGOS) > 0)
	if pelea < 0.0:
		return "No apareció ningún enemigo en la primera sala de combate"
	tramos["hasta_el_primer_enemigo"] = pelea
	return ""
