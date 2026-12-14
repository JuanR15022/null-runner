extends RefCounted

## V2-4: clases nuevas (Daemonista y Phreaker). Estadísticas, pasivas, cada arma y habilidad haciendo su efecto, matriz
## arma × exploits (modo y exclusivos), desbloqueo por compra y por condición (récord falso de Infinito), que no se
## puede elegir bloqueada, guardado ida y vuelta y la copia de ARCONTE. Los 60 s contra cada jefe con cada clase los
## hace tests/test_jefes.gd (`test_cada_jefe_con_cada_clase_60_s` recorre DatosClases.ORDEN, que ya las incluye).

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")
const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const RUTA: String = "res://logs/test_personajes.tmp"
const NUEVAS: Array[StringName] = [&"daemonista", &"phreaker"]


func _escena(arbol: SceneTree, arma: StringName, habilidad: StringName = &"") -> Node2D:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, arma, habilidad)
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	return escena


func _fisica(arbol: SceneTree, cuadros: int) -> void:
	for _i: int in range(cuadros):
		await arbol.physics_frame


func test_estadisticas_y_datos(_arbol: SceneTree) -> String:
	var daemon: Dictionary = DatosClases.CLASES[&"daemonista"]
	var phreak: Dictionary = DatosClases.CLASES[&"phreaker"]
	if float(daemon["vida"]) != 95.0 or float(daemon["velocidad"]) != 160.0:
		return "Daemonista: vida 95 y velocidad 160"
	if float(phreak["vida"]) != 110.0 or float(phreak["velocidad"]) != 170.0:
		return "Phreaker: vida 110 y velocidad 170"
	for clase: StringName in NUEVAS:
		if not clase in DatosClases.ORDEN:
			return "%s no está en el orden del portal" % clase
		if DatosArmas.POR_CLASE[clase]["armas"].size() != 2 or DatosArmas.POR_CLASE[clase]["habilidades"].size() != 2:
			return "%s: dos armas y dos habilidades" % clase
		if DatosExploits.exclusivos(clase).size() != 4:
			return "%s: cuatro exploits exclusivos" % clase
		if not DatosPersonajes.bloqueable(clase):
			return "%s debe ganarse jugando o comprarse" % clase
	if DatosArmas.base_arma(&"daemonista") != &"consola" or DatosArmas.base_habilidad(&"daemonista") != &"cron":
		return "Daemonista: consola y cron de base"
	if DatosArmas.base_arma(&"phreaker") != &"modem" or DatosArmas.base_habilidad(&"phreaker") != &"tono_2600":
		return "Phreaker: módem y tono 2600 de base"
	if not DatosArmas.ARMAS[&"modem"]["modo"] == &"rayo" or not DatosArmas.ARMAS[&"enjambre"]["modo"] == &"cuerpo":
		return "Módem en modo rayo y enjambre cuerpo a cuerpo"
	return ""


## Pasiva de la Daemonista: 2 procesos que disparan; la consola marca y los procesos pegan +50 % al marcado.
func test_pasiva_daemonista_procesos_y_marca(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"consola")
	var jugador: Jugador = escena.jugador
	if jugador.procesos == null or jugador.procesos.nodos().size() != DatosPersonajes.PROCESOS_BASE:
		escena.free()
		return "La Daemonista no lleva sus procesos"
	jugador.procesos.set_physics_process(false)
	var blanco: Enemigo = escena.blanco(Vector2(60, 0))
	await escena.esperar(arbol, 1)
	await escena.atacar(arbol, Vector2.RIGHT, 20)
	var marcado: bool = jugador.procesos.marcado(blanco)
	var antes: float = escena.perdido(blanco)
	jugador.procesos.avanzar(0.05)
	var disparos: int = jugador.procesos.disparos
	await escena.esperar(arbol, 20)
	var procesos_pegan: bool = escena.perdido(blanco) > antes
	var factor: float = jugador.procesos.dano_disparo(true) / jugador.procesos.dano_disparo(false)
	jugador.procesos.avanzar(DatosPersonajes.MARCA_DURACION + 0.1)
	var caduca: bool = not jugador.procesos.marcado(blanco)
	escena.free()
	if not marcado:
		return "La orden de la consola no marcó al blanco"
	if disparos != DatosPersonajes.PROCESOS_BASE or not procesos_pegan:
		return "Los procesos no dispararon al marcado (%d disparos)" % disparos
	if not is_equal_approx(factor, DatosPersonajes.MARCA_FACTOR):
		return "Contra el marcado los procesos deben pegar ×%.2f (%.2f)" % [DatosPersonajes.MARCA_FACTOR, factor]
	return "" if caduca else "La marca debe caducar"


