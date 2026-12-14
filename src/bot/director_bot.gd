class_name DirectorBot
extends Node

class Registro extends Logger:
	var _errores: Array[String] = []
	var _mutex: Mutex = Mutex.new()

	func _log_error(_funcion: String, archivo: String, linea: int, codigo: String, detalle: String, _notificar: bool, tipo: int, _trazas: Array[ScriptBacktrace]) -> void:
		if tipo == Logger.ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_errores.append("%s:%d %s %s" % [archivo, linea, codigo, detalle])
		_mutex.unlock()

	func errores() -> Array[String]:
		_mutex.lock()
		var copia: Array[String] = _errores.duplicate()
		_mutex.unlock()
		return copia


var argumentos: PackedStringArray
var _flujo: Partida
var _sala: Sala
var _sin_progreso: float = 0.0
var _progreso: float = -1.0
var _registro: Registro = Registro.new()
var _partidas: Array[Dictionary] = []
var _atascadas: Array[Dictionary] = []
var _clases: Array[StringName] = []
var _cantidad: int = 1
var _semilla: int = 1
var _habilidad: float = DatosPrototipo.BOT_HABILIDAD
var _inmortal: bool = false
var _revivir: bool = false
var _revivir_pendiente: bool = false
var _enfrentados: Dictionary = {}
var _ruta: String = "res://logs/bot.json"
var _ruta_explicita: bool = false
var _terminando: bool = false
## Política de decisiones por partida (rota si hay varias): empatia, control o azar.
var _politicas: Array[StringName] = [&"empatia"]
## Política de ruta por el mapa del sector: corta, explorar o azar.
var _ruta_mapa: StringName = &"corta"
## Arma y habilidad (GDD §14.6): un id, "rotar" (las tres de la clase por turnos) o vacío (al azar entre las desbloqueadas).
var _arma: String = ""
var _habilidad_clase: String = ""
var _todo_desbloqueado: bool = false
var _contratos: int = 0
var _sectores: int = DatosZonas.ESCALA.size()
## Fase 7B (simulador de balance): árbol de PARCHE de cada partida (vacío = el del guardado; nada, mitad, completo
## o progresivo: empieza vacío y tras cada partida compra lo que pueda con los datos ganados).
var _meta: String = ""
## Contratos fijos por partida (rotan): `--contrato=a,b` (uno por partida) en vez de `--contratos=N` al azar.
var _contratos_fijos: Array[StringName] = []
## V2-3 (`--armas_rareza=legendaria|azar`): fuerza el arma inicial para recorrer contenido. legendaria: cada partida
## empieza con un efecto legendario (rotan los 6), un módulo que rota y un consumible que rota, y a mitad de sector
## cambia de módulo (así 6 partidas pasan por los 10 módulos); azar: rareza y módulos al azar (determinista por semilla).
var _armas_rareza: String = ""
## V2-4 (`--skin=<id>|rotar`): skin de NULL en cada partida (para recorrerlas en las capturas y en el informe).
var _skin: String = ""
var _modulo_cambiado: bool = false
## `--aprende`: el bot esquiva mejor los patrones de un jefe cuantas más veces lo ha enfrentado (jefes aprendibles).
var _aprende: bool = false
var _experiencia: Dictionary = {}
## Registro por sala de la partida en curso (tipo, tiempo, tiempo de combate y daño recibido).
var _salas: Array[Dictionary] = []
var _sala_anotada: bool = true
var _tiempo_combate: float = -1.0
## Etiquetas del último golpe que recibió el jugador (causa de muerte con el patrón del jefe).
var _ultimo_golpe: Array = []
## Modo progresivo: datos de cada partida y en qué partida quedó completo el árbol.
var _progreso_meta: Array[Dictionary] = []
## V2-5: modo Arcade (`--modo=infinito|sprint`) y corte del Infinito (`--oleadas=N`: se da por completado).
var _modo: StringName = DatosArcade.HISTORIA
var _oleadas: int = 0
## V2.1 (`--codigo=juanjose`): cada partida va por el camino real del código secreto (modo prueba: todo desbloqueado y al máximo).
var _codigo: String = ""
## V2.2 (`--codigo_vivo=S`, `--codigo_fuera=S`): enciende (y apaga) el modo prueba en vivo a los S segundos de cada partida
## por el camino real (ModoPrueba.activar_en_vivo / desactivar_en_vivo); el resumen lo anota en `codigo_vivo`.
var _codigo_vivo: float = -1.0
var _codigo_fuera: float = -1.0
var _reloj_partida: float = 0.0
var _vivo: Dictionary = {}


