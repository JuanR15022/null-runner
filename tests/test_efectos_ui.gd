extends RefCounted

## Fase 7A2: pruebas de fondos vivos, animaciones de menús sin trampas de foco, transiciones,
## HUD vivo (sangrado, latido, XP, monedas, llave, enfriamientos, sinergia, barra de jefe),
## diálogos con énfasis y cinemáticas, más validación de ajustes y sonidos.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")


func _principal(arbol: SceneTree) -> PantallaPrincipal:
	var main: PantallaPrincipal = PRINCIPAL.instantiate() as PantallaPrincipal
	main.persistir = false
	arbol.root.add_child(main)
	return main


func _cerrar(main: PantallaPrincipal, arbol: SceneTree) -> void:
	main.free()
	arbol.paused = false


func _esperar(arbol: SceneTree, veces: int = 2) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _quitar_capas() -> void:
	# 7AF: sin tipar el bucle (una capa ya liberada en otra prueba daba ERROR al meterla en un Array[ColorRect]) y
	# olvidando también las referencias a los rectángulos.
	for rect: Variant in [Efectos._rect_pantalla, Efectos._rect_onda]:
		if is_instance_valid(rect):
			(rect as Node).get_parent().free()
	Efectos._rect_pantalla = null
	Efectos._rect_onda = null
	Efectos._pantalla = null
	Efectos._onda = null
	Efectos._glitch = 0.0
	Efectos._aberracion = 0.0
	Efectos._desaturacion = 0.0
	Efectos._desenfoque = 0.0
	Efectos._onda_tiempo = -1.0


func _foco_valido(main: PantallaPrincipal, nombre: String) -> String:
	if not is_instance_valid(main._panel):
		return "%s: no abrió el panel" % nombre
	var foco: Control = main.get_viewport().gui_get_focus_owner()
	if foco != null and main._panel.is_ancestor_of(foco):
		return ""
	for nodo: Node in main._panel.find_children("*", "Control", true, false):
		var c: Control = nodo as Control
		if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not (c is BaseButton and (c as BaseButton).disabled):
			return "%s: foco fuera del panel (%s)" % [nombre, str(foco)]
	return ""


