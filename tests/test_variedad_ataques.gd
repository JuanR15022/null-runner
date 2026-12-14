extends RefCounted

## V2.2 (variedad de ataques): estados nuevos de NULL (aplican, se ven en la HUD, su contramedida funciona, inmunidad y
## cadena de control, accesibilidad), identidad por zona, ataques condicionados, cabezas de CERBERO, ARCONTE (copia de
## arma, decisiones, Infinito) y efectos. La justicia de los patrones nuevos la prueba tests/test_jefes.gd.

const JUGADOR: PackedScene = preload("res://src/jugador/jugador.tscn")


func _estados_jugador() -> Estados:
	var estados: Estados = Estados.new()
	estados.es_jugador = true
	return estados


func _jugador(arbol: SceneTree, clase: StringName = &"rompehielos") -> Jugador:
	Juego.iniciar_partida(clase, 5)
	var jugador: Jugador = JUGADOR.instantiate() as Jugador
	jugador.clase = clase
	jugador.control = ControlFuente.new()
	jugador.position = Vector2(300, 200)
	arbol.root.add_child(jugador)
	jugador.salud.inmortal = true
	return jugador


func test_corrupcion_con_preaviso_y_nunca_encadenada(_arbol: SceneTree) -> String:
	var estados: Estados = _estados_jugador()
	estados.aplicar(&"invertido")
	if not estados.tiene(&"invertido") or estados.invertido() or not estados.previo_inversion():
		return "La corrupción debe empezar por su preaviso (sin invertir aún)"
	estados.avanzar(DatosEstados.INVERSION_PREAVISO + 0.01)
	if not estados.invertido():
		return "Pasado el preaviso, la corrupción invierte el movimiento"
	estados.avanzar(DatosEstados.INVERSION_DURACION)
	if estados.tiene(&"invertido"):
		return "La corrupción debe acabar en su duración"
	estados.aplicar(&"invertido")
	if estados.tiene(&"invertido"):
		return "Tras una corrupción hay inmunidad: nunca encadenada"
	for i: int in range(ceili(DatosEstados.INVERSION_INMUNIDAD * 10.0) + 1):
		estados.avanzar(0.1)
	estados.aplicar(&"invertido")
	return "" if estados.tiene(&"invertido") else "Acabada la inmunidad la corrupción vuelve a poder aplicarse"


func test_contramedidas(_arbol: SceneTree) -> String:
	var estados: Estados = _estados_jugador()
	estados.aplicar(&"quemado")
	estados.apagar_quemado()
	if estados.tiene(&"quemado"):
		return "El dash (apagar_quemado) debe apagar la quemadura"
	for i: int in range(DatosCombate.LAG_PARA_CONGELAR):
		estados.aplicar(&"lag")
	if not estados.congelado():
		return "La escarcha acumulada congela"
	var quieto: Estados = _estados_jugador()
	for i: int in range(DatosCombate.LAG_PARA_CONGELAR):
		quieto.aplicar(&"lag")
	for i: int in range(5):
		estados.forcejear(0.1)
		estados.avanzar(0.1)
		quieto.avanzar(0.1)
	if not estados.restante(&"congelado") < quieto.restante(&"congelado"):
		return "Forcejear debe romper el hielo antes que quedarse quieto"
	var corrupto: Estados = _estados_jugador()
	var testigo: Estados = _estados_jugador()
	corrupto.aplicar(&"invertido")
	testigo.aplicar(&"invertido")
	corrupto.avanzar(DatosEstados.INVERSION_PREAVISO + 0.01)
	testigo.avanzar(DatosEstados.INVERSION_PREAVISO + 0.01)
	corrupto.calmar(0.3)
	if not corrupto.restante(&"invertido") < testigo.restante(&"invertido"):
		return "Quedarse quieto debe gastar antes la corrupción"
	estados.aplicar(&"silencio", 0.0, 1, 1234)
	estados.romper_fuente(999)
	if not estados.silenciado():
		return "Golpear a otro no rompe el silencio"
	estados.romper_fuente(1234)
	if estados.silenciado():
		return "Golpear a quien te silenció rompe el silencio"
	estados.aplicar(&"marcado", 0.0, 1, 77)
	estados.romper_fuente(77)
	if estados.tiene(&"marcado"):
		return "Golpear a quien te marcó borra la marca"
	estados.aplicar(&"sobrecarga")
	estados.descargar()
	return "" if not estados.tiene(&"sobrecarga") else "Golpear a un enemigo descarga la sobrecarga"