func _ready() -> void:
	OS.add_logger(_registro)
	if not _configurar():
		printerr("Argumentos del bot inválidos.")
		get_tree().quit(2)
		return
	Engine.time_scale = DatosPrototipo.BOT_ACELERACION
	Engine.physics_ticks_per_second = DatosPrototipo.BOT_FRECUENCIA
	Eventos.puerta_elegida.connect(func(_indice: int) -> void: _anotar_sala())
	if _meta == "progresivo":
		Juego.meta = Guardado.nuevo()["meta"]
	_siguiente()


func _exit_tree() -> void:
	OS.remove_logger(_registro)


func _configurar() -> bool:
	if OS.has_feature("template"):
		_ruta = "user://logs/bot.json"
	var clase: StringName = &"todas"
	for argumento: String in argumentos:
		var valor: String = argumento.get_slice("=", 1)
		if argumento.begins_with("--partidas="):
			if not valor.is_valid_int() or valor.to_int() <= 0:
				return false
			_cantidad = valor.to_int()
		elif argumento.begins_with("--semilla="):
			if not valor.is_valid_int():
				return false
			_semilla = valor.to_int()
		elif argumento.begins_with("--clase="):
			clase = StringName(valor)
		elif argumento.begins_with("--habilidad="):
			if not valor.is_valid_float() or not is_finite(valor.to_float()):
				return false
			_habilidad = clampf(valor.to_float(), 0.0, 1.0)
		elif argumento.begins_with("--decisiones="):
			_politicas.clear()
			for politica: String in valor.split(","):
				# V2.2: "verdadero" prepara las condiciones del final C y elige la tercera opción del trono.
				if not politica in ["empatia", "control", "azar", "verdadero"]:
					return false
				_politicas.append(StringName(politica))
		elif argumento.begins_with("--ruta="):
			if not valor in ["corta", "explorar", "azar"]:
				return false
			_ruta_mapa = StringName(valor)
		elif argumento.begins_with("--arma="):
			if not (valor == "rotar" or DatosArmas.ARMAS.has(StringName(valor))):
				return false
			_arma = valor
		elif argumento.begins_with("--habilidad_clase="):
			if not (valor == "rotar" or DatosArmas.HABILIDADES.has(StringName(valor))):
				return false
			_habilidad_clase = valor
		elif argumento == "--todo_desbloqueado":
			_todo_desbloqueado = true
		elif argumento.begins_with("--contratos="):
			if not valor.is_valid_int() or valor.to_int() < 0 or valor.to_int() > DatosContratos.MAXIMO:
				return false
			_contratos = valor.to_int()
		elif argumento.begins_with("--sectores="):
			if not valor.is_valid_int() or valor.to_int() < 1 or valor.to_int() > DatosZonas.ESCALA.size():
				return false
			_sectores = valor.to_int()
		elif argumento.begins_with("--meta="):
			if not valor in ["nada", "mitad", "completo", "progresivo"]:
				return false
			_meta = valor
		elif argumento.begins_with("--contrato="):
			for id: String in valor.split(","):
				if not DatosContratos.CONTRATOS.has(StringName(id)):
					return false
				_contratos_fijos.append(StringName(id))
		elif argumento.begins_with("--skin="):
			if not (valor == "rotar" or DatosSkins.existe(StringName(valor))):
				return false
			_skin = valor
		elif argumento == "--aprende":
			_aprende = true
		elif argumento.begins_with("--armas_rareza="):
			if not valor in ["legendaria", "azar"]:
				return false
			_armas_rareza = valor
		elif argumento.begins_with("--modo="):
			if not StringName(valor) in DatosArcade.REGLAS:
				return false
			_modo = StringName(valor)
		elif argumento.begins_with("--oleadas="):
			if not valor.is_valid_int() or valor.to_int() < 1:
				return false
			_oleadas = valor.to_int()
		elif argumento.begins_with("--codigo="):
			if not DatosCodigos.es_prueba(valor):
				return false
			_codigo = valor
		elif argumento.begins_with("--codigo_vivo=") or argumento.begins_with("--codigo_fuera="):
			if not valor.is_valid_float() or valor.to_float() < 0.0:
				return false
			if argumento.begins_with("--codigo_vivo="):
				_codigo_vivo = valor.to_float()
			else:
				_codigo_fuera = valor.to_float()
		elif argumento == "--inmortal":
			_inmortal = true
		elif argumento == "--revivir":
			_revivir = true
		elif argumento.begins_with("--informe="):
			if valor.is_empty():
				return false
			_ruta_explicita = true
			_ruta = valor if valor.is_absolute_path() else "res://" + valor
	if _codigo != "":
		# El código se acepta antes de elegir las clases: con él están todas abiertas.
		ModoPrueba.intentar(_codigo, "", false)
	if clase == &"todas":
		# V2-4: las clases que se ganan jugando entran con --todo_desbloqueado o si este guardado ya las tiene.
		for id: StringName in DatosClases.ORDEN:
			if _todo_desbloqueado or DatosPersonajes.desbloqueada(Guardado.historia, Juego.meta, id):
				_clases.append(id)
	elif DatosClases.CLASES.has(clase):
		_clases.append(clase)
	return not _clases.is_empty()