## Sus procesos cuentan como invocaciones: etiqueta INVOC, botnet sube su golpe y la Red en malla los usa de nodo.
func test_procesos_cuentan_como_invocaciones(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"consola")
	var jugador: Jugador = escena.jugador
	var etiqueta: bool = jugador.gestor.etiquetas().has(&"INVOC")
	var sin: float = jugador.mejoras.golpe_invocacion(10.0).dano
	escena.aplicar(&"botnet", 1)
	var con: float = jugador.mejoras.golpe_invocacion(10.0).dano
	escena.aplicar(&"arco", 1)
	var malla: bool = jugador.gestor.sinergias.tiene(&"red_en_malla") and jugador.procesos.nodos_activos().size() == DatosPersonajes.PROCESOS_BASE
	escena.aplicar(&"proceso_hijo", 1)
	jugador.procesos.ajustar()
	var hijo: bool = jugador.procesos.nodos().size() == DatosPersonajes.PROCESOS_BASE + 1
	escena.free()
	if not etiqueta:
		return "La Daemonista debe contar como INVOC"
	if not con > sin:
		return "Botnet debe subir el golpe de los procesos"
	if not malla:
		return "Red en malla (RAYO + INVOC de la clase) con los procesos de nodo"
	return "" if hijo else "Proceso hijo: un proceso más"


## Pasiva del Phreaker: +15 % contra aturdidos o con Lag; Retroalimentación la sube.
func test_pasiva_phreaker(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"modem")
	var jugador: Jugador = escena.jugador
	var normal: Enemigo = escena.blanco(Vector2(200, 0))
	var aturdido: Enemigo = escena.blanco(Vector2(200, 60))
	aturdido.salud.estados.aplicar(&"aturdido", 5.0)
	var lento: Enemigo = escena.blanco(Vector2(200, -60))
	lento.salud.estados.aplicar(&"lag")
	var danos: Array[float] = []
	for rival: Enemigo in [normal, aturdido, lento]:
		var golpe: Golpe = Golpe.new(100.0, jugador)
		jugador.mejoras.preparar(golpe, rival)
		danos.append(golpe.dano)
	escena.aplicar(&"retroalimentacion", 1)
	var golpe_extra: Golpe = Golpe.new(100.0, jugador)
	jugador.mejoras.preparar(golpe_extra, aturdido)
	escena.free()
	if not (is_equal_approx(danos[1], danos[0] * (1.0 + DatosPersonajes.RESONANCIA)) and is_equal_approx(danos[2], danos[1])):
		return "Pasiva: +15 %% a aturdidos y con Lag (%s)" % str(danos)
	var esperado: float = 100.0 * (1.0 + DatosPersonajes.RESONANCIA + DatosExploits.valor(&"retroalimentacion", 1))
	return "" if is_equal_approx(golpe_extra.dano, esperado) else "Retroalimentación (%.1f frente a %.1f)" % [golpe_extra.dano, esperado]


func test_enjambre_sierra(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"enjambre")
	var jugador: Jugador = escena.jugador
	jugador.procesos.set_physics_process(false)
	var frente: Enemigo = escena.blanco(Vector2(15, 0))
	var lado: Enemigo = escena.blanco(Vector2(0, 15))
	await escena.esperar(arbol, 1)
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var sierra: bool = jugador.procesos.sierra > 0.0
	jugador.procesos.avanzar(0.016)
	var orbita: float = jugador.procesos.nodos()[0].position.length()
	var dano: float = escena.perdido(frente)
	var de_lado: float = escena.perdido(lado)
	escena.free()
	if not sierra:
		return "El enjambre pone los procesos en sierra"
	if not is_equal_approx(dano, float(DatosArmas.ARMAS[&"enjambre"]["dano"])) or de_lado <= 0.0:
		return "La sierra pega a su daño alrededor (%.1f, lado %.1f)" % [dano, de_lado]
	return "" if orbita > DatosPersonajes.PROCESO_ORBITA else "En sierra los procesos giran más abiertos"


