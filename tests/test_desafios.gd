extends RefCounted

## Las 8 reglas de desafío (GDD §14.5): cada una se puede cumplir y fallar; el premio es doble o normal.

func _con_regla(flujo: Partida, regla: StringName) -> Desafio:
	if flujo.sala.desafio != null:
		flujo.sala.desafio.free()
	var desafio: Desafio = Desafio.new()
	desafio.regla = regla
	flujo.sala.desafio = desafio
	flujo.sala.add_child(desafio)
	desafio.preparar(flujo.sala)
	desafio.set_physics_process(false)
	return desafio


## Rompe la regla de la manera que le corresponde.
func _fallar(flujo: Partida, desafio: Desafio) -> void:
	var sala: Sala = flujo.sala
	match desafio.regla:
		&"sin_dano":
			desafio.impactos = DatosSecretos.SIN_DANO_IMPACTOS + 1
		&"contrarreloj":
			sala.tiempo = DatosSecretos.CONTRARRELOJ + 1.0
		&"horda":
			sala.tiempo = DatosSecretos.HORDA_TIEMPO + 1.0
		&"sin_dash":
			sala.jugador.dashes_hechos += 1
		&"oscuras":
			sala.dano_recibido = sala.jugador.salud.maxima() * (DatosSecretos.OSCURAS_DANO + 0.05)
		&"suelo_borra":
			var totales: Dictionary = Juego.partida.get_or_add("dano_por_tipo", {})
			totales["borrado"] = float(totales.get("borrado", 0.0)) + DatosSecretos.BORRADO_DANO
		&"solo_habilidad":
			sala.jugador.ataques_hechos += 1
		&"proteger":
			desafio.danar_nodo(DatosSecretos.PROTEGER_VIDA * 2.0)


func test_cada_regla_se_cumple_y_se_falla(arbol: SceneTree) -> String:
	for regla: StringName in DatosSecretos.REGLAS:
		for cumplir: bool in [true, false]:
			var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"desafio")
			if flujo == null:
				return "No se encontró un desafío"
			var oleadas_base: int = flujo.sala.oleadas.size()
			var desafio: Desafio = _con_regla(flujo, regla)
			# B-029 (punto 1): la horda suma oleadas a las de la sala (antes pedía 4 y cualquier sala ya tenía 4–5).
			if regla == &"horda" and flujo.sala.oleadas.size() != oleadas_base + DatosSecretos.HORDA_EXTRA:
				flujo.free()
				return "La horda debe sumar %d oleadas a las %d de la sala (tiene %d)" % [DatosSecretos.HORDA_EXTRA, oleadas_base, flujo.sala.oleadas.size()]
			flujo.sala.tiempo = 5.0
			if not cumplir:
				_fallar(flujo, desafio)
			var llaves: int = Juego.partida["llaves"]
			var datos: int = Juego.partida["datos"]
			var bits: int = Juego.partida["bits"]
			flujo.exploracion.al_despejar(flujo.sala)
			var registro: Dictionary = Juego.partida["desafios"].back()
			var correcto: bool = registro["regla"] == String(regla) and registro["cumplido"] == cumplir
			# Cumplir: datos y oferta de exploit raro o mejor (V2.5 B5: ya sin llave). Fallar: nada extra (P3-6).
			if cumplir:
				var premio: bool = Juego.partida["llaves"] == llaves and Juego.partida["datos"] == datos + DatosSecretos.DESAFIO_DATOS
				correcto = correcto and premio and not flujo.ofertas.is_empty()
				for id: StringName in flujo.ofertas:
					correcto = correcto and DatosExploits.CATALOGO[id]["rareza"] != "C"
			else:
				correcto = correcto and Juego.partida["llaves"] == llaves and Juego.partida["bits"] == bits and Juego.partida["datos"] == datos and flujo.ofertas.is_empty()
			flujo.free()
			if not correcto:
				return "Regla %s (%s)" % [regla, "cumplir" if cumplir else "fallar"]
	return ""


func test_suelo_que_se_borra_y_nodo_a_proteger(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"desafio")
	var borrado: Desafio = _con_regla(flujo, &"suelo_borra")
	for i: int in range(6):
		borrado._borrar_baldosa()
	var peligros: int = 0
	for hijo: Node in borrado.get_children():
		if hijo is Peligro and (hijo as Peligro).golpe.etiquetas.has(&"borrado"):
			peligros += 1
	var protegido: Desafio = _con_regla(flujo, &"proteger")
	var enemigo: Enemigo = load(DatosEnemigos.GUIONES[&"escaner"]).new()
	enemigo.objetivo = flujo.sala.jugador
	enemigo.navegacion = flujo.sala.navegacion
	enemigo.position = flujo.sala.datos.centro(flujo.sala.datos.tamano / 2)
	flujo.sala.add_child(enemigo)
	enemigo.set_physics_process(false)
	var antes: float = protegido.nodo_vida
	protegido._atacar_nodo()
	var correcto: bool = peligros > 0 and protegido.nodo_vida < antes and protegido.cumpliendo()
	flujo.free()
	return "" if correcto else "El suelo debe borrarse con peligros y el nodo perder vida con enemigos cerca"


