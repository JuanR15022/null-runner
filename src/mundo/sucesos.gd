class_name Sucesos
extends RefCounted

## Motor de los eventos raros (DatosEventos) y de los efectos de pactos, cofres y premios.
## Construye los pasos del diálogo (con condiciones y probabilidades visibles) y aplica los efectos.


## Motivo (texto ya traducido) por el que una condición no se cumple; "" si se cumple.
static func cumple(condicion: Dictionary, partida: Partida) -> String:
	for clave: String in condicion:
		var valor: Variant = condicion[clave]
		var falla: bool = false
		match clave:
			"bits_min": falla = int(Juego.partida.get("bits", 0)) < int(valor)
			"datos_min": falla = int(Juego.partida.get("datos", 0)) < int(valor)
			"exploits_min": falla = Juego.partida.get("exploits", {}).size() < int(valor)
			"vida_max_min": falla = not is_instance_valid(partida.sala) or partida.sala.jugador.salud.maxima() < float(valor)
			"artefactos": falla = DatosArtefactos.disponibles().is_empty()
			"llaves_min": falla = int(Juego.partida.get("llaves", 0)) < int(valor)
			"empatia_min": falla = int(Juego.partida.get("empatia", 0)) < int(valor)
			"otra_clase": falla = String(Juego.partida.get("clase", "")) == String(valor)
		if falla:
			var texto: String = TranslationServer.translate(DatosEventos.BLOQUEOS[clave])
			return texto % valor if texto.contains("%") and not valor is bool and not valor is String else texto
	return ""


## Texto de una opción con sus números de datos (fase 8R): probabilidades ({p0}, {p1}…), costes y premios.
static func texto_opcion(opcion: Dictionary) -> String:
	return Descripciones.texto(String(opcion["texto"]))


## Pasos del diálogo del evento: introducción (la del segundo encuentro si es un NPC ya visto) y opciones.
static func pasos(id: StringName, partida: Partida) -> Array[Dictionary]:
	var evento: Dictionary = DatosEventos.EVENTOS[id]
	var lista: Array[Dictionary] = []
	var intro: Array = evento["intro"]
	if evento.has("npc") and int(partida.historia.get("escondidos", {}).get(String(evento["npc"]), 0)) > 0:
		intro = evento["intro_2"]
	for clave: String in intro:
		lista.append({"quien": evento["quien"], "texto": clave})
	var opciones: Array[Dictionary] = []
	for opcion: Dictionary in evento["opciones"]:
		var fila: Dictionary = {"id": opcion["id"], "texto": texto_opcion(opcion)}
		var motivo: String = cumple(opcion.get("condicion", {}), partida)
		if motivo != "":
			fila["bloqueo"] = motivo
		opciones.append(fila)
	lista.append({"opciones": opciones})
	return lista


static func disponibles(id: StringName, partida: Partida) -> Array[StringName]:
	var lista: Array[StringName] = []
	for opcion: Dictionary in DatosEventos.EVENTOS[id]["opciones"]:
		if cumple(opcion.get("condicion", {}), partida) == "":
			lista.append(opcion["id"])
	return lista


## Opción del bot: explorar toma la primera disponible, corta la última y azar una cualquiera.
static func opcion_bot(id: StringName, partida: Partida) -> StringName:
	var lista: Array[StringName] = disponibles(id, partida)
	match partida.ruta:
		&"explorar": return lista[0]
		&"azar": return lista[partida.rng_bot().randi_range(0, lista.size() - 1)]
	return lista[lista.size() - 1]


