extends RefCounted

## V2.2 · Personajes de verdad: 9 personajes con datos completos (arma, habilidad, retrato, sprites de todas las
## animaciones, textos es/en), siluetas distintas (> 35 % de la máscara en reposo), rarezas y cada vía de desbloqueo
## (jugando, rescate, compra, logro/final), lo ya desbloqueado se conserva con un guardado antiguo, el selector
## (navegación, bloqueados, vista previa, cabe en pantalla), cada habilidad y arma nueva, y sus exclusivos.

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")
const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const RUTA: String = "res://logs/test_personajes_v22.tmp"
const NUEVOS: Array[StringName] = [&"artillera", &"ping", &"geometra", &"overflow"]
const ANIMACIONES: Array[StringName] = [&"quieto", &"correr", &"atacar", &"dash", &"habilidad", &"danado", &"muerte"]
## Diferencia mínima entre siluetas (píxeles distintos / unión de las dos máscaras alineadas por los pies).
const SILUETA_MINIMA: float = 0.35
## Fondo de los paneles (para medir el contraste del texto).
const FONDO_PANEL: Color = Color("#0e1430")


## Contraste WCAG entre dos colores.
func _contraste(a: Color, b: Color) -> float:
	var la: float = _luminancia(a)
	var lb: float = _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _luminancia(c: Color) -> float:
	var canales: Array[float] = []
	for v: float in [c.r, c.g, c.b]:
		canales.append(v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * canales[0] + 0.7152 * canales[1] + 0.0722 * canales[2]


func _escena(arbol: SceneTree, arma: StringName, habilidad: StringName = &"") -> Node2D:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, arma, habilidad)
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	return escena


func _traducido(clave: String) -> bool:
	for idioma: String in ["es", "en"]:
		var traduccion: Translation = TranslationServer.get_translation_object(idioma)
		if traduccion == null or String(traduccion.get_message(clave)).is_empty():
			return false
	return true


func test_nueve_personajes_con_datos_completos(_arbol: SceneTree) -> String:
	if DatosClases.ORDEN.size() != 9:
		return "Se esperaban 9 personajes (%d)" % DatosClases.ORDEN.size()
	for clase: StringName in DatosClases.ORDEN:
		var fila: Dictionary = DatosClases.CLASES[clase]
		var arma: StringName = DatosArmas.base_arma(clase)
		var poder: StringName = DatosArmas.base_habilidad(clase)
		if not ResourceLoader.exists(DatosArmas.ARMAS[arma]["script"]) or not ResourceLoader.exists(DatosArmas.HABILIDADES[poder]["script"]):
			return "%s: faltan los componentes de su arma o habilidad" % clase
		if Arte.icono(arma, 32, "armas") == null or Arte.icono_habilidad(poder, 32) == null:
			return "%s: faltan iconos de arma o habilidad" % clase
		if Arte.retrato(StringName("null_" + String(clase))) == null or Arte.retrato(StringName("null_" + String(clase)), true) == null:
			return "%s: falta el retrato (normal o habla)" % clase
		for variante: StringName in DatosArmas.POR_CLASE[clase]["armas"]:
			var conjunto: SpriteFrames = Arte.frames(Arte.id_jugador(clase, variante))
			if conjunto == null:
				return "%s/%s sin sprite" % [clase, variante]
			for animacion: StringName in ANIMACIONES:
				if not conjunto.has_animation(animacion):
					return "%s/%s sin la animación %s" % [clase, variante, animacion]
		var claves: Array[String] = [String(fila["nombre"]), "DESC_" + String(fila["nombre"]), String(fila["habilidad"]),
			"ARMA_" + String(arma).to_upper(), "DESC_ARMA_" + String(arma).to_upper(), "HAB_" + String(poder).to_upper(),
			"DESC_HAB_" + String(poder).to_upper(), "RAREZA_PJ_" + String(DatosPersonajes.rareza(clase)).to_upper()]
		for momento: String in ["MOTE", "ESTILO", "SELECCION", "INICIO", "VICTORIA", "MUERTE", "RESCATE"]:
			claves.append(DatosPersonajes.frase(clase, momento))
		for clave: String in claves:
			if not _traducido(clave):
				return "%s: falta el texto %s en es o en" % [clase, clave]
		if not DatosPersonajes.COLOR.has(clase) or not DatosPersonajes.DIFICULTAD.has(clase):
			return "%s: sin color o dificultad" % clase
	for clase: StringName in NUEVOS:
		if DatosExploits.exclusivos(clase).size() < 2:
			return "%s: al menos dos exploits exclusivos" % clase
		for id: StringName in DatosExploits.exclusivos(clase):
			if Arte.icono_exploit(id) == null or not _traducido(String(id).to_upper()) or not _traducido("DESC_%s_1" % String(id).to_upper()):
				return "%s: exploit %s sin icono o texto" % [clase, id]
	return ""


