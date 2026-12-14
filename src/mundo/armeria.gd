class_name Armeria
extends RefCounted

## V2-3: armas encontradas (élites, tesoros, bóvedas, jefes, salas ocultas), consumibles de los cofres y el comerciante
## ambulante PROXY. Las armas en el suelo quedan en `Juego.partida["armas_sala"]` (al continuar siguen ahí; las ya
## cogidas van marcadas "usado" y en `usados_sala`). El comerciante y su surtido, en `Juego.partida["comerciante"]`.
## V2.2 (pedido 8 de Juan): fuentes en la tabla única DatosRarezasArma.FUENTES; cofres de arma con la rareza a la vista
## (se tira al poblar la sala con su propio rng de mundo); DOS RANURAS (`partida.arma_2`): recoger pone el arma en la
## mano y la que llevabas pasa a la segunda ranura o, si las dos están llenas, queda en el suelo; las armas que dejas en
## una sala se reciclan en bits al salir; tutorial de armas en la primera partida (`historia.tutorial_armas`).

var partida: Partida
## Surtido del comerciante de esta sala (si lo hay).
var comerciante: Tienda = Tienda.new()
var _rng: RandomNumberGenerator


func _init(dueno: Partida) -> void:
	partida = dueno


## Azar de las armas de la sala (derivado del mundo: reproducible con la semilla y sin tocar el de combate).
func azar() -> RandomNumberGenerator:
	if _rng == null:
		_rng = Juego.rng_mundo(int(Juego.partida.get("zona", 1)), partida.modo.nodo_azar() + DatosTienda.FLUJO_ARMAS)
	return _rng


func _jugador() -> Jugador:
	return partida.sala.jugador if is_instance_valid(partida.sala) and is_instance_valid(partida.sala.jugador) else null


func _informe() -> Dictionary:
	return Juego.partida.get_or_add("informe_armas", {})


func _contar(clave: String, id: String, cantidad: int = 1) -> void:
	var tabla: Dictionary = _informe().get_or_add(clave, {})
	tabla[id] = int(tabla.get(id, 0)) + cantidad


# --- Entrar y salir ---

## Al entrar en una sala: sin reanudar, el suelo empieza vacío y el comerciante de otra sala se va; al continuar,
## vuelven las armas que quedaron en el suelo y el comerciante con su surtido (no se re-surte).
func al_entrar(sala: Sala, reanudada: bool) -> void:
	_rng = null
	comerciante = Tienda.new()
	var datos: Dictionary = Juego.partida.get_or_add("comerciante", {})
	# Cuenta por sector: al cambiar de sector se olvida (sin tocar nada si aún no hubo comerciante).
	if datos.has("zona") and int(datos["zona"]) != int(Juego.partida["zona"]):
		datos.clear()
	# V2.5 (B-084): un Sprint guardado con un mapa anterior regenera la sala; lo guardado por casilla va a una casilla libre.
	var recolocar: bool = bool(Juego.partida.get("recolocar_sala", false))
	Juego.partida.erase("recolocar_sala")
	if not reanudada:
		reciclar()
		Juego.partida["armas_sala"] = []
		Juego.partida["cofres_arma_sala"] = []
		_quitar_puesto(datos)
		return
	var usados: Array = Juego.partida.get("usados_sala", [])
	for caida: Variant in Juego.partida.get("armas_sala", []):
		var fila: Dictionary = caida
		var celda: Vector2i = Vector2i(int(fila.get("x", 0)), int(fila.get("y", 0)))
		if recolocar:
			celda = Exploracion.celda_libre(sala, celda)
			fila["x"] = celda.x
			fila["y"] = celda.y
		var objeto: Interactuable = _poner(sala, &"arma", celda, {"arma": fila.get("arma", {}), "fuente": String(fila.get("fuente", ""))})
		if "%d,%d" % [celda.x, celda.y] in usados or bool(fila.get("usado", false)):
			objeto.usado = true
	# V2.2: cofres de arma que aparecieron en la sala (tutorial): vuelven con su rareza y, si ya se abrieron, abiertos.
	for caido: Variant in Juego.partida.get("cofres_arma_sala", []):
		var cofre_fila: Dictionary = caido
		var celda_cofre: Vector2i = Vector2i(int(cofre_fila.get("x", 0)), int(cofre_fila.get("y", 0)))
		if recolocar:
			celda_cofre = Exploracion.celda_libre(sala, celda_cofre)
			cofre_fila["x"] = celda_cofre.x
			cofre_fila["y"] = celda_cofre.y
		var cofre: Interactuable = _poner(sala, &"cofre", celda_cofre, {"bits": true, "arma_rareza": String(cofre_fila.get("rareza", "rara")),
			"arma_fuente": String(cofre_fila.get("fuente", "cofre")), "tutorial": bool(cofre_fila.get("tutorial", false))})
		if "%d,%d" % [celda_cofre.x, celda_cofre.y] in usados:
			cofre.usado = true
	if int(datos.get("nodo", -1)) == int(Juego.partida.get("nodo", 0)) and datos.has("tienda"):
		comerciante.restaurar(datos["tienda"])
		var celda_puesto: Vector2i = Vector2i(int(datos["x"]), int(datos["y"]))
		if recolocar:
			celda_puesto = Exploracion.celda_libre(sala, celda_puesto)
			datos["x"] = celda_puesto.x
			datos["y"] = celda_puesto.y
		_poner(sala, &"comerciante", celda_puesto, {"final": comerciante.final})


