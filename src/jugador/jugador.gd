class_name Jugador
extends CharacterBody2D

var clase: StringName = &"rompehielos"
## Arma y habilidad elegidas en el portal (GDD §14.6). Vacías: las de Juego.partida o las de base.
var arma: StringName = &""
var habilidad_id: StringName = &""
var control: ControlFuente
var estadisticas: Estadisticas
var salud: Salud
var frente: Vector2 = Vector2.RIGHT
var habilidad_restante: float = 0.0
var dash_disponibles: int = 0
var dash_recarga: float = 0.0
var camuflaje: float = 0.0
var causa_muerte: StringName = &""
## Contadores para las reglas de desafío (sin dash, solo habilidad).
var dashes_hechos: int = 0
var ataques_hechos: int = 0
## Habilidades de clase usadas en esta sala (informe del bot, B-017).
var habilidades_usadas: int = 0

var _ataque: AccionClase
var _habilidad: AccionClase
var gestor: GestorExploits
var mejoras: GestorCombate
## V2-3: arma equipada con rareza, módulos y legendario.
var firmware: GestorArma
## V2-3 (consumible humo): segundos que quedan de humo (invisible e invulnerable a balas).
var humo: float = 0.0
## V2.2: veces que se cambió de ranura de arma (informe y pruebas).
var cambios_arma: int = 0
var _factor_ataque: float = 1.0
## V2.5: true mientras corre un ataque repetido (eco, fork fantasma): el arma no avanza su estado propio (serie de los
## guanteletes, ondas del módem, Jitter de Ping) ni gasta recursos limitados (balizas), que son del ataque real.
## También lo pone el artefacto script_auto (B-058).
var ataque_repetido: bool = false
var _duplicar_dagas: bool = false
var _datos: Dictionary
var _ataque_restante: float = 0.0
var _buffer_ataque: float = 0.0
var _buffer_habilidad: float = 0.0
var _buffer_dash: float = 0.0
var _dash_restante: float = 0.0
var _embestida_restante: float = 0.0
var _direccion_impulso: Vector2 = Vector2.ZERO
var _embestida: AreaDano
var _golpes_dagas: int = 0
var _intervalo_dagas: float = 0.0
var _critico_camuflaje: bool = false
var _arco_visible: float = 0.0
var _arco_rumbo: Vector2 = Vector2.RIGHT
## Modificadores con fecha de caducidad (Grito de guerra...): fuente → segundos que quedan.
var temporales: Dictionary[StringName, float] = {}
## El último ataque empezó estando invisible (Persistencia).
var ataque_invisible: bool = false
## Disparos hechos (Macro).
var disparos_hechos: int = 0
var _movimiento: Vector2 = Vector2.ZERO
var _empuje: Vector2 = Vector2.ZERO
## Sprite de NULL según clase y arma (null si no carga: se dibuja el marcador).
var figura: Figura
var _estela_reloj: float = 0.0
var _anim_ataque: float = 0.0
var _cura_reloj: float = 0.0
## Sprite del golpe en arco (lo cambian las armas que dibujan su propio efecto; vacío = ninguno).
var efecto_tajo: StringName = &"tajo"
## V2-4: procesos permanentes de la Daemonista (null en las demás clases) y skin equipada de la clase.
var procesos: Procesos
var skin: StringName = DatosSkins.POR_DEFECTO
## V2.1: retícula de apuntado con mando.
var reticula: Reticula
## V2.2: tiempo que queda de la animación «habilidad».
var anim_habilidad: float = 0.0