## Máscara (opaco) del primer cuadro de reposo, alineada por los pies (centro de la caja, fila de abajo).
func _mascara(clase: StringName) -> Dictionary:
	var textura: Texture2D = Arte.fotograma(Arte.id_jugador(clase), 0, &"quieto")
	var imagen: Image = textura.get_image() if textura != null else null
	var puntos: Dictionary = {}
	if imagen == null or imagen.is_empty():
		return puntos
	if imagen.is_compressed():
		imagen.decompress()
	var minimo: int = imagen.get_width()
	var maximo: int = -1
	var abajo: int = -1
	for y: int in range(imagen.get_height()):
		for x: int in range(imagen.get_width()):
			if imagen.get_pixel(x, y).a > 0.0:
				minimo = mini(minimo, x)
				maximo = maxi(maximo, x)
				abajo = maxi(abajo, y)
	var centro: int = roundi((minimo + maximo) * 0.5)
	for y: int in range(imagen.get_height()):
		for x: int in range(imagen.get_width()):
			if imagen.get_pixel(x, y).a > 0.0:
				puntos[Vector2i(x - centro, y - abajo)] = true
	return puntos


func test_siluetas_distintas(_arbol: SceneTree) -> String:
	var mascaras: Dictionary = {}
	for clase: StringName in DatosClases.ORDEN:
		mascaras[clase] = _mascara(clase)
		if (mascaras[clase] as Dictionary).size() < 60:
			return "%s: silueta vacía o ilegible" % clase
	for i: int in range(DatosClases.ORDEN.size()):
		for j: int in range(i + 1, DatosClases.ORDEN.size()):
			var a: Dictionary = mascaras[DatosClases.ORDEN[i]]
			var b: Dictionary = mascaras[DatosClases.ORDEN[j]]
			var comunes: int = 0
			for punto: Vector2i in a:
				if b.has(punto):
					comunes += 1
			var union: int = a.size() + b.size() - comunes
			var diferencia: float = float(union - comunes) / float(union)
			if diferencia <= SILUETA_MINIMA:
				return "%s y %s: siluetas demasiado parecidas (%.0f %%)" % [DatosClases.ORDEN[i], DatosClases.ORDEN[j], diferencia * 100.0]
	return ""


func test_rarezas_y_vias_de_desbloqueo(_arbol: SceneTree) -> String:
	var cuenta: Dictionary = {}
	for clase: StringName in DatosClases.ORDEN:
		var rareza: StringName = DatosPersonajes.rareza(clase)
		cuenta[rareza] = int(cuenta.get(rareza, 0)) + 1
		if DatosPersonajes.color_rareza(clase) != DatosRarezasArma.color(DatosPersonajes.RAREZA_ARMA[rareza]):
			return "%s: el color de rareza no es el de las armas" % clase
		match rareza:
			DatosPersonajes.COMUN:
				if DatosPersonajes.bloqueable(clase):
					return "%s es común: abierto desde el principio" % clase
			DatosPersonajes.RARO:
				if not DatosPersonajes.rescatable(clase) or DatosPersonajes.precio(clase) > 0:
					return "%s es raro: se gana jugando o rescatándolo (no se vende)" % clase
			DatosPersonajes.EPICO:
				if DatosPersonajes.precio(clase) <= 0:
					return "%s es épico: se compra con datos" % clase
			DatosPersonajes.LEGENDARIO:
				if DatosPersonajes.precio(clase) > 0 or String(DatosPersonajes.DESBLOQUEO[clase]["si"]) not in ["final", "logro"]:
					return "%s es legendario: por un hito de historia o un logro" % clase
	for rareza: StringName in DatosPersonajes.RAREZAS:
		if int(cuenta.get(rareza, 0)) < 1:
			return "Falta algún personaje %s" % rareza
	# Precios de V2-4: no suben (lo comprado sigue comprado).
	if DatosPersonajes.precio(&"daemonista") != 350 or DatosPersonajes.precio(&"phreaker") != 500:
		return "Daemonista y Phreaker mantienen su precio"
	return ""


func test_desbloqueo_jugando_logro_y_final(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"personajes": [], "logros": [], "fragmentos": []}
	var meta: Dictionary = {"datos": 0, "victorias": 0, "partidas": 0, "finales": [], "records_arcade": {}}
	for clase: StringName in NUEVOS:
		if DatosPersonajes.desbloqueada(historia, meta, clase):
			return "%s empieza bloqueado" % clase
	meta["partidas"] = 2
	if DatosPersonajes.desbloqueada(historia, meta, &"artillera") or DatosPersonajes.progreso(historia, meta, &"artillera") != Vector2i(2, 3):
		return "Artillera: lleva 2 de 3 partidas"
	meta["partidas"] = 3
	if not DatosPersonajes.desbloqueada(historia, meta, &"artillera"):
		return "Artillera: 3 partidas terminadas"
	historia["logros"].append("primer_jefe")
	if not DatosPersonajes.desbloqueada(historia, meta, &"ping"):
		return "Ping: vencer a CERBERO"
	for i: int in range(12):
		historia["fragmentos"].append("f%d" % i)
	if not DatosPersonajes.desbloqueada(historia, meta, &"geometra"):
		return "Geómetra: 12 fragmentos"
	meta["finales"].append("a")
	if not DatosPersonajes.desbloqueada(historia, meta, &"overflow"):
		return "Overflow: cualquier final"
	var nuevas: Array[StringName] = DatosPersonajes.actualizar(historia, meta)
	for clase: StringName in NUEVOS:
		if not clase in nuevas or not String(clase) in historia["personajes"]:
			return "actualizar apunta a %s" % clase
	return ""


