extends RefCounted

## Fase 7A1: todos los IDs de sonido referenciados existen en disco, el catálogo de efectos es válido y seguro en headless,
## la variación de tono de Sonido usa su RNG propio sin alterar Juego.rng, y existen las señales/respaldos de presentación.


static func _archivos_gd(carpeta: String, salida: PackedStringArray) -> void:
	for archivo: String in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd"):
			salida.append(carpeta.path_join(archivo))
	for sub: String in DirAccess.get_directories_at(carpeta):
		_archivos_gd(carpeta.path_join(sub), salida)


func test_todos_los_sonidos_existen(_arbol: SceneTree) -> String:
	var archivos: PackedStringArray = []
	_archivos_gd("res://src", archivos)
	var regex_sfx: RegEx = RegEx.new()
	regex_sfx.compile('Sonido\\.sfx\\(\\s*&?"([a-z0-9_]+)"')
	var regex_cine: RegEx = RegEx.new()
	regex_cine.compile('"t":\\s*"sonido"[^\\}]*"id":\\s*&?"([a-z0-9_]+)"')
	var requeridos: Dictionary[String, bool] = {}
	for ruta: String in archivos:
		var texto: String = FileAccess.get_file_as_string(ruta)
		for coincidencia: RegExMatch in regex_sfx.search_all(texto):
			requeridos[coincidencia.get_string(1)] = true
		for coincidencia: RegExMatch in regex_cine.search_all(texto):
			requeridos[coincidencia.get_string(1)] = true
	for clave: StringName in DatosArte.CATALOGO_EFECTOS:
		var fila: Dictionary = DatosArte.CATALOGO_EFECTOS[clave]
		if fila.has("sonido"):
			requeridos[String(fila["sonido"])] = true
	for clave: StringName in DatosSonido.BASE_DB:
		requeridos[String(clave)] = true
	for clave: StringName in DatosSonido.TONO_FIJO:
		requeridos[String(clave)] = true
	for tipo: String in ["xp", "bits", "datos", "vida", "artefacto"]:
		requeridos["recoger_" + tipo] = true
	var faltantes: PackedStringArray = []
	for id: String in requeridos:
		if not FileAccess.file_exists("res://assets/audio/sfx/%s.wav" % id):
			faltantes.append(id)
	faltantes.sort()
	return "" if faltantes.is_empty() else "Faltan .wav de SFX: " + ", ".join(faltantes)


func test_catalogo_efectos_valido_y_seguro_en_headless(arbol: SceneTree) -> String:
	if DatosArte.CATALOGO_EFECTOS.size() < 65:
		return "CATALOGO_EFECTOS incompleto: %d entradas" % DatosArte.CATALOGO_EFECTOS.size()
	var errores: PackedStringArray = []
	for id: StringName in DatosArte.CATALOGO_EFECTOS:
		var fila: Dictionary = DatosArte.CATALOGO_EFECTOS[id]
		if fila.has("particulas") and not DatosArte.PARTICULAS.has(fila["particulas"]):
			errores.append("%s: particula %s inexistente" % [id, fila["particulas"]])
		if fila.has("fx"):
			# 7AF: el sprite de prueba se libera (antes quedaba huérfano y el log acababa con fugas = WARNING).
			var muestra: Node = Fx.crear(fila["fx"])
			if muestra == null:
				errores.append("%s: fx %s no carga" % [id, fila["fx"]])
			else:
				muestra.free()
		if fila.has("sonido") and not FileAccess.file_exists("res://assets/audio/sfx/%s.wav" % String(fila["sonido"])):
			errores.append("%s: sonido %s falta" % [id, fila["sonido"]])
		if fila.has("vibracion"):
			var vib: StringName = fila["vibracion"]
			if not DatosControles.VIBRACION.has(vib) and not DatosArte.VIBRACION_EXTRA.has(vib):
				errores.append("%s: vibracion %s desconocida" % [id, vib])
		if not Efectos.disparar(id, arbol.root, Vector2.ZERO):
			errores.append("%s: Efectos.disparar devolvió false" % id)
	Efectos.destello_luz(arbol.root, Vector2.ZERO, Color.CYAN)
	Fx.lanzar(arbol.root, &"impacto", Vector2.ZERO)
	Particulas.lanzar(arbol.root, &"impacto", Vector2.ZERO)
	if not arbol.get_nodes_in_group(DatosArte.GRUPO_LUCES).is_empty():
		errores.append("Se crearon luces reales en headless")
	return "" if errores.is_empty() else " | ".join(errores)


