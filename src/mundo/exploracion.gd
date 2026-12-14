class_name Exploracion
extends RefCounted

## Exploración de una partida (GDD §14.1–14.4): llena cada sala con sus objetos, resuelve las interacciones
## (cofres, bóvedas, terminales, altares, fragmentos, eventos y NPC escondidos), lleva las llaves, el hackeo,
## el minijuego y las peleas extra, y propone al bot la siguiente tarea según su política de ruta.

var partida: Partida
## Premio que queda pendiente hasta vencer la pelea extra en curso (eventos, cofres trampa).
var _premio_pelea: Array = []
var _pelea_activa: bool = false
var _hackeo: Dictionary = {}
var _hackeo_fx: float = 0.0
var _minijuego: Dictionary = {}
var _rng: RandomNumberGenerator


func _init(dueno: Partida) -> void:
	partida = dueno


func rng() -> RandomNumberGenerator:
	if _rng == null:
		_rng = Juego.rng_mundo(int(Juego.partida.get("zona", 1)), int(Juego.partida.get("nodo", 0)) + DatosMapa.FLUJO_SECRETOS)
	return _rng


func _contar(clave: String, cantidad: int = 1) -> void:
	var secretos: Dictionary = Juego.partida.get_or_add("secretos", {})
	secretos[clave] = int(secretos.get(clave, 0)) + cantidad


## Contador por sector (llaves obtenidas, artefactos de fuentes opcionales).
func _por_sector(clave: String) -> int:
	return int(Juego.partida.get(clave, {}).get(str(int(Juego.partida.get("zona", 1))), 0))


func _sumar_sector(clave: String, cantidad: int) -> void:
	var cuentas: Dictionary = Juego.partida.get_or_add(clave, {})
	var zona: String = str(int(Juego.partida.get("zona", 1)))
	cuentas[zona] = int(cuentas.get(zona, 0)) + cantidad


func artefacto_opcional_permitido() -> bool:
	return _por_sector("artefactos_sector") < DatosSecretos.ARTEFACTOS_OPCIONALES_SECTOR


func contar_artefacto_opcional() -> void:
	_sumar_sector("artefactos_sector", 1)


## Élite de una pelea opcional (cofre trampa, eventos): su artefacto cuenta para el mismo tope por sector (B-014);
## pasado el tope da bits como el resto de premios opcionales.
func permiso_artefacto_opcional() -> bool:
	# Sin artefactos por dar: bits de respaldo y no gasta hueco del tope (revisión X3, P3-8; igual que Sucesos).
	if DatosArtefactos.disponibles().is_empty():
		Juego.moneda(&"bits", DatosSecretos.BOVEDA_SIN_ARTEFACTOS_BITS)
		return false
	if not artefacto_opcional_permitido():
		Juego.moneda(&"bits", DatosSecretos.ARTEFACTO_TOPE_BITS)
		return false
	contar_artefacto_opcional()
	return true


## Hay una pelea extra, un hackeo o un minijuego en curso (la sala no se puede guardar todavía).
func ocupada() -> bool:
	return _pelea_activa or not _hackeo.is_empty() or not _minijuego.is_empty()


## Objeto usado en esta sala: queda en el punto de control para no repetirlo al continuar (B-006).
func marcar_usado(objeto: Interactuable) -> void:
	var usados: Array = Juego.partida.get_or_add("usados_sala", [])
	var clave: String = "%d,%d" % [objeto.celda.x, objeto.celda.y]
	if not clave in usados:
		usados.append(clave)


## Mapa del sector revelado (sin niebla): antena, nodo de meta del mapa o comando ls en este sector.
static func revelado() -> bool:
	if Contratos.niebla():
		return false
	return DatosArtefactos.tiene(&"antena") or DatosMeta.bono(&"utilidad_mapa") > 0.0 or int(Juego.partida.get("zona", 1)) in Juego.partida.get("revelado", [])


# --- Llenar la sala ---

