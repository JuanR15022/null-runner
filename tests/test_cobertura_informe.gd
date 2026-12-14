extends RefCounted

func _informe(inmortal: bool, solicitado: bool, usadas: int) -> Dictionary:
	var jefes: Array = []
	for id: StringName in DatosZonas.JEFES:
		jefes.append({"id": String(id), "derrotado": true})
	var tipos: Array = []
	for id: StringName in DatosZonas.COSTES:
		tipos.append(String(id))
	var partidas: Array = [
		{"victoria": true, "jefes": jefes, "enfrentados": tipos, "segunda_vida_usada": usadas > 0, "reinicio_usado": usadas > 0},
		{"victoria": true, "jefes": jefes, "enfrentados": [], "segunda_vida_usada": false, "reinicio_usado": false},
	]
	return {"inmortal": inmortal, "partidas": partidas, "revivir": {"solicitado": solicitado, "segunda_vida": usadas, "reinicio": usadas}}


func test_partidas_inmortales_enfrentan_todo(_arbol: SceneTree) -> String:
	if CoberturaInforme.verificar(_informe(true, false, 0)) != "":
		return "Un informe inmortal completo debe aprobar"
	var derrota: Dictionary = _informe(true, false, 0)
	derrota["partidas"][1]["victoria"] = false
	if CoberturaInforme.verificar(derrota) == "":
		return "Una partida inmortal sin victoria debe fallar"
	var sin_tipo: Dictionary = _informe(true, false, 0)
	sin_tipo["partidas"][0]["enfrentados"].erase("glitch")
	if CoberturaInforme.verificar(sin_tipo) == "":
		return "Debe fallar si falta un tipo de enemigo"
	var sin_jefe: Dictionary = _informe(true, false, 0)
	sin_jefe["partidas"][0]["jefes"].pop_back()
	sin_jefe["partidas"][1]["jefes"].pop_back()
	if CoberturaInforme.verificar(sin_jefe) == "":
		return "Debe fallar si falta un jefe"
	var normal: Dictionary = _informe(false, false, 0)
	normal["partidas"][0]["enfrentados"] = []
	return "" if CoberturaInforme.verificar(normal) == "" else "Sin modo inmortal no se exige cobertura"


func test_segunda_vida_y_reinicio_constan_en_el_informe(_arbol: SceneTree) -> String:
	if CoberturaInforme.verificar(_informe(false, true, 1)) != "":
		return "Una partida que usó segunda vida y reinicio debe aprobar"
	if CoberturaInforme.verificar(_informe(false, true, 0)) == "":
		return "Si se pidió ejercitarlos y no se usaron, debe fallar"
	var incoherente: Dictionary = _informe(false, true, 1)
	incoherente["revivir"]["reinicio"] = 0
	return "" if CoberturaInforme.verificar(incoherente) != "" else "El resumen debe coincidir con las partidas"


## Fase 8Q: informe de una partida de tools/qa.sh y lo que se pidió al lanzarla.
func _informe_qa(victoria: bool) -> Array[Dictionary]:
	var jefes: Array = []
	var resumen_jefes: Dictionary = {}
	for id: StringName in DatosZonas.JEFES:
		jefes.append({"id": String(id), "derrotado": true})
		resumen_jefes[String(id)] = {"peleas": 1}
	var partida: Dictionary = {"victoria": victoria, "clase": "rootkit", "arma": "latigo", "habilidad_clase": "senuelo",
		"contratos": ["furia"], "tiempo": 1500.0, "salas_bot": [{"zona": 1}], "sala_alcanzada": 24, "ataques": 300,
		"jefes": jefes, "elecciones": {"virus": 1}, "decisiones": {"bit": "liberar", "boveda": "copiar", "trono": "abrir"},
		"empatia": 2, "final": "a", "muerte": {"causa": "centinela"}, "habilidades_usadas": 12,
		"secretos": {"grietas": 2, "terminales": 1, "cofres": 3}, "desafios": [{"regla": "horda", "cumplido": true}],
		"comandos": ["ls"], "eventos": ["fork"]}
	var informe: Dictionary = {"inmortal": false, "revivir": {"solicitado": false}, "politicas": ["empatia"], "ruta": "explorar",
		"sectores": 3, "errores": [], "salas_atascadas": [], "partidas": [partida], "habilidad": 0.7, "contratos": 1,
		"jefes": resumen_jefes, "frecuencia_exploits": {"virus": 1, "dron": 0}, "semilla": 8000, "eventos": {"fork": 1}}
	var esperado: Dictionary = tools_qa().call("esperado_de", PackedStringArray(["--partidas=1", "--clase=rootkit", "--arma=latigo",
		"--habilidad_clase=senuelo", "--sectores=3", "--ruta=explorar", "--decisiones=empatia", "--habilidad=0.7", "--contratos=1",
		"--semilla=8000"]))
	return [informe, esperado]


