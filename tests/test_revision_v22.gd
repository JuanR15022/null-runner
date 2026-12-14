extends RefCounted

## Revisión de otra familia de la v2.2 (docs/tareas/revision-v2-2.md): GPT-OSS 120B dio 35 observaciones y ninguna
## resultó un fallo tal como la escribió. Estas pruebas dejan fijadas, ejecutando el código, las que marcó como P1 o que
## habrían sido graves de ser ciertas: si alguien cambia los datos o la lógica de forma que pasen a ser verdad, saltan
## aquí. Al fijar la del preset salió un fallo vecino real (B-051): la primera prueba es la suya.

const PROPIO: String = "user://test_revision_v22.ajustes.json"


func _borrar_propio() -> void:
	for sufijo: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(PROPIO + sufijo):
			DirAccess.remove_absolute(PROPIO + sufijo)


## B-051: ajustes.json con un tipo que no toca en una clave que no está en el esquema del guardado («preset» y las dos
## del minimapa) se cargaba tal cual, y leerla después daba error de guion (al arrancar y en la HUD).
func test_ajustes_con_tipo_equivocado_fuera_del_esquema(_arbol: SceneTree) -> String:
	_borrar_propio()
	var previo: Dictionary = {"valores": Ajustes.valores.duplicate(true), "archivo": Ajustes.archivo_ajustes, "persistir": Ajustes.persistir}
	var fallos: PackedStringArray = []
	Ajustes.persistir = false
	Ajustes.archivo_ajustes = PROPIO
	Ajustes.valores = Guardado.nuevo()["ajustes"]
	Ajustes.valores["preset"] = "medio"
	var archivo: FileAccess = FileAccess.open(PROPIO, FileAccess.WRITE)
	archivo.store_string(JSON.stringify({"version": Ajustes.VERSION_AJUSTES, "ajustes": {"preset": 7, "minimapa_tamano": 3,
		"minimapa_visible": true, "luces_max": 20}}))
	archivo.close()
	if not Ajustes.cargar_archivo():
		fallos.append("no leyó el archivo")
	if int(Ajustes.valores.get("luces_max", 0)) != 20:
		fallos.append("no cargó la clave válida")
	if not Ajustes.valores.get("preset") is String or String(Ajustes.valores["preset"]) != "medio":
		fallos.append("preset cargado con tipo equivocado: %s" % str(Ajustes.valores.get("preset")))
	for clave: String in ["minimapa_tamano", "minimapa_visible"]:
		if Ajustes.valores.has(clave) and not Ajustes.valores[clave] is String:
			fallos.append("%s cargado con tipo equivocado: %s" % [clave, str(Ajustes.valores[clave])])
	# Lo mismo si llega dentro de los ajustes del guardado (antes de migrar): se descarta al arrancar.
	var del_guardado: Dictionary = {"preset": 7.0, "minimapa_tamano": "grande", "minimapa_visible": false, "luces_max": 40}
	Ajustes.descartar_tipos_invalidos(del_guardado)
	if del_guardado.has("preset") or del_guardado.has("minimapa_visible") or String(del_guardado.get("minimapa_tamano", "")) != "grande" or not del_guardado.has("luces_max"):
		fallos.append("descartar_tipos_invalidos: %s" % str(del_guardado))
	Ajustes.valores = previo["valores"]
	Ajustes.archivo_ajustes = previo["archivo"]
	Ajustes.persistir = previo["persistir"]
	_borrar_propio()
	return "; ".join(fallos)


func _rueda() -> InputEventMouseButton:
	var evento: InputEventMouseButton = InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_WHEEL_UP
	evento.pressed = true
	return evento


## b2_jugador P1: «cambiar_arma_nuevo nunca se reinicia»: la rueda vale para una sola lectura (control_humano.gd, leer()).
func test_rueda_cambia_de_arma_una_sola_lectura(arbol: SceneTree) -> String:
	var actor: CharacterBody2D = CharacterBody2D.new()
	arbol.root.add_child(actor)
	var ctrl: ControlHumano = ControlHumano.new()
	ctrl.recibir_evento(_rueda())
	ctrl.leer(actor)
	var primera: bool = ctrl.cambiar_arma_nuevo
	ctrl.leer(actor)
	var segunda: bool = ctrl.cambiar_arma_nuevo
	ctrl.leer(actor)
	var tercera: bool = ctrl.cambiar_arma_nuevo
	actor.free()
	if not primera:
		return "La rueda del ratón no pidió cambiar de arma"
	if segunda or tercera:
		return "La rueda del ratón sigue pidiendo cambiar de arma en las lecturas siguientes"
	return ""


