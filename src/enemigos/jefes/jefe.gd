class_name Jefe
extends Enemigo

## Base de los jefes: presentación, fases por umbral de vida, ciclo aviso → ejecución → ventana y registro para el bot.
## Cada jefe (cerbero.gd, archivista.gd, arconte.gd) solo fija su id y engancha lo propio en los ganchos virtuales.

enum Etapa {PRESENTACION, TRANSICION, AVISO, EJECUCION, VENTANA, EXPUESTO}

const GRUPO: StringName = &"jefes"

var id_jefe: StringName = &""
## V2.5: al cambiar de fase (por daño, por la red o a mano) se recoloca el suelo de vida de la fase (_actualizar_suelo).
var fase: int = 1:
	set(valor):
		fase = valor
		if salud != null:
			_actualizar_suelo()
var etapa: Etapa = Etapa.PRESENTACION
var presentacion: float = DatosJefes.PRESENTACION
var patron: StringName = &""
var arena: Rect2
var registro: Dictionary = {}
var transicion: float = 0.0
## Contrato "furia": fase extra al bajar del 15 % (más rápido y más daño).
var furia: bool = false
## Fase 8R: invocados creados en esta pelea (tope DatosJefes.INVOCACIONES_PELEA).
var invocaciones_hechas: int = 0
## V2-5: el Arcade escala la vida y el daño del jefe (1 = los de la historia).
var factor_vida: float = 1.0
var factor_dano: float = 1.0
## V2.1: entrada cinematográfica en curso (CineJefe) o null. `con_cine` queda a true toda la pelea si la tuvo (la HUD no repite el cartel).
var cine: CineJefe
var con_cine: bool = false
## V2.2 (variedad de ataques): cómo juegas (quieto, cerca, lejos, dashes) y enfriamiento de cada ataque condicionado.
var conducta: ConductaJugador = ConductaJugador.new()
var _enfriamientos: Dictionary[int, float] = {}

var _restante: float = 0.0
var _t: float = 0.0
var _duracion: float = 0.0
var _programa: Array[Dictionary] = []
var _emitidos: int = 0
var _ciclo: int = 0
var _cargas_golpeadas: Array[int] = []
var _puesto: Vector2
var _apunte: Vector2
## V2.5 (movimiento propio por fase): sentido del desplazamiento lateral o de la órbita (1 / -1), tiempo hasta cambiarlo
## y reubicación en curso (destino, o Vector2.INF si no hay; espera del aviso antes de moverse).
var _sentido: float = 1.0
var _cambio: float = 0.0
var reubica_destino: Vector2 = Vector2.INF
var reubica_aviso: float = 0.0
## Tiempo que le queda a la reubicación antes de darla por atascada (un pedestal en medio): el jefe nunca deja de atacar.
var _reubica_tiempo: float = 0.0
## V2.5 (tope de ritmo): segundos que la barra y el nombre siguen mostrando «blindaje» tras un golpe recortado.
var blindaje: float = 0.0
## V2.5: segundos de «presión» tras un golpe recortado: quien le saca más daño del que aguanta lo ve atacar más rápido y
## más fuerte (DatosJefes.PRESION_RITMO / PRESION_DANO). Una build normal no llega al tope y no lo nota.
var presion: float = 0.0
## Exceso acumulado sobre el tope (se vacía a PRESION_TOLERANCIA × el tope por segundo): la presión solo salta si se
## sostiene muy por encima del tope (una build normal que roza el tope, como un cuerpo a cuerpo, no la provoca).
var _exceso: float = 0.0
## Sin tope de ritmo (herramientas que derrotan al jefe a propósito, como ModoPerf, y pruebas de otros sistemas).
var sin_tope: bool = false:
	set(valor):
		sin_tope = valor
		if valor and salud != null:
			salud.tope_ritmo = 0.0


static func vida_base(id: StringName) -> float:
	var vida: float = DatosZonas.VIDA_JEFE[DatosZonas.JEFES.find(id)]
	if id == &"arconte" and String(Juego.partida.get("decisiones", {}).get("boveda", "")) == "quemar":
		vida *= 1.0 - DatosJefes.QUEMAR_VIDA
	return vida


## Datos efectivos de un patrón (la copia de ARCONTE depende de la clase del jugador; V2.2: la de arma, de su arma base).
static func datos_patron(id: StringName, clase: StringName, arma: StringName = &"") -> Dictionary:
	var datos: Dictionary = DatosJefes.PATRONES[id]
	if datos["emisor"] == &"copia":
		datos = datos.duplicate()
		datos.merge(DatosJefes.COPIAS.get(clase, DatosJefes.COPIAS[DatosJefes.COPIA_CLASE_DEFECTO]), true)
	elif datos["emisor"] == &"copia_arma":
		datos = datos.duplicate()
		datos.merge(DatosJefes.COPIAS_ARMA[copia_de_arma(arma)], true)
	return datos


## V2.2: arma cuya copia usa ARCONTE (la propia; si no tiene, la de su modo de ataque; si no, la de defecto).
static func copia_de_arma(arma: StringName) -> StringName:
	if DatosJefes.COPIAS_ARMA.has(arma):
		return arma
	var modo: StringName = StringName(DatosArmas.ARMAS.get(arma, {}).get("modo", &""))
	return DatosJefes.COPIA_POR_MODO.get(modo, DatosJefes.COPIA_ARMA_DEFECTO)


## V2.2: vueltas del Infinito que lleva este jefe (0 en la historia y en la primera vuelta): las deduce del daño extra
## que le pone el Arcade (ArenaInfinita.jefe_dano = 1 + JEFE_DANO_CICLO × vuelta).
func vuelta_arcade() -> int:
	if factor_dano <= 1.0:
		return 0
	return roundi((factor_dano - 1.0) / DatosArcade.JEFE_DANO_CICLO)


## V2.2: Sobrecarga o contrato «furia»: los condicionados vuelven antes y la fase 3 suma un patrón.
func dificil() -> bool:
	return bool(Juego.partida.get("sobrecarga", false)) or Contratos.furia()


