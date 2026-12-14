extends RefCounted

## Logros (GDD §14.5): los 30 se disparan con su condición, avisan en pantalla y pagan su premio una sola vez.
## Cosméticos: los colores de visor y estela se eligen solo si están desbloqueados.

## Historia, meta y partida que cumplen cada logro (y solo lo necesario).
func _caso(id: StringName) -> Array:
	var historia: Dictionary = {}
	var meta: Dictionary = {"datos": 0, "victorias": 0, "partidas": 0, "finales": []}
	var partida: Dictionary = {}
	var fila: Dictionary = DatosLogros.LOGROS[id]
	match String(fila["si"]):
		"victoria":
			partida = {"victoria": true}
		"victoria_clase":
			partida = {"victoria": true, "clase": fila["clase"], "compras": 1}
		"victoria_sin_compras":
			partida = {"victoria": true, "compras": 0, "clase": "rompehielos"}
		"victoria_contratos":
			partida = {"victoria": true, "contratos": ["veloces", "niebla", "ciegos"], "compras": 1}
		"victoria_tiempo":
			partida = {"victoria": true, "tiempo": 1200.0, "compras": 1}
		"victoria_sobrecarga":
			partida = {"victoria": true, "sobrecarga": true, "compras": 1}
		"final":
			meta["finales"] = [fila["final"]]
		"sinergias":
			partida = {"sinergias_activadas": ["a", "b", "c", "d"]}
		"nivel":
			partida = {"nivel": 15}
		"artefactos":
			partida = {"artefactos": ["a", "b", "c", "d", "e", "f"]}
		"jefe":
			partida = {"jefes": [{"id": fila["jefe"], "derrotado": true}]}
		"jefe_sin_dano":
			partida = {"jefes_sin_dano": ["cerbero"]}
		"contador":
			historia["contadores"] = {fila["clave"]: int(fila["n"])}
		"serie":
			historia["series"] = [fila["serie"]]
		"escondidos":
			historia["escondidos_hub"] = ["cartero", "abuela_cobol", "cuatro_cero_cuatro", "kernel_panico"]
		"fragmentos":
			var todos: Array = []
			for fragmento: StringName in DatosLore.todos():
				todos.append(String(fragmento))
			historia["fragmentos"] = todos
		"eventos_distintos":
			historia["eventos_distintos"] = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j"]
		# V2-5: logros del Arcade.
		"arcade_oleada":
			partida = {"arcade": {"modo": "infinito", "oleada": int(fila["n"])}}
		"arcade_puntos":
			partida = {"arcade": {"modo": "infinito", "puntos": int(fila["n"])}}
		"sprint_tiempo":
			partida = {"victoria": true, "tiempo": float(fila["s"]) - 1.0, "compras": 1, "arcade": {"modo": "sprint", "dano_jefe": 5.0}}
		"sprint_jefe_sin_dano":
			partida = {"victoria": true, "tiempo": 9999.0, "compras": 1, "arcade": {"modo": "sprint", "dano_jefe": 0.0}}
	return [historia, meta, partida]


func test_treinta_logros_con_condicion_y_premio_unico(_arbol: SceneTree) -> String:
	# V2-5: 30 de la historia y 6 del Arcade. V2.2: +1 de la historia (el final verdadero).
	if DatosLogros.LOGROS.size() != 37:
		return "Deben ser 37 logros"
	var meta_previa: Dictionary = Juego.meta
	var avisos: Array[StringName] = []
	var oyente: Callable = func(id: StringName) -> void: avisos.append(id)
	Eventos.logro_obtenido.connect(oyente)
	var fallo: String = ""
	for id: StringName in DatosLogros.LOGROS:
		var caso: Array = _caso(id)
		var historia: Dictionary = caso[0]
		Juego.meta = caso[1]
		var vacio: Array[StringName] = Logros.comprobar({}, {"datos": 0, "victorias": 0, "finales": []}, {})
		if id in vacio:
			fallo = "%s se dispara sin cumplir nada" % id
			break
		avisos.clear()
		var nuevos: Array[StringName] = Logros.comprobar(historia, Juego.meta, caso[2])
		if not id in nuevos or not id in avisos or not Logros.tiene(historia, id):
			fallo = "%s no se disparó con su condición" % id
			break
		var premio: Dictionary = DatosLogros.LOGROS[id]["premio"]
		var datos: int = int(Juego.meta["datos"])
		var pagado: bool = true
		match String(premio["t"]):
			"datos":
				pagado = datos >= int(premio["n"])
			"visor", "estela":
				pagado = DatosLogros.color_desbloqueado(historia, premio["t"], premio["id"])
			"arma", "habilidad":
				pagado = DatosArmas.desbloqueada(historia, StringName(premio["id"]))
			"contrato":
				pagado = Contratos.desbloqueado(historia, StringName(premio["id"]))
			"fragmento":
				pagado = not historia.get("fragmentos", []).is_empty()
		var segunda: Array[StringName] = Logros.comprobar(historia, Juego.meta, caso[2])
		if not pagado or id in segunda or int(Juego.meta["datos"]) != datos or historia["logros"].count(String(id)) != 1:
			fallo = "%s no pagó su premio una sola vez" % id
			break
	Eventos.logro_obtenido.disconnect(oyente)
	Juego.meta = meta_previa
	return fallo