## 7AF: con los efectos encendidos (forzar) cada receta lanza de verdad sus partículas bajo el padre pedido (no en la
## raíz), respeta el tope de partículas y no toca Juego.rng. La anterior pasaba aunque el efecto no hiciera nada.
func test_catalogo_lanza_lo_que_promete(arbol: SceneTree) -> String:
	var previo: bool = Efectos.forzar
	var e_pantalla: Variant = Ajustes.valores.get("efectos_pantalla", true)
	var sacudida: Variant = Ajustes.valores.get("sacudida", 1.0)
	var semilla: int = Juego.rng.seed
	var estado: int = Juego.rng.state
	Efectos.forzar = true
	Ajustes.valores["efectos_pantalla"] = true
	Ajustes.valores["sacudida"] = 0.0
	var hijos_raiz: int = arbol.root.get_child_count()
	var errores: PackedStringArray = []
	for id: StringName in DatosArte.CATALOGO_EFECTOS:
		var fila: Dictionary = DatosArte.CATALOGO_EFECTOS[id]
		var padre: Node2D = Node2D.new()
		arbol.root.add_child(padre)
		Efectos.disparar(id, padre, Vector2(8.0, 8.0))
		var sistemas: int = 0
		for hijo: Node in padre.get_children():
			if hijo is CPUParticles2D or hijo is GPUParticles2D:
				sistemas += 1
		if sistemas != (1 if fila.has("particulas") else 0):
			errores.append("%s: %d sistemas de partículas" % [id, sistemas])
		padre.free()
	# Tope de partículas sueltas: la 33.ª no sale.
	var lleno: Node2D = Node2D.new()
	arbol.root.add_child(lleno)
	for _i: int in range(DatosArte.PARTICULAS_MAX + 5):
		Particulas.lanzar(lleno, &"impacto", Vector2.ZERO)
	if lleno.get_child_count() != DatosArte.PARTICULAS_MAX:
		errores.append("Tope de partículas no respetado: %d" % lleno.get_child_count())
	lleno.free()
	if arbol.root.get_child_count() != hijos_raiz:
		errores.append("Efectos.disparar dejó nodos en la raíz")
	if Juego.rng.seed != semilla or Juego.rng.state != estado:
		errores.append("Los efectos alteraron Juego.rng")
	# Lo que encendió la receta (hit-stop, glitch, onda, capas de pantalla) se deja como estaba.
	Engine.time_scale = Efectos._escala_previa
	Efectos._fin_impacto = 0
	Efectos._resto = 0.0
	Efectos._sacudida = 0.0
	for rect: Variant in [Efectos._rect_pantalla, Efectos._rect_onda]:
		if is_instance_valid(rect):
			(rect as Node).get_parent().free()
	Efectos._rect_pantalla = null
	Efectos._rect_onda = null
	Efectos._pantalla = null
	Efectos._onda = null
	Efectos._glitch = 0.0
	Efectos._aberracion = 0.0
	Efectos._onda_tiempo = -1.0
	Efectos.forzar = previo
	Ajustes.valores["efectos_pantalla"] = e_pantalla
	Ajustes.valores["sacudida"] = sacudida
	return "" if errores.is_empty() else " | ".join(errores)


## 7AF: un destello con el tope de luces lleno ocupa el hueco de la luz de menos prioridad (y nunca quita una prioritaria).
func test_destello_cede_hueco_sin_pasar_del_tope(arbol: SceneTree) -> String:
	var raiz: Node2D = Node2D.new()
	arbol.root.add_child(raiz)
	var jugador: PointLight2D = Luces.crear(raiz, &"jugador", Vector2.ZERO, Color(0, 0, 0, 0), true)
	for indice: int in range(DatosArte.LUCES_MAX - 1):
		Luces.crear(raiz, &"decoracion", Vector2(indice * 8.0, 0.0), Color(0, 0, 0, 0), true)
	var error: String = ""
	if Luces.encendidas(arbol) != DatosArte.LUCES_MAX:
		error = "Preparación: %d luces encendidas" % Luces.encendidas(arbol)
	elif not Luces._ceder_hueco(arbol, DatosArte.DESTELLO_PRIORIDAD) or Luces.encendidas(arbol) != DatosArte.LUCES_MAX - 1:
		error = "El destello no liberó un hueco"
	elif not jugador.enabled:
		error = "Se apagó la luz del jugador (prioritaria)"
	elif Luces._ceder_hueco(arbol, 1):
		error = "Cedió una luz de prioridad igual o mayor"
	raiz.free()
	return error