func poblar(sala: Sala) -> void:
	_rng = null
	_hackeo.clear()
	_minijuego.clear()
	_premio_pelea.clear()
	_pelea_activa = false
	var azar: RandomNumberGenerator = rng()
	var datos: DatosSala = sala.datos
	var centro: Vector2i = celda_libre(sala, datos.tamano / 2)
	var nodo: Dictionary = sala.nodo_mapa
	if not sala.reanudada:
		Juego.partida["usados_sala"] = []
		Juego.partida["evento_sorpresa"] = {}
		Juego.partida["sorteo_sala"] = {}
	# Lo sorteado al entrar (evento del nodo, NPC de la cámara) se recuerda: al continuar la sala ya resuelta no sale
	# otro distinto aunque los vistos hayan cambiado (revisión X4, P3-5). El azar se gasta igual para no mover lo demás.
	var sorteo: Dictionary = Juego.partida.get_or_add("sorteo_sala", {})
	match sala.tipo:
		&"tesoro":
			_poner_tesoro(sala, centro, nodo.get("cerradura", false), nodo.get("trampa", false))
		&"boveda":
			_poner(sala, &"boveda", centro)
		&"memoria":
			_poner(sala, &"fragmento", centro)
			var npc: StringName = _npc_pendiente(azar)
			var encuentro: String = ""
			if npc != &"" and azar.randf() < DatosSecretos.PROB_NPC_MEMORIA:
				encuentro = String(DatosLore.NPCS[npc]["evento"])
			encuentro = String(sorteo.get_or_add("npc", encuentro))
			if encuentro != "":
				_poner(sala, &"evento", celda_libre(sala, centro + DatosSecretos.DESPLAZAMIENTO_NPC), {"evento": encuentro})
		&"evento":
			var azar_evento: RandomNumberGenerator = Juego.rng_mundo(int(Juego.partida["zona"]), int(nodo.get("id", 0)) + DatosMapa.FLUJO_EVENTO)
			var evento: String = String(sorteo.get_or_add("evento", String(Sucesos.elegir(partida, azar_evento))))
			_poner(sala, &"evento", centro, {"evento": evento})
		&"desafio":
			# Al continuar un desafío ya despejado no se vuelve a preparar (ni oscuridad ni nodo; revisión X3, P3-9).
			if not sala.sin_combate:
				var desafio: Desafio = Desafio.new()
				desafio.regla = nodo.get("regla", &"sin_dano")
				sala.desafio = desafio
				sala.add_child(desafio)
				desafio.preparar(sala)
	if sala.tipo in [&"combate", &"elite", &"desafio"]:
		if datos.tiene_oculta():
			var grieta: Interactuable = _poner(sala, &"grieta", datos.grieta)
			grieta.revelado = revelado()
			grieta.roto.connect(func(objeto: Interactuable) -> void:
				# La grieta rota queda en el punto de control: al continuar sigue rota y no vuelve a contar (P3-3).
				_contar("grietas")
				marcar_usado(objeto)
				partida.marcar_punto_control())
			var contenido: StringName = DatosSecretos.CONTENIDO_OCULTA[azar.randi_range(0, DatosSecretos.CONTENIDO_OCULTA.size() - 1)]
			var extra: Dictionary = {"oculto": true}
			if contenido == &"cofre":
				extra["trampa"] = azar.randf() < DatosSecretos.PROB_TRAMPA_OCULTA
				extra["bits"] = true
				# V2.2: el cofre de la sala oculta guarda un arma rara o épica (se ve antes de abrirlo).
				if not extra["trampa"]:
					extra["arma_fuente"] = "cofre_oculto"
					extra["arma_rareza"] = String(partida.armeria.rareza_cofre(&"cofre_oculto", 1))
			if contenido == &"altar":
				extra["pacto"] = _pacto(azar)
			var objeto: Interactuable = _poner(sala, contenido, datos.secreto(), extra)
			objeto.oculto = true
		if azar.randf() < DatosSecretos.PROB_TERMINAL:
			_poner(sala, &"terminal", celda_libre(sala, centro + DatosSecretos.DESPLAZAMIENTO_TERMINAL))
		if azar.randf() < DatosSecretos.PROB_ALTAR:
			_poner(sala, &"altar", celda_libre(sala, centro + DatosSecretos.DESPLAZAMIENTO_ALTAR), {"pacto": _pacto(azar)})
	# V2.5 (B5): cofre con cerradura de un desvío (MapaSector._completar_cerraduras). Su casilla se recuerda al continuar.
	if nodo.get("cerradura", false) and sala.tipo != &"tesoro":
		var posicion: Array = sorteo.get("cofre_cerradura", [])
		var casilla: Vector2i = celda_libre(sala, centro)
		if posicion.size() == 2:
			casilla = Vector2i(int(posicion[0]), int(posicion[1]))
		sorteo["cofre_cerradura"] = [casilla.x, casilla.y]
		_poner_tesoro(sala, casilla, true, false)
	# El evento sorpresa tras el combate sigue ahí al continuar la sala ya despejada (B-012).
	var sorpresa: Dictionary = Juego.partida.get("evento_sorpresa", {})
	if sala.reanudada and not sorpresa.is_empty():
		_poner(sala, &"evento", Vector2i(int(sorpresa["x"]), int(sorpresa["y"])), {"evento": String(sorpresa["evento"])})
	marcar_usados(sala)
	recolocar_rotulos(sala)


func _poner_tesoro(sala: Sala, celda: Vector2i, cerradura: bool, trampa: bool) -> void:
	var datos: Dictionary = {"cerradura": cerradura, "trampa": trampa}
	if not trampa:
		var fuente: StringName = &"cofre_llave" if cerradura else &"cofre"
		datos["arma_fuente"] = String(fuente)
		datos["arma_rareza"] = String(partida.armeria.rareza_cofre(fuente))
	_poner(sala, &"cofre", celda, datos)


## V2.4: separa los rótulos de todos los interactuables de `sala` respecto a puertas, decoración, paredes y otros rótulos.
static func recolocar_rotulos(sala: Sala) -> void:
	if not is_instance_valid(sala) or sala.datos == null:
		return
	var extras: Array[Rect2] = []
	for obj: Interactuable in sala.interactuables:
		if is_instance_valid(obj) and not obj.oculto and obj._rotulo != null:
			obj.recolocar(extras)
			if obj._rotulo.visible:
				extras.append(RotulosMundo.caja_de(obj._rotulo).grow(2.0))


## Al continuar una partida, lo ya usado en esta sala sigue usado; la grieta rota se abre sin volver a contar.
func marcar_usados(sala: Sala) -> void:
	var usados: Array = Juego.partida.get("usados_sala", [])
	for objeto: Interactuable in sala.interactuables:
		if not "%d,%d" % [objeto.celda.x, objeto.celda.y] in usados:
			continue
		if objeto.tipo == &"grieta":
			if not objeto.roto_ya():
				objeto.romper_sin_aviso()
				sala.abrir_grieta(objeto.celda)
			continue
		objeto.usado = true
		objeto.queue_redraw()


func _pacto(azar: RandomNumberGenerator) -> String:
	var ids: Array = DatosSecretos.PACTOS.keys()
	return String(ids[azar.randi_range(0, ids.size() - 1)])


func _npc_pendiente(azar: RandomNumberGenerator) -> StringName:
	var faltan: Array[StringName] = []
	for npc: StringName in DatosLore.NPCS:
		if not DatosLore.en_hub(partida.historia, npc) and not String(DatosLore.NPCS[npc]["evento"]) in Juego.partida.get("eventos_vistos", []):
			faltan.append(npc)
	return &"" if faltan.is_empty() else faltan[azar.randi_range(0, faltan.size() - 1)]