func _ready() -> void:
	if arma == &"":
		arma = StringName(Juego.partida.get("arma", ""))
		# V2.2: en partida vale cualquier arma encontrada (DatosArmas.arma_usable); una de otra clase solo si la partida
		# es de esta clase (la recogió este NULL), si no, la de base como antes.
		if StringName(Juego.partida.get("clase", "")) != clase and not (DatosArmas.ARMAS.has(arma) and DatosArmas.ARMAS[arma]["clase"] == clase):
			arma = &""
	if habilidad_id == &"":
		habilidad_id = StringName(Juego.partida.get("habilidad_clase", ""))
	_datos = DatosArmas.combinar(clase, arma, habilidad_id)
	arma = _datos["arma"]
	habilidad_id = _datos["habilidad_id"]
	_ataque = load(_datos["ataque_script"]).new()
	_habilidad = load(_datos["habilidad_script"]).new()
	estadisticas = Estadisticas.new({
		&"invulnerabilidad": DatosCombate.INVULNERABILIDAD_JUGADOR,
		&"alcance": _datos["alcance"], &"arco": _datos["arco"], &"area": 1.0,
		&"proyectiles": 1, &"proyectiles_fork": DatosClases.FORK_CANTIDAD,
		&"golpes_dagas": DatosClases.DAGAS_GOLPES, &"xp": 1.0, &"bits": 1.0, &"distancia_cuchilla": DatosArmas.CUCHILLA_DISTANCIA,
		&"vida_max": _datos["vida"], &"armadura": _datos["armadura"], &"dash_cargas": _datos["dash_cargas"],
	})
	estadisticas.con_suelos = true
	estadisticas.modificar(&"clase", &"critico", _datos["critico_extra"])
	salud = Salud.new(estadisticas)
	salud.agotada.connect(_intentar_revivir)
	salud.danado.connect(_al_recibir)
	salud.muerto.connect(_al_morir)
	salud.curado.connect(_al_curar)
	salud.escudo_consumido.connect(_al_romper_escudo)
	salud.estados.aplicado.connect(_al_aplicar_estado)
	salud.estados.congelado_nuevo.connect(_al_congelar)
	salud.estados.acabado.connect(_al_acabar_estado)
	_preparar_estados()
	Eventos.sinergia_activada.connect(_al_activar_sinergia)
	dash_disponibles = dash_maximo()
	collision_layer = DatosCombate.JUGADOR
	collision_mask = DatosCombate.MUNDO
	var circulo: CircleShape2D = CircleShape2D.new()
	circulo.radius = DatosClases.RADIO
	var forma: CollisionShape2D = CollisionShape2D.new()
	forma.shape = circulo
	add_child(forma)
	add_to_group(DatosCombate.GRUPO_JUGADOR)
	gestor = GestorExploits.new(estadisticas, clase)
	gestor.modo = _datos["modo"]
	mejoras = GestorCombate.new(self, gestor)
	firmware = GestorArma.new(self)
	var equipada: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	equipada["base"] = String(arma)
	firmware.equipar(equipada)
	salud.escudo_consumido.connect(mejoras.gastar_escudo)
	if DatosPersonajes.tiene_procesos(clase):
		procesos = Procesos.crear(self)
	gestor.cambiado.connect(_al_mejorar)
	Eventos.nivel_subido.connect(_aplicar_nivel)
	Eventos.nivel_subido.connect(_al_subir_nivel)
	# V2-1: se ordena por los pies de su Figura (OrdenDibujo).
	OrdenDibujo.preparar(self)
	figura = Figura.crear(self, Arte.id_jugador(clase, arma), DatosArte.PIE_JUGADOR)
	if figura != null:
		# Fase 6: las clases de sprite oscuro (Rootkit) llevan más contorno, el sprite algo realzado y luz propia.
		var realce: Dictionary = DatosArte.REALCE_CLASE.get(clase, {})
		figura.contorno(DatosArte.CONTORNO_JUGADOR, float(realce.get("contorno", DatosArte.CONTORNO_JUGADOR_ALFA)))
		if realce.has("brillo"):
			figura.sprite.self_modulate = DatosArte.hdr(float(realce["brillo"]))
		if realce.has("luz"):
			Luces.crear(self, StringName(realce["luz"]))
	aplicar_skin(DatosSkins.skin_de(Guardado.historia, clase, Juego.meta))
	reticula = Reticula.crear(self)


## V2-4: equipa una skin en la Figura (paleta por shader; no-op sin pantalla) y la guarda para estela, luz y partículas.
func aplicar_skin(id: StringName) -> void:
	skin = id if DatosSkins.existe(id) else DatosSkins.POR_DEFECTO
	if figura != null:
		figura.aplicar_skin(skin, DatosSkins.visor_elegido(Guardado.historia))


## V2-3: equipa un arma con rareza (otra base de la clase cambia el ataque, el alcance, el arco y el sprite).
func cambiar_arma(nueva: Dictionary) -> void:
	var limpia: Dictionary = DatosRarezasArma.normalizar(clase, nueva)
	var base: StringName = StringName(limpia["base"])
	Juego.partida["arma"] = String(base)
	Juego.partida["arma_rareza"] = limpia["rareza"]
	Juego.partida["arma_modulos"] = limpia["modulos"].duplicate()
	Juego.partida["arma_legendario"] = limpia["legendario"]
	if base != arma:
		arma = base
		_datos = DatosArmas.combinar(clase, arma, habilidad_id)
		_ataque = load(_datos["ataque_script"]).new()
		_golpes_dagas = 0
		estadisticas.fijar_base(&"alcance", float(_datos["alcance"]))
		estadisticas.fijar_base(&"arco", float(_datos["arco"]))
		gestor.modo = _datos["modo"]
		if figura != null:
			figura.configurar(Arte.id_jugador(clase, arma))
	firmware.equipar(limpia)


