class_name Modo
extends RefCounted

## V2-5: reglas del modo de juego (`Juego.partida["modo"]`: historia, infinito o sprint). Toda regla que cambia con el
## modo pasa por aquí o por DatosArcade.REGLAS: la Partida y la Sala le preguntan qué sala sigue, qué oleadas hay, qué
## premios se dan y cuándo se acaba; nada de comparar nombres de modo repartido por el código.
## - historia: lo de siempre (mapa del sector, decisiones, finales); este objeto solo devuelve los valores de la historia.
## - infinito: una arena (tipo `arena`) de 5 oleadas por sala, sin fin; el comerciante llega cada 5 y la zona cambia cada 10.
## - sprint: un sector de 6 salas por semilla (DatosArcade.SPRINT_SALAS) que acaba al vencer a su jefe.

var id: StringName = DatosArcade.HISTORIA
var reglas: Dictionary = DatosArcade.REGLAS[DatosArcade.HISTORIA]
## Corte del Infinito para el bot (`--oleadas=N`): al superar la oleada N la partida se da por completada (0 = sin corte).
var oleadas_max: int = 0
var _partida: Partida
## Respiro con el comerciante al acabar una sala de la arena (s restantes; < 0 = ninguno).
var _respiro: float = -1.0
var _sala_conectada: Sala


static func de(nombre: StringName) -> Modo:
	var modo: Modo = Modo.new()
	if DatosArcade.REGLAS.has(nombre):
		modo.id = nombre
		modo.reglas = DatosArcade.REGLAS[nombre]
	return modo


static func historia() -> Modo:
	return Modo.new()


## Modo de una partida guardada (o en curso).
static func de_partida(partida: Dictionary) -> Modo:
	return de(StringName(String(partida.get("modo", String(DatosArcade.HISTORIA)))))


func arcade() -> bool:
	return bool(reglas["arcade"])


func estructura() -> StringName:
	return reglas["estructura"]


## Clave del guardado donde va la partida en curso: la historia en "partida", el Arcade en "partida_arcade".
func hueco() -> String:
	return String(reglas["hueco"])


func exploracion() -> bool:
	return bool(reglas["exploracion"])


## Presentaciones de jefe con diálogo y líneas de fase (el Arcade las abrevia).
func dialogos() -> bool:
	return bool(reglas["dialogos"])


func finales() -> bool:
	return bool(reglas["finales"])


## Regalo de BIT, artefacto inicial del altar, llaves del Cartero, tutorial y logros de la historia.
func extras_historia() -> bool:
	return bool(reglas["extras_historia"])


# --- Sala ---

## Índice de la sala para el azar del mundo de premios, armas, tienda y PROXY: el nodo del mapa; en la arena, además, la
## oleada de inicio de la sala (el nodo es el tramo de 10 oleadas y lo comparten dos salas).
func nodo_azar() -> int:
	var nodo: int = int(Juego.partida.get("nodo", 0))
	if estructura() == &"arena":
		nodo += int(Juego.partida.get("arcade", {}).get("inicio", 0)) * DatosArcade.FLUJO_SALA_ARENA
	return nodo


## Número (global) de la primera oleada de la sala de la arena; 1 fuera del Infinito.
func primera_oleada() -> int:
	return int(Juego.partida.get("arcade", {}).get("inicio", 0)) + 1


## Oleadas de la sala: las de la historia (o del Sprint, que usa el mismo generador) o las de la arena.
func oleadas(sala: Sala, zona: int, indice: int, mundo: RandomNumberGenerator) -> Array[Array]:
	if estructura() == &"arena" and sala.tipo == &"arena":
		var primera: int = primera_oleada()
		var hasta: int = primera + DatosArcade.COMERCIANTE_CADA - 1 - (primera - 1) % DatosArcade.COMERCIANTE_CADA
		return ArenaInfinita.plan(primera, hasta - primera + 1)
	return GeneradorOleadas.generar(sala.tipo, zona, indice, mundo)


## Oleada global en curso de la sala (Infinito).
func oleada_actual(sala: Sala) -> int:
	return primera_oleada() - 1 + maxi(1, sala.oleada)


func escala_vida(sala: Sala, zona: int) -> float:
	match estructura():
		&"arena":
			return ArenaInfinita.escala(oleada_actual(sala))
		&"sector_corto":
			return DatosZonas.escala(DatosArcade.SPRINT_ZONA_ESCALA, int(Juego.partida["sala"]))
	return DatosZonas.escala(zona, int(Juego.partida["sala"]))