func _poner(sala: Sala, tipo: StringName, celda: Vector2i, datos: Dictionary = {}) -> Interactuable:
	var objeto: Interactuable = Interactuable.new()
	objeto.tipo = tipo
	objeto.celda = celda
	objeto.datos = datos.duplicate()
	objeto.position = sala.datos.centro(celda)
	sala.agregar_interactuable(objeto)
	return objeto


## Casilla de suelo alcanzable más cercana a `deseada` que no sea puerta, aparición, entrada ni peligro.
## V2-1: tampoco pegada (8 vecinos) a decoración ni muebles, salvo que no quede otra.
static func celda_libre(sala: Sala, deseada: Vector2i) -> Vector2i:
	var datos: DatosSala = sala.datos
	var vistos: PackedByteArray = datos.inundar()
	var mejor: Vector2i = datos.entrada
	var ocupadas: Array[Vector2i] = [datos.entrada, datos.reserva]
	ocupadas.append_array(datos.puertas)
	ocupadas.append_array(datos.apariciones)
	for objeto: Interactuable in sala.interactuables:
		ocupadas.append(objeto.celda)
	var accesos: Array[Vector2i] = [datos.entrada, datos.reserva]
	accesos.append_array(datos.puertas)
	var cerca: PackedByteArray = datos.cerca_de_objetos()
	# Primera pasada: fuera de la reserva de rótulos y lejos de objetos; si no hay hueco, acepta sin holgura.
	for nivel: int in range(3):
		var distancia: int = 1 << 30
		for y: int in range(1, datos.tamano.y - 1):
			for x: int in range(1, datos.tamano.x - 1):
				var punto: Vector2i = Vector2i(x, y)
				var indice: int = y * datos.tamano.x + x
				if vistos.is_empty() or vistos[indice] == 0 or datos.rejilla[indice] != DatosSala.Tile.SUELO or punto in ocupadas:
					continue
				if nivel < 2 and cerca[indice] == 1:
					continue
				if nivel == 0 and _cerca_de_accesos(punto, accesos):
					continue
				var actual: int = (punto - deseada).length_squared()
				if actual < distancia:
					distancia = actual
					mejor = punto
		if distancia < 1 << 30:
			break
	return mejor


static func _cerca_de_accesos(punto: Vector2i, accesos: Array[Vector2i]) -> bool:
	for acceso: Vector2i in accesos:
		if acceso.x >= 0 and absi(acceso.x - punto.x) <= DatosZonas.PUERTA_MARGEN_ROTULO and absi(acceso.y - punto.y) <= DatosZonas.PUERTA_MARGEN_ROTULO:
			return true
	return false


# --- Llaves ---

## Suma (o resta) llaves y devuelve cuántas cambiaron. Las ganadas respetan el tope en mano y el de llaves por sector
## (salvo las de `DatosSecretos.LLAVES_FUERA_DE_CUPO`, que aun así cuentan para él). `fuente`: solo para el informe del bot.
func sumar_llaves(cantidad: int, fuente: String = "") -> int:
	var antes: int = int(Juego.partida.get("llaves", 0))
	if cantidad > 0:
		cantidad = mini(cantidad, cupo_llaves(not fuente in DatosSecretos.LLAVES_FUERA_DE_CUPO))
		if cantidad <= 0:
			return 0
		_sumar_sector("llaves_sector", cantidad)
	# Un guardado anterior puede traer más llaves que LLAVES_MAX: se conservan y gastar quita solo la pedida.
	Juego.partida["llaves"] = maxi(antes + cantidad, 0)
	anotar_llaves("fuentes", fuente, int(Juego.partida["llaves"]) - antes)
	return int(Juego.partida["llaves"]) - antes


## Llaves que caben ahora: hasta LLAVES_MAX en mano y (con `por_sector`) hasta LLAVES_SECTOR conseguidas en el sector.
static func cupo_llaves(por_sector: bool = true) -> int:
	var en_mano: int = int(Juego.partida.get("llaves", 0))
	var obtenidas: int = int(Juego.partida.get("llaves_sector", {}).get(str(int(Juego.partida.get("zona", 1))), 0))
	var cupo: int = DatosSecretos.LLAVES_MAX - en_mano
	if por_sector:
		cupo = mini(cupo, DatosSecretos.LLAVES_SECTOR - obtenidas)
	return maxi(0, cupo)


## Gasta una llave (o el pase de sudo). Devuelve false si no hay con qué abrir.
func gastar_llave(cerradura: String = "") -> bool:
	if Juego.partida.get("sudo", false):
		Juego.partida["sudo"] = false
		anotar_llaves("sudo", cerradura)
		return true
	return _gastar_llave_fisica(cerradura)


func _gastar_llave_fisica(cerradura: String) -> bool:
	if int(Juego.partida.get("llaves", 0)) <= 0:
		return false
	sumar_llaves(-1)
	anotar_llaves("gastadas", cerradura)
	return true


func puede_abrir() -> bool:
	return Juego.partida.get("sudo", false) or int(Juego.partida.get("llaves", 0)) > 0


## Solo telemetría del bot. «Encontradas» cuenta las cerraduras de la ruta elegida.
var informe_llaves: Dictionary = {}


func anotar_llaves(grupo: String = "", id: String = "", cantidad: int = 1) -> void:
	if not partida.bot or partida.modo.arcade():
		return
	var saldo: int = int(Juego.partida["llaves"])
	var fila: Dictionary = informe_llaves.get_or_add(str(Juego.partida["zona"]), {
		"inicio": saldo - cantidad if grupo == "fuentes" else saldo,
		"sobrantes": saldo, "fuentes": {}, "gastadas": {},
		"generadas": {}, "encontradas": {}, "sudo": {}, "alternativas": {},
	})
	fila["sobrantes"] = int(Juego.partida["llaves"])
	if not id.is_empty() and cantidad > 0:
		var total: Dictionary = fila[grupo]
		total[id] = int(total.get(id, 0)) + cantidad