func test_sobrecarga_doble_aturde_y_marca_cumplida_avisa(_arbol: SceneTree) -> String:
	var estados: Estados = _estados_jugador()
	estados.aplicar(&"sobrecarga")
	if estados.tiene(&"aturdido"):
		return "Una sola descarga no aturde"
	estados.aplicar(&"sobrecarga")
	if not estados.tiene(&"aturdido") or estados.tiene(&"sobrecarga"):
		return "La segunda descarga en la ventana aturde y gasta la carga"
	if not is_equal_approx(estados.restante(&"aturdido"), DatosEstados.SOBRECARGA_ATURDIDO):
		return "El aturdimiento de la sobrecarga dura %.2f s" % DatosEstados.SOBRECARGA_ATURDIDO
	var marcas: Array[int] = []
	estados.marca_cumplida.connect(func(fuente: int) -> void: marcas.append(fuente))
	estados.aplicar(&"marcado", 0.0, 1, 55)
	for i: int in range(ceili(DatosEstados.MARCA_DURACION * 10.0) + 1):
		estados.avanzar(0.1)
	return "" if marcas == [55] else "Una marca que dura entera avisa a quien la puso: %s" % str(marcas)


func test_cadena_de_control_acotada(_arbol: SceneTree) -> String:
	var estados: Estados = _estados_jugador()
	var seguido: float = 0.0
	var maximo: float = 0.0
	var paso: float = 1.0 / 60.0
	# Bombardeo: cada fotograma intenta aturdir, congelar, invertir y sobrecargar.
	for i: int in range(60 * 12):
		estados.aplicar(&"aturdido", 3.0)
		estados.aplicar(&"lag")
		estados.aplicar(&"invertido", 5.0)
		estados.aplicar(&"sobrecarga")
		estados.avanzar(paso)
		var controlado: bool = estados.factor_velocidad() == 0.0 or estados.invertido()
		seguido = seguido + paso if controlado else 0.0
		maximo = maxf(maximo, seguido)
	if maximo > DatosEstados.CADENA_MAXIMA + paso * 2.0:
		return "Cadena de control de %.2f s (máximo %.2f)" % [maximo, DatosEstados.CADENA_MAXIMA]
	# Los enemigos no tienen tope (las builds de control de NULL siguen igual).
	var enemigo: Estados = Estados.new()
	enemigo.aplicar(&"aturdido", 3.0)
	return "" if is_equal_approx(enemigo.restante(&"aturdido"), 3.0) else "El tope de control es solo para NULL"


func test_accesibilidad_suaviza(arbol: SceneTree) -> String:
	var asistido: Estados = _estados_jugador()
	asistido.factor_duracion = DatosEstados.ACCESIBLE_FACTOR
	asistido.aplicar(&"silencio")
	if not is_equal_approx(asistido.restante(&"silencio"), DatosEstados.SILENCIO_DURACION * DatosEstados.ACCESIBLE_FACTOR):
		return "El modo asistido acorta los estados"
	var sin: Estados = _estados_jugador()
	sin.sin_inversion = true
	sin.aplicar(&"invertido")
	if sin.tiene(&"invertido") or not sin.tiene(&"lag"):
		return "Con sin_inversion la corrupción se cambia por Lag"
	var valores: Dictionary = Ajustes.valores
	var antes: Variant = valores.get("sin_inversion", null)
	valores["sin_inversion"] = true
	var jugador: Jugador = JUGADOR.instantiate() as Jugador
	jugador.control = ControlFuente.new()
	var raiz: Node = arbol.root
	raiz.add_child(jugador)
	var leido: bool = jugador.salud.estados.sin_inversion and jugador.salud.estados.es_jugador
	jugador.free()
	if antes == null:
		valores.erase("sin_inversion")
	else:
		valores["sin_inversion"] = antes
	return "" if leido else "NULL debe leer la clave sin_inversion de los ajustes"