func test_desbloqueo_por_compra(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"personajes": []}
	var meta: Dictionary = {"datos": 700, "victorias": 0, "records_arcade": {}}
	if DatosPersonajes.comprar(historia, meta, &"artillera") or DatosPersonajes.comprar(historia, meta, &"overflow"):
		return "Raros y legendarios no se venden"
	if not &"geometra" in DatosPersonajes.comprables(historia, meta):
		return "La Geómetra sale como comprable"
	if not DatosPersonajes.comprar(historia, meta, &"geometra") or int(meta["datos"]) != 700 - DatosPersonajes.precio(&"geometra"):
		return "Comprar la Geómetra descuenta su precio"
	if DatosPersonajes.comprar(historia, meta, &"geometra"):
		return "No se compra dos veces"
	return "" if DatosPersonajes.desbloqueada(historia, meta, &"geometra") else "Tras comprarla se puede elegir"


func test_desbloqueo_por_rescate(arbol: SceneTree) -> String:
	var historia_antes: Dictionary = Guardado.historia.duplicate(true)
	var meta_antes: Dictionary = Juego.meta.duplicate(true)
	var historia: Dictionary = {"personajes": [], "logros": [], "escondidos": {}, "escondidos_hub": []}
	Juego.meta["partidas"] = 0
	Juego.meta["finales"] = []
	Juego.iniciar_partida(&"rompehielos", 77)
	var partida: Partida = Partida.new()
	partida.historia = historia
	var fallos: PackedStringArray = []
	if not DatosEventos.EVENTOS.has(DatosPersonajes.EVENTO_RESCATE):
		fallos.append("falta el evento de rescate")
	# Con alguien por rescatar el evento puede salir; sin nadie, nunca.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var sale: bool = false
	for semilla: int in range(400):
		rng.seed = semilla
		sale = sale or Sucesos.elegir(partida, rng) == DatosPersonajes.EVENTO_RESCATE
	if not sale:
		fallos.append("el rescate no sale nunca habiendo alguien en cuarentena")
	var contexto: Dictionary = {"respuesta": []}
	Sucesos.aplicar_uno({"t": "rescate"}, partida, rng, contexto)
	if not "artillera" in historia["personajes"] or not DatosPersonajes.desbloqueada(historia, Juego.meta, &"artillera"):
		fallos.append("el rescate libera a la Artillera")
	if (contexto["respuesta"] as Array).is_empty() or (contexto["respuesta"] as Array)[0]["texto"] != DatosPersonajes.frase(&"artillera", "RESCATE"):
		fallos.append("la Artillera dice su frase de rescate")
	Sucesos.aplicar_uno({"t": "rescate"}, partida, rng, contexto)
	if not "ping" in historia["personajes"]:
		fallos.append("el segundo rescate libera a Ping")
	sale = false
	for semilla: int in range(400):
		rng.seed = semilla
		sale = sale or Sucesos.elegir(partida, rng) == DatosPersonajes.EVENTO_RESCATE
	if sale:
		fallos.append("sin nadie en cuarentena el evento no debe salir")
	partida.free()
	Guardado.historia = historia_antes
	Juego.meta = meta_antes
	await arbol.process_frame
	return "" if fallos.is_empty() else "; ".join(fallos)


## Un guardado de antes de V2.2 (v3 sin claves nuevas) sigue con lo que tenía: comunes, la Daemonista comprada y la
## selección recordada; los nuevos empiezan bloqueados salvo que ya cumpla su condición.
func test_guardado_antiguo_conserva_lo_desbloqueado(_arbol: SceneTree) -> String:
	var datos: Dictionary = Guardado.nuevo()
	datos["historia"]["personajes"] = ["daemonista"]
	datos["historia"]["seleccion"] = {"clase": "rootkit", "arma": "latigo", "habilidad": "senuelo"}
	datos["historia"]["skin"] = {"daemonista": "terminal_verde"}
	datos["historia"]["skins"] = ["terminal_verde"]
	datos["meta"]["partidas"] = 5
	datos["meta"]["victorias"] = 0
	if Guardado.escribir(datos, RUTA) != OK:
		return "No se pudo escribir"
	var texto: String = FileAccess.get_file_as_string(RUTA)
	var crudo: Dictionary = JSON.parse_string(texto)
	crudo["historia"].erase("personajes_v22")
	var archivo: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(crudo))
	archivo.close()
	var leido: Dictionary = Guardado.leer(RUTA)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	var historia: Dictionary = leido["historia"]
	var meta: Dictionary = leido["meta"]
	for clase: StringName in [&"rompehielos", &"script_kiddie", &"rootkit", &"daemonista"]:
		if not DatosPersonajes.desbloqueada(historia, meta, clase):
			return "%s debe seguir desbloqueado" % clase
	if not DatosPersonajes.desbloqueada(historia, meta, &"artillera"):
		return "Con 5 partidas jugadas, la Artillera ya está ganada"
	if DatosPersonajes.desbloqueada(historia, meta, &"overflow"):
		return "Overflow sigue bloqueado sin finales"
	if String(historia["seleccion"]["clase"]) != "rootkit" or DatosSkins.skin_de(historia, &"daemonista", meta) != &"terminal_verde":
		return "Selección y skin recordadas"
	return ""


