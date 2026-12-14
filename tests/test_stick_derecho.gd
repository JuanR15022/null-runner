extends RefCounted

## V2.1 · stick derecho: apunta (puntería, zona muerta, ayuda suave, retícula), todas las armas y habilidades dirigidas lo
## obedecen, se remapea, tiene glifo de PlayStation/Xbox y desplaza las listas de los menús.

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")
const DIRECCIONES: Array[Vector2] = [Vector2(0, -1), Vector2(-0.8, 0.6), Vector2(-1, 0), Vector2(0.6, 0.8)]
const ARCHIVOS_MENUS: Array[String] = ["res://src/ui/opciones.gd", "res://src/ui/paneles_hub.gd", "res://src/ui/pausa.gd",
	"res://src/ui/tienda.gd", "res://src/ui/panel_arcade.gd"]


func _snapshot() -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "mando_activo": ControlHumano.mando_activo,
		"dispositivo": ControlHumano.dispositivo_mando, "tipo_mando": ControlHumano.tipo_mando}


func _restaurar(previo: Dictionary) -> void:
	_soltar()
	Ajustes.persistir = false
	Ajustes.valores = (previo["valores"] as Dictionary).duplicate(true)
	Ajustes.aplicar_teclas()
	Ajustes.aplicar(false)
	Ajustes.persistir = bool(previo["persistir"])
	ControlHumano.fijar_dispositivo(bool(previo["mando_activo"]), int(previo["dispositivo"]), StringName(previo["tipo_mando"]))
	ControlHumano.valores_eje.clear()


func _eje(ctrl: ControlHumano, eje: JoyAxis, valor: float) -> void:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = eje
	ev.axis_value = valor
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	if ctrl != null:
		ctrl.recibir_evento(ev)
	else:
		ControlHumano.detectar(ev)


## Inclina el stick derecho hacia `dir` (módulo `fuerza`).
func _stick(ctrl: ControlHumano, dir: Vector2, fuerza: float = 0.9) -> void:
	_eje(ctrl, JOY_AXIS_RIGHT_X, dir.x * fuerza)
	_eje(ctrl, JOY_AXIS_RIGHT_Y, dir.y * fuerza)


func _soltar() -> void:
	for eje: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		_eje(null, eje, 0.0)


func _actor(arbol: SceneTree) -> CharacterBody2D:
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	return actor


func _cerca(a: Vector2, b: Vector2, tolerancia: float = 0.05) -> bool:
	return a.distance_to(b) <= tolerancia


func _escena(arbol: SceneTree, arma: StringName, habilidad: StringName = &"") -> Node2D:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, arma, habilidad)
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	return escena


func _distancia(arma: StringName) -> float:
	match DatosArmas.ARMAS[arma]["modo"]:
		&"cuerpo":
			return float(DatosArmas.ARMAS[arma]["alcance"]) * 0.6
		&"cuchilla":
			return 30.0
	return 40.0


# --- Puntería, zona muerta, stick suelto y ayuda suave ---

