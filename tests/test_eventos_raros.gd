extends RefCounted

## Eventos raros (GDD §14.3): todas las ramas de todos los eventos se ejecutan sin error y aplican su efecto.

const ESTADO: Dictionary = {"bits": 120, "datos": 30, "exploits": {"overclock": 1, "ram_extra": 2}, "empatia": 1, "llaves": 0}


func test_hay_dieciseis_eventos_o_mas_con_textos(_arbol: SceneTree) -> String:
	if DatosEventos.EVENTOS.size() < 16:
		return "Hacen falta al menos 16 eventos"
	var textos: Dictionary = _textos()
	for id: StringName in DatosEventos.EVENTOS:
		var evento: Dictionary = DatosEventos.EVENTOS[id]
		var claves: Array = evento["intro"] + evento.get("intro_2", [])
		if not DatosDialogos.PERSONAJES.has(evento["quien"]):
			return "Personaje desconocido en %s" % id
		for opcion: Dictionary in evento["opciones"]:
			claves.append(opcion["texto"])
			var suma: float = 0.0
			for resultado: Dictionary in opcion["resultados"]:
				claves.append(resultado["texto"])
				suma += float(resultado["prob"])
			if not is_equal_approx(suma, 1.0):
				return "Las probabilidades de %s/%s no suman 1" % [id, opcion["id"]]
			# La probabilidad se ve: un marcador {pN} por resultado cuando hay azar, en los dos idiomas (fase 8R: Descripciones).
			var azar: int = opcion["resultados"].size() if opcion["resultados"].size() > 1 or float(opcion["resultados"][0]["prob"]) < 1.0 else 0
			for columna: int in [1, 2]:
				var marcas: int = 0
				for indice: int in range(opcion["resultados"].size()):
					marcas += int(textos.get(opcion["texto"], ["", "", ""])[columna].contains("{p%d}" % indice))
				if textos.has(opcion["texto"]) and marcas != azar:
					return "La opción %s/%s no muestra sus probabilidades" % [id, opcion["id"]]
		for clave: String in claves:
			if not textos.has(clave) or textos[clave][1].strip_edges().is_empty() or textos[clave][2].strip_edges().is_empty():
				return "Falta el texto %s" % clave
	for clave: String in DatosEventos.BLOQUEOS.values():
		if not textos.has(clave):
			return "Falta el bloqueo %s" % clave
	return ""


func _textos() -> Dictionary:
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var textos: Dictionary = {}
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3:
			textos[fila[0]] = fila
	return textos


func test_condiciones_tachan_la_opcion(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, {"bits": 0, "exploits": {}})
	var pasos: Array[Dictionary] = Sucesos.pasos(&"fuente_entropia", flujo)
	var opciones: Array = pasos.back()["opciones"]
	var correcto: bool = opciones[0].has("bloqueo") and not opciones[1].has("bloqueo")
	correcto = correcto and opciones[0]["texto"].contains("55") and opciones[0]["texto"].contains("35") and opciones[0]["texto"].contains("10")
	correcto = correcto and Sucesos.disponibles(&"fuente_entropia", flujo) == [&"irse"]
	correcto = correcto and Sucesos.resolver(&"fuente_entropia", &"apostar", flujo, flujo.azar_premios).is_empty()
	flujo.free()
	return "" if correcto else "Una opción sin requisitos debe salir tachada y no poder elegirse"


func test_todas_las_ramas_aplican_su_efecto(arbol: SceneTree) -> String:
	for id: StringName in DatosEventos.EVENTOS:
		for opcion: Dictionary in DatosEventos.EVENTOS[id]["opciones"]:
			for indice: int in range(opcion["resultados"].size()):
				var otra: String = opcion.get("condicion", {}).get("otra_clase", "")
				var clase: StringName = &"script_kiddie" if otra == "rompehielos" else &"rompehielos"
				var flujo: Partida = EscenarioExploracion.flujo_en(arbol, &"combate", Callable(), clase, ESTADO.duplicate(true))
				flujo.sala.oleadas.clear()
				var antes: Dictionary = Juego.partida.duplicate(true)
				var historia: Dictionary = flujo.historia.duplicate(true)
				var respuesta: Array[Dictionary] = Sucesos.resolver(id, opcion["id"], flujo, flujo.azar_premios, indice)
				var motivo: String = "" if not respuesta.is_empty() else "sin respuesta"
				if motivo == "":
					motivo = _comprobar(opcion["resultados"][indice]["efectos"], antes, historia, flujo, DatosEventos.EVENTOS[id].get("npc", &""))
				if motivo == "" and Juego.partida["eventos"].back()["id"] != String(id):
					motivo = "no quedó registrado"
				flujo.free()
				if motivo != "":
					return "%s / %s / %d: %s" % [id, opcion["id"], indice, motivo]
	return ""


