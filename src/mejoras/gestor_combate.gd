class_name GestorCombate
extends RefCounted

var jugador: Jugador
var exploits: GestorExploits
var edad: float = 0.0
var _campo: Array[Dictionary] = []
var _siguiente_estela: float = 0.0
var _siguiente_tick: float = 0.0
var _tocado_dash: Dictionary = {}
var _invocaciones: Array[Invocacion] = []
var _drones: int = 0
var _torreta: float = 0.0
var _tormenta: float = 0.0
var _automatico: float = 0.0
var _red: float = 0.0
var _carrera: float = 0.0
var _disipador: float = 0.0
var estado_beta: StringName = &""
## Exclusivos de clase: golpes contados para Avalancha, Corazón frío encendido y enemigos contados por DDoS.
var golpes_avalancha: int = 0
var _corazon: bool = false
var _ddos: int = -1
## Revisión 8Q (P2-4): curación por robo de vida que queda disponible (cubo de DatosCombate.ROBO_TOPE; empieza lleno).
var _robo_disponible: float = 0.0
var _robo_listo: bool = false
## V2-3 (consumible congelar_reloj): segundos en los que las balas enemigas van frenadas.
var _reloj_balas: float = 0.0

func _init(dueno: Jugador, gestor: GestorExploits) -> void:
	jugador = dueno
	exploits = gestor
	exploits.cambiado.connect(_al_mejorar)
	exploits.reajustado.connect(_reajustar)

func activar() -> void:
	_al_mejorar(&"firewall_personal")
	_al_mejorar(&"tormenta")
	_al_mejorar(&"torreta")
	_automatico = DatosArtefactos.AUTO_INTERVALO
	_red = DatosSinergias.RED_INTERVALO

func _al_mejorar(id: StringName) -> void:
	match id:
		&"firewall_personal":
			var intervalo: float = exploits.valor(id)
			if intervalo > 0.0:
				Juego.partida["firewall_restante"] = minf(float(Juego.partida.get("firewall_restante", 0.0)), intervalo)
				jugador.salud.escudos = int(Juego.partida["firewall_restante"] <= 0.0)
		&"tormenta":
			var intervalo: float = exploits.valor(id)
			_tormenta = minf(_tormenta, intervalo) if _tormenta > 0.0 else intervalo
		&"torreta":
			var intervalo: float = exploits.valor(id)
			_torreta = minf(_torreta, intervalo) if _torreta > 0.0 else intervalo

## B-032: tras bajar o perder exploits (GestorExploits.fijar_niveles), cada efecto con estado propio queda como en su
## nivel nuevo; a nivel 0, como si nunca se hubiera tenido.
func _reajustar() -> void:
	_podar_invocaciones()
	if exploits.nivel(&"firewall_personal") > 0:
		_al_mejorar(&"firewall_personal")
	else:
		Juego.partida["firewall_restante"] = 0.0
		jugador.salud.escudos = 0
	for id: StringName in [&"tormenta", &"torreta"]:
		if exploits.nivel(id) > 0:
			_al_mejorar(id)
	if exploits.nivel(&"tormenta") == 0:
		_tormenta = exploits.valor(&"tormenta")
	if exploits.nivel(&"torreta") == 0:
		_torreta = exploits.valor(&"torreta")
	_ddos = -1
	if exploits.nivel(&"ddos") == 0:
		jugador.estadisticas.quitar(&"ddos_activo")
	if _corazon:
		if exploits.nivel(&"corazon_frio") > 0:
			jugador.estadisticas.modificar(&"corazon_frio_activo", &"armadura", exploits.valor(&"corazon_frio"))
		else:
			_corazon = false
			jugador.estadisticas.quitar(&"corazon_frio_activo")
			jugador.estadisticas.quitar(&"corazon_frio_robo")
	if exploits.nivel(&"avalancha") == 0:
		golpes_avalancha = 0
	if exploits.nivel(&"estela_fuego") == 0:
		_campo.clear()
		_siguiente_estela = 0.0