func _quitar_puesto(datos: Dictionary) -> void:
	for clave: String in ["nodo", "x", "y", "tienda"]:
		datos.erase(clave)


func _poner(sala: Sala, tipo: StringName, celda: Vector2i, datos: Dictionary) -> Interactuable:
	var objeto: Interactuable = Interactuable.new()
	objeto.tipo = tipo
	objeto.celda = celda
	objeto.datos = datos.duplicate(true)
	objeto.position = sala.datos.centro(celda)
	sala.agregar_interactuable(objeto)
	if is_instance_valid(objeto._rotulo) and objeto._rotulo.visible:
		objeto.recolocar()
	return objeto


# --- Armas que caen ---

## Tira si la fuente suelta un arma (DatosRarezasArma.FUENTES) y, si sí, la deja en el suelo cerca de `cerca` (o del
## jugador). Devuelve el arma soltada (vacía si no cayó nada).
func soltar(fuente: StringName, cerca: Vector2 = Vector2.INF) -> Dictionary:
	var jugador: Jugador = _jugador()
	if jugador == null:
		return {}
	if azar().randf() >= DatosRarezasArma.prob_fuente(fuente):
		return {}
	var rareza: StringName = DatosRarezasArma.rareza_fuente(fuente, int(Juego.partida["zona"]), jugador.estadisticas.obtener(&"suerte"), azar())
	return soltar_rareza(fuente, rareza, cerca)


## V2.2: suelta un arma de una rareza ya decidida (cofres de arma: la rareza se vio antes de abrirlo).
func soltar_rareza(fuente: StringName, rareza: StringName, cerca: Vector2 = Vector2.INF) -> Dictionary:
	var jugador: Jugador = _jugador()
	if jugador == null:
		return {}
	var arma: Dictionary = DatosRarezasArma.crear(jugador.clase, rareza, azar())
	dejar_en_suelo(arma, jugador.global_position if cerca == Vector2.INF else cerca, fuente)
	_contar("caidas", String(fuente))
	return arma