## Módem: cono que atraviesa (hasta MODEM_BLANCOS), empuja y cada MODEM_CADA ondas aturde. Multihilo, perforar y rebote.
func test_modem_cono_y_exploits(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"modem")
	var jugador: Jugador = escena.jugador
	var fila: Array[Enemigo] = []
	for i: int in range(4):
		fila.append(escena.blanco(Vector2(14 + i * 10, 0)))
	var fuera: Enemigo = escena.blanco(Vector2(-30, 0))
	await escena.esperar(arbol, 1)
	var modem: AccionClase = jugador._ataque
	jugador.frente = Vector2.RIGHT
	var tocados: int = modem.cono(jugador, Vector2.RIGHT, 10.0, false)
	var atras: bool = escena.perdido(fuera) == 0.0
	for _i: int in range(DatosPersonajes.MODEM_CADA):
		modem.ejecutar(jugador)
	var aturde: bool = fila[0].salud.estados.tiene(&"aturdido")
	escena.aplicar(&"perforar", 1)
	var con_perforar: int = modem.cono(jugador, Vector2.RIGHT, 10.0, false)
	escena.aplicar(&"multihilo", 1)
	modem.ejecutar(jugador)
	var conos: int = modem._conos.size()
	escena.free()
	if tocados != DatosPersonajes.MODEM_BLANCOS or not atras:
		return "El cono alcanza %d enemigos de frente y ninguno detrás (%d)" % [DatosPersonajes.MODEM_BLANCOS, tocados]
	if not aturde:
		return "La %d.ª onda aturde" % DatosPersonajes.MODEM_CADA
	if con_perforar != DatosPersonajes.MODEM_BLANCOS + 1:
		return "Perforar: el cono alcanza un enemigo más (%d)" % con_perforar
	return "" if conos == 2 else "Multihilo: un cono más (%d)" % conos


func test_modem_rebote(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"modem")
	var jugador: Jugador = escena.jugador
	escena.blanco(Vector2(20, 0))
	var lejos: Enemigo = escena.blanco(Vector2(20, 70))
	await escena.esperar(arbol, 1)
	var modem: AccionClase = jugador._ataque
	modem.cono(jugador, Vector2.RIGHT, 10.0, false)
	var sin: float = escena.perdido(lejos)
	escena.aplicar(&"rebote", 1)
	modem.cono(jugador, Vector2.RIGHT, 10.0, false)
	var con: float = escena.perdido(lejos)
	escena.free()
	return "" if sin == 0.0 and is_equal_approx(con, 10.0 * DatosPersonajes.MODEM_REBOTE_FACTOR) else "Rebote del módem (%.1f → %.1f)" % [sin, con]


## Diapasón: rebota en paredes (2 + Rebote) y deja un anillo al parar.
func test_diapason_rebota_y_anillo(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"diapason")
	var jugador: Jugador = escena.jugador
	var blanco: Enemigo = escena.blanco(Vector2(40, 0))
	await escena.esperar(arbol, 1)
	escena.aplicar(&"rebote", 1)
	jugador._ataque.ejecutar(jugador)
	var balas: Array[Node] = escena.hijos(Proyectil)
	var rebotes: bool = balas.size() == 1 and (balas[0] as Proyectil).rebotes == DatosPersonajes.DIAPASON_REBOTES + 1
	await escena.esperar(arbol, 30)
	var perdido: float = escena.perdido(blanco)
	escena.free()
	var esperado: float = float(DatosArmas.ARMAS[&"diapason"]["dano"]) * (1.0 + DatosPersonajes.DIAPASON_ANILLO_FACTOR)
	if not rebotes:
		return "El diapasón lleva sus rebotes de pared más los de Rebote"
	return "" if is_equal_approx(perdido, esperado) else "Golpe y anillo del diapasón (%.1f frente a %.1f)" % [perdido, esperado]


func test_cron_procesos_kamikaze(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"consola", &"cron")
	var jugador: Jugador = escena.jugador
	var blanco: Enemigo = escena.blanco(Vector2(70, 0))
	await escena.esperar(arbol, 1)
	jugador._habilidad.ejecutar(jugador)
	var lanzados: int = arbol.get_nodes_in_group(DatosPersonajes.GRUPO_KAMIKAZES).size()
	await escena.esperar(arbol, 90)
	var perdido: float = escena.perdido(blanco)
	var quedan: int = arbol.get_nodes_in_group(DatosPersonajes.GRUPO_KAMIKAZES).size()
	escena.free()
	if lanzados != DatosPersonajes.CRON_PROCESOS:
		return "cron lanza %d procesos (%d)" % [DatosPersonajes.CRON_PROCESOS, lanzados]
	var uno: float = DatosArmas.dano_habilidad(&"cron")
	return "" if perdido >= uno * 2.0 and quedan == 0 else "Los kamikaze buscan y explotan (%.1f de daño, quedan %d)" % [perdido, quedan]