func test_hud_nombra_cada_estado_con_tiempo(_arbol: SceneTree) -> String:
	var estados: Estados = _estados_jugador()
	for id: StringName in [&"quemado", &"silencio", &"sobrecarga", &"marcado", &"invertido"]:
		estados.aplicar(id, 0.0, 1, 3)
	var activos: Array[StringName] = estados.activos()
	for id: StringName in [&"quemado", &"silencio", &"sobrecarga", &"marcado", &"invertido"]:
		if not id in activos:
			return "La HUD no listaría %s" % id
		if estados.restante(id) <= 0.0:
			return "Sin tiempo restante para %s" % id
	for id: StringName in DatosEstados.VISIBLES + [&"congelado"]:
		var clave: String = "ESTADO_" + String(id).to_upper()
		if TranslationServer.translate(clave) == clave:
			return "Falta el nombre %s" % clave
		if not DatosEstados.COLORES.has(id) or not DatosEstados.ICONOS.has(id):
			return "Falta color o icono de %s" % id
	for id: StringName in DatosEstados.PISTAS:
		if TranslationServer.translate(DatosEstados.PISTAS[id]) == DatosEstados.PISTAS[id]:
			return "Falta la pista %s" % DatosEstados.PISTAS[id]
	return ""


func test_jugador_contramedidas_en_juego(arbol: SceneTree) -> String:
	var jugador: Jugador = _jugador(arbol)
	var errores: PackedStringArray = []
	# Corrupción: el movimiento va al revés pasado el preaviso.
	jugador.control.movimiento = Vector2.RIGHT
	jugador.salud.estados.aplicar(&"invertido")
	jugador.salud.estados.avanzar(DatosEstados.INVERSION_PREAVISO + 0.01)
	if jugador.movimiento_efectivo() != Vector2.LEFT:
		errores.append("con la corrupción el movimiento debe invertirse")
	jugador.control.movimiento = Vector2.ZERO
	# Quemado: el dash lo apaga.
	jugador.salud.estados.aplicar(&"quemado")
	jugador.control.dash_nuevo = true
	await arbol.physics_frame
	await arbol.physics_frame
	jugador.control.dash_nuevo = false
	if jugador.salud.estados.tiene(&"quemado"):
		errores.append("el dash debe apagar la quemadura")
	# Silencio: la habilidad no sale; el ataque básico sí.
	for i: int in range(40):
		await arbol.physics_frame
	jugador.salud.estados.aplicar(&"silencio")
	var usadas: int = jugador.habilidades_usadas
	jugador.habilidad_restante = 0.0
	jugador.control.habilidad_nueva = true
	await arbol.physics_frame
	await arbol.physics_frame
	jugador.control.habilidad_nueva = false
	if jugador.habilidades_usadas != usadas:
		errores.append("silenciado no puede usar la habilidad")
	jugador.free()
	return " | ".join(errores)


func test_pista_la_primera_vez(arbol: SceneTree) -> String:
	var jugador: Jugador = _jugador(arbol)
	var vistas_antes: Variant = Guardado.historia.get(DatosEstados.HISTORIA_PISTAS, null)
	Guardado.historia[DatosEstados.HISTORIA_PISTAS] = []
	var avisos: Array[String] = []
	var oyente: Callable = func(clave: String) -> void: avisos.append(clave)
	Eventos.aviso.connect(oyente)
	jugador.salud.estados.aplicar(&"silencio")
	jugador.salud.estados.avanzar(10.0)
	jugador.salud.estados.aplicar(&"silencio")
	Eventos.aviso.disconnect(oyente)
	jugador.free()
	if vistas_antes == null:
		Guardado.historia.erase(DatosEstados.HISTORIA_PISTAS)
	else:
		Guardado.historia[DatosEstados.HISTORIA_PISTAS] = vistas_antes
	return "" if avisos == [DatosEstados.PISTAS[&"silencio"]] else "La pista sale una sola vez: %s" % str(avisos)