func test_stick_derecho_fija_la_punteria(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	Ajustes.aplicar_teclas()
	var actor: CharacterBody2D = _actor(arbol)
	var ctrl: ControlHumano = ControlHumano.new()
	var fallo: String = ""
	# Se mueve a la derecha y se apunta hacia arriba: manda el stick derecho.
	_eje(ctrl, JOY_AXIS_LEFT_X, 1.0)
	_stick(ctrl, Vector2.UP)
	ctrl.leer(actor)
	if not ctrl.apuntando_stick or not _cerca(ctrl.punteria, Vector2.UP):
		fallo = "El stick derecho no fijó la puntería hacia arriba (%s)" % str(ctrl.punteria)
	elif ctrl.movimiento.x < 0.5:
		fallo = "Apuntar con el stick derecho no debe anular el movimiento"
	if fallo.is_empty():
		for dir: Vector2 in DIRECCIONES:
			_stick(ctrl, dir.normalized())
			ctrl.leer(actor)
			if not _cerca(ctrl.punteria, dir.normalized(), 0.02):
				fallo = "Puntería %s en vez de %s" % [str(ctrl.punteria), str(dir.normalized())]
				break
	actor.free()
	_restaurar(previo)
	return fallo


func test_zona_muerta_del_stick_derecho_configurable(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	var actor: CharacterBody2D = _actor(arbol)
	var ctrl: ControlHumano = ControlHumano.new()
	var fallo: String = ""
	for caso: Array in [[0.5, 0.4, false], [0.5, 0.8, true], [0.1, 0.2, true], [0.3, 0.2, false]]:
		Ajustes.valores["zona_muerta_der"] = float(caso[0])
		Ajustes.aplicar(false)
		_eje(ctrl, JOY_AXIS_LEFT_X, 0.0)
		_stick(ctrl, Vector2.LEFT, float(caso[1]))
		ctrl.leer(actor)
		if ctrl.apuntando_stick != bool(caso[2]):
			fallo = "Zona muerta %.2f con el stick a %.2f: apuntando debía ser %s" % [float(caso[0]), float(caso[1]), str(caso[2])]
			break
	# El ajuste está en Opciones (deslizador y casilla de la ayuda suave).
	var codigo: String = FileAccess.get_file_as_string("res://src/ui/opciones.gd")
	if fallo.is_empty() and (not codigo.contains('"zona_muerta_der"') or not codigo.contains('"ayuda_apuntado"')):
		fallo = "Opciones no ofrece la zona muerta del stick derecho y la ayuda de apuntado"
	actor.free()
	_restaurar(previo)
	return fallo


func test_stick_suelto_apunta_como_hoy(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = true
	Ajustes.valores["zona_muerta_der"] = 0.25
	Ajustes.aplicar(false)
	var escena: Node2D = _escena(arbol, &"pistola")
	var actor: Jugador = escena.jugador
	var ctrl: ControlHumano = ControlHumano.new()
	var fallo: String = ""
	# Sin stick derecho: hacia donde se mueve el personaje.
	_eje(ctrl, JOY_AXIS_LEFT_X, -1.0)
	ctrl.leer(actor)
	if ctrl.apuntando_stick or not _cerca(ctrl.punteria, Vector2.LEFT):
		fallo = "Stick suelto: debía apuntar hacia el movimiento (%s)" % str(ctrl.punteria)
	# Con el auto-apuntado, al enemigo más cercano.
	_eje(ctrl, JOY_AXIS_LEFT_X, 0.0)
	if fallo.is_empty():
		Ajustes.valores["auto_apuntado"] = true
		escena.blanco(Vector2(0, -90))
		ctrl.leer(actor)
		if not _cerca(ctrl.punteria, Vector2.UP):
			fallo = "Stick suelto con auto-apuntado: debía apuntar al enemigo (%s)" % str(ctrl.punteria)
	escena.free()
	_restaurar(previo)
	return fallo


func test_ayuda_de_apuntado_suave(arbol: SceneTree) -> String:
	var origen: Vector2 = Vector2.ZERO
	var objetivo: Vector2 = Vector2.from_angle(deg_to_rad(8.0)) * 150.0
	var d: float = ControlHumano.desfase_ayuda_suave(origen, Vector2.RIGHT, [objetivo])
	if d <= 0.0 or d >= deg_to_rad(8.0):
		return "La ayuda debe girar hacia el enemigo sin pasarse (%.4f rad)" % d
	var fuera_cono: float = ControlHumano.desfase_ayuda_suave(origen, Vector2.RIGHT, [Vector2.from_angle(deg_to_rad(DatosControles.AYUDA_SUAVE_CONO + 6.0)) * 150.0])
	var lejos: float = ControlHumano.desfase_ayuda_suave(origen, Vector2.RIGHT, [Vector2.from_angle(deg_to_rad(3.0)) * (DatosControles.AYUDA_SUAVE_ALCANCE + 50.0)])
	var borde: float = ControlHumano.desfase_ayuda_suave(origen, Vector2.RIGHT, [Vector2.from_angle(deg_to_rad(DatosControles.AYUDA_SUAVE_CONO - 0.01)) * 150.0])
	var centro: float = ControlHumano.desfase_ayuda_suave(origen, Vector2.RIGHT, [Vector2.RIGHT * 150.0])
	if fuera_cono != 0.0 or lejos != 0.0 or centro != 0.0 or absf(borde) > 0.01:
		return "La ayuda solo actúa dentro del cono y del alcance y sin saltos (%f %f %f %f)" % [fuera_cono, lejos, borde, centro]
	var negativo: float = ControlHumano.desfase_ayuda_suave(origen, Vector2.RIGHT, [Vector2.from_angle(deg_to_rad(-8.0)) * 150.0])
	if not is_equal_approx(negativo, -d):
		return "La ayuda debe ser simétrica"
	# Con el control: encendida se acerca poco a poco al enemigo; apagada deja la dirección del stick.
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	var escena: Node2D = _escena(arbol, &"pistola")
	var actor: Jugador = escena.jugador
	escena.blanco(objetivo)
	var ctrl: ControlHumano = ControlHumano.new()
	_stick(ctrl, Vector2.RIGHT)
	Ajustes.valores["ayuda_apuntado"] = false
	ctrl.leer(actor)
	var apagada: bool = _cerca(ctrl.punteria, Vector2.RIGHT, 0.001)
	Ajustes.valores["ayuda_apuntado"] = true
	ctrl.leer(actor)
	var primer_paso: float = absf(ctrl.punteria.angle())
	for _i: int in range(90):
		ctrl.leer(actor)
	var final: float = ctrl.punteria.angle()
	var fallo: String = ""
	if not apagada:
		fallo = "Con la ayuda apagada la puntería debe ser la del stick"
	elif primer_paso >= final or final <= 0.0 or final >= deg_to_rad(8.0):
		fallo = "La ayuda debe acercarse poco a poco al enemigo (%.4f -> %.4f rad)" % [primer_paso, final]
	# Al soltar el stick el giro se olvida.
	if fallo.is_empty():
		_stick(ctrl, Vector2.ZERO)
		Ajustes.valores["auto_apuntado"] = false
		ctrl.leer(actor)
		_stick(ctrl, Vector2.RIGHT)
		Ajustes.valores["ayuda_apuntado"] = false
		ctrl.leer(actor)
		if not _cerca(ctrl.punteria, Vector2.RIGHT, 0.001):
			fallo = "Apagar la ayuda debe devolver la dirección exacta del stick"
	escena.free()
	_restaurar(previo)
	return fallo


# --- Todas las armas y habilidades ---

## Pone el arma con su rareza/legendario sin la regla de módulos (como test_armas_rareza).
func _equipar_legendario(jugador: Jugador, legendario: String) -> void:
	jugador.firmware.equipar({"base": String(jugador.arma), "rareza": "legendaria"})
	jugador.firmware.arma["modulos"] = []
	jugador.firmware.arma["legendario"] = legendario
	jugador.firmware._actualizar_polaridad()


## Ataca con el stick inclinado hacia `dir` (control humano real) y dice si el blanco puesto en esa dirección recibió daño.
func _golpea_en_direccion(arbol: SceneTree, arma: StringName, dir: Vector2, legendario: String) -> bool:
	var escena: Node2D = _escena(arbol, arma)
	var jugador: Jugador = escena.jugador
	if legendario != "":
		_equipar_legendario(jugador, legendario)
	var ctrl: ControlHumano = ControlHumano.new()
	jugador.control = ctrl
	var blanco: Enemigo = escena.blanco(dir * _distancia(arma))
	_stick(ctrl, dir)
	ctrl.leer(jugador)
	jugador.frente = ctrl.punteria
	jugador._ataque.ejecutar(jugador)
	await escena.esperar(arbol, 30)
	var dio: bool = escena.perdido(blanco) > 0.0
	_soltar()
	escena.free()
	return dio


func test_cada_arma_ataca_hacia_donde_apunta_el_stick(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	var fallos: PackedStringArray = []
	var total: int = 0
	for arma: StringName in DatosArmas.ARMAS:
		for dir: Vector2 in DIRECCIONES:
			total += 1
			if not await _golpea_en_direccion(arbol, arma, dir.normalized(), ""):
				fallos.append("%s hacia %s" % [arma, str(dir)])
	if total != DatosArmas.ARMAS.size() * DIRECCIONES.size() or DatosArmas.ARMAS.size() < 17:
		fallos.append("se esperaban al menos 17 armas (V2.2)")
	_restaurar(previo)
	return "; ".join(fallos)


func test_armas_legendarias_ataque_hacia_el_stick(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	var fallos: PackedStringArray = []
	for arma: StringName in DatosArmas.ARMAS:
		for legendario: StringName in DatosRarezasArma.LEGENDARIOS:
			var modos: Array = DatosRarezasArma.LEGENDARIOS[legendario]["modos"]
			if not modos.is_empty() and not DatosArmas.ARMAS[arma]["modo"] in modos:
				continue
			if not await _golpea_en_direccion(arbol, arma, Vector2(-0.6, -0.8), String(legendario)):
				fallos.append("%s con %s" % [arma, legendario])
	_restaurar(previo)
	return "; ".join(fallos)


## Dirección media (respecto al jugador) de lo que creó la habilidad: nodos nuevos más lo que se movió el jugador.
func _rumbo_de(escena: Node2D, antes: Array[Node], origen: Vector2) -> Vector2:
	var suma: Vector2 = escena.jugador.global_position - origen
	for nodo: Node in escena.get_children():
		if nodo in antes or nodo == escena.jugador or not nodo is Node2D:
			continue
		var d: Vector2 = (nodo as Node2D).global_position - origen
		if d.length() > 1.0 and d.length() < 400.0:
			suma += d
	return suma.normalized() if suma.length() > 0.5 else Vector2.ZERO


## Habilidades que dependen de hacia dónde se apunta (las demás no: Grito de guerra, Torreta, Camuflaje y Tono 2600).
const DIRIGIDAS: Array[StringName] = [&"embestida", &"muro_hielo", &"fork", &"ssh", &"senuelo", &"cadena_minas", &"cron",
	&"sudo_kill", &"ruido_blanco"]


func test_cada_habilidad_dirigida_sigue_al_stick(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	var fallos: PackedStringArray = []
	var vistas: int = 0
	for habilidad: StringName in DatosArmas.HABILIDADES:
		if not habilidad in DIRIGIDAS:
			continue
		for dir: Vector2 in [Vector2(0, -1), Vector2(-0.8, 0.6)]:
			vistas += 1
			var clase: StringName = DatosArmas.HABILIDADES[habilidad]["clase"]
			var escena: Node2D = _escena(arbol, DatosArmas.POR_CLASE[clase]["armas"][0], habilidad)
			var jugador: Jugador = escena.jugador
			var ctrl: ControlHumano = ControlHumano.new()
			jugador.control = ctrl
			dir = dir.normalized()
			_stick(ctrl, dir)
			ctrl.leer(jugador)
			jugador.frente = ctrl.punteria
			var antes: Array[Node] = escena.get_children()
			var origen: Vector2 = jugador.global_position
			var rumbo: Vector2 = Vector2.ZERO
			if habilidad == &"embestida":
				jugador._habilidad.ejecutar(jugador)
				rumbo = jugador._direccion_impulso
			elif habilidad == &"sudo_kill":
				rumbo = (load("res://src/jugador/habilidad_sudo_kill.gd") as GDScript).call("objetivo", jugador)
				rumbo = (rumbo - origen).normalized()
			else:
				jugador._habilidad.ejecutar(jugador)
				await escena.esperar(arbol, 3)
				rumbo = _rumbo_de(escena, antes, origen)
			if rumbo == Vector2.ZERO or rumbo.dot(dir) < 0.85:
				fallos.append("%s hacia %s dio %s" % [habilidad, str(dir), str(rumbo)])
			_soltar()
			escena.free()
	if vistas != DIRIGIDAS.size() * 2:
		fallos.append("faltan habilidades dirigidas (%d)" % vistas)
	_restaurar(previo)
	return "; ".join(fallos)


func test_fisica_real_dispara_hacia_el_stick(arbol: SceneTree) -> String:
	# De extremo a extremo: ControlHumano + Jugador en física, R2 pulsado, stick derecho hacia arriba.
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	var escena: Node2D = _escena(arbol, &"pistola")
	var jugador: Jugador = escena.jugador
	var ctrl: ControlHumano = ControlHumano.new()
	jugador.control = ctrl
	jugador.set_physics_process(true)
	var arriba: Enemigo = escena.blanco(Vector2(0, -70))
	var abajo: Enemigo = escena.blanco(Vector2(0, 70))
	_stick(ctrl, Vector2.UP)
	_eje(ctrl, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await escena.esperar(arbol, 40)
	var fallo: String = ""
	if escena.perdido(arriba) <= 0.0:
		fallo = "El disparo no salió hacia donde apunta el stick derecho"
	elif escena.perdido(abajo) > 0.0:
		fallo = "El disparo no debe ir hacia el otro lado"
	_soltar()
	escena.free()
	_restaurar(previo)
	return fallo


# --- Retícula ---

func test_reticula_solo_con_mando_a_distancia_del_personaje(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	var escena: Node2D = _escena(arbol, &"pistola")
	var jugador: Jugador = escena.jugador
	var ctrl: ControlHumano = ControlHumano.new()
	jugador.control = ctrl
	var reticula: Reticula = jugador.reticula
	var fallo: String = ""
	if reticula == null:
		escena.free()
		_restaurar(previo)
		return "El jugador no tiene retícula"
	ControlHumano.fijar_dispositivo(false)
	if reticula.debe_verse():
		fallo = "Con teclado y ratón no debe verse la retícula"
	_stick(ctrl, Vector2(-0.6, -0.8))
	ctrl.leer(jugador)
	jugador.frente = ctrl.punteria
	if fallo.is_empty() and not reticula.debe_verse():
		fallo = "Con mando debe verse la retícula"
	if fallo.is_empty():
		reticula._process(0.016)
		var esperado: Vector2 = jugador.frente * DatosControles.RETICULA_DISTANCIA
		if not reticula.visible or not _cerca(reticula.position, esperado, 0.5):
			fallo = "La retícula debe quedar a %s del personaje en la dirección de apuntado (%s)" % [str(DatosControles.RETICULA_DISTANCIA), str(reticula.position)]
	if fallo.is_empty():
		var activa: float = reticula.alfa_objetivo()
		_stick(ctrl, Vector2.ZERO)
		ctrl.leer(jugador)
		var suelta: float = reticula.alfa_objetivo()
		if activa <= suelta or suelta <= 0.0:
			fallo = "Retícula nítida con el stick inclinado y tenue (no apagada) con el stick suelto"
	_soltar()
	escena.free()
	_restaurar(previo)
	return fallo


# --- Remapeo, guardado viejo y glifos ---

func test_remapeo_de_apuntar(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.restaurar()
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	for accion: StringName in [&"apuntar_arriba", &"apuntar_abajo", &"apuntar_izq", &"apuntar_der"]:
		if not accion in DatosControles.ACCIONES_MANDO or Ajustes.asignacion(accion, DatosControles.MANDO) == null:
			_restaurar(previo)
			return "%s debe ser remapeable y tener asignación de mando" % accion
	# Eje Y invertido: apuntar_arriba pasa al sentido contrario (el stick hacia abajo apunta arriba).
	var nuevo: InputEventJoypadMotion = InputEventJoypadMotion.new()
	nuevo.axis = JOY_AXIS_RIGHT_Y
	nuevo.axis_value = 1.0
	var resultado: Dictionary = Ajustes.asignar(&"apuntar_arriba", nuevo)
	var actor: CharacterBody2D = _actor(arbol)
	var ctrl: ControlHumano = ControlHumano.new()
	var fallo: String = ""
	if not bool(resultado["ok"]) or resultado["conflicto"] != &"apuntar_abajo":
		fallo = "Remapear apuntar_arriba debe intercambiar con apuntar_abajo (%s)" % str(resultado)
	else:
		_stick(ctrl, Vector2.DOWN)
		ctrl.leer(actor)
		if not ctrl.apuntando_stick or ctrl.punteria.y >= -0.9:
			fallo = "Con el eje Y invertido, el stick hacia abajo debía apuntar arriba (%s)" % str(ctrl.punteria)
		elif not Ajustes.teclas_actuales().has("apuntar_arriba"):
			fallo = "El remapeo de apuntar_arriba no queda para guardarse"
	actor.free()
	Ajustes.restaurar()
	_stick(ctrl, Vector2.DOWN)
	var actor2: CharacterBody2D = _actor(arbol)
	ctrl.leer(actor2)
	if fallo.is_empty() and ctrl.punteria.y <= 0.9:
		fallo = "Restaurar debe devolver las asignaciones de serie (%s)" % str(ctrl.punteria)
	actor2.free()
	_restaurar(previo)
	return fallo


func test_guardado_viejo_no_deja_el_stick_muerto(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	# Guardados antiguos o a mano: ejes que no existen, textos rotos y teclas donde va un mando.
	Ajustes.valores["teclas"] = {
		"apuntar_arriba": {"mando": "ja:9:-1"}, "apuntar_abajo": {"mando": "ja:-1:1"}, "apuntar_izq": {"mando": "xx"},
		"apuntar_der": {"mando": "k:65", "teclado": "k:0"}}
	Ajustes.aplicar_teclas()
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	var fallo: String = ""
	if not Ajustes.sin_asignar().is_empty():
		fallo = "Quedaron acciones sin asignar: %s" % str(Ajustes.sin_asignar())
	var actor: CharacterBody2D = _actor(arbol)
	var ctrl: ControlHumano = ControlHumano.new()
	if fallo.is_empty():
		for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_stick(ctrl, dir)
			ctrl.leer(actor)
			if not ctrl.apuntando_stick or not _cerca(ctrl.punteria, dir, 0.02):
				fallo = "Con un guardado viejo el stick derecho no apunta hacia %s (%s)" % [str(dir), str(ctrl.punteria)]
				break
	actor.free()
	_restaurar(previo)
	return fallo


func test_glifo_del_stick_derecho_en_playstation_y_xbox(_arbol: SceneTree) -> String:
	var casos: Array = [[JOY_AXIS_RIGHT_Y, -1.0, "arriba"], [JOY_AXIS_RIGHT_Y, 1.0, "abajo"], [JOY_AXIS_RIGHT_X, -1.0, "izq"], [JOY_AXIS_RIGHT_X, 1.0, "der"]]
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.restaurar()
	var fallo: String = ""
	for caso: Array in casos:
		var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
		ev.axis = caso[0] as JoyAxis
		ev.axis_value = float(caso[1])
		for fam: Array in [[DatosControles.TIPO_PLAYSTATION, "ps"], [DatosControles.TIPO_XBOX, "xbox"]]:
			var id_icono: String = Controles._icono_id_de_evento(ev, fam[0] as StringName)
			if id_icono != "%s_rs_%s" % [fam[1], caso[2]]:
				fallo = "Glifo del stick derecho %s en %s: «%s»" % [caso[2], fam[1], id_icono]
			elif Arte.ui(StringName(id_icono)) == null or Arte.icono(StringName(id_icono), 32, "mandos") == null:
				fallo = "Falta el icono %s" % id_icono
	for accion: StringName in [&"apuntar_arriba", &"apuntar_abajo", &"apuntar_izq", &"apuntar_der"]:
		var info: Dictionary = Controles.icono_de(accion, DatosControles.TIPO_PLAYSTATION, 32)
		if info["textura"] == null or not String(info["letra"]).is_empty():
			fallo = "%s no muestra el glifo de PlayStation en la pantalla de controles" % accion
	var izq: InputEventJoypadMotion = InputEventJoypadMotion.new()
	izq.axis = JOY_AXIS_LEFT_X
	izq.axis_value = 1.0
	if Controles._icono_id_de_evento(izq, DatosControles.TIPO_PLAYSTATION) != "ps_ls_der":
		fallo = "Glifo del stick izquierdo"
	_restaurar(previo)
	return fallo


# --- Menús ---

func test_stick_derecho_desplaza_las_listas(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(200, 100)
	var largo: Control = Control.new()
	largo.custom_minimum_size = Vector2(200, 1500)
	scroll.add_child(largo)
	arbol.root.add_child(scroll)
	var desplazador: DesplazadorStick = DesplazadorStick.instalar(scroll)
	var fallo: String = ""
	if DesplazadorStick.instalar(scroll) != desplazador:
		fallo = "instalar no debe duplicar el desplazador"
	await arbol.process_frame
	await arbol.process_frame
	_eje(null, JOY_AXIS_RIGHT_Y, 0.0)
	if fallo.is_empty() and desplazador.desplazar(0.1) != 0:
		fallo = "Sin tocar el stick no debe desplazar"
	_eje(null, JOY_AXIS_RIGHT_Y, 1.0)
	if fallo.is_empty():
		var movido: int = desplazador.desplazar(0.1)
		if movido <= 0 or scroll.scroll_vertical <= 0:
			fallo = "El stick derecho hacia abajo debe desplazar la lista (%d)" % movido
	if fallo.is_empty():
		_eje(null, JOY_AXIS_RIGHT_Y, -1.0)
		var antes: int = scroll.scroll_vertical
		desplazador.desplazar(0.05)
		if scroll.scroll_vertical >= antes:
			fallo = "El stick derecho hacia arriba debe subir la lista"
	_soltar()
	scroll.free()
	_restaurar(previo)
	return fallo


func test_desplazador_respeta_eje_reasignado_y_mando_en_uso(arbol: SceneTree) -> String:
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	var asignacion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	asignacion.axis = JOY_AXIS_LEFT_Y
	asignacion.axis_value = -1.0
	var reasignado: bool = bool(Ajustes.asignar(&"apuntar_abajo", asignacion)["ok"])
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size = Vector2(200, 100)
	var largo: Control = Control.new()
	largo.custom_minimum_size = Vector2(200, 1500)
	scroll.add_child(largo)
	arbol.root.add_child(scroll)
	var desplazador: DesplazadorStick = DesplazadorStick.instalar(scroll)
	desplazador.set_process(false)
	await arbol.process_frame
	await arbol.process_frame
	_soltar()
	_eje(null, JOY_AXIS_RIGHT_Y, 1.0)
	var eje_anterior: int = desplazador.desplazar(0.1)
	_eje(null, JOY_AXIS_LEFT_Y, -1.0)
	var otro: InputEventJoypadMotion = InputEventJoypadMotion.new()
	otro.device = 2
	otro.axis = JOY_AXIS_LEFT_Y
	ControlHumano.detectar(otro)
	var control_nuevo: ControlHumano = ControlHumano.new()
	var eje_asignado: int = desplazador.desplazar(0.1)
	otro.axis_value = 1.0
	ControlHumano.detectar(otro)
	var eje_cambiado: int = desplazador.desplazar(0.1)
	ControlHumano.mando_conectado(2, false)
	var eje_desconectado: float = ControlHumano.leer_eje(JOY_AXIS_LEFT_Y)
	scroll.free()
	_restaurar(previo)
	if control_nuevo == null or not reasignado:
		return "No se pudo preparar el remapeo de apuntar abajo"
	if eje_anterior != 0 or eje_asignado <= 0 or eje_cambiado != 0 or not is_zero_approx(eje_desconectado):
		return "Desplazamiento incorrecto: eje de serie %d, reasignado %d, otro mando %d, desconectado %s" % [
			eje_anterior, eje_asignado, eje_cambiado, eje_desconectado]
	return ""


func test_todos_los_menus_con_lista_instalan_el_desplazador(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var total: int = 0
	for ruta: String in ARCHIVOS_MENUS:
		var codigo: String = FileAccess.get_file_as_string(ruta)
		var listas: int = codigo.count("ScrollContainer.new()")
		var instaladas: int = codigo.count("DesplazadorStick.instalar(")
		total += listas
		if instaladas < listas:
			fallos.append("%s: %d listas y %d desplazadores" % [ruta.get_file(), listas, instaladas])
	if total < 7:
		fallos.append("se esperaban al menos 7 listas con desplazamiento (%d)" % total)
	return "; ".join(fallos)


func test_el_raton_suelto_no_le_quita_el_apuntado_al_stick(arbol: SceneTree) -> String:
	# Steam Input u otro software puede mandar movimientos de ratón mientras se juega con mando: no deben cambiar a modo ratón.
	var previo: Dictionary = _snapshot()
	Ajustes.persistir = false
	Ajustes.valores["auto_apuntado"] = false
	Ajustes.valores["ayuda_apuntado"] = false
	var actor: CharacterBody2D = _actor(arbol)
	var ctrl: ControlHumano = ControlHumano.new()
	_stick(ctrl, Vector2.UP)
	var mov: InputEventMouseMotion = InputEventMouseMotion.new()
	ctrl.recibir_evento(mov)
	ctrl.leer(actor)
	var fallo: String = ""
	if not ControlHumano.mando_activo or not _cerca(ctrl.punteria, Vector2.UP):
		fallo = "El movimiento del ratón con el stick inclinado no debe cambiar a modo ratón"
	_stick(ctrl, Vector2.ZERO)
	ctrl.recibir_evento(mov)
	if fallo.is_empty() and ControlHumano.mando_activo:
		fallo = "Con los sticks sueltos el ratón sí vuelve a mandar"
	actor.free()
	_restaurar(previo)
	return fallo
