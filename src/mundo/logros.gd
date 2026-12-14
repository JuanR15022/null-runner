class_name Logros
extends RefCounted

## Seguimiento de logros, récords, galería, encargos y premios de series (GDD §14.4–14.5).
## Todo vive en la historia persistente: "logros", "contadores", "records", "vistos", "eventos_distintos",
## "encargo", "premios_serie", "colores". Cada logro paga su premio una sola vez.

const RECORDS: Array[String] = ["mejor_tiempo", "mas_lejos", "mas_dano", "mas_eliminados", "nivel_maximo", "mas_datos"]


static func tiene(historia: Dictionary, id: StringName) -> bool:
	return String(id) in historia.get("logros", [])


## Marca el logro y entrega su premio (una sola vez). Devuelve true si es nuevo.
static func desbloquear(historia: Dictionary, id: StringName) -> bool:
	if not DatosLogros.LOGROS.has(id) or tiene(historia, id):
		return false
	historia.get_or_add("logros", []).append(String(id))
	pagar(historia, DatosLogros.LOGROS[id]["premio"])
	Eventos.publicar_logro_obtenido(id)
	# V2.2: y en la plataforma (Steam si está; sin ella no hace nada).
	Plataforma.desbloquear_logro(id)
	return true


static func pagar(historia: Dictionary, premio: Dictionary) -> void:
	match String(premio["t"]):
		"datos":
			Juego.meta["datos"] = int(Juego.meta.get("datos", 0)) + int(premio["n"])
		"visor", "estela":
			var clave: String = "%s:%s" % [premio["t"], premio["id"]]
			var colores: Array = historia.get_or_add("colores", [])
			if not clave in colores:
				colores.append(clave)
		"arma", "habilidad":
			DatosArmas.desbloquear(historia, StringName(premio["id"]))
		"contrato":
			Contratos.desbloquear(historia, StringName(premio["id"]))
		"fragmento":
			for id: StringName in DatosLore.todos():
				if not String(id) in historia.get("fragmentos", []):
					DatosLore.obtener(historia, id)
					break


static func contador(historia: Dictionary, clave: String) -> int:
	return int(historia.get("contadores", {}).get(clave, 0))


static func sumar(historia: Dictionary, clave: String, cantidad: int = 1) -> void:
	var contadores: Dictionary = historia.get_or_add("contadores", {})
	contadores[clave] = int(contadores.get(clave, 0)) + cantidad


## ¿Se cumple el logro? `partida` es el resumen de la partida (o el estado en curso; vacío fuera de partida).
static func cumple(id: StringName, historia: Dictionary, meta: Dictionary, partida: Dictionary) -> bool:
	var fila: Dictionary = DatosLogros.LOGROS[id]
	var victoria: bool = partida.get("victoria", false)
	match String(fila["si"]):
		"victoria":
			return victoria or int(meta.get("victorias", 0)) > 0
		"victoria_clase":
			return victoria and String(partida.get("clase", "")) == String(fila["clase"])
		"victoria_sin_compras":
			return victoria and int(partida.get("compras", 0)) == 0
		"victoria_contratos":
			return victoria and partida.get("contratos", []).size() >= int(fila["n"])
		"victoria_tiempo":
			return victoria and float(partida.get("tiempo", INF)) < float(fila["s"])
		"victoria_sobrecarga":
			return victoria and partida.get("sobrecarga", false)
		"final":
			return String(fila["final"]) in meta.get("finales", [])
		"sinergias":
			return partida.get("sinergias_activadas", []).size() >= int(fila["n"])
		"nivel":
			return int(partida.get("nivel", 0)) >= int(fila["n"])
		"artefactos":
			return partida.get("artefactos", []).size() >= int(fila["n"])
		"jefe":
			for pelea: Dictionary in partida.get("jefes", []):
				if String(pelea.get("id", "")) == String(fila["jefe"]) and pelea.get("derrotado", false):
					return true
			return false
		"jefe_sin_dano":
			return not partida.get("jefes_sin_dano", []).is_empty()
		"contador":
			return contador(historia, fila["clave"]) >= int(fila["n"])
		"serie":
			return String(fila["serie"]) in historia.get("series", [])
		"escondidos":
			return historia.get("escondidos_hub", []).size() >= int(fila["n"])
		"fragmentos":
			return historia.get("fragmentos", []).size() >= int(fila["n"])
		"eventos_distintos":
			return historia.get("eventos_distintos", []).size() >= int(fila["n"])
		# V2-5: logros del Arcade (el marcador va en partida["arcade"]).
		"arcade_oleada":
			var estado: Dictionary = partida.get("arcade", {})
			return String(estado.get("modo", "")) == String(DatosArcade.INFINITO) and int(estado.get("oleada", 0)) >= int(fila["n"])
		"arcade_puntos":
			var marcador: Dictionary = partida.get("arcade", {})
			return String(marcador.get("modo", "")) == String(DatosArcade.INFINITO) and int(marcador.get("puntos", 0)) >= int(fila["n"])
		"sprint_tiempo":
			return victoria and String(partida.get("arcade", {}).get("modo", "")) == String(DatosArcade.SPRINT) and float(partida.get("tiempo", INF)) < float(fila["s"])
		"sprint_jefe_sin_dano":
			return victoria and String(partida.get("arcade", {}).get("modo", "")) == String(DatosArcade.SPRINT) and is_zero_approx(float(partida.get("arcade", {}).get("dano_jefe", 1.0)))
	return false


