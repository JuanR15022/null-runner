extends RefCounted

## V2.5 · Bloque 9 (barrido): errores parecidos a los de la auditoría. Ataques repetidos (artefacto script_auto, eco,
## fork fantasma) que no deben tocar el estado propio del arma del jugador (B-058, B-071, B-072).

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")


func _escena(arbol: SceneTree, arma: StringName) -> Node2D:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, arma)
	escena.blanco(Vector2(30, 0))
	return escena


## Cuenta los tajos (AreaDano) que suelta `accion` sobre el jugador.
func _tajos(jugador: Jugador, accion: Callable) -> int:
	var cuenta: Array[int] = [0]
	var contar: Callable = func(nodo: Node) -> void:
		if nodo is AreaDano:
			cuenta[0] += 1
	jugador.child_entered_tree.connect(contar)
	accion.call()
	jugador.child_entered_tree.disconnect(contar)
	return cuenta[0]


## B-058: el ataque de script_auto no avanza la serie de los guanteletes (el cuarto golpe sigue siendo del jugador).
func test_script_auto_no_avanza_la_serie_de_guanteletes(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"guanteletes")
	var jugador: Jugador = escena.jugador
	for _i: int in range(DatosArmas.GUANTES_CUARTO - 1):
		jugador._ataque.ejecutar(jugador)
	var serie: int = jugador._ataque.serie
	jugador.ataque_automatico(Vector2(30, 0))
	var despues: int = jugador._ataque.serie
	escena.free()
	if despues != serie:
		return "script_auto avanzó la serie de los guanteletes: %d -> %d" % [serie, despues]
	return ""


## B-058: el ataque de script_auto no planta balizas (retiraba las del jugador por el tope compartido).
func test_script_auto_no_retira_balizas(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"baliza")
	var jugador: Jugador = escena.jugador
	for _i: int in range(DatosPersonajes.BALIZA_MAXIMO):
		jugador._ataque.ejecutar(jugador)
	var antes: Array = arbol.get_nodes_in_group(&"balizas_geometra").duplicate()
	jugador.ataque_automatico(Vector2(30, 0))
	var despues: Array = arbol.get_nodes_in_group(&"balizas_geometra")
	var iguales: bool = antes.size() == despues.size()
	for baliza: Node in antes:
		iguales = iguales and baliza in despues
	escena.free()
	if not iguales:
		return "script_auto cambió las balizas del jugador: %d -> %d" % [antes.size(), despues.size()]
	return ""


## B-058 / B-071: un ataque repetido con dagas suelta su ráfaga entera (DAGAS_GOLPES tajos) sin tocar la del jugador,
## esté como esté el combo. Antes, justo tras un ataque real (fork fantasma o script_auto), solo daba 1 tajo.
func test_dagas_repetidas_dan_la_rafaga_entera_y_respetan_el_combo(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"dagas")
	var jugador: Jugador = escena.jugador
	var fallos: PackedStringArray = []
	var rafaga: int = roundi(jugador.estadisticas.obtener(&"golpes_dagas"))
	for pendientes: int in range(rafaga):
		for tipo: String in ["auto", "fantasma"]:
			jugador._golpes_dagas = pendientes
			jugador._intervalo_dagas = 0.03
			var tajos: int = _tajos(jugador, func() -> void:
				if tipo == "auto":
					jugador.ataque_automatico(Vector2(30, 0))
				else:
					jugador.ataque_extra(DatosRarezasArma.FANTASMA_FACTOR, Vector2.LEFT))
			if tajos != rafaga:
				fallos.append("%s con %d golpes pendientes: %d tajos (deben ser %d)" % [tipo, pendientes, tajos, rafaga])
			if jugador._golpes_dagas != pendientes or not is_equal_approx(jugador._intervalo_dagas, 0.03):
				fallos.append("%s cambió el combo del jugador (%d pendientes -> %d)" % [tipo, pendientes, jugador._golpes_dagas])
	escena.free()
	return "\n".join(fallos)