func test_contadores_al_acabar_la_partida(_arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta
	Juego.meta = {"datos": 0, "victorias": 0, "partidas": 0, "finales": []}
	var historia: Dictionary = {}
	var resumen: Dictionary = {"victoria": false, "eliminados": 120, "secretos": {"grietas": 3, "bovedas": 2},
		"desafios": [{"regla": "horda", "cumplido": true}, {"regla": "sin_dash", "cumplido": false}],
		"eventos": [{"id": "fork"}, {"id": "auditor"}, {"id": "fork"}], "vistos": ["escaner", "cerbero"],
		"sala_alcanzada": 9, "dano_hecho": 1500.0, "nivel": 7, "datos": 40, "tiempo": 300.0}
	for vez: int in range(10):
		Logros.al_terminar(historia, Juego.meta, resumen)
	var correcto: bool = Logros.contador(historia, "muertes") == 10 and Logros.contador(historia, "paredes") == 30
	correcto = correcto and Logros.contador(historia, "bovedas") == 20 and Logros.contador(historia, "eliminados") == 1200
	correcto = correcto and Logros.contador(historia, "desafios") == 10 and historia["eventos_distintos"].size() == 2
	correcto = correcto and Logros.tiene(historia, &"morir_10") and Logros.tiene(historia, &"paredes_20") and Logros.tiene(historia, &"bovedas_10")
	correcto = correcto and Logros.tiene(historia, &"desafios_5") and Logros.tiene(historia, &"eliminados_1000")
	correcto = correcto and historia["vistos"] == ["escaner", "cerbero"]
	var records: Dictionary = historia["records"]
	correcto = correcto and int(records["mas_lejos"]) == 9 and int(records["mas_dano"]) == 1500 and int(records["nivel_maximo"]) == 7 and not records.has("mejor_tiempo")
	resumen["victoria"] = true
	Logros.al_terminar(historia, Juego.meta, resumen)
	correcto = correcto and is_equal_approx(float(historia["records"]["mejor_tiempo"]), 300.0)
	Juego.meta = meta_previa
	return "" if correcto else "Contadores, récords o galería al acabar la partida"


func test_logros_en_plena_partida_y_aviso_en_pantalla(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	var meta: Dictionary = Juego.meta.duplicate(true)
	var hud: Hud = Hud.new()
	hud.sala = flujo.sala
	hud.flujo = flujo
	arbol.root.add_child(hud)
	var carteles: int = hud.get_child_count()
	for id: StringName in [&"overclock", &"buffer_overflow"]:
		flujo.sala.jugador.gestor.aplicar(id)
	Juego.partida["sinergias_activadas"] = ["a", "b", "c", "d"]
	Eventos.publicar_sinergia_activada(&"choque_termico")
	var correcto: bool = Logros.tiene(flujo.historia, &"sinergias_4") and hud.get_child_count() > carteles
	hud.free()
	flujo.free()
	Juego.meta = meta
	return "" if correcto else "El logro de sinergias debe saltar en partida y avisar en el HUD"


func test_cosmeticos_seleccionables(_arbol: SceneTree) -> String:
	var historia: Dictionary = {}
	var correcto: bool = not DatosLogros.elegir_color(historia, "visor", "verde") and DatosLogros.color_visor(historia) == DatosLogros.VISORES["cian"]
	Logros.pagar(historia, {"t": "visor", "id": "verde"})
	correcto = correcto and DatosLogros.elegir_color(historia, "visor", "verde") and DatosLogros.color_visor(historia) == DatosLogros.VISORES["verde"]
	correcto = correcto and not DatosLogros.elegir_color(historia, "estela", "rosa")
	Logros.pagar(historia, {"t": "estela", "id": "rosa"})
	correcto = correcto and DatosLogros.elegir_color(historia, "estela", "rosa") and DatosLogros.color_estela(historia) == DatosLogros.ESTELAS["rosa"]
	return "" if correcto else "Los colores bloqueados no se eligen y los desbloqueados sí"
