extends RefCounted

## V2.2 (pedido 8 de Juan): armas que se entienden. Fuentes en la tabla única (cofres con la rareza a la vista, jefe
## épica+, élite, tienda), botín reproducible con la semilla, haz por rareza, tarjeta con todas las cifras y la
## comparación con signo, dos ranuras (cambiar, soltar al recoger y recuperar la soltada, módulos con el arma activa),
## guardado con dos armas y guardado antiguo, Armería (descubrimiento, siluetas, no cuenta en prueba), tutorial solo en
## la primera partida y las tres armas de botín (lanzagranadas, lanzadrones y cañón de riel).

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")
const RUTA: String = "res://logs/test_armas_v22.tmp"
const TIRADAS: int = 4000


func _flujo(arbol: SceneTree, partida: Dictionary = {}, semilla: int = 31337) -> Partida:
	if partida.is_empty():
		Juego.iniciar_partida(&"rompehielos", semilla)
		Juego.partida["sala"] = 1
		Juego.partida["nodo"] = 1
		partida = Juego.partida
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(partida)
	return flujo


func _arma(base: String, rareza: String = "comun", modulos: Array = [], legendario: String = "") -> Dictionary:
	return {"base": base, "rareza": rareza, "modulos": modulos.duplicate(), "legendario": legendario}


func _en_suelo(flujo: Partida) -> Array[Interactuable]:
	var lista: Array[Interactuable] = []
	for objeto: Interactuable in flujo.sala.interactuables:
		if is_instance_valid(objeto) and objeto.tipo == &"arma" and not objeto.usado:
			lista.append(objeto)
	return lista


# --- Fuentes ---

## La tabla única: cada fuente da su tramo de rarezas (cofre común/rara, sala oculta rara/épica, cerradura épica+,
## desafío rara/épica, jefe épica+, élite rara+, tienda hasta épica).
func test_tabla_de_fuentes(_arbol: SceneTree) -> String:
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = 2202
	var fallos: PackedStringArray = []
	for fuente: StringName in DatosRarezasArma.FUENTES:
		var fila: Dictionary = DatosRarezasArma.FUENTES[fuente]
		var minima: int = DatosRarezasArma.orden(StringName(fila["minima"]))
		var maxima: int = DatosRarezasArma.orden(StringName(fila["maxima"]))
		for zona: int in range(1, 4):
			for _i: int in range(TIRADAS / 4):
				var rareza: int = DatosRarezasArma.orden(DatosRarezasArma.rareza_fuente(fuente, zona, 2.0, azar))
				if rareza < minima or rareza > maxima:
					fallos.append("%s dio %s" % [fuente, DatosRarezasArma.ORDEN[rareza]])
					break
		if not fallos.is_empty():
			break
	if DatosRarezasArma.FUENTES[&"jefe"]["minima"] != DatosRarezasArma.EPICA or DatosRarezasArma.prob_fuente(&"jefe") < 1.0:
		fallos.append("el jefe no garantiza épica")
	if DatosRarezasArma.FUENTES[&"cofre"]["maxima"] != DatosRarezasArma.RARA or DatosRarezasArma.FUENTES[&"cofre_llave"]["minima"] != DatosRarezasArma.EPICA:
		fallos.append("cofres: común/rara en tesoro y épica+ con llave")
	for fuente: StringName in DatosRarezasArma.FUENTES_ARCHIVO:
		if TranslationServer.translate(String(DatosRarezasArma.FUENTES[fuente]["texto"])) == String(DatosRarezasArma.FUENTES[fuente]["texto"]):
			fallos.append("sin texto la fuente " + String(fuente))
	return "; ".join(fallos)