## V2.2: rareza del arma de un cofre (se tira al poblar la sala, con un rng de mundo propio: misma semilla, misma rareza,
## y no mueve ningún otro azar). `fuente`: cofre, cofre_oculto o cofre_llave. Sin suerte: al continuar la sala el cofre
## enseña la misma rareza aunque la suerte haya cambiado dentro.
func rareza_cofre(fuente: StringName, indice: int = 0) -> StringName:
	var rng: RandomNumberGenerator = Juego.rng_mundo(int(Juego.partida.get("zona", 1)), partida.modo.nodo_azar() + DatosRarezasArma.FLUJO_COFRE + indice)
	return DatosRarezasArma.rareza_fuente(fuente, int(Juego.partida.get("zona", 1)), 0.0, rng)


## Pone un arma en el suelo (con su destello por rareza) y la apunta para continuar. `fuente`: de dónde salió (informe).
func dejar_en_suelo(arma: Dictionary, cerca: Vector2, fuente: StringName = &"") -> Interactuable:
	var sala: Sala = partida.sala
	var local: Vector2 = sala.to_local(cerca)
	var deseada: Vector2i = Vector2i(floori(local.x / DatosSala.TILE), floori(local.y / DatosSala.TILE)) + DatosRarezasArma.CAIDA_DESPLAZAMIENTO
	var celda: Vector2i = Exploracion.celda_libre(sala, deseada)
	var objeto: Interactuable = _poner(sala, &"arma", celda, {"arma": arma, "fuente": String(fuente)})
	# V2.5: la soltada en un intercambio cae al alcance; una doble pulsación la devolvía a la mano (y la nueva al suelo).
	# Espera breve solo para personas (el bot no cambia) y sin guardarla (al continuar se recoge al momento).
	if fuente == &"soltada" and not partida.bot:
		objeto.datos["recogible_desde"] = sala.tiempo + DatosRarezasArma.RECOGER_ESPERA
	Juego.partida.get_or_add("armas_sala", []).append({"arma": arma.duplicate(true), "x": celda.x, "y": celda.y, "fuente": String(fuente)})
	if fuente != &"soltada":
		descubrir(arma)
	if sala.is_inside_tree():
		Efectos.disparar(&"arma_cambiar" if fuente == &"soltada" else StringName("arma_cae_" + String(arma.get("rareza", "comun"))), sala, objeto.global_position, Vector2.UP)
	partida.marcar_punto_control()
	return objeto


## Apunta en la Armería del Archivo (historia.armeria_vista) el arma, sus módulos y su legendario.
## V2.2: en el modo prueba (código secreto) no cuenta.
func descubrir(arma: Dictionary) -> void:
	if partida.prueba or bool(Juego.partida.get("modo_prueba", false)):
		return
	var vista: Array = partida.historia.get_or_add("armeria_vista", [])
	var nuevo: bool = false
	var ids: Array = [String(arma.get("base", ""))]
	ids.append_array(arma.get("modulos", []))
	if String(arma.get("legendario", "")) != "":
		ids.append(String(arma["legendario"]))
	for id: Variant in ids:
		if String(id) != "" and not String(id) in vista:
			vista.append(String(id))
			nuevo = true
	if nuevo:
		partida.guardar_historia()


# --- Recoger: comparar, equipar, desmontar o dejar ---

## Texto de comparación (equipada ↔ encontrada): nombre, daño, cadencia y módulos con su descripción.
static func comparar(equipada: Dictionary, nueva: Dictionary) -> String:
	var lineas: Array[String] = []
	lineas.append(TranslationServer.translate("FIRMWARE_ENCONTRADA") % DatosRarezasArma.nombre(nueva))
	lineas.append(ficha(nueva))
	lineas.append(TranslationServer.translate("FIRMWARE_EQUIPADA") % DatosRarezasArma.nombre(equipada))
	lineas.append(ficha(equipada))
	return "\n".join(lineas)