## V2.2: ciclo de la fase actual con lo que suman la dificultad y el Infinito (cada jefe lo amplía con sus reacciones).
func ciclo_actual() -> Array:
	var ciclo: Array = (DatosJefes.CICLOS[id_jefe][fase - 1] as Array).duplicate()
	if fase >= 3 and dificil():
		ciclo.append(DatosJefes.DIFICIL_EXTRA[id_jefe])
	var extras: Array = DatosJefes.INFINITO.get(id_jefe, [])
	for i: int in range(mini(vuelta_arcade(), extras.size())):
		ciclo.append(extras[i])
	return ciclo


## V2.2: gancho para cambiar el patrón que toca (las cabezas de CERBERO).
func elegir_patron(id: StringName) -> StringName:
	return id


## V2.2: efecto propio de un patrón (por su forma o su estado); &"" en los de siempre.
static func efecto_patron(id: StringName) -> StringName:
	if id == &"copia_arma":
		return &"jefe_copia_arma"
	if id == &"borrar":
		return &"jefe_borrar"
	var datos: Dictionary = DatosJefes.PATRONES[id]
	match datos["emisor"]:
		&"fila": return &"jefe_estanteria"
		&"pulso": return &"jefe_indice"
		&"marca": return &"jefe_marca"
	match StringName(datos.get("estado", &"")):
		&"lag": return &"jefe_escarcha"
		&"invertido": return &"jefe_corromper"
		&"quemado": return &"jefe_quemar"
		&"sobrecarga": return &"jefe_sobrecarga"
	return &""


func _ready() -> void:
	tipo = &"jefe"
	if id_jefe == &"":
		id_jefe = DatosZonas.JEFES[clampi(int(Juego.partida.get("zona", 1)), 1, DatosZonas.JEFES.size()) - 1]
	var sobrecarga: float = DatosMeta.SOBRECARGA_COMBATE if Juego.partida.get("sobrecarga", false) else 1.0
	escala_vida = vida_base(id_jefe) / float(DatosEnemigos.TIPOS[tipo]["vida"]) * sobrecarga * factor_vida
	escala_dano = sobrecarga * factor_dano
	super()
	add_to_group(GRUPO)
	salud.invulnerable = true
	salud.danado.connect(_revisar_fase)
	arena = _arena_sala()
	_puesto = global_position
	_apunte = global_position + Vector2.LEFT
	registro = {"id": String(id_jefe), "duracion": 0.0, "fase": 1, "derrotado": false, "danos": {}, "patrones": 0, "ataques": 0,
		"recorrido": [0.0, 0.0, 0.0]}
	_actualizar_suelo()
	_actualizar_tope()
	salud.cupo = salud.tope_reserva
	salud.preparando.connect(_desgastar)
	salud.danado.connect(_al_blindar)
	Juego.partida.get_or_add("jefes", []).append(registro)
	if is_instance_valid(objetivo):
		objetivo.salud.danado.connect(_al_danar_objetivo)
	# Los jefes imponen (fase 4B): luz propia de su color, acentos emisivos y chispas de ambiente alrededor.
	var color_propio: Color = DatosDialogos.PERSONAJES[id_jefe]["color"] if DatosDialogos.PERSONAJES.has(id_jefe) else Color(0, 0, 0, 0)
	Luces.crear(self, &"jefe", Vector2(0, -DatosArte.PIE_JEFE * 0.5), color_propio)
	if figura != null:
		figura.emitir(DatosArte.EMISION_JEFE)
	if Efectos.activados():
		add_child(Particulas.aura(color_propio if color_propio.a > 0.0 else Paleta.ENEMIGO, DatosArte.AURA_JEFE_RADIO))
	# V2.1: la entrada cinematográfica pausa el juego y esconde al jefe hasta su aparición; sin ella (sin pantalla, bot, sin efectos)
	# queda la presentación de siempre.
	cine = CineJefe.entrada(self)
	con_cine = cine != null
	Eventos.publicar_jefe_iniciado(id_jefe)
	if not con_cine:
		Efectos.disparar(&"jefe_presentacion", get_parent(), global_position, Vector2.UP, figura)


func _arena_sala() -> Rect2:
	var sala: Sala = get_parent() as Sala
	if sala != null and sala.datos != null:
		var borde: Vector2 = Vector2.ONE * DatosSala.TILE
		return Rect2(sala.global_position + borde, Vector2(sala.datos.tamano) * DatosSala.TILE - borde * 2.0)
	return Rect2(global_position - DatosJefes.ARENA_DEFECTO * 0.5, DatosJefes.ARENA_DEFECTO)


## Arena donde se puede estar ahora (ARCONTE la encoge).
func arena_actual() -> Rect2:
	return arena


func _physics_process(delta: float) -> void:
	if salud.vida <= 0.0 or not is_instance_valid(objetivo) or objetivo.salud.vida <= 0.0:
		return
	_reloj += delta
	if etapa != Etapa.PRESENTACION:
		registro["duracion"] = float(registro["duracion"]) + delta
		conducta.avanzar(delta, objetivo.global_position, global_position, objetivo.dashes_hechos)
		for i: int in _enfriamientos:
			_enfriamientos[i] = maxf(0.0, _enfriamientos[i] - delta)
	_actualizar_tope()
	blindaje = maxf(0.0, blindaje - delta)
	presion = maxf(0.0, presion - delta)
	_exceso = maxf(0.0, _exceso - salud.tope_ritmo * DatosJefes.PRESION_TOLERANCIA * delta)
	salud.avanzar(delta)
	if salud.vida <= 0.0:
		return
	match etapa:
		Etapa.PRESENTACION:
			presentacion -= delta
			if presentacion <= DatosJefes.PRESENTACION - DatosJefes.PRESENTACION_BLOQUEO and objetivo.control != null and (objetivo.control.interaccion or objetivo.control.ataque_nuevo):
				presentacion = 0.0
			if presentacion <= 0.0:
				presentacion = 0.0
				salud.invulnerable = false
				_siguiente()
		Etapa.TRANSICION:
			transicion -= delta
			if transicion <= 0.0:
				salud.invulnerable = invulnerable_fijo()
				_siguiente()
		Etapa.EXPUESTO:
			pass
		_:
			var factor: float = salud.estados.factor_velocidad()
			if factor > 0.0:
				_avanzar(delta * factor)
	_mover(delta)
	avanzar_jefe(delta)
	queue_redraw()