## c_enemigos P1: «módulo por cero si cada = 0»: ninguna variante de zona llega al módulo con menos de 1.
func test_variante_cada_nunca_es_cero(_arbol: SceneTree) -> String:
	for zona: int in range(0, DatosZonas.VARIANTES.size() + 2):
		for tipo: StringName in DatosZonas.VARIANTES[clampi(zona, 1, DatosZonas.VARIANTES.size()) - 1]:
			for sala: int in range(0, DatosZonas.VARIANTE_SALA_DURA + 4):
				for sobrecarga: bool in [false, true]:
					var fila: Dictionary = DatosZonas.variante(zona, tipo, sala, sobrecarga)
					if StringName(fila.get("estado", &"")) != &"" and int(fila.get("cada", 1)) < 1:
						return "Variante %s de la zona %d (sala %d): cada = %s" % [tipo, zona, sala, str(fila.get("cada"))]
	return ""


## c_enemigos P2: «un patrón sin "aviso" rompe al jefe»: todos lo tienen, también tras copiar clase o arma.
func test_patrones_de_jefe_tienen_aviso(_arbol: SceneTree) -> String:
	var armas: Array[StringName] = [&"", &"arma_que_no_existe"]
	armas.append_array(DatosJefes.COPIAS_ARMA.keys())
	armas.append_array(DatosArmas.ARMAS.keys())
	var clases: Array[StringName] = [&"clase_que_no_existe"]
	clases.append_array(DatosClases.ORDEN)
	for patron: StringName in DatosJefes.PATRONES:
		for clase: StringName in clases:
			for arma: StringName in armas:
				var datos: Dictionary = Jefe.datos_patron(patron, clase, arma)
				var aviso: Variant = datos.get("aviso")
				if not (aviso is float or aviso is int) or float(aviso) <= 0.0:
					return "Patrón %s (clase %s, arma %s) sin aviso válido: %s" % [patron, clase, arma, str(aviso)]
	return ""


## a_guardado P2: «la versión como float (3.0) invalida el guardado»: el JSON siempre la devuelve float y vale.
func test_guardado_acepta_la_version_como_float(_arbol: SceneTree) -> String:
	var datos: Dictionary = Guardado.nuevo()
	datos["version"] = float(Guardado.VERSION)
	if not Guardado._valido(datos):
		return "Un guardado con la versión %.1f (float) se rechaza" % float(Guardado.VERSION)
	datos["version"] = Guardado.VERSION + 1
	if Guardado._valido(datos):
		return "Un guardado de una versión posterior se acepta"
	return ""


## a_guardado P2: «el preset puede quedar sin validar»: salga por donde salga, es uno de la lista o «personalizado».
func test_preset_al_arrancar_siempre_valido(_arbol: SceneTree) -> String:
	for inicial: Variant in [null, "", "no_existe"]:
		for detectar: bool in [false, true]:
			for recomendado: String in ["", "no_existe", DatosGraficos.PRESETS_ORDEN[0]]:
				var vals: Dictionary = {}
				if inicial != null:
					vals["preset"] = inicial
				var elegido: String = Ajustes.preparar_preset(vals, detectar, recomendado)
				if not (DatosGraficos.PRESETS.has(elegido) or elegido == DatosGraficos.PERSONALIZADO) or String(vals.get("preset", "")) != elegido:
					return "Preset «%s» (inicial %s, detectar %s, recomendado «%s»)" % [elegido, str(inicial), str(detectar), recomendado]
	return ""


## b1_combate P2: «radios parecidos comparten forma de colisión»: una forma por radio exacto.
func test_forma_de_bala_por_radio_exacto(_arbol: SceneTree) -> String:
	var a: CircleShape2D = Proyectil.forma_circulo(0.99)
	var b: CircleShape2D = Proyectil.forma_circulo(1.0)
	if a == b or not is_equal_approx(a.radius, 0.99) or not is_equal_approx(b.radius, 1.0):
		return "Radios 0,99 y 1,00 comparten forma (%.2f / %.2f)" % [a.radius, b.radius]
	if Proyectil.forma_circulo(1.0) != b:
		return "El mismo radio no reutiliza su forma"
	return ""