static func ficha(arma: Dictionary) -> String:
	var base: Dictionary = DatosArmas.ARMAS.get(StringName(arma.get("base", "")), {})
	var dano: float = float(base.get("dano", 0.0)) * DatosRarezasArma.multiplicador(StringName(arma.get("rareza", "comun")))
	var texto: String = TranslationServer.translate("FIRMWARE_FICHA") % [Descripciones.numero(snappedf(dano, 0.1)), Descripciones.numero(float(base.get("cadencia", 0.0)))]
	for id: Variant in arma.get("modulos", []):
		texto += "\n  · " + TranslationServer.translate("MOD_" + String(id).to_upper()) + ": " + Descripciones.texto("DESC_MOD_" + String(id).to_upper())
	if String(arma.get("legendario", "")) != "":
		var leg: String = String(arma["legendario"]).to_upper()
		texto += "\n  ★ " + TranslationServer.translate("LEG_" + leg) + ": " + Descripciones.texto("DESC_LEG_" + leg)
	return texto


## Bits al desmontar un arma (toda) o al equipar otra encima (la mitad).
static func bits_de(arma: Dictionary, sola: bool = false) -> int:
	var bits: int = DatosRarezasArma.bits_desmontar(StringName(arma.get("rareza", "comun")))
	return floori(bits * DatosRarezasArma.DESMONTAR_SOLA) if sola else bits


## V2.2: interactuar con un arma del suelo la RECOGE al momento (la tarjeta con la comparación ya se vio al acercarse):
## va a la mano y la que llevabas pasa a la segunda ranura o, con las dos llenas, queda en el suelo. El bot solo coge las
## que le mejoran (DatosRarezasArma.valor) y desmonta las demás (bits) para no volver a ellas.
func recoger(objeto: Interactuable) -> bool:
	# V2.5: un arma ya cogida no se procesa otra vez (la única vía, Exploracion.interactuar, ya lo comprueba).
	if not is_instance_valid(objeto) or objeto.usado or objeto.tipo != &"arma":
		return false
	var jugador: Jugador = _jugador()
	if jugador == null:
		return false
	var nueva: Dictionary = objeto.datos.get("arma", {})
	var fuente: StringName = StringName(String(objeto.datos.get("fuente", "")))
	if partida.bot and not bot_quiere_arma(nueva, jugador.clase):
		desmontar(nueva)
		_usar(objeto)
		return true
	_usar(objeto)
	tomar(nueva, objeto.global_position, fuente)
	return true


## V2.2 (bot): coge el arma si su segunda ranura está vacía o si mejora a la peor de las dos.
static func bot_quiere_arma(nueva: Dictionary, clase: StringName) -> bool:
	var segunda: Dictionary = Juego.partida.get("arma_2", {})
	if segunda.is_empty():
		return true
	var peor: float = minf(DatosRarezasArma.valor(DatosRarezasArma.equipada(Juego.partida), clase), DatosRarezasArma.valor(segunda, clase))
	return DatosRarezasArma.valor(nueva, clase) > peor


## V2.2 (bot): antes de recoger con las dos ranuras llenas, la peor pasa a la mano (es la que queda en el suelo).
func _bot_preparar_ranuras(jugador: Jugador) -> void:
	var segunda: Dictionary = Juego.partida.get("arma_2", {})
	if segunda.is_empty():
		return
	if DatosRarezasArma.valor(segunda, jugador.clase) < DatosRarezasArma.valor(DatosRarezasArma.equipada(Juego.partida), jugador.clase):
		jugador.alternar_arma()


## V2.2: coge un arma (suelo, cofre o tienda): a la mano; la que llevabas, a la segunda ranura si está vacía o, si no,
## al suelo junto a `cerca` (se puede volver a coger). `fuente` queda en el informe (armas recogidas por fuente).
func tomar(nueva: Dictionary, cerca: Vector2 = Vector2.INF, fuente: StringName = &"") -> void:
	var jugador: Jugador = _jugador()
	if jugador == null:
		return
	if partida.bot:
		_bot_preparar_ranuras(jugador)
	var activa: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	if Juego.partida.get("arma_2", {}).is_empty():
		Juego.partida["arma_2"] = activa
	else:
		dejar_en_suelo(activa, jugador.global_position if cerca == Vector2.INF else cerca, &"soltada")
	equipar(nueva, false)
	_contar("recogidas", String(fuente) if fuente != &"" else "suelo")
	tutorial_paso(3)