func anotar_mapa_llaves(mapa: Dictionary, nodo: Dictionary) -> void:
	if not partida.bot or partida.modo.arcade():
		return
	var zona: String = str(Juego.partida["zona"])
	anotar_llaves()
	var generadas: Dictionary = informe_llaves[zona]["generadas"]
	if generadas.is_empty():
		generadas["cofre"] = 0
		generadas["boveda"] = 0
		for candidato: Dictionary in mapa["nodos"].values():
			if candidato["tipo"] == &"boveda":
				generadas["boveda"] += 1
			elif candidato["cerradura"]:
				generadas["cofre"] += 1
	if nodo.get("tipo") == &"boveda":
		anotar_llaves("encontradas", "boveda")
	elif nodo.get("cerradura", false):
		anotar_llaves("encontradas", "cofre")


# --- Interacciones ---

## Objeto con el que se puede interactuar ahora cerca de `pos` (null si ninguno).
func cercano(pos: Vector2) -> Interactuable:
	if not is_instance_valid(partida.sala):
		return null
	var mejor: Interactuable = null
	var distancia: float = DatosSecretos.RADIO_USO
	for objeto: Interactuable in partida.sala.interactuables:
		if not is_instance_valid(objeto) or objeto.usado or objeto.tipo in [&"grieta", &"baldosa", &"nodo"]:
			continue
		# V2.5: arma recién soltada en un intercambio (Armeria.dejar_en_suelo): aún no se recoge.
		if objeto.tipo == &"arma" and float(objeto.datos.get("recogible_desde", 0.0)) > partida.sala.tiempo:
			continue
		var actual: float = pos.distance_to(objeto.global_position)
		if actual <= distancia:
			mejor = objeto
			distancia = actual
	return mejor


func interactuar(objeto: Interactuable) -> bool:
	if not is_instance_valid(objeto) or objeto.usado:
		return false
	if objeto.tiene_cerradura():
		return _preguntar_cerradura(objeto)
	return _usar_objeto(objeto)


func _usar_objeto(objeto: Interactuable) -> bool:
	var hecho: bool = _interactuar(objeto)
	if objeto.usado:
		marcar_usado(objeto)
		# Consumo, coste y premio van juntos al guardado en cuanto la sala quede estable (B-011).
		partida.marcar_punto_control()
	return hecho


## V2.5 (B5): cofre con cerradura o bóveda. Con pantalla pregunta cómo abrirla (llave, sudo, forzar con bits, romper con
## vida máxima o dejarla); sin ella (bot, pruebas) usa la llave y, si no tiene, el sudo (lo más flexible se guarda);
## el bot que explora fuerza si le sobran bits.
func _preguntar_cerradura(objeto: Interactuable) -> bool:
	if not partida.decision_manual or partida.bot:
		if puede_abrir():
			return _resolver_cerradura(&"llave" if int(Juego.partida.get("llaves", 0)) > 0 else &"sudo", objeto)
		if partida.bot and partida.ruta == &"explorar" and _bot_puede_forzar():
			return _resolver_cerradura(&"forzar", objeto)
		objeto.animar_uso(&"cofre_cerrado", true)
		partida.avisar([{"quien": &"sistema", "texto": "BOVEDA_CERRADA" if objeto.tipo == &"boveda" else "COFRE_CERRADO"}])
		return false
	var opciones: Array[Dictionary] = [
		{"id": &"llave", "texto": "CERRADURA_LLAVE", "args": [int(Juego.partida.get("llaves", 0))]},
		{"id": &"forzar", "texto": "CERRADURA_FORZAR", "args": [DatosSecretos.FORZAR_BITS]},
		{"id": &"romper", "texto": "CERRADURA_ROMPER", "args": [roundi(DatosSecretos.ROMPER_VIDA_MAX * 100.0)]},
		{"id": &"salir", "texto": "CERRADURA_SALIR"},
	]
	if int(Juego.partida.get("llaves", 0)) <= 0:
		opciones[0]["bloqueo"] = "BLOQ_LLAVES"
	if int(Juego.partida.get("bits", 0)) < DatosSecretos.FORZAR_BITS:
		opciones[1]["bloqueo"] = "CERRADURA_SIN_BITS"
	if Juego.partida.get("sudo", false):
		opciones.push_front({"id": &"sudo", "texto": "CERRADURA_SUDO"})
	partida.preguntar([{"quien": &"sistema", "texto": "CERRADURA_BOVEDA" if objeto.tipo == &"boveda" else "CERRADURA_COFRE",
		"opciones": opciones}], _resolver_cerradura.bind(objeto), &"salir")
	return true


## Abre la cerradura de `objeto` con `metodo` (llave, sudo, forzar o romper) y lo usa. False si no se puede pagar.
func _resolver_cerradura(metodo: StringName, objeto: Interactuable) -> bool:
	if not is_instance_valid(objeto) or objeto.usado:
		return false
	var cerradura: String = String(objeto.tipo)
	match metodo:
		&"llave":
			if not _gastar_llave_fisica(cerradura):
				return false
		&"sudo":
			if not Juego.partida.get("sudo", false):
				return false
			gastar_llave(cerradura)
		&"forzar":
			if int(Juego.partida.get("bits", 0)) < DatosSecretos.FORZAR_BITS:
				return false
			Juego.moneda(&"bits", -DatosSecretos.FORZAR_BITS)
			anotar_llaves("alternativas", "forzar")
		&"romper":
			Sucesos.aplicar_uno({"t": "vida_max", "n": -DatosSecretos.ROMPER_VIDA_MAX, "relativa": true}, partida, partida.azar_premios)
			anotar_llaves("alternativas", "romper")
		_:
			return false
	return _usar_objeto(objeto)