## Un cofre de arma enseña su rareza (rótulo con el texto de la rareza y haz) y al abrirlo suelta un arma de ESA rareza.
func test_cofre_con_rareza_visible(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var fallos: PackedStringArray = []
	for rareza: StringName in [DatosRarezasArma.COMUN, DatosRarezasArma.EPICA]:
		var cofre: Interactuable = Interactuable.new()
		cofre.tipo = &"cofre"
		cofre.celda = Exploracion.celda_libre(flujo.sala, flujo.sala.datos.entrada + Vector2i(3, 0))
		cofre.datos = {"arma_rareza": String(rareza), "arma_fuente": "cofre"}
		cofre.position = flujo.sala.datos.centro(cofre.celda)
		flujo.sala.agregar_interactuable(cofre)
		if cofre.rareza_objeto() != rareza or not cofre.rotulo_visible():
			fallos.append("el cofre %s no enseña su rareza" % rareza)
		if not DatosRarezasArma.texto_rareza(rareza, "M") in cofre.rotulo_texto():
			fallos.append("el rótulo no dice la rareza: %s" % cofre.rotulo_texto())
		var antes: int = _en_suelo(flujo).size()
		flujo.exploracion.interactuar(cofre)
		var suelo: Array[Interactuable] = _en_suelo(flujo)
		if suelo.size() != antes + 1 or StringName(suelo[-1].datos["arma"]["rareza"]) != rareza:
			fallos.append("el cofre %s no soltó un arma %s" % [rareza, rareza])
		elif String(suelo[-1].datos.get("fuente", "")) != "cofre":
			fallos.append("el arma del cofre no apunta su fuente")
	# Al poblar una sala de tesoro el cofre lleva la rareza ya tirada (y es la misma con la misma semilla).
	var a: StringName = flujo.armeria.rareza_cofre(&"cofre_llave")
	var b: StringName = flujo.armeria.rareza_cofre(&"cofre_llave")
	if a != b or DatosRarezasArma.orden(a) < DatosRarezasArma.orden(DatosRarezasArma.EPICA):
		fallos.append("rareza del cofre con llave no reproducible o baja: %s %s" % [a, b])
	flujo.free()
	return "; ".join(fallos)


## El jefe suelta SIEMPRE un arma épica o legendaria; la élite a veces (≈35 %) y rara o mejor; la tienda no legendaria.
func test_jefe_elite_y_tienda(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var fallos: PackedStringArray = []
	for _vez: int in range(20):
		var arma: Dictionary = flujo.armeria.soltar(&"jefe")
		if arma.is_empty() or DatosRarezasArma.orden(StringName(arma["rareza"])) < DatosRarezasArma.orden(DatosRarezasArma.EPICA):
			fallos.append("el jefe soltó %s" % str(arma))
			break
	var cayeron: int = 0
	for _vez: int in range(200):
		var arma: Dictionary = flujo.armeria.soltar(&"elite")
		if arma.is_empty():
			continue
		cayeron += 1
		if StringName(arma["rareza"]) == DatosRarezasArma.COMUN:
			fallos.append("la élite soltó una común")
			break
	if cayeron < 45 or cayeron > 100:
		fallos.append("la élite soltó %d de 200 (esperado ≈70)" % cayeron)
	var informe: Dictionary = Juego.partida.get("informe_armas", {})
	if int(informe.get("caidas", {}).get("jefe", 0)) != 20:
		fallos.append("el informe no cuenta las caídas por fuente")
	flujo.free()
	return "; ".join(fallos)


## Misma semilla → mismo botín (armas soltadas y rareza de los cofres); el combate no gasta su azar.
func test_botin_reproducible_con_la_semilla(arbol: SceneTree) -> String:
	var series: Array[Array] = []
	var combate: Array[int] = []
	for _vez: int in range(2):
		var flujo: Partida = _flujo(arbol, {}, 777)
		var estado: int = int(Juego.rng.state)
		var serie: Array = [flujo.armeria.rareza_cofre(&"cofre"), flujo.armeria.rareza_cofre(&"cofre_oculto", 1)]
		for fuente: StringName in [&"jefe", &"elite", &"desafio", &"jefe"]:
			serie.append(flujo.armeria.soltar(fuente))
		combate.append(int(Juego.rng.state) - estado)
		series.append(serie)
		flujo.free()
	if series[0] != series[1]:
		return "la misma semilla dio otro botín"
	if combate[0] != 0 or combate[1] != 0:
		return "soltar armas movió el azar de combate (Juego.rng)"
	return ""


# --- En el suelo ---

func test_haz_por_rareza(_arbol: SceneTree) -> String:
	var previo: Dictionary = {}
	for rareza: StringName in DatosRarezasArma.ORDEN:
		var haz: Dictionary = DatosRarezasArma.haz(rareza)
		for clave: String in ["alto", "ancho", "particulas", "destello"]:
			if not haz.has(clave):
				return "al haz %s le falta %s" % [rareza, clave]
		if not previo.is_empty() and (float(haz["alto"]) <= float(previo["alto"]) or float(haz["particulas"]) < float(previo["particulas"])):
			return "el haz %s no es más alto ni más vistoso que el anterior" % rareza
		previo = haz
	if float(DatosRarezasArma.haz(DatosRarezasArma.COMUN)["particulas"]) != 0.0 or float(DatosRarezasArma.haz(DatosRarezasArma.LEGENDARIA)["destello"]) <= 0.0:
		return "la común no lleva partículas y la legendaria lleva destello periódico"
	return ""


# --- Tarjeta ---

## La tarjeta enseña daño, cadencia, alcance y DPS, y la comparación con flecha y signo correctos.
func test_tarjeta_cifras_y_comparacion(arbol: SceneTree) -> String:
	var nueva: Dictionary = _arma("martillo", "epica", ["eco", "iman"])
	var actual: Dictionary = _arma("hacha")
	var fallos: PackedStringArray = []
	# Daño: martillo épico 50 × 1,12 = 56 frente a 29 (sube); cadencia 0,9 frente a 2,2 (baja).
	if TarjetaArma.diferencia(nueva, actual, &"dano", &"rompehielos") <= 0.0 or TarjetaArma.diferencia(nueva, actual, &"cadencia", &"rompehielos") >= 0.0:
		fallos.append("signo de la diferencia")
	if not TarjetaArma.texto_comparacion(3.2).begins_with(TarjetaArma.SUBE + " +") or not TarjetaArma.texto_comparacion(-1.5).begins_with(TarjetaArma.BAJA + " −"):
		fallos.append("flecha o signo del texto")
	if TarjetaArma.texto_comparacion(0.0) != TarjetaArma.IGUAL or TarjetaArma.color_comparacion(1.0) == TarjetaArma.color_comparacion(-1.0):
		fallos.append("igual o colores")
	var lienzo: Control = Control.new()
	lienzo.size = Vector2(1280, 720)
	arbol.root.add_child(lienzo)
	var tarjeta: TarjetaArma = TarjetaArma.crear(nueva, actual, &"rompehielos", &"cambiar")
	lienzo.add_child(tarjeta)
	await arbol.process_frame
	for cifra: StringName in TarjetaArma.CIFRAS:
		var texto: String = tarjeta.texto_cifra(cifra)
		if texto.is_empty() or not (TarjetaArma.SUBE in texto or TarjetaArma.BAJA in texto or TarjetaArma.IGUAL in texto):
			fallos.append("cifra %s sin valor o sin comparación: %s" % [cifra, texto])
	if not TarjetaArma.SUBE in tarjeta.texto_cifra(&"dano") or not TarjetaArma.BAJA in tarjeta.texto_cifra(&"cadencia"):
		fallos.append("daño debía subir y cadencia bajar: %s / %s" % [tarjeta.texto_cifra(&"dano"), tarjeta.texto_cifra(&"cadencia")])
	var minimo: Vector2 = tarjeta.get_combined_minimum_size()
	if minimo.x > 420.0 or minimo.y > 560.0:
		fallos.append("la tarjeta no cabe en 1280×720: %s" % str(minimo))
	# Con el texto al 150 % (Accesibilidad) también cabe en 1280×720 (la más larga: legendaria con módulo).
	var escala_antes: float = Tema.escala_texto
	var contraste_antes: bool = Tema.contraste_alto
	Tema.fijar_texto(1.5, contraste_antes)
	var grande: TarjetaArma = TarjetaArma.crear(_arma("riel", "legendaria", ["sobretension"], "kernel_panic"), actual, &"script_kiddie", &"cambiar")
	lienzo.add_child(grande)
	await arbol.process_frame
	var minimo_grande: Vector2 = grande.get_combined_minimum_size()
	Tema.fijar_texto(escala_antes, contraste_antes)
	if minimo_grande.x > 560.0 or minimo_grande.y > 700.0:
		fallos.append("con el texto al 150 %% la tarjeta no cabe en 1280×720: %s" % str(minimo_grande))
	var plano: String = TarjetaArma.texto_plano(nueva, actual, &"rompehielos")
	for clave: String in ["TARJETA_DANO", "TARJETA_CADENCIA", "TARJETA_ALCANCE", "TARJETA_DPS", "MOD_ECO", "MOD_IMAN"]:
		if not TranslationServer.translate(clave) in plano:
			fallos.append("al texto le falta " + clave)
	if not TranslationServer.translate("RAREZA_EPICA") in plano or not TarjetaArma.texto_tipo(&"martillo") in plano:
		fallos.append("rareza o tipo sin texto")
	lienzo.free()
	return "; ".join(fallos)


# --- Dos ranuras ---

## Recoger con la segunda vacía la llena; cambiar intercambia (con sus módulos); con las dos llenas, la de la mano queda
## en el suelo y se puede volver a coger.
func test_dos_ranuras_cambiar_soltar_y_recuperar(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var jugador: Jugador = flujo.sala.jugador
	var inicial: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	var fallos: PackedStringArray = []
	if jugador.alternar_arma():
		fallos.append("cambiar con la segunda ranura vacía no debe hacer nada")
	var con_eco: Dictionary = _arma("martillo", "rara", ["eco"])
	flujo.armeria.tomar(con_eco, jugador.global_position, &"prueba")
	if StringName(Juego.partida["arma"]) != &"martillo" or Juego.partida["arma_2"] != inicial or not jugador.firmware.tiene(&"eco"):
		fallos.append("recoger con la segunda vacía: %s / %s" % [Juego.partida["arma"], str(Juego.partida["arma_2"])])
	if not jugador.alternar_arma() or jugador.arma != StringName(inicial["base"]) or jugador.firmware.tiene(&"eco") or StringName(Juego.partida["arma_2"]["base"]) != &"martillo":
		fallos.append("cambiar no intercambió las ranuras ni los módulos")
	if jugador._ataque_restante < DatosArmasBotin.CAMBIO_TIEMPO - 0.001:
		fallos.append("cambiar no tiene su pequeño tiempo")
	jugador.alternar_arma()
	if not jugador.firmware.tiene(&"eco") or jugador.gestor.modo != DatosArmas.ARMAS[&"martillo"]["modo"]:
		fallos.append("los módulos o el modo no siguen al arma activa")
	# Con las dos llenas: la de la mano (martillo con eco) queda en el suelo.
	var antes: int = _en_suelo(flujo).size()
	flujo.armeria.tomar(_arma("lanzagranadas", "epica", ["carga", "iman"]), jugador.global_position, &"prueba")
	var suelo: Array[Interactuable] = _en_suelo(flujo)
	if suelo.size() != antes + 1 or StringName(suelo[-1].datos["arma"]["base"]) != &"martillo":
		fallos.append("la de la mano no quedó en el suelo")
	elif jugador.arma != &"lanzagranadas" or not jugador.firmware.tiene(&"carga"):
		fallos.append("el arma nueva no está en la mano")
	else:
		flujo.exploracion.interactuar(suelo[-1])
		if jugador.arma != &"martillo" or not jugador.firmware.tiene(&"eco"):
			fallos.append("el arma soltada no se pudo recuperar")
	flujo.free()
	return "; ".join(fallos)


## Las armas que quedan en el suelo al salir de la sala se reciclan (la mitad de sus bits); las cogidas no.
func test_reciclar_al_salir(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var jugador: Jugador = flujo.sala.jugador
	var cogida: Interactuable = flujo.armeria.dejar_en_suelo(_arma("martillo", "epica", ["eco", "iman"]), jugador.global_position)
	flujo.armeria.dejar_en_suelo(_arma("hacha", "rara", ["eco"]), jugador.global_position)
	flujo.exploracion.interactuar(cogida)
	var bits: int = int(Juego.partida["bits"])
	var ganados: int = flujo.armeria.reciclar()
	flujo.free()
	var esperado: int = floori(DatosRarezasArma.bits_desmontar(&"rara") * DatosRarezasArma.DESMONTAR_SOLA)
	return "" if ganados == esperado and int(Juego.partida["bits"]) == bits + esperado else "reciclar dio %d (esperado %d)" % [ganados, esperado]


# --- Guardado ---

func test_guardado_con_dos_armas_y_antiguo(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	flujo.armeria.tomar(_arma("riel", "legendaria", ["centinela"], "ttl"), flujo.sala.jugador.global_position)
	var segunda: Dictionary = Juego.partida["arma_2"].duplicate(true)
	var datos: Dictionary = Guardado.nuevo()
	datos["partida"] = flujo.foto_sala()
	flujo.free()
	if Guardado.escribir(datos, RUTA) != OK:
		return "no se pudo escribir"
	var leida: Dictionary = Guardado.leer(RUTA)["partida"]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	flujo = _flujo(arbol, leida)
	var jugador: Jugador = flujo.sala.jugador
	var correcto: bool = jugador.arma == &"riel" and jugador.firmware.tiene(&"ttl") and Juego.partida["arma_2"] == segunda
	correcto = correcto and jugador.alternar_arma() and StringName(Juego.partida["arma_2"]["base"]) == &"riel"
	flujo.free()
	if not correcto:
		return "continuar no conservó las dos armas"
	# Guardado de antes de la V2.2: sin arma_2 ni cofres_arma_sala. Carga, valida y la segunda ranura está vacía.
	Juego.iniciar_partida(&"rootkit", 4321)
	var antigua: Dictionary = Juego.partida.duplicate(true)
	antigua.erase("arma_2")
	antigua.erase("cofres_arma_sala")
	antigua.erase("tutorial_armas_paso")
	antigua["sala"] = 1
	antigua["nodo"] = 1
	var guardado: Dictionary = Guardado.nuevo()
	guardado["partida"] = antigua
	if Guardado.escribir(guardado, RUTA) != OK:
		return "no se pudo escribir el antiguo"
	var vuelta: Variant = Guardado.leer(RUTA)["partida"]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	if not vuelta is Dictionary or (vuelta as Dictionary).is_empty():
		return "el guardado antiguo no carga"
	flujo = _flujo(arbol, vuelta)
	var vacia: bool = not flujo.sala.jugador.alternar_arma() and Juego.partida.get("arma_2", {}).is_empty()
	flujo.free()
	return "" if vacia else "con un guardado antiguo la segunda ranura debía estar vacía"


# --- Armería ---

func test_armeria_descubrimiento_y_siluetas(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var fallos: PackedStringArray = []
	var total: Array[int] = ArmeriaArchivo.contador(flujo.historia)
	if total[0] != 0 or total[1] != DatosArmasBotin.todas().size():
		fallos.append("contador inicial %s" % str(total))
	flujo.armeria.dejar_en_suelo(_arma("lanzadrones", "rara", ["eco"]), flujo.sala.jugador.global_position)
	if not ArmeriaArchivo.descubierta(flujo.historia, &"lanzadrones") or ArmeriaArchivo.contador(flujo.historia)[0] != 1:
		fallos.append("ver caer un arma no la descubre")
	# En el modo prueba no cuenta.
	flujo.prueba = true
	flujo.armeria.dejar_en_suelo(_arma("riel"), flujo.sala.jugador.global_position)
	if ArmeriaArchivo.descubierta(flujo.historia, &"riel"):
		fallos.append("el modo prueba no debe descubrir armas")
	flujo.free()
	# Filtro por tipo, pista sin nombre y la tarjeta o la silueta.
	for id: StringName in ArmeriaArchivo.armas(&"explosiva"):
		if DatosArmasBotin.tipo_de(id) != &"explosiva":
			fallos.append("el filtro dejó pasar " + String(id))
	if not &"lanzagranadas" in ArmeriaArchivo.armas(&"explosiva") or ArmeriaArchivo.lineas_fuentes().size() != DatosRarezasArma.FUENTES_ARCHIVO.size():
		fallos.append("filtro o tabla de fuentes")
	if TranslationServer.translate("ARMA_RIEL") in ArmeriaArchivo.pista(&"riel"):
		fallos.append("la pista no debe decir el nombre")
	var detalle: VBoxContainer = VBoxContainer.new()
	arbol.root.add_child(detalle)
	ArmeriaArchivo._mostrar(detalle, &"riel", true)
	var con_tarjeta: bool = detalle.get_node_or_null(^"Tarjeta") is TarjetaArma
	ArmeriaArchivo._mostrar(detalle, &"riel", false)
	await arbol.process_frame
	var con_silueta: bool = detalle.get_node_or_null(^"Falta") != null and detalle.get_node_or_null(^"Tarjeta") == null
	detalle.free()
	if not con_tarjeta or not con_silueta:
		fallos.append("tarjeta (%s) o silueta (%s) del detalle" % [con_tarjeta, con_silueta])
	return "; ".join(fallos)


# --- Tutorial ---

func test_tutorial_solo_en_la_primera_partida(arbol: SceneTree) -> String:
	var meta_antes: Dictionary = Juego.meta.duplicate(true)
	var fallos: PackedStringArray = []
	Juego.meta["partidas"] = 0
	var flujo: Partida = _flujo(arbol)
	flujo.ruta_guardado = RUTA
	flujo.persistir = true
	flujo.sala.tipo = &"combate"
	if not flujo.armeria.tutorial_iniciar(flujo.sala):
		fallos.append("no salió en la primera partida")
	var cofre: Interactuable = null
	for objeto: Interactuable in flujo.sala.interactuables:
		if objeto.tipo == &"cofre" and bool(objeto.datos.get("tutorial", false)):
			cofre = objeto
	var carteles: int = 0
	for nodo: Node in arbol.get_nodes_in_group(Partida.GRUPO_TUTORIAL):
		carteles += int(nodo.has_meta(&"tutorial_armas"))
	if cofre == null or carteles != 1:
		fallos.append("sin cofre (%s) o sin el primer cartel (%d)" % [cofre != null, carteles])
	else:
		flujo.exploracion.interactuar(cofre)
		var arma: Interactuable = _en_suelo(flujo)[-1] if not _en_suelo(flujo).is_empty() else null
		if arma == null or StringName(arma.datos["arma"]["rareza"]) != DatosRarezasArma.RARA:
			fallos.append("el cofre del tutorial no soltó su arma rara")
		else:
			flujo.exploracion.interactuar(arma)
		carteles = 0
		for nodo: Node in arbol.get_nodes_in_group(Partida.GRUPO_TUTORIAL):
			carteles += int(nodo.has_meta(&"tutorial_armas"))
		if carteles != 3 or int(Juego.partida.get("tutorial_armas_paso", 0)) != 3:
			fallos.append("los tres carteles no salieron en orden (%d)" % carteles)
	if flujo.armeria.tutorial_iniciar(flujo.sala):
		fallos.append("salió dos veces")
	flujo.persistir = false
	flujo.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	# Con el bot o con partidas ya jugadas, nunca.
	var bot: Partida = _flujo(arbol)
	bot.persistir = true
	bot.ruta_guardado = RUTA
	bot.bot = true
	bot.sala.tipo = &"combate"
	if bot.armeria.tutorial_iniciar(bot.sala):
		fallos.append("salió con el bot")
	bot.persistir = false
	bot.free()
	Juego.meta["partidas"] = 3
	var veterano: Partida = _flujo(arbol)
	veterano.persistir = true
	veterano.ruta_guardado = RUTA
	veterano.sala.tipo = &"combate"
	if veterano.armeria.tutorial_iniciar(veterano.sala):
		fallos.append("salió fuera de la primera partida")
	veterano.persistir = false
	veterano.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	Juego.meta = meta_antes
	if not TranslationServer.translate("TUTORIAL_ARMAS_3") in Controles.texto_tutorial("TUTORIAL_ARMAS_3").replace(Controles.texto_de(&"cambiar_arma"), "%s"):
		fallos.append("el tercer cartel no lleva el botón de cambiar")
	return "; ".join(fallos)


# --- Armas de botín ---

func _escena_botin(arbol: SceneTree, base: String, clase_arma: StringName = &"hacha") -> Node2D:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, clase_arma)
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	escena.jugador.cambiar_arma(_arma(base))
	return escena


## Cualquier clase puede llevarlas; la afinidad sube el daño del tipo afín (Rompehielos con la explosiva).
func test_armas_de_botin_validas_y_afinidad(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	for id: StringName in DatosArmasBotin.ARMAS:
		var fila: Dictionary = DatosArmasBotin.ARMAS[id]
		if not ResourceLoader.exists(String(fila["script"])) or not String(fila["script"]).get_file().begins_with("ataque_"):
			fallos.append("%s sin componente ataque_*.gd" % id)
		if Arte.icono(id, 32, "armas") == null:
			fallos.append("%s sin icono" % id)
		if TranslationServer.translate("ARMA_" + String(id).to_upper()) == "ARMA_" + String(id).to_upper() or TranslationServer.translate("DESC_ARMA_" + String(id).to_upper()) == "DESC_ARMA_" + String(id).to_upper():
			fallos.append("%s sin nombre o descripción" % id)
		for clase: StringName in DatosClases.ORDEN:
			if DatosRarezasArma.normalizar(clase, _arma(String(id)))["base"] != String(id):
				fallos.append("%s no vale para %s" % [id, clase])
	var escena: Node2D = _escena_botin(arbol, "lanzagranadas")
	var factor: float = escena.jugador.firmware.factor_golpe()
	var datos: Dictionary = escena.jugador.datos_combate()
	escena.free()
	if not is_equal_approx(factor, DatosArmasBotin.AFINIDAD_FACTOR) or datos["arma"] != &"lanzagranadas":
		fallos.append("afinidad del Rompehielos con la explosiva: %f" % factor)
	# El azar de crear armas también da armas de botín y de otras clases (y siempre válidas).
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = 5
	var vistas: Dictionary = {}
	for _i: int in range(300):
		vistas[DatosArmasBotin.elegir_base(&"rompehielos", azar)] = true
	if not vistas.has(&"riel") or not vistas.has(&"hacha") or not vistas.has(&"pistola") or vistas.has(&"enjambre"):
		fallos.append("bases al crear: %s" % str(vistas.keys()))
	return "; ".join(fallos)


func test_lanzagranadas_estalla_en_area(arbol: SceneTree) -> String:
	var escena: Node2D = _escena_botin(arbol, "lanzagranadas")
	var a: Enemigo = escena.blanco(Vector2(70, 0))
	var b: Enemigo = escena.blanco(Vector2(70, 22))
	var vida_jugador: float = escena.jugador.salud.vida
	await escena.atacar(arbol, Vector2.RIGHT, 40)
	var resultado: String = ""
	if escena.perdido(a) <= 0.0 or escena.perdido(b) <= 0.0:
		resultado = "la granada no dañó a los dos del área (%f, %f)" % [escena.perdido(a), escena.perdido(b)]
	elif escena.jugador.salud.vida < vida_jugador:
		resultado = "la granada dañó a NULL"
	escena.free()
	return resultado


func test_lanzadrones_despliega_y_dispara(arbol: SceneTree) -> String:
	var escena: Node2D = _escena_botin(arbol, "lanzadrones")
	var blanco: Enemigo = escena.blanco(Vector2(90, 0))
	var componente: AccionClase = escena.jugador._ataque
	for _vez: int in range(DatosArmasBotin.DRON_MAXIMO + 1):
		await escena.atacar(arbol, Vector2.RIGHT, 2)
	var vivos: int = 0
	for dron: Variant in componente.get(&"drones"):
		vivos += int(is_instance_valid(dron) and not (dron as Node).is_queued_for_deletion())
	await escena.esperar(arbol, 50)
	var perdido: float = escena.perdido(blanco)
	escena.free()
	if vivos != DatosArmasBotin.DRON_MAXIMO:
		return "drones vivos %d (máx. %d)" % [vivos, DatosArmasBotin.DRON_MAXIMO]
	return "" if perdido > float(DatosArmasBotin.ARMAS[&"lanzadrones"]["dano"]) * 2.0 else "los drones no dispararon (%f)" % perdido


## Cargar del todo atraviesa a todos los de la línea y pega más que soltar sin cargar.
func test_riel_carga_y_atraviesa(arbol: SceneTree) -> String:
	var escena: Node2D = _escena_botin(arbol, "riel")
	var jugador: Jugador = escena.jugador
	var cerca: Enemigo = escena.blanco(Vector2(40, 0))
	var lejos: Enemigo = escena.blanco(Vector2(110, 0))
	escena.control.ataque_pulsado = true
	jugador.frente = Vector2.RIGHT
	jugador._ataque.ejecutar(jugador)
	var pasos: int = 0
	while jugador._ataque.get(&"cargando") and pasos < 60:
		jugador._ataque.avanzar(jugador, 0.05)
		pasos += 1
	var lleno: float = escena.perdido(cerca)
	var atraviesa: bool = escena.perdido(lejos) > 0.0
	# Soltar sin cargar: un toque.
	escena.control.ataque_pulsado = false
	var antes: float = escena.perdido(cerca)
	jugador._ataque.ejecutar(jugador)
	jugador._ataque.avanzar(jugador, 0.01)
	var toque: float = escena.perdido(cerca) - antes
	escena.free()
	if not atraviesa or lleno <= 0.0:
		return "el rayo cargado no atravesó (%f, %s)" % [lleno, atraviesa]
	return "" if toque > 0.0 and toque < lleno * 0.6 else "soltar sin cargar debía pegar menos (%f frente a %f)" % [toque, lleno]


## Cada tipo se siente distinto: la escopeta empuja hacia atrás al disparar; el hacha no.
func test_sensacion_por_tipo(arbol: SceneTree) -> String:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, &"escopeta")
	escena.jugador.frente = Vector2.RIGHT
	escena.jugador.atacar_una_vez()
	var empuje: Vector2 = escena.jugador._empuje
	escena.free()
	var otra: Node2D = ESCENARIO.new()
	otra.iniciar(arbol, &"hacha")
	otra.jugador.frente = Vector2.RIGHT
	otra.jugador.atacar_una_vez()
	var sin: Vector2 = otra.jugador._empuje
	otra.free()
	if empuje.x >= 0.0 or not sin.is_zero_approx():
		return "retroceso: escopeta %s, hacha %s" % [str(empuje), str(sin)]
	return ""


# --- Bot ---

func test_bot_recoge_mejor_y_cambia(_arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"script_kiddie", 99)
	var fallos: PackedStringArray = []
	if not Armeria.bot_quiere_arma(_arma("pistola"), &"script_kiddie"):
		fallos.append("con la segunda vacía coge cualquiera")
	Juego.partida["arma_2"] = _arma("laser", "epica", ["eco", "iman"])
	if not ControlBot.quiere_cambiar_arma(&"script_kiddie"):
		fallos.append("no cambia a una épica mejor")
	if Armeria.bot_quiere_arma(_arma("pistola"), &"script_kiddie"):
		fallos.append("coge una común igual a la peor")
	if not Armeria.bot_quiere_arma(_arma("escopeta", "legendaria", ["carga"], "ttl"), &"script_kiddie"):
		fallos.append("no coge una legendaria")
	Juego.partida["arma_2"] = _arma("pistola")
	if ControlBot.quiere_cambiar_arma(&"script_kiddie"):
		fallos.append("cambia a una peor")
	return "; ".join(fallos)