## Revisa todos los logros y desbloquea los cumplidos. Devuelve los nuevos.
static func comprobar(historia: Dictionary, meta: Dictionary, partida: Dictionary = {}) -> Array[StringName]:
	var nuevos: Array[StringName] = []
	for id: StringName in DatosLogros.LOGROS:
		if not tiene(historia, id) and cumple(id, historia, meta, partida) and desbloquear(historia, id):
			nuevos.append(id)
	return nuevos


## V2-5: solo los logros del Arcade (una partida del Arcade no cuenta para los de la historia). Devuelve los nuevos.
static func comprobar_arcade(historia: Dictionary, meta: Dictionary, partida: Dictionary) -> Array[StringName]:
	var nuevos: Array[StringName] = []
	for id: StringName in DatosLogros.LOGROS:
		if DatosLogros.LOGROS[id].get("arcade", false) and not tiene(historia, id) and cumple(id, historia, meta, partida) and desbloquear(historia, id):
			nuevos.append(id)
	return nuevos


## Al acabar una partida: contadores, récords, galería, encargo y logros. Devuelve los logros nuevos.
static func al_terminar(historia: Dictionary, meta: Dictionary, resumen: Dictionary) -> Array[StringName]:
	var secretos: Dictionary = resumen.get("secretos", {})
	if not resumen.get("victoria", false):
		sumar(historia, "muertes")
	sumar(historia, "paredes", int(secretos.get("grietas", 0)))
	sumar(historia, "bovedas", int(secretos.get("bovedas", 0)))
	sumar(historia, "eliminados", int(resumen.get("eliminados", 0)))
	var cumplidos: int = 0
	for desafio: Dictionary in resumen.get("desafios", []):
		cumplidos += int(desafio.get("cumplido", false))
	sumar(historia, "desafios", cumplidos)
	var distintos: Array = historia.get_or_add("eventos_distintos", [])
	for evento: Dictionary in resumen.get("eventos", []):
		if not String(evento.get("id", "")) in distintos:
			distintos.append(String(evento.get("id", "")))
	ver(historia, resumen.get("vistos", []))
	registrar_records(historia, resumen)
	avanzar_encargo(historia, resumen)
	return comprobar(historia, meta, resumen)


## Galería del Archivo: enemigos y jefes vistos.
static func ver(historia: Dictionary, ids: Array) -> void:
	var vistos: Array = historia.get_or_add("vistos", [])
	for id: Variant in ids:
		if not String(id) in vistos:
			vistos.append(String(id))


static func registrar_records(historia: Dictionary, resumen: Dictionary) -> void:
	var records: Dictionary = historia.get_or_add("records", {})
	if resumen.get("victoria", false):
		var tiempo: float = float(resumen.get("tiempo", 0.0))
		if not records.has("mejor_tiempo") or tiempo < float(records["mejor_tiempo"]):
			records["mejor_tiempo"] = tiempo
	for par: Array in [["mas_lejos", "sala_alcanzada"], ["mas_dano", "dano_hecho"], ["mas_eliminados", "eliminados"], ["nivel_maximo", "nivel"], ["mas_datos", "datos"]]:
		var valor: float = float(resumen.get(par[1], 0))
		if valor > float(records.get(par[0], 0)):
			records[par[0]] = valor