## B-032: libera los drones por encima del nivel de `dron` y las torretas si ya no se tiene `torreta`.
func _podar_invocaciones() -> void:
	var drones: int = exploits.nivel(&"dron")
	var torretas: bool = exploits.nivel(&"torreta") > 0
	for i: int in range(_invocaciones.size() - 1, -1, -1):
		var invocacion: Invocacion = _invocaciones[i]
		if not is_instance_valid(invocacion) or invocacion.is_queued_for_deletion():
			_invocaciones.remove_at(i)
		elif (invocacion.dron and invocacion.indice >= drones) or (not invocacion.dron and not torretas):
			invocacion.queue_free()
			_invocaciones.remove_at(i)
	_drones = mini(_drones, drones)

func gastar_escudo() -> void:
	if exploits.nivel(&"firewall_personal") > 0:
		Juego.partida["firewall_restante"] = exploits.valor(&"firewall_personal")

func revivir() -> float:
	if not Contratos.permite_revivir():
		return 0.0
	var fraccion: float = exploits.valor(&"segunda_vida")
	if fraccion > 0.0 and not Juego.partida.get("segunda_vida_usada", false):
		Juego.partida["segunda_vida_usada"] = true
		return fraccion
	if DatosMeta.bono(&"defensa_reinicio") > 0.0 and not Juego.partida.get("reinicio_usado", false):
		Juego.partida["reinicio_usado"] = true
		return DatosMeta.bono(&"defensa_reinicio")
	return 0.0

func avanzar(delta: float) -> void:
	edad += delta
	_carrera = maxf(0.0, _carrera - delta)
	_disipador = maxf(0.0, _disipador - delta)
	var pendiente: float = float(Juego.partida.get("firewall_restante", 0.0))
	if pendiente > 0.0 and exploits.nivel(&"firewall_personal") > 0:
		Juego.partida["firewall_restante"] = maxf(0.0, pendiente - delta)
		if pendiente <= delta:
			jugador.salud.escudos = 1
			Efectos.disparar(&"escudo_recarga", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)
	jugador.salud.curar(exploits.valor(&"regenerar") * delta)
	_llenar_robo()
	_robo_disponible = minf(tope_robo(), _robo_disponible + tope_robo() * delta)
	_avanzar_exclusivos()
	if _reloj_balas > 0.0:
		_reloj_balas = maxf(0.0, _reloj_balas - delta)
		_frenar_balas_en_vuelo()
	_avanzar_estela()
	_avanzar_invocaciones(delta)
	if exploits.nivel(&"tormenta") > 0:
		_tormenta = maxf(0.0, _tormenta - delta)
		if _tormenta <= 0.0:
			var objetivos: Array[Enemigo] = enemigos()
			if not objetivos.is_empty():
				_tormenta = exploits.valor(&"tormenta")
				var objetivo: Enemigo = objetivos[Juego.rng.randi_range(0, objetivos.size() - 1)]
				_danar(objetivo, relativo(DatosExploits.RAYO_MULTIPLO))
				Efectos.disparar(&"exploit_tormenta", jugador.get_parent(), objetivo.global_position, Vector2.UP, objetivo.figura)
				_encadenar(objetivo, relativo(DatosExploits.RAYO_MULTIPLO), true)
	if DatosArtefactos.tiene(&"script_auto"):
		_automatico = maxf(0.0, _automatico - delta)
		if _automatico <= 0.0:
			var objetivo: Enemigo = cercano(jugador.global_position)
			if objetivo != null:
				_automatico = DatosArtefactos.AUTO_INTERVALO
				jugador.ataque_automatico(objetivo.global_position)

## Corazón frío (bajo 30 % de vida: armadura y robo de vida) y DDoS (cadencia por enemigo vivo).
func _avanzar_exclusivos() -> void:
	var frio: bool = exploits.nivel(&"corazon_frio") > 0 and jugador.salud.vida < jugador.salud.maxima() * DatosExploits.CORAZON_UMBRAL
	if frio != _corazon:
		_corazon = frio
		if frio:
			jugador.estadisticas.modificar(&"corazon_frio_activo", &"armadura", exploits.valor(&"corazon_frio"))
			jugador.estadisticas.modificar(&"corazon_frio_robo", &"robo_vida", DatosExploits.CORAZON_ROBO)
			Efectos.disparar(&"exploit_corazon_frio", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)
		else:
			jugador.estadisticas.quitar(&"corazon_frio_activo")
			jugador.estadisticas.quitar(&"corazon_frio_robo")
	if exploits.nivel(&"ddos") > 0:
		var cantidad: int = mini(DatosExploits.DDOS_MAXIMO, enemigos().size())
		if cantidad != _ddos:
			_ddos = cantidad
			jugador.estadisticas.modificar(&"ddos_activo", &"cadencia", 0.0, 1.0, exploits.valor(&"ddos") * cantidad)