func aplicar_artefacto(id: StringName) -> void:
	match id:
		&"parche_beta":
			# Azar propio de la sala (revisión X4, P3-6): Sala._ready lo aplica tras guardar la entrada y no debe
			# mover Juego.rng (al continuar desde un punto de control el combate seguiría otra secuencia).
			# (7AF: misma semilla que antes vía Juego.rng_mundo; el contrato solo deja crear RNG en juego.gd.)
			var azar: RandomNumberGenerator = Juego.rng_mundo(int(Juego.partida.get("zona", 1)),
				int(Juego.partida.get("nodo", 0)) + DatosMapa.FLUJO_PARCHE_BETA)
			mejoras.estado_beta = DatosArtefactos.ESTADOS[azar.randi_range(0, DatosArtefactos.ESTADOS.size() - 1)]
		&"ventilador":
			estadisticas.modificar(id, &"velocidad", 0, 1, DatosArtefactos.VELOCIDAD)
			estadisticas.modificar(id, &"deteccion", 0, DatosArtefactos.DETECCION)
		&"bateria":
			estadisticas.modificar(id, &"dano", 0, 1, DatosArtefactos.DANO)
			estadisticas.modificar(id, &"vida_max", 0, DatosArtefactos.VIDA)
		&"cursor_dorado":
			estadisticas.modificar(id, &"bits", 0, 1, DatosArtefactos.BITS)
			estadisticas.modificar(id, &"dano_recibido", 0, 1, DatosArtefactos.DANO_RECIBIDO)

func _input(evento: InputEvent) -> void:
	if control != null:
		control.recibir_evento(evento)


## Datos de combate efectivos (clase + arma + habilidad).
func datos_combate() -> Dictionary:
	return _datos


func dash_maximo() -> int:
	return maxi(0, roundi(estadisticas.obtener(&"dash_cargas")))


func _physics_process(delta: float) -> void:
	if salud.vida <= 0.0:
		return
	salud.avanzar(delta)
	if salud.vida <= 0.0:
		return
	control.leer(self)
	frente = control.punteria
	_avanzar_relojes(delta)
	mejoras.avanzar(delta)
	firmware.avanzar(delta)
	_ataque.avanzar(self, delta)
	if control.objeto_nuevo:
		Consumibles.usar(self)
	# V2.2: cambiar entre las dos ranuras de arma (acción cambiar_arma: Q, rueda, L1/R1).
	if control.cambiar_arma_nuevo:
		alternar_arma()
	if salud.vida <= 0.0:
		return
	if control.ataque_nuevo:
		_buffer_ataque = DatosClases.BUFFER
	if control.habilidad_nueva:
		_buffer_habilidad = DatosClases.BUFFER
	if control.dash_nuevo:
		_buffer_dash = DatosClases.BUFFER

	var puede_actuar: bool = salud.estados.factor_velocidad() > 0.0
	# V2.2: contramedidas (forcejear rompe el hielo; quieto, la corrupción se gasta antes).
	if control.movimiento != Vector2.ZERO:
		salud.estados.forcejear(delta)
	else:
		salud.estados.calmar(delta)
	if puede_actuar and _buffer_dash > 0.0 and dash_disponibles > 0 and _dash_restante <= 0.0:
		_iniciar_dash()
	if _dash_restante > 0.0:
		_avanzar_dash(delta)
	elif _embestida_restante > 0.0:
		_avanzar_embestida(delta)
	else:
		if puede_actuar:
			if _buffer_habilidad > 0.0 and habilidad_restante <= 0.0 and not salud.estados.silenciado():
				_usar_habilidad()
			if _embestida_restante <= 0.0:
				_procesar_ataque(delta)
		if _embestida_restante > 0.0:
			_avanzar_embestida(delta)
		else:
			_caminar(delta)
	queue_redraw()