## V2.2: reciclar al salir de la sala las armas que quedaron en el suelo (la mitad de sus bits; las soltadas también).
## Devuelve los bits ganados.
func reciclar() -> int:
	var bits: int = 0
	for caida: Variant in Juego.partida.get("armas_sala", []):
		var fila: Dictionary = caida
		if not bool(fila.get("usado", false)):
			bits += bits_de(fila.get("arma", {}), true)
	if bits > 0:
		Juego.moneda(&"bits", bits)
		_contar("recicladas", "bits", bits)
		Eventos.publicar_aviso("ARMAS_RECICLADAS")
	return bits


func _usar(objeto: Interactuable) -> void:
	if not is_instance_valid(objeto):
		return
	objeto.usado = true
	partida.exploracion.marcar_usado(objeto)
	for caida: Variant in Juego.partida.get("armas_sala", []):
		var fila: Dictionary = caida
		if int(fila.get("x", -1)) == objeto.celda.x and int(fila.get("y", -1)) == objeto.celda.y:
			fila["usado"] = true
	partida.marcar_punto_control()
	objeto.queue_redraw()


## Equipa un arma en la mano. Con `reciclar_anterior` (V2-3: bot con --armas_rareza, reforja) la anterior se desmonta sola
## por la mitad de sus bits; al recoger (V2.2, `tomar`) la anterior no se pierde: va a la segunda ranura o al suelo.
func equipar(nueva: Dictionary, reciclar_anterior: bool = true) -> void:
	var jugador: Jugador = _jugador()
	if jugador == null:
		return
	var anterior: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	if reciclar_anterior:
		Juego.moneda(&"bits", bits_de(anterior, true))
	jugador.cambiar_arma(nueva)
	var puesta: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	descubrir(puesta)
	_contar("equipadas", String(puesta["rareza"]))
	for id: Variant in puesta["modulos"]:
		_contar("modulos", String(id))
	if String(puesta["legendario"]) != "":
		_contar("legendarios", String(puesta["legendario"]))
	partida.marcar_punto_control()
	if jugador.is_inside_tree():
		Efectos.disparar(&"arma_equipar", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)
	Eventos.publicar_aviso("FIRMWARE_EQUIPADA_AVISO")


func desmontar(arma: Dictionary) -> void:
	Juego.moneda(&"bits", bits_de(arma))
	_contar("desmontadas", String(arma.get("rareza", "comun")))
	var jugador: Jugador = _jugador()
	if jugador != null and jugador.is_inside_tree():
		Efectos.disparar(&"arma_desmontar", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)


## Reforjar: módulos nuevos al azar de su rareza (y otro legendario si lo es).
func reforjar() -> void:
	var jugador: Jugador = _jugador()
	if jugador == null:
		return
	var arma: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	var rareza: StringName = StringName(arma["rareza"])
	arma["modulos"] = DatosRarezasArma.sortear_modulos(rareza, azar(), arma["modulos"])
	if rareza == DatosRarezasArma.LEGENDARIA:
		var opciones: Array[StringName] = DatosRarezasArma.legendarios_para(StringName(arma["base"]))
		if opciones.size() > 1:
			opciones.erase(StringName(arma["legendario"]))
		arma["legendario"] = String(opciones[azar().randi_range(0, opciones.size() - 1)])
	Juego.partida["reforjas"] = int(Juego.partida.get("reforjas", 0)) + 1
	_contar("servicios", "reforjar")
	jugador.cambiar_arma(arma)
	descubrir(arma)
	_contar_modulos(arma)