static func _bot_puede_forzar() -> bool:
	# Conserva al menos los bits de una curación al abrir sin llave.
	return int(Juego.partida["bits"]) >= DatosSecretos.FORZAR_BITS + int(DatosZonas.PRECIOS[&"curar"])


func _interactuar(objeto: Interactuable) -> bool:
	match objeto.tipo:
		&"cofre": return abrir_cofre(objeto)
		&"boveda": return abrir_boveda(objeto)
		&"terminal": return abrir_terminal(objeto)
		&"altar": return abrir_altar(objeto)
		&"fragmento":
			objeto.usado = true
			marcar_usado(objeto)
			objeto.animar_uso(&"recoger_fragmento")
			dar_fragmento()
			return true
		&"llave":
			if sumar_llaves(1, "oculta") == 0:
				Eventos.publicar_aviso("LLAVE_SIN_CUPO")
				return false
			objeto.usado = true
			objeto.animar_uso(&"recoger_llave")
			partida.avisar([{"quien": &"sistema", "texto": "LLAVE_RECOGIDA"}])
			return true
		&"evento":
			objeto.usado = true
			marcar_usado(objeto)
			objeto.animar_uso(&"evento_abrir")
			abrir_evento(StringName(objeto.datos["evento"]))
			return true
		&"arma":
			return partida.armeria.recoger(objeto)
		&"comerciante":
			return partida.armeria.hablar_comerciante(objeto)
	return false


func abrir_cofre(cofre: Interactuable) -> bool:
	cofre.usado = true
	cofre.queue_redraw()
	_contar("cofres")
	if cofre.datos.get("trampa", false):
		_contar("trampas")
		cofre.animar_uso(&"cofre_trampa")
		var oleada: Array[StringName] = [DatosSecretos.TRAMPA_ENEMIGO]
		pelea([oleada], 1, [{"t": "artefacto"}, {"t": "bits", "n": DatosSecretos.TRAMPA_BITS}])
		partida.avisar([{"quien": &"sistema", "texto": "COFRE_TRAMPA"}])
		return true
	cofre.animar_uso(&"cofre_abrir")
	if cofre.datos.has("arma_rareza") and cofre.is_inside_tree():
		Efectos.disparar(&"cofre_arma_abrir", cofre.get_parent(), cofre.global_position, Vector2.UP)
	var premio: Array = [{"t": "bits", "n": DatosSecretos.COFRE_BITS}]
	if cofre.datos.get("cerradura", false):
		premio = [{"t": "artefacto"}, {"t": "bits", "n": DatosSecretos.COFRE_CERRADO_BITS}]
	elif not cofre.datos.get("bits", false):
		premio.append({"t": "exploit"})
	Sucesos.aplicar(premio, partida, partida.azar_premios)
	partida.armeria.tras_cofre(cofre)
	return true


func abrir_boveda(boveda: Interactuable) -> bool:
	boveda.usado = true
	_contar("bovedas")
	boveda.animar_uso(&"boveda_abrir")
	var disponibles: Array[StringName] = DatosArtefactos.disponibles()
	if not artefacto_opcional_permitido():
		Juego.moneda(&"bits", DatosSecretos.ARTEFACTO_TOPE_BITS)
		return true
	var opciones: Array[Dictionary] = []
	while opciones.size() < DatosSecretos.BOVEDA_OPCIONES and not disponibles.is_empty():
		var id: StringName = disponibles.pop_at(rng().randi_range(0, disponibles.size() - 1))
		opciones.append({"id": id, "texto": String(id).to_upper()})
	if opciones.is_empty():
		Juego.moneda(&"bits", DatosSecretos.BOVEDA_SIN_ARTEFACTOS_BITS)
		return true
	var pasos: Array[Dictionary] = [{"quien": &"sistema", "texto": "BOVEDA_ABIERTA"}, {"opciones": opciones}]
	partida.preguntar(pasos, func(elegido: StringName) -> void:
		if elegido == &"":
			elegido = opciones[0]["id"]
		contar_artefacto_opcional()
		partida._artefacto(elegido), opciones[0]["id"])
	partida.armeria.soltar(&"boveda", boveda.global_position)
	return true


func abrir_altar(altar: Interactuable) -> bool:
	var id: StringName = StringName(altar.datos.get("pacto", "furia"))
	var pasos: Array[Dictionary] = [
		{"quien": &"sistema", "texto": "ALTAR_INTRO"},
		{"quien": &"sistema", "texto": "PACTO_" + String(id).to_upper()},
		{"opciones": [{"id": &"aceptar", "texto": "ALTAR_ACEPTAR"}, {"id": &"rechazar", "texto": "ALTAR_RECHAZAR"}]},
	]
	var automatica: StringName = &"rechazar"
	match partida.ruta:
		&"explorar": automatica = &"aceptar"
		&"azar": automatica = [&"aceptar", &"rechazar"][partida.rng_bot().randi_range(0, 1)]
	altar.usado = true
	altar.animar_uso(&"evento_abrir")
	partida.preguntar(pasos, func(elegido: StringName) -> void:
		if elegido == &"aceptar":
			aceptar_pacto(id)
		else:
			altar.animar_uso(&"altar_rechazar"), automatica)
	return true


func aceptar_pacto(id: StringName) -> void:
	var pacto: Dictionary = DatosSecretos.PACTOS[id]
	_contar("altares")
	Juego.partida.get_or_add("pactos_aceptados", []).append(String(id))
	Sucesos.aplicar(pacto["poder"], partida, partida.azar_premios)
	Sucesos.aplicar(pacto["maldicion"], partida, partida.azar_premios)
	if is_instance_valid(partida.sala) and is_instance_valid(partida.sala.jugador):
		Efectos.disparar(&"altar_aceptar", partida.sala, partida.sala.jugador.global_position, Vector2.UP, partida.sala.jugador.figura)
	else:
		Sonido.sfx(&"glitch")