## B-072: el módem no cuenta las ondas repetidas (el aturdimiento de cada MODEM_CADA es del jugador).
func test_modem_repetido_no_cuenta_ondas(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"modem")
	var jugador: Jugador = escena.jugador
	jugador._ataque.ejecutar(jugador)
	var ondas: int = jugador._ataque.ondas
	jugador.ataque_automatico(Vector2(30, 0))
	jugador.ataque_extra(DatosRarezasArma.FANTASMA_FACTOR, Vector2.LEFT)
	var despues: int = jugador._ataque.ondas
	escena.free()
	if despues != ondas:
		return "Ataques repetidos contaron ondas del módem: %d -> %d" % [ondas, despues]
	return ""


## B-072: el ataque de script_auto no gasta el Jitter de Ping (el primer golpe tras un dash es del jugador).
func test_bujia_repetida_no_gasta_jitter(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"bujia")
	var jugador: Jugador = escena.jugador
	jugador._ataque.ejecutar(jugador)
	var estela: EstelaPing = jugador._ataque.estela
	estela._desde_dash = 0.0
	estela._jitter_usado = false
	jugador.ataque_automatico(Vector2(30, 0))
	var listo: bool = estela.jitter_listo()
	escena.free()
	if not listo:
		return "script_auto gastó el Jitter del jugador"
	return ""


## B-072: con el cañón de riel un ataque repetido suelta un disparo sin cargar y no toca la carga del jugador. Antes, si
## el jugador ya cargaba no hacía nada (fork fantasma inútil) y, si no, empezaba una carga al AUTO_DANO que se quedaba
## el disparo del jugador.
func test_riel_repetido_dispara_sin_tocar_la_carga(arbol: SceneTree) -> String:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, &"hacha")
	escena.jugador.cambiar_arma({"base": "riel", "rareza": "comun", "modulos": [], "legendario": ""})
	escena.blanco(Vector2(30, 0))
	var jugador: Jugador = escena.jugador
	var riel: Variant = jugador._ataque
	var fallos: PackedStringArray = []
	jugador.control.ataque_pulsado = true
	jugador.ataque_automatico(Vector2(30, 0))
	if riel.cargando or riel.disparos != 1:
		fallos.append("Sin cargar: script_auto empezó una carga (cargando=%s, disparos=%d)" % [riel.cargando, riel.disparos])
	riel.cargando = false
	riel.ejecutar(jugador)
	riel.carga = 0.3
	jugador.ataque_extra(DatosRarezasArma.FANTASMA_FACTOR, Vector2.LEFT)
	jugador.ataque_automatico(Vector2(30, 0))
	if not riel.cargando or not is_equal_approx(riel.carga, 0.3) or not is_equal_approx(riel._factor, 1.0) or riel.disparos != 3:
		fallos.append("Cargando: carga %.2f, factor %.2f, disparos %d (deben ser 0,30, 1,00 y 3)" % [riel.carga, riel._factor, riel.disparos])
	escena.free()
	return "\n".join(fallos)


## --- Textos ---

## Prefijos de cadenas en MAYÚSCULAS que no son claves de texto (ids de Steam) y literales sueltos que tampoco lo son.
const NO_SON_CLAVES_PREFIJOS: Array[String] = ["ACH_", "STAT_"]
const NO_SON_CLAVES: Array[String] = ["REG_SZ", "PREFIJO_VALOR"]


func _scripts(carpeta: String) -> Array[String]:
	var lista: Array[String] = []
	for archivo: String in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd"):
			lista.append(carpeta.path_join(archivo))
	for sub: String in DirAccess.get_directories_at(carpeta):
		lista.append_array(_scripts(carpeta.path_join(sub)))
	return lista


func _filas_csv() -> Array[PackedStringArray]:
	var filas: Array[PackedStringArray] = []
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	while archivo != null and not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() == 1 and fila[0].is_empty():
			continue
		filas.append(fila)
	return filas