func _siguiente() -> void:
	var ciclo: Array = ciclo_actual()
	# V2.2: un ataque condicionado (por cómo juegas o por la vida) pasa delante del ciclo.
	var elegido: StringName = _condicionado()
	if elegido == &"":
		elegido = elegir_patron(ciclo[_ciclo % ciclo.size()])
		_ciclo += 1
	var datos: Dictionary = datos_patron(elegido, objetivo.clase, objetivo.arma)
	if datos["emisor"] == &"invocar" and (_invocados_vivos() >= int(datos["maximo"]) or invocaciones_hechas >= DatosJefes.INVOCACIONES_PELEA):
		elegido = elegir_patron(ciclo[_ciclo % ciclo.size()])
		_ciclo += 1
	iniciar_aviso(elegido)


## Empieza el aviso de un patrón: telegrafía visual (_draw) y sonora (V2.5: todos los patrones suenan al avisar, con el
## sonido de su estado o de su forma, y con los subtítulos activos rotulan «[Alarma: jefe]»).
func iniciar_aviso(id: StringName) -> void:
	patron = id
	var datos: Dictionary = datos_patron(patron, objetivo.clase, objetivo.arma)
	etapa = Etapa.AVISO
	_restante = float(datos["aviso"])
	aviso_restante = _restante
	_apunte = objetivo.global_position
	_rumbo_ataque = global_position.direction_to(_apunte)
	Sonido.sfx(sonido_aviso(datos), global_position)
	Sonido.rotular(&"jefe_aviso", float(Time.get_ticks_msec()) / 1000.0)
	var usados: Dictionary = registro.get_or_add("usados", {})
	usados[String(patron)] = int(usados.get(String(patron), 0)) + 1
	preparar_patron(patron)


## V2.5: sonido del aviso de un patrón: el suyo («sonido»), el de su estado o el de su forma (DatosJefes.SONIDO_AVISO).
static func sonido_aviso(datos: Dictionary) -> StringName:
	if datos.has("sonido"):
		return datos["sonido"]
	var estado_patron: StringName = StringName(datos.get("estado", &""))
	if estado_patron != &"":
		return DatosEstados.SONIDOS.get(estado_patron, &"jefe_aviso")
	return DatosJefes.SONIDO_AVISO.get(StringName(datos["emisor"]), &"jefe_aviso")


## V2.2: primer ataque condicionado que se cumple ahora (y fuera de su enfriamiento), o &"".
func _condicionado() -> StringName:
	var lista: Array = DatosJefes.CONDICIONADOS.get(id_jefe, [])
	for i: int in range(lista.size()):
		var regla: Dictionary = lista[i]
		if fase < int(regla["fase"]) or float(_enfriamientos.get(i, 0.0)) > 0.0:
			continue
		var cumple: bool = false
		if regla["condicion"] == &"vida":
			cumple = salud.vida < salud.maxima() * float(regla["umbral"])
		else:
			cumple = conducta.cumple(regla["condicion"], float(regla["umbral"]))
		if not cumple:
			continue
		_enfriamientos[i] = float(regla["enfriamiento"]) * (DatosJefes.DIFICIL_ENFRIAMIENTO if dificil() else 1.0)
		conducta.reiniciar(regla["condicion"])
		var vistos: Dictionary = registro.get_or_add("condicionados", {})
		vistos[String(regla["patron"])] = int(vistos.get(String(regla["patron"]), 0)) + 1
		return regla["patron"]
	return &""


func _avanzar(delta: float) -> void:
	match etapa:
		Etapa.AVISO:
			_restante -= delta
			aviso_restante = maxf(0.0, _restante)
			# En la última fracción del aviso la puntería queda fija (premia el esquive).
			if _restante > float(datos_patron(patron, objetivo.clase, objetivo.arma)["aviso"]) * DatosJefes.APUNTE_CONGELADO:
				_apunte = objetivo.global_position
				_rumbo_ataque = global_position.direction_to(_apunte)
			if _restante <= 0.0:
				_ejecutar()
		Etapa.EJECUCION:
			_t += delta
			_emitir_pendientes()
			_avanzar_cargas()
			if etapa != Etapa.EJECUCION:
				return
			if _t >= _duracion:
				if _hay_carga():
					_puesto = punto_base()
					# V2.5: una carga cruza la arena en línea recta; si acaba junto a un pedestal o cobertura, el jefe
					# queda en el suelo libre más cercano (su movimiento usa move_and_slide y no saldría de dentro).
					global_position = Sala.libre_para(self, global_position, DatosJefes.RADIO)
				etapa = Etapa.VENTANA
				_restante = float(datos_patron(patron, objetivo.clase, objetivo.arma)["ventana"]) * ritmo()
				var mov: Dictionary = movimiento()
				if mov["estilo"] == &"reubica" or patron in mov.get("reubica_tras", []):
					iniciar_reubica()
		Etapa.VENTANA:
			_restante -= delta
			# V2.5: una reubicación empezada termina antes del siguiente patrón (no ataca a medio camino).
			if _restante <= 0.0 and reubica_destino == Vector2.INF:
				_siguiente()


func ritmo() -> float:
	return float(DatosJefes.RITMO.get(id_jefe, 1.0)) * (DatosJefes.RITMO_F3[id_jefe] if fase >= 3 else 1.0) * (DatosContratos.FURIA_RITMO if furia else 1.0) * (DatosJefes.PRESION_RITMO if presion > 0.0 else 1.0)


