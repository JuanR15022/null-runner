extends RefCounted

## Fase 7B: pruebas que fijan los objetivos de economía y los topes del balance (armadura ≤ 60 %, sin estadísticas
## negativas, sin división por cero con cadencias extremas, todos los exploits a nivel 3 a la vez) y la lógica del
## simulador de balance (árbol parcial del bot y objetivos de `AnalisisBalance`).

const Escenario = preload("res://tests/escenario_mejoras.gd")


## Economía: el árbol completo cabe en 25–40 partidas con 80–150 datos por partida media, y el nodo más barato
## se compra con lo de una partida floja (los datos siempre compran algo en ≤ 2 partidas).
func test_objetivos_de_economia(_arbol: SceneTree) -> String:
	var fallas: Array[String] = []
	# B-029 (punto 5): datos por partida a partir de DATOS_BAJA y ESTADISTICAS.datos (no de constantes sueltas).
	var por_dato_bruto: float = float(DatosZonas.DATOS_BAJA) * DatosCombate.ESTADISTICAS[&"datos"]
	var sin_meta: float = DatosBalance.DATOS_BRUTOS_PARTIDA.x * por_dato_bruto
	if sin_meta < DatosBalance.DATOS_PARTIDA.x or sin_meta > DatosBalance.DATOS_PARTIDA.y:
		fallas.append("una partida media sin meta da %.0f datos (fuera de 80–150)" % sin_meta)
	var partidas: int = partidas_para_el_arbol()
	if partidas < DatosBalance.PARTIDAS_ARBOL.x or partidas > DatosBalance.PARTIDAS_ARBOL.y:
		fallas.append("el árbol se completa en %d partidas (objetivo 25–40)" % partidas)
	var mas_barato: int = 1 << 30
	for rama: Array in DatosMeta.RAMAS.values():
		mas_barato = mini(mas_barato, int(DatosMeta.COSTES[rama[0]][0]))
	# Una partida que muere en el sector 1 tras unas pocas salas: unas 25 bajas (1 dato cada una).
	var partida_floja: int = DatosBalance.DATOS_PARTIDA_FLOJA
	if mas_barato * 1 > partida_floja * 2:
		fallas.append("el nodo más barato (%d) no se paga con dos partidas flojas (%d)" % [mas_barato, partida_floja * 2])
	# Los datos de jefe solo no bastan para la media: la mayor parte sale de jugar (bajas).
	var jefes: int = 0
	for datos: int in DatosJefes.DATOS:
		jefes += datos
	if float(jefes) > DatosBalance.DATOS_PARTIDA.y:
		fallas.append("solo los jefes dan %d datos (más que el máximo por partida)" % jefes)
	return "" if fallas.is_empty() else ", ".join(fallas)


## Partidas para completar el árbol comprando tras cada una lo más barato disponible (como `--meta=progresivo`). Los
## datos de cada partida suben del valor sin meta al del árbol completo según lo comprado y con el bono de utilidad_datos.
func partidas_para_el_arbol() -> int:
	var meta_antes: Dictionary = Juego.meta.duplicate(true)
	Juego.meta = Guardado.nuevo()["meta"]
	var total: int = DatosMeta.coste_total()
	var partidas: int = 0
	while DatosMeta.gastado(Juego.meta["nodos"]) < total and partidas < 1000:
		partidas += 1
		var fraccion: float = float(DatosMeta.gastado(Juego.meta["nodos"])) / total
		var bruto: float = lerpf(DatosBalance.DATOS_BRUTOS_PARTIDA.x, DatosBalance.DATOS_BRUTOS_PARTIDA.y, fraccion)
		var bono: float = 1.0 + DatosMeta.nivel(&"utilidad_datos") * float(DatosMeta.BONOS[&"utilidad_datos"])
		Juego.meta["datos"] += roundi(bruto * float(DatosZonas.DATOS_BAJA) * DatosCombate.ESTADISTICAS[&"datos"] * bono)
		var comprado: bool = true
		while comprado:
			comprado = false
			var mejor: StringName = &""
			for id: StringName in DatosMeta.COSTES:
				if DatosMeta.comprable(id) and (mejor == &"" or DatosMeta.coste(id) < DatosMeta.coste(mejor)):
					mejor = id
			if mejor != &"":
				comprado = DatosMeta.comprar(mejor, Guardado.RUTA, false)
	Juego.meta = meta_antes
	return partidas