# --- Terminales ---

func abrir_terminal(terminal: Interactuable) -> bool:
	var comandos: Array[StringName] = DatosSecretos.COMANDOS.duplicate()
	var opciones: Array[Dictionary] = []
	while opciones.size() < DatosSecretos.TERMINAL_OPCIONES:
		var id: StringName = comandos.pop_at(rng().randi_range(0, comandos.size() - 1))
		opciones.append({"id": id, "texto": "CMD_" + String(id).to_upper()})
	var pasos: Array[Dictionary] = [{"quien": &"terminal", "texto": "TERMINAL_INTRO"}, {"opciones": opciones}]
	var automatica: StringName = opciones[0]["id"]
	if partida.ruta == &"azar":
		automatica = opciones[partida.rng_bot().randi_range(0, opciones.size() - 1)]["id"]
	else:
		# El bot explorador prefiere el comando que aún no usó.
		var usados: Array = Juego.partida.get("comandos", [])
		for opcion: Dictionary in opciones:
			if not String(opcion["id"]) in usados:
				automatica = opcion["id"]
				break
	terminal.usado = true
	terminal.animar_uso(&"terminal_abrir")
	partida.preguntar(pasos, func(elegido: StringName) -> void:
		if elegido == &"":
			elegido = automatica
		empezar_hackeo(terminal, elegido), automatica)
	return true


## Mini-hackeo de 6 s: hay que quedarse junto a la terminal mientras llegan 1–2 oleadas extra.
func empezar_hackeo(terminal: Interactuable, comando: StringName) -> void:
	_contar("terminales")
	_hackeo = {"terminal": terminal, "comando": comando, "progreso": 0.0}
	var sala: Sala = partida.sala
	var olas: Array[Array] = GeneradorOleadas.generar(&"combate", int(Juego.partida["zona"]), int(Juego.partida["sala"]), rng())
	var cantidad: int = rng().randi_range(DatosSecretos.HACKEO_OLEADAS_MIN, DatosSecretos.HACKEO_OLEADAS_MAX)
	var extra: Array[Array] = []
	for mezcla: Array in olas.slice(0, cantidad):
		var mitad: Array = mezcla.slice(0, maxi(1, ceili(mezcla.size() * DatosSecretos.HACKEO_PRESUPUESTO)))
		extra.append(mitad)
	sala.reabrir(extra)


func hackeo_activo() -> bool:
	return not _hackeo.is_empty()


func progreso_hackeo() -> float:
	return float(_hackeo.get("progreso", 0.0)) / DatosSecretos.HACKEO_DURACION


func ejecutar_comando(comando: StringName) -> void:
	var usados: Array = Juego.partida.get_or_add("comandos", [])
	if not String(comando) in usados:
		usados.append(String(comando))
	match comando:
		&"ls":
			var zonas: Array = Juego.partida.get_or_add("revelado", [])
			if not int(Juego.partida["zona"]) in zonas:
				zonas.append(int(Juego.partida["zona"]))
			for objeto: Interactuable in partida.sala.interactuables:
				objeto.revelado = true
				objeto.queue_redraw()
		&"sudo":
			Juego.partida["sudo"] = true
		&"rm":
			var tipos: Array = DatosZonas.PESOS[int(Juego.partida["zona"]) - 1].keys()
			Juego.partida["rm_tipo"] = String(tipos[rng().randi_range(0, tipos.size() - 1)])
		&"cat":
			dar_fragmento()
		&"make":
			Sucesos.aplicar_uno({"t": "exploit_mas"}, partida, partida.azar_premios)
	if is_instance_valid(partida.sala) and is_instance_valid(partida.sala.jugador):
		var fx_cmd: StringName = StringName("cmd_" + String(comando))
		Efectos.disparar(fx_cmd if DatosArte.CATALOGO_EFECTOS.has(fx_cmd) else &"terminal_abrir", partida.sala, partida.sala.jugador.global_position, Vector2.UP, partida.sala.jugador.figura)
	partida.avisar([{"quien": &"terminal", "texto": "CMD_" + String(comando).to_upper() + "_HECHO"}])


# --- Lore y NPC ---

## Da un fragmento de lore nuevo. `silencioso` (jefes) solo muestra un cartel en vez del diálogo.
func dar_fragmento(silencioso: bool = false) -> StringName:
	var id: StringName = DatosLore.siguiente(partida.historia, rng())
	if id == &"":
		Juego.moneda(&"datos", DatosSecretos.FRAGMENTO_REPETIDO_DATOS)
		if not silencioso:
			partida.avisar([{"quien": &"archivo", "texto": "LORE_COMPLETO"}])
		return id
	_contar("fragmentos")
	var serie: StringName = DatosLore.obtener(partida.historia, id)
	var pasos: Array[Dictionary] = [{"quien": &"archivo", "texto": "SERIE_" + String(DatosLore.serie_de(id)).to_upper()}, {"quien": &"archivo", "texto": DatosLore.clave(id)}]
	if serie != &"":
		Juego.moneda(&"datos", DatosSecretos.SERIE_COMPLETA_DATOS)
		pasos.append({"quien": &"archivo", "texto": "SERIE_COMPLETA"})
	partida.guardar_historia()
	if is_instance_valid(partida.sala) and is_instance_valid(partida.sala.jugador):
		Efectos.disparar(&"recoger_fragmento", partida.sala, partida.sala.jugador.global_position)
		if serie != &"":
			Efectos.disparar(&"sinergia_activar", partida.sala, partida.sala.jugador.global_position, Vector2.UP, partida.sala.jugador.figura)
	else:
		Sonido.sfx(&"recoger_datos")
	if silencioso:
		Eventos.publicar_aviso("FRAGMENTO_NUEVO")
	else:
		partida.avisar(pasos)
	return id


