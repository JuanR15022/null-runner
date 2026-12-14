extends RefCounted

## V2.2 (listo para Steam): cinco buses de audio (maestro, música, efectos, interfaz y voces) con su volumen guardado,
## efectos enrutados por categoría desde DatosSonido, silencio al perder el foco y la sección Sonido con todo.


func test_cinco_buses_con_volumen(_arbol: SceneTree) -> String:
	var previo: Dictionary = Ajustes.valores.duplicate(true)
	var persistir: bool = Ajustes.persistir
	Ajustes.persistir = false
	var fallos: PackedStringArray = []
	var volumenes: Dictionary = {"vol_master": 0.6, "vol_musica": 0.5, "vol_sfx": 0.4, "vol_interfaz": 0.3, "vol_voces": 0.2}
	for clave: String in volumenes:
		Ajustes.cambiar(clave, volumenes[clave])
	for bus: StringName in DatosSonido.BUSES:
		var indice: int = AudioServer.get_bus_index(bus)
		if indice < 0:
			fallos.append("falta el bus %s" % bus)
			continue
		if not is_equal_approx(AudioServer.get_bus_volume_linear(indice), float(volumenes[DatosSonido.BUSES[bus]])):
			fallos.append("%s a %s" % [bus, AudioServer.get_bus_volume_linear(indice)])
		if bus != DatosSonido.BUS_MAESTRO and AudioServer.get_bus_send(indice) != DatosSonido.BUS_MAESTRO:
			fallos.append("%s no va al maestro" % bus)
	# Un guardado antiguo (sin las claves nuevas) carga con interfaz y voces al 100 %.
	var antiguo: Dictionary = Guardado.nuevo()
	(antiguo["ajustes"] as Dictionary).erase("vol_interfaz")
	(antiguo["ajustes"] as Dictionary).erase("vol_voces")
	var migrado: Dictionary = Guardado._migrar(antiguo)
	if not is_equal_approx(float(migrado["ajustes"].get("vol_interfaz", 0.0)), 1.0) or not is_equal_approx(float(migrado["ajustes"].get("vol_voces", 0.0)), 1.0):
		fallos.append("claves nuevas sin valor por defecto")
	Ajustes.valores.clear()
	Ajustes.valores.merge(previo)
	Ajustes.aplicar(false)
	Ajustes.persistir = persistir
	return "; ".join(fallos)


func test_efectos_por_categoria(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var casos: Dictionary = {&"menu_mover": &"Interfaz", &"menu_aceptar": &"Interfaz", &"pausa": &"Interfaz", &"jefe_aviso": &"Interfaz",
		&"dialogo_letra": &"Voces", &"dialogo_avanza": &"Voces", &"disparo": &"SFX", &"explosion": &"SFX", &"no_existe": &"SFX"}
	for id: StringName in casos:
		if Sonido.bus_de(id) != casos[id]:
			fallos.append("%s va a %s" % [id, Sonido.bus_de(id)])
	# Todo lo enrutado existe de verdad como efecto.
	for id: StringName in DatosSonido.BUS_DE:
		if not ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % id):
			fallos.append("%s no es un efecto" % id)
		if not DatosSonido.BUS_DE[id] in DatosSonido.BUSES:
			fallos.append("%s a un bus que no existe" % id)
	return "; ".join(fallos)


func test_silencio_y_pausa_al_perder_el_foco(_arbol: SceneTree) -> String:
	var previo: Dictionary = Ajustes.valores.duplicate(true)
	var fallos: PackedStringArray = []
	var maestro: int = AudioServer.get_bus_index(DatosSonido.BUS_MAESTRO)
	Ajustes.valores["silenciar_foco"] = true
	if not Sonido.silenciar_por_foco(true) or not AudioServer.is_bus_mute(maestro):
		fallos.append("no se silencia sin foco")
	Sonido.silenciar_por_foco(false)
	if AudioServer.is_bus_mute(maestro):
		fallos.append("no vuelve con el foco")
	Ajustes.valores["silenciar_foco"] = false
	if Sonido.silenciar_por_foco(true) or AudioServer.is_bus_mute(maestro):
		fallos.append("se silencia con el ajuste apagado")
	Sonido.silenciar_por_foco(false)
	var serie: Dictionary = Guardado.nuevo()["ajustes"]
	if not bool(serie["silenciar_foco"]) or not bool(serie["pausa_foco"]):
		fallos.append("de serie deben estar activos")
	Ajustes.valores.clear()
	Ajustes.valores.merge(previo)
	return "; ".join(fallos)


func test_seccion_sonido_completa(arbol: SceneTree) -> String:
	var persistir: bool = Ajustes.persistir
	Ajustes.persistir = false
	var main: PantallaPrincipal = (load("res://src/main.tscn") as PackedScene).instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	PanelOpciones.sonido(main)
	await arbol.process_frame
	var textos: PackedStringArray = []
	for nodo: Node in main._caja.find_children("*", "Label", true, false):
		textos.append((nodo as Label).text)
	var fallos: PackedStringArray = []
	for clave: String in ["OPCION_VOL_MASTER", "OPCION_VOL_MUSICA", "OPCION_VOL_SFX", "OPCION_VOL_INTERFAZ", "OPCION_VOL_VOCES", "OPCION_SILENCIAR_FOCO", "OPCION_PAUSA_FOCO"]:
		if not main.tr(clave) in textos:
			fallos.append("falta %s" % clave)
	if main._caja.find_children("*", "HSlider", true, false).size() != DatosSonido.BUSES.size():
		fallos.append("deslizadores")
	main.free()
	arbol.paused = false
	Ajustes.persistir = persistir
	return "; ".join(fallos)


func test_rotulos_de_sonidos_importantes(_arbol: SceneTree) -> String:
	var previo: Dictionary = Ajustes.valores.duplicate(true)
	var fallos: PackedStringArray = []
	var oidos: Array[String] = []
	var anotar: Callable = func(clave: String) -> void: oidos.append(clave)
	Eventos.aviso.connect(anotar)
	Ajustes.valores["subtitulos"] = false
	if Sonido.rotular(&"jefe_aviso", 1000.0):
		fallos.append("rotula de serie")
	Ajustes.valores["subtitulos"] = true
	if not Sonido.rotular(&"jefe_aviso", 2000.0) or Sonido.rotular(&"jefe_aviso", 2001.0) or not Sonido.rotular(&"jefe_aviso", 2000.0 + DatosSonido.ROTULO_ESPERA):
		fallos.append("espera entre rótulos")
	if Sonido.rotular(&"disparo", 3000.0):
		fallos.append("rotula un disparo")
	if oidos.size() != 2 or oidos[0] != "ROTULO_JEFE":
		fallos.append("avisos: %s" % str(oidos))
	for id: StringName in DatosSonido.ROTULOS:
		if TranslationServer.translate(DatosSonido.ROTULOS[id]) == DatosSonido.ROTULOS[id]:
			fallos.append("%s sin texto" % DatosSonido.ROTULOS[id])
	Eventos.aviso.disconnect(anotar)
	Ajustes.valores.clear()
	Ajustes.valores.merge(previo)
	return "; ".join(fallos)