## El árbol parcial del simulador gasta como mucho la fracción pedida y el árbol completo compra todo.
func test_arbol_parcial_del_simulador(_arbol: SceneTree) -> String:
	var total: int = DatosMeta.coste_total()
	var vacio: Dictionary = DatosMeta.arbol_parcial(0.0)
	var mitad: Dictionary = DatosMeta.arbol_parcial(0.5)
	var completo: Dictionary = DatosMeta.arbol_parcial(1.0)
	var correcto: bool = vacio.is_empty() and DatosMeta.gastado(completo) == total
	var mayor: int = 0
	for rangos: Array in DatosMeta.COSTES.values():
		for coste: int in rangos:
			mayor = maxi(mayor, coste)
	correcto = correcto and DatosMeta.gastado(mitad) <= total * 0.5 and DatosMeta.gastado(mitad) >= total * 0.5 - mayor
	# Respeta el orden de cada rama: un nodo comprado implica el anterior al completo.
	for rama: Array in DatosMeta.RAMAS.values():
		for paso: int in range(1, rama.size()):
			if int(mitad.get(rama[paso], 0)) > 0:
				correcto = correcto and int(mitad.get(rama[paso - 1], 0)) == DatosMeta.COSTES[rama[paso - 1]].size()
	return "" if correcto else "Árbol parcial: vacío %s, mitad %d de %d, completo %d" % [vacio, DatosMeta.gastado(mitad), total, DatosMeta.gastado(completo)]


## Armadura: por mucho que se acumule (clase, blindaje 3, PARCHE, grito de guerra, corazón frío, élite) no pasa del 60 %
## y siempre entra al menos el 40 % del daño.
func test_armadura_no_pasa_del_tope(arbol: SceneTree) -> String:
	var partida_antes: Dictionary = Juego.partida.duplicate(true)
	var resultado: String = await _test_armadura_no_pasa_del_tope(arbol)
	Juego.partida = partida_antes
	return resultado


func _test_armadura_no_pasa_del_tope(arbol: SceneTree) -> String:
	var escena: Escenario = Escenario.new()
	escena.iniciar(arbol, &"rompehielos")
	var jugador: Jugador = escena.jugador
	escena.aplicar(&"blindaje", 3)
	escena.aplicar(&"corazon_frio", 3)
	jugador.estadisticas.modificar(&"meta_prueba", &"armadura", 0.05)
	jugador.estadisticas.modificar(&"grito_prueba", &"armadura", DatosArmas.GRITO_ARMADURA)
	jugador.estadisticas.modificar(&"corazon_prueba", &"armadura", 0.6)
	jugador.estadisticas.modificar(&"extra_prueba", &"armadura", 5.0)
	var armadura: float = jugador.estadisticas.obtener(&"armadura")
	jugador.salud.invulnerabilidad = 0.0
	var antes: float = jugador.salud.vida
	jugador.salud.recibir(Golpe.new(10.0))
	var recibido: float = antes - jugador.salud.vida
	escena.free()
	var correcto: bool = armadura <= DatosCombate.ARMADURA_MAXIMA + 0.0001 and recibido >= 10.0 * (1.0 - DatosCombate.ARMADURA_MAXIMA) - 0.001
	return "" if correcto else "Armadura %.2f (tope %.2f), daño recibido %.2f de 10" % [armadura, DatosCombate.ARMADURA_MAXIMA, recibido]


## Con todos los exploits a nivel 3, todo el árbol de PARCHE y todos los artefactos, ninguna estadística es negativa
## ni infinita (en las tres clases).
func test_sin_estadisticas_negativas(arbol: SceneTree) -> String:
	var partida_antes: Dictionary = Juego.partida.duplicate(true)
	var resultado: String = await _test_sin_estadisticas_negativas(arbol)
	Juego.partida = partida_antes
	return resultado