## Comprueba que cada efecto de la rama cambió la partida como debía.
func _comprobar(efectos: Array, antes: Dictionary, historia: Dictionary, flujo: Partida, npc: StringName) -> String:
	var ahora: Dictionary = Juego.partida
	var bits_esperados: int = int(antes["bits"])
	var vigilar_bits: bool = false
	for efecto: Dictionary in efectos:
		match String(efecto["t"]):
			"bits":
				bits_esperados += int(efecto["n"])
				vigilar_bits = true
			"apuesta":
				bits_esperados += floori(int(antes["bits"]) * 0.5) * (int(efecto["x"]) - 1)
				vigilar_bits = true
			"datos":
				if int(ahora["datos"]) != int(antes["datos"]) + int(efecto["n"]):
					return "datos"
			"llaves":
				if int(ahora["llaves"]) != mini(int(antes["llaves"]) + int(efecto["n"]), DatosSecretos.LLAVES_MAX):
					return "llaves"
			"vida_max":
				if not is_equal_approx(float(ahora["vida_extra"]), float(antes["vida_extra"]) + float(efecto["n"])):
					return "vida máxima"
			"curar":
				if not is_equal_approx(flujo.sala.jugador.salud.vida, minf(flujo.sala.jugador.salud.maxima(), float(antes["vida"]) + flujo.sala.jugador.salud.maxima() * float(efecto["f"]))):
					return "curación"
			"artefacto":
				if ahora["artefactos"].size() != antes["artefactos"].size() + 1:
					return "artefacto"
			"exploit_epico":
				if EscenarioExploracion.niveles(ahora["exploits"]) != EscenarioExploracion.niveles(antes["exploits"]) + 1:
					return "exploit épico"
			"exploit_mas":
				if EscenarioExploracion.niveles(ahora["exploits"]) != EscenarioExploracion.niveles(antes["exploits"]) + 1:
					return "exploit +1"
			"exploit_menos":
				if EscenarioExploracion.niveles(ahora["exploits"]) != EscenarioExploracion.niveles(antes["exploits"]) - 1:
					return "exploit −1"
			"dano":
				if not is_equal_approx(float(ahora["dano_extra"]), float(antes["dano_extra"]) + float(efecto["f"])):
					return "daño"
			"empatia":
				if int(ahora["empatia"]) != maxi(0, int(antes["empatia"]) + int(efecto["n"])):
					return "empatía"
			"control":
				if int(ahora["control"]) != int(antes["control"]) + int(efecto["n"]):
					return "control"
			"retirar_exploits":
				var previos: Array = antes["exploits"].values()
				var nuevos: Array = ahora["exploits"].values()
				previos.sort()
				nuevos.sort()
				if previos != nuevos or ahora["exploits"].keys() == antes["exploits"].keys():
					return "re-tirada de exploits"
			"temporal":
				if int(ahora["efectos"].get(String(efecto["id"]), 0)) < int(efecto["salas"]):
					return "efecto temporal"
			"pelea":
				if flujo.sala.despejada or flujo.sala.oleadas.size() != efecto["oleadas"].size():
					return "pelea extra"
				var premio_bits: int = 0
				var artefactos: int = ahora["artefactos"].size()
				var niveles: int = EscenarioExploracion.niveles(ahora["exploits"])
				var bits_antes: int = int(ahora["bits"])
				for premio: Dictionary in efecto["premio"]:
					if premio["t"] == "bits":
						premio_bits += int(premio["n"])
				flujo._al_limpiar(true, {})
				if int(ahora["bits"]) != bits_antes + premio_bits:
					return "premio de bits de la pelea"
				for premio: Dictionary in efecto["premio"]:
					if premio["t"] == "artefacto" and ahora["artefactos"].size() != artefactos + 1:
						return "artefacto de la pelea"
					if premio["t"] == "exploit_epico" and EscenarioExploracion.niveles(ahora["exploits"]) != niveles + 1:
						return "épico de la pelea"
			"minijuego":
				if not flujo.exploracion.minijuego_activo():
					return "minijuego"
				var artefactos: int = ahora["artefactos"].size()
				for orden: int in range(DatosEventos.MINIJUEGO_BALDOSAS):
					flujo.sala.jugador.global_position = flujo.exploracion.siguiente_baldosa().global_position
					flujo.exploracion.avanzar(0.1)
				if flujo.exploracion.minijuego_activo() or ahora["artefactos"].size() != artefactos + 1 or not ahora["minijuegos"].back():
					return "minijuego ganado"
				vigilar_bits = false
			"banco":
				if int(ahora["banco"]) != int(antes["banco"]) + int(antes["datos"]) or int(ahora["datos"]) != 0:
					return "banco"
			"radio":
				if int(ahora["radio_zona"]) != int(ahora["zona"]) or flujo.sala.jugador.estadisticas.obtener(&"velocidad") <= 1.0:
					return "radio"
			"prestar":
				var prestada: String = efecto["clase"]
				var guion: String = DatosClases.CLASES[StringName(prestada)]["habilidad_script"]
				if ahora["prestada"] != prestada or flujo.sala.jugador._habilidad.get_script().resource_path != guion:
					return "habilidad prestada"
			"cron":
				if ahora["cron"].is_empty() or int(ahora["cron"]["limite"]) < 1:
					return "cron"
			"fork":
				if int(ahora["fork_zona"]) != int(ahora["zona"]) or not flujo.sala.jugador.has_node(^"Clon"):
					return "fork"
			"escolta":
				if not Modificadores.activo(&"escolta"):
					return "escolta"
			"npc":
				if int(flujo.historia["escondidos"].get(String(npc), 0)) != int(historia["escondidos"].get(String(npc), 0)) + 1:
					return "encuentro con NPC"
	if vigilar_bits and int(ahora["bits"]) != bits_esperados:
		return "bits (%d en vez de %d)" % [ahora["bits"], bits_esperados]
	return ""