func _estropear(caso: String, informe: Dictionary, esperado: Dictionary) -> void:
	var partida: Dictionary = informe["partidas"][0]
	match caso:
		"errores": informe["errores"] = ["x.gd:1 error"]
		"atascada": informe["salas_atascadas"] = [{"zona": 2}]
		"sin partida": informe["partidas"] = []
		"otra arma": esperado["arma"] = "dagas"
		"contratos": esperado["contratos"] = 2
		"ruta": esperado["ruta"] = "corta"
		"inmortal que pierde":
			esperado["inmortal"] = true
			informe["inmortal"] = true
			partida["victoria"] = false
		"victoria sin jefe": partida["jefes"][2]["derrotado"] = false
		"final equivocado": partida["final"] = "b"
		"elecciones mal sumadas": informe["frecuencia_exploits"]["dron"] = 1
		"sala fuera de rango": partida["sala_alcanzada"] = 99
		"sin ataques": partida["ataques"] = 0
		# Revisión 8Q (P2-3).
		"otra semilla": esperado["semilla"] = 8101
		"pelea interminable": partida["jefes"][1]["duracion"] = DatosJefes.PELEA_MAXIMA + 1.0
		"jefe repetido": partida["jefes"][2]["id"] = partida["jefes"][0]["id"]
		"inmortal sin habilidad":
			_inmortal(informe, esperado)
			partida["habilidades_usadas"] = 0


func _inmortal(informe: Dictionary, esperado: Dictionary) -> void:
	esperado["inmortal"] = true
	informe["inmortal"] = true


func tools_qa() -> GDScript:
	return load("res://tools/qa_informe.gd") as GDScript


func test_qa_exige_partida_completa_limpia_y_coherente(_arbol: SceneTree) -> String:
	var par: Array[Dictionary] = _informe_qa(true)
	var motivo: String = CoberturaInforme.qa(par[0], par[1])
	if motivo != "":
		return "Un informe de QA correcto debe aprobar: " + motivo
	for nombre: String in ["errores", "atascada", "sin partida", "otra arma", "contratos", "ruta", "inmortal que pierde",
			"victoria sin jefe", "final equivocado", "elecciones mal sumadas", "sala fuera de rango", "sin ataques",
			"otra semilla", "pelea interminable", "jefe repetido", "inmortal sin habilidad"]:
		var otro: Array[Dictionary] = _informe_qa(true)
		_estropear(nombre, otro[0], otro[1])
		if CoberturaInforme.qa(otro[0], otro[1]) == "":
			return "Debe fallar: " + nombre
	# La misma partida como inmortal exploradora completa aprueba (los fallos de arriba son por su motivo).
	var inmortal: Array[Dictionary] = _informe_qa(true)
	_inmortal(inmortal[0], inmortal[1])
	motivo = CoberturaInforme.qa(inmortal[0], inmortal[1])
	if motivo != "":
		return "Una inmortal exploradora completa debe aprobar: " + motivo
	var derrota: Array[Dictionary] = _informe_qa(false)
	if CoberturaInforme.qa(derrota[0], derrota[1]) != "":
		return "Una derrota normal con su causa debe aprobar"
	derrota[0]["partidas"][0]["muerte"] = {}
	return "" if CoberturaInforme.qa(derrota[0], derrota[1]) != "" else "Una derrota sin causa debe fallar"


func test_qa_cuenta_errores_y_avisos_del_log(_arbol: SceneTree) -> String:
	var log_limpio: String = "Godot Engine v4.7.2\nBot 1/1 | rootkit | victoria\nBot: 1/1 partidas; 0 atascadas; 0 errores | x"
	if not tools_qa().call("lineas_malas", log_limpio).is_empty():
		return "Un log limpio no debe tener líneas malas"
	var sucio: String = log_limpio + "\nSCRIPT ERROR: algo\nWARNING: otra cosa\n   at: foo"
	return "" if tools_qa().call("lineas_malas", sucio).size() == 2 else "Debe contar SCRIPT ERROR y WARNING"