func test_pantallas_abren_y_cierran_con_foco(arbol: SceneTree) -> String:
	var historia_orig: Dictionary = Guardado.historia.duplicate(true)
	var meta_orig: Dictionary = Juego.meta.duplicate(true)
	var previo_efectos: bool = Efectos.forzar
	var previo_ajustes: bool = Ajustes.persistir
	var e_pantalla_orig: Variant = Ajustes.valores.get("efectos_pantalla", true)
	Ajustes.persistir = false
	Ajustes.valores["efectos_pantalla"] = true
	var fallos: PackedStringArray = []
	for forzar: bool in [false, true]:
		Efectos.forzar = forzar
		var main: PantallaPrincipal = _principal(arbol)
		await _esperar(arbol)
		var err: String = _foco_valido(main, "menu(%s)" % str(forzar))
		if not err.is_empty():
			fallos.append(err)
		PanelOpciones.abrir(main, main._menu)
		await _esperar(arbol)
		err = _foco_valido(main, "opciones")
		if not err.is_empty():
			fallos.append(err)
		main._nuevo_flujo()
		main.flujo.empezar(&"rompehielos", 71, false)
		await _esperar(arbol)
		arbol.paused = true
		main._pausa_manual = true
		main._mostrar_pausa()
		await _esperar(arbol)
		err = _foco_valido(main, "pausa")
		if not err.is_empty():
			fallos.append(err)
		PanelPausa.mapa_sector(main, true)
		await _esperar(arbol, 3)
		err = _foco_valido(main, "mapa")
		if not err.is_empty():
			fallos.append(err)
		main._reanudar()
		await _esperar(arbol)
		if is_instance_valid(main._panel) or arbol.paused:
			fallos.append("reanudar dejó panel o pausa abierta")
		main._eleccion(DatosArte.CAPTURA_EXPLOITS)
		await _esperar(arbol, 3)
		err = _foco_valido(main, "exploits")
		if not err.is_empty():
			fallos.append(err)
		main._reanudar()
		main._nuevo_flujo()
		main.flujo.empezar(&"script_kiddie", 72, true)
		await _esperar(arbol)
		Juego.meta["datos"] = 500
		PanelMeta.arbol_meta(main, &"ataque_dano", &"ataque_dano")
		await _esperar(arbol)
		err = _foco_valido(main, "arbol_meta")
		if not err.is_empty():
			fallos.append(err)
		for seccion: String in ["lore", "logros", "records", "galeria"]:
			PanelesHub.archivo(main, seccion, &"diario")
			await _esperar(arbol)
			err = _foco_valido(main, "archivo_" + seccion)
			if not err.is_empty():
				fallos.append(err)
		PanelesHub.contratos(main, &"veloces")
		await _esperar(arbol)
		err = _foco_valido(main, "contratos")
		if not err.is_empty():
			fallos.append(err)
		PanelesHub.selector_clase(main)
		await _esperar(arbol)
		err = _foco_valido(main, "selector_clase")
		if not err.is_empty():
			fallos.append(err)
		PanelesHub.selector_arma(main, &"rompehielos", &"portal")
		await _esperar(arbol)
		err = _foco_valido(main, "selector_arma")
		if not err.is_empty():
			fallos.append(err)
		PanelesHub.selector_habilidad(main, &"rompehielos", &"martillo", &"portal")
		await _esperar(arbol)
		err = _foco_valido(main, "selector_habilidad")
		if not err.is_empty():
			fallos.append(err)
		main._cierre_final({"final": "a", "tiempo": 120.0, "sala_alcanzada": 24, "eliminados": 50, "dano_hecho": 2000.0, "danos": [10.0], "exploits": {&"overclock": 1}, "datos": 40})
		await _esperar(arbol)
		err = _foco_valido(main, "victoria")
		if not err.is_empty():
			fallos.append(err)
		main._menu()
		await _esperar(arbol)
		_cerrar(main, arbol)
	Efectos.forzar = previo_efectos
	Ajustes.valores["efectos_pantalla"] = e_pantalla_orig
	Ajustes.persistir = previo_ajustes
	Guardado.historia.clear()
	Guardado.historia.merge(historia_orig)
	Juego.meta = meta_orig
	_quitar_capas()
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_fondos_vivos_portada_y_zonas(arbol: SceneTree) -> String:
	var semilla_antes: int = Juego.rng.seed
	var estado_antes: int = Juego.rng.state
	var previo_efectos: bool = Efectos.forzar
	var e_pantalla_orig: Variant = Ajustes.valores.get("efectos_pantalla", true)
	var historia_orig: Dictionary = Guardado.historia.duplicate(true)
	var meta_orig: Dictionary = Juego.meta.duplicate(true)
	var fallos: PackedStringArray = []

	Efectos.forzar = true
	Ajustes.valores["efectos_pantalla"] = true
	var portada: PortadaViva = PortadaViva.new()
	portada.size = Vector2(1280.0, 720.0)
	arbol.root.add_child(portada)
	portada._process(0.05)
	if not portada.visible or portada._tiempo <= 0.0:
		fallos.append("PortadaViva no avanza con efectos activos")
	Ajustes.valores["efectos_pantalla"] = false
	portada._process(0.05)
	if portada.visible:
		fallos.append("PortadaViva no se oculta al apagar efectos_pantalla")
	portada.free()

	Ajustes.valores["efectos_pantalla"] = true
	Juego.meta["finales"] = ["a"]
	var datos: DatosSala = DatosSala.new(Vector2i(30, 20))
	for z: int in [1, 2, 3]:
		var fondo: FondoZona = FondoZona.crear(z, false, datos)
		arbol.root.add_child(fondo)
		fondo._process(0.05)
		if not fondo.visible or fondo._elementos.is_empty():
			fallos.append("FondoZona %d vacío o invisible" % z)
		fondo.free()
	var fondo_hub: FondoZona = FondoZona.crear(1, true, datos)
	arbol.root.add_child(fondo_hub)
	fondo_hub._process(0.05)
	if not is_instance_valid(fondo_hub._ventanal):
		fallos.append("FondoZona del hub no creó VentanalMirador")
	else:
		fondo_hub._ventanal._process(0.05)
		if not fondo_hub._ventanal.visible:
			fallos.append("VentanalMirador no activo con efectos")
	Ajustes.valores["efectos_pantalla"] = false
	fondo_hub._process(0.05)
	if fondo_hub.visible:
		fallos.append("FondoZona no se oculta con efectos_pantalla=false")
	fondo_hub.free()

	if Juego.rng.seed != semilla_antes or Juego.rng.state != estado_antes:
		fallos.append("Los fondos vivos alteraron Juego.rng")

	Efectos.forzar = previo_efectos
	Ajustes.valores["efectos_pantalla"] = e_pantalla_orig
	Guardado.historia.clear()
	Guardado.historia.merge(historia_orig)
	Juego.meta = meta_orig
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_hud_vivo_y_barra_arte(arbol: SceneTree) -> String:
	var previo_efectos: bool = Efectos.forzar
	var e_pantalla_orig: Variant = Ajustes.valores.get("efectos_pantalla", true)
	var fallos: PackedStringArray = []
	Efectos.forzar = true
	Ajustes.valores["efectos_pantalla"] = true

	var barra: BarraArte = BarraArte.crear(&"barra_vida_marco", &"barra_vida_relleno", DatosArte.BARRA_VIDA, Paleta.JUGADOR)
	barra.mostrar_rastro = true
	barra.max_value = 100.0
	barra.value = 100.0
	arbol.root.add_child(barra)
	barra._process(0.016)
	barra.value = 45.0
	barra.registrar_golpe_rastro()
	barra.sacudir_barra(6.0)
	barra.destello_llenado()
	barra.agrietar(2)
	barra._process(0.016)
	if barra._rastro <= barra.value or barra._sacudida <= 0.0 or barra.chispa_punta <= 0.0 or barra.grietas != 2:
		fallos.append("BarraArte no activó rastro/sacudida/chispa/grietas")
	barra.free()

	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 73, false)
	await _esperar(arbol)
	var hud: Hud = main._hud
	var jugador: Jugador = main.flujo.sala.jugador
	jugador.salud.vida = jugador.salud.maxima() * 0.15
	Eventos.publicar_jugador_danado(20.0, jugador.salud.vida)
	hud._actualizar()
	if hud._barra.pulso_latido <= 0.0 or hud._borde_peligro.intensidad <= 0.0:
		fallos.append("HUD no activa latido ni borde de peligro con vida baja")
	Eventos.publicar_xp_ganada(15)
	if hud._barra_xp.chispa_punta <= 0.0:
		fallos.append("Barra XP no dispara chispa al ganar XP")
	Juego.partida["bits"] = int(Juego.partida["bits"]) + 10
	Juego.partida["llaves"] = 1
	hud._actualizar()
	if hud._llaves_vistas != 1:
		fallos.append("HUD no actualizó llaves")
	jugador.habilidad_restante = 1.0
	hud._actualizar_acciones(jugador)
	jugador.habilidad_restante = 0.0
	hud._actualizar_acciones(jugador)
	if hud._habilidad_caja.destello <= 0.0:
		fallos.append("Enfriamiento listo no destella")
	Eventos.publicar_sinergia_activada(&"choque_termico")
	if hud._avisos_sinergia < 1:
		fallos.append("Aviso de sinergia no se registró")
	_cerrar(main, arbol)

	Efectos.forzar = previo_efectos
	Ajustes.valores["efectos_pantalla"] = e_pantalla_orig
	_quitar_capas()
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_transiciones_y_dialogo_enfasis(arbol: SceneTree) -> String:
	var previo_efectos: bool = Efectos.forzar
	var e_pantalla_orig: Variant = Ajustes.valores.get("efectos_pantalla", true)
	var fallos: PackedStringArray = []
	Efectos.forzar = true
	Ajustes.valores["efectos_pantalla"] = true

	Efectos.fijar_desaturacion(0.85, 0.0)
	Efectos.fijar_desenfoque(1.0, 0.0)
	if not is_equal_approx(Efectos._desaturacion, 0.85) or not is_equal_approx(Efectos._desenfoque, 1.0):
		fallos.append("Efectos no fijó desaturación/desenfoque")
	Efectos.limpiar_filtros(0.0)
	if Efectos._desaturacion != 0.0 or Efectos._desenfoque != 0.0:
		fallos.append("limpiar_filtros no reseteó filtros")

	var con_fx: String = Dialogo.formatear_enfasis("ALERTA OBELISCO", true)
	var sin_fx: String = Dialogo.formatear_enfasis("ALERTA OBELISCO", false)
	if not con_fx.contains("[shake") or sin_fx.contains("[shake"):
		fallos.append("Dialogo.formatear_enfasis no respeta con_efectos")

	var caja: Dialogo = Dialogo.new()
	arbol.root.add_child(caja)
	caja.mostrar([{"quien": &"arconte", "texto": "CINE_INTRO_3"}])
	if caja.linea_actual() != caja.tr("CINE_INTRO_3"):
		fallos.append("linea_actual() alterado por BBCode")
	caja.free()

	var cine: Cinematica = Cinematica.new()
	cine.pasos = [{"t": "luz", "pos": Vector2.ZERO, "color": Color.CYAN, "s": 0.05}]
	arbol.root.add_child(cine)
	await _esperar(arbol, 2)
	cine.saltar()
	cine.free()

	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 74, false)
	await _esperar(arbol)
	main._fin(false, {"tiempo": 10.0, "sala_alcanzada": 1, "eliminados": 2, "dano_hecho": 50.0, "danos": [10.0], "exploits": {}, "datos": 5})
	await _esperar(arbol)
	if (main._caja.get_child(0) as Label).text != main.tr("HUD_MUERTE"):
		fallos.append("Título de muerte alterado durante tecleo")
	_cerrar(main, arbol)

	Efectos.forzar = previo_efectos
	Ajustes.valores["efectos_pantalla"] = e_pantalla_orig
	_quitar_capas()
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_ajustes_apagan_efectos_y_sonidos_existen(_arbol: SceneTree) -> String:
	var previo_efectos: bool = Efectos.forzar
	var e_pantalla_orig: Variant = Ajustes.valores.get("efectos_pantalla", true)
	var fallos: PackedStringArray = []

	Efectos.forzar = true
	Efectos._preparar_pantalla()
	Ajustes.valores["efectos_pantalla"] = false
	Efectos.fijar_desaturacion(0.9, 0.0)
	Efectos.fijar_desenfoque(0.9, 0.0)
	Efectos._process(0.0)
	if Efectos._desaturacion != 0.0 or Efectos._desenfoque != 0.0 or Efectos._rect_pantalla.visible:
		fallos.append("efectos_pantalla=false no apaga filtros/capa de shader")

	var archivos: PackedStringArray = []
	_archivos_gd("res://src", archivos)
	var regex_sfx: RegEx = RegEx.new()
	regex_sfx.compile('Sonido\\.sfx\\(\\s*&?"([a-z0-9_]+)"')
	for ruta: String in archivos:
		var texto: String = FileAccess.get_file_as_string(ruta)
		for m: RegExMatch in regex_sfx.search_all(texto):
			var id: String = m.get_string(1)
			if not FileAccess.file_exists("res://assets/audio/sfx/%s.wav" % id):
				fallos.append("Falta %s.wav (en %s)" % [id, ruta])

	Efectos.forzar = previo_efectos
	Ajustes.valores["efectos_pantalla"] = e_pantalla_orig
	_quitar_capas()
	return "" if fallos.is_empty() else "; ".join(fallos)