func _avanzar_relojes(delta: float) -> void:
	_buffer_ataque = maxf(0.0, _buffer_ataque - delta)
	_buffer_habilidad = maxf(0.0, _buffer_habilidad - delta)
	_buffer_dash = maxf(0.0, _buffer_dash - delta)
	habilidad_restante = maxf(0.0, habilidad_restante - delta)
	_ataque_restante = maxf(0.0, _ataque_restante - delta)
	_arco_visible = maxf(0.0, _arco_visible - delta)
	_anim_ataque = maxf(0.0, _anim_ataque - delta)
	anim_habilidad = maxf(0.0, anim_habilidad - delta)
	_cura_reloj = maxf(0.0, _cura_reloj - delta)
	camuflaje = maxf(0.0, camuflaje - delta)
	humo = maxf(0.0, humo - delta)
	for fuente: StringName in temporales.keys():
		temporales[fuente] -= delta
		if temporales[fuente] <= 0.0:
			temporales.erase(fuente)
			estadisticas.quitar(fuente)
	if dash_disponibles < dash_maximo():
		dash_recarga -= delta
		while dash_disponibles < dash_maximo() and dash_recarga <= 0.0:
			dash_disponibles += 1
			dash_recarga += DatosClases.DASH_RECARGA * estadisticas.obtener(&"dash_recarga")
		if dash_disponibles == dash_maximo():
			dash_recarga = 0.0
	elif dash_disponibles > dash_maximo():
		dash_disponibles = dash_maximo()


func _caminar(delta: float) -> void:
	var objetivo: Vector2 = movimiento_efectivo() * float(_datos["velocidad"]) * estadisticas.obtener(&"velocidad") * salud.estados.factor_velocidad()
	var ritmo: float = DatosClases.FRENADO if objetivo == Vector2.ZERO else DatosClases.ACELERACION
	_movimiento = _movimiento.move_toward(objetivo, ritmo * delta)
	_empuje = _empuje.move_toward(Vector2.ZERO, DatosCombate.EMPUJE_FRENADO * delta)
	velocity = _movimiento + _empuje
	move_and_slide()


func _iniciar_dash() -> void:
	_buffer_dash = 0.0
	if dash_disponibles == dash_maximo():
		dash_recarga = DatosClases.DASH_RECARGA * estadisticas.obtener(&"dash_recarga")
	dash_disponibles -= 1
	dashes_hechos += 1
	_dash_restante = DatosClases.DASH_DURACION
	_direccion_impulso = movimiento_efectivo().normalized() if control.movimiento != Vector2.ZERO else frente
	salud.invulnerable = true
	# V2.2: el dash apaga la quemadura.
	salud.estados.apagar_quemado()
	_golpes_dagas = 0
	mejoras.iniciar_dash()
	firmware.al_dash()
	if _ataque_restante <= DatosClases.ATAQUE_RECUPERACION:
		_ataque_restante = 0.0
	_terminar_embestida()
	_empuje = Vector2.ZERO
	Efectos.disparar(&"jugador_dash", get_parent(), global_position, _direccion_impulso, figura)
	if figura != null:
		figura.animar(&"dash", true)


func _avanzar_dash(delta: float) -> void:
	var paso: float = minf(delta, _dash_restante)
	_dash_restante = maxf(0.0, _dash_restante - delta)
	var rapidez: float = DatosClases.DASH_DISTANCIA / DatosClases.DASH_DURACION
	var desde: Vector2 = global_position
	move_and_collide(_direccion_impulso * rapidez * paso)
	mejoras.avanzar_dash(desde, global_position, paso)
	if is_zero_approx(_dash_restante):
		_dash_restante = 0.0
		salud.invulnerable = false
		mejoras.acabar_dash()


func _procesar_ataque(delta: float) -> void:
	if _golpes_dagas > 0:
		_intervalo_dagas -= delta
		if _intervalo_dagas <= 0.0:
			_tajo(true)
			if _duplicar_dagas:
				_tajo(true)
			_golpes_dagas -= 1
			_intervalo_dagas += DatosClases.DAGAS_INTERVALO
		return
	if _ataque_restante > 0.0 or (not control.ataque_pulsado and _buffer_ataque <= 0.0):
		return
	_buffer_ataque = 0.0
	_ataque_restante = 1.0 / maxf(0.01, float(_datos["cadencia"]) * estadisticas.obtener(&"cadencia"))
	atacar_una_vez()


## Un ataque del arma con sus módulos (V2-3: carga, desfase y kernel panic antes; eco y fork fantasma después).
func atacar_una_vez() -> void:
	ataques_hechos += 1
	ataque_invisible = camuflaje > 0.0
	_anim_ataque = DatosArte.ATAQUE_ANIMACION
	if figura != null:
		figura.animar(&"atacar", true)
	_factor_ataque = firmware.antes_de_atacar()
	_ataque.ejecutar(self)
	_duplicar_dagas = DatosArtefactos.tiene(&"disco_rayado") and Juego.rng.randf() < DatosArtefactos.REPETICION
	if _duplicar_dagas:
		_ataque.ejecutar(self)
	_factor_ataque = 1.0
	firmware.tras_atacar()
	_sentir_disparo()