func _ejecutar() -> void:
	var contexto: Dictionary = {"centro": global_position, "objetivo": _apunte, "arena": arena_actual(), "rng": Juego.rng, "clase": objetivo.clase}
	_programa = Emisor.programa(datos_patron(patron, objetivo.clase, objetivo.arma), contexto)
	_ajustar_saltos(_programa)
	_programa.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t0"]) < float(b["t0"]))
	_emitidos = 0
	_t = 0.0
	_cargas_golpeadas.clear()
	_duracion = Emisor.duracion(_programa)
	registro["patrones"] = int(registro["patrones"]) + 1
	if float(datos_patron(patron, objetivo.clase, objetivo.arma).get("dano", 0.0)) > 0.0:
		registro["ataques"] = int(registro["ataques"]) + 1
	etapa = Etapa.EJECUCION
	aviso_restante = 0.0
	var emisor_id: StringName = StringName(datos_patron(patron, objetivo.clase, objetivo.arma).get("emisor", &""))
	# V2.2: los ataques nuevos tienen su efecto propio (según su estado o su forma).
	var propio: StringName = efecto_patron(patron)
	if propio != &"":
		Efectos.disparar(propio, get_parent(), global_position, (_apunte - global_position).normalized(), figura)
		emisor_id = &"propio" if emisor_id in [&"celdas", &"fila", &"ventisca", &"pulso", &"marca"] else emisor_id
	match emisor_id:
		&"propio":
			pass
		&"carga":
			Efectos.disparar(&"jefe_cerbero_carga", get_parent(), global_position, (_apunte - global_position).normalized(), figura)
		&"muro":
			Efectos.disparar(&"jefe_cerbero_fuego", get_parent(), global_position, Vector2.UP, figura)
		&"invocar":
			Efectos.disparar(&"jefe_invocar", get_parent(), global_position, Vector2.UP, figura)
		&"ondas":
			Efectos.disparar(&"jefe_arconte_onda", get_parent(), global_position, Vector2.UP, figura)
		&"rejilla", &"rayo":
			Sonido.sfx(&"laser_carga", global_position)
			if figura != null:
				figura.pulso(Vector2(1.16, 0.86), 0.16)
		&"cron":
			Efectos.disparar(&"jefe_arconte_cron", get_parent(), global_position, Vector2.UP, figura)
		&"explosion":
			Sonido.sfx(&"habilidad_camuflaje", global_position)
			if figura != null:
				figura.pulso(Vector2(0.86, 1.18), 0.16)
		_:
			Sonido.sfx(&"disparo_enemigo", global_position, 0.75)
			if figura != null:
				figura.pulso(Vector2(1.14, 0.88), 0.14)
	_emitir_pendientes()


func _emitir_pendientes() -> void:
	while _emitidos < _programa.size() and float(_programa[_emitidos]["t0"]) <= _t:
		_emitir(_programa[_emitidos])
		_emitidos += 1


func golpe_patron(dano: float) -> Golpe:
	var golpe: Golpe = Golpe.new(dano * escala_dano * (DatosContratos.FURIA_DANO if furia else 1.0) * (DatosJefes.PRESION_DANO if presion > 0.0 else 1.0), self)
	golpe.empuje = DatosEnemigos.EMPUJE
	golpe.etiquetas.append(tipo)
	golpe.etiquetas.append(patron)
	return golpe


## V2.2: golpe de una descripción del Emisor, con su estado si lo lleva.
func golpe_de(desc: Dictionary) -> Golpe:
	var golpe: Golpe = golpe_patron(float(desc["dano"]))
	var estado_patron: StringName = StringName(desc.get("estado", &""))
	if estado_patron != &"":
		golpe.agregar_estado(estado_patron, DatosEstados.QUEMADO_ATAQUE if estado_patron == &"quemado" else 0.0)
	return golpe


func _emitir(desc: Dictionary) -> void:
	match desc["tipo"]:
		&"bala":
			var bala: Proyectil = Proyectil.new()
			bala.configurar(desc["pos"], desc["dir"], float(desc["vel"]), golpe_de(desc), false, float(desc["vida"]))
			bala.rebotes = int(desc["rebotes"])
			bala.sprite_id = &"bala_jefe"
			get_parent().add_child(bala)
		&"carga":
			pass
		&"invocar":
			var libres: int = mini(mini(int(desc["cantidad"]), int(desc["maximo"]) - _invocados_vivos()), DatosJefes.INVOCACIONES_PELEA - invocaciones_hechas)
			for i: int in range(maxi(0, libres)):
				invocaciones_hechas += 1
				pedir_refuerzo(desc["id"], i)
		_:
			crear_amenaza(desc, _t - float(desc["t0"]))


## Amenaza que no es bala (muro, láser, zona...) con la edad dada.
func crear_amenaza(desc: Dictionary, edad: float) -> void:
	var amenaza: PatronJefe = PatronJefe.new()
	amenaza.desc = desc
	amenaza.objetivo = objetivo
	amenaza.arena = arena_actual()
	amenaza.golpe = golpe_de(desc)
	amenaza.edad = edad
	get_parent().add_child(amenaza)


## V2.2 (marca de CERBERO): invoca `cantidad` `id` en `pos`, dentro de los topes de la pelea y del patrón.
func invocar_en(pos: Vector2, id: StringName, cantidad: int, maximo: int) -> void:
	var libres: int = mini(mini(cantidad, maximo - _invocados_vivos()), DatosJefes.INVOCACIONES_PELEA - invocaciones_hechas)
	for i: int in range(maxi(0, libres)):
		invocaciones_hechas += 1
		refuerzos_pendientes += 1
		refuerzo.emit(id, pos + Vector2.RIGHT.rotated(PI * i) * DatosSala.TILE, self)


func _avanzar_cargas() -> void:
	for i: int in range(_programa.size()):
		if etapa != Etapa.EJECUCION or i >= _programa.size():
			return
		var desc: Dictionary = _programa[i]
		if desc["tipo"] != &"carga":
			continue
		var pos: Vector2 = Emisor.posicion(desc, _t, arena_actual())
		if pos == Vector2.INF:
			continue
		_sumar_recorrido(global_position.distance_to(pos))
		global_position = pos
		_puesto = pos
		if not i in _cargas_golpeadas and Emisor.golpea(desc, objetivo.global_position, _t, arena_actual()):
			var golpe: Golpe = golpe_de(desc)
			golpe.direccion = (desc["desde"] as Vector2).direction_to(desc["hasta"])
			golpe.empuje = DatosJefes.ONDA_EMPUJE
			if objetivo.salud.recibir(golpe) > 0.0:
				_cargas_golpeadas.append(i)


