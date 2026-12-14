extends SceneTree

## Uso: -- <informe.json> [--inmortal] [--revivir] [--decisiones=a,b] [--ruta=corta|explorar|azar] [--sectores=N] [--arma=rotar --habilidad_clase=rotar] [--contratos=N]
##       -- --nodos <informe1.json> <informe2.json> ...   (todos los tipos de nodo visitados entre todos)
func _initialize() -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	if argumentos.size() > 0 and argumentos[0] == "--nodos":
		var informes: Array = []
		for ruta: String in argumentos.slice(1):
			var leido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
			if leido is Dictionary:
				informes.append(leido)
		var motivo: String = CoberturaInforme.tipos_nodo(informes) if informes.size() == argumentos.size() - 1 else "Informe ilegible"
		if motivo != "":
			printerr(motivo)
		print("Tipos de nodo verificados" if motivo == "" else "Tipos de nodo incompletos", " | ", informes.size(), " informes")
		quit(0 if motivo == "" else 1)
		return
	var esperado: Dictionary = {"inmortal": "--inmortal" in argumentos, "revivir": "--revivir" in argumentos, "ruta": "corta"}
	for argumento: String in argumentos.slice(1):
		if argumento.begins_with("--decisiones="):
			esperado["decisiones"] = Array(argumento.get_slice("=", 1).split(","))
		elif argumento.begins_with("--ruta="):
			esperado["ruta"] = argumento.get_slice("=", 1)
		elif argumento.begins_with("--sectores="):
			esperado["sectores"] = argumento.get_slice("=", 1).to_int()
		elif argumento == "--arma=rotar":
			esperado["armas"] = true
		elif argumento == "--skin=rotar":
			# V2-4: cada partida con una skin y, entre todas, todas las skins (o una por partida si hay menos).
			esperado["skins"] = true
		elif argumento.begins_with("--contratos="):
			esperado["contratos"] = argumento.get_slice("=", 1).to_int()
		elif argumento == "--armas_rareza=legendaria":
			esperado["firmware"] = true
		# V2-5: tandas del Arcade (--modo=infinito|sprint, --oleadas=N).
		elif argumento.begins_with("--modo="):
			esperado["modo"] = argumento.get_slice("=", 1)
		elif argumento.begins_with("--oleadas="):
			esperado["oleadas"] = argumento.get_slice("=", 1).to_int()
	var informe: Variant = JSON.parse_string(FileAccess.get_file_as_string(argumentos[0]))
	if informe is Dictionary and esperado.has("modo"):
		var motivo: String = InformeArcade.verificar(informe, esperado)
		if motivo != "":
			printerr(motivo)
		print("Informe verificado" if motivo == "" else "Informe incompleto", " | ", argumentos[0])
		quit(0 if motivo == "" else 1)
		return
	var correcto: bool = informe is Dictionary and verificar(informe, esperado)
	print("Informe verificado" if correcto else "Informe incompleto", " | ", argumentos[0])
	quit(0 if correcto else 1)

func verificar(informe: Dictionary, esperado: Dictionary = {}) -> bool:
	if int(esperado.get("sectores", DatosZonas.ESCALA.size())) < DatosZonas.ESCALA.size():
		# Partidas cortas (armas y habilidades): sin finales ni cobertura de los tres sectores.
		var corto: String = CoberturaInforme.cortas(informe, esperado)
		if corto == "" and esperado.get("firmware", false):
			corto = CoberturaInforme.firmware(informe)
		if corto != "":
			printerr(corto)
		return corto == ""
	var compras: int = 0
	var elecciones: Dictionary = {}
	var sinergias: Dictionary = {}
	var muertes: Dictionary = {}
	var danos: Dictionary = {}
	for partida: Dictionary in informe["partidas"]:
		compras += int(partida["compras"])
		for id: String in partida["elecciones"]:
			elecciones[id] = int(elecciones.get(id, 0)) + int(partida["elecciones"][id])
		for id: String in partida["sinergias_activadas"]:
			sinergias[id] = int(sinergias.get(id, 0)) + 1
		for id: String in partida["dano_por_tipo"]:
			danos[id] = float(danos.get(id, 0)) + float(partida["dano_por_tipo"][id])
		if not partida["victoria"]:
			var tipo: String = partida["causa_muerte"]
			muertes[tipo] = int(muertes.get(tipo, 0)) + 1
	for id: String in informe["frecuencia_exploits"]:
		if int(informe["frecuencia_exploits"][id]) != int(elecciones.get(id, 0)):
			return false
	for id: String in sinergias:
		if int(informe["por_sinergia"][id]["partidas"]) != int(sinergias[id]):
			return false
	for id: String in danos:
		if not is_equal_approx(float(informe["dano_por_tipo"][id]), danos[id]):
			return false
	for id: String in informe["muertes_por_tipo"]:
		if int(informe["muertes_por_tipo"][id]) != int(muertes.get(id, 0)):
			return false
	var peleas: Dictionary = {}
	var total_peleas: int = 0
	for partida: Dictionary in informe["partidas"]:
		var vencidos: int = 0
		for pelea: Dictionary in partida.get("jefes", []):
			peleas[pelea["id"]] = int(peleas.get(pelea["id"], 0)) + 1
			total_peleas += 1
			vencidos += int(pelea["derrotado"])
		if partida["victoria"] and vencidos != DatosZonas.JEFES.size():
			return false
	if not _finales(informe):
		return false
	for id: String in informe["jefes"]:
		if int(informe["jefes"][id]["peleas"]) != int(peleas.get(id, 0)):
			return false
	var motivo: String = CoberturaInforme.verificar(informe, esperado)
	if motivo != "":
		printerr(motivo)
		return false
	return total_peleas > 0 and compras > 0 and not elecciones.is_empty() and not sinergias.is_empty() and not danos.is_empty()

## Cada victoria registra el final que le toca por sus decisiones; si todas las partidas ganan,
## la política empatía debe llegar al final A, la de control al final B y la de verdadero al C.
func _finales(informe: Dictionary) -> bool:
	var vistos: Dictionary = {}
	var todas: bool = true
	for partida: Dictionary in informe["partidas"]:
		if not partida["victoria"]:
			todas = false
			continue
		var decisiones: Dictionary = partida.get("decisiones", {})
		var esperado: String = DatosFinales.final_de(decisiones, int(partida.get("empatia", 0)))
		if partida.get("final", "") != esperado or decisiones.size() != DatosJefes.DECISIONES.size():
			return false
		vistos[esperado] = true
	if todas:
		var politicas: Array = informe.get("politicas", [])
		if ("empatia" in politicas and not vistos.has("a")) or ("control" in politicas and not vistos.has("b")):
			return false
		# V2.2: la política «verdadero» llega al final C.
		if "verdadero" in politicas and not vistos.has("c"):
			return false
	return true