## V2.2: lo que se siente al disparar según el tipo de arma (retroceso y sacudida; DatosArmasBotin.SENSACION).
func _sentir_disparo() -> void:
	var fila: Dictionary = DatosArmasBotin.SENSACION.get(DatosArmasBotin.tipo_de(arma), {})
	if fila.is_empty():
		return
	_empuje -= frente * float(fila["retroceso"])
	if float(fila["sacudida"]) > 0.0 and is_inside_tree():
		Efectos.sacudir(float(fila["sacudida"]), DatosArmasBotin.SACUDIDA_DURACION)


## V2.2: retroceso puntual de un arma (el cañón de riel al soltar).
func retroceder(fuerza: float) -> void:
	_empuje -= frente * fuerza


## V2.2: cambia entre las dos ranuras de arma: la de la segunda pasa a la mano y la de la mano a la segunda (con sus
## módulos). Un instante sin atacar (CAMBIO_TIEMPO). Devuelve false si la segunda ranura está vacía.
func alternar_arma() -> bool:
	var otra: Dictionary = Juego.partida.get("arma_2", {})
	if otra.is_empty() or not DatosArmasBotin.existe(StringName(otra.get("base", ""))):
		return false
	var actual: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	cambiar_arma(otra)
	Juego.partida["arma_2"] = actual
	_ataque_restante = maxf(_ataque_restante, DatosArmasBotin.CAMBIO_TIEMPO)
	_golpes_dagas = 0
	cambios_arma += 1
	var informe: Dictionary = Juego.partida.get_or_add("informe_armas", {})
	informe["cambios"] = int(informe.get("cambios", 0)) + 1
	if is_inside_tree():
		Efectos.disparar(&"arma_cambiar", get_parent(), global_position, frente, figura)
	return true


## V2-3: ataque repetido de un módulo (eco, fork fantasma) al `factor` del daño y hacia `rumbo`; las dagas sueltan sus
## golpes seguidos. No cuenta como ataque (no dispara otra vez los módulos).
func ataque_extra(factor: float, rumbo: Vector2) -> void:
	if rumbo == Vector2.ZERO:
		return
	_ataque_repetido(factor, rumbo)


## Artefacto script_auto: un ataque repetido hacia `pos` al AUTO_DANO del daño.
func ataque_automatico(pos: Vector2) -> void:
	_ataque_repetido(DatosArtefactos.AUTO_DANO, global_position.direction_to(pos))


## V2.5 (B-058, B-071): un ataque que no es del jugador: no avanza el estado propio del arma (`ataque_repetido`) y las
## dagas sueltan su ráfaga entera seguida sin tocar la del jugador (antes, justo tras un ataque real, solo daban 1 tajo).
func _ataque_repetido(factor: float, rumbo: Vector2) -> void:
	var rumbo_previo: Vector2 = frente
	var golpes_previos: int = _golpes_dagas
	var intervalo_previo: float = _intervalo_dagas
	frente = rumbo
	_factor_ataque = factor
	_golpes_dagas = 0
	ataque_repetido = true
	_ataque.ejecutar(self)
	ataque_repetido = false
	for _i: int in range(_golpes_dagas):
		_tajo(true)
	_golpes_dagas = golpes_previos
	_intervalo_dagas = intervalo_previo
	_factor_ataque = 1.0
	frente = rumbo_previo


func _al_mejorar(id: StringName) -> void:
	if id == &"dash_extra":
		var nivel: int = gestor.nivel(id)
		dash_disponibles += roundi(gestor.valor(id) - DatosExploits.valor(id, nivel - 1))


func _crear_golpe(base: float, critico_forzado: bool = false) -> Golpe:
	var vida_faltante: float = 1.0 - salud.vida / salud.maxima()
	var factor: float = 1.0 + vida_faltante * gestor.valor(&"berserker")
	# V2.2: pasiva de Overflow (más daño cuanta menos vida; críticos más fuertes).
	var riesgo: Vector2 = DatosPersonajes.riesgo(clase, 1.0 - vida_faltante, gestor.valor(&"all_in"))
	factor *= riesgo.x
	var golpe: Golpe = Golpe.new(base * estadisticas.obtener(&"dano") * factor * _factor_ataque * firmware.factor_golpe(), self)
	golpe.etiquetas.append(&"ataque")
	if firmware.desfase_activo():
		golpe.etiquetas.append(&"desfase")
		golpe.perforacion = 1.0
	golpe.critico = mejoras.consumir_carrera() or critico_forzado or Juego.rng.randf() < estadisticas.obtener(&"critico")
	golpe.critico_dano = estadisticas.obtener(&"critico_dano") + riesgo.y
	golpe.empuje = DatosClases.EMPUJE * (DatosRarezasArma.CARGA_EMPUJE if firmware.carga_activa() else 1.0)
	return golpe