## V2.5 (movimiento propio por fase): el jefe se mueve según DatosJefes.MOVIMIENTO (estilo de la fase) entre patrones y,
## con factor_movimiento(), durante los que no salen de su cuerpo. Siempre con move_and_slide (respeta paredes y
## pedestales), dentro de arena_actual() (también la que encoge ARCONTE) y con el factor de velocidad de sus estados.
func _mover(delta: float) -> void:
	if etapa == Etapa.EJECUCION and _hay_carga():
		return
	# La arena de ARCONTE F3 encoge: el jefe nunca se queda fuera (aunque esté parado atacando).
	var limite: Rect2 = arena_actual().grow(-DatosJefes.RADIO - DatosJefes.MOV_MARGEN)
	if not limite.has_point(global_position):
		global_position = global_position.clamp(limite.position, limite.end)
	var mov: Dictionary = movimiento()
	var factor: float = salud.estados.factor_velocidad() * factor_movimiento()
	var deseada: Vector2 = Vector2.ZERO
	if factor > 0.0:
		deseada = _velocidad_deseada(mov, delta) * factor
	if deseada == Vector2.ZERO:
		velocity = Vector2.ZERO
		return
	# Dentro de la arena: lo que sacaría al jefe se recorta y el desplazamiento lateral cambia de sentido.
	var siguiente: Vector2 = global_position + deseada * delta
	var dentro: Vector2 = siguiente.clamp(limite.position, limite.end)
	if not dentro.is_equal_approx(siguiente):
		_sentido = -_sentido
		deseada = ((dentro - global_position) / delta).limit_length(deseada.length())
	velocity = deseada
	var antes: Vector2 = global_position
	move_and_slide()
	if get_slide_collision_count() > 0:
		_sentido = -_sentido
	_sumar_recorrido(antes.distance_to(global_position))


## V2.5: datos de movimiento de la fase actual.
func movimiento() -> Dictionary:
	var fases: Array = DatosJefes.MOVIMIENTO.get(id_jefe, [])
	if fases.is_empty():
		return DatosJefes.MOVIMIENTO_DEFECTO
	return fases[clampi(fase - 1, 0, fases.size() - 1)]


## V2.5: cuánto se mueve ahora (0–1). Parado en la presentación, la transición y expuesto (salvo «puesto», que vuelve a
## su sitio); en la ventana, del todo. Los patrones que salen de su cuerpo (DatosJefes.EMISORES_CUERPO) lo frenan en el
## aviso (las cargas lo paran: la línea de aviso sale de él) y lo paran al ejecutarse; el resto no lo frena.
func factor_movimiento() -> float:
	match etapa:
		Etapa.VENTANA:
			return 1.0
		Etapa.AVISO, Etapa.EJECUCION:
			if reubica_destino != Vector2.INF:
				return 1.0
			var emisor: StringName = StringName(datos_patron(patron, objetivo.clase, objetivo.arma)["emisor"])
			if not emisor in DatosJefes.EMISORES_CUERPO:
				return 1.0
			if etapa == Etapa.EJECUCION or emisor in DatosJefes.EMISORES_CARGA:
				return 0.0
			return DatosJefes.MOV_FRENO_AVISO
	return 1.0 if movimiento()["estilo"] == &"puesto" else 0.0


## V2.5: velocidad (px/s) que pide el estilo de la fase, antes de frenos y estados.
func _velocidad_deseada(mov: Dictionary, delta: float) -> Vector2:
	if reubica_destino != Vector2.INF:
		_reubica_tiempo -= delta
		if _reubica_tiempo <= 0.0:
			reubica_destino = Vector2.INF
			_puesto = global_position
			return Vector2.ZERO
		if reubica_aviso > 0.0:
			reubica_aviso -= delta
			return Vector2.ZERO
		var falta_reubica: float = global_position.distance_to(reubica_destino)
		if falta_reubica <= DatosJefes.DISTANCIA_PUESTO:
			reubica_destino = Vector2.INF
			_puesto = global_position
			return Vector2.ZERO
		return global_position.direction_to(reubica_destino) * minf(float(mov["velocidad_reubica"]), falta_reubica / delta)
	var velocidad: float = float(mov.get("velocidad", _datos["velocidad"]))
	var hacia: Vector2 = objetivo.global_position - global_position
	var distancia: float = hacia.length()
	var rumbo: Vector2 = hacia / distancia if distancia > 0.0 else Vector2.RIGHT
	if float(mov.get("cambio", 0.0)) > 0.0:
		_cambio -= delta
		if _cambio <= 0.0:
			_cambio = float(mov["cambio"])
			_sentido = -_sentido
	match StringName(mov["estilo"]):
		&"acecho":
			var radial: float = clampf((distancia - float(mov["distancia"])) / DatosJefes.MOV_SUAVIZADO, -1.0, 1.0)
			return (rumbo * radial + rumbo.orthogonal() * _sentido).normalized() * velocidad
		&"persigue":
			# Ya encima: te rodea despacio en vez de quedarse quieto.
			if distancia <= float(mov["distancia"]) + DatosJefes.DISTANCIA_PUESTO:
				return rumbo.orthogonal() * _sentido * velocidad * DatosJefes.MOV_RODEO
			return rumbo * minf(velocidad, (distancia - float(mov["distancia"])) / delta)
		&"orbita":
			var limite: Rect2 = arena_actual()
			var centro: Vector2 = limite.get_center()
			var radio: float = maxf(DatosJefes.RADIO, float(mov["radio"]) * minf(limite.size.x, limite.size.y) * 0.5)
			var angulo: float = (global_position - centro).angle() + _sentido * velocidad * DatosJefes.MOV_ADELANTO / radio
			var punto: Vector2 = centro + Vector2.from_angle(angulo) * radio
			return global_position.direction_to(punto) * minf(velocidad, global_position.distance_to(punto) / delta)
		&"puesto":
			var falta: float = global_position.distance_to(_puesto)
			if falta <= DatosJefes.DISTANCIA_PUESTO:
				return Vector2.ZERO
			return global_position.direction_to(_puesto) * minf(velocidad, falta / delta)
	return Vector2.ZERO