## Revisión 8Q (P2-4): robo de vida (sanguijuela, Corazón frío) por `dano` hecho de verdad (sin el exceso sobre la vida
## que le quedaba al enemigo), con tope por segundo: como mucho ROBO_TOPE de la vida máxima por segundo. Devuelve lo curado.
func robar_vida(dano: float) -> float:
	_llenar_robo()
	var cura: float = minf(maxf(0.0, dano) * jugador.estadisticas.obtener(&"robo_vida"), _robo_disponible)
	if cura <= 0.0:
		return 0.0
	var antes: float = jugador.salud.vida
	jugador.salud.curar(cura)
	var curado: float = jugador.salud.vida - antes
	_robo_disponible = maxf(0.0, _robo_disponible - curado)
	return curado


## V2-3 (consumible congelar_reloj): frena las balas enemigas en el aire y las que salgan durante `duracion` segundos.
func frenar_balas(duracion: float) -> void:
	_reloj_balas = maxf(_reloj_balas, duracion)
	_frenar_balas_en_vuelo()


func _frenar_balas_en_vuelo() -> void:
	if not jugador.is_inside_tree():
		return
	for nodo: Node in jugador.get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		if not nodo.has_meta(&"frenada"):
			nodo.set_meta(&"frenada", true)
			(nodo as Proyectil).rapidez *= DatosConsumibles.RELOJ_BALAS


func reloj_activo() -> bool:
	return _reloj_balas > 0.0


## V2-3 (módulo parásito): curación que respeta el mismo tope por segundo que el robo de vida. Devuelve lo curado.
func curar_acotado(cantidad: float) -> float:
	_llenar_robo()
	var cura: float = minf(maxf(0.0, cantidad), _robo_disponible)
	if cura <= 0.0:
		return 0.0
	var antes: float = jugador.salud.vida
	jugador.salud.curar(cura)
	var curado: float = jugador.salud.vida - antes
	_robo_disponible = maxf(0.0, _robo_disponible - curado)
	return curado


func _llenar_robo() -> void:
	if not _robo_listo:
		_robo_listo = true
		_robo_disponible = tope_robo()


## Curación por robo de vida que cabe en un segundo.
func tope_robo() -> float:
	return jugador.salud.maxima() * DatosCombate.ROBO_TOPE


func corazon_activo() -> bool:
	return _corazon

func enemigos() -> Array[Enemigo]:
	var resultado: Array[Enemigo] = []
	var padre: Node = jugador.get_parent()
	if padre is Sala:
		for enemigo: Enemigo in (padre as Sala)._enemigos:
			if is_instance_valid(enemigo) and enemigo.salud.vida > 0.0:
				resultado.append(enemigo)
		return resultado
	for nodo: Node in jugador.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Enemigo = nodo as Enemigo
		if enemigo != null and enemigo.get_parent() == padre and enemigo.salud.vida > 0.0:
			resultado.append(enemigo)
	return resultado

func cercano(pos: Vector2, radio: float = INF, excluidos: Array[int] = [], solo_lag: bool = false) -> Enemigo:
	var limite: float = radio * radio
	var resultado: Enemigo
	for enemigo: Enemigo in enemigos():
		var distancia: float = pos.distance_squared_to(enemigo.global_position)
		if distancia >= limite or enemigo.get_instance_id() in excluidos or (solo_lag and not enemigo.salud.estados.tiene(&"lag")):
			continue
		if AreaDano.visible_entre(jugador, pos, enemigo.global_position):
			limite = distancia
			resultado = enemigo
	return resultado

## Revisión 8Q: daño de un múltiplo de datos para la clase de este jugador (`DatosArmas.dano_relativo`).
func relativo(multiplo: float) -> float:
	return DatosArmas.dano_relativo(multiplo, jugador.clase)


func _danar(enemigo: Enemigo, dano: float, estado: StringName = &"", periodico: bool = false) -> void:
	var golpe: Golpe = Golpe.new(dano, jugador)
	if periodico:
		golpe.etiquetas.append(&"periodico")
	if estado != &"":
		golpe.agregar_estado(estado)
	enemigo.salud.recibir(golpe)

