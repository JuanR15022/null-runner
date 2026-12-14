extends RefCounted

## V2-3: tienda ampliada (surtido, precios, reforja, mejora, re-surtir) y comerciante PROXY (probabilidad, tope,
## garantía antes del jefe, persistencia al continuar y compra de artefactos).

const RUTA: String = "res://logs/test_tienda_v2.tmp"


func _tienda(arbol: SceneTree, bits: int = 1000, semilla: int = 832) -> Partida:
	Juego.iniciar_partida(&"rompehielos", semilla)
	Juego.partida["sala"] = 3
	Juego.partida["nodo"] = 3
	Juego.partida["bits"] = bits
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(Juego.partida)
	flujo._al_limpiar(true, {})
	return flujo


func test_surtido_y_precios(arbol: SceneTree) -> String:
	var flujo: Partida = _tienda(arbol)
	var tienda: Tienda = flujo.tienda
	var fallo: String = ""
	for ranura: StringName in [&"arma", &"arma_2", &"llave", &"consumible", &"reforjar", &"mejorar", &"resurtir"]:
		if not tienda.articulos.has(ranura):
			fallo = "Falta %s en la tienda" % ranura
	if fallo == "":
		for ranura: StringName in [&"arma", &"arma_2"]:
			var arma: Dictionary = tienda.armas[ranura]
			if StringName(arma["rareza"]) == DatosRarezasArma.LEGENDARIA or tienda.precio(ranura) != int(DatosRarezasArma.RAREZAS[StringName(arma["rareza"])]["precio"]):
				fallo = "Arma de tienda con precio o rareza mal: %s" % str(arma)
	if fallo == "" and (tienda.precio(&"llave") != DatosTienda.LLAVE or tienda.precio(&"consumible") != DatosConsumibles.precio(tienda.articulos[&"consumible"])):
		fallo = "Precio de llave o consumible"
	if fallo == "" and (tienda.precio(&"reforjar") != DatosTienda.REFORJAR or tienda.precio(&"mejorar") != DatosTienda.MEJORAR[&"rara"] or tienda.precio(&"resurtir") != DatosTienda.RESURTIR):
		fallo = "Precio de los servicios"
	# Con arma común no se reforja (no tiene módulos); comprar un arma la pone en la mano y (V2.2) la común que llevabas
	# pasa a la segunda ranura (no se desmonta).
	if fallo == "" and flujo.disponible(&"reforjar"):
		fallo = "Reforjar un arma común sin módulos no tiene sentido"
	if fallo == "":
		var arma: Dictionary = tienda.armas[&"arma"]
		var antes: Dictionary = DatosRarezasArma.equipada(Juego.partida)
		var bits: int = int(Juego.partida["bits"])
		if not flujo.comprar(&"arma") or int(Juego.partida["bits"]) != bits - tienda.precio(&"arma") or Juego.partida["arma_rareza"] != arma["rareza"] or flujo.comprar(&"arma"):
			fallo = "Comprar un arma: a la mano y cobrar una vez"
		elif Juego.partida.get("arma_2", {}) != antes:
			fallo = "La que llevabas no pasó a la segunda ranura: %s" % str(Juego.partida.get("arma_2", {}))
	if fallo == "":
		var llaves: int = int(Juego.partida["llaves"])
		if not flujo.comprar(&"llave") or int(Juego.partida["llaves"]) != llaves + 1:
			fallo = "Comprar llave"
	if fallo == "":
		var id: StringName = tienda.articulos[&"consumible"]
		if not flujo.comprar(&"consumible") or Consumibles.actual() != id:
			fallo = "Comprar consumible"
	flujo.free()
	return fallo