## V2.5: entre dos patrones el jefe elige otro punto de la arena, lo marca un instante (línea y círculo en _draw, más su
## sonido) y va hacia él.
func iniciar_reubica() -> void:
	var mov: Dictionary = movimiento()
	var destino: Vector2 = punto_reubica(float(mov["salto"]))
	if destino.distance_to(global_position) <= DatosJefes.DISTANCIA_PUESTO * 2.0:
		return
	reubica_destino = destino
	reubica_aviso = float(mov["aviso"])
	_reubica_tiempo = reubica_aviso + destino.distance_to(global_position) / float(mov["velocidad_reubica"]) * DatosJefes.REUBICA_HOLGURA
	Sonido.sfx(StringName(mov.get("sonido", DatosJefes.SONIDO_REUBICA)), global_position)


## V2.5: punto al que se reubica: al azar en la arena, entre la mitad de «alcance» y «alcance» px, en suelo libre (la
## Archivista lo cambia por el sitio libre junto a otro pedestal).
func punto_reubica(alcance: float) -> Vector2:
	var limite: Rect2 = arena_actual().grow(-DatosJefes.RADIO * 3.0)
	var destino: Vector2 = global_position
	for intento: int in range(DatosJefes.REUBICA_INTENTOS):
		var angulo: float = Juego.rng.randf_range(0.0, TAU)
		var largo: float = Juego.rng.randf_range(alcance * 0.5, alcance)
		destino = (global_position + Vector2.from_angle(angulo) * largo).clamp(limite.position, limite.end)
		if destino.distance_to(global_position) >= alcance * 0.5:
			break
	return Sala.libre_para(self, destino, DatosJefes.RADIO)


func _sumar_recorrido(cuanto: float) -> void:
	var recorrido: Array = registro.get("recorrido", [])
	if fase >= 1 and fase <= recorrido.size():
		recorrido[fase - 1] = float(recorrido[fase - 1]) + cuanto


## V2.5 (reindexar de la Archivista): los saltos caen en suelo libre (junto a los pedestales, nunca dentro).
func _ajustar_saltos(programa: Array[Dictionary]) -> void:
	var libres: Dictionary = {}
	for desc: Dictionary in programa:
		if desc.has("salto") and desc["tipo"] == &"explosion":
			libres[int(desc["salto"])] = Sala.libre_para(self, desc["centro"], DatosJefes.RADIO)
	for desc: Dictionary in programa:
		if not desc.has("salto"):
			continue
		var i: int = int(desc["salto"])
		if desc["tipo"] == &"explosion":
			desc["centro"] = libres[i]
		else:
			desc["hasta"] = libres[i]
			desc["desde"] = libres.get(i - 1, desc["desde"])


## V2.5: ninguna ráfaga se salta una fase: un golpe deja al jefe, como mucho, justo por debajo del umbral de su fase.
func _actualizar_suelo() -> void:
	salud.suelo = salud.maxima() * DatosJefes.UMBRALES[fase - 1] - DatosJefes.SUELO_MARGEN if fase <= DatosJefes.UMBRALES.size() else 0.0


## Red contra peleas eternas: pasado DatosJefes.DESGASTE_DESDE de pelea, cada golpe que recibe el jefe pega más.
## V2.5: tope de daño por segundo de la fase (DatosJefes.TOPE_RITMO × vida máxima), que crece con el desgaste para que la
## red contra peleas eternas siga funcionando.
func _actualizar_tope() -> void:
	var ritmos: Array = DatosJefes.TOPE_RITMO.get(id_jefe, [])
	var ritmo_fase: float = float(ritmos[clampi(fase - 1, 0, ritmos.size() - 1)]) if not ritmos.is_empty() and not sin_tope else 0.0
	salud.tope_ritmo = salud.maxima() * ritmo_fase * DatosJefes.desgaste(float(registro.get("duracion", 0.0)))
	salud.tope_reserva = salud.tope_ritmo * DatosJefes.TOPE_RESERVA
	salud.tope_exceso = DatosJefes.TOPE_EXCESO


func _al_blindar(_cantidad: float, golpe: Golpe) -> void:
	if golpe.blindado:
		blindaje = DatosJefes.TOPE_AVISO
		_exceso += salud.ultimo_exceso
		if _exceso > salud.tope_ritmo * DatosJefes.PRESION_UMBRAL:
			presion = DatosJefes.PRESION_DURACION


func _desgastar(golpe: Golpe) -> void:
	golpe.dano *= DatosJefes.desgaste(float(registro["duracion"]))


## Punto al que vuelve el jefe tras una embestida (dato en DatosJefes), en suelo libre (la arena del Infinito tiene
## cobertura: nunca dentro de un muro).
func punto_base() -> Vector2:
	var limite: Rect2 = arena_actual()
	return Sala.libre_para(self, limite.get_center() + limite.size * DatosJefes.PUESTO_BASE, DatosJefes.RADIO)


## Los jefes no reciben nada (ni daño periódico) mientras son invulnerables.
func bloquea(_golpe: Golpe) -> bool:
	return salud.invulnerable


func _hay_carga() -> bool:
	for desc: Dictionary in _programa:
		if desc["tipo"] == &"carga":
			return true
	return false


func _invocados_vivos() -> int:
	var vivos: int = refuerzos_pendientes
	for id: int in invocados:
		if is_instance_id_valid(id) and (instance_from_id(id) as Enemigo).salud.vida > 0.0:
			vivos += 1
	return vivos