func test_sudo_kill_sacrifica_y_vuelve(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"consola", &"sudo_kill")
	var jugador: Jugador = escena.jugador
	jugador.procesos.set_physics_process(false)
	var blanco: Enemigo = escena.blanco(Vector2(80, 0))
	await escena.esperar(arbol, 1)
	jugador._habilidad.ejecutar(jugador)
	var activos: int = jugador.procesos.activos()
	var dano: float = escena.perdido(blanco)
	jugador._habilidad.ejecutar(jugador)
	jugador._habilidad.ejecutar(jugador)
	var sin_procesos: bool = jugador.procesos.activos() == 0 and is_equal_approx(jugador.habilidad_restante, DatosPersonajes.SUDO_REEMBOLSO)
	jugador.procesos.avanzar(DatosPersonajes.SUDO_REGRESO + 0.05)
	var vuelven: int = jugador.procesos.activos()
	escena.free()
	if activos != DatosPersonajes.PROCESOS_BASE - 1:
		return "sudo kill sacrifica un proceso"
	if not is_equal_approx(dano, DatosArmas.dano_habilidad(&"sudo_kill")):
		return "La explosión del sacrificio (%.1f)" % dano
	if not sin_procesos:
		return "Sin procesos no hay sacrificio y se devuelve el enfriamiento"
	return "" if vuelven == DatosPersonajes.PROCESOS_BASE else "Los procesos vuelven a los %.0f s" % DatosPersonajes.SUDO_REGRESO


func test_tono_2600_aturde_y_devuelve(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"modem", &"tono_2600")
	var jugador: Jugador = escena.jugador
	var cerca: Enemigo = escena.blanco(Vector2(40, 0))
	var bala: Proyectil = Proyectil.new()
	bala.configurar(Vector2(30, 30), Vector2.LEFT, 50.0, Golpe.new(5.0, cerca), false)
	escena.add_child(bala)
	await escena.esperar(arbol, 1)
	jugador._habilidad.ejecutar(jugador)
	var aturde: bool = cerca.salud.estados.tiene(&"aturdido")
	await escena.esperar(arbol, 2)
	var devuelta: bool = false
	for nodo: Node in escena.hijos(Proyectil):
		devuelta = devuelta or (nodo as Proyectil).bando_jugador
	escena.free()
	if not aturde:
		return "Tono 2600 aturde a los cercanos"
	return "" if devuelta else "Tono 2600 devuelve las balas enemigas"


func test_ruido_blanco_lag_y_desvio(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"modem", &"ruido_blanco")
	var jugador: Jugador = escena.jugador
	var dentro: Enemigo = escena.blanco(Vector2(DatosPersonajes.RUIDO_DISTANCIA, 10))
	await escena.esperar(arbol, 1)
	jugador._habilidad.ejecutar(jugador)
	var bala: Proyectil = Proyectil.new()
	bala.configurar(dentro.global_position, Vector2.LEFT, 50.0, Golpe.new(5.0, dentro), false)
	escena.add_child(bala)
	await escena.esperar(arbol, 2)
	var lag: bool = dentro.salud.estados.tiene(&"lag")
	var desviada: bool = bala.has_meta(&"ruido") and not bala.rumbo.is_equal_approx(Vector2.LEFT)
	escena.free()
	if not lag:
		return "Ruido blanco pone Lag a los de dentro"
	return "" if desviada else "Ruido blanco desvía los disparos enemigos"