## Mejorar rareza: sube un escalón y gana los módulos (y el legendario) que le toquen.
func mejorar(rareza: StringName) -> void:
	var jugador: Jugador = _jugador()
	if jugador == null or rareza == &"":
		return
	var arma: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	arma["rareza"] = String(rareza)
	var modulos: Array = arma["modulos"]
	while modulos.size() < DatosRarezasArma.modulos_de(rareza):
		var extra: Array[String] = DatosRarezasArma.sortear_modulos(DatosRarezasArma.RARA, azar(), modulos)
		modulos.append(extra[0])
	while modulos.size() > DatosRarezasArma.modulos_de(rareza):
		modulos.pop_back()
	if rareza == DatosRarezasArma.LEGENDARIA:
		var opciones: Array[StringName] = DatosRarezasArma.legendarios_para(StringName(arma["base"]))
		arma["legendario"] = String(opciones[azar().randi_range(0, opciones.size() - 1)])
	_contar("servicios", "mejorar")
	jugador.cambiar_arma(arma)
	descubrir(arma)
	_contar("equipadas", String(rareza))
	_contar_modulos(arma)
	if jugador.is_inside_tree():
		Efectos.disparar(StringName("arma_cae_" + String(rareza)), jugador.get_parent(), jugador.global_position, Vector2.UP)


func _contar_modulos(arma: Dictionary) -> void:
	for id: Variant in arma.get("modulos", []):
		_contar("modulos", String(id))
	if String(arma.get("legendario", "")) != "":
		_contar("legendarios", String(arma["legendario"]))


## Vender un artefacto al comerciante: se pierde (y sus modificadores) y da bits.
func vender_artefacto(id: StringName) -> bool:
	var jugador: Jugador = _jugador()
	if jugador == null or not DatosArtefactos.tiene(id):
		return false
	Juego.partida["artefactos"].erase(String(id))
	Juego.partida["artefactos"].erase(id)
	jugador.estadisticas.quitar(id)
	if id == &"parche_beta":
		jugador.mejoras.estado_beta = &""
	Juego.moneda(&"bits", DatosTienda.COMERCIANTE_COMPRA_ARTEFACTO)
	_contar("vendidos", String(id))
	return true


# --- Cofres y bóvedas ---

## Tras abrir un cofre (no trampa): V2.2: el cofre de arma suelta SIEMPRE un arma de la rareza que enseñaba; un cofre sin
## rareza (guardado de antes de la V2.2) tira como en la V2-3 (tesoro 40 %, sala oculta 25 %). Y consumible (20 %).
func tras_cofre(cofre: Interactuable) -> void:
	if cofre.datos.has("arma_rareza"):
		soltar_rareza(StringName(String(cofre.datos.get("arma_fuente", "cofre"))), StringName(String(cofre.datos["arma_rareza"])), cofre.global_position)
		if bool(cofre.datos.get("tutorial", false)):
			tutorial_paso(2)
	else:
		soltar(&"oculta" if cofre.oculto else &"tesoro", cofre.global_position)
	if azar().randf() < DatosConsumibles.PROB_COFRE:
		var id: StringName = DatosConsumibles.IDS[azar().randi_range(0, DatosConsumibles.IDS.size() - 1)]
		Consumibles.recibir(id)
		_contar("consumibles_encontrados", String(id))
		Eventos.publicar_aviso("CONSUMIBLE_" + String(id).to_upper())


# --- Comerciante ambulante PROXY ---

## Al despejar una sala por primera vez: élite (30 % arma) y comerciante (22 % en combate, máx. 2 por sector y nunca
## en dos salas seguidas; siempre en la élite, la sala anterior al jefe).
func al_despejar(sala: Sala) -> void:
	tutorial_iniciar(sala)
	if sala.tipo == &"elite":
		soltar(&"elite")
		aparecer_comerciante(sala, true)
		return
	if sala.tipo != &"combate":
		return
	var datos: Dictionary = Juego.partida.get_or_add("comerciante", {})
	var col: int = int(Juego.partida["sala"])
	var tirada: float = Juego.rng_mundo(int(Juego.partida["zona"]), partida.modo.nodo_azar() + DatosTienda.FLUJO_COMERCIANTE).randf()
	if puede_aparecer(datos, col) and tirada < DatosTienda.COMERCIANTE_PROB:
		aparecer_comerciante(sala, false)