func _revisar_fase(_cantidad: float, _golpe: Golpe) -> void:
	if salud.vida <= 0.0:
		return
	var anterior: int = fase
	while fase <= DatosJefes.UMBRALES.size() and salud.vida < salud.maxima() * DatosJefes.UMBRALES[fase - 1]:
		fase += 1
		Eventos.publicar_jefe_fase(id_jefe, fase)
	if fase != anterior:
		registro["fase"] = fase
		_iniciar_transicion()
	elif not furia and Contratos.furia() and fase > DatosJefes.UMBRALES.size() and salud.vida < salud.maxima() * DatosContratos.FURIA_UMBRAL:
		furia = true
		registro["furia"] = true
		Efectos.disparar(&"jefe_furia", get_parent(), global_position, Vector2.UP, figura)
		Eventos.publicar_aviso("JEFE_FURIA")


func _iniciar_transicion() -> void:
	etapa = Etapa.TRANSICION
	transicion = DatosJefes.TRANSICION
	salud.invulnerable = true
	aviso_restante = 0.0
	_programa.clear()
	_ciclo = 0
	reubica_destino = Vector2.INF
	limpiar_patrones()
	var hacia: Vector2 = global_position.direction_to(objetivo.global_position)
	if global_position.distance_to(objetivo.global_position) <= DatosJefes.ONDA_RADIO:
		objetivo._empuje += (hacia if hacia != Vector2.ZERO else Vector2.RIGHT) * DatosJefes.ONDA_EMPUJE
	Efectos.disparar(&"jefe_fase", get_parent(), global_position, Vector2.UP, figura)
	Fx.lanzar(get_parent(), &"onda", global_position, Vector2.RIGHT, DatosJefes.ONDA_RADIO / DatosArte.ONDA_SPRITE_RADIO, Paleta.TINTA)
	CineJefe.fase(self, fase)
	al_cambiar_fase()


## Quita balas y amenazas del jefe (cambio de fase o muerte).
func limpiar_patrones() -> void:
	for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		var bala: Proyectil = nodo as Proyectil
		if bala.golpe != null and bala.golpe.origen == self:
			bala.retirar()
	for nodo: Node in get_tree().get_nodes_in_group(PatronJefe.GRUPO):
		nodo.queue_free()


func _al_danar_objetivo(cantidad: float, golpe: Golpe) -> void:
	var clave: String = ""
	if golpe.origen == self and golpe.etiquetas.size() > 1:
		clave = String(golpe.etiquetas[1])
	elif is_instance_valid(golpe.origen) and golpe.origen.get_instance_id() in invocados:
		clave = "invocacion"
	elif golpe.etiquetas.has(&"borde"):
		clave = "borde"
	if clave.is_empty():
		return
	var danos: Dictionary = registro["danos"]
	danos[clave] = float(danos.get(clave, 0.0)) + cantidad


func _al_morir(golpe: Golpe) -> void:
	registro["derrotado"] = true
	limpiar_patrones()
	for id: int in invocados:
		if is_instance_id_valid(id):
			var esbirro: Enemigo = instance_from_id(id) as Enemigo
			if esbirro.salud.vida > 0.0:
				esbirro.desvanecer()
	Efectos.disparar(&"jefe_muerte", get_parent(), global_position, Vector2.UP, figura)
	CineJefe.derrota(self)
	Eventos.publicar_jefe_derrotado(id_jefe)
	super(golpe)


## El bot: rumbo para apartarse de la línea de la embestida mientras avisa. V2.5: también de un abanico que sale hacia
## donde estaba (el jefe ahora se mueve y dispara desde cualquier sitio: quedarse en la línea del cono es comérselo).
func esquiva(pos: Vector2) -> Vector2:
	var datos: Dictionary = datos_patron(patron, objetivo.clase, objetivo.arma) if etapa == Etapa.AVISO else {}
	# V2.5: el borrado en marcha cruza de lado sin embestir: apartarse de lado sería meterse en su estela.
	if datos.is_empty() or not bool(datos.get("toca", true)):
		return Vector2.ZERO
	if not datos["emisor"] in DatosJefes.EMISORES_EMBISTEN and not apunta_al_jugador(datos):
		return Vector2.ZERO
	var lateral: Vector2 = _rumbo_ataque.orthogonal()
	return lateral if (pos - global_position).dot(lateral) >= 0.0 else -lateral


## V2.5: abanico, ráfaga apuntada o desliz con un cono estrecho (hasta DatosJefes.BOT_ARCO_APARTARSE) que cubre la línea
## hacia donde estaba el jugador al empezar el aviso: se sale de él apartándose de lado. De uno ancho no se sale así (mejor
## buscar el hueco entre balas, como siempre).
static func apunta_al_jugador(datos: Dictionary) -> bool:
	if not datos["emisor"] in [&"abanico", &"apuntado", &"desliz"] or float(datos.get("arco", 0.0)) > DatosJefes.BOT_ARCO_APARTARSE:
		return false
	if datos["emisor"] != &"abanico":
		return true
	for direccion: float in datos["direcciones"]:
		if absf(direccion) <= float(datos["arco"]) * 0.5:
			return true
	return false


## El bot: punto seguro más cercano (hueco de muro, zona segura o centro de la arena); Vector2.INF si no hay.
func refugio(pos: Vector2) -> Vector2:
	var mejor: Vector2 = Vector2.INF
	var urgencia: float = INF
	for nodo: Node in get_tree().get_nodes_in_group(PatronJefe.GRUPO):
		var amenaza: PatronJefe = nodo as PatronJefe
		var punto: Vector2 = amenaza.refugio(pos)
		if punto == Vector2.INF:
			continue
		var orden: float = amenaza.prioridad(pos)
		if orden < urgencia or (is_equal_approx(orden, urgencia) and pos.distance_to(punto) < pos.distance_to(mejor)):
			mejor = punto
			urgencia = orden
	return mejor


## Ganchos para cada jefe.
func preparar_patron(_id: StringName) -> void:
	pass

func al_cambiar_fase() -> void:
	pass

func avanzar_jefe(_delta: float) -> void:
	pass

func invulnerable_fijo() -> bool:
	return false


## Cambia al sprite de la fase actual (CERBERO pierde cabezas).
func _cargar_tiras() -> void:
	if figura != null:
		figura.configurar(id_sprite())


func carpeta_sprite() -> String:
	return String(id_jefe)


func id_sprite() -> StringName:
	return Arte.id_jefe(id_jefe, fase) if StringName(carpeta_sprite()) == id_jefe else StringName(carpeta_sprite())