func encontrar_npc(npc: StringName) -> bool:
	_contar("npcs")
	var mudanza: bool = DatosLore.encontrar(partida.historia, npc)
	partida.guardar_historia()
	if mudanza and is_instance_valid(partida.sala) and is_instance_valid(partida.sala.jugador):
		Efectos.disparar(&"hub_zona_nueva", partida.sala, partida.sala.jugador.global_position)
	return mudanza


# --- Eventos ---

func abrir_evento(id: StringName) -> void:
	_contar("eventos")
	var pasos: Array[Dictionary] = Sucesos.pasos(id, partida)
	partida.preguntar(pasos, func(elegido: StringName) -> void:
		if elegido == &"":
			elegido = Sucesos.opcion_bot(id, partida)
		var respuesta: Array[Dictionary] = Sucesos.resolver(id, elegido, partida, partida.azar_premios)
		partida.avisar(respuesta), Sucesos.opcion_bot(id, partida))


# --- Peleas extra y minijuego ---

## Cierra la sala con oleadas extra; al despejarla se entrega `premio`.
func pelea(oleadas: Array[Array], elites: int, premio: Array) -> void:
	_premio_pelea = premio.duplicate(true)
	_pelea_activa = true
	partida.sala.reabrir(oleadas, elites)


## Llamado al despejarse la sala. Devuelve true si era el final de una pelea extra (ya premiada).
func cerrar_pelea() -> bool:
	if not _pelea_activa:
		return false
	_pelea_activa = false
	var premio: Array = _premio_pelea
	_premio_pelea = []
	Sucesos.aplicar(premio, partida, partida.azar_premios)
	return true


func minijuego(premio: Array) -> void:
	var sala: Sala = partida.sala
	var baldosas: Array[Interactuable] = []
	var centro: Vector2i = sala.datos.tamano / 2
	for orden: int in range(DatosEventos.MINIJUEGO_BALDOSAS):
		var angulo: float = TAU * orden / DatosEventos.MINIJUEGO_BALDOSAS + rng().randf_range(-DatosEventos.MINIJUEGO_DESORDEN, DatosEventos.MINIJUEGO_DESORDEN)
		var deseada: Vector2i = centro + Vector2i(roundi(cos(angulo) * DatosEventos.MINIJUEGO_RADIOS.x), roundi(sin(angulo) * DatosEventos.MINIJUEGO_RADIOS.y))
		baldosas.append(_poner(sala, &"baldosa", celda_libre(sala, deseada), {"orden": orden}))
	_minijuego = {"baldosas": baldosas, "siguiente": 0, "tiempo": DatosEventos.MINIJUEGO_TIEMPO, "premio": premio.duplicate(true)}


func minijuego_activo() -> bool:
	return not _minijuego.is_empty()


func siguiente_baldosa() -> Interactuable:
	if _minijuego.is_empty():
		return null
	return _minijuego["baldosas"][int(_minijuego["siguiente"])]


func _terminar_minijuego(exito: bool) -> void:
	for baldosa: Interactuable in _minijuego["baldosas"]:
		if is_instance_valid(baldosa):
			baldosa.usado = true
			baldosa.hide()
	var premio: Array = _minijuego["premio"]
	_minijuego.clear()
	Juego.partida.get_or_add("minijuegos", []).append(exito)
	if exito:
		Sucesos.aplicar(premio, partida, partida.azar_premios)
	if is_instance_valid(partida.sala) and is_instance_valid(partida.sala.jugador):
		Efectos.disparar(&"minijuego_exito" if exito else &"minijuego_fallo", partida.sala, partida.sala.jugador.global_position, Vector2.UP, partida.sala.jugador.figura)
	partida.avisar([{"quien": &"luci", "texto": "EVT_HUEVO_BIEN" if exito else "EVT_HUEVO_MAL"}])


## Avanza el hackeo y el minijuego (cada fotograma de física de la partida).
func avanzar(delta: float) -> void:
	if not is_instance_valid(partida.sala) or not is_instance_valid(partida.sala.jugador):
		return
	var pos: Vector2 = partida.sala.jugador.global_position
	if not _hackeo.is_empty():
		var terminal: Interactuable = _hackeo["terminal"]
		if pos.distance_to(terminal.global_position) <= DatosSecretos.RADIO_USO * DatosSecretos.HACKEO_RADIO_FACTOR:
			_hackeo["progreso"] = float(_hackeo["progreso"]) + delta
			_hackeo_fx -= delta
			if _hackeo_fx <= 0.0:
				_hackeo_fx = 0.65
				terminal.animar_uso(&"terminal_pulso")
		if float(_hackeo["progreso"]) >= DatosSecretos.HACKEO_DURACION:
			var comando: StringName = _hackeo["comando"]
			_hackeo.clear()
			_hackeo_fx = 0.0
			ejecutar_comando(comando)
	if not _minijuego.is_empty():
		_minijuego["tiempo"] = float(_minijuego["tiempo"]) - delta
		var baldosa: Interactuable = siguiente_baldosa()
		if pos.distance_to(baldosa.global_position) <= DatosSala.TILE * DatosEventos.MINIJUEGO_PISAR:
			baldosa.datos["pisada"] = true
			baldosa.queue_redraw()
			baldosa.animar_uso(&"baldosa_pisar")
			_minijuego["siguiente"] = int(_minijuego["siguiente"]) + 1
			if int(_minijuego["siguiente"]) >= _minijuego["baldosas"].size():
				_terminar_minijuego(true)
				return
		if float(_minijuego["tiempo"]) <= 0.0:
			_terminar_minijuego(false)


# --- Entrar, despejar y salir de salas ---