func _siguiente() -> void:
	if is_instance_valid(_flujo):
		_flujo.free()
	var arbol_completo: bool = _meta == "progresivo" and not _progreso_meta.is_empty() and _progreso_meta[-1]["completo"]
	if _partidas.size() >= _cantidad or arbol_completo:
		_salir()
		return
	var indice: int = _partidas.size()
	var clase: StringName = _clases[indice % _clases.size()]
	if _arma == "rotar" or _habilidad_clase == "rotar":
		clase = pares_rotacion()[indice % pares_rotacion().size()][0]
	if _codigo != "":
		ModoPrueba.intentar(_codigo, "", false)
	_reloj_partida = 0.0
	_vivo = {}
	_flujo = Partida.new()
	_flujo.bot = true
	_flujo.inmortal = _inmortal
	_flujo.habilidad = _habilidad
	_flujo.persistir = false
	_flujo.politica = _politicas[indice % _politicas.size()]
	_flujo.ruta = _ruta_mapa
	_flujo.sectores = _sectores
	_flujo.todo_desbloqueado = _todo_desbloqueado
	_flujo.arma_elegida = variante(clase, "armas", _arma, indice, _semilla)
	_flujo.habilidad_elegida = variante(clase, "habilidades", _habilidad_clase, indice, _semilla)
	_flujo.contratos_elegidos = elegir_contratos(_contratos, indice, _semilla, _todo_desbloqueado)
	if not _contratos_fijos.is_empty():
		_flujo.contratos_elegidos = [String(_contratos_fijos[indice % _contratos_fijos.size()])]
	_flujo.modo_juego = _modo
	_flujo.modo.oleadas_max = _oleadas
	_preparar_meta()
	if _flujo.politica == &"verdadero":
		DatosFinales.preparar_verdadero(Juego.meta, _flujo.historia)
	_salas.clear()
	_sala_anotada = true
	_flujo.terminada.connect(_al_finalizar)
	_flujo.sala_cambiada.connect(_cambio_sala)
	add_child(_flujo)
	_enfrentados.clear()
	_revivir_pendiente = _revivir and indice == 0
	if _skin != "":
		DatosSkins.forzar(Guardado.historia, clase, DatosSkins.pedida(_skin, indice))
	# Con --codigo el Sótano abierto entero tiene maniquíes que el bot no despeja: empieza directo en la primera sala.
	_flujo.empezar(clase, _semilla + indice, not _revivir_pendiente and _codigo == "")
	_modulo_cambiado = false
	_forzar_arma(indice)
	if _revivir_pendiente:
		# Primera partida: tras el arranque normal (exploit inicial, regalo de BIT) se equipan
		# la segunda vida y el reinicio para ejercitar ambos al morir.
		Juego.partida["meta_nodos"]["defensa_reinicio"] = 1
		if _flujo.sala.jugador.gestor.nivel(&"segunda_vida") == 0:
			_flujo.sala.jugador.gestor.aplicar(&"segunda_vida")
		_revivir_pendiente = false
		_forzar_muertes(_flujo.sala)


## Arma o habilidad de la partida `indice`: la pedida, la que toca por turnos ("rotar": cada clase pasa por sus tres)
## o una al azar (determinista por semilla) entre las desbloqueadas.
func variante(clase: StringName, tipo: String, pedida: String, indice: int, semilla: int) -> StringName:
	var lista: Array = DatosArmas.POR_CLASE[clase][tipo]
	if pedida == "rotar":
		# V2.2: por pares (personaje, variante): la tanda recorre todas las armas y habilidades de todos los personajes en
		# tantas partidas como pares haya (17 con los 9 personajes), no en clases × máximo de variantes.
		if not _clases.is_empty():
			var par: Array = pares_rotacion()[indice % pares_rotacion().size()]
			if par[0] == clase:
				return lista[int(par[1]) % lista.size()]
		return lista[(indice / maxi(1, _clases.size() if not _clases.is_empty() else DatosClases.ORDEN.size())) % lista.size()]
	if pedida != "":
		return StringName(pedida)
	var libres: Array[StringName] = []
	if _todo_desbloqueado:
		libres.assign(lista)
	else:
		libres = DatosArmas.disponibles(Guardado.historia, clase, tipo)
	return libres[absi(Juego.mezclar(semilla * 31 + indice * 7 + tipo.length())) % libres.size()]