func _test_sin_estadisticas_negativas(arbol: SceneTree) -> String:
	for clase: StringName in DatosClases.ORDEN:
		var escena: Escenario = Escenario.new()
		escena.iniciar(arbol, clase)
		var jugador: Jugador = escena.jugador
		Juego.partida["meta_nodos"] = DatosMeta.arbol_parcial(1.0)
		DatosMeta.aplicar(jugador.estadisticas)
		for id: StringName in DatosExploits.CATALOGO:
			if DatosExploits.permitido(id, clase):
				escena.aplicar(id, 3)
		for id: StringName in DatosArtefactos.CATALOGO:
			jugador.aplicar_artefacto(id)
		var malas: Array[String] = []
		for id: StringName in _estadisticas():
			var valor: float = jugador.estadisticas.obtener(id)
			if valor < 0.0 or not is_finite(valor):
				malas.append("%s=%s" % [id, valor])
		for id: StringName in [&"cadencia", &"velocidad", &"enfriamiento", &"dash_recarga", &"vida_max", &"dano"]:
			if jugador.estadisticas.obtener(id) <= 0.0:
				malas.append("%s=0" % id)
		escena.free()
		Juego.partida["meta_nodos"] = {}
		if not malas.is_empty():
			return "%s: %s" % [clase, ", ".join(malas)]
	return ""


func _estadisticas() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(DatosCombate.ESTADISTICAS.keys())
	for id: StringName in [&"alcance", &"arco", &"area", &"proyectiles", &"critico_dano", &"bits", &"xp", &"epicos"]:
		if not id in ids:
			ids.append(id)
	return ids


## Cadencias extremas (casi cero y enormes) en las 9 armas: el tiempo entre ataques es finito y positivo y atacar
## durante unos fotogramas no da daño infinito ni NaN.
func test_cadencias_extremas_sin_division_por_cero(arbol: SceneTree) -> String:
	var partida_antes: Dictionary = Juego.partida.duplicate(true)
	var resultado: String = await _test_cadencias_extremas_sin_division_por_cero(arbol)
	Juego.partida = partida_antes
	return resultado


func _test_cadencias_extremas_sin_division_por_cero(arbol: SceneTree) -> String:
	for arma: StringName in DatosArmas.ARMAS:
		for factor: float in [0.0, 0.000001, 1000.0]:
			var clase: StringName = DatosArmas.ARMAS[arma]["clase"]
			# Como Escenario.iniciar, pero con el arma elegida en la partida antes de crear al jugador.
			Juego.iniciar_partida(clase, 41)
			Juego.partida["arma"] = String(arma)
			var escena: Escenario = Escenario.new()
			escena.process_mode = Node.PROCESS_MODE_DISABLED
			arbol.root.add_child(escena)
			var jugador: Jugador = Jugador.new()
			escena.jugador = jugador
			jugador.clase = clase
			jugador.control = ControlFuente.new()
			escena.add_child(jugador)
			jugador.mejoras.activar()
			jugador.estadisticas.modificar(&"prueba_cadencia", &"cadencia", 0.0, factor)
			var rival: Enemigo = escena.enemigo(Vector2(12, 0))
			jugador.frente = Vector2.RIGHT
			jugador.control.ataque_pulsado = true
			jugador.control.punteria = Vector2.RIGHT
			var correcto: bool = true
			for _vez: int in range(3):
				jugador._procesar_ataque(0.0)
				correcto = correcto and is_finite(jugador._ataque_restante) and jugador._ataque_restante > 0.0
				jugador._ataque_restante = 0.0
				jugador._golpes_dagas = 0
			correcto = correcto and is_finite(rival.salud.vida) and not is_nan(rival.salud.vida)
			escena.free()
			if not correcto:
				return "Cadencia ×%s con %s: espera entre ataques no finita o daño inválido" % [factor, arma]
	return ""


## Todos los exploits de la clase a nivel 3 a la vez, con todo el árbol y todos los artefactos, en una sala de
## combate de verdad jugada por el bot (inmortal) durante unos segundos: no hay errores y todo sigue finito.
func test_todos_los_exploits_a_nivel_tres_no_rompen(arbol: SceneTree) -> String:
	var partida_antes: Dictionary = Juego.partida.duplicate(true)
	var resultado: String = await _test_todos_los_exploits_a_nivel_tres_no_rompen(arbol)
	Juego.partida = partida_antes
	return resultado