func escala_dano(sala: Sala, zona: int) -> float:
	match estructura():
		&"arena":
			return ArenaInfinita.escala(oleada_actual(sala))
		&"sector_corto":
			return DatosZonas.escala_dano(DatosArcade.SPRINT_ZONA_ESCALA, int(Juego.partida["sala"]))
	return DatosZonas.escala_dano(zona, int(Juego.partida["sala"]))


## Élites forzadas que trae la oleada que empieza (Infinito: desde la oleada 5).
func elites_oleada(sala: Sala) -> int:
	return ArenaInfinita.elites(oleada_actual(sala)) if estructura() == &"arena" and sala.tipo == &"arena" else 0


## Pausa entre oleadas de la sala.
func pausa_oleada() -> float:
	return DatosArcade.RESPIRO if estructura() == &"arena" else DatosZonas.PAUSA_OLEADA


func tope_vivos() -> int:
	return DatosArcade.TOPE_VIVOS if arcade() else 0


func tope_balas() -> int:
	return DatosArcade.TOPE_BALAS if arcade() else 0


## Tope de daño por golpe al jugador (0 = sin tope).
func tope_golpe() -> float:
	return ArenaInfinita.tope_golpe() if bool(reglas["tope_golpe"]) else 0.0


## V2.1: ¿la entrada cinematográfica del jefe va siempre en su versión corta? En el Infinito solo el primer jefe (oleada
## DatosArcade.JEFE_CADA) la tiene larga; el Sprint y la historia siguen la regla de «segundo encuentro».
func cine_jefe_corta(sala: Sala) -> bool:
	return estructura() == &"arena" and oleada_actual(sala) > DatosArcade.JEFE_CADA


## Ajusta un jefe del Arcade antes de entrar en la sala: vida y daño escalados y presentación abreviada.
func preparar_jefe(jefe: Jefe, sala: Sala) -> void:
	match estructura():
		&"arena":
			var oleada: int = oleada_actual(sala)
			jefe.id_jefe = ArenaInfinita.jefe(oleada)
			jefe.factor_vida = ArenaInfinita.jefe_vida(oleada)
			jefe.factor_dano = ArenaInfinita.jefe_dano(oleada)
			jefe.presentacion = DatosArcade.JEFE_PRESENTACION
		&"sector_corto":
			jefe.factor_vida = DatosArcade.SPRINT_JEFE_VIDA / Jefe.vida_base(DatosZonas.JEFES[int(Juego.partida["zona"]) - 1])
			jefe.presentacion = DatosArcade.JEFE_PRESENTACION


# --- Mapa ---

## ¿Se muestra el mapa (minimapa de la HUD, acción mapa y botón de la pausa)? La arena del Infinito no tiene.
func tiene_mapa() -> bool:
	return bool(reglas.get("mapa", true))


## ¿El modo tiene su propio mapa (no el de MapaSector)?
func mapa_propio() -> bool:
	return estructura() != &"sector"


## Mapa del modo, con el formato de MapaSector: la arena es un solo nodo (su id es el tramo de 10 oleadas, que fija la
## disposición); el Sprint, 6 columnas en línea con dos carriles (dos puertas con premio) donde toca.
func mapa(zona: int) -> Dictionary:
	if estructura() == &"arena":
		var tramo: int = int(Juego.partida.get("nodo", 0))
		var nodos: Dictionary[int, Dictionary] = {tramo: _nodo(tramo, 0, 0, &"arena")}
		return {"zona": zona, "nodos": nodos, "entrada": tramo, "jefe": -1}
	return mapa_sprint(zona)


static func _nodo(id_nodo: int, col: int, carril: int, tipo: StringName) -> Dictionary:
	return {"id": id_nodo, "col": col, "carril": carril, "tipo": tipo, "salidas": [], "opcional": false,
		"premio": &"", "regla": &"", "cerradura": false, "trampa": false}