## Matriz: cada arma nueva con cada exploit de ataque permitido a nivel 3 sigue haciendo daño (como test_armas).
func test_matriz_armas_nuevas_por_exploits(arbol: SceneTree) -> String:
	var combinaciones: int = 0
	for arma: StringName in [&"consola", &"enjambre", &"modem", &"diapason"]:
		var clase: StringName = DatosArmas.ARMAS[arma]["clase"]
		for id: StringName in DatosExploits.CATALOGO:
			var fila: Dictionary = DatosExploits.CATALOGO[id]
			var de_ataque: bool = false
			for etiqueta: String in fila["etiquetas"]:
				de_ataque = de_ataque or etiqueta in ["ATQ", "CRIT", "FUEGO", "HIELO", "RAYO", "VENENO", "INVOC"]
			if not de_ataque or not DatosExploits.permitido(id, clase):
				continue
			var escena: Node2D = _escena(arbol, arma)
			if not escena.aplicar(id, DatosExploits.MAXIMO):
				escena.free()
				return "%s no sube a nivel 3 con %s" % [id, arma]
			var distancia: float = float(DatosArmas.ARMAS[arma]["alcance"]) * 0.6 if DatosArmas.ARMAS[arma]["modo"] == &"cuerpo" else 30.0
			var blanco: Enemigo = escena.blanco(Vector2(distancia, 0))
			await escena.esperar(arbol, 1)
			await escena.atacar(arbol, Vector2.RIGHT, 10)
			var perdido: float = escena.perdido(blanco)
			escena.free()
			combinaciones += 1
			if perdido <= 0.0:
				return "%s con %s no hizo daño" % [arma, id]
	return "" if combinaciones >= 4 * 15 else "Pocas combinaciones: %d" % combinaciones


## Módulos y legendarios de V2-3 con las armas nuevas (arma legendaria de cada base nueva ataca y hace daño).
func test_firmware_con_armas_nuevas(arbol: SceneTree) -> String:
	for arma: StringName in [&"consola", &"enjambre", &"modem", &"diapason"]:
		for legendario: StringName in DatosRarezasArma.legendarios_para(arma):
			var escena: Node2D = _escena(arbol, arma)
			var jugador: Jugador = escena.jugador
			jugador.firmware.equipar({"base": String(arma), "rareza": "legendaria", "modulos": [String(DatosRarezasArma.MODULOS[0])], "legendario": String(legendario)})
			var blanco: Enemigo = escena.blanco(Vector2(float(DatosArmas.ARMAS[arma]["alcance"]) * 0.6 if DatosArmas.ARMAS[arma]["modo"] == &"cuerpo" else 30.0, 0))
			await escena.esperar(arbol, 1)
			jugador.frente = Vector2.RIGHT
			escena.control.punteria = Vector2.RIGHT
			jugador.atacar_una_vez()
			await escena.esperar(arbol, 10)
			var perdido: float = escena.perdido(blanco)
			escena.free()
			if perdido <= 0.0:
				return "%s legendaria (%s) no hizo daño" % [arma, legendario]
	return ""


## DPS de cada arma nueva dentro de ±DPS_MARGEN de la media de su clase.
func test_dps_dentro_de_su_clase(_arbol: SceneTree) -> String:
	for clase: StringName in NUEVAS:
		var lista: Array = DatosArmas.POR_CLASE[clase]["armas"]
		var media: float = 0.0
		for id: StringName in lista:
			media += DatosArmas.dps_efectivo(id) / lista.size()
		for id: StringName in lista:
			if absf(DatosArmas.dps_efectivo(id) - media) > media * DatosArmas.DPS_MARGEN:
				return "%s: %.1f de DPS frente a %.1f de media" % [id, DatosArmas.dps_efectivo(id), media]
	return ""