func _test_todos_los_exploits_a_nivel_tres_no_rompen(arbol: SceneTree) -> String:
	var hallado: Dictionary = EscenarioExploracion.buscar(&"combate")
	for clase: StringName in DatosClases.ORDEN:
		var exploits: Dictionary = {}
		for id: StringName in DatosExploits.CATALOGO:
			if DatosExploits.permitido(id, clase):
				exploits[String(id)] = DatosExploits.MAXIMO
		var artefactos: Array = []
		for id: StringName in DatosArtefactos.CATALOGO:
			artefactos.append(String(id))
		var flujo: Partida = Partida.new()
		flujo.persistir = false
		flujo.bot = true
		flujo.inmortal = true
		flujo.historia = {"fragmentos": [], "series": [], "escondidos": {}, "escondidos_hub": [], "dialogos_vistos": {}}
		arbol.root.add_child(flujo)
		var datos: Dictionary = Juego.datos_iniciales(clase, hallado["semilla"])
		datos.merge({"zona": hallado["zona"], "sala": hallado["nodo"]["col"], "nodo": hallado["nodo"]["id"], "exploits": exploits,
			"artefactos": artefactos, "meta_nodos": DatosMeta.arbol_parcial(1.0), "nivel": DatosClases.NIVEL_MAXIMO}, true)
		flujo.continuar(datos)
		var jugador: Jugador = flujo.sala.jugador
		var bien: bool = true
		# V2-1: con la decoración sólida (cobertura) los drones y torretas a nivel 3 limpian oleadas antes de que el bot
		# llegue a pegar: se mira al menos 10 s y, si aún no atacó, hasta 30 s (para en cuanto ataca).
		for paso: int in range(1800):
			await arbol.physics_frame
			if not is_instance_valid(flujo.sala):
				break
			jugador = flujo.sala.jugador
			bien = bien and is_finite(jugador.salud.vida) and jugador.salud.vida > 0.0 and is_finite(jugador.global_position.x)
			for nodo: Node in arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
				var enemigo: Enemigo = nodo as Enemigo
				bien = bien and not is_nan(enemigo.salud.vida)
			if not bien or (paso >= 600 and jugador.ataques_hechos > 0):
				break
		var ataques: int = jugador.ataques_hechos if is_instance_valid(jugador) else 0
		flujo.free()
		if not bien or ataques <= 0:
			return "%s con todos los exploits a nivel 3: valores inválidos o no atacó (%d ataques)" % [clase, ataques]
	return ""


## Objetivos del simulador sobre datos inventados: cuenta bien victorias, llegada al jefe 1, curva y exploits.
func test_analisis_de_objetivos(_arbol: SceneTree) -> String:
	var partidas: Array = []
	for i: int in range(20):
		var gana: bool = i < 5
		partidas.append({"clase": String(DatosClases.ORDEN[i % 3]), "victoria": gana, "tiempo": 1800.0, "datos": 100, "bonus_contratos": 0,
			"jefes": [{"id": "cerbero", "duracion": 120.0, "derrotado": true}] if i < 12 else [],
			"elecciones": {"overclock": 1} if i % 2 == 0 else {"blindaje": 1}, "exploits": {}, "sinergias_activadas": [],
			"salas_bot": [{"zona": 1, "col": 1, "tipo": "combate", "combate": 60.0, "dano": 10.0}, {"zona": 1, "col": 2, "tipo": "combate", "combate": 60.0, "dano": 20.0}]})
	var lotes: Array = [{"grupo": "base", "informe": {"habilidad": 0.7, "partidas": partidas}}]
	var lista: Array[Dictionary] = AnalisisBalance.partidas(lotes, "base", 0.7)
	var correcto: bool = lista.size() == 20 and is_equal_approx(AnalisisBalance.tasa(lista), 0.25)
	correcto = correcto and is_equal_approx(AnalisisBalance.tasa_jefe1(lista), 0.6)
	var curva: Array[Dictionary] = AnalisisBalance.curva(lista)
	correcto = correcto and curva.size() == 2 and is_equal_approx(AnalisisBalance.saltos(curva)[1], 1.0)
	var exploits: Dictionary = AnalisisBalance.exploits(lista)
	correcto = correcto and is_equal_approx(float(exploits["overclock"]["tasa"]), 0.5) and is_equal_approx(float(exploits["ojo_critico"]["tasa"]), 0.0)
	var objetivos: Array[Dictionary] = AnalisisBalance.objetivos(lotes)
	correcto = correcto and objetivos[0]["cumple"] == true
	# La curva sube un 100 %: el objetivo de la curva no se cumple.
	for fila: Dictionary in objetivos:
		if String(fila["nombre"]).begins_with("Curva"):
			correcto = correcto and fila["cumple"] == false
	var texto: String = AnalisisBalance.markdown(lotes, "## Cambios de balance\n\nprueba")
	correcto = correcto and AnalisisBalance.extraer_cambios(texto).strip_edges() == "## Cambios de balance\n\nprueba"
	return "" if correcto else "El análisis del simulador no cuenta bien los objetivos"


