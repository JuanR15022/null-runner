extends RefCounted

func test_idiomas(arbol: SceneTree) -> String:
	var nodo: Node = arbol.root.get_node("Ajustes")
	var espanol: bool = TranslationServer.get_locale() == "es" and nodo.tr("HUD_SALIDA") == "SALA DESPEJADA"
	TranslationServer.set_locale("en")
	var ingles: bool = nodo.tr("HUD_SALIDA") == "ROOM CLEARED"
	TranslationServer.set_locale("es")
	return "" if espanol and ingles else "El CSV debe cargar ambos idiomas y empezar en español"


func test_efectos_y_sonido_en_headless(arbol: SceneTree) -> String:
	var efectos: Node = arbol.root.get_node("Efectos")
	var sonido: Node = arbol.root.get_node("Sonido")
	var escala: float = Engine.time_scale
	efectos.call(&"hit_stop", 90.0)
	efectos.call(&"particulas", &"muerte", Vector2.ZERO)
	efectos.call(&"numero_dano", Vector2.ZERO, 10.0, true)
	sonido.call(&"sfx", &"no_existe")
	sonido.call(&"musica", &"no_existe")
	var correcto: bool = Engine.time_scale == escala and sonido.get_child_count() == 0
	return "" if correcto else "Los efectos y el audio ausente deben ser seguros en headless"

func test_fin_del_hit_stop_restaura_escala(arbol: SceneTree) -> String:
	var efectos: Node = arbol.root.get_node("Efectos")
	var original: float = Engine.time_scale
	Engine.time_scale = 1.75
	# Ejercita el temporizador real; la entrada pública omite efectos en headless.
	efectos.call("_iniciar_impacto", 5.0)
	var ralentizado: bool = Engine.time_scale < 1.0
	await arbol.create_timer(0.03, true, false, true).timeout
	while efectos.get("_pausa_impacto") != null:
		await arbol.process_frame
	var correcto: bool = ralentizado and is_equal_approx(Engine.time_scale, 1.75)
	Engine.time_scale = original
	return "" if correcto else "El impacto perdió la escala previa"

func test_claves_dinamicas_y_sacudida(_arbol: SceneTree) -> String:
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var claves: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() == 3 and not fila[1].is_empty() and not fila[2].is_empty():
			claves[fila[0]] = true
	var necesarias: Array = DatosExploits.CATALOGO.keys() + DatosArtefactos.CATALOGO + DatosZonas.JEFES
	for zona: int in range(1, DatosZonas.ESCALA.size() + 1):
		necesarias.append("ZONA_%d" % zona)
	for id: StringName in necesarias:
		if not claves.has(String(id).to_upper()):
			return "Falta la traducción de %s" % id
	Efectos._iniciar_sacudida(4, 0.2)
	var desvio: Vector2 = Efectos.avanzar_sacudida(0.05)
	return "" if desvio != Vector2.ZERO and Efectos.avanzar_sacudida(0.2) == Vector2.ZERO else "Duración de la sacudida"