func test_selector_navegacion_vista_y_bloqueados(arbol: SceneTree) -> String:
	var historia_antes: Dictionary = Guardado.historia.duplicate(true)
	var meta_antes: Dictionary = Juego.meta.duplicate(true)
	Guardado.historia["personajes"] = []
	Guardado.historia["logros"] = []
	Juego.meta["victorias"] = 0
	Juego.meta["partidas"] = 0
	Juego.meta["finales"] = []
	Juego.meta["datos"] = 0
	Juego.meta["records_arcade"] = {"infinito": [], "sprint": []}
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 23, true)
	await arbol.process_frame
	main._selector()
	await arbol.process_frame
	await arbol.process_frame
	var fallos: PackedStringArray = []
	var filas: Array[Button] = []
	for nodo: Node in main._caja.find_children("Personaje_*", "Button", true, false):
		filas.append(nodo as Button)
	if filas.size() != DatosClases.ORDEN.size():
		fallos.append("el selector enseña %d personajes" % filas.size())
	for boton: Button in filas:
		var id: StringName = boton.get_meta(&"clase")
		var rareza: String = main.tr("RAREZA_PJ_" + String(DatosPersonajes.rareza(id)).to_upper())
		if not boton.text.contains(rareza):
			fallos.append("%s: la rareza va también en texto" % id)
		var bloqueado: bool = bool(boton.get_meta(&"bloqueada"))
		if bloqueado != (not DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, id)):
			fallos.append("%s: marca de bloqueo" % id)
		if boton.icon == null:
			fallos.append("%s: sin medallón en la lista" % id)
		if _contraste(boton.get_theme_color(&"font_color"), FONDO_PANEL) < 4.5:
			fallos.append("%s: texto de la fila con contraste %.1f:1 (< 4,5)" % [id, _contraste(boton.get_theme_color(&"font_color"), FONDO_PANEL)])
	var fichas: Array[Node] = main._caja.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is SelectorPersonaje.Ficha)
	var vistas: Array[Node] = main._caja.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is PanelesHub.VistaClase)
	if fichas.size() != 1 or vistas.size() != 1:
		fallos.append("una ficha y una vista previa")
	else:
		var ficha: SelectorPersonaje.Ficha = fichas[0]
		var vista: PanelesHub.VistaClase = vistas[0]
		# Navegar hasta el Overflow (bloqueado): la ficha y la vista lo siguen y salen la condición y la silueta.
		var foco: Control = main.get_viewport().gui_get_focus_owner()
		for _i: int in range(DatosClases.ORDEN.size() - 1):
			var evento: InputEventAction = InputEventAction.new()
			evento.action = &"ui_down"
			evento.pressed = true
			Input.parse_input_event(evento)
			await arbol.process_frame
			var suelta: InputEventAction = InputEventAction.new()
			suelta.action = &"ui_down"
			suelta.pressed = false
			Input.parse_input_event(suelta)
			await arbol.process_frame
		foco = main.get_viewport().gui_get_focus_owner()
		if foco == null or foco.get_meta(&"clase", &"") != &"overflow":
			fallos.append("la cruceta no baja hasta el último personaje (%s)" % (str(foco.get_meta(&"clase", &"")) if foco != null else "sin foco"))
		if ficha.clase != &"overflow" or vista.clase != &"overflow" or not vista.bloqueada:
			fallos.append("la ficha y la vista siguen al foco (bloqueado en silueta)")
		if ficha.condicion.text.is_empty() or not ficha.boton_elegir.disabled:
			fallos.append("un bloqueado enseña su condición y no se elige")
		if ficha.condicion.get_index() > ficha.estilo.get_index() or _contraste(ficha.condicion.get_theme_color(&"font_color"), FONDO_PANEL) < 4.5:
			fallos.append("la condición va bajo el nombre, antes del resto, en color de aviso legible")
		if vista.animacion_actual() != &"quieto" or not vista.escenario or vista.custom_minimum_size.x < 300.0:
			fallos.append("el bloqueado se anima en reposo sobre el escenario grande")
		ficha.mostrar(&"script_kiddie")
		if ficha.icono_arma.texture == null or ficha.icono_habilidad.texture == null or ficha.arma.text.is_empty() or ficha.habilidad.text.is_empty():
			fallos.append("ficha del arma y la habilidad con icono y texto")
		if ficha.retrato.texture == null or ficha.mote.text.is_empty() or ficha.estilo.text.is_empty():
			fallos.append("retrato, mote y estilo")
		# Vista previa animada: reposo → ataque → habilidad.
		var vistas_anim: Dictionary = {}
		for paso: int in range(32):
			vista._tiempo = paso * DatosArte.SELECTOR_CICLO / 32.0
			vistas_anim[vista.animacion_actual()] = true
		if not (vistas_anim.has(&"quieto") and vistas_anim.has(&"atacar") and vistas_anim.has(&"habilidad")):
			fallos.append("la vista previa no pasa por reposo, ataque y habilidad")
	# Cabe en 1280×720 (y por tanto en 1280×800), también con el texto al 150 %.
	for escala: float in [1.0, 1.5]:
		Tema.fijar_texto(escala, false)
		main._selector()
		await arbol.process_frame
		await arbol.process_frame
		var panel: Control = main._panel.get_child(0) as Control
		var minimo: Vector2 = panel.get_combined_minimum_size()
		if minimo.x > 1280.0 or minimo.y > 720.0:
			fallos.append("el selector no cabe en 1280×720 con texto ×%.1f (%s)" % [escala, str(minimo)])
	Tema.fijar_texto(1.0, false)
	# «Skins» abre el Armario y Volver regresa al selector con el mismo personaje.
	var fichas_skins: Array[Node] = main._caja.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is SelectorPersonaje.Ficha)
	if not fichas_skins.is_empty():
		var ficha_skins: SelectorPersonaje.Ficha = fichas_skins[0]
		ficha_skins.mostrar(&"rootkit")
		ficha_skins.boton_skins.pressed.emit()
		await arbol.process_frame
		main._atras_panel.call()
		await arbol.process_frame
		var de_vuelta: Array[Node] = main._caja.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is SelectorPersonaje.Ficha)
		if de_vuelta.is_empty() or (de_vuelta[0] as SelectorPersonaje.Ficha).clase != &"rootkit":
			fallos.append("al cerrar el Armario se vuelve al selector")
		if PanelesHub.volver_armario.is_valid():
			fallos.append("el Armario abierto desde el hub vuelve al hub")
	main.free()
	arbol.paused = false
	Guardado.historia = historia_antes
	Juego.meta = meta_antes
	return "" if fallos.is_empty() else "; ".join(fallos)


