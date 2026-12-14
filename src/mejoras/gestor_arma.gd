class_name GestorArma
extends RefCounted

## V2-3: arma equipada con rareza («firmware»): multiplicador de la rareza, sus módulos y su efecto legendario.
## Todo daño pasa por `Salud.recibir`; los golpes del arma salen de `Jugador._crear_golpe` (etiqueta "ataque") y los
## extra de los módulos (esquirlas, grietas, marcas, desbordamiento) no llevan "ataque": no encadenan entre sí.
## Números en src/datos/rarezas_arma.gd (DatosRarezasArma).

signal cambiada()
## Un módulo o legendario hizo su efecto (para el informe del bot, las pruebas y los FX).
signal efecto(id: StringName)

var jugador: Jugador
var arma: Dictionary = {}
## Ataques del arma hechos (eco, carga) y golpes conectados (parásito).
var ataques: int = 0
var golpes: int = 0
var bajas: int = 0
var _ecos: Array[float] = []
var _blanco: int = 0
var _tension: int = 0
var _tension_reloj: float = 0.0
var desfase_restante: int = 0
var _desfase_ahora: bool = false
var _quieto: float = 0.0
var centinela_activo: bool = false
var _polaridad_reloj: float = 0.0
## Mitad activa de la polaridad: &"fuego" o &"hielo".
var polaridad: StringName = &"fuego"
var _carga_ahora: bool = false
var panico_listo: bool = false
var _tocados: Dictionary[int, bool] = {}
var grietas: Array[Dictionary] = []
var marcas: Array[Dictionary] = []
## Efectos hechos (id → veces) en esta sala.
var usados: Dictionary = {}


func _init(dueno: Jugador) -> void:
	jugador = dueno


func equipar(nueva: Dictionary) -> void:
	var anterior_desfase: bool = desfase_restante > 0
	arma = DatosRarezasArma.normalizar(jugador.clase, nueva)
	ataques = 0
	golpes = 0
	_ecos.clear()
	_tension = 0
	_blanco = 0
	desfase_restante = 0
	if anterior_desfase:
		jugador.estadisticas.quitar(&"firmware_desfase")
	_poner_centinela(false)
	_polaridad_reloj = 0.0
	polaridad = &"fuego"
	_actualizar_polaridad()
	cambiada.emit()


func rareza() -> StringName:
	return StringName(arma.get("rareza", DatosRarezasArma.COMUN))


func modulos() -> Array:
	return arma.get("modulos", [])


func legendario() -> StringName:
	return StringName(arma.get("legendario", ""))


func tiene(id: StringName) -> bool:
	return String(id) in modulos() or legendario() == id


func _anotar(id: StringName) -> void:
	usados[id] = int(usados.get(id, 0)) + 1
	efecto.emit(id)


## Multiplicador de daño de cada golpe del arma (rareza, V2.2: afinidad de un arma de botín con la clase, y centinela).
func factor_golpe() -> float:
	var factor: float = DatosRarezasArma.multiplicador(rareza()) * DatosArmasBotin.factor_afinidad(jugador.clase, StringName(arma.get("base", "")))
	if centinela_activo:
		factor *= 1.0 + DatosRarezasArma.CENTINELA_DANO
	return factor


## Velocidad de bala extra (centinela).
func factor_bala() -> float:
	return 1.0 + DatosRarezasArma.CENTINELA_ALCANCE if centinela_activo else 1.0


## Antes de cada ataque del arma (no los repetidos): carga, desfase y el pánico del kernel. Devuelve el factor del ataque.
func antes_de_atacar() -> float:
	ataques += 1
	var factor: float = 1.0
	_carga_ahora = tiene(&"carga") and ataques % DatosRarezasArma.CARGA_CADA == 0
	if _carga_ahora:
		factor *= DatosRarezasArma.CARGA_FACTOR
		_anotar(&"carga")
		_fx(&"firmware_carga", jugador.global_position)
	_desfase_ahora = desfase_restante > 0
	if _desfase_ahora:
		_anotar(&"desfase")
	if panico_listo and tiene(&"kernel_panic"):
		panico_listo = false
		_kernel_panic()
	return factor