func _onda(pos: Vector2, radio: float, dano: float, estado: StringName = &"") -> void:
	for enemigo: Enemigo in enemigos():
		if pos.distance_squared_to(enemigo.global_position) <= radio * radio and AreaDano.visible_entre(jugador, pos, enemigo.global_position):
			_danar(enemigo, dano, estado)

func _encadenar(objetivo: Enemigo, dano: float, solo_superconductor: bool, previos: Array[int] = []) -> void:
	var superconductor: bool = exploits.sinergias.tiene(&"superconductor") and objetivo.salud.estados.tiene(&"lag")
	if not superconductor and solo_superconductor:
		return
	var excluidos: Array[int] = previos.duplicate()
	excluidos.append(objetivo.get_instance_id())
	var desde: Vector2 = objetivo.global_position
	var saltos: int = DatosSinergias.SALTOS_MAXIMOS if superconductor else DatosExploits.ARCO_SALTOS
	for _indice: int in range(saltos):
		var vecino: Enemigo = cercano(desde, DatosExploits.RAYO_RADIO, excluidos, superconductor)
		if vecino == null:
			break
		excluidos.append(vecino.get_instance_id())
		Efectos.arco_electrico(jugador.get_parent() as Node2D, desde, vecino.global_position)
		Efectos.disparar(&"sinergia_superconductor" if superconductor else &"exploit_arco", jugador.get_parent(), vecino.global_position)
		desde = vecino.global_position
		_danar(vecino, dano * (1.0 if superconductor else DatosExploits.ARCO_FACTOR))

func _estados_ataque(golpe: Golpe) -> void:
	for id: StringName in DatosExploits.ESTADOS_ATAQUE:
		var probabilidad: float = exploits.valor(id)
		if probabilidad > 0.0 and Juego.rng.randf() < probabilidad:
			golpe.agregar_estado(DatosExploits.ESTADOS_ATAQUE[id])
	if estado_beta != &"":
		golpe.agregar_estado(estado_beta)
	if golpe.critico and DatosArtefactos.tiene(&"nucleo_frio"):
		golpe.agregar_estado(&"lag")

func preparar(golpe: Golpe, enemigo: Enemigo) -> void:
	if enemigo is Jefe:
		golpe.dano *= 1.0 + DatosMeta.bono(&"ataque_dano_jefes")
	var estados: Estados = enemigo.salud.estados
	if estados.tiene(&"lag"):
		golpe.dano *= 1.0 + exploits.valor(&"congelar_proceso")
	if estados.congelado():
		golpe.dano *= 1.0 + exploits.valor(&"permafrost")
	golpe.perforacion = maxf(golpe.perforacion, exploits.valor(&"rompeguardias"))
	if golpe.etiquetas.has(&"ataque"):
		_estados_ataque(golpe)
	var cargas: int = roundi(exploits.valor(&"inyeccion_letal"))
	if cargas > 1:
		for efecto: Dictionary in golpe.estados:
			if efecto["id"] == &"corrupto":
				efecto["maximo"] = cargas
	_preparar_clase(golpe, enemigo)
	jugador.firmware.preparar(golpe, enemigo)
	if golpe.critico and estados.tiene(&"corrupto") and exploits.sinergias.tiene(&"dia_cero"):
		golpe.dano *= DatosSinergias.DIA_CERO_FACTOR
		golpe.agregar_estado(&"corrupto", estados.duracion_corrupto() + DatosSinergias.DIA_CERO_EXTENSION)