## Recarga de cada habilidad nueva: al usarla queda su enfriamiento de datos.
func test_recarga_de_las_habilidades_nuevas(arbol: SceneTree) -> String:
	for clase: StringName in NUEVOS:
		var escena: Node2D = _escena(arbol, DatosArmas.base_arma(clase))
		var jugador: Jugador = escena.jugador
		escena.blanco(Vector2(60, 0))
		jugador._usar_habilidad()
		var esperado: float = float(DatosArmas.HABILIDADES[DatosArmas.base_habilidad(clase)]["enfriamiento"]) * jugador.estadisticas.obtener(&"enfriamiento")
		var recarga: float = jugador.habilidad_restante
		escena.free()
		if not is_equal_approx(recarga, esperado):
			return "%s: recarga %.1f (se esperaba %.1f)" % [clase, recarga, esperado]
	return ""


func test_mortero_area_y_asentada(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"mortero")
	var jugador: Jugador = escena.jugador
	var blanco: Enemigo = escena.blanco(Vector2(60, 0))
	var vecino: Enemigo = escena.blanco(Vector2(60, 18))
	var lejos: Enemigo = escena.blanco(Vector2(60, 90))
	await escena.esperar(arbol, 1)
	jugador.velocity = Vector2.ZERO
	await escena.atacar(arbol, Vector2.RIGHT, 20)
	var quieta: float = escena.perdido(blanco)
	var area: bool = escena.perdido(vecino) > 0.0 and escena.perdido(lejos) == 0.0
	jugador.velocity = Vector2(150, 0)
	await escena.atacar(arbol, Vector2.RIGHT, 20)
	var moviendo: float = escena.perdido(blanco) - quieta
	escena.free()
	if not area:
		return "El obús daña en área (al vecino sí, al lejano no)"
	var dano: float = float(DatosArmas.ARMAS[&"mortero"]["dano"])
	if not is_equal_approx(quieta, dano * (1.0 + DatosPersonajes.ASENTADA_DANO)) or not is_equal_approx(moviendo, dano):
		return "Asentada: quieta %.1f, moviéndose %.1f" % [quieta, moviendo]
	return ""


func test_bombardeo_avisa_y_cae(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"mortero", &"bombardeo")
	var jugador: Jugador = escena.jugador
	var blanco: Enemigo = escena.blanco(Vector2(DatosPersonajes.BOMBARDEO_DISTANCIA, 0))
	await escena.esperar(arbol, 1)
	jugador._habilidad.ejecutar(jugador)
	var zonas: Array[Node] = escena.get_children().filter(func(n: Node) -> bool: return n.has_method(&"_caer"))
	if zonas.size() != 1:
		escena.free()
		return "El bombardeo marca una zona"
	var zona: Node2D = zonas[0]
	zona.avanzar(DatosPersonajes.BOMBARDEO_AVISO * 0.5)
	var antes_del_aviso: float = escena.perdido(blanco)
	var obuses: int = int(zona.obuses)
	for _i: int in range(40):
		if is_instance_valid(zona) and not zona.is_queued_for_deletion():
			zona.avanzar(0.05)
	var dano: float = escena.perdido(blanco)
	escena.free()
	if antes_del_aviso > 0.0:
		return "No cae nada durante el aviso"
	if obuses != DatosPersonajes.BOMBARDEO_OBUSES or dano <= 0.0:
		return "Caen %d obuses y dañan la zona (%.1f)" % [DatosPersonajes.BOMBARDEO_OBUSES, dano]
	return ""