## Tras el ataque: eco (cada 4.º, 0,2 s después al 60 %) y fork fantasma (el doble en espejo al 40 %).
func tras_atacar() -> void:
	_carga_ahora = false
	if _desfase_ahora:
		_desfase_ahora = false
		desfase_restante -= 1
		if desfase_restante <= 0:
			desfase_restante = 0
			jugador.estadisticas.quitar(&"firmware_desfase")
	if tiene(&"eco") and ataques % DatosRarezasArma.ECO_CADA == 0:
		_ecos.append(DatosRarezasArma.ECO_RETARDO)
	if tiene(&"fork_fantasma"):
		_anotar(&"fork_fantasma")
		_fx(&"firmware_fork_fantasma", jugador.global_position)
		jugador.ataque_extra(DatosRarezasArma.FANTASMA_FACTOR, -jugador.frente)


## El ataque en curso es cargado (empuje extra y destello).
func carga_activa() -> bool:
	return _carga_ahora


## El golpe ignora el escudo frontal y la armadura (desfase tras un dash).
func desfase_activo() -> bool:
	return desfase_restante > 0


func al_dash() -> void:
	if not tiene(&"desfase"):
		return
	desfase_restante = DatosRarezasArma.DESFASE_ATAQUES
	jugador.estadisticas.modificar(&"firmware_desfase", &"cadencia", 0.0, 1.0, DatosRarezasArma.DESFASE_CADENCIA)
	_fx(&"firmware_desfase", jugador.global_position)


func avanzar(delta: float) -> void:
	for i: int in range(_ecos.size() - 1, -1, -1):
		_ecos[i] -= delta
		if _ecos[i] <= 0.0:
			_ecos.remove_at(i)
			_anotar(&"eco")
			_fx(&"firmware_eco", jugador.global_position)
			jugador.ataque_extra(DatosRarezasArma.ECO_FACTOR, jugador.frente)
	if _tension_reloj > 0.0:
		_tension_reloj -= delta
		if _tension_reloj <= 0.0:
			_tension = 0
	if tiene(&"centinela"):
		var quieto: bool = jugador.velocity.length() <= DatosRarezasArma.CENTINELA_VELOCIDAD_MINIMA and (jugador.control == null or jugador.control.movimiento == Vector2.ZERO)
		_quieto = _quieto + delta if quieto else 0.0
		_poner_centinela(_quieto >= DatosRarezasArma.CENTINELA_QUIETO)
	if tiene(&"polaridad"):
		_polaridad_reloj += delta
		if _polaridad_reloj >= DatosRarezasArma.POLARIDAD_PERIODO:
			_polaridad_reloj -= DatosRarezasArma.POLARIDAD_PERIODO
			polaridad = &"hielo" if polaridad == &"fuego" else &"fuego"
			_actualizar_polaridad()
			_fx(&"firmware_polaridad", jugador.global_position)
	_avanzar_grietas(delta)
	_avanzar_marcas(delta)


func _poner_centinela(activo: bool) -> void:
	if activo == centinela_activo:
		return
	centinela_activo = activo
	if activo:
		jugador.estadisticas.modificar(&"firmware_centinela", &"alcance", 0.0, 1.0, DatosRarezasArma.CENTINELA_ALCANCE)
		_anotar(&"centinela")
		_fx(&"firmware_centinela", jugador.global_position)
	else:
		jugador.estadisticas.quitar(&"firmware_centinela")


## Polaridad: la mitad activa cuenta como etiqueta FUEGO o HIELO para las sinergias.
func _actualizar_polaridad() -> void:
	if jugador.gestor == null:
		return
	jugador.gestor.etiquetas_extra.clear()
	if tiene(&"polaridad"):
		jugador.gestor.etiquetas_extra[&"FUEGO" if polaridad == &"fuego" else &"HIELO"] = true
	jugador.gestor.sinergias.actualizar(jugador.gestor.etiquetas(), false)


## Color del arma (la polaridad lo cambia).
func color() -> Color:
	if tiene(&"polaridad"):
		return Color("#ff6b3c") if polaridad == &"fuego" else Color("#7dc8ff")
	return DatosRarezasArma.color(rareza())


# --- Golpes del arma (GestorCombate.preparar / confirmar) ---