## Sorteo del evento de un nodo: no se repiten en la partida; los NPC ya mudados al hub no vuelven.
static func elegir(partida: Partida, rng: RandomNumberGenerator) -> StringName:
	var vistos: Array = Juego.partida.get("eventos_vistos", [])
	var bolsa: Array[StringName] = []
	for id: StringName in DatosEventos.EVENTOS:
		var evento: Dictionary = DatosEventos.EVENTOS[id]
		if String(id) in vistos:
			continue
		# V2.2: el rescate de un personaje solo sale si queda alguno por rescatar.
		if id == DatosPersonajes.EVENTO_RESCATE and DatosPersonajes.por_rescatar(partida.historia, Juego.meta) == &"":
			continue
		if evento.has("npc"):
			if DatosLore.en_hub(partida.historia, evento["npc"]):
				continue
			for i: int in range(DatosEventos.PESO_NPC):
				bolsa.append(id)
		else:
			bolsa.append(id)
	if bolsa.is_empty():
		return &"radio_pirata"
	return bolsa[rng.randi_range(0, bolsa.size() - 1)]


## Resuelve una opción: sortea el resultado, aplica sus efectos y devuelve los pasos de la respuesta.
## `forzado` (≥ 0) fija el resultado (pruebas). Si la opción no está disponible no hace nada.
static func resolver(id: StringName, opcion_id: StringName, partida: Partida, rng: RandomNumberGenerator, forzado: int = -1) -> Array[Dictionary]:
	var evento: Dictionary = DatosEventos.EVENTOS[id]
	var respuesta: Array[Dictionary] = []
	for opcion: Dictionary in evento["opciones"]:
		if opcion["id"] != opcion_id or cumple(opcion.get("condicion", {}), partida) != "":
			continue
		var resultados: Array = opcion["resultados"]
		var indice: int = forzado if forzado >= 0 else _sortear(resultados, rng)
		var resultado: Dictionary = resultados[indice]
		var vistos: Array = Juego.partida.get_or_add("eventos_vistos", [])
		if not String(id) in vistos:
			vistos.append(String(id))
		Juego.partida.get_or_add("eventos", []).append({"id": String(id), "opcion": String(opcion_id), "resultado": indice})
		respuesta.append({"quien": evento["quien"], "texto": resultado["texto"]})
		var contexto: Dictionary = {"npc": evento.get("npc", &""), "respuesta": respuesta}
		aplicar(resultado["efectos"], partida, rng, contexto)
		return respuesta
	return respuesta


static func _sortear(resultados: Array, rng: RandomNumberGenerator) -> int:
	var tirada: float = rng.randf()
	for i: int in range(resultados.size()):
		tirada -= float(resultados[i]["prob"])
		if tirada < 0.0:
			return i
	return resultados.size() - 1


## Aplica una lista de efectos a la partida (eventos, pactos, cofres, premios).
static func aplicar(efectos: Array, partida: Partida, rng: RandomNumberGenerator, contexto: Dictionary = {}) -> void:
	for efecto: Dictionary in efectos:
		aplicar_uno(efecto, partida, rng, contexto)