func test_bujia_corriendo_y_estela_del_dash(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"bujia")
	var jugador: Jugador = escena.jugador
	var blanco: Enemigo = escena.blanco(Vector2(15, 0))
	await escena.esperar(arbol, 1)
	jugador.velocity = Vector2.ZERO
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var quieto: float = escena.perdido(blanco)
	jugador.velocity = Vector2(200, 0)
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var corriendo: float = escena.perdido(blanco) - quieto
	# Estela: un dash que pasa por encima de otro enemigo lo daña.
	var pisado: Enemigo = escena.blanco(Vector2(-60, 40))
	var estela: EstelaPing = jugador._ataque.estela
	jugador._dash_restante = DatosClases.DASH_DURACION
	jugador.global_position = Vector2(-60, 40)
	estela.avanzar(DatosPersonajes.ESTELA_PASO)
	jugador._dash_restante = 0.0
	estela.avanzar(DatosPersonajes.ESTELA_TICK)
	var quemado: float = escena.perdido(pisado)
	var jitter: bool = estela.jitter_listo()
	escena.free()
	if not is_equal_approx(corriendo, quieto * (1.0 + DatosPersonajes.BUJIA_BONO)):
		return "Bujía: corriendo pega +%d %% (%.1f frente a %.1f)" % [roundi(DatosPersonajes.BUJIA_BONO * 100.0), corriendo, quieto]
	if quemado <= 0.0:
		return "La estela del dash daña a quien la pisa"
	return "" if jitter else "Tras el dash, el siguiente golpe cuenta como Jitter"


func test_estela_golpea_todas_las_bajas_y_maniquies(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"ping", 51)
	var sala: Sala = Sala.new()
	sala.tipo = &"combate"
	sala.clase = &"ping"
	sala.control = ControlFuente.new()
	arbol.root.add_child(sala)
	sala.set_physics_process(false)
	var posicion: Vector2 = sala.jugador.global_position
	sala._aparecer(&"escaner", posicion)
	sala._aparecer(&"escaner", posicion)
	var enemigos: Array[Enemigo] = sala._enemigos.duplicate()
	for enemigo: Enemigo in enemigos:
		enemigo.set_physics_process(false)
		enemigo.salud.vida = 1.0
	var hub: Node2D = Node2D.new()
	sala.add_child(hub)
	var maniqui: Hub.Maniqui = Hub.Maniqui.new()
	maniqui.objetivo = sala.jugador
	hub.add_child(maniqui)
	maniqui.global_position = posicion
	maniqui.set_physics_process(false)
	var vida_maniqui: float = maniqui.salud.vida
	var estela: EstelaPing = EstelaPing.crear(sala.jugador)
	estela.soltar(posicion)
	var alcanzados: int = estela.quemar()
	var correcto: bool = alcanzados == 3 and sala._enemigos.is_empty() and maniqui.salud.vida < vida_maniqui
	sala.free()
	return "" if correcto else "La estela omitió una baja o el maniquí (%d impactos)" % alcanzados


func test_cero_ms_frena_enemigos_y_balas(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"bujia", &"cero_ms")
	var jugador: Jugador = escena.jugador
	var cerca: Enemigo = escena.blanco(Vector2(80, 0))
	var lejos: Enemigo = escena.blanco(Vector2(DatosPersonajes.CERO_RADIO + 60.0, 0))
	var bala: Proyectil = Proyectil.new()
	bala.configurar(Vector2(50, 30), Vector2.LEFT, 100.0, Golpe.new(5.0, cerca), false)
	escena.add_child(bala)
	await escena.esperar(arbol, 1)
	jugador._habilidad.ejecutar(jugador)
	var lag: bool = cerca.salud.estados.tiene(&"lag") and not lejos.salud.estados.tiene(&"lag")
	var lenta: bool = is_equal_approx(bala.rapidez, 100.0 * DatosPersonajes.CERO_BALAS)
	var sin_dano: bool = escena.perdido(cerca) == 0.0
	escena.free()
	if not lag:
		return "0 ms: Lag a los cercanos (no a los lejanos)"
	if not lenta:
		return "0 ms: las balas enemigas se ralentizan"
	return "" if sin_dano else "0 ms no hace daño"