## V2.2: pares (personaje, n.º de variante) de `--arma=rotar`: primero todos los personajes con su arma de base y después
## las variantes que les queden (así las primeras partidas siguen siendo una por personaje).
func pares_rotacion() -> Array:
	var pares: Array = []
	var maximo: int = 1
	for clase: StringName in _clases:
		maximo = maxi(maximo, maxi(DatosArmas.POR_CLASE[clase]["armas"].size(), DatosArmas.POR_CLASE[clase]["habilidades"].size()))
	for k: int in range(maximo):
		for clase: StringName in _clases:
			if k < maxi(DatosArmas.POR_CLASE[clase]["armas"].size(), DatosArmas.POR_CLASE[clase]["habilidades"].size()):
				pares.append([clase, k])
	return pares


## N contratos distintos (deterministas por semilla) entre los disponibles.
static func elegir_contratos(cantidad: int, indice: int, semilla: int, todos: bool) -> Array:
	var bolsa: Array[StringName] = []
	bolsa.assign(DatosContratos.CONTRATOS.keys() if todos else Contratos.disponibles(Guardado.historia))
	var elegidos: Array = []
	var paso: int = 0
	while elegidos.size() < cantidad and not bolsa.is_empty():
		var id: StringName = bolsa.pop_at(absi(Juego.mezclar(semilla * 131 + indice * 17 + paso)) % bolsa.size())
		if Contratos.compatible(elegidos, id):
			elegidos.append(String(id))
		paso += 1
	return elegidos


## V2-3: arma inicial forzada (`--armas_rareza`). Azar propio (no toca el de la partida).
func _forzar_arma(indice: int) -> void:
	if _armas_rareza == "" or not is_instance_valid(_flujo.sala):
		return
	var azar: RandomNumberGenerator = Juego.rng_mundo(0, indice)
	azar.seed = Juego.mezclar(_semilla * 977 + indice)
	var clase: StringName = StringName(Juego.partida["clase"])
	var base: StringName = StringName(Juego.partida["arma"])
	var arma: Dictionary
	if _armas_rareza == "azar":
		arma = DatosRarezasArma.crear(clase, DatosRarezasArma.ORDEN[azar.randi_range(0, DatosRarezasArma.ORDEN.size() - 1)], azar, base)
	else:
		arma = DatosRarezasArma.crear(clase, DatosRarezasArma.LEGENDARIA, azar, base)
		var legendarios: Array[StringName] = DatosRarezasArma.legendarios_para(base)
		var pedido: StringName = DatosRarezasArma.LEGENDARIOS.keys()[indice % DatosRarezasArma.LEGENDARIOS.size()]
		arma["legendario"] = String(pedido if pedido in legendarios else legendarios[0])
		arma["modulos"] = [String(DatosRarezasArma.MODULOS[(indice * 2) % DatosRarezasArma.MODULOS.size()])]
		Consumibles.recibir(DatosConsumibles.IDS[indice % DatosConsumibles.IDS.size()], DatosConsumibles.CARGAS_MAX)
	_flujo.armeria.equipar(arma)


## Legendaria forzada: a mitad de sector cambia al módulo siguiente (cobertura de los 10 módulos en 6 partidas).
func _cambiar_modulo(actual: Sala) -> void:
	if _armas_rareza != "legendaria" or _modulo_cambiado or actual.tipo == &"hub" or int(Juego.partida.get("sala", 0)) < DatosMapa.COLUMNA_ELITE / 2:
		return
	_modulo_cambiado = true
	var arma: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	if StringName(arma["rareza"]) != DatosRarezasArma.LEGENDARIA:
		return
	arma["modulos"] = [String(DatosRarezasArma.MODULOS[(_partidas.size() * 2 + 1) % DatosRarezasArma.MODULOS.size()])]
	_flujo.armeria.equipar.call_deferred(arma)


func _cambio_sala(actual: Sala) -> void:
	_sala = actual
	_cambiar_modulo(actual)
	_sin_progreso = 0.0
	_progreso = -1.0
	_sala_anotada = actual.tipo == &"hub"
	_tiempo_combate = -1.0
	_ultimo_golpe = []
	actual.jugador.salud.danado.connect(func(_dano: float, golpe: Golpe) -> void: _ultimo_golpe = golpe.etiquetas.duplicate())
	actual.finalizada.connect(func(viva: bool, _resumen: Dictionary) -> void:
		if viva and _tiempo_combate < 0.0 and is_instance_valid(actual):
			_tiempo_combate = actual.tiempo, CONNECT_ONE_SHOT)
	if actual.tipo == &"jefe" and actual.control is ControlBot:
		(actual.control as ControlBot).experiencia = experiencia_jefe(_experiencia, Juego.partida["zona"]) if _aprende else 1.0
	if not _sala.datos.valida():
		push_error("El generador devolvió una sala inválida.")