func test_variantes_dan_identidad_a_cada_zona(_arbol: SceneTree) -> String:
	var por_zona: Array[Dictionary] = []
	for zona: int in range(1, DatosZonas.VARIANTES.size() + 1):
		var estados_zona: Dictionary = {}
		for tipo: StringName in DatosZonas.VARIANTES[zona - 1]:
			var fila: Dictionary = DatosZonas.variante(zona, tipo, 0, false)
			if fila.has("estado"):
				estados_zona[fila["estado"]] = true
				if not DatosEstados.COLORES.has(fila["estado"]):
					return "Estado sin forma ni color: %s" % fila["estado"]
			if fila.has("charco"):
				estados_zona[fila["charco"]] = true
			if fila.get("arco", false):
				estados_zona[&"sobrecarga"] = true
		por_zona.append(estados_zona)
	if not por_zona[0].has(&"marcado") or not por_zona[1].has(&"lag") or not por_zona[1].has(&"silencio"):
		return "Perímetro marca; la Bóveda congela y silencia"
	if not por_zona[2].has(&"sobrecarga") or not por_zona[2].has(&"quemado"):
		return "El Núcleo sobrecarga y quema"
	if por_zona[0].has(&"quemado") or por_zona[2].has(&"marcado"):
		return "Cada zona debe tener su identidad propia"
	var normal: int = int(DatosZonas.variante(2, &"cortafuegos", 0, false)["cada"])
	var dura: int = int(DatosZonas.variante(2, &"cortafuegos", DatosZonas.VARIANTE_SALA_DURA, false)["cada"])
	var sobre: int = int(DatosZonas.variante(2, &"cortafuegos", 0, true)["cada"])
	if not (dura < normal and sobre < normal and dura >= 1):
		return "Las salas avanzadas y la Sobrecarga cargan los ataques más a menudo"
	return ""


func test_enemigo_cargado_avisa_y_aplica_su_estado(arbol: SceneTree) -> String:
	var jugador: Jugador = _jugador(arbol)
	Juego.partida["zona"] = 2
	Juego.partida["sala"] = 1
	var rival: Escaner = Escaner.new()
	rival.objetivo = jugador
	rival.position = Vector2(200, 200)
	arbol.root.add_child(rival)
	var cada: int = int(rival.variante.get("cada", 0))
	if rival.estado_variante() != &"lag" or cada < 1:
		rival.free()
		jugador.free()
		return "El Escáner de la Bóveda debería cargar escarcha"
	var cargados: int = 0
	var con_estado: int = 0
	for i: int in range(cada * 2):
		rival._cargar_variante()
		if rival.cargado:
			cargados += 1
			for efecto: Dictionary in rival.golpe_base().estados:
				if efecto["id"] == &"lag":
					con_estado += 1
		elif not rival.golpe_base().estados.is_empty():
			con_estado = -99
	rival.free()
	jugador.free()
	return "" if cargados == 2 and con_estado == 2 else "Uno de cada %d ataques lleva el estado (cargados %d, con estado %d)" % [cada, cargados, con_estado]


func test_arco_del_nucleo_se_esquiva_reaccionando_al_aviso(arbol: SceneTree) -> String:
	var jugador: Jugador = _jugador(arbol)
	jugador.position = Vector2(150, 100)
	var arco: Peligro = Peligro.new()
	arco.objetivo = jugador
	arco.forma = Peligro.Forma.LASER
	arco.golpe = Golpe.new(DatosZonas.ARCO_DANO)
	arco.golpe.agregar_estado(&"sobrecarga")
	arco.position = Vector2(100, 100)
	arco.segmento = Vector2(100, 0)
	arco.radio = DatosZonas.ARCO_ANCHO
	arco.aviso = DatosZonas.ARCO_AVISO
	arco.duracion = DatosZonas.ARCO_DURACION
	arbol.root.add_child(arco)
	# Reacciona al aviso: en la mitad del aviso se aparta caminando a la velocidad más lenta.
	var velocidad: float = INF
	for clase: StringName in DatosClases.CLASES:
		velocidad = minf(velocidad, float(DatosClases.CLASES[clase]["velocidad"]))
	var necesita: float = (DatosZonas.ARCO_ANCHO + DatosClases.RADIO * 2.0) / velocidad
	jugador.free()
	arco.free()
	if DatosZonas.ARCO_AVISO < 0.5 or necesita > DatosZonas.ARCO_AVISO * 0.5:
		return "El aviso del arco (%.2f s) no deja apartarse a tiempo (%.2f s)" % [DatosZonas.ARCO_AVISO, necesita]
	return ""