## Revisión 8Q (P2-3): cobertura agregada de la tanda de QA (10 enemigos, tipos de nodo, ambos finales, ≥ 1 victoria normal).
func _tanda_qa() -> Array:
	var tipos: Array = []
	for id: StringName in DatosZonas.COSTES:
		tipos.append(String(id))
	var recorrido: Dictionary = {}
	for tipo: StringName in DatosMapa.TIPOS:
		recorrido[String(tipo)] = 1
	var informes: Array = []
	var esperados: Array = []
	for caso: Array in [[true, "a", false], [true, "b", true], [false, "", false], [true, "a", true]]:
		var partida: Dictionary = {"victoria": caso[0], "final": caso[1], "enfrentados": tipos.duplicate(), "recorrido": recorrido.duplicate()}
		informes.append({"partidas": [partida], "nodos_por_tipo": recorrido.duplicate()})
		esperados.append({"inmortal": caso[2], "ruta": "corta"})
	# Dos inmortales exploradoras: entre las dos exploran todo (a la primera le faltan cofres, a la segunda el desafío).
	var exploradoras: Array = [
		{"secretos": {"grietas": 1, "terminales": 1}, "desafios": [{"cumplido": true}], "comandos": ["ls"], "eventos": ["fork"]},
		{"secretos": {"cofres": 2}, "desafios": [{"cumplido": false}], "comandos": [], "eventos": []},
	]
	for indice: int in range(2):
		esperados[indice + 1 if indice == 0 else 3]["ruta"] = "explorar"
		(informes[indice + 1 if indice == 0 else 3]["partidas"][0] as Dictionary).merge(exploradoras[indice])
		informes[indice + 1 if indice == 0 else 3]["eventos"] = {"fork": 1} if indice == 0 else {}
	return [informes, esperados]


func _estropear_tanda(caso: String, informes: Array, esperados: Array) -> void:
	match caso:
		"falta un enemigo":
			for informe: Dictionary in informes:
				informe["partidas"][0]["enfrentados"].erase("glitch")
		"falta un tipo de nodo":
			for informe: Dictionary in informes:
				informe["partidas"][0]["recorrido"].erase("tienda")
				informe["nodos_por_tipo"].erase("tienda")
		"falta el final B": informes[1]["partidas"][0]["final"] = "a"
		"solo ganan las inmortales": esperados[0]["inmortal"] = true
		"las exploradoras no exploran":
			for informe: Dictionary in informes:
				informe["partidas"][0]["secretos"] = {}


func test_qa_exige_cobertura_agregada(_arbol: SceneTree) -> String:
	var tanda: Array = _tanda_qa()
	var motivo: String = CoberturaInforme.qa_agregado(tanda[0], tanda[1])
	if motivo != "":
		return "Una tanda completa debe aprobar: " + motivo
	for nombre: String in ["falta un enemigo", "falta un tipo de nodo", "falta el final B", "solo ganan las inmortales", "las exploradoras no exploran"]:
		var otra: Array = _tanda_qa()
		_estropear_tanda(nombre, otra[0], otra[1])
		if CoberturaInforme.qa_agregado(otra[0], otra[1]) == "":
			return "Debe fallar la cobertura agregada: " + nombre
	return ""


## Revisión 8Q (P3-11): un informe sin "partidas" no rompe tools/qa_informe.gd (cuenta como fallo, sin error de script).
func test_qa_informe_sin_partidas_no_rompe(_arbol: SceneTree) -> String:
	var carpeta: String = "user://test_qa_sin_partidas"
	DirAccess.make_dir_recursive_absolute(carpeta)
	for par: Array in [["qa00.json", "{}"], ["qa00.log", "Bot 1/1
"], ["qa00.estado", "ok 3"]]:
		var archivo: FileAccess = FileAccess.open(carpeta.path_join(par[0]), FileAccess.WRITE)
		archivo.store_string(par[1])
		archivo.close()
	var fila: Dictionary = tools_qa().call("revisar", carpeta, "qa00", PackedStringArray(["--partidas=1", "--clase=rootkit"]))
	for nombre: String in ["qa00.json", "qa00.log", "qa00.estado"]:
		DirAccess.remove_absolute(carpeta.path_join(nombre))
	DirAccess.remove_absolute(carpeta)
	return "" if String(fila.get("motivo", "")) != "" and (fila["partida"] as Dictionary).is_empty() else "Un informe sin partidas debe fallar sin romper"