## Factor de esquiva del bot ante el jefe de la zona según las veces que ya lo enfrentó (`--aprende`).
static func experiencia_jefe(experiencia: Dictionary, zona: int) -> float:
	var id: String = String(DatosZonas.JEFES[clampi(zona, 1, DatosZonas.JEFES.size()) - 1])
	return minf(1.0, DatosPrototipo.BOT_APRENDE_BASE + int(experiencia.get(id, 0)) * DatosPrototipo.BOT_APRENDE_PASO)


## Apunta la sala que se deja (o en la que acaba la partida): zona, columna, tipo, tiempo, combate y daño.
func _anotar_sala() -> void:
	if _sala_anotada or not is_instance_valid(_sala) or Juego.partida.is_empty():
		return
	_sala_anotada = true
	_salas.append({
		"zona": int(Juego.partida["zona"]), "col": int(Juego.partida["sala"]), "tipo": String(_sala.tipo),
		"tiempo": _sala.tiempo, "combate": _tiempo_combate if not _sala.oleadas.is_empty() else -1.0,
		"dano": _sala.dano_recibido, "oleadas": _sala.oleadas.size(), "bajas": _sala.eliminados,
	})


## Árbol de PARCHE de la partida que empieza (`--meta`). En progresivo, la meta sigue de una partida a otra.
func _preparar_meta() -> void:
	match _meta:
		"nada", "mitad", "completo":
			var meta: Dictionary = Guardado.nuevo()["meta"]
			meta["nodos"] = DatosMeta.arbol_parcial({"nada": 0.0, "mitad": 0.5, "completo": 1.0}[_meta])
			Juego.meta = meta


## Progresivo: tras cada partida compra nodos (el más barato disponible primero) con todos los datos que tenga.
func _comprar_meta_progresiva(resumen: Dictionary) -> void:
	var compras: int = 0
	var seguir: bool = true
	while seguir:
		seguir = false
		var mejor: StringName = &""
		for id: StringName in DatosMeta.COSTES:
			if DatosMeta.comprable(id) and (mejor == &"" or DatosMeta.coste(id) < DatosMeta.coste(mejor)):
				mejor = id
		if mejor != &"" and DatosMeta.comprar(mejor, Guardado.RUTA, false):
			compras += 1
			seguir = true
	var completo: bool = DatosMeta.gastado(Juego.meta["nodos"]) >= DatosMeta.coste_total()
	_progreso_meta.append({"partida": _partidas.size(), "datos_ganados": int(resumen.get("datos", 0)) + int(resumen.get("bonus_contratos", 0)),
		"compras": compras, "gastado": DatosMeta.gastado(Juego.meta["nodos"]), "completo": completo, "victoria": resumen["victoria"]})


## Dos golpes letales seguidos: el primero gasta la segunda vida y el segundo el reinicio.
func _forzar_muertes(actual: Sala) -> void:
	var salud: Salud = actual.jugador.salud
	for golpe: int in range(2):
		salud.invulnerabilidad = 0.0
		salud.recibir(Golpe.new(salud.maxima() * 10.0))


## Vigilante de salas atascadas: ¿cambió el progreso (oleada + bajas + vida quitada a los vivos)?
## Tolerancia absoluta, no is_equal_approx: su tolerancia relativa crece con las bajas acumuladas y, con
## 1.275 gusanos eliminados en la sala de la Archivista, ~110 de daño por segundo a un jefe de 39.000 no contaba (B-030).
static func hay_progreso(anterior: float, actual: float) -> bool:
	return absf(actual - anterior) > DatosPrototipo.BOT_PROGRESO_MINIMO


func _physics_process(delta: float) -> void:
	if _terminando or not is_instance_valid(_sala):
		return
	_codigo_en_vivo(delta)
	var progreso: float = _sala.oleada + _sala.eliminados
	for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var objetivo: Enemigo = nodo as Enemigo
		progreso += 1.0 - objetivo.salud.vida / objetivo.salud.maxima()
		_enfrentados[String(objetivo.tipo)] = true
	_sin_progreso = 0.0 if DirectorBot.hay_progreso(_progreso, progreso) else _sin_progreso + delta
	_progreso = progreso
	if not _registro.errores().is_empty():
		_terminando = true
		_salir.call_deferred()
	elif _sin_progreso > DatosPrototipo.BOT_TIEMPO_MAXIMO:
		var pendientes: Array[Dictionary] = []
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
			var enemigo: Enemigo = nodo as Enemigo
			var fila: Dictionary = {"tipo": String(enemigo.tipo), "pos": str(enemigo.global_position), "vida": enemigo.salud.vida}
			# V2.5: diagnóstico de atasco para cualquier enemigo (antes solo jefes). Un enemigo sin daño durante 180 s
			# deja ver si no ataca (foco, arco), si no ve al jugador o si está invulnerable.
			fila.merge({"estado": int(enemigo.estado), "detectado": enemigo._detectado, "proximo_ataque": enemigo._proximo_ataque,
				"visible": AreaDano.visible_entre(_sala.jugador, _sala.jugador.global_position, enemigo.global_position),
				"ataques": _sala.jugador.ataques_hechos, "golpes": enemigo.salud.golpes_aplicados,
				"control": str([_sala.jugador.control.movimiento, _sala.jugador.control.ataque_pulsado, _sala.jugador.control.punteria])})
			if enemigo is Jefe:
				# Para diagnosticar jefes atascados (B-030): etapa, fase, invulnerabilidad y patrón en curso.
				var jefe: Jefe = enemigo as Jefe
				fila.merge({"etapa": int(jefe.etapa), "fase": jefe.fase, "invulnerable": jefe.salud.invulnerable, "patron": String(jefe.patron),
					"invocados_vivos": jefe._invocados_vivos(), "refuerzos": jefe.refuerzos_pendientes,
					"golpes_jefe": jefe.salud.golpes_aplicados})
			pendientes.append(fila)
		_atascadas.append({
			"partida": _partidas.size() + 1, "clase": String(_sala.clase),
			"zona": Juego.partida["zona"], "sala": Juego.partida["sala"], "oleada": _sala.oleada, "tiempo": _sala.tiempo,
			"jugador": str(_sala.jugador.global_position), "pendientes": pendientes,
			"xp_sin_recoger": get_tree().get_node_count_in_group(&"xp_sala"),
		})
		_terminando = true
		_salir.call_deferred()