func test_baliza_planta_y_enlaza(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"baliza")
	var jugador: Jugador = escena.jugador
	var directo: Enemigo = escena.blanco(Vector2(40, 0))
	await escena.esperar(arbol, 1)
	await escena.atacar(arbol, Vector2.RIGHT, 8)
	var golpea: bool = escena.perdido(directo) > 0.0
	var balizas: Array[Node] = jugador.get_tree().get_nodes_in_group(&"balizas_geometra")
	if balizas.size() != 1 or not golpea:
		escena.free()
		return "La baliza golpea y planta un nodo (%d)" % balizas.size()
	# Dos balizas en vertical con un enemigo entre medias: el rayo le daña.
	var cruzado: Enemigo = escena.blanco(Vector2(-80, 0))
	var a: Node2D = load("res://src/jugador/ataque_baliza.gd").plantar(jugador, Vector2(-80, -40))
	var b: Node2D = load("res://src/jugador/ataque_baliza.gd").plantar(jugador, Vector2(-80, 40))
	var dano: int = b.enlazar()
	var golpe_rayo: float = escena.perdido(cruzado)
	var enlazada: bool = a != null and b.enlazada()
	# Máximo de balizas: la más vieja se retira.
	for i: int in range(DatosPersonajes.BALIZA_MAXIMO + 2):
		load("res://src/jugador/ataque_baliza.gd").plantar(jugador, Vector2(200 + i * 10, 200))
	await escena.esperar(arbol, 1)
	var vivas: int = jugador.get_tree().get_nodes_in_group(&"balizas_geometra").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
	escena.free()
	if dano != 1 or golpe_rayo <= 0.0 or not enlazada:
		return "El rayo entre balizas daña a quien lo cruza (%d, %.1f)" % [dano, golpe_rayo]
	return "" if vivas == DatosPersonajes.BALIZA_MAXIMO else "Como mucho %d balizas a la vez (%d)" % [DatosPersonajes.BALIZA_MAXIMO, vivas]


func test_chmod_frena_dana_y_cura(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"baliza", &"chmod")
	var jugador: Jugador = escena.jugador
	var dentro: Enemigo = escena.blanco(Vector2(DatosPersonajes.CHMOD_DISTANCIA, 0))
	var fuera: Enemigo = escena.blanco(Vector2(DatosPersonajes.CHMOD_DISTANCIA + DatosPersonajes.CHMOD_RADIO + 40.0, 0))
	await escena.esperar(arbol, 1)
	jugador.salud.vida = jugador.salud.maxima() * 0.5
	jugador._habilidad.ejecutar(jugador)
	var zonas: Array[Node] = escena.get_children().filter(func(n: Node) -> bool: return n.has_method(&"aplicar") and n.get(&"tics") != null)
	if zonas.size() != 1:
		escena.free()
		return "chmod crea una zona"
	var zona: Node2D = zonas[0]
	zona.global_position = Vector2(DatosPersonajes.CHMOD_DISTANCIA * 0.5, 0)
	zona.aplicar()
	var dano: bool = escena.perdido(dentro) > 0.0 and dentro.salud.estados.tiene(&"lag") and escena.perdido(fuera) == 0.0
	var cura: bool = float(zona.curado) > 0.0
	escena.free()
	if not dano:
		return "chmod: Lag y daño dentro, nada fuera"
	return "" if cura else "chmod cura a la Geómetra dentro de la zona"


func test_revolver_y_pasiva_de_riesgo(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"revolver")
	var jugador: Jugador = escena.jugador
	var blanco: Enemigo = escena.blanco(Vector2(40, 0))
	await escena.esperar(arbol, 1)
	await escena.atacar(arbol, Vector2.RIGHT, 8)
	var llena: float = escena.perdido(blanco)
	jugador.salud.vida = jugador.salud.maxima() * 0.25
	await escena.atacar(arbol, Vector2.RIGHT, 8)
	var tocada: float = escena.perdido(blanco) - llena
	var critico_extra: float = jugador._crear_golpe(10.0).critico_dano - jugador.estadisticas.obtener(&"critico_dano")
	escena.free()
	if llena <= 0.0:
		return "El revólver no hizo daño"
	if not is_equal_approx(tocada, llena * (1.0 + 0.75 * DatosPersonajes.RIESGO_MAXIMO)):
		return "Desbordamiento: con 25 %% de vida, +75 %% (%.1f frente a %.1f)" % [tocada, llena]
	return "" if critico_extra >= DatosPersonajes.RIESGO_CRITICO_DANO else "Overflow lleva daño de crítico extra"