static func aplicar_uno(efecto: Dictionary, partida: Partida, rng: RandomNumberGenerator, contexto: Dictionary = {}) -> void:
	var jugador: Jugador = partida.sala.jugador if is_instance_valid(partida.sala) else null
	match String(efecto["t"]):
		"bits":
			Juego.moneda(&"bits", maxi(int(efecto["n"]), -int(Juego.partida["bits"])))
		"datos":
			Juego.moneda(&"datos", int(efecto["n"]))
		"llaves":
			partida.exploracion.sumar_llaves(int(efecto["n"]), "sucesos")
		"vida_max":
			var cambio: float = float(efecto["n"])
			if efecto.get("relativa", false) and jugador != null:
				cambio = roundf(jugador.salud.maxima() * cambio)
			Juego.partida["vida_extra"] = float(Juego.partida.get("vida_extra", 0.0)) + cambio
			if jugador != null:
				jugador.estadisticas.modificar(&"exploracion_vida", &"vida_max", float(Juego.partida["vida_extra"]))
				Juego.partida["vida"] = jugador.salud.vida
		"curar":
			if jugador != null:
				jugador.salud.curar(jugador.salud.maxima() * float(efecto["f"]))
				Juego.partida["vida"] = jugador.salud.vida
		"artefacto":
			# Mismo origen de azar que el resto del efecto (el rng recibido) y tope de artefactos opcionales por sector.
			var libres: Array[StringName] = DatosArtefactos.disponibles()
			if libres.is_empty():
				Juego.moneda(&"bits", DatosSecretos.BOVEDA_SIN_ARTEFACTOS_BITS)
			elif not partida.exploracion.artefacto_opcional_permitido():
				Juego.moneda(&"bits", DatosSecretos.ARTEFACTO_TOPE_BITS)
			else:
				partida.exploracion.contar_artefacto_opcional()
				partida._artefacto(libres[rng.randi_range(0, libres.size() - 1)])
		"exploit":
			partida._premiar(&"exploit")
		"exploit_epico":
			_exploit_epico(jugador, rng)
		"exploit_mas":
			var mejorables: Array[StringName] = _propios(jugador, true)
			if mejorables.is_empty():
				Juego.moneda(&"bits", DatosSecretos.MAKE_SIN_EXPLOITS_BITS)
			else:
				jugador.gestor.aplicar(mejorables[rng.randi_range(0, mejorables.size() - 1)])
		"exploit_menos":
			var propios: Array[StringName] = _propios(jugador, false)
			if not propios.is_empty():
				bajar_exploit(jugador, propios[rng.randi_range(0, propios.size() - 1)])
		"dano":
			Juego.partida["dano_extra"] = float(Juego.partida.get("dano_extra", 0.0)) + float(efecto["f"])
			if jugador != null:
				jugador.estadisticas.modificar(Modificadores.FUENTE, &"dano", 0.0, 1.0, float(Juego.partida["dano_extra"]))
		"empatia":
			Juego.partida["empatia"] = maxi(0, int(Juego.partida.get("empatia", 0)) + int(efecto["n"]))
		"control":
			Juego.partida["control"] = maxi(0, int(Juego.partida.get("control", 0)) + int(efecto["n"]))
		"apuesta":
			var apuesta: int = floori(int(Juego.partida["bits"]) * DatosEventos.APUESTA_FRACCION)
			Juego.moneda(&"bits", apuesta * (int(efecto["x"]) - 1))
		"retirar_exploits":
			retirar_exploits(jugador, rng)
		"temporal":
			Modificadores.agregar_temporal(StringName(efecto["id"]), int(efecto["salas"]))
			if jugador != null:
				Modificadores.aplicar(jugador)
		"pacto":
			var pactos: Array = Juego.partida.get_or_add("pactos", [])
			if not String(efecto["id"]) in pactos:
				pactos.append(String(efecto["id"]))
			if jugador != null:
				Modificadores.aplicar(jugador)
		"nivel":
			for i: int in range(int(efecto["n"])):
				Juego.ganar_xp(maxi(1, Juego.xp_siguiente() - int(Juego.partida["xp"])))
		"pelea":
			var oleadas: Array[Array] = []
			for mezcla: Array in efecto["oleadas"]:
				var ids: Array[StringName] = []
				for id: String in mezcla:
					ids.append(StringName(id))
				oleadas.append(ids)
			partida.exploracion.pelea(oleadas, int(efecto.get("elites", 0)), efecto.get("premio", []))
		"minijuego":
			partida.exploracion.minijuego(efecto.get("premio", []))
		"banco":
			Juego.partida["banco"] = int(Juego.partida.get("banco", 0)) + int(Juego.partida["datos"])
			Juego.moneda(&"datos", -int(Juego.partida["datos"]))
		"radio":
			Juego.partida["radio_zona"] = int(Juego.partida["zona"])
			if jugador != null:
				Modificadores.aplicar(jugador)
			Sonido.musica(&"radio")
			var respuesta: Array = contexto.get("respuesta", [])
			respuesta.append({"quien": &"luci", "texto": "EVT_RADIO_LUCI"})
		"prestar":
			Juego.partida["prestada"] = String(efecto["clase"])
			Modificadores.agregar_temporal(&"prestada", DatosEventos.PRESTAR_SALAS)
			if jugador != null:
				Modificadores.aplicar(jugador)
		"cron":
			var col: int = int(partida.nodo_actual().get("col", 0))
			Juego.partida["cron"] = {"zona": int(Juego.partida["zona"]), "limite": DatosMapa.COLUMNA_JEFE - col + DatosEventos.CRON_MARGEN, "salas": 0}
		"fork":
			Juego.partida["fork_zona"] = int(Juego.partida["zona"])
			if jugador != null:
				Modificadores.aplicar(jugador)
		"escolta":
			Modificadores.agregar_temporal(&"escolta", DatosEventos.ESCOLTA_SALAS)
		"rescate":
			# V2.2: libera al personaje en cuarentena (queda desbloqueado) y dice su frase de rescate.
			var liberado: StringName = DatosPersonajes.rescatar(partida.historia, Juego.meta)
			if liberado != &"":
				Juego.partida.get_or_add("rescatados", []).append(String(liberado))
				var respuesta_rescate: Array = contexto.get("respuesta", [])
				respuesta_rescate.append({"quien": &"sistema", "texto": DatosPersonajes.frase(liberado, "RESCATE")})
		"npc":
			var npc: StringName = contexto.get("npc", &"")
			if npc != &"" and partida.exploracion.encontrar_npc(npc):
				var respuesta: Array = contexto.get("respuesta", [])
				respuesta.append({"quien": npc, "texto": DatosEventos.MUDANZA})