## Antes de aplicar el daño: sobretensión, día cero y polaridad.
func preparar(golpe: Golpe, enemigo: Enemigo) -> void:
	if not golpe.etiquetas.has(&"ataque"):
		return
	var id: int = enemigo.get_instance_id()
	if tiene(&"sobretension"):
		if id == _blanco and _tension_reloj > 0.0:
			_tension += 1
		else:
			_tension = 0
		_blanco = id
		_tension_reloj = DatosRarezasArma.SOBRETENSION_VENTANA
		var extra: float = minf(DatosRarezasArma.SOBRETENSION_MAXIMO, _tension * DatosRarezasArma.SOBRETENSION_PASO)
		if extra > 0.0:
			golpe.dano *= 1.0 + extra
			_anotar(&"sobretension")
	if tiene(&"dia_cero") and not _tocados.has(id):
		_tocados[id] = true
		golpe.critico = true
		golpe.agregar_estado(&"corrupto")
		_anotar(&"dia_cero")
		_fx(&"firmware_dia_cero", enemigo.global_position)
	if tiene(&"polaridad") and Juego.rng.randf() < DatosRarezasArma.POLARIDAD_PROB:
		golpe.agregar_estado(&"quemado" if polaridad == &"fuego" else &"lag")
		_anotar(&"polaridad")


## Tras aplicar el daño (`dano` es el daño antes de recortarlo a la vida que quedaba).
func confirmar(golpe: Golpe, enemigo: Enemigo, dano: float) -> void:
	if dano <= 0.0 or not golpe.etiquetas.has(&"ataque"):
		return
	golpes += 1
	var punto: Vector2 = enemigo.global_position
	if tiene(&"iman"):
		_iman(punto, enemigo)
	if tiene(&"parasito") and golpes % DatosRarezasArma.PARASITO_GOLPES == 0:
		var curado: float = jugador.mejoras.curar_acotado(jugador.salud.maxima() * DatosRarezasArma.PARASITO_CURA)
		_anotar(&"parasito")
		if curado > 0.0:
			_fx(&"firmware_parasito", jugador.global_position)
	if tiene(&"ttl"):
		marcas.append({"pos": punto, "id": enemigo.get_instance_id(), "dano": dano * DatosRarezasArma.TTL_FACTOR, "resta": DatosRarezasArma.TTL_RETARDO})
		_anotar(&"ttl")
	if tiene(&"segfault") and golpe.critico:
		_abrir_grieta(punto, dano)
	if enemigo.salud.vida <= 0.0:
		_al_matar_con_arma(golpe, enemigo, dano)


func _al_matar_con_arma(_golpe: Golpe, enemigo: Enemigo, dano: float) -> void:
	var punto: Vector2 = enemigo.global_position
	if tiene(&"fragmentacion"):
		_fragmentar(punto, dano)
	if tiene(&"minero"):
		_anotar(&"minero")
		Juego.moneda(&"bits", DatosRarezasArma.MINERO_BITS)
		var flujo: Partida = _partida()
		if flujo != null and Juego.rng.randf() < DatosRarezasArma.MINERO_LLAVE:
			flujo.exploracion.sumar_llaves(1, "minero")
			_fx(&"firmware_minero", punto)
	if tiene(&"desbordamiento"):
		# `dano` ya trae el crítico y la armadura (Salud.recibir); sobra lo que pasó de la vida que le quedaba.
		var sobra: float = dano - enemigo._vida_antes_golpe
		_desbordar(enemigo, sobra, DatosRarezasArma.DESBORDAMIENTO_SALTOS)


## Baja de cualquier origen (kernel panic cuenta todas).
func al_matar(_enemigo: Enemigo) -> void:
	bajas += 1
	if tiene(&"kernel_panic") and bajas % DatosRarezasArma.PANICO_BAJAS == 0:
		panico_listo = true


# --- Efectos ---

func _iman(punto: Vector2, golpeado: Enemigo) -> void:
	var movidos: int = 0
	for enemigo: Enemigo in jugador.mejoras.enemigos():
		if enemigo == golpeado or enemigo is Jefe:
			continue
		var distancia: float = enemigo.global_position.distance_to(punto)
		if distancia > DatosRarezasArma.IMAN_RADIO or distancia <= DatosEnemigos.RADIO * 2.0:
			continue
		var paso: float = minf(DatosRarezasArma.IMAN_TIRON, distancia - DatosEnemigos.RADIO * 2.0)
		enemigo.move_and_collide(enemigo.global_position.direction_to(punto) * paso)
		movidos += 1
	if movidos > 0:
		_anotar(&"iman")
		_fx(&"firmware_iman", punto)


func _fragmentar(punto: Vector2, dano: float) -> void:
	_anotar(&"fragmentacion")
	_fx(&"firmware_fragmentacion", punto)
	var padre: Node = jugador.get_parent()
	if padre == null:
		return
	for i: int in range(DatosRarezasArma.FRAGMENTOS):
		var rumbo: Vector2 = Vector2.RIGHT.rotated(TAU * i / DatosRarezasArma.FRAGMENTOS)
		var esquirla: Proyectil = Proyectil.new()
		esquirla.configurar(punto + rumbo * DatosEnemigos.RADIO, rumbo, DatosRarezasArma.FRAGMENTO_VELOCIDAD,
			Golpe.new(dano * DatosRarezasArma.FRAGMENTO_FACTOR, jugador), true, DatosRarezasArma.FRAGMENTO_DURACION)
		padre.add_child.call_deferred(esquirla)