## B-029 (P3-11): a 0,4 todas las clases pierden y eso diluye la brecha del acumulado; la fila por nivel la detecta.
func test_dispersion_de_clases_por_nivel(_arbol: SceneTree) -> String:
	var lotes: Array = []
	for nivel: float in [0.4, 0.7, 0.95]:
		var partidas: Array = []
		for i: int in range(12):
			var clase: StringName = DatosClases.ORDEN[i % 3]
			# A 0,7: Script-Kiddie gana 3 de 4 y Rootkit 1 de 4 (50 puntos); a 0,95 todas 3 de 4; a 0,4 ninguna.
			var gana: bool = false
			if nivel > 0.9:
				gana = i < 9
			elif nivel > 0.5:
				gana = (clase == &"script_kiddie" and i < 9) or (clase != &"script_kiddie" and i < 3)
			partidas.append({"clase": String(clase), "victoria": gana, "tiempo": 1800.0, "jefes": [], "elecciones": {}, "exploits": {},
				"sinergias_activadas": [], "salas_bot": []})
		lotes.append({"grupo": "base", "informe": {"habilidad": nivel, "partidas": partidas}})
	var filas: Dictionary = {}
	for fila: Dictionary in AnalisisBalance.objetivos(lotes):
		filas[String(fila["nombre"])] = fila["cumple"]
	if filas.get("Clases a ≤ 15 puntos entre sí (0,7 sin meta)") != false:
		return "La brecha a 0,7 debe marcarse aunque el acumulado la diluya"
	return "" if filas.get("Clases a ≤ 15 puntos entre sí (0,95 sin meta)") == true else "A 0,95 las clases están igualadas"


## B-029 (punto 3): ningún golpe de un enemigo común (en su peor sala del sector, élite y con Sobrecarga, también la
## explosión del élite «explosivo» y la sombra con el tope de tu daño) supera el golpe más fuerte del jefe de su sector,
## y ningún golpe (enemigo o jefe) pasa del 25 % de la vida base de la clase más frágil.
func test_ningun_golpe_comun_supera_al_jefe_ni_el_cuarto_de_vida(_arbol: SceneTree) -> String:
	var fragil: float = INF
	for clase: StringName in DatosClases.CLASES:
		fragil = minf(fragil, float(DatosClases.CLASES[clase]["vida"]))
	var tope: float = fragil * 0.25
	var sobrecarga: float = DatosMeta.SOBRECARGA_COMBATE
	var ultima: int = DatosZonas.PASOS.size() - 1
	for zona: int in range(1, DatosZonas.ESCALA.size() + 1):
		var jefe: StringName = DatosZonas.JEFES[zona - 1]
		var golpe_jefe: float = float(DatosEnemigos.TIPOS[&"jefe"]["dano"])
		for fase: Array in DatosJefes.CICLOS[jefe]:
			for patron: StringName in fase:
				golpe_jefe = maxf(golpe_jefe, float(DatosJefes.PATRONES[patron]["dano"]))
		if golpe_jefe * sobrecarga > tope + 0.001:
			return "El jefe %s pega %.1f con Sobrecarga (tope %.1f)" % [jefe, golpe_jefe * sobrecarga, tope]
		var tipos: Dictionary = DatosZonas.PESOS[zona - 1].duplicate()
		if tipos.has("gusano"):
			tipos["gusanito"] = 1
		var escala: float = 0.0
		for sala: int in range(ultima + 1):
			escala = maxf(escala, DatosZonas.escala_dano(zona, sala))
		var golpes: Dictionary = {"explosión de élite": DatosEnemigos.EXPLOSION_ELITE,
			"sombra": float(DatosEnemigos.TIPOS[&"espejo"]["dano"]) * DatosEventos.SOMBRA_DANO_MAX / DatosZonas.DANO_ELITE}
		for id: String in tipos:
			golpes[id] = float(DatosEnemigos.TIPOS[StringName(id)]["dano"])
		for id: String in golpes:
			var golpe: float = float(golpes[id]) * escala * DatosZonas.DANO_ELITE * sobrecarga
			if golpe > golpe_jefe * sobrecarga + 0.001:
				return "Sector %d: %s pega %.1f y el jefe %s como mucho %.1f" % [zona, id, golpe, jefe, golpe_jefe * sobrecarga]
			if golpe > tope + 0.001:
				return "Sector %d: %s pega %.1f (más del 25 %% de %.0f)" % [zona, id, golpe, fragil]
	return ""