## V2-4: pasiva del Phreaker (+daño a aturdidos o con Lag, Retroalimentación), Blue box (aturdir al atacar), Acople
## (aturdidos más largos) y SIGKILL (más daño a los marcados de la Daemonista).
func _preparar_clase(golpe: Golpe, enemigo: Enemigo) -> void:
	var estados: Estados = enemigo.salud.estados
	var resonancia: float = DatosPersonajes.resonancia(jugador.clase)
	if resonancia > 0.0 and (estados.tiene(&"aturdido") or estados.tiene(&"lag")):
		golpe.dano *= 1.0 + resonancia + exploits.valor(&"retroalimentacion")
	if golpe.etiquetas.has(&"ataque") and exploits.nivel(&"blue_box") > 0 and Juego.rng.randf() < exploits.valor(&"blue_box"):
		golpe.agregar_estado(&"aturdido", DatosPersonajes.BLUE_BOX_ATURDIDO)
	var acople: float = exploits.valor(&"acople")
	if acople > 0.0:
		for efecto: Dictionary in golpe.estados:
			if efecto["id"] == &"aturdido" and not efecto.get("acople", false):
				efecto["duracion"] = float(efecto.get("duracion", 0.0)) * (1.0 + acople)
				efecto["acople"] = true
	if jugador.procesos != null and jugador.procesos.marcado(enemigo):
		golpe.dano *= 1.0 + exploits.valor(&"sigkill")


func ejecutar_umbral(golpe: Golpe, enemigo: Enemigo) -> bool:
	return golpe.dano > 0.0 and not golpe.etiquetas.has(&"periodico") and not enemigo is Jefe and enemigo.salud.vida < enemigo.salud.maxima() * exploits.valor(&"ejecutar")

func confirmar(golpe: Golpe, enemigo: Enemigo, dano: float, choque: bool) -> void:
	if choque:
		_onda(enemigo.global_position, DatosSinergias.CHOQUE_RADIO, relativo(DatosSinergias.CHOQUE_MULTIPLO))
		Efectos.disparar(&"sinergia_choque_termico", jugador.get_parent(), enemigo.global_position)
	if golpe.ejecutar:
		Efectos.disparar(&"exploit_ejecutar", jugador.get_parent(), enemigo.global_position)
	jugador.firmware.confirmar(golpe, enemigo, dano)
	# V2-4: la orden de la consola marca al blanco (los procesos de la Daemonista concentran su fuego en él).
	if golpe.etiquetas.has(&"marca") and jugador.procesos != null and enemigo.salud.vida > 0.0:
		jugador.procesos.marcar(enemigo)
	# V2-4: partículas de golpe de la skin (la de serie usa las de siempre).
	if dano > 0.0 and golpe.etiquetas.has(&"ataque") and jugador.skin != DatosSkins.POR_DEFECTO:
		Efectos.particulas(StringName(DatosSkins.datos(jugador.skin)["particulas"]), enemigo.global_position)
	if dano <= 0.0 or not golpe.etiquetas.has(&"ataque"):
		return
	if golpe.critico and exploits.sinergias.tiene(&"dia_cero") and enemigo.salud.estados.tiene(&"corrupto"):
		Efectos.disparar(&"sinergia_dia_cero", jugador.get_parent(), enemigo.global_position)
	if exploits.nivel(&"avalancha") > 0:
		golpes_avalancha += 1
		if golpes_avalancha % DatosExploits.AVALANCHA_GOLPES == 0:
			_onda(enemigo.global_position, DatosExploits.AVALANCHA_RADIO, relativo(exploits.valor(&"avalancha")))
			Efectos.disparar(&"exploit_avalancha", jugador.get_parent(), enemigo.global_position)
	var probabilidad: float = exploits.valor(&"arco")
	if probabilidad > 0.0 and Juego.rng.randf() < probabilidad:
		_encadenar(enemigo, dano, false)

func muerte_enemigo(enemigo: Enemigo) -> void:
	jugador.firmware.al_matar(enemigo)
	# V2-4 (Huérfanos): al caer un marcado, la marca salta al más cercano y la habilidad se recarga antes.
	if jugador.procesos != null and jugador.procesos.marcado(enemigo):
		jugador.procesos.desmarcar(enemigo)
		if exploits.nivel(&"huerfanos") > 0:
			jugador.habilidad_restante = maxf(0.0, jugador.habilidad_restante - exploits.valor(&"huerfanos"))
			var fuera: Array[int] = [enemigo.get_instance_id()]
			var vecino: Enemigo = cercano(enemigo.global_position, DatosPersonajes.PROCESO_RADIO, fuera)
			if vecino != null:
				jugador.procesos.marcar(vecino)
	if exploits.nivel(&"persistencia") > 0 and jugador.ataque_invisible:
		jugador.camuflaje = maxf(jugador.camuflaje, exploits.valor(&"persistencia"))
	if DatosArtefactos.tiene(&"cable_rojo"):
		jugador.habilidad_restante = maxf(0.0, jugador.habilidad_restante - DatosArtefactos.RECARGA)
	var combustion: float = relativo(exploits.valor(&"combustion"))
	if combustion > 0.0 and enemigo.salud.estados.tiene(&"quemado"):
		_onda(enemigo.global_position, DatosExploits.COMBUSTION_RADIO, combustion)
		Efectos.disparar(&"exploit_combustion", jugador.get_parent(), enemigo.global_position)
	var radio_virus: float = exploits.valor(&"virus")
	if radio_virus > 0.0 and enemigo.salud.estados.tiene(&"corrupto"):
		_onda(enemigo.global_position, radio_virus, 0.0, &"corrupto")
		Efectos.disparar(&"exploit_virus", jugador.get_parent(), enemigo.global_position)