func test_reforjar_mejorar_y_resurtir(arbol: SceneTree) -> String:
	var flujo: Partida = _tienda(arbol)
	var tienda: Tienda = flujo.tienda
	var jugador: Jugador = flujo.sala.jugador
	# Mejorar: común → rara → épica (con sus módulos); a legendaria no en la tienda.
	var bits: int = int(Juego.partida["bits"])
	if not flujo.comprar(&"mejorar") or Juego.partida["arma_rareza"] != "rara" or Juego.partida["arma_modulos"].size() != 1 or int(Juego.partida["bits"]) != bits - DatosTienda.MEJORAR[&"rara"]:
		flujo.free()
		return "Mejorar a rara"
	if not flujo.comprar(&"mejorar") or Juego.partida["arma_rareza"] != "epica" or Juego.partida["arma_modulos"].size() != 2:
		flujo.free()
		return "Mejorar a épica"
	if flujo.disponible(&"mejorar"):
		flujo.free()
		return "En la tienda no se sube a legendaria"
	# Reforjar: módulos nuevos de su rareza; el precio sube 10 por uso.
	var antes: Array = Juego.partida["arma_modulos"].duplicate()
	if not flujo.comprar(&"reforjar") or Juego.partida["arma_modulos"] == antes or Juego.partida["arma_modulos"].size() != 2:
		flujo.free()
		return "Reforjar debía cambiar los módulos"
	if tienda.precio(&"reforjar") != DatosTienda.REFORJAR + DatosTienda.REFORJAR_SUBIDA or not jugador.firmware.tiene(StringName(Juego.partida["arma_modulos"][0])):
		flujo.free()
		return "Precio de la reforja o arma del jugador sin los módulos nuevos"
	# Re-surtir: nuevas armas y exploits; el precio sube 10.
	var armas: Dictionary = tienda.armas.duplicate(true)
	if not flujo.comprar(&"resurtir") or tienda.resurtidos != 1 or tienda.armas == armas or tienda.precio(&"resurtir") != DatosTienda.RESURTIR + DatosTienda.RESURTIR_SUBIDA:
		flujo.free()
		return "Re-surtir"
	flujo.free()
	# Con el nodo de re-tirada, el primer re-surtido es gratis.
	Juego.meta["nodos"] = {"utilidad_retirada": 1}
	flujo = _tienda(arbol)
	Juego.partida["meta_nodos"] = {"utilidad_retirada": 1}
	var gratis: bool = flujo.tienda.precio(&"resurtir") == 0
	flujo.free()
	Juego.meta["nodos"] = {}
	return "" if gratis else "Con el nodo de re-tirada el primer re-surtido es gratis"


func test_tienda_al_continuar_sin_cambios(arbol: SceneTree) -> String:
	var flujo: Partida = _tienda(arbol)
	flujo.comprar(&"llave")
	var antes: Dictionary = flujo.tienda.exportar()
	var datos: Dictionary = Guardado.nuevo()
	datos["partida"] = flujo.foto_sala()
	flujo.free()
	Guardado.escribir(datos, RUTA)
	var leida: Dictionary = Guardado.leer(RUTA)["partida"]
	DirAccess.remove_absolute(RUTA)
	flujo = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(leida)
	flujo._al_limpiar(true, {})
	var despues: Dictionary = flujo.tienda.exportar()
	flujo.free()
	return "" if JSON.stringify(EscenarioGuardado.canonico(antes)) == JSON.stringify(EscenarioGuardado.canonico(despues)) else "La tienda cambió al continuar"


# --- Comerciante PROXY ---

func test_comerciante_reglas_de_aparicion(_arbol: SceneTree) -> String:
	if not Armeria.puede_aparecer({}, 1) or Armeria.puede_aparecer({"veces": 2}, 4):
		return "Tope de 2 por sector"
	if Armeria.puede_aparecer({"veces": 1, "ultima_col": 1}, 2):
		return "Nunca en dos salas seguidas"
	if Armeria.puede_aparecer({}, DatosMapa.COLUMNA_ELITE - 1):
		return "No justo antes de la élite (que siempre lo tiene)"
	# Probabilidad: en 10.000 semillas de sala de combate sale ~22 %.
	var sale: int = 0
	for semilla: int in range(10000):
		var azar: RandomNumberGenerator = RandomNumberGenerator.new()
		azar.seed = Juego.semilla_mundo(semilla, 1, 2 + DatosTienda.FLUJO_COMERCIANTE)
		sale += int(azar.randf() < DatosTienda.COMERCIANTE_PROB)
	return "" if absf(sale / 100.0 - DatosTienda.COMERCIANTE_PROB * 100.0) < 2.0 else "El comerciante sale al %.1f %%" % (sale / 100.0)


func _sala_elite(arbol: SceneTree) -> Partida:
	Juego.iniciar_partida(&"script_kiddie", 2024)
	Juego.partida["sala"] = DatosMapa.COLUMNA_ELITE
	Juego.partida["nodo"] = DatosMapa.COLUMNA_ELITE
	Juego.partida["bits"] = 500
	Juego.partida["artefactos"] = ["ventilador"]
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(Juego.partida)
	return flujo