func test_desbloqueo_por_condicion_y_compra(_arbol: SceneTree) -> String:
	var historia: Dictionary = {"personajes": []}
	var meta: Dictionary = {"datos": 0, "victorias": 0, "records_arcade": {"infinito": [], "sprint": []}}
	if DatosPersonajes.desbloqueada(historia, meta, &"daemonista") or DatosPersonajes.desbloqueada(historia, meta, &"phreaker"):
		return "Las clases nuevas empiezan bloqueadas"
	if not DatosPersonajes.desbloqueada(historia, meta, &"rootkit"):
		return "Las de siempre están abiertas"
	meta["victorias"] = 1
	if not DatosPersonajes.desbloqueada(historia, meta, &"daemonista"):
		return "Daemonista: ganar una partida"
	# Récord falso del modo Infinito (el modo llega en V2-5): oleada 14 no basta, la 15 sí.
	meta["records_arcade"]["infinito"] = [{"oleada": 14, "clase": "rootkit"}]
	if DatosPersonajes.desbloqueada(historia, meta, &"phreaker"):
		return "Phreaker no se gana con la oleada 14"
	meta["records_arcade"]["infinito"].append({"oleada": 15, "clase": "rompehielos"})
	if not DatosPersonajes.desbloqueada(historia, meta, &"phreaker"):
		return "Phreaker: oleada 15 de Infinito"
	var nuevas: Array[StringName] = DatosPersonajes.actualizar(historia, meta)
	if nuevas.size() != 2 or not "phreaker" in historia["personajes"]:
		return "actualizar apunta las clases ganadas en historia.personajes"
	# Compra: 350 y 500 datos, una sola vez.
	var otra: Dictionary = {"personajes": []}
	var cartera: Dictionary = {"datos": 400, "victorias": 0, "records_arcade": {}}
	if DatosPersonajes.comprar(otra, cartera, &"phreaker"):
		return "No alcanza para el Phreaker (500)"
	if not DatosPersonajes.comprar(otra, cartera, &"daemonista") or int(cartera["datos"]) != 50:
		return "Comprar la Daemonista por 350"
	if DatosPersonajes.comprar(otra, cartera, &"daemonista") or int(cartera["datos"]) != 50:
		return "No se compra dos veces"
	if DatosPersonajes.oleada_maxima({"records_arcade": "roto"}, "infinito") != 0:
		return "Un récord con otro formato no rompe nada"
	return ""


func test_no_se_puede_elegir_bloqueada(arbol: SceneTree) -> String:
	var historia_antes: Dictionary = Guardado.historia.duplicate(true)
	var meta_antes: Dictionary = Juego.meta.duplicate(true)
	var historia: Dictionary = Guardado.historia
	var meta: Dictionary = Juego.meta
	Guardado.historia["personajes"] = []
	Juego.meta["victorias"] = 0
	Juego.meta["datos"] = 0
	Juego.meta["records_arcade"] = {"infinito": [], "sprint": []}
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	main._nuevo_flujo()
	main.flujo.empezar(&"rompehielos", 21, true)
	await arbol.process_frame
	main._selector()
	await arbol.process_frame
	var fallos: PackedStringArray = []
	var bloqueados: Array[Button] = []
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if nodo.has_meta(&"bloqueada") and bool(nodo.get_meta(&"bloqueada")):
			bloqueados.append(nodo as Button)
	# V2.2: tantas filas bloqueadas como personajes sin desbloquear en este guardado (Daemonista y Phreaker, al menos).
	var esperados: int = DatosClases.ORDEN.size() - DatosPersonajes.disponibles(Guardado.historia, Juego.meta).size()
	if bloqueados.size() != esperados or esperados < 2:
		fallos.append("el portal debe enseñar %d clases bloqueadas (%d)" % [esperados, bloqueados.size()])
	if not bloqueados.is_empty():
		bloqueados[0].pressed.emit()
		await arbol.process_frame
	main._empezar_seleccion(&"phreaker", &"", &"")
	await arbol.process_frame
	if StringName(Juego.partida.get("clase", "")) in NUEVAS:
		fallos.append("se empezó con una clase bloqueada")
	# Con datos se compra en el portal y ya se puede elegir.
	Juego.meta["datos"] = 400
	main._selector()
	await arbol.process_frame
	for nodo: Node in main._caja.find_children("*", "Button", true, false):
		if nodo.has_meta(&"clase") and nodo.get_meta(&"clase") == &"daemonista":
			(nodo as Button).pressed.emit()
			break
	await arbol.process_frame
	if not "daemonista" in Guardado.historia.get("personajes", []) or int(Juego.meta["datos"]) != 50:
		fallos.append("comprar la Daemonista en el portal (datos %d)" % int(Juego.meta["datos"]))
	main._empezar_seleccion(&"daemonista", &"", &"")
	await arbol.process_frame
	if StringName(Juego.partida.get("clase", "")) != &"daemonista":
		fallos.append("tras comprarla se puede elegir")
	main.free()
	arbol.paused = false
	historia.clear()
	historia.merge(historia_antes)
	Guardado.historia = historia
	meta.clear()
	meta.merge(meta_antes)
	Juego.meta = meta
	return "" if fallos.is_empty() else "; ".join(fallos)