func al_recibir(golpe: Golpe) -> void:
	var espinas: float = relativo(exploits.valor(&"espinas"))
	if espinas > 0.0 and is_instance_valid(golpe.origen) and golpe.origen is Enemigo:
		_danar(golpe.origen as Enemigo, espinas, &"corrupto")
		Efectos.disparar(&"exploit_espinas", jugador.get_parent(), (golpe.origen as Enemigo).global_position)
	if _disipador <= 0.0 and exploits.sinergias.tiene(&"disipador"):
		_disipador = DatosSinergias.DISIPADOR_RECARGA
		_onda(jugador.global_position, DatosSinergias.DISIPADOR_RADIO, relativo(DatosSinergias.DISIPADOR_MULTIPLO), &"quemado")
		Efectos.disparar(&"sinergia_disipador", jugador.get_parent(), jugador.global_position)

func iniciar_dash() -> void:
	_tocado_dash.clear()
	_siguiente_estela = 0.0

func consumir_carrera() -> bool:
	if _carrera <= 0.0 or not exploits.sinergias.tiene(&"condicion_carrera"):
		return false
	_carrera = 0.0
	Efectos.disparar(&"sinergia_carrera", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)
	return true

func avanzar_dash(desde: Vector2, hasta: Vector2, delta: float) -> void:
	var dano: float = relativo(exploits.valor(&"dash_golpe"))
	if dano > 0.0:
		var radio_cuad: float = DatosExploits.DASH_RADIO * DatosExploits.DASH_RADIO
		for enemigo: Enemigo in enemigos():
			var id: int = enemigo.get_instance_id()
			if _tocado_dash.has(id):
				continue
			var punto: Vector2 = punto_segmento(enemigo.global_position, desde, hasta)
			if enemigo.global_position.distance_squared_to(punto) <= radio_cuad and AreaDano.visible_entre(jugador, punto, enemigo.global_position):
				_tocado_dash[id] = true
				_danar(enemigo, dano)
				Efectos.disparar(&"exploit_dash_golpe", jugador.get_parent(), enemigo.global_position)
	if exploits.nivel(&"estela_fuego") > 0:
		_siguiente_estela -= delta
		if _siguiente_estela <= 0.0:
			_siguiente_estela += DatosExploits.ESTELA_PASO
			_campo.append({"pos": desde, "vence": edad + DatosExploits.ESTELA_DURACION})
			Particulas.lanzar(jugador.get_parent(), &"fuego", desde)

func acabar_dash() -> void:
	if exploits.sinergias.tiene(&"condicion_carrera"):
		_carrera = DatosSinergias.CARRERA_VENTANA
	var dano: float = relativo(exploits.valor(&"dash_onda"))
	if dano <= 0.0:
		return
	Efectos.disparar(&"exploit_dash_onda", jugador.get_parent(), jugador.global_position)
	var golpeados: Array[int] = []
	var conductor: Enemigo
	var radio_onda: float = DatosExploits.ONDA_RADIO * DatosExploits.ONDA_RADIO
	for enemigo: Enemigo in enemigos():
		if jugador.global_position.distance_squared_to(enemigo.global_position) <= radio_onda and AreaDano.visible_entre(jugador, jugador.global_position, enemigo.global_position):
			golpeados.append(enemigo.get_instance_id())
			_danar(enemigo, dano)
			if enemigo.salud.estados.tiene(&"lag") and conductor == null:
				conductor = enemigo
	if conductor != null:
		_encadenar(conductor, dano, true, golpeados)