## Sector del Sprint para la semilla de la partida (premios de las puertas por su azar del mundo).
static func mapa_sprint(zona: int) -> Dictionary:
	var rng: RandomNumberGenerator = Juego.rng_mundo(0, DatosArcade.FLUJO_SPRINT)
	var nodos: Dictionary[int, Dictionary] = {}
	var columnas: Array[Array] = []
	for col: int in range(DatosArcade.SPRINT_SALAS.size()):
		var fila: Dictionary = DatosArcade.SPRINT_SALAS[col]
		var ids: Array[int] = []
		for carril: int in range(int(fila["carriles"])):
			var nodo: Dictionary = _nodo(col + carril * DatosMapa.ID_CARRIL, col, carril, fila["tipo"])
			nodo["comerciante"] = bool(fila.get("comerciante", false))
			if nodo["tipo"] in [&"combate", &"elite"]:
				nodo["premio"] = DatosZonas.PREMIOS[rng.randi_range(0, DatosZonas.PREMIOS.size() - 1)]
			nodos[int(nodo["id"])] = nodo
			ids.append(int(nodo["id"]))
		columnas.append(ids)
	# Dos carriles con el mismo premio no son una elección: el segundo toma otro.
	for ids: Array in columnas:
		if ids.size() > 1 and nodos[ids[1]]["premio"] == nodos[ids[0]]["premio"]:
			var indice: int = DatosZonas.PREMIOS.find(nodos[ids[0]]["premio"])
			nodos[ids[1]]["premio"] = DatosZonas.PREMIOS[(indice + 1) % DatosZonas.PREMIOS.size()]
	for col: int in range(columnas.size() - 1):
		for id_nodo: int in columnas[col]:
			nodos[id_nodo]["salidas"].assign(columnas[col + 1])
	return {"zona": zona, "nodos": nodos, "entrada": 0, "jefe": columnas.size() - 1}


## Zona del Sprint (la de su jefe): sale de la semilla.
static func zona_sprint(semilla: int) -> int:
	return absi(Juego.mezclar(semilla + DatosArcade.FLUJO_SPRINT)) % DatosZonas.JEFES.size() + 1


# --- Partida ---

## Empieza una partida del modo (tras Juego.iniciar_partida y antes de entrar en la primera sala).
func preparar(partida: Partida) -> void:
	_partida = partida
	Juego.partida["modo"] = String(id)
	if not arcade():
		return
	Juego.partida["arcade"] = MarcadorArcade.nuevo(id)
	# El Arcade no desbloquea ni usa la Sobrecarga y no tiene contratos de la historia.
	Juego.partida["sobrecarga"] = false
	Juego.partida["contratos"] = []
	Juego.partida["sala"] = 0
	Juego.partida["nodo"] = 0
	# Sin el paso por el hub que llena la vida: la primera sala la llena con la vida máx. de meta y del nivel.
	Juego.partida["vida_llena"] = true
	if estructura() == &"arena":
		Juego.partida["zona"] = ArenaInfinita.zona(1)
		return
	Juego.partida["zona"] = zona_sprint(int(Juego.partida["semilla"]))
	Juego.partida["nivel"] = DatosArcade.SPRINT_NIVEL
	Juego.partida["arcade"]["exploits_inicio"] = DatosArcade.SPRINT_EXPLOITS
	var clase: StringName = StringName(Juego.partida["clase"])
	var arma: Dictionary = DatosRarezasArma.crear(clase, DatosArcade.SPRINT_RAREZA, Juego.rng_mundo(0, DatosArcade.FLUJO_SPRINT_ARMA), StringName(Juego.partida["arma"]))
	Juego.partida["arma_rareza"] = arma["rareza"]
	Juego.partida["arma_modulos"] = arma["modulos"]
	Juego.partida["arma_legendario"] = arma["legendario"]


## Al continuar una partida guardada.
func continuar(partida: Partida) -> void:
	_partida = partida


## Entrada en una sala (antes del punto de control de entrada).
func al_entrar(partida: Partida, sala: Sala, _reanudada: bool) -> void:
	_partida = partida
	_respiro = -1.0
	if not arcade():
		return
	if estructura() == &"arena" and sala.tipo == &"arena":
		sala.oleada_superada.connect(_al_superar)
		if sala.sin_combate:
			# Continuar tras el último punto de control de la sala (ya con el comerciante): sigue el respiro.
			_respiro = DatosArcade.COMERCIANTE_SEGUNDOS
	_conectar()
	_sala_conectada = sala


## Tras el punto de control de entrada: el Sprint ofrece sus exploits iniciales (si se cierra el juego antes de
## elegirlos, el punto de control los sigue teniendo pendientes).
func tras_entrar(partida: Partida) -> void:
	if not arcade():
		return
	var estado: Dictionary = Juego.partida.get("arcade", {})
	var pendientes: int = int(estado.get("exploits_inicio", 0))
	estado["exploits_inicio"] = 0
	for _vez: int in range(pendientes):
		partida._premiar(&"exploit")


func _conectar() -> void:
	if Eventos.enemigo_muerto.is_connected(_al_morir):
		return
	Eventos.enemigo_muerto.connect(_al_morir)
	Eventos.jugador_danado.connect(_al_danar)
	Eventos.jefe_iniciado.connect(_al_jefe)