static func _propios(jugador: Jugador, mejorables: bool) -> Array[StringName]:
	var lista: Array[StringName] = []
	if jugador == null:
		return lista
	for id: StringName in Juego.partida["exploits"]:
		if DatosExploits.CATALOGO.has(id) and (not mejorables or jugador.gestor.nivel(id) < DatosExploits.MAXIMO):
			lista.append(id)
	return lista


static func _exploit_epico(jugador: Jugador, rng: RandomNumberGenerator) -> void:
	var epicos: Array[StringName] = []
	for id: StringName in DatosExploits.CATALOGO:
		if DatosExploits.CATALOGO[id]["rareza"] == "E" and jugador != null and jugador.gestor.nivel(id) < DatosExploits.MAXIMO and DatosExploits.permitido(id, jugador.clase):
			epicos.append(id)
	if epicos.is_empty():
		Juego.moneda(&"bits", DatosSecretos.MAKE_SIN_EXPLOITS_BITS)
		return
	jugador.gestor.aplicar(epicos[rng.randi_range(0, epicos.size() - 1)])


## Baja un nivel un exploit (copia corrupta); a nivel 0 desaparece.
static func bajar_exploit(jugador: Jugador, id: StringName) -> void:
	var niveles: Dictionary = Juego.partida["exploits"].duplicate()
	var nivel: int = int(niveles.get(id, 0)) - 1
	if nivel <= 0:
		niveles.erase(id)
	else:
		niveles[id] = nivel
	# B-032: efectos, temporizadores e invocaciones (dron, ddos, firewall...) quedan como en el nivel nuevo.
	jugador.gestor.fijar_niveles(niveles)


## Actualización forzosa: cambia cada exploit por otro de la misma rareza conservando el nivel.
static func retirar_exploits(jugador: Jugador, rng: RandomNumberGenerator) -> void:
	if jugador == null:
		return
	var antiguos: Dictionary = Juego.partida["exploits"].duplicate()
	var nuevos: Dictionary = {}
	for id: StringName in antiguos:
		var rareza: String = DatosExploits.CATALOGO[id]["rareza"] if DatosExploits.CATALOGO.has(id) else "C"
		var candidatos: Array[StringName] = []
		for otro: StringName in DatosExploits.CATALOGO:
			if DatosExploits.CATALOGO[otro]["rareza"] == rareza and not antiguos.has(otro) and not nuevos.has(otro) and DatosExploits.permitido(otro, jugador.clase):
				candidatos.append(otro)
		var elegido: StringName = id if candidatos.is_empty() else candidatos[rng.randi_range(0, candidatos.size() - 1)]
		nuevos[elegido] = antiguos[id]
	jugador.gestor.fijar_niveles(nuevos)