func test_npc_escondido_se_muda_al_segundo_encuentro(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol)
	var primera: Array[Dictionary] = Sucesos.resolver(&"el_cartero", &"no", flujo, flujo.azar_premios)
	var segunda_intro: Array[Dictionary] = Sucesos.pasos(&"el_cartero", flujo)
	Juego.partida["eventos_vistos"].clear()
	var segunda: Array[Dictionary] = Sucesos.resolver(&"el_cartero", &"no", flujo, flujo.azar_premios)
	var correcto: bool = primera.size() == 1 and segunda.size() == 2 and segunda.back()["texto"] == DatosEventos.MUDANZA
	correcto = correcto and segunda_intro[0]["texto"] == "EVT_CARTERO_3" and DatosLore.en_hub(flujo.historia, &"cartero")
	# Ya en el hub, su encuentro no vuelve a salir en el sorteo.
	for i: int in range(60):
		correcto = correcto and Sucesos.elegir(flujo, flujo.azar_premios) != &"el_cartero"
	flujo.free()
	return "" if correcto else "El NPC escondido debe mudarse al hub tras dos encuentros"


func test_politica_del_bot_en_eventos(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, ESTADO.duplicate(true))
	flujo.ruta = &"explorar"
	var correcto: bool = Sucesos.opcion_bot(&"mercado_negro", flujo) == &"cambiar"
	flujo.ruta = &"corta"
	correcto = correcto and Sucesos.opcion_bot(&"mercado_negro", flujo) == &"seguir"
	flujo.ruta = &"azar"
	for i: int in range(10):
		correcto = correcto and Sucesos.opcion_bot(&"proceso_huerfano", flujo) in [&"escoltar", &"absorber", &"ignorar"]
	flujo.free()
	return "" if correcto else "Política del bot en los eventos"


func test_escolta_cron_y_banco_se_cobran(arbol: SceneTree) -> String:
	var flujo: Partida = EscenarioExploracion.flujo_combate(arbol, ESTADO.duplicate(true))
	Sucesos.aplicar([{"t": "escolta"}], flujo, flujo.azar_premios)
	var bits: int = Juego.partida["bits"]
	flujo.exploracion.al_salir({"tipo": &"evento"})
	# La escolta se gana en la sala del evento: cuenta desde la siguiente (B-010).
	var esperando: bool = Modificadores.activo(&"escolta") and Juego.partida["bits"] == bits
	Modificadores.entrar_sala()
	flujo.exploracion.al_salir({"tipo": &"combate"})
	var correcto: bool = esperando and Juego.partida["bits"] == bits + 25 and not Modificadores.activo(&"escolta")
	Juego.partida["cron"] = {"zona": Juego.partida["zona"], "limite": 3, "salas": 2}
	var artefactos: int = Juego.partida["artefactos"].size()
	var sala_jefe: Sala = flujo.sala
	sala_jefe.tipo = &"jefe"
	flujo.exploracion.al_entrar(sala_jefe)
	correcto = correcto and Juego.partida["artefactos"].size() == artefactos + 1 and Juego.partida["cron"].is_empty()
	var meta: Dictionary = Juego.meta.duplicate(true)
	# Los logros de la victoria ya cobrados: así solo cuenta el banco.
	for id: StringName in DatosLogros.LOGROS:
		flujo.historia.get_or_add("logros", []).append(String(id))
	Juego.partida["banco"] = 10
	Juego.partida["datos"] = 0
	flujo._finalizar(true)
	correcto = correcto and Juego.meta["datos"] == int(meta["datos"]) + 15
	Juego.meta = meta
	flujo.free()
	return "" if correcto else "La escolta, el cron job y el banco deben pagar"