func test_bot_respeta_sin_dash(arbol: SceneTree) -> String:
	var hallado: Dictionary = EscenarioExploracion.buscar(&"desafio", func(nodo: Dictionary) -> bool: return nodo["regla"] == &"sin_dash")
	if hallado.is_empty():
		return "No se encontró un desafío sin dash"
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.bot = true
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(&"rootkit", hallado["semilla"])
	datos.merge({"zona": hallado["zona"], "sala": hallado["nodo"]["col"], "nodo": hallado["nodo"]["id"]}, true)
	flujo.continuar(datos)
	var correcto: bool = (flujo.sala.control as ControlBot).sin_dash
	flujo.free()
	return "" if correcto else "El bot no debe usar dash en el desafío sin dash"


## B-029 (punto 10): «sin daño» tolera exactamente un impacto; los golpes periódicos (quemadura) no cuentan aparte.
func test_sin_dano_tolera_un_solo_impacto(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"desafio")
	if flujo == null:
		return "No se encontró un desafío"
	var desafio: Desafio = _con_regla(flujo, &"sin_dano")
	var salud: Salud = flujo.sala.jugador.salud
	salud.inmortal = true
	var resultado: String = ""
	var golpe: Golpe = Golpe.new(salud.maxima() * 0.3)
	salud.invulnerabilidad = 0.0
	salud.recibir(golpe)
	if not desafio.cumpliendo():
		resultado = "Un solo impacto (aunque fuerte) debe tolerarse"
	var quemadura: Golpe = Golpe.new(2.0)
	quemadura.etiquetas.append(&"periodico")
	for _vez: int in range(5):
		salud.recibir(quemadura)
	if resultado == "" and not desafio.cumpliendo():
		resultado = "La quemadura no cuenta como impactos aparte"
	salud.invulnerabilidad = 0.0
	salud.recibir(Golpe.new(1.0))
	if resultado == "" and desafio.cumpliendo():
		resultado = "El segundo impacto debe fallar el desafío"
	if resultado == "" and not Descripciones.texto("REGLA_SIN_DANO").contains(str(DatosSecretos.SIN_DANO_IMPACTOS)):
		resultado = "El texto de la regla debe decir que tolera 1 golpe"
	flujo.free()
	return resultado


## B-029 (punto 2): «solo habilidad» no sale con habilidades sin daño (el mapa la cambia) y, con la recarga del
## desafío, cada habilidad con daño llega al menos a SOLO_HABILIDAD_MINIMO del daño por segundo del arma de su clase.
func test_solo_habilidad_es_posible(arbol: SceneTree) -> String:
	for zona: int in range(1, 4):
		for semilla: int in range(40):
			Juego.iniciar_partida(&"rompehielos", 900 + semilla)
			var sector: Dictionary = MapaSector.generar(zona, Juego.rng_mundo(zona, DatosMapa.FLUJO_MAPA))
			for nodo: Dictionary in sector["nodos"].values():
				nodo["regla"] = &"solo_habilidad" if nodo["tipo"] == &"desafio" else nodo.get("regla", &"")
			var copia: Dictionary = sector.duplicate(true)
			Partida.ajustar_reglas(sector, &"grito_guerra")
			Partida.ajustar_reglas(copia, &"embestida")
			for nodo: Dictionary in sector["nodos"].values():
				if nodo.get("regla", &"") == &"solo_habilidad":
					return "Con grito de guerra (sin daño) no debe salir «solo habilidad»"
			for nodo: Dictionary in copia["nodos"].values():
				if nodo["tipo"] == &"desafio" and nodo["regla"] != &"solo_habilidad":
					return "Con una habilidad con daño «solo habilidad» se queda"
	for id: StringName in DatosArmas.HABILIDADES:
		if not DatosArmas.hace_dano(id):
			continue
		var clase: StringName = DatosArmas.HABILIDADES[id]["clase"]
		var por_uso: float = DatosArmas.dano_habilidad(id) * float(DatosArmas.HABILIDAD_GOLPES.get(id, 1.0))
		var recarga: float = float(DatosArmas.HABILIDADES[id]["enfriamiento"]) * DatosSecretos.SOLO_HABILIDAD_ENFRIAMIENTO
		var arma: float = DatosArmas.dps_efectivo(DatosArmas.base_arma(clase))
		if por_uso / recarga < arma * DatosSecretos.SOLO_HABILIDAD_MINIMO:
			return "%s: %.1f de daño por segundo en «solo habilidad» frente a %.1f del arma" % [id, por_uso / recarga, arma]
	# La recarga rápida se aplica durante el desafío y se quita al acabar.
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"desafio")
	if flujo == null:
		return "No se encontró un desafío"
	var desafio: Desafio = _con_regla(flujo, &"solo_habilidad")
	var jugador: Jugador = flujo.sala.jugador
	var durante: float = jugador.estadisticas.obtener(&"enfriamiento")
	desafio.set_physics_process(true)
	flujo.sala.despejada = true
	await arbol.physics_frame
	await arbol.physics_frame
	var despues: float = jugador.estadisticas.obtener(&"enfriamiento")
	flujo.free()
	if not is_equal_approx(durante, despues * DatosSecretos.SOLO_HABILIDAD_ENFRIAMIENTO):
		return "La recarga del desafío no se aplica o no se quita (%.2f durante, %.2f después)" % [durante, despues]
	return ""