## B-029 (puntos 7 y 9): recortes de vida máxima acumulados (contrato Frágil, Batería, varios Mercado negro y pactos)
## sobre la clase más frágil: la vida máxima nunca baja del 25 % de la base (ni de 1) y las divisiones siguen finitas;
## recargas y cadencia con recortes enormes siguen > 0.
func test_recortes_acumulados_tienen_suelo(arbol: SceneTree) -> String:
	var partida_antes: Dictionary = Juego.partida.duplicate(true)
	var escena: Escenario = Escenario.new()
	escena.iniciar(arbol, &"script_kiddie")
	var jugador: Jugador = escena.jugador
	var base: float = float(DatosClases.CLASES[&"script_kiddie"]["vida"])
	jugador.estadisticas.modificar(&"contrato_fragil", &"vida_max", 0.0, 1.0, DatosContratos.FRAGIL_VIDA)
	jugador.aplicar_artefacto(&"bateria")
	jugador.estadisticas.modificar(&"exploracion_vida", &"vida_max", -20.0 * 6.0)
	for pacto: int in range(4):
		jugador.estadisticas.modificar(StringName("pacto_%d" % pacto), &"vida_max", 0.0, 1.0, -0.3)
	for id: StringName in [&"enfriamiento", &"dash_recarga", &"cadencia", &"velocidad"]:
		jugador.estadisticas.modificar(&"recorte_prueba", id, 0.0, 0.01, -5.0)
	var fallos: Array[String] = []
	var maxima: float = jugador.salud.maxima()
	if maxima < base * DatosCombate.SUELOS_BASE[&"vida_max"] - 0.001 or maxima < DatosCombate.SUELO_VIDA:
		fallos.append("vida máxima %.2f (suelo %.1f)" % [maxima, base * DatosCombate.SUELOS_BASE[&"vida_max"]])
	if not is_finite(jugador.salud.vida / maxima) or jugador.salud.vida > maxima or jugador.salud.vida <= 0.0:
		fallos.append("vida %.2f de %.2f" % [jugador.salud.vida, maxima])
	if not is_finite(jugador._crear_golpe(10.0).dano):
		fallos.append("el golpe del jugador no es finito")
	for id: StringName in [&"enfriamiento", &"dash_recarga", &"cadencia", &"velocidad"]:
		if jugador.estadisticas.obtener(id) <= 0.0:
			fallos.append("%s = %.3f" % [id, jugador.estadisticas.obtener(id)])
	escena.free()
	Juego.partida = partida_antes
	return "" if fallos.is_empty() else ", ".join(fallos)


## Fase 8R: ninguna pelea de jefe pasa de DatosJefes.PELEA_MAXIMA (comprobación dura del simulador y de la QA) y el
## percentil 90 por clase y jefe se mide y se marca fuera de 90–200 s.
func test_peleas_de_jefe_con_tope_y_p90(_arbol: SceneTree) -> String:
	var partidas: Array = []
	for i: int in range(9):
		var jefes: Array = []
		for id: StringName in DatosZonas.JEFES:
			jefes.append({"id": String(id), "duracion": 120.0 + i, "derrotado": true})
		partidas.append({"clase": String(DatosClases.ORDEN[i % 3]), "victoria": true, "tiempo": 1800.0, "jefes": jefes, "elecciones": {},
			"exploits": {}, "sinergias_activadas": [], "salas_bot": []})
	var lotes: Array = [{"grupo": "base", "informe": {"habilidad": 0.7, "partidas": partidas}}]
	if AnalisisBalance.peleas_largas(lotes) != "":
		return "Peleas normales no deben marcarse como largas"
	var filas: Dictionary = {}
	for fila: Dictionary in AnalisisBalance.objetivos(lotes):
		filas[String(fila["nombre"]).get_slice(" (", 0)] = fila["cumple"]
	if filas.get("Ninguna pelea de jefe > %.0f s" % DatosJefes.PELEA_MAXIMA) != true or filas.get("P90 de pelea 90–200 s por clase y jefe") != true:
		return "Con todas las peleas en 120–128 s los objetivos de jefe deben cumplirse: %s" % filas
	partidas[4]["jefes"][1]["duracion"] = DatosJefes.PELEA_MAXIMA + 5.0
	if AnalisisBalance.peleas_largas(lotes) == "":
		return "Una pelea de más de %.0f s debe fallar" % DatosJefes.PELEA_MAXIMA
	filas.clear()
	for fila: Dictionary in AnalisisBalance.objetivos(lotes):
		filas[String(fila["nombre"]).get_slice(" (", 0)] = fila["cumple"]
	if filas.get("Ninguna pelea de jefe > %.0f s" % DatosJefes.PELEA_MAXIMA) != false or filas.get("P90 de pelea 90–200 s por clase y jefe") != false:
		return "La pelea larga debe marcar el tope y el P90 de su clase y jefe"
	return "" if is_equal_approx(AnalisisBalance.percentil([1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0], 0.9), 9.0) else "Percentil 90 mal calculado"