## Golpe cuerpo a cuerpo en arco. `factor` multiplica el daño, `empuje` el empuje y `estados` se añaden al golpe.
func _tajo(espalda: bool = false, factor: float = 1.0, empuje: float = 1.0, estados: Array[Dictionary] = []) -> int:
	var area: AreaDano = AreaDano.new()
	area.radio = estadisticas.obtener(&"alcance") * estadisticas.obtener(&"area")
	area.arco = deg_to_rad(estadisticas.obtener(&"arco"))
	area.rumbo = frente
	area.usa_espalda = espalda
	area.factor_espalda = maxf(DatosClases.DAGAS_ESPALDA_FACTOR, gestor.valor(&"puerta_trasera"))
	area.reflejo = gestor.nivel(&"rebote") * DatosExploits.REBOTE_REFLEJO
	area.golpe = _crear_golpe(float(_datos["dano"]) * factor, _critico_camuflaje)
	area.golpe.empuje *= empuje
	for efecto: Dictionary in estados:
		area.golpe.agregar_estado(efecto["id"], efecto.get("duracion", 0.0))
	camuflaje = 0.0
	add_child(area)
	var impactos: int = area.golpear()
	if impactos > 0:
		_critico_camuflaje = false
	area.queue_free()
	_arco_rumbo = frente
	_arco_visible = DatosClases.ATAQUE_RECUPERACION
	Sonido.sfx(&"dagas" if espalda else &"tajo", global_position)
	if efecto_tajo != &"":
		Fx.pegar(self, &"dagas" if espalda else efecto_tajo, frente, area.radio / DatosArte.TAJO_RADIO)
	return impactos


## Proyectil del jugador con perforar, rebote y los exclusivos de Script-Kiddie (Copiar-pegar, Macro, Latencia cero).
func _disparar(rumbo: Vector2, dano: float, velocidad: float = DatosClases.BALA_VELOCIDAD, duracion: float = DatosCombate.PROYECTIL_DURACION, copia: bool = false) -> Proyectil:
	var bala: Proyectil = Proyectil.new()
	var golpe: Golpe = _crear_golpe(dano)
	var latencia: float = gestor.valor(&"latencia_cero")
	bala.configurar(global_position, rumbo, velocidad * (1.0 + latencia) * firmware.factor_bala(), golpe, true, duracion)
	bala.perforaciones = gestor.nivel(&"perforar")
	bala.rebotes = gestor.nivel(&"rebote")
	bala.bono_distancia = latencia
	if not copia:
		disparos_hechos += 1
		var intervalo: int = roundi(gestor.valor(&"macro"))
		if intervalo > 0 and disparos_hechos % intervalo == 0:
			golpe.dano *= DatosExploits.MACRO_FACTOR
			bala.perforaciones += DatosExploits.MACRO_PERFORA
			bala.radio *= DatosExploits.MACRO_RADIO
	get_parent().add_child(bala)
	var duplicar: float = gestor.valor(&"copiar_pegar")
	if not copia and duplicar > 0.0 and Juego.rng.randf() < duplicar:
		_disparar(rumbo.rotated(DatosExploits.COPIA_DESVIO), dano, velocidad, duracion, true)
	return bala


func _usar_habilidad() -> void:
	_buffer_habilidad = 0.0
	habilidad_restante = float(_datos["enfriamiento"]) * estadisticas.obtener(&"enfriamiento")
	habilidades_usadas += 1
	# V2.2: animación «habilidad» propia de cada personaje (si su sprite la tiene).
	if figura != null and figura.tiene(&"habilidad"):
		anim_habilidad = DatosArte.HABILIDAD_ANIMACION
		figura.animar(&"habilidad", true)
	_habilidad.ejecutar(self)


func _avanzar_embestida(delta: float) -> void:
	var paso: float = minf(delta, _embestida_restante)
	_embestida_restante -= paso
	var rapidez: float = DatosClases.EMBESTIDA_DISTANCIA / DatosClases.EMBESTIDA_DURACION
	_embestida.golpear()
	var contacto: KinematicCollision2D = move_and_collide(_direccion_impulso * rapidez * paso)
	_embestida.golpear()
	if contacto != null or is_zero_approx(_embestida_restante):
		_terminar_embestida()