## V2.2: el código en vivo a los segundos pedidos (cuenta el tiempo de partida que ve el bot, en salas).
func _codigo_en_vivo(delta: float) -> void:
	if _codigo_vivo < 0.0 or not is_instance_valid(_flujo):
		return
	_reloj_partida += delta
	if not _vivo.has("activado"):
		if _reloj_partida >= _codigo_vivo and ModoPrueba.activar_en_vivo(_flujo) == &"activado":
			_vivo["activado"] = snappedf(_reloj_partida, 0.01)
			_vivo["exploits"] = (Juego.partida["exploits"] as Dictionary).size()
			_vivo["artefactos"] = (Juego.partida["artefactos"] as Array).size()
			_vivo["arma"] = "%s %s" % [Juego.partida.get("arma_rareza", ""), Juego.partida.get("arma_legendario", "")]
	elif _codigo_fuera >= 0.0 and not _vivo.has("desactivado") and _reloj_partida >= _codigo_fuera:
		if ModoPrueba.desactivar_en_vivo(_flujo) == &"desactivado":
			_vivo["desactivado"] = snappedf(_reloj_partida, 0.01)
			_vivo["exploits_tras"] = (Juego.partida["exploits"] as Dictionary).size()
			_vivo["artefactos_tras"] = (Juego.partida["artefactos"] as Array).size()


func _al_finalizar(victoria: bool, resumen: Dictionary) -> void:
	if _codigo_vivo >= 0.0:
		resumen["codigo_vivo"] = _vivo.duplicate()
		print("CÓDIGO EN VIVO | %s | partida de prueba %s" % [JSON.stringify(_vivo), "sí" if resumen.get("prueba", false) else "no"])
	if _inmortal and not victoria:
		push_error("Derrota en modo inmortal.")
	resumen["enfrentados"] = _enfrentados.keys()
	# V2-3: las estadísticas por arma son del arma del portal; la equipada al final queda en arma_final.
	resumen["arma_final"] = String(resumen.get("arma", ""))
	if String(resumen.get("arma_inicial", "")) != "":
		resumen["arma"] = String(resumen["arma_inicial"])
	_anotar_sala()
	resumen["salas_bot"] = _salas.duplicate(true)
	if not _flujo.exploracion.informe_llaves.is_empty():
		resumen["llaves_bot"] = _flujo.exploracion.informe_llaves.duplicate(true)
	resumen["meta_bot"] = _meta
	# V2-4: skin con la que jugó NULL (con --skin=rotar cambia en cada partida).
	resumen["skin"] = String(DatosSkins.skin_de(Guardado.historia, StringName(str(resumen.get("clase", ""))), Juego.meta))
	resumen["nodos_meta"] = DatosMeta.gastado(Juego.partida.get("meta_nodos", {}))
	if not victoria:
		var ultima: Dictionary = _salas[-1] if not _salas.is_empty() else {}
		var causa: String = String(resumen["causa_muerte"])
		if causa == "jefe" and _ultimo_golpe.size() > 1:
			causa = "%s:%s" % [DatosZonas.JEFES[clampi(int(resumen["zona"]), 1, DatosZonas.JEFES.size()) - 1], _ultimo_golpe[1]]
		resumen["muerte"] = {"zona": int(resumen["zona"]), "col": int(resumen["sala"]), "tipo": String(ultima.get("tipo", "")), "causa": causa}
	for pelea: Dictionary in resumen.get("jefes", []):
		pelea["intento"] = int(_experiencia.get(String(pelea["id"]), 0)) + 1
		_experiencia[String(pelea["id"])] = int(_experiencia.get(String(pelea["id"]), 0)) + 1
	_partidas.append(resumen)
	if _meta == "progresivo":
		_comprar_meta_progresiva(resumen)
	for pelea: Dictionary in resumen.get("jefes", []):
		print("Jefe %s | %.2f s | fase %d | %s | daño por patrón %s" % [
			pelea["id"], float(pelea["duracion"]), int(pelea["fase"]), "derrotado" if pelea["derrotado"] else "en pie", JSON.stringify(pelea["danos"]),
		])
	print("Bot %d/%d | %s | %s | %.2f s | %d bajas | decisiones %s | final %s" % [
		_partidas.size(), _cantidad, resumen["clase"], "victoria" if victoria else "derrota",
		resumen["tiempo"], resumen["eliminados"], JSON.stringify(resumen["decisiones"]), resumen.get("final", "-"),
	])
	if resumen.get("prueba", false):
		print("MODO PRUEBA | exploits %d | artefactos %d | arma %s %s" % [resumen.get("exploits", {}).size(), resumen.get("artefactos", []).size(), resumen.get("arma_rareza", ""), resumen.get("arma_legendario", "")])
	print("Arma %s | habilidad %s | contratos %s" % [resumen.get("arma", ""), resumen.get("habilidad_clase", ""), JSON.stringify(resumen.get("contratos", []))])
	if resumen.has("arcade"):
		print(InformeArcade.linea(resumen))
	print("Ruta %s | nodos %s | secretos %s | eventos %d | desafíos %s" % [
		_ruta_mapa, JSON.stringify(resumen.get("recorrido", {})), JSON.stringify(resumen.get("secretos", {})),
		resumen.get("eventos", []).size(), JSON.stringify(resumen.get("desafios", [])),
	])
	_siguiente.call_deferred()