## Avanza a mano todos los tweens vivos (las animaciones de 7A2 sin esperar en tiempo real).
func _avanzar_tweens(arbol: SceneTree, segundos: float) -> void:
	for tween: Tween in arbol.get_processed_tweens():
		if tween.is_valid():
			tween.custom_step(segundos)


## 7AF: el cartel de zona se va también sin efectos de pantalla; la tarjeta elegida solo se aplica si su panel sigue
## abierto al acabar la animación (antes «Retirar» o un modal en esos 0,24 s aplicaban una oferta vieja) y bloquea el panel.
func test_7af_cartel_sin_efectos_y_eleccion_animada(arbol: SceneTree) -> String:
	var previo_efectos: bool = Efectos.forzar
	var e_pantalla_orig: Variant = Ajustes.valores.get("efectos_pantalla", true)
	var fallos: PackedStringArray = []
	Ajustes.valores["efectos_pantalla"] = true
	Efectos.forzar = false
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 75, false)
	await _esperar(arbol)
	main._mostrar_cartel_zona(2)
	var cartel: Control = main._cartel_zona
	_avanzar_tweens(arbol, DatosArte.CARTEL_ZONA_DUR + 1.0)
	await _esperar(arbol)
	if is_instance_valid(cartel):
		fallos.append("El cartel de zona se queda fijo sin efectos de pantalla")

	Efectos.forzar = true
	var opciones: Array[StringName] = [&"overclock", &"ojo_critico", &"firewall_personal"]
	main.flujo.ofertas = opciones.duplicate()
	main._eleccion(opciones)
	await _esperar(arbol, 3)
	var tarjetas: Array[Button] = PanelEleccion.botones(main)
	var antes: int = int(Juego.partida["exploits"].get(&"overclock", 0))
	if tarjetas.is_empty():
		fallos.append("Sin tarjetas")
	else:
		tarjetas[0].pressed.emit()
		for boton: Node in main._panel.find_children("*", "Button", true, false):
			if not (boton as Button).disabled:
				fallos.append("Un botón del panel sigue activo mientras sube la tarjeta")
				break
		# Otro panel ocupa la pantalla antes de que acabe la animación: la elección vieja no se aplica.
		main._abrir("X")
		_avanzar_tweens(arbol, 1.0)
		await _esperar(arbol)
		if int(Juego.partida["exploits"].get(&"overclock", 0)) != antes:
			fallos.append("Se aplicó una tarjeta de un panel ya cerrado")
		main.flujo.ofertas = opciones.duplicate()
		main._eleccion(opciones)
		await _esperar(arbol, 3)
		tarjetas = PanelEleccion.botones(main)
		tarjetas[0].pressed.emit()
		_avanzar_tweens(arbol, 1.0)
		await _esperar(arbol)
		if int(Juego.partida["exploits"].get(&"overclock", 0)) != antes + 1:
			fallos.append("La tarjeta elegida no se aplicó al acabar su animación")
	_cerrar(main, arbol)
	Efectos.forzar = previo_efectos
	Ajustes.valores["efectos_pantalla"] = e_pantalla_orig
	_quitar_capas()
	return "" if fallos.is_empty() else "; ".join(fallos)