func test_guardado_ida_y_vuelta(_arbol: SceneTree) -> String:
	var datos: Dictionary = Guardado.nuevo()
	datos["historia"]["personajes"] = ["daemonista"]
	datos["historia"]["skin"] = {"daemonista": "terminal_verde"}
	datos["historia"]["skins"] = ["terminal_verde"]
	datos["meta"]["records_arcade"]["infinito"] = [{"oleada": 16}]
	Juego.iniciar_partida(&"phreaker", 1717)
	Juego.partida["arma"] = "diapason"
	datos["partida"] = Juego.partida
	if Guardado.escribir(datos, RUTA) != OK:
		return "No se pudo escribir"
	var leido: Dictionary = Guardado.leer(RUTA)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	var historia: Dictionary = leido["historia"]
	if not "daemonista" in historia["personajes"] or DatosSkins.skin_de(historia, &"daemonista", leido["meta"]) != &"terminal_verde":
		return "Personajes y skin no vuelven del guardado"
	if not DatosPersonajes.desbloqueada(historia, leido["meta"], &"phreaker"):
		return "El récord de Infinito del guardado desbloquea al Phreaker"
	return "" if String(leido["partida"]["clase"]) == "phreaker" and String(leido["partida"]["arma"]) == "diapason" else "La partida de una clase nueva no vuelve"


## ARCONTE fase 2 copia cron (explosiones por turnos con aviso) y tono 2600 (ondas con hueco). Que sean esquivables lo
## prueba test_jefes.gd (`test_patrones_tienen_hueco` recorre todas las clases).
func test_arconte_copia_las_habilidades_nuevas(_arbol: SceneTree) -> String:
	var cron: Dictionary = Jefe.datos_patron(&"copia", &"daemonista")
	var tono: Dictionary = Jefe.datos_patron(&"copia", &"phreaker")
	if cron["emisor"] != &"cron" or tono["emisor"] != &"ondas":
		return "Copias de ARCONTE: cron y tono 2600"
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var contexto: Dictionary = {"centro": Vector2.ZERO, "objetivo": Vector2(120, 0), "arena": Rect2(-300, -200, 600, 400), "rng": rng, "clase": &"daemonista"}
	var programa: Array[Dictionary] = Emisor.programa(cron, contexto)
	if programa.size() != int(cron["procesos"]):
		return "La copia de cron suelta %d procesos" % int(cron["procesos"])
	for indice: int in range(programa.size()):
		var desc: Dictionary = programa[indice]
		if desc["tipo"] != &"explosion" or float(desc["aviso"]) < 0.8 or not is_equal_approx(float(desc["t0"]), indice * float(cron["cada"])):
			return "Cada proceso de la copia avisa antes de estallar y por turnos"
	return ""


## Recetas de FX de las clases nuevas: sonido, partículas y sprite existen; y todo el arte nuevo está en el manifiesto
## (NULL de cada clase y arma, procesos, balas, FX y retratos).
func test_fx_y_arte_de_las_clases_nuevas(_arbol: SceneTree) -> String:
	for id: StringName in DatosEfectosPersonajes.CATALOGO:
		var fila: Dictionary = DatosEfectosPersonajes.CATALOGO[id]
		if fila.has("sonido") and not ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % fila["sonido"]):
			return "%s: falta el sonido %s" % [id, fila["sonido"]]
		if fila.has("particulas") and not DatosArte.PARTICULAS.has(StringName(fila["particulas"])):
			return "%s: partículas %s desconocidas" % [id, fila["particulas"]]
		if fila.has("fx") and not Arte.existe(StringName(fila["fx"])):
			return "%s: falta el FX %s" % [id, fila["fx"]]
	for sprite: StringName in [&"null_daemonista", &"null_daemonista_enjambre", &"null_phreaker", &"null_phreaker_diapason", &"proceso",
			&"proceso_kamikaze", &"orden_consola", &"bala_proceso", &"diapason_bala", &"onda_modem", &"tono_2600", &"anillo_diapason",
			&"explosion_proceso", &"marca_daemon", &"sierra_procesos"]:
		if not Arte.existe(sprite):
			return "Falta el sprite %s" % sprite
	for animacion: StringName in [&"quieto", &"correr", &"atacar", &"dash", &"danado", &"muerte"]:
		for clase: StringName in NUEVAS:
			if not Arte.frames(Arte.id_jugador(clase)).has_animation(animacion):
				return "%s sin la animación %s" % [clase, animacion]
	if Arte.retrato(&"null_daemonista") == null or Arte.retrato(&"null_phreaker", true) == null:
		return "Faltan los retratos de las clases nuevas"
	return ""