# --- Encargos de El Cartero ---

static func metrica_encargo(metrica: String, resumen: Dictionary) -> int:
	var secretos: Dictionary = resumen.get("secretos", {})
	match metrica:
		"eliminados", "datos":
			return int(resumen.get(metrica, 0))
		"grietas", "cofres":
			return int(secretos.get(metrica, 0))
		"eventos":
			return resumen.get("eventos", []).size()
		"zona3":
			return int(int(resumen.get("zona", 1)) >= 3)
		"jefes":
			var vencidos: int = 0
			for pelea: Dictionary in resumen.get("jefes", []):
				vencidos += int(pelea.get("derrotado", false))
			return vencidos
		"opcionales":
			var total: int = 0
			for tipo: String in resumen.get("recorrido", {}):
				if StringName(tipo) in DatosMapa.OPCIONALES:
					total += int(resumen["recorrido"][tipo])
			return total
	return 0


static func ofertas_encargo(historia: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	var inicio: int = contador(historia, "encargos")
	for paso: int in range(DatosEncargos.ORDEN.size()):
		var id: StringName = DatosEncargos.ORDEN[(inicio + paso) % DatosEncargos.ORDEN.size()]
		lista.append(id)
		if lista.size() >= DatosEncargos.OFERTAS:
			break
	return lista


static func aceptar_encargo(historia: Dictionary, id: StringName) -> bool:
	if not DatosEncargos.ENCARGOS.has(id) or not historia.get("encargo", {}).is_empty():
		return false
	historia["encargo"] = {"id": String(id), "progreso": 0, "partidas": 0}
	return true


## Suma la partida al encargo en curso. Devuelve "hecho", "caducado" o "".
static func avanzar_encargo(historia: Dictionary, resumen: Dictionary) -> String:
	var encargo: Dictionary = historia.get("encargo", {})
	if encargo.is_empty() or not DatosEncargos.ENCARGOS.has(StringName(encargo.get("id", ""))):
		return ""
	var fila: Dictionary = DatosEncargos.ENCARGOS[StringName(encargo["id"])]
	encargo["progreso"] = int(encargo.get("progreso", 0)) + metrica_encargo(fila["metrica"], resumen)
	encargo["partidas"] = int(encargo.get("partidas", 0)) + 1
	if int(encargo["progreso"]) >= int(fila["objetivo"]):
		Juego.meta["datos"] = int(Juego.meta.get("datos", 0)) + int(fila["premio"])
		sumar(historia, "encargos")
		historia["encargo"] = {}
		Eventos.publicar_aviso("ENCARGO_HECHO")
		return "hecho"
	if int(encargo["partidas"]) >= DatosEncargos.PARTIDAS:
		historia["encargo"] = {}
		Eventos.publicar_aviso("ENCARGO_CADUCADO")
		return "caducado"
	return ""


# --- Premios de las series de lore ---

static func serie_canjeable(historia: Dictionary, serie: StringName) -> bool:
	return String(serie) in historia.get("series", []) and not String(serie) in historia.get("premios_serie", [])


## Cobra el premio de una serie completa. `eleccion` es el artefacto inicial elegido (serie Diario).
static func canjear_serie(historia: Dictionary, serie: StringName, eleccion: StringName = &"") -> bool:
	if not serie_canjeable(historia, serie):
		return false
	match DatosLore.PREMIOS_SERIE[serie]:
		&"artefacto_inicial":
			if not DatosArtefactos.CATALOGO.has(eleccion):
				return false
			historia["artefacto_inicial"] = String(eleccion)
		&"contrato_nuevo":
			Contratos.desbloquear(historia, DatosContratos.POR_SERIE)
		&"color_visor":
			pagar(historia, {"t": "visor", "id": DatosLogros.VISOR_SERIE})
		&"retirada_extra":
			historia["retirada_extra"] = int(historia.get("retirada_extra", 0)) + 1
	historia.get_or_add("premios_serie", []).append(String(serie))
	return true


## Caricia al gato de píxeles del hub (10 = logro). Devuelve los logros nuevos.
static func acariciar_gato(historia: Dictionary, meta: Dictionary) -> Array[StringName]:
	sumar(historia, "gato")
	return comprobar(historia, meta)