func _avanzar_estela() -> void:
	if _campo.is_empty() or edad < _siguiente_tick:
		return
	_siguiente_tick = edad + DatosExploits.ESTELA_TICK
	for i: int in range(_campo.size() - 1, -1, -1):
		if _campo[i]["vence"] <= edad:
			_campo.remove_at(i)
	var radio_estela: float = DatosExploits.ESTELA_RADIO * DatosExploits.ESTELA_RADIO
	for enemigo: Enemigo in enemigos():
		for punto: Dictionary in _campo:
			if enemigo.global_position.distance_squared_to(punto["pos"]) <= radio_estela and AreaDano.visible_entre(jugador, punto["pos"], enemigo.global_position):
				_danar(enemigo, relativo(exploits.valor(&"estela_fuego")) * DatosExploits.ESTELA_TICK, &"quemado", true)
				break

func dibujar_estela() -> void:
	for punto: Dictionary in _campo:
		var local: Vector2 = jugador.to_local(punto["pos"])
		jugador.draw_circle(local, DatosExploits.ESTELA_RADIO, Color("#ff9a3c", 0.22))
		jugador.draw_arc(local, DatosExploits.ESTELA_RADIO, 0.0, TAU, 16, Color("#ffcf70", 0.45), 1.2)

func golpe_invocacion(dano: float) -> Golpe:
	var golpe: Golpe = Golpe.new(dano * (1.0 + exploits.valor(&"botnet")), jugador)
	if exploits.nivel(&"botnet") > 0:
		_estados_ataque(golpe)
	if exploits.sinergias.tiene(&"enjambre"):
		golpe.agregar_estado(&"corrupto")
	return golpe

func _invocar(dron: bool, indice: int) -> void:
	var invocacion: Invocacion = Invocacion.new()
	invocacion.gestor = self
	invocacion.dron = dron
	invocacion.indice = indice
	# V2-1: la torreta nace en un sitio libre (el dron orbita: no se posa).
	var sitio: Vector2 = jugador.global_position if dron else Sala.libre_para(jugador, jugador.global_position)
	invocacion.position = jugador.position + (sitio - jugador.global_position)
	jugador.get_parent().add_child(invocacion)
	_invocaciones.append(invocacion)

func _avanzar_invocaciones(delta: float) -> void:
	while _drones < exploits.nivel(&"dron"):
		_invocar(true, _drones)
		_drones += 1
	if exploits.nivel(&"torreta") > 0:
		_torreta -= delta
		if _torreta <= 0.0:
			_torreta += exploits.valor(&"torreta")
			_invocar(false, 0)
	_podar_invocaciones()
	if exploits.sinergias.tiene(&"red_en_malla"):
		_red -= delta
		if _red <= 0.0:
			_red += DatosSinergias.RED_INTERVALO
			_red_golpear()

func _red_golpear() -> void:
	var desde: Vector2 = jugador.global_position
	var objetivos: Array[Enemigo] = enemigos()
	var tocados: Dictionary = {}
	var primera: bool = true
	# V2-4: los procesos de la Daemonista también son nodos de la malla.
	var nodos: Array[Node2D] = []
	nodos.assign(_invocaciones)
	if jugador.procesos != null:
		nodos.append_array(jugador.procesos.nodos_activos())
	for invocacion: Node2D in nodos:
		var hasta: Vector2 = invocacion.global_position
		if not AreaDano.visible_entre(jugador, desde, hasta):
			continue
		Efectos.arco_electrico(jugador.get_parent() as Node2D, desde, hasta)
		if primera:
			Efectos.disparar(&"sinergia_red_malla", jugador.get_parent(), hasta)
			primera = false
		else:
			Particulas.lanzar(jugador.get_parent(), &"rayo", hasta)
		for enemigo: Enemigo in objetivos:
			var id: int = enemigo.get_instance_id()
			if not tocados.has(id) and enemigo.global_position.distance_to(punto_segmento(enemigo.global_position, desde, hasta)) <= DatosSinergias.RED_ANCHO:
				tocados[id] = true
				_danar(enemigo, relativo(DatosSinergias.RED_MULTIPLO))

static func punto_segmento(pos: Vector2, desde: Vector2, hasta: Vector2) -> Vector2:
	return desde if desde == hasta else Geometry2D.get_closest_point_to_segment(pos, desde, hasta)