func _activa() -> bool:
	return is_instance_valid(_partida) and not _partida.acabada and not Juego.partida.is_empty() and Juego.partida.has("arcade")


func _al_morir(nodo: Node2D, pos: Vector2) -> void:
	if not _activa() or not is_instance_valid(_partida.sala) or nodo.get_parent() != _partida.sala:
		return
	var enemigo: Enemigo = nodo as Enemigo
	if enemigo == null or enemigo.desvanecido:
		return
	var estado: Dictionary = Juego.partida["arcade"]
	var jefe: bool = enemigo is Jefe
	MarcadorArcade.baja(estado, enemigo.elite, jefe)
	if estructura() != &"arena":
		return
	# En la arena las armas caen al morir la élite o el jefe (en la historia, al despejar la sala de élite o de jefe).
	if jefe:
		CineJefe.recompensa(_partida.sala, pos)
		_partida.armeria.soltar(&"jefe", pos)
		var jugador: Jugador = _partida.sala.jugador
		jugador.salud.curar(jugador.salud.maxima() * DatosArcade.JEFE_CURA)
		var zona: int = int(Juego.partida["zona"])
		Juego.moneda(&"datos", Juego.con_bono(&"datos", DatosJefes.DATOS[zona - 1], jugador.estadisticas.obtener(&"datos")))
		Sonido.musica("zona%d" % zona)
	elif enemigo.elite:
		_partida.armeria.soltar(&"elite", pos)


func _al_danar(_cantidad: float, _vida: float) -> void:
	if _activa():
		MarcadorArcade.dano(Juego.partida["arcade"])


func _al_jefe(jefe_id: StringName) -> void:
	if _activa():
		Sonido.musica(&"jefe_final" if jefe_id == DatosZonas.JEFES[-1] else &"jefe")


## Oleada superada en la arena (número dentro de la sala): puntos, exploit cada 3 y el corte del bot.
func _al_superar(local: int) -> void:
	if not _activa():
		return
	var estado: Dictionary = Juego.partida["arcade"]
	var numero: int = int(estado.get("inicio", 0)) + local
	MarcadorArcade.oleada(estado, numero)
	Eventos.publicar_aviso("ARCADE_OLEADA_SUPERADA")
	if ArenaInfinita.exploit(numero):
		_partida._premiar(&"exploit")
	_revisar_logros()
	if oleadas_max > 0 and numero >= oleadas_max:
		_partida._cerrar_con_final.call_deferred()


## Primera vez que se despeja la sala (sustituye a los premios de la historia).
func al_despejar(partida: Partida) -> void:
	var sala: Sala = partida.sala
	var estado: Dictionary = Juego.partida.get_or_add("arcade", MarcadorArcade.nuevo(id))
	if estructura() == &"arena":
		if ArenaInfinita.comerciante(int(estado.get("oleada", 0))):
			partida.armeria.aparecer_comerciante(sala, false)
		_respiro = DatosArcade.COMERCIANTE_SEGUNDOS
		return
	if sala.tipo in [&"combate", &"elite"] and is_zero_approx(sala.dano_recibido):
		estado["salas_perfectas"] = int(estado.get("salas_perfectas", 0)) + 1
	if sala.tipo == &"jefe":
		estado["dano_jefe"] = sala.dano_recibido
		partida._cerrar_con_final.call_deferred()
		return
	partida._premiar(StringName(Juego.partida.get("recompensa", "")))
	if sala.tipo == &"elite":
		partida.armeria.soltar(&"elite")
	if sala.nodo_mapa.get("comerciante", false):
		partida.armeria.aparecer_comerciante(sala, false)


## Cada fotograma de la partida: en la arena, el respiro del comerciante (20 s o hasta cerrar su tienda con las armas
## del suelo recogidas) y luego la siguiente sala de la arena.
func avanzar(partida: Partida, delta: float) -> void:
	if _respiro < 0.0 or not is_instance_valid(partida.sala) or not partida.sala.despejada:
		return
	if partida.en_tienda or not partida.ofertas.is_empty() or partida.esperando_respuesta():
		return
	_respiro -= delta
	if _respiro <= 0.0 or _puede_seguir(partida.sala):
		_respiro = -1.0
		partida.usar_puerta(0, true)


## Respiro restante (la HUD lo muestra; < 0 si no hay).
func respiro() -> float:
	return _respiro