func _desbordar(desde: Enemigo, sobra: float, saltos: int) -> void:
	var excluidos: Array[int] = [desde.get_instance_id()]
	var origen: Vector2 = desde.global_position
	while sobra > 0.0 and saltos > 0:
		var vecino: Enemigo = jugador.mejoras.cercano(origen, DatosRarezasArma.DESBORDAMIENTO_RADIO, excluidos)
		if vecino == null:
			return
		saltos -= 1
		excluidos.append(vecino.get_instance_id())
		var vida: float = vecino.salud.vida
		Efectos.arco_electrico(jugador.get_parent() as Node2D, origen, vecino.global_position)
		_fx(&"firmware_desbordamiento", vecino.global_position)
		_anotar(&"desbordamiento")
		vecino.salud.recibir(Golpe.new(sobra, jugador))
		sobra -= vida
		origen = vecino.global_position


func _kernel_panic() -> void:
	_anotar(&"kernel_panic")
	_fx(&"firmware_kernel_panic", jugador.global_position)
	for enemigo: Enemigo in jugador.mejoras.enemigos():
		if enemigo is Jefe:
			enemigo.salud.estados.aplicar(&"lag")
		else:
			enemigo.salud.estados.congelar(DatosRarezasArma.PANICO_CONGELA)


func _abrir_grieta(punto: Vector2, dano: float) -> void:
	if grietas.size() >= DatosRarezasArma.SEGFAULT_MAXIMO:
		grietas.pop_front()
	grietas.append({"pos": punto, "dps": dano * DatosRarezasArma.SEGFAULT_FACTOR, "resta": DatosRarezasArma.SEGFAULT_DURACION, "tick": 0.0})
	_anotar(&"segfault")
	_fx(&"firmware_segfault", punto)


func _avanzar_grietas(delta: float) -> void:
	for i: int in range(grietas.size() - 1, -1, -1):
		var grieta: Dictionary = grietas[i]
		grieta["resta"] = float(grieta["resta"]) - delta
		grieta["tick"] = float(grieta["tick"]) + delta
		while float(grieta["tick"]) >= DatosRarezasArma.SEGFAULT_TICK:
			grieta["tick"] = float(grieta["tick"]) - DatosRarezasArma.SEGFAULT_TICK
			_area(grieta["pos"], DatosRarezasArma.SEGFAULT_RADIO, float(grieta["dps"]) * DatosRarezasArma.SEGFAULT_TICK)
		if float(grieta["resta"]) <= 0.0:
			grietas.remove_at(i)


func _avanzar_marcas(delta: float) -> void:
	for i: int in range(marcas.size() - 1, -1, -1):
		var marca: Dictionary = marcas[i]
		marca["resta"] = float(marca["resta"]) - delta
		if float(marca["resta"]) > 0.0:
			continue
		marcas.remove_at(i)
		# La marca estalla sobre el enemigo marcado (si sigue vivo); no encadena con otras marcas.
		if not is_instance_id_valid(int(marca["id"])):
			continue
		var marcado: Enemigo = instance_from_id(int(marca["id"])) as Enemigo
		if marcado == null or marcado.salud.vida <= 0.0:
			continue
		_fx(&"firmware_ttl", marcado.global_position)
		marcado.salud.recibir(Golpe.new(float(marca["dano"]), jugador))


## Daño en área de los módulos (sin etiqueta "ataque": no encadena con otros módulos).
func _area(pos: Vector2, radio: float, dano: float) -> void:
	if jugador.get_parent() == null:
		return
	for enemigo: Enemigo in jugador.mejoras.enemigos():
		if enemigo.global_position.distance_to(pos) <= radio + DatosEnemigos.RADIO and AreaDano.visible_entre(jugador, pos, enemigo.global_position):
			enemigo.salud.recibir(Golpe.new(dano, jugador))


func _fx(id: StringName, pos: Vector2) -> void:
	if jugador.is_inside_tree():
		Efectos.disparar(id, jugador.get_parent(), pos, Vector2.UP)


func _partida() -> Partida:
	var sala: Node = jugador.get_parent()
	return sala.get_parent() as Partida if sala != null else null