## Regla de aparición al azar: menos de 2 en el sector, no en la sala siguiente a otra con comerciante y no justo
## antes de la élite (que siempre lo tiene).
static func puede_aparecer(datos: Dictionary, col: int) -> bool:
	return int(datos.get("veces", 0)) < DatosTienda.COMERCIANTE_MAX_SECTOR and col - int(datos.get("ultima_col", -10)) > 1 \
		and col < DatosMapa.COLUMNA_ELITE - 1


func aparecer_comerciante(sala: Sala, es_final: bool) -> void:
	var jugador: Jugador = _jugador()
	if jugador == null:
		return
	var datos: Dictionary = Juego.partida.get_or_add("comerciante", {})
	datos["zona"] = int(Juego.partida["zona"])
	var rng: RandomNumberGenerator = Juego.rng_mundo(int(Juego.partida["zona"]), partida.modo.nodo_azar() + DatosTienda.FLUJO_COMERCIANTE + 1)
	comerciante = Tienda.new()
	comerciante.preparar_comerciante(jugador.gestor, rng, es_final)
	var celda: Vector2i = Exploracion.celda_libre(sala, sala.datos.entrada + DatosTienda.COMERCIANTE_DESPLAZAMIENTO)
	var objeto: Interactuable = _poner(sala, &"comerciante", celda, {"final": es_final})
	datos["nodo"] = int(Juego.partida.get("nodo", 0))
	datos["x"] = celda.x
	datos["y"] = celda.y
	datos["tienda"] = comerciante.exportar()
	if not es_final:
		datos["veces"] = int(datos.get("veces", 0)) + 1
		datos["ultima_col"] = int(Juego.partida["sala"])
	_informe()["comerciantes"] = int(_informe().get("comerciantes", 0)) + 1
	for ranura: Variant in comerciante.armas:
		descubrir(comerciante.armas[ranura])
	if sala.is_inside_tree():
		Efectos.disparar(&"comerciante_aparece", sala, objeto.global_position, Vector2.UP, objeto.figura)
	Eventos.publicar_aviso("COMERCIANTE_APARECE")
	partida.marcar_punto_control()


## Hablar con PROXY: una línea de su repertorio y abre su tienda.
func hablar_comerciante(objeto: Interactuable) -> bool:
	var lineas: Array[String] = DatosDialogos.COMERCIANTE
	var visitas: int = int(objeto.datos.get("visitas", 0))
	objeto.datos["visitas"] = visitas + 1
	var pasos: Array[Dictionary] = [{"quien": &"proxy", "texto": lineas[(int(Juego.partida.get("nodo", 0)) + visitas) % lineas.size()]}]
	partida.preguntar(pasos, func(_opcion: StringName) -> void: partida.abrir_tienda(comerciante), &"")
	return true


## Tras comprar o vender al comerciante: su surtido queda en el guardado (continuar no lo cambia).
func guardar_comerciante() -> void:
	var datos: Dictionary = Juego.partida.get_or_add("comerciante", {})
	if datos.has("tienda"):
		datos["tienda"] = comerciante.exportar()


# --- V2.2: tutorial de armas (solo la primera partida de la historia, sin bot) ---

const CARTELES_TUTORIAL: Array[String] = ["TUTORIAL_ARMAS_1", "TUTORIAL_ARMAS_2", "TUTORIAL_ARMAS_3"]


## Toca el tutorial: primera partida de la historia (ninguna acabada), persona (no bot), partida de verdad (que guarda:
## las pruebas con flujos sin guardar no lo ven), no modo prueba y no visto.
func tutorial_toca() -> bool:
	return partida.persistir and not partida.bot and not partida.prueba and not bool(Juego.partida.get("modo_prueba", false)) and partida.modo.extras_historia() \
		and (int(Juego.meta.get("partidas", 0)) == 0 or bool(partida.historia.get("tutorial_armas_repetir", false))) 		and not bool(partida.historia.get("tutorial_armas", false))