## B-028 (revisión 7A): `chain().set_parallel(true)` anulaba el encadenado y el cartel de zona se desvanecía a los
## 0,35 s; debe seguir visible a 1 s y irse pasado CARTEL_ZONA_DUR.
func test_b028_cartel_de_zona_se_queda_su_tiempo(arbol: SceneTree) -> String:
	var previo_efectos: bool = Efectos.forzar
	var e_pantalla_orig: Variant = Ajustes.valores.get("efectos_pantalla", true)
	var fallos: PackedStringArray = []
	Ajustes.valores["efectos_pantalla"] = true
	Efectos.forzar = true
	var main: PantallaPrincipal = _principal(arbol)
	await _esperar(arbol)
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 75, false)
	await _esperar(arbol)
	main._mostrar_cartel_zona(2)
	var cartel: Control = main._cartel_zona
	_avanzar_tweens(arbol, 1.0)
	if not is_instance_valid(cartel) or cartel.modulate.a < 0.95:
		fallos.append("el cartel de zona ya no se ve a 1 s (alfa %.2f)" % (cartel.modulate.a if is_instance_valid(cartel) else 0.0))
	_avanzar_tweens(arbol, DatosArte.CARTEL_ZONA_DUR + 0.5)
	await _esperar(arbol)
	if is_instance_valid(cartel):
		fallos.append("el cartel de zona no se va pasado su tiempo")
	_cerrar(main, arbol)
	Efectos.forzar = previo_efectos
	Ajustes.valores["efectos_pantalla"] = e_pantalla_orig
	_quitar_capas()
	return "" if fallos.is_empty() else "; ".join(fallos)


static func _archivos_gd(carpeta: String, salida: PackedStringArray) -> void:
	for archivo: String in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd"):
			salida.append(carpeta.path_join(archivo))
	for sub: String in DirAccess.get_directories_at(carpeta):
		_archivos_gd(carpeta.path_join(sub), salida)