func test_doble_o_nada(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"revolver", &"doble_o_nada")
	var jugador: Jugador = escena.jugador
	var poder: AccionClase = jugador._habilidad
	var resultados: Dictionary = {}
	var fallos: PackedStringArray = []
	for semilla: int in range(12):
		Juego.rng.seed = semilla
		jugador.salud.vida = jugador.salud.maxima()
		jugador.salud.invulnerabilidad = 0.0
		var antes: float = jugador.salud.vida
		poder.ejecutar(jugador)
		var pago: float = antes - jugador.salud.vida
		if not is_equal_approx(pago, antes * DatosPersonajes.DOBLE_COSTE):
			fallos.append("paga el %d %% de la vida (%.1f)" % [roundi(DatosPersonajes.DOBLE_COSTE * 100.0), pago])
			break
		var extra: float = jugador.estadisticas.obtener(&"dano") - 1.0
		var esperado: float = DatosPersonajes.DOBLE_GANA_DANO if poder.ultimo_gano else DatosPersonajes.DOBLE_PIERDE_DANO
		if not is_equal_approx(extra, esperado):
			fallos.append("daño extra %.2f (se esperaba %.2f)" % [extra, esperado])
			break
		resultados[poder.ultimo_gano] = true
	if resultados.size() != 2:
		fallos.append("en 12 tiradas debe ganar y perder alguna vez")
	# Nunca mata: con 1 de vida no paga nada.
	jugador.salud.vida = 1.0
	poder.ejecutar(jugador)
	if jugador.salud.vida < 1.0:
		fallos.append("doble o nada no puede matar")
	# Martingala: cada derrota seguida sube la probabilidad.
	escena.aplicar(&"martingala", 1)
	poder.derrotas_seguidas = 2
	if not is_equal_approx(poder.probabilidad(jugador), DatosPersonajes.DOBLE_PROBABILIDAD + 2 * DatosExploits.valor(&"martingala", 1)):
		fallos.append("Martingala suma probabilidad por derrota")
	escena.free()
	return "" if fallos.is_empty() else "; ".join(fallos)


## Exclusivos de los personajes nuevos: solo salen a su clase y cambian lo que dicen.
func test_exclusivos_de_los_nuevos(arbol: SceneTree) -> String:
	for clase: StringName in NUEVOS:
		for id: StringName in DatosExploits.exclusivos(clase):
			for otra: StringName in DatosClases.ORDEN:
				if otra != clase and DatosExploits.permitido(id, otra):
					return "%s sale a %s" % [id, otra]
	var escena: Node2D = _escena(arbol, &"mortero", &"bombardeo")
	var jugador: Jugador = escena.jugador
	var radio: float = load("res://src/jugador/ataque_mortero.gd").radio_explosion(jugador)
	escena.aplicar(&"carga_hueca", 1)
	escena.aplicar(&"fuego_cobertura", 1)
	var radio_hueco: float = load("res://src/jugador/ataque_mortero.gd").radio_explosion(jugador)
	jugador._habilidad.ejecutar(jugador)
	var zona: Node = escena.get_children().filter(func(n: Node) -> bool: return n.has_method(&"_caer"))[0]
	var obuses: int = int(zona.obuses)
	escena.free()
	if not is_equal_approx(radio_hueco, radio * (1.0 + DatosExploits.valor(&"carga_hueca", 1))):
		return "Carga hueca agranda la explosión"
	if obuses != DatosPersonajes.BOMBARDEO_OBUSES + roundi(DatosExploits.valor(&"fuego_cobertura", 1)):
		return "Fuego de cobertura suma obuses"
	escena = _escena(arbol, &"bujia")
	jugador = escena.jugador
	var estela: EstelaPing = EstelaPing.crear(jugador)
	var base: float = estela.dano_tic()
	escena.aplicar(&"estela_ionica", 1)
	var ionica: float = estela.dano_tic()
	escena.free()
	if not is_equal_approx(ionica, base * (1.0 + DatosExploits.valor(&"estela_ionica", 1))):
		return "Estela iónica sube el daño de la estela"
	escena = _escena(arbol, &"baliza", &"chmod")
	jugador = escena.jugador
	var maximo: int = load("res://src/jugador/ataque_baliza.gd").maximo_balizas(jugador)
	escena.aplicar(&"malla_densa", 1)
	var mas: int = load("res://src/jugador/ataque_baliza.gd").maximo_balizas(jugador)
	escena.aplicar(&"permisos_777", 1)
	jugador._habilidad.ejecutar(jugador)
	var zona_chmod: Node = escena.get_children().filter(func(n: Node) -> bool: return n.get(&"tics") != null)[0]
	var radio_chmod: float = float(zona_chmod.radio)
	escena.free()
	if mas != maximo + 1:
		return "Malla densa: una baliza más"
	if not is_equal_approx(radio_chmod, DatosPersonajes.CHMOD_RADIO * (1.0 + DatosExploits.valor(&"permisos_777", 1))):
		return "Permisos 777 agranda chmod"
	var sin: Vector2 = DatosPersonajes.riesgo(&"overflow", 0.3, 0.0)
	var con: Vector2 = DatosPersonajes.riesgo(&"overflow", 0.3, DatosExploits.valor(&"all_in", 1))
	var alto: Vector2 = DatosPersonajes.riesgo(&"overflow", 0.9, DatosExploits.valor(&"all_in", 1))
	if not is_equal_approx(con.y - sin.y, DatosExploits.valor(&"all_in", 1)) or not is_equal_approx(alto.y, sin.y):
		return "All-in: más crítico solo con poca vida"
	if DatosPersonajes.riesgo(&"rootkit", 0.1) != Vector2(1.0, 0.0):
		return "La pasiva de riesgo es solo de Overflow"
	return ""