## Tras entrar en una sala nueva (no al reanudar): el temporizador del cron job llega al jefe.
func al_entrar(sala: Sala) -> void:
	var cron: Dictionary = Juego.partida.get("cron", {})
	if sala.tipo == &"jefe" and not cron.is_empty() and int(cron.get("zona", 0)) == int(Juego.partida["zona"]):
		var a_tiempo: bool = int(cron["salas"]) <= int(cron["limite"])
		Juego.partida.get_or_add("crones", []).append(a_tiempo)
		Juego.partida["cron"] = {}
		if a_tiempo:
			Sucesos.aplicar(DatosEventos.CRON_PREMIO, partida, partida.azar_premios)


## Primera vez que se despeja la sala: desafío y evento sorpresa tras un combate.
func al_despejar(sala: Sala) -> void:
	if sala.desafio != null:
		var cumplido: bool = sala.desafio.cumplido()
		Juego.partida.get_or_add("desafios", []).append({"regla": String(sala.desafio.regla), "cumplido": cumplido})
		# Premio doble: oferta de exploit raro o mejor y datos. Fallar: nada extra.
		if cumplido:
			# V2.2: cumplir un desafío suelta un arma rara o épica (DatosRarezasArma.FUENTES).
			if is_instance_valid(sala.jugador):
				partida.armeria.soltar(&"desafio", sala.jugador.global_position)
			Juego.moneda(&"datos", DatosSecretos.DESAFIO_DATOS)
			partida.ofrecer_minimo(DatosSecretos.DESAFIO_RAREZA_MINIMA)
		if is_instance_valid(sala.jugador) and (cumplido or not sala.desafio.fallado):
			Efectos.disparar(&"desafio_cumplido" if cumplido else &"desafio_fallado", sala, sala.jugador.global_position, Vector2.UP, sala.jugador.figura)
		partida.avisar([{"quien": &"sistema", "texto": "DESAFIO_CUMPLIDO" if cumplido else "DESAFIO_FALLADO"}])
	if sala.tipo == &"combate" and rng().randf() < DatosSecretos.PROB_EVENTO_COMBATE:
		var sorteo: RandomNumberGenerator = Juego.rng_mundo(int(Juego.partida["zona"]), int(Juego.partida.get("nodo", 0)) + DatosMapa.FLUJO_EVENTO)
		var evento: StringName = Sucesos.elegir(partida, sorteo)
		var celda: Vector2i = celda_libre(sala, sala.datos.tamano / 2)
		_poner(sala, &"evento", celda, {"evento": evento})
		# Identidad del evento en el nodo: al continuar es el mismo y, si ya se usó, sigue usado (B-012).
		Juego.partida["evento_sorpresa"] = {"evento": String(evento), "x": celda.x, "y": celda.y}


## Al salir de una sala por una puerta: escolta, efectos temporales, atajo y cron.
func al_salir(nodo: Dictionary) -> void:
	if int(Juego.partida.get("efectos", {}).get("escolta", 0)) == 1 and Modificadores.activo_en_sala(&"escolta"):
		Juego.partida.get_or_add("escoltas", []).append(true)
		Sucesos.aplicar(DatosEventos.ESCOLTA_PREMIO, partida, partida.azar_premios)
	Modificadores.avanzar_sala()
	if nodo.get("tipo", &"") == &"atajo":
		Modificadores.agregar_temporal(DatosMapa.ATAJO_ESTADO, DatosMapa.ATAJO_SALAS)
	var cron: Dictionary = Juego.partida.get("cron", {})
	if not cron.is_empty():
		cron["salas"] = int(cron["salas"]) + 1


# --- Bot ---

## Quiere el bot este objeto según su política de ruta (corta: nada; explorar: todo; azar: la mitad).
func bot_quiere(objeto: Interactuable) -> bool:
	if objeto.usado or not is_instance_valid(objeto):
		return false
	# V2-3: las armas del suelo y el comerciante (una visita) los quiere siempre.
	if objeto.tipo == &"arma":
		return true
	if objeto.tipo == &"comerciante":
		return int(objeto.datos.get("visitas", 0)) == 0
	match partida.ruta:
		&"explorar":
			return true
		&"azar":
			if objeto.bot_decidido < 0:
				objeto.bot_decidido = partida.rng_bot().randi_range(0, 1)
			return objeto.bot_decidido == 1
	return false


## Siguiente tarea del bot en la sala despejada: {"pos", "accion" (usar/atacar/ir), "objeto"}; vacío si nada.
func tarea_bot() -> Dictionary:
	var sala: Sala = partida.sala
	if not _minijuego.is_empty():
		var baldosa: Interactuable = siguiente_baldosa()
		return {"pos": baldosa.global_position, "accion": &"ir", "objeto": baldosa}
	if not _hackeo.is_empty():
		return {"pos": (_hackeo["terminal"] as Interactuable).global_position, "accion": &"ir", "objeto": _hackeo["terminal"]}
	var grieta_rota: bool = not sala.datos.tiene_oculta()
	for objeto: Interactuable in sala.interactuables:
		if objeto.tipo == &"grieta" and objeto.roto_ya():
			grieta_rota = true
	for objeto: Interactuable in sala.interactuables:
		if not is_instance_valid(objeto) or not bot_quiere(objeto):
			continue
		if objeto.tiene_cerradura() and not puede_abrir() and not (partida.ruta == &"explorar" and _bot_puede_forzar()):
			continue
		match objeto.tipo:
			&"grieta":
				return {"pos": sala.datos.centro(sala.datos.frente_grieta()), "accion": &"atacar", "objeto": objeto}
			&"baldosa", &"nodo":
				continue
			&"llave":
				if cupo_llaves() <= 0:
					continue
		if objeto.oculto and not grieta_rota:
			continue
		if objeto.tipo != &"grieta":
			return {"pos": objeto.global_position, "accion": &"usar", "objeto": objeto}
	return {}