func test_condicionados_se_activan_con_su_condicion(_arbol: SceneTree) -> String:
	var conducta: ConductaJugador = ConductaJugador.new()
	for i: int in range(150):
		conducta.avanzar(1.0 / 60.0, Vector2(100, 100), Vector2(400, 100), 0)
	if not conducta.cumple(&"quieto", 2.0) or not conducta.cumple(&"lejos", 2.0) or conducta.cumple(&"cerca", 0.5):
		return "Quieto y lejos 2,5 s deben contar"
	conducta.reiniciar(&"quieto")
	if conducta.cumple(&"quieto", 0.5):
		return "Tras usar el ataque la condición vuelve a cero"
	var dashes: int = 0
	for i: int in range(60):
		if i % 10 == 0:
			dashes += 1
		conducta.avanzar(1.0 / 60.0, Vector2(100 + i * 3, 100), Vector2(120, 100), dashes)
	if not conducta.cumple(&"dash", 4.0):
		return "Seis dashes en un segundo cuentan como abuso del dash"
	for i: int in range(60 * 7):
		conducta.avanzar(1.0 / 60.0, Vector2(100 + (i % 2) * 30, 100), Vector2(120, 100), dashes)
	if conducta.cumple(&"dash", 1.0):
		return "Los dashes fuera de la ventana no cuentan"
	# Cada condicionado es un patrón que existe y que la prueba de justicia cubre en su fase.
	for id: StringName in DatosJefes.CONDICIONADOS:
		for regla: Dictionary in DatosJefes.CONDICIONADOS[id]:
			if not DatosJefes.PATRONES.has(regla["patron"]):
				return "Condicionado sin patrón: %s" % regla["patron"]
			if not regla["patron"] in DatosJefes.posibles(id, int(regla["fase"])):
				return "%s no está entre los posibles de %s" % [regla["patron"], id]
	return ""


func _jefe(arbol: SceneTree, guion: String, clase: StringName = &"rompehielos") -> Array:
	var jugador: Jugador = _jugador(arbol, clase)
	jugador.position = Vector2(500, 300)
	var jefe: Jefe = load(guion).new()
	jefe.objetivo = jugador
	jefe.position = Vector2(320, 200)
	arbol.root.add_child(jefe)
	return [jugador, jefe]


func _soltar(jugador: Jugador, jefe: Jefe) -> void:
	jefe.limpiar_patrones()
	jefe.free()
	jugador.free()