func _terminar_embestida() -> void:
	_embestida_restante = 0.0
	if is_instance_valid(_embestida):
		_embestida.queue_free()
		_embestida = null


func _aplicar_nivel(nivel: int) -> void:
	estadisticas.modificar(&"nivel", &"dano", 0.0, 1.0, (nivel - 1) * DatosClases.NIVEL_DANO)
	estadisticas.modificar(&"nivel", &"vida_max", (nivel - 1) * DatosClases.NIVEL_VIDA)
	Juego.partida["vida"] = salud.vida


func _al_subir_nivel(_nivel: int) -> void:
	Efectos.disparar(&"nivel_subido", get_parent(), global_position, Vector2.UP, figura)


## Modificador que caduca solo (Grito de guerra).
func modificar_temporal(fuente: StringName, id: StringName, suma: float, duracion: float) -> void:
	estadisticas.modificar(fuente, id, suma)
	temporales[fuente] = duracion


func _al_recibir(cantidad: float, golpe: Golpe) -> void:
	if not golpe.etiquetas.has(&"periodico"):
		salud.invulnerabilidad = estadisticas.obtener(&"invulnerabilidad")
		_empuje = golpe.direccion * golpe.empuje
		Sonido.sfx(&"jugador_danado", global_position)
		if figura != null and salud.vida > 0.0:
			figura.danar()
			figura.pulso(Vector2(0.82, 1.22), 0.14)
	Efectos.impacto(self, cantidad, golpe, salud.vida <= 0.0)
	var fuente: StringName = golpe.etiquetas[0] if not golpe.etiquetas.is_empty() else &"combate"
	var totales: Dictionary = Juego.partida.get_or_add("dano_por_tipo", {})
	totales[fuente] = float(totales.get(fuente, 0.0)) + cantidad
	if is_instance_valid(golpe.origen) and golpe.origen is Enemigo:
		var atacante: Enemigo = golpe.origen as Enemigo
		if atacante.modificador == &"vampiro":
			atacante.salud.curar(cantidad * DatosEnemigos.ELITE_DRENAJE)
	Eventos.publicar_jugador_danado(cantidad, salud.vida)
	mejoras.al_recibir(golpe)


func _al_curar(cantidad: float) -> void:
	if not is_inside_tree():
		return
	if cantidad >= 1.0:
		Efectos.disparar(&"jugador_curar", get_parent(), global_position, Vector2.UP, figura)
	elif _cura_reloj <= 0.0:
		_cura_reloj = 0.85
		Efectos.particulas(&"curar", global_position)


func _al_romper_escudo() -> void:
	if is_inside_tree():
		Efectos.disparar(&"escudo_roto", get_parent(), global_position, Vector2.RIGHT, figura)


func _al_aplicar_estado(id: StringName) -> void:
	if is_inside_tree():
		Efectos.disparar(StringName("estado_" + String(id)), get_parent(), global_position, Vector2.UP, figura)
	_pista_estado(id)


## V2.2 (variedad de ataques): NULL tiene topes de control; el modo asistido acorta los estados y la accesibilidad puede
## cambiar la corrupción (invertir controles) por Lag (clave "sin_inversion", falsa de serie).
func _preparar_estados() -> void:
	var valores: Dictionary = Ajustes.valores
	salud.estados.es_jugador = true
	salud.estados.sin_inversion = bool(valores.get("sin_inversion", false))
	var asistido: bool = int(valores.get("asistido_dano", 0)) > 0 or bool(valores.get("asistido_invulnerable", false))
	salud.estados.factor_duracion = DatosEstados.ACCESIBLE_FACTOR if asistido else 1.0


## Movimiento que pide el control, al revés mientras la corrupción invierte los controles.
func movimiento_efectivo() -> Vector2:
	return -control.movimiento if salud.estados.invertido() else control.movimiento


## La primera vez que un estado te alcanza, un cartel breve dice cómo contrarrestarlo (se recuerda en la historia).
func _pista_estado(id: StringName) -> void:
	if not DatosEstados.PISTAS.has(id):
		return
	var vistas: Array = Guardado.historia.get_or_add(DatosEstados.HISTORIA_PISTAS, [])
	if String(id) in vistas:
		return
	vistas.append(String(id))
	Eventos.publicar_aviso(DatosEstados.PISTAS[id])


func _al_congelar() -> void:
	if is_inside_tree():
		Efectos.disparar(&"estado_congelado", get_parent(), global_position, Vector2.UP, figura)


func _al_acabar_estado(id: StringName) -> void:
	if is_inside_tree():
		Efectos.disparar(StringName("estado_" + String(id) + "_fin"), get_parent(), global_position, Vector2.UP, figura)