func _puede_seguir(sala: Sala) -> bool:
	var visto: bool = false
	for objeto: Interactuable in sala.interactuables:
		if not is_instance_valid(objeto):
			continue
		if objeto.tipo == &"arma" and not objeto.usado:
			return false
		if objeto.tipo == &"comerciante":
			visto = int(objeto.datos.get("visitas", 0)) > 0
	return visto


## Sale de la sala (puerta o fin del respiro): la siguiente sala del modo. Devuelve true si la partida acaba aquí.
func salir(partida: Partida, actual: Dictionary, indice: int) -> bool:
	Juego.partida["despejada"] = false
	var estado: Dictionary = Juego.partida.get_or_add("arcade", MarcadorArcade.nuevo(id))
	estado["salas"] = int(estado.get("salas", 0)) + 1
	if estructura() == &"arena":
		var siguiente: int = int(estado.get("oleada", 0)) + 1
		# La sala siguiente de la arena empieza tras la última oleada superada (también al continuar).
		estado["inicio"] = siguiente - 1
		Juego.partida["zona"] = ArenaInfinita.zona(siguiente)
		Juego.partida["nodo"] = ArenaInfinita.tramo(siguiente)
		Juego.partida["sala"] = 0
		return false
	if actual.get("tipo", &"") == &"jefe" or indice >= partida.sala.destinos.size():
		return true
	Juego.partida.get_or_add("visitados", []).append(int(actual.get("id", Juego.partida["nodo"])))
	var destino: Dictionary = MapaSector.buscar(partida.mapa_sector(), partida.sala.destinos[indice])
	Juego.partida["nodo"] = int(destino["id"])
	Juego.partida["sala"] = int(destino["col"])
	return false


## Puntos con los que acaba la partida.
func puntos_finales(victoria: bool) -> int:
	var estado: Dictionary = Juego.partida.get("arcade", {})
	if estructura() == &"arena":
		return int(estado.get("puntos", 0))
	if not victoria:
		return 0
	var sin_dano: bool = true
	for dano: Variant in Juego.partida.get("danos", []):
		sin_dano = sin_dano and is_zero_approx(float(dano))
	return MarcadorArcade.puntos_sprint(float(Juego.partida.get("tiempo", 0.0)), int(estado.get("salas_perfectas", 0)), sin_dano)


## Fin de una partida del Arcade: datos al 50 %, récord, logros del Arcade. Sin finales, diálogos ni Sobrecarga.
## Completa `resumen` con lo que muestra la pantalla de fin.
func cerrar(partida: Partida, resumen: Dictionary, victoria: bool) -> void:
	var estado: Dictionary = Juego.partida.get("arcade", {})
	var puntos: int = puntos_finales(victoria)
	estado["puntos"] = puntos
	var compras: int = 0
	for cantidad: Variant in Juego.partida.get("informe_armas", {}).get("compras_comerciante", {}).values():
		compras += int(cantidad)
	estado["compras_comerciante"] = compras
	var ganados: int = floori(int(Juego.partida.get("datos", 0)) * DatosArcade.DATOS_FACTOR)
	Juego.meta["datos"] = int(Juego.meta.get("datos", 0)) + ganados
	resumen["datos_arcade"] = ganados
	resumen["modo"] = String(id)
	resumen["puntos"] = puntos
	resumen["arcade"] = estado.duplicate(true)
	# Un Sprint sin acabar no tiene tiempo que comparar: no entra en la tabla.
	var puesto: int = 0
	if estructura() == &"arena" or victoria:
		puesto = RecordsArcade.registrar(Juego.meta, id, RecordsArcade.crear_fila(Juego.partida, partida.historia, puntos))
	resumen["puesto"] = puesto
	resumen["logros_nuevos"] = Logros.comprobar_arcade(partida.historia, Juego.meta, resumen)
	_desconectar()


func _desconectar() -> void:
	if Eventos.enemigo_muerto.is_connected(_al_morir):
		Eventos.enemigo_muerto.disconnect(_al_morir)
		Eventos.jugador_danado.disconnect(_al_danar)
		Eventos.jefe_iniciado.disconnect(_al_jefe)


## Logros del Arcade que se pueden lograr en plena partida (oleadas, puntos): se guardan con el punto de control.
func _revisar_logros() -> void:
	if Juego.prueba:
		return
	var resumen: Dictionary = {"modo": String(id), "arcade": Juego.partida.get("arcade", {}), "victoria": false}
	if not Logros.comprobar_arcade(_partida.historia, Juego.meta, resumen).is_empty():
		_partida.guardar_historia()