func _comerciante(sala: Sala) -> Interactuable:
	for objeto: Interactuable in sala.interactuables:
		if objeto.tipo == &"comerciante":
			return objeto
	return null


func test_comerciante_antes_del_jefe_persistencia_y_venta(arbol: SceneTree) -> String:
	var flujo: Partida = _sala_elite(arbol)
	if flujo.sala.tipo != &"elite":
		flujo.free()
		return "La columna de la élite no es una élite"
	flujo.armeria.al_despejar(flujo.sala)
	var proxy: Interactuable = _comerciante(flujo.sala)
	var datos: Dictionary = Juego.partida["comerciante"]
	if proxy == null or not datos.has("tienda") or not flujo.armeria.comerciante.final:
		flujo.free()
		return "El comerciante debe aparecer siempre en la élite (antes del jefe)"
	var surtido: int = 0
	for ranura: StringName in flujo.armeria.comerciante.articulos:
		surtido += int(ranura != &"mejorar")
	if surtido < DatosTienda.COMERCIANTE_ARTICULOS.x or surtido > DatosTienda.COMERCIANTE_ARTICULOS.y + 1:
		flujo.free()
		return "El comerciante vende 3–4 cosas (más la legendaria a veces): %d" % surtido
	# Hablar con PROXY abre su tienda; vender un artefacto da 15 bits y lo quita (también su efecto).
	flujo.exploracion.interactuar(proxy)
	var jugador: Jugador = flujo.sala.jugador
	var velocidad: float = jugador.estadisticas.obtener(&"velocidad")
	var bits: int = int(Juego.partida["bits"])
	if not flujo.en_tienda or flujo.tienda_actual() != flujo.armeria.comerciante or not flujo.disponible(&"vender_ventilador"):
		flujo.free()
		return "Hablar con PROXY debía abrir su tienda con la venta de artefactos"
	flujo.comprar(&"vender_ventilador")
	if DatosArtefactos.tiene(&"ventilador") or int(Juego.partida["bits"]) != bits + DatosTienda.COMERCIANTE_COMPRA_ARTEFACTO or jugador.estadisticas.obtener(&"velocidad") >= velocidad:
		flujo.free()
		return "Vender un artefacto a PROXY"
	# Subir a legendaria solo aquí: desde épica.
	Juego.partida["arma_rareza"] = "epica"
	Juego.partida["arma_modulos"] = ["eco", "iman"]
	if not flujo.comprar(&"mejorar") or Juego.partida["arma_rareza"] != "legendaria" or Juego.partida["arma_legendario"] == "":
		flujo.free()
		return "El comerciante de antes del jefe sube a legendaria"
	flujo.cerrar_tienda()
	var guardado: Dictionary = flujo.armeria.comerciante.exportar()
	var foto: Dictionary = flujo.foto_sala()
	flujo.free()
	# Continuar: el mismo comerciante con el mismo surtido (no se re-surte).
	flujo = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(foto)
	var vuelve: bool = _comerciante(flujo.sala) != null and JSON.stringify(EscenarioGuardado.canonico(flujo.armeria.comerciante.exportar())) == JSON.stringify(EscenarioGuardado.canonico(guardado))
	flujo.free()
	return "" if vuelve else "Al continuar, PROXY debía seguir con el mismo surtido"


func test_comerciante_al_azar_con_tope(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 55)
	Juego.partida["sala"] = 1
	Juego.partida["nodo"] = 1
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(Juego.partida)
	Juego.partida["comerciante"] = {"zona": 1, "veces": DatosTienda.COMERCIANTE_MAX_SECTOR, "ultima_col": -10}
	flujo.armeria.al_despejar(flujo.sala)
	var sin: bool = _comerciante(flujo.sala) == null
	Juego.partida["comerciante"] = {"zona": 1, "veces": 0, "ultima_col": -10}
	flujo.armeria.aparecer_comerciante(flujo.sala, false)
	var con: bool = _comerciante(flujo.sala) != null and int(Juego.partida["comerciante"]["veces"]) == 1 and int(Juego.partida["informe_armas"]["comerciantes"]) == 1
	flujo.free()
	return "" if sin and con else "Tope de comerciantes por sector o cuenta de apariciones"