func _al_activar_sinergia(_id: StringName) -> void:
	if is_inside_tree():
		Efectos.disparar(&"sinergia_activar", get_parent(), global_position, Vector2.UP, figura)


func _intentar_revivir() -> void:
	var fraccion: float = mejoras.revivir()
	salud.vida = salud.maxima() * fraccion
	if fraccion > 0.0 and is_inside_tree():
		Efectos.disparar(&"jugador_revivir", get_parent(), global_position, Vector2.UP, figura)


func _al_morir(golpe: Golpe) -> void:
	causa_muerte = golpe.etiquetas[0] if not golpe.etiquetas.is_empty() else &"combate"
	if figura != null:
		figura.animar(&"muerte", true)
	Efectos.disparar(&"jugador_muerte", get_parent(), global_position, Vector2.RIGHT, figura)
	Eventos.publicar_jugador_muerto()
	queue_redraw()


## Animación, volteo, camuflaje, parpadeo de invulnerabilidad y tinte de estado del sprite.
func _actualizar_figura() -> void:
	figura.mirar(frente)
	var alfa: float = 1.0
	if camuflaje <= 0.0 and salud.invulnerabilidad > 0.0 and int(salud.invulnerabilidad * 28.0) % 2 == 0:
		alfa = 0.35
	figura.modulate.a = alfa
	figura.camuflar(camuflaje > 0.0)
	figura.tenir(Figura.estado_visible(salud.estados))
	if _dash_restante > 0.0 or _embestida_restante > 0.0:
		figura.animar(&"dash")
		_estela_reloj -= get_physics_process_delta_time()
		if _estela_reloj <= 0.0:
			_estela_reloj = DatosArte.ESTELA_DURACION / DatosArte.ESTELA_COPIAS
			figura.estela(DatosSkins.color_estela(Guardado.historia, clase, Juego.meta), float(DatosSkins.datos(skin)["estela_duracion"]))
	elif anim_habilidad > 0.0:
		figura.animar(&"habilidad")
	elif _anim_ataque > 0.0:
		figura.animar(&"atacar")
	elif velocity.length_squared() > 25.0:
		figura.animar(&"correr")
	else:
		figura.animar(&"quieto")


func _draw() -> void:
	if salud == null or salud.vida <= 0.0:
		return
	mejoras.dibujar_estela()
	var cuerpo: Color = DatosSkins.color_visor(Guardado.historia, clase, Juego.meta)
	if camuflaje > 0.0:
		cuerpo.a = 0.38
	elif salud.invulnerabilidad > 0.0 and int(salud.invulnerabilidad * 28.0) % 2 == 0:
		cuerpo.a = 0.35
	cuerpo = Efectos.color_destello(self, cuerpo)
	if figura != null:
		_actualizar_figura()
		# Indicador de puntería sutil (el sprite ya muestra el cuerpo).
		draw_line(frente * 9.0, frente * 13.0, Color(cuerpo, cuerpo.a * 0.6), 1.5, true)
	else:
		draw_circle(Vector2(0, 1), 10.0, Paleta.FONDO.darkened(0.35))
		draw_circle(Vector2.ZERO, DatosClases.RADIO, Paleta.FONDO)
		draw_circle(Vector2.ZERO, DatosClases.RADIO, cuerpo, false, 2.0)
		draw_circle(Vector2.ZERO, 3.2, cuerpo)
		draw_line(frente * 5.0, frente * 15.0, cuerpo, 2.4, true)
		if _dash_restante > 0.0 or _embestida_restante > 0.0:
			draw_line(-_direccion_impulso * 21.0, Vector2.ZERO, Color(DatosSkins.color_estela(Guardado.historia, clase, Juego.meta), 0.5), 4.0, true)
	_ataque.dibujar(self)
	DibujoEstados.sobre_jugador(self, salud.estados)
	if salud.escudos > 0:
		draw_arc(Vector2.ZERO, DatosClases.RADIO + 4.0, 0.0, TAU, 24, Color(Paleta.JUGADOR, 0.65), 1.5, true)
	if _arco_visible > 0.0:
		var semi: float = deg_to_rad(estadisticas.obtener(&"arco")) * 0.5
		var angulo: float = _arco_rumbo.angle()
		draw_arc(Vector2.ZERO, estadisticas.obtener(&"alcance"), angulo - semi, angulo + semi, 26, Color(cuerpo, _arco_visible / DatosClases.ATAQUE_RECUPERACION * (0.45 if figura != null else 1.0)), 2.2, true)