func test_tono_variacion_no_toca_rng_juego(_arbol: SceneTree) -> String:
	var semilla_previa: int = Juego.rng.seed
	var estado_previo: int = Juego.rng.state
	var minimo: float = 10.0
	var maximo: float = 0.0
	for _i: int in range(30):
		var t: float = Sonido.tono_efecto(&"disparo", 1.0, false)
		if t < 1.0 - DatosSonido.TONO_VARIACION - 0.001 or t > 1.0 + DatosSonido.TONO_VARIACION + 0.001:
			return "Tono fuera de rango ±%.2f: %f" % [DatosSonido.TONO_VARIACION, t]
		minimo = minf(minimo, t)
		maximo = maxf(maximo, t)
	if is_equal_approx(minimo, maximo):
		return "Sonido.tono_efecto no varió en 30 tiradas"
	if not is_equal_approx(Sonido.tono_efecto(&"menu_aceptar", 1.0, false), 1.0):
		return "Sonido fijo en TONO_FIJO varió sin repetido=true"
	var rep: float = Sonido.tono_efecto(&"menu_aceptar", 1.0, true)
	if rep < 1.0 - DatosSonido.TONO_VARIACION - 0.001 or rep > 1.0 + DatosSonido.TONO_VARIACION + 0.001:
		return "Tono repetido fuera de rango: %f" % rep
	if Juego.rng.seed != semilla_previa or Juego.rng.state != estado_previo:
		return "Sonido.tono_efecto alteró Juego.rng"
	return ""


func test_particulas_cpu_y_vibracion_extra(_arbol: SceneTree) -> String:
	for id: StringName in DatosArte.PARTICULAS:
		var nodo: Node2D = Particulas.crear(id, true)
		if not (nodo is CPUParticles2D):
			if nodo != null:
				nodo.free()
			return "Particulas.crear(%s, true) no devolvió CPUParticles2D" % id
		nodo.free()
	var mando_previo: bool = ControlHumano.mando_activo
	var vib_previa: Variant = Ajustes.valores.get("vibracion", true)
	ControlHumano.mando_activo = true
	Ajustes.valores["vibracion"] = true
	var fallos: PackedStringArray = []
	for motivo: StringName in DatosArte.VIBRACION_EXTRA:
		if not Efectos.vibrar(motivo):
			fallos.append(String(motivo))
	ControlHumano.mando_activo = mando_previo
	Ajustes.valores["vibracion"] = vib_previa
	return "" if fallos.is_empty() else "Efectos.vibrar falló para: " + ", ".join(fallos)


func test_senales_salud_y_estados(_arbol: SceneTree) -> String:
	var estadisticas: Estadisticas = Estadisticas.new({&"vida_max": 100.0})
	var salud: Salud = Salud.new(estadisticas)
	var reg: Dictionary = {"curado": 0.0, "escudo": false, "bloqueado": false, "congelado": false}
	var aplicado_visto: Array[StringName] = []
	var acabado_visto: Array[StringName] = []
	salud.curado.connect(func(c: float) -> void: reg["curado"] = float(reg["curado"]) + c)
	salud.escudo_consumido.connect(func() -> void: reg["escudo"] = true)
	salud.bloqueado.connect(func(_g: Golpe) -> void: reg["bloqueado"] = true)
	salud.estados.aplicado.connect(func(id: StringName) -> void: aplicado_visto.append(id))
	salud.estados.congelado_nuevo.connect(func() -> void: reg["congelado"] = true)
	salud.estados.acabado.connect(func(id: StringName) -> void: acabado_visto.append(id))
	salud.vida = 50.0
	salud.curar(20.0)
	if not is_equal_approx(float(reg["curado"]), 20.0):
		return "Salud.curado no emitió 20.0 (emitió %f)" % float(reg["curado"])
	salud.escudos = 1
	salud.recibir(Golpe.new(10.0))
	if not bool(reg["escudo"]) or salud.escudos != 0:
		return "Salud.escudo_consumido no se emitió al consumir escudo"
	var bloquear_fn: Callable = func(g: Golpe) -> void: g.bloqueado = true
	salud.preparando.connect(bloquear_fn)
	salud.recibir(Golpe.new(10.0))
	salud.preparando.disconnect(bloquear_fn)
	if not bool(reg["bloqueado"]):
		return "Salud.bloqueado no se emitió al bloquear un golpe"
	for _i: int in range(DatosCombate.LAG_PARA_CONGELAR):
		salud.estados.aplicar(&"lag")
	salud.estados.aplicar(&"corrupto")
	if not (&"lag" in aplicado_visto) or not (&"corrupto" in aplicado_visto) or not bool(reg["congelado"]):
		return "Estados no emitió aplicado/congelado_nuevo"
	salud.estados.avanzar(100.0)
	if not (&"lag" in acabado_visto) or not (&"corrupto" in acabado_visto):
		return "Estados.acabado no se emitió al expirar"
	return ""


## V2: el precalentado de la onda de choque es seguro sin pantalla (no crea capas ni falla) y el informe de rendimiento
## sabe contar las tuberías compiladas.
func test_precalentar_onda_seguro_sin_pantalla(_arbol: SceneTree) -> String:
	Efectos.precalentar_onda()
	if DisplayServer.get_name() == "headless" and Efectos._pantalla != null:
		return "Sin pantalla no se crean las capas de shaders"
	return "" if ModoPerf.tuberias_compiladas() >= 0 else "tuberias_compiladas debe devolver un total"