## V2-3: economía de la tienda ampliada y del comerciante. Con los bits de un sector de una partida media (bajas por
## sector × BITS_BAJA): tras lo de antes (curar, 2 exploits, artefacto) y el arma típica del comerciante de antes del
## jefe, quedan bits para ~2–3 cosas nuevas de la tienda (DatosTienda.COSAS_MAS), y comprarlo todo no cabe.
func test_economia_tienda_v2(_arbol: SceneTree) -> String:
	var bits_sector: float = DatosBalance.DATOS_BRUTOS_PARTIDA.x / DatosZonas.ESCALA.size() * DatosZonas.BITS_BAJA
	var exploit_medio: float = 0.0
	for rareza: String in DatosZonas.PRECIOS_RAREZA:
		exploit_medio += float(DatosZonas.PRECIOS_RAREZA[rareza]) / DatosZonas.PRECIOS_RAREZA.size()
	var antes: float = DatosZonas.PRECIOS[&"curar"] + DatosZonas.EXPLOITS_TIENDA * exploit_medio + DatosZonas.PRECIOS[&"artefacto"]
	# Precio esperado de un arma de tienda (sector 1, sin legendarias) y de una del comerciante (un escalón más).
	var arma_tienda: float = _precio_esperado(DatosRarezasArma.pesos(1))
	var arma_comerciante: float = _precio_esperado(DatosRarezasArma.pesos(1, 0.0, 1))
	var consumible_medio: float = 0.0
	for id: StringName in DatosConsumibles.IDS:
		consumible_medio += DatosConsumibles.precio(id) / float(DatosConsumibles.IDS.size())
	# Cosas nuevas típicas de la tienda: un arma, un consumible, una llave, una reforja y subir a rara.
	var nuevas: Array[float] = [arma_tienda, consumible_medio, float(DatosTienda.LLAVE), float(DatosTienda.REFORJAR), float(DatosTienda.MEJORAR[&"rara"])]
	var medio: float = 0.0
	var todo: float = antes + arma_tienda + float(DatosTienda.RESURTIR)
	for precio: float in nuevas:
		medio += precio / nuevas.size()
		todo += precio
	var cosas: float = (bits_sector - antes - arma_comerciante) / medio
	if cosas < DatosTienda.COSAS_MAS.x or cosas >= DatosTienda.COSAS_MAS.y + 1.0:
		return "Con %.0f bits por sector caben %.1f cosas nuevas (objetivo %d–%d)" % [bits_sector, cosas, DatosTienda.COSAS_MAS.x, DatosTienda.COSAS_MAS.y]
	if todo + arma_comerciante <= bits_sector:
		return "Con %.0f bits por sector se compra todo (%.0f)" % [bits_sector, todo + arma_comerciante]
	return ""


## Precio medio de un arma con esos pesos de rareza (la legendaria no se vende: su peso va a épica).
func _precio_esperado(pesos: Array[float]) -> float:
	var total: float = 0.0
	var suma: float = 0.0
	for i: int in range(DatosRarezasArma.ORDEN.size() - 1):
		var peso: float = pesos[i] + (pesos[3] if i == 2 else 0.0)
		suma += peso
		total += peso * int(DatosRarezasArma.RAREZAS[DatosRarezasArma.ORDEN[i]]["precio"])
	return total / suma
