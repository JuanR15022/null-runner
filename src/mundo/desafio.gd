class_name Desafio
extends Node2D

## Sala de desafío (GDD §14.5): una regla especial que se vigila mientras dura el combate.
## Cumplirla da premio doble; fallarla no mata, solo deja el premio normal.

## Fuente del modificador de recarga de «solo habilidad» en las estadísticas de NULL.
const FUENTE: StringName = &"desafio_solo_habilidad"

var regla: StringName = &"sin_dano"
var sala: Sala
var fallado: bool = false
var nodo_vida: float = DatosSecretos.PROTEGER_VIDA
## Golpes recibidos por NULL en la sala (los periódicos, como la quemadura, no cuentan como impacto aparte).
var impactos: int = 0
var _dashes: int = 0
var _ataques: int = 0
var _borrado_previo: float = 0.0
var _reloj: float = 0.0
var _nodo: Interactuable
var _salud_nodo: Salud


## Prepara la sala según la regla (llamar con la sala ya lista y antes de que empiece la primera oleada).
func preparar(actual: Sala) -> void:
	sala = actual
	_dashes = sala.jugador.dashes_hechos
	_ataques = sala.jugador.ataques_hechos
	_borrado_previo = float(Juego.partida.get("dano_por_tipo", {}).get("borrado", 0.0))
	sala.jugador.salud.danado.connect(_al_recibir)
	match regla:
		&"horda":
			var base: Array[Array] = sala.oleadas.duplicate()
			var indice: int = 0
			var objetivo: int = base.size() + DatosSecretos.HORDA_EXTRA
			while sala.oleadas.size() < objetivo and not base.is_empty():
				sala.oleadas.append(base[indice % base.size()].duplicate())
				indice += 1
		&"oscuras":
			# Oscurece la sala (su CanvasModulate) y deja solo una luz corta alrededor de NULL.
			sala.oscurecer(DatosSecretos.OSCURAS_LUZ)
			var luz: PointLight2D = Luces.crear(sala.jugador, &"jugador")
			if luz != null:
				luz.texture_scale = DatosSecretos.OSCURAS_RADIO
				for otra: Node in sala.jugador.get_children():
					if otra is PointLight2D and otra != luz:
						otra.queue_free()
		&"solo_habilidad":
			sala.jugador.estadisticas.modificar(FUENTE, &"enfriamiento", 0.0, DatosSecretos.SOLO_HABILIDAD_ENFRIAMIENTO)
		&"proteger":
			var estadisticas: Estadisticas = Estadisticas.new({&"vida_max": DatosSecretos.PROTEGER_VIDA})
			_salud_nodo = Salud.new(estadisticas)
			_nodo = Interactuable.new()
			_nodo.tipo = &"nodo"
			_nodo.usado = true
			_nodo.datos = {"vida": nodo_vida}
			# V2-1: nunca sobre una casilla sólida (el centro puede ser un hueco) ni pegado a la decoración.
			_nodo.celda = Exploracion.celda_libre(sala, sala.datos.tamano / 2)
			_nodo.position = sala.datos.centro(_nodo.celda)
			sala.add_child(_nodo)
	if actual != null and is_instance_valid(actual.jugador):
		Efectos.disparar(&"desafio_inicio", actual, actual.jugador.global_position)


func _physics_process(delta: float) -> void:
	if sala == null or sala.despejada or fallado:
		if sala != null and is_instance_valid(sala.jugador):
			sala.jugador.estadisticas.quitar(FUENTE)
		return
	_reloj += delta
	match regla:
		&"suelo_borra":
			if fmod(_reloj, DatosSecretos.BORRADO_INTERVALO) < delta:
				_borrar_baldosa()
		&"proteger":
			if fmod(_reloj, DatosSecretos.PROTEGER_INTERVALO) < delta:
				_atacar_nodo()
	if not cumpliendo():
		fallado = true
		if is_instance_valid(sala.jugador):
			Efectos.disparar(&"desafio_fallado", sala, sala.jugador.global_position)


## La regla sigue cumpliéndose en este instante.
func cumpliendo() -> bool:
	if fallado:
		return false
	match regla:
		&"sin_dano":
			return impactos <= DatosSecretos.SIN_DANO_IMPACTOS
		&"contrarreloj":
			return sala.tiempo <= DatosSecretos.CONTRARRELOJ
		&"horda":
			return sala.tiempo <= DatosSecretos.HORDA_TIEMPO
		&"sin_dash":
			return sala.jugador.dashes_hechos == _dashes
		&"oscuras":
			return sala.dano_recibido <= sala.jugador.salud.maxima() * DatosSecretos.OSCURAS_DANO
		&"suelo_borra":
			return float(Juego.partida.get("dano_por_tipo", {}).get("borrado", 0.0)) <= _borrado_previo
		&"solo_habilidad":
			return sala.jugador.ataques_hechos == _ataques
		&"proteger":
			return _salud_nodo == null or _salud_nodo.vida > 0.0
	return true


func _al_recibir(cantidad: float, golpe: Golpe) -> void:
	if cantidad > 0.0 and not golpe.etiquetas.has(&"periodico") and not sala.despejada:
		impactos += 1


## Resultado al despejar la sala.
func cumplido() -> bool:
	return cumpliendo()


## Suelo que se borra: una baldosa al azar se vuelve peligro (aviso y golpe) cerca del jugador.
func _borrar_baldosa() -> void:
	var celda: Vector2i = sala.navegacion.celda(sala.jugador.global_position)
	var desvio: Vector2i = Vector2i(Juego.rng.randi_range(-2, 2), Juego.rng.randi_range(-2, 2))
	var punto: Vector2i = celda + desvio
	if not Rect2i(Vector2i.ONE, sala.datos.tamano - Vector2i(2, 2)).has_point(punto) or not sala.datos.transitable(punto.y * sala.datos.tamano.x + punto.x):
		return
	var peligro: Peligro = Peligro.new()
	peligro.position = sala.datos.centro(punto)
	peligro.objetivo = sala.jugador
	peligro.forma = Peligro.Forma.BALDOSA
	peligro.radio = DatosSala.TILE * 0.5
	peligro.aviso = DatosSecretos.BORRADO_AVISO
	peligro.duracion = DatosSecretos.BORRADO_AVISO
	peligro.golpe = Golpe.new(DatosSecretos.BORRADO_DANO)
	peligro.golpe.etiquetas.append(&"borrado")
	add_child(peligro)


## Proteger un nodo: los enemigos que se le acercan le quitan vida.
func _atacar_nodo() -> void:
	if _salud_nodo == null or not is_instance_valid(_nodo):
		return
	var vida_antes: float = _salud_nodo.vida
	for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Enemigo = nodo as Enemigo
		if enemigo.get_parent() == sala and enemigo.global_position.distance_to(_nodo.global_position) <= DatosSecretos.PROTEGER_RADIO:
			var golpe: Golpe = Golpe.new(DatosSecretos.PROTEGER_DANO, enemigo)
			golpe.etiquetas.append(&"nodo")
			_salud_nodo.recibir(golpe)
	if _salud_nodo.vida < vida_antes:
		Efectos.disparar(&"nodo_golpeado", sala, _nodo.global_position, Vector2.UP, _nodo.figura)
		Efectos.destello(_nodo)
	_nodo.datos["vida"] = _salud_nodo.vida
	nodo_vida = _salud_nodo.vida


## Daño directo al nodo (pruebas).
func danar_nodo(cantidad: float) -> void:
	if _salud_nodo != null:
		_salud_nodo.recibir(Golpe.new(cantidad))
		nodo_vida = _salud_nodo.vida