func pie_sprite() -> float:
	return DatosArte.PIE_JEFE


func actualizar_figura() -> void:
	figura.mirar(_rumbo_ataque)
	figura.tenir(Figura.estado_visible(salud.estados))
	figura.animar(&"atacar" if etapa in [Etapa.AVISO, Etapa.EJECUCION] else &"quieto")


func _draw() -> void:
	var color: Color = Efectos.color_destello(self, Paleta.ENEMIGO)
	if salud.invulnerable and int(_reloj * 20.0) % 2 == 0:
		color.a = 0.45
	if figura != null:
		actualizar_figura()
		figura.modulate.a = color.a
	else:
		dibujar_cuerpo(color)
	if etapa == Etapa.AVISO:
		# V2.2: un patrón con estado avisa con su color y su glifo sobre el jefe.
		var estado_patron: StringName = StringName(datos_patron(patron, objetivo.clase, objetivo.arma).get("estado", &""))
		var alfa: float = lerpf(0.35, 0.95, 1.0 - aviso_restante / maxf(0.01, float(datos_patron(patron, objetivo.clase, objetivo.arma)["aviso"])))
		_dibujar_telegrafia(Color(Paleta.ENEMIGO if estado_patron == &"" else DibujoEstados.color(estado_patron), alfa))
		DibujoEstados.sello(self, estado_patron, Vector2(0.0, -DatosJefes.RADIO - 12.0), alfa)
	if reubica_destino != Vector2.INF:
		# V2.5: a dónde se va a reubicar (línea y círculo) mientras dura su aviso y el viaje.
		var marca: Color = Color(Paleta.TINTA, DatosJefes.DIBUJO_ALFA_REUBICA)
		draw_line(Vector2.ZERO, to_local(reubica_destino), marca, 1.5)
		draw_arc(to_local(reubica_destino), DatosJefes.RADIO + 4.0, 0.0, TAU, 24, marca, 2.0)
	if etapa == Etapa.TRANSICION:
		var avance: float = 1.0 - transicion / DatosJefes.TRANSICION
		draw_arc(Vector2.ZERO, DatosJefes.ONDA_RADIO * avance, 0.0, TAU, 48, Color(Paleta.TINTA, 1.0 - avance), 3.0)


func dibujar_cuerpo(color: Color) -> void:
	draw_circle(Vector2.ZERO, DatosJefes.RADIO, Paleta.FONDO)
	draw_circle(Vector2.ZERO, DatosJefes.RADIO, color, false, 2.5)
	draw_circle(Vector2.ZERO, DatosJefes.RADIO * 0.35, color)


func _dibujar_telegrafia(color: Color) -> void:
	var datos: Dictionary = datos_patron(patron, objetivo.clase, objetivo.arma)
	var base: float = _rumbo_ataque.angle()
	match datos["emisor"]:
		&"abanico", &"apuntado":
			var direcciones: Array = datos.get("direcciones", [0.0])
			for direccion: float in direcciones:
				var medio: float = float(datos["arco"]) * 0.5
				draw_line(Vector2.ZERO, Vector2.from_angle(base + direccion - medio) * 60.0, color, 1.5)
				draw_line(Vector2.ZERO, Vector2.from_angle(base + direccion + medio) * 60.0, color, 1.5)
		&"carga":
			var largo: float = float(datos["distancia"])
			draw_line(Vector2.ZERO, _rumbo_ataque * largo, Color(color, color.a * 0.35), (DatosJefes.RADIO + DatosClases.RADIO) * 2.0)
			draw_line(Vector2.ZERO, _rumbo_ataque * largo, color, 1.5)
		&"invocar":
			draw_arc(Vector2.ZERO, DatosJefes.RADIO + 10.0, 0.0, TAU, 24, Color(Paleta.XP, color.a), 2.0)
		&"rebote", &"estela", &"desliz":
			# V2.5: el recorrido entero (con sus rebotes), los charcos que dejará y desde dónde dispara. Estos emisores no
			# usan el azar (sin «rng»: dibujar no puede gastar Juego.rng ni crear otro generador).
			var contexto: Dictionary = {"centro": global_position, "objetivo": _apunte, "arena": arena_actual(),
				"rng": null, "clase": objetivo.clase}
			for desc: Dictionary in Emisor.programa(datos, contexto):
				match desc["tipo"]:
					&"carga":
						if bool(desc.get("toca", true)):
							draw_line(to_local(desc["desde"]), to_local(desc["hasta"]), Color(color, color.a * 0.35), (DatosJefes.RADIO + DatosClases.RADIO) * 2.0)
						draw_line(to_local(desc["desde"]), to_local(desc["hasta"]), color, 1.5)
					&"explosion":
						draw_arc(to_local(desc["centro"]), float(desc["radio"]), 0.0, TAU, 16, Color(color, color.a * 0.5), 1.0)
					&"bala":
						draw_line(to_local(desc["pos"]), to_local(desc["pos"]) + (desc["dir"] as Vector2) * DatosJefes.DIBUJO_DESLIZ_LARGO, color, 1.0)
		&"explosion", &"marca":
			draw_arc(to_local(_apunte), float(datos["radio"]), 0.0, TAU, 32, color, 1.5)
		&"pulso":
			draw_arc(Vector2.ZERO, float(datos["radio"]), 0.0, TAU, 40, color, 1.5)
		&"cron":
			# V2-4: los sitios donde caerán los procesos de la copia de cron.
			var lado: Vector2 = _rumbo_ataque.orthogonal()
			for i: int in range(int(datos["procesos"])):
				var desvio: Vector2 = Vector2.ZERO if i == 0 else lado * float(datos["separacion"]) * (1.0 if i % 2 == 1 else -1.0) * ceilf(i * 0.5)
				draw_arc(to_local(_apunte + desvio), float(datos["radio"]), 0.0, TAU, 24, color, 1.5)
		_:
			draw_arc(Vector2.ZERO, DatosJefes.RADIO + 6.0 + 10.0 * (1.0 - aviso_restante), 0.0, TAU, 32, color, 2.0)