## Toda fila tiene exactamente clave, es y en (una comilla mal cerrada junta o parte filas).
func test_csv_de_textos_bien_formado(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var patron: RegEx = RegEx.create_from_string("^[A-Z][A-Z0-9_]*$")
	var filas: Array[PackedStringArray] = _filas_csv()
	for indice: int in range(1, filas.size()):
		var fila: PackedStringArray = filas[indice]
		if fila.size() != 3 or patron.search(fila[0]) == null:
			fallos.append("fila %d: %d columnas, clave «%s»" % [indice + 1, fila.size(), fila[0].left(40)])
	return "\n".join(fallos)


## Toda cadena con forma de clave (MAYÚSCULAS_CON_GUION) en src/ tiene fila: cubre las claves que llegan a tr() desde
## los datos ("nombre": "ARMA_X", "texto": "CMD_X"...), no solo tr("…") literal (eso ya lo mira test_i18n).
func test_claves_de_datos_tienen_fila(_arbol: SceneTree) -> String:
	var claves: Dictionary = {}
	for fila: PackedStringArray in _filas_csv():
		claves[fila[0]] = true
	var patron: RegEx = RegEx.create_from_string("\"([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)\"")
	var faltan: PackedStringArray = []
	for ruta: String in _scripts("res://src"):
		var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
		for numero: int in range(lineas.size()):
			if lineas[numero].strip_edges().begins_with("#"):
				continue
			for encontrado: RegExMatch in patron.search_all(lineas[numero]):
				var clave: String = encontrado.get_string(1)
				if claves.has(clave) or clave in NO_SON_CLAVES:
					continue
				if NO_SON_CLAVES_PREFIJOS.any(func(prefijo: String) -> bool: return clave.begins_with(prefijo)):
					continue
				faltan.append("%s (%s:%d)" % [clave, ruta.get_file(), numero + 1])
	return "" if faltan.is_empty() else "claves sin fila en textos.csv: %s" % ", ".join(faltan)


## --- Recursos ---

## Primer argumento de cada llamada `inicio(` en `linea` (hasta la coma o el paréntesis de cierre de ese nivel).
func _primer_argumento(linea: String, inicio: String) -> PackedStringArray:
	var argumentos: PackedStringArray = []
	var desde: int = linea.find(inicio)
	while desde != -1:
		var profundidad: int = 0
		var argumento: String = ""
		for caracter: String in linea.substr(desde + inicio.length()):
			if caracter in ["(", "[", "{"]:
				profundidad += 1
			elif caracter in [")", "]", "}"]:
				if profundidad == 0:
					break
				profundidad -= 1
			elif caracter == "," and profundidad == 0:
				break
			argumento += caracter
		argumentos.append(argumento)
		desde = linea.find(inicio, desde + inicio.length())
	return argumentos


## Ids literales (&"x" o "x") pasados como primer argumento de `inicio(` en src/.
func _ids_literales(inicio: String) -> Dictionary:
	var ids: Dictionary = {}
	var literal: RegEx = RegEx.create_from_string("&?\"([a-z0-9_]+)\"")
	for ruta: String in _scripts("res://src"):
		var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
		for numero: int in range(lineas.size()):
			if lineas[numero].strip_edges().begins_with("#"):
				continue
			for argumento: String in _primer_argumento(lineas[numero], inicio):
				for encontrado: RegExMatch in literal.search_all(argumento):
					# Fuera las claves de diccionario (x["ok"], x.get("sonido")) y las comparaciones (id == &"cerbero").
					# Y los trozos de un id compuesto ("estado_" + id) y lo que va dentro de otra llamada.
					var antes: String = argumento.left(encontrado.get_start()).strip_edges()
					var despues: String = argumento.substr(encontrado.get_end()).strip_edges()
					if antes.ends_with("[") or antes.ends_with("==") or antes.ends_with("!=") or antes.ends_with("+") \
							or antes.ends_with("(") and not antes.ends_with("StringName(") or despues.begins_with("+") \
							or despues.begins_with(",") or antes.ends_with(","):
						continue
					ids[encontrado.get_string(1)] = "%s:%d" % [ruta.get_file(), numero + 1]
	return ids


## Rutas res:// escritas en src/ (escenas, scripts, sprites, sonidos) que existen, e ids literales de sonido, música,
## efectos y sprites con su archivo o receta. Sonido y Arte fallan en silencio cuando falta un archivo: sin esta prueba
## un id mal escrito no deja rastro en el log.
func test_rutas_y_recursos_referenciados_existen(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var ruta_literal: RegEx = RegEx.create_from_string("\"(res://[^\"%{]+\\.[a-z0-9]+)\"")
	for ruta: String in _scripts("res://src"):
		var lineas: PackedStringArray = FileAccess.get_file_as_string(ruta).split("\n")
		for numero: int in range(lineas.size()):
			for encontrado: RegExMatch in ruta_literal.search_all(lineas[numero]):
				var destino: String = encontrado.get_string(1)
				# Los informes de diagnóstico se escriben al ejecutar el juego.
				if destino.begins_with("res://logs/"):
					continue
				if not ResourceLoader.exists(destino) and not FileAccess.file_exists(destino):
					fallos.append("%s no existe (%s:%d)" % [destino, ruta.get_file(), numero + 1])
	var sfx: Dictionary = _ids_literales("Sonido.sfx(")
	for id: String in sfx:
		if not FileAccess.file_exists("res://assets/audio/sfx/%s.wav" % id):
			fallos.append("efecto de sonido %s sin .wav (%s)" % [id, sfx[id]])
	var musica: Dictionary = _ids_literales("Sonido.musica(")
	for id: String in musica:
		var pista: String = String(DatosSonido.MUSICA.get(StringName(id), StringName(id)))
		if not FileAccess.file_exists("res://assets/audio/musica/%s.ogg" % pista):
			fallos.append("música %s sin pista (%s)" % [id, musica[id]])
	for id: StringName in DatosSonido.MUSICA:
		if not FileAccess.file_exists("res://assets/audio/musica/%s.ogg" % DatosSonido.MUSICA[id]):
			fallos.append("DatosSonido.MUSICA[%s] sin .ogg" % id)
	var efectos: Dictionary = _ids_literales("Efectos.disparar(")
	for id: String in efectos:
		var nombre: StringName = StringName(id)
		if not (DatosArte.CATALOGO_EFECTOS.has(nombre) or DatosEfectosArma.CATALOGO.has(nombre) \
				or DatosEfectosPersonajes.CATALOGO.has(nombre) or DatosEfectosAtaques.CATALOGO.has(nombre)):
			fallos.append("efecto %s sin receta (%s)" % [id, efectos[id]])
	var sprites: Dictionary = _ids_literales("Arte.frames(")
	sprites.merge(_ids_literales("Fx.crear("))
	for id: String in sprites:
		if Arte.info(StringName(id)).is_empty():
			fallos.append("sprite %s sin datos de arte (%s)" % [id, sprites[id]])
	return "\n".join(fallos)


## B-073: la radio pirata cambia la música el resto de la zona.
func test_radio_pirata_cambia_la_musica_de_la_zona(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 88)
	Juego.partida["sala"] = 1
	Juego.partida["radio_zona"] = int(Juego.partida["zona"])
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	flujo.continuar(Juego.partida)
	var contexto: StringName = Sonido.contexto
	flujo.free()
	if contexto != &"radio":
		return "Con la radio sintonizada en la zona suena «%s»" % contexto
	return ""


## --- Solapes de los paneles nuevos de v2.5 (1280×720, texto al máximo, es y en) ---

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const RESOLUCION: Vector2i = Vector2i(1280, 720)


func _foto(arbol: SceneTree) -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "tam": arbol.root.size,
		"partida": Juego.partida.duplicate(true), "locale": TranslationServer.get_locale(), "ruta": PruebaMando.ruta_log}


func _restaurar(foto: Dictionary, arbol: SceneTree) -> void:
	Ajustes.valores.clear()
	Ajustes.valores.merge(foto["valores"])
	Ajustes.aplicar()
	Ajustes.persistir = foto["persistir"]
	arbol.root.size = foto["tam"]
	Juego.partida = foto["partida"]
	TranslationServer.set_locale(foto["locale"])
	PruebaMando.ruta_log = foto["ruta"]
	arbol.paused = false


func _esperar(arbol: SceneTree, veces: int = 30) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _en_desplazable(nodo: Node, raiz: Node) -> bool:
	var padre: Node = nodo.get_parent()
	while padre != null and padre != raiz:
		if padre is ScrollContainer:
			return true
		padre = padre.get_parent()
	return false


## Textos y botones visibles de `raiz`: dentro de `limite` (pantalla o fondo del panel) y sin pisarse entre ellos.
func _solapes(raiz: Control, limite: Rect2, nombre: String) -> PackedStringArray:
	var fallos: PackedStringArray = []
	var hojas: Array[Control] = []
	for nodo: Node in raiz.find_children("*", "Control", true, false):
		var control: Control = nodo as Control
		if not (control is Label or control is Button or control is RichTextLabel) or not control.is_visible_in_tree():
			continue
		if control.size.x <= 0.0 or control.size.y <= 0.0 or control.modulate.a <= 0.01 or _en_desplazable(control, raiz):
			continue
		hojas.append(control)
	var caja: Rect2 = limite.grow(1.0)
	for control: Control in hojas:
		var rect: Rect2 = Tema.rect_real(control)
		if not caja.encloses(rect):
			fallos.append("%s: «%s» se sale %s de %s" % [nombre, _texto_de(control), str(rect), str(limite)])
	for i: int in range(hojas.size()):
		for j: int in range(i + 1, hojas.size()):
			var a: Control = hojas[i]
			var b: Control = hojas[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			if Tema.rect_real(a).grow(-1.0).intersects(Tema.rect_real(b).grow(-1.0)):
				fallos.append("%s: «%s» pisa «%s»" % [nombre, _texto_de(a), _texto_de(b)])
	return fallos


func _texto_de(control: Control) -> String:
	if control is Label:
		return (control as Label).text.left(40)
	if control is Button:
		return (control as Button).text.left(40)
	if control is RichTextLabel:
		return (control as RichTextLabel).get_parsed_text().left(40)
	return control.name


## Panel abierto en `main._caja`: su fondo dentro de la pantalla y su contenido dentro del fondo.
func _panel(main: PantallaPrincipal, nombre: String) -> PackedStringArray:
	if not is_instance_valid(main._caja):
		return PackedStringArray(["%s: sin panel" % nombre])
	var vista: Rect2 = Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size)
	var fondo: Control = main._caja.get_parent().get_parent() as Control
	var fallos: PackedStringArray = []
	if fondo is PanelContainer:
		if not vista.grow(1.0).encloses(Tema.rect_real(fondo)):
			fallos.append("%s: el panel se sale %s de %s" % [nombre, str(Tema.rect_real(fondo)), str(vista.size)])
		fallos.append_array(_solapes(fondo, Tema.rect_real(fondo), nombre))
	else:
		fallos.append_array(_solapes(main._caja, vista, nombre))
	return fallos


func _preparar(arbol: SceneTree, idioma: String) -> void:
	Ajustes.persistir = false
	arbol.root.size = RESOLUCION
	TranslationServer.set_locale(idioma)
	Ajustes.cambiar("tamano_texto", DatosAccesibilidad.TAMANOS_TEXTO.max())


## Probar mando y las confirmaciones de las ranuras (nueva, copiar, borrar, ranura de prueba).
func test_probar_mando_y_ranuras_sin_solapes(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	PruebaMando.ruta_log = "user://barrido_v25/mando.log"
	var fallos: PackedStringArray = []
	for idioma: String in ["es", "en"]:
		_preparar(arbol, idioma)
		var main: PantallaPrincipal = PRINCIPAL.instantiate()
		main.persistir = false
		arbol.root.add_child(main)
		await _esperar(arbol, 3)
		var pantallas: Dictionary = {
			"probar mando": func() -> void:
				PanelOpciones.abrir(main, main._menu)
				PanelOpciones.controles(main, DatosControles.MANDO)
				PruebaMando.abrir(main),
			"ranuras": PanelRanuras.abrir.bind(main, 1, tr("MENU_CONTINUAR_SIN_PARTIDA")),
			"acciones de ranura": PanelRanuras.acciones.bind(main, 1),
			"nueva historia": PanelRanuras.confirmar_nueva.bind(main, 1),
			"copiar": PanelRanuras.copiar.bind(main, 1),
			"confirmar copia": PanelRanuras.confirmar_copia.bind(main, 1, 2),
			"borrar": PanelRanuras.confirmar_borrar.bind(main, 1),
			"borrar prueba": PanelRanuras.confirmar_borrar.bind(main, DatosRanuras.PRUEBA),
			"acciones de prueba": PanelRanuras.acciones_prueba.bind(main)}
		for nombre: String in pantallas:
			(pantallas[nombre] as Callable).call()
			await _esperar(arbol)
			fallos.append_array(_panel(main, "%s (%s)" % [nombre, idioma]))
		main.free()
		await _esperar(arbol, 2)
	_restaurar(foto, arbol)
	for archivo: String in DirAccess.get_files_at("user://barrido_v25"):
		DirAccess.remove_absolute("user://barrido_v25/" + archivo)
	DirAccess.remove_absolute("user://barrido_v25")
	return "\n".join(fallos)


## La tienda de PROXY y la pausa abierta encima.
func test_tienda_y_pausa_encima_sin_solapes(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	var fallos: PackedStringArray = []
	for idioma: String in ["es", "en"]:
		_preparar(arbol, idioma)
		var main: PantallaPrincipal = PRINCIPAL.instantiate()
		main.persistir = false
		arbol.root.add_child(main)
		Juego.iniciar_partida(&"rompehielos", 31337)
		Juego.partida["mapa_version"] = DatosMapa.VERSION
		Juego.partida["despejada"] = true
		Juego.partida["bits"] = 500
		main._guardada = Juego.partida.duplicate(true)
		main._continuar()
		var proxy: Tienda = main.flujo.armeria.comerciante
		proxy.comerciante = true
		proxy.articulos[&"llave"] = &"llave"
		proxy.articulos[&"consumible"] = DatosConsumibles.IDS[0]
		main.flujo.abrir_tienda(proxy)
		await _esperar(arbol)
		fallos.append_array(_panel(main, "tienda (%s)" % idioma))
		main._pausar_tienda()
		await _esperar(arbol)
		fallos.append_array(_panel(main, "pausa sobre la tienda (%s)" % idioma))
		main.free()
		await _esperar(arbol, 2)
	_restaurar(foto, arbol)
	return "\n".join(fallos)


## El diálogo de una cerradura con todas sus opciones (sudo, llave, forzar, romper, dejarla) y dos bloqueadas con motivo.
func test_dialogo_de_cerradura_sin_solapes(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	var fallos: PackedStringArray = []
	for idioma: String in ["es", "en"]:
		_preparar(arbol, idioma)
		var main: PantallaPrincipal = PRINCIPAL.instantiate()
		main.persistir = false
		arbol.root.add_child(main)
		Juego.iniciar_partida(&"rompehielos", 31337)
		Juego.partida["mapa_version"] = DatosMapa.VERSION
		Juego.partida["despejada"] = true
		Juego.partida["bits"] = 0
		Juego.partida["llaves"] = 0
		Juego.partida["sudo"] = true
		main._guardada = Juego.partida.duplicate(true)
		main._continuar()
		await _esperar(arbol, 3)
		main.flujo.decision_manual = true
		var cofre: Interactuable = EscenarioExploracion.poner(main.flujo, &"cofre", {"cerradura": true})
		main.flujo.exploracion.interactuar(cofre)
		if not is_instance_valid(main._dialogo) or not main._dialogo.abierto():
			fallos.append("cerradura (%s): no abre el diálogo" % idioma)
		else:
			main._dialogo.saltar()
			await _esperar(arbol)
			if main._dialogo.opciones_visibles().size() != 5:
				fallos.append("cerradura (%s): %d opciones (deben ser 5)" % [idioma, main._dialogo.opciones_visibles().size()])
			var vista: Rect2 = Rect2(Vector2.ZERO, main.get_viewport().get_visible_rect().size)
			fallos.append_array(_solapes(main._dialogo._caja, vista, "cerradura (%s)" % idioma))
			fallos.append_array(_solapes(main._dialogo._lista, Tema.rect_real(main._dialogo._caja), "opciones de la cerradura (%s)" % idioma))
		main.free()
		await _esperar(arbol, 2)
	_restaurar(foto, arbol)
	return "\n".join(fallos)


## --- Foco tras abrir y cerrar los modales nuevos de v2.5 ---

const RECORRIDO: GDScript = preload("res://tests/test_recorrido_mando.gd")


func _foco(main: PantallaPrincipal) -> Control:
	return main.get_viewport().gui_get_focus_owner()


## Probar mando y las confirmaciones de las ranuras: abren con foco navegable dentro y Atrás (B / Esc) deja el foco en
## el panel anterior (Probar mando, en el botón que la abrió).
func test_foco_vuelve_al_cerrar_probar_mando_y_confirmaciones(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	PruebaMando.ruta_log = "user://barrido_v25/mando.log"
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await _esperar(arbol, 3)
	var fallos: PackedStringArray = []
	var modales: Dictionary = {
		"probar mando": func() -> void:
			PanelOpciones.abrir(main, main._menu)
			PanelOpciones.controles(main, DatosControles.MANDO)
			PruebaMando.abrir(main),
		"nueva historia": PanelRanuras.confirmar_nueva.bind(main, 1),
		"copiar": PanelRanuras.copiar.bind(main, 1),
		"confirmar copia": PanelRanuras.confirmar_copia.bind(main, 1, 2),
		"borrar": PanelRanuras.confirmar_borrar.bind(main, 1),
		"borrar prueba": PanelRanuras.confirmar_borrar.bind(main, DatosRanuras.PRUEBA)}
	for nombre: String in modales:
		(modales[nombre] as Callable).call()
		await _esperar(arbol, 3)
		var error: String = RECORRIDO.grafo(main._panel, _foco(main), nombre)
		if not error.is_empty():
			fallos.append(error)
		if not main._atras_panel.is_valid():
			fallos.append("%s: sin Atrás" % nombre)
			continue
		main._atras_panel.call()
		await _esperar(arbol, 3)
		var foco: Control = _foco(main)
		if foco == null or not is_instance_valid(main._panel) or not main._panel.is_ancestor_of(foco):
			fallos.append("%s: al volver el foco se pierde (%s)" % [nombre, str(foco)])
		elif nombre == "probar mando" and not (foco is Button and (foco as Button).text == main.tr("PRUEBA_MANDO")):
			fallos.append("probar mando: al volver el foco no está en «Probar mando» sino en %s" % RECORRIDO._nombre(foco))
	main.free()
	await _esperar(arbol, 2)
	_restaurar(foto, arbol)
	for archivo: String in DirAccess.get_files_at("user://barrido_v25"):
		DirAccess.remove_absolute("user://barrido_v25/" + archivo)
	DirAccess.remove_absolute("user://barrido_v25")
	return "\n".join(fallos)


## Diálogo de la cerradura: abre con el foco en la primera opción que se puede elegir y, al dejarla cerrada, no queda
## modal ni foco colgando: el control vuelve al juego.
func test_foco_del_dialogo_de_cerradura(arbol: SceneTree) -> String:
	var foto: Dictionary = _foto(arbol)
	Ajustes.persistir = false
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	Juego.iniciar_partida(&"rompehielos", 31337)
	Juego.partida["mapa_version"] = DatosMapa.VERSION
	Juego.partida["despejada"] = true
	Juego.partida["bits"] = 0
	Juego.partida["llaves"] = 0
	main._guardada = Juego.partida.duplicate(true)
	main._continuar()
	await _esperar(arbol, 3)
	main.flujo.decision_manual = true
	var cofre: Interactuable = EscenarioExploracion.poner(main.flujo, &"cofre", {"cerradura": true})
	main.flujo.exploracion.interactuar(cofre)
	var fallo: String = ""
	if not is_instance_valid(main._dialogo) or not main._dialogo.abierto():
		fallo = "La cerradura no abre el diálogo"
	else:
		main._dialogo.saltar()
		await _esperar(arbol, 3)
		var foco: Control = _foco(main)
		if not foco is Button or not main._dialogo._lista.is_ancestor_of(foco) or (foco as Button).disabled:
			fallo = "El diálogo de la cerradura abre sin foco en una opción elegible (%s)" % str(foco)
		elif (foco as Button).text != main.tr("CERRADURA_ROMPER") % roundi(DatosSecretos.ROMPER_VIDA_MAX * 100.0):
			fallo = "Sin llaves ni bits el foco debe estar en «romper»: %s" % (foco as Button).text
		else:
			(foco as Button).grab_focus()
			main._dialogo.elegir(&"salir")
			await _esperar(arbol, 3)
			if main.modal_abierto() or arbol.paused or cofre.usado:
				fallo = "Dejarla cerrada deja un modal abierto o abre el cofre"
			elif _foco(main) != null and _foco(main).is_visible_in_tree():
				fallo = "Tras dejarla cerrada queda el foco en %s" % RECORRIDO._nombre(_foco(main))
	main.free()
	await _esperar(arbol, 2)
	_restaurar(foto, arbol)
	return fallo