func _salir() -> void:
	var errores: Array[String] = _registro.errores()
	var por_clase: Dictionary = {}
	var duracion: float = 0.0
	for clase: StringName in _clases:
		var jugadas: int = 0
		var ganadas: int = 0
		for partida: Dictionary in _partidas:
			if partida["clase"] == String(clase):
				jugadas += 1
				ganadas += int(partida["victoria"])
				duracion += float(partida["tiempo"])
		if jugadas > 0:
			por_clase[String(clase)] = {"partidas": jugadas, "victorias": ganadas, "tasa_victoria": float(ganadas) / jugadas}
	var frecuencia_exploits: Dictionary = {}
	for id: StringName in DatosExploits.CATALOGO:
		frecuencia_exploits[id] = 0
	var por_sinergia: Dictionary = {}
	for id: StringName in DatosSinergias.COMBOS:
		var jugadas: int = 0
		var ganadas: int = 0
		for partida: Dictionary in _partidas:
			if id in partida["sinergias_activadas"]:
				jugadas += 1
				ganadas += int(partida["victoria"])
		por_sinergia[id] = {"partidas": jugadas, "victorias": ganadas, "tasa_victoria": float(ganadas) / jugadas if jugadas > 0 else null}
	for partida: Dictionary in _partidas:
		for id: StringName in partida["elecciones"]:
			frecuencia_exploits[id] += int(partida["elecciones"][id])
	var dano_por_tipo: Dictionary = {}
	var muertes_por_tipo: Dictionary = {}
	for tipo: StringName in DatosEnemigos.TIPOS:
		dano_por_tipo[tipo] = 0.0
		muertes_por_tipo[tipo] = 0
	for partida: Dictionary in _partidas:
		for tipo: StringName in partida.get("dano_por_tipo", {}):
			dano_por_tipo[tipo] = float(dano_por_tipo.get(tipo, 0)) + float(partida["dano_por_tipo"][tipo])
		if not partida["victoria"]:
			var causa: StringName = partida["causa_muerte"]
			muertes_por_tipo[causa] = int(muertes_por_tipo.get(causa, 0)) + 1
	var jefes: Dictionary = {}
	for id: StringName in DatosZonas.JEFES:
		jefes[id] = {"peleas": 0, "derrotas": 0, "duracion_media": 0.0, "fase_maxima": 0, "danos_por_patron": {}}
	for partida: Dictionary in _partidas:
		for pelea: Dictionary in partida.get("jefes", []):
			var fila: Dictionary = jefes[StringName(pelea["id"])]
			fila["peleas"] += 1
			fila["derrotas"] += int(pelea["derrotado"])
			fila["duracion_media"] += float(pelea["duracion"])
			fila["fase_maxima"] = maxi(int(fila["fase_maxima"]), int(pelea["fase"]))
			for patron: String in pelea["danos"]:
				fila["danos_por_patron"][patron] = float(fila["danos_por_patron"].get(patron, 0.0)) + float(pelea["danos"][patron])
	for id: StringName in jefes:
		if int(jefes[id]["peleas"]) > 0:
			jefes[id]["duracion_media"] /= int(jefes[id]["peleas"])
	var revivir: Dictionary = {"solicitado": _revivir, "segunda_vida": 0, "reinicio": 0}
	for partida: Dictionary in _partidas:
		revivir["segunda_vida"] += int(partida.get("segunda_vida_usada", false))
		revivir["reinicio"] += int(partida.get("reinicio_usado", false))
	var nodos: Dictionary = {}
	var secretos: Dictionary = {}
	var eventos: Dictionary = {}
	var desafios: Dictionary = {}
	for partida: Dictionary in _partidas:
		for tipo: String in partida.get("recorrido", {}):
			nodos[tipo] = int(nodos.get(tipo, 0)) + int(partida["recorrido"][tipo])
		for clave: String in partida.get("secretos", {}):
			secretos[clave] = int(secretos.get(clave, 0)) + int(partida["secretos"][clave])
		for evento: Dictionary in partida.get("eventos", []):
			eventos[evento["id"]] = int(eventos.get(evento["id"], 0)) + 1
		for desafio: Dictionary in partida.get("desafios", []):
			var fila: Dictionary = desafios.get_or_add(desafio["regla"], {"cumplidos": 0, "fallados": 0})
			fila["cumplidos" if desafio["cumplido"] else "fallados"] += 1
	var por_arma: Dictionary = {}
	var por_habilidad: Dictionary = {}
	for partida: Dictionary in _partidas:
		for par: Array in [[por_arma, "arma"], [por_habilidad, "habilidad_clase"]]:
			var fila: Dictionary = (par[0] as Dictionary).get_or_add(String(partida.get(par[1], "")), {"partidas": 0, "victorias": 0})
			fila["partidas"] += 1
			fila["victorias"] += int(partida["victoria"])
	for tabla: Dictionary in [por_arma, por_habilidad]:
		for id: String in tabla:
			tabla[id]["tasa_victoria"] = float(tabla[id]["victorias"]) / int(tabla[id]["partidas"])
	var informe: Dictionary = {
		"armas_rareza": _armas_rareza, "firmware": CoberturaInforme.firmware_global(_partidas),
		"modo": String(_modo), "oleadas": _oleadas, "codigo": _codigo != "", "codigo_vivo": _codigo_vivo, "codigo_fuera": _codigo_fuera, "arcade": InformeArcade.global(_partidas),
		"por_arma": por_arma, "por_habilidad": por_habilidad, "sectores": _sectores, "todo_desbloqueado": _todo_desbloqueado, "contratos": _contratos,
		"ruta": _ruta_mapa, "nodos_por_tipo": nodos, "secretos": secretos, "eventos": eventos, "desafios": desafios,
		"inmortal": _inmortal, "revivir": revivir, "habilidad": _habilidad, "meta": _meta, "aprende": _aprende,
		"progreso_meta": _progreso_meta, "semilla": _semilla, "contratos_fijos": _contratos_fijos,
		"jefes": jefes, "politicas": _politicas,
		"dano_por_tipo": dano_por_tipo, "muertes_por_tipo": muertes_por_tipo,
		"frecuencia_exploits": frecuencia_exploits, "por_sinergia": por_sinergia,
		"partidas": _partidas, "por_clase": por_clase,
		"duracion_media": duracion / _partidas.size() if not _partidas.is_empty() else 0.0,
		"salas_atascadas": _atascadas, "errores": errores,
	}
	var archivo: FileAccess = _abrir_informe()
	if archivo == null and not _ruta_explicita:
		_ruta = "user://logs/bot.json"
		archivo = _abrir_informe()
	if archivo == null:
		printerr("No se pudo escribir el informe del bot: ", _ruta)
		get_tree().quit(1)
		return
	archivo.store_string(JSON.stringify(informe, "\t"))
	archivo.flush()
	var resultado: Error = archivo.get_error()
	archivo.close()
	print("Bot: %d/%d partidas; %d atascadas; %d errores | %s" % [_partidas.size(), _cantidad, _atascadas.size(), errores.size(), _ruta])
	var completas: bool = _partidas.size() == _cantidad or (_meta == "progresivo" and not _partidas.is_empty())
	var exito: bool = resultado == OK and completas and _atascadas.is_empty() and errores.is_empty()
	get_tree().quit(0 if exito else 1)

func _abrir_informe() -> FileAccess:
	var carpeta: String = ProjectSettings.globalize_path(_ruta).get_base_dir()
	if DirAccess.make_dir_recursive_absolute(carpeta) != OK:
		return null
	return FileAccess.open(_ruta, FileAccess.WRITE)