func test_jefe_usa_condicionado_si_te_quedas_quieto(arbol: SceneTree) -> String:
	var par: Array = _jefe(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jugador: Jugador = par[0]
	var jefe: Jefe = par[1]
	jefe.presentacion = 0.0
	jefe.etapa = Jefe.Etapa.VENTANA
	var umbral: float = float(DatosJefes.CONDICIONADOS[&"cerbero"][0]["umbral"])
	for i: int in range(ceili((umbral + 0.2) * 60.0)):
		jefe.conducta.avanzar(1.0 / 60.0, jugador.global_position, jefe.global_position, jugador.dashes_hechos)
	jefe._siguiente()
	var elegido: StringName = jefe.patron
	jefe._siguiente()
	var despues: StringName = jefe.patron
	_soltar(jugador, jefe)
	if elegido != &"marca_perros":
		return "Quieto ante CERBERO debería llamar la marca de perros, salió %s" % elegido
	return "" if despues != &"marca_perros" else "El condicionado tiene enfriamiento"


func test_cerbero_cabeza_ignorada_se_enfada_y_pierde_una(arbol: SceneTree) -> String:
	var par: Array = _jefe(arbol, DatosJefes.GUIONES[&"cerbero"])
	var jugador: Jugador = par[0]
	var jefe: Jefe = par[1]
	# Tres turnos: vigía y colmillo reciben daño; fuego no (ignorada).
	jefe.elegir_patron(&"conos")
	jefe._al_danar_cabeza(500.0, null)
	jefe.elegir_patron(&"embestida")
	jefe._al_danar_cabeza(500.0, null)
	jefe.elegir_patron(&"aliento")
	var siguiente: StringName = jefe.elegir_patron(&"conos")
	jefe._al_danar_cabeza(900.0, null)
	var furia: StringName = jefe.elegir_patron(&"aliento")
	jefe.fase = 2
	jefe.al_cambiar_fase()
	var cortada: StringName = jefe.cortada
	var vacia: StringName = jefe.elegir_patron(&"conos_dos")
	_soltar(jugador, jefe)
	if siguiente != &"conos":
		return "Una cabeza atendida sigue con su patrón"
	if furia != DatosJefes.FURIA_CABEZA[&"fuego"]:
		return "La cabeza de fuego ignorada debería usar su furia, salió %s" % furia
	if cortada != &"vigia" or vacia != DatosJefes.PUERTA_VACIA:
		return "En la fase 2 pierde la cabeza más golpeada (vigía) y su puerta llama perros (%s, %s)" % [cortada, vacia]
	return ""


func test_arconte_copia_tu_arma(_arbol: SceneTree) -> String:
	var emisores: Dictionary = {}
	for arma: StringName in DatosArmas.ARMAS:
		if not DatosJefes.COPIAS_ARMA.has(Jefe.copia_de_arma(arma)):
			return "ARCONTE no sabe copiar el arma %s" % arma
		var datos: Dictionary = Jefe.datos_patron(&"copia_arma", &"rompehielos", arma)
		if datos["emisor"] == &"copia_arma":
			return "La copia de %s no resuelve su emisor" % arma
		emisores[datos["emisor"]] = true
	if emisores.size() < 5:
		return "Las copias de arma deberían ser variadas (%d emisores)" % emisores.size()
	return ""


func test_arconte_usa_tu_arma_actual_en_juego(arbol: SceneTree) -> String:
	var par: Array = _jefe(arbol, DatosJefes.GUIONES[&"arconte"], &"script_kiddie")
	var jugador: Jugador = par[0]
	var jefe: Jefe = par[1]
	var datos: Dictionary = Jefe.datos_patron(&"copia_arma", jugador.clase, jugador.arma)
	var esperado: Dictionary = DatosJefes.COPIAS_ARMA[Jefe.copia_de_arma(jugador.arma)]
	_soltar(jugador, jefe)
	return "" if datos["emisor"] == esperado["emisor"] else "La copia debe salir del arma equipada (%s)" % jugador.arma


func test_arconte_reacciona_a_decisiones(arbol: SceneTree) -> String:
	var par: Array = _jefe(arbol, DatosJefes.GUIONES[&"arconte"])
	var jugador: Jugador = par[0]
	var jefe: Jefe = par[1]
	var errores: PackedStringArray = []
	Juego.partida["decisiones"] = {}
	jefe.fase = 2
	if &"eco_cerbero" in jefe.ciclo_actual():
		errores.append("sin absorber a BIT no hay eco de CERBERO")
	Juego.partida["decisiones"] = {"bit": "absorber", "boveda": "quemar"}
	if not &"eco_cerbero" in jefe.ciclo_actual():
		errores.append("absorber a BIT suma el eco de CERBERO en la fase 2")
	jefe.fase = 1
	if not &"cenizas" in jefe.ciclo_actual():
		errores.append("quemar la Bóveda suma cenizas en la fase 1")
	var historia: Dictionary = Guardado.historia
	var series: Variant = historia.get("series", null)
	historia["series"] = [String(DatosFinales.SERIE_CLAVE)]
	Juego.partida["decisiones"] = {"bit": "liberar"}
	jefe.fase = 3
	var ciclo: Array = jefe.ciclo_actual()
	if not DatosJefes.DUDA_PATRON in ciclo or DatosJefes.DUDA_SUSTITUYE in ciclo:
		errores.append("con BIT y el Diario ARCONTE duda en la fase 3")
	var avisos: Array[String] = []
	var oyente: Callable = func(clave: String) -> void: avisos.append(clave)
	Eventos.aviso.connect(oyente)
	jefe.preparar_patron(DatosJefes.DUDA_PATRON)
	jefe.preparar_patron(DatosJefes.DUDA_PATRON)
	Eventos.aviso.disconnect(oyente)
	if avisos != [DatosJefes.DUDA_LINEA]:
		errores.append("la línea de la duda se dice una vez: %s" % str(avisos))
	if series == null:
		historia.erase("series")
	else:
		historia["series"] = series
	Juego.partida["decisiones"] = {}
	_soltar(jugador, jefe)
	for eco: Dictionary in DatosJefes.ECOS:
		if TranslationServer.translate(eco["linea"]) == eco["linea"]:
			errores.append("falta el texto %s" % eco["linea"])
	return " | ".join(errores)


func test_infinito_suma_un_patron_por_vuelta(arbol: SceneTree) -> String:
	var par: Array = _jefe(arbol, DatosJefes.GUIONES[&"archivista"])
	var jugador: Jugador = par[0]
	var jefe: Jefe = par[1]
	var base: int = jefe.ciclo_actual().size()
	jefe.factor_dano = 1.0 + DatosArcade.JEFE_DANO_CICLO * 2.0
	var vuelta: int = jefe.vuelta_arcade()
	var ampliado: Array = jefe.ciclo_actual()
	_soltar(jugador, jefe)
	if vuelta != 2 or ampliado.size() != base + 2:
		return "En la vuelta 2 del Infinito el jefe suma 2 patrones (vuelta %d, %d → %d)" % [vuelta, base, ampliado.size()]
	return "" if ampliado.slice(base) == DatosJefes.INFINITO[&"archivista"].slice(0, 2) else "Los patrones del Infinito van en orden"


func test_todos_los_patrones_nuevos_se_usan(_arbol: SceneTree) -> String:
	var usados: Dictionary = {&"archivo": true}
	for id: StringName in DatosJefes.CICLOS:
		for fase: int in range(1, DatosJefes.CICLOS[id].size() + 1):
			for patron: StringName in DatosJefes.posibles(id, fase):
				usados[patron] = true
	for patron: StringName in DatosJefes.PATRONES:
		if not usados.has(patron):
			return "Patrón que ningún jefe usa: %s" % patron
	return ""


func test_efectos_de_ataques_validos(arbol: SceneTree) -> String:
	var errores: PackedStringArray = []
	for id: StringName in DatosEfectosAtaques.CATALOGO:
		var fila: Dictionary = DatosEfectosAtaques.CATALOGO[id]
		if fila.has("particulas") and not DatosArte.PARTICULAS.has(fila["particulas"]):
			errores.append("%s: partícula %s" % [id, fila["particulas"]])
		if fila.has("fx"):
			var muestra: Node = Fx.crear(fila["fx"])
			if muestra == null:
				errores.append("%s: fx %s" % [id, fila["fx"]])
			else:
				muestra.free()
		if fila.has("sonido") and not FileAccess.file_exists("res://assets/audio/sfx/%s.wav" % String(fila["sonido"])):
			errores.append("%s: sonido %s" % [id, fila["sonido"]])
		if not Efectos.disparar(id, arbol.root, Vector2.ZERO):
			errores.append("%s: no se dispara" % id)
	for id: StringName in [&"invertido", &"silencio", &"sobrecarga", &"marcado"]:
		if not DatosEfectosAtaques.CATALOGO.has(StringName("estado_" + String(id))):
			errores.append("falta el efecto de %s" % id)
	for id: StringName in DatosEstados.SONIDOS:
		if not FileAccess.file_exists("res://assets/audio/sfx/%s.wav" % String(DatosEstados.SONIDOS[id])):
			errores.append("sonido de aviso de %s" % id)
	for id: StringName in DatosJefes.PATRONES:
		var propio: StringName = Jefe.efecto_patron(id)
		if propio != &"" and not DatosEfectosAtaques.CATALOGO.has(propio):
			errores.append("efecto %s de %s" % [propio, id])
	return " | ".join(errores)