## Al despejar la primera sala de combate: un cofre de arma (raro) junto a NULL y el primer cartel. No pausa ni bloquea.
func tutorial_iniciar(sala: Sala) -> bool:
	if sala.tipo != &"combate" or not tutorial_toca() or not is_instance_valid(sala.jugador):
		return false
	partida.historia["tutorial_armas"] = true
	# V2.2: «Repetir el tutorial de armas» (Opciones) se consume al verlo.
	partida.historia.erase("tutorial_armas_repetir")
	partida.guardar_historia()
	var local: Vector2 = sala.to_local(sala.jugador.global_position)
	var celda: Vector2i = Exploracion.celda_libre(sala, Vector2i(floori(local.x / DatosSala.TILE), floori(local.y / DatosSala.TILE)) + DatosRarezasArma.CAIDA_DESPLAZAMIENTO)
	var cofre: Interactuable = _poner(sala, &"cofre", celda, {"bits": true, "arma_rareza": String(DatosRarezasArma.RARA), "arma_fuente": "cofre", "tutorial": true})
	Juego.partida.get_or_add("cofres_arma_sala", []).append({"x": celda.x, "y": celda.y, "rareza": String(DatosRarezasArma.RARA), "fuente": "cofre", "tutorial": true})
	Juego.partida["tutorial_armas_paso"] = 1
	_cartel_tutorial(sala, 1, cofre.global_position)
	partida.marcar_punto_control()
	return true


## Siguiente cartel del tutorial (2: al abrir el cofre, junto al arma; 3: al recoger, junto a NULL). Solo en orden.
func tutorial_paso(paso: int) -> void:
	if paso <= 1 or int(Juego.partida.get("tutorial_armas_paso", 0)) != paso - 1:
		return
	Juego.partida["tutorial_armas_paso"] = paso
	var sala: Sala = partida.sala
	if not is_instance_valid(sala) or not is_instance_valid(sala.jugador):
		return
	var donde: Vector2 = sala.jugador.global_position
	if paso == 2:
		for objeto: Interactuable in sala.interactuables:
			if is_instance_valid(objeto) and objeto.tipo == &"arma" and not objeto.usado:
				donde = objeto.global_position
	_cartel_tutorial(sala, paso, donde)


func _cartel_tutorial(sala: Sala, paso: int, donde: Vector2) -> void:
	var clave: String = CARTELES_TUTORIAL[clampi(paso - 1, 0, CARTELES_TUTORIAL.size() - 1)]
	var cartel: Label = Label.new()
	cartel.text = Controles.texto_tutorial(clave)
	cartel.scale = Vector2.ONE * 0.4
	cartel.modulate = Paleta.XP
	RotulosMundo.preparar(cartel, Color(Paleta.XP, DatosArte.ROTULO_BORDE_ALFA))
	cartel.set_meta(&"tutorial", clave)
	cartel.set_meta(&"tutorial_armas", paso)
	cartel.add_to_group(Partida.GRUPO_TUTORIAL)
	sala.add_child(cartel)
	cartel.reset_size()
	var ancho: float = cartel.get_combined_minimum_size().x * cartel.scale.x
	var obs: Array[Rect2] = RotulosMundo.obstaculos_sala(sala)
	for otro: Node in sala.get_tree().get_nodes_in_group(Partida.GRUPO_TUTORIAL):
		if otro != cartel and otro is Label and sala.is_ancestor_of(otro):
			obs.append(RotulosMundo.caja_de(otro as Label).grow(2.0))
	var limites: Rect2 = RotulosMundo.limites_interiores(sala.datos)
	if limites.size != Vector2.ZERO:
		limites = Rect2(sala.global_position + limites.position, limites.size)
	RotulosMundo.colocar_libre(cartel, donde + Vector2(-ancho * 0.5, -DatosSala.TILE * 2.2), obs, limites, true)
