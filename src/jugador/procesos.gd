class_name Procesos
extends Node2D

## V2-4: pasiva de la Daemonista. Procesos (drones) permanentes que orbitan a NULL y disparan al enemigo MARCADO (la orden
## de la consola marca 3 s; +50 % de daño contra él) o, si no hay, al más cercano. Con el enjambre giran como sierra
## mientras se ataca (no disparan). `sudo kill` sacrifica uno (vuelve a los 6 s). Cuentan como invocaciones: su golpe sale
## de `GestorCombate.golpe_invocacion` (botnet y Enjambre) y son nodos de la Red en malla.
## Hijo del jugador: se mueve con él. Todo azar sale de Juego.rng (no usa).

var jugador: Jugador
var edad: float = 0.0
## Segundos que quedan de sierra (enjambre).
var sierra: float = 0.0
## Enemigos marcados: id de instancia → {"enemigo": Enemigo, "t": segundos}.
var marcas: Dictionary[int, Dictionary] = {}
## Disparos hechos por los procesos (informe y pruebas).
var disparos: int = 0
var _nodos: Array[Proceso] = []


static func crear(dueno: Jugador) -> Procesos:
	var nodo: Procesos = Procesos.new()
	nodo.name = &"Procesos"
	nodo.jugador = dueno
	nodo.z_index = 1
	dueno.add_child(nodo)
	nodo.ajustar()
	return nodo


func _physics_process(delta: float) -> void:
	if not is_instance_valid(jugador) or jugador.salud == null or jugador.salud.vida <= 0.0:
		return
	avanzar(delta)


## Procesos que tocan: los de base y los de Proceso hijo.
func cantidad() -> int:
	return DatosPersonajes.PROCESOS_BASE + roundi(jugador.gestor.valor(&"proceso_hijo"))


## Crea o quita procesos hasta tener `cantidad()` (tras subir o bajar Proceso hijo).
func ajustar() -> void:
	var deseados: int = cantidad()
	while _nodos.size() < deseados:
		var nuevo: Proceso = Proceso.new()
		nuevo.indice = _nodos.size()
		add_child(nuevo)
		_nodos.append(nuevo)
	while _nodos.size() > deseados:
		var sobra: Proceso = _nodos.pop_back()
		sobra.queue_free()


func nodos() -> Array[Proceso]:
	return _nodos


## Procesos presentes (no sacrificados).
func nodos_activos() -> Array[Node2D]:
	var lista: Array[Node2D] = []
	for nodo: Proceso in _nodos:
		if nodo.ausente <= 0.0:
			lista.append(nodo)
	return lista


func activos() -> int:
	return nodos_activos().size()


func activar_sierra() -> void:
	sierra = DatosPersonajes.SIERRA_DURACION


## Factor del daño de la sierra del enjambre según los procesos presentes (mínimo SIERRA_MINIMO).
func factor_sierra() -> float:
	return maxf(DatosPersonajes.SIERRA_MINIMO, float(activos()) / DatosPersonajes.PROCESOS_BASE)


func marcar(enemigo: Enemigo) -> void:
	if not is_instance_valid(enemigo):
		return
	var nueva: bool = not marcas.has(enemigo.get_instance_id())
	marcas[enemigo.get_instance_id()] = {"enemigo": enemigo, "t": DatosPersonajes.MARCA_DURACION}
	if nueva and enemigo.is_inside_tree():
		Efectos.disparar(&"daemon_marca", enemigo.get_parent(), enemigo.global_position, Vector2.UP, enemigo.figura)


func desmarcar(enemigo: Enemigo) -> void:
	if is_instance_valid(enemigo):
		marcas.erase(enemigo.get_instance_id())


func marcado(enemigo: Enemigo) -> bool:
	return is_instance_valid(enemigo) and marcas.has(enemigo.get_instance_id())


## Marcado vivo más cercano a `pos` dentro de `radio` (null si no hay).
func marcado_cercano(pos: Vector2, radio: float) -> Enemigo:
	var mejor: Enemigo
	var limite: float = radio * radio
	for marca: Dictionary in marcas.values():
		var enemigo: Enemigo = marca["enemigo"]
		if not is_instance_valid(enemigo) or enemigo.salud.vida <= 0.0:
			continue
		var distancia: float = pos.distance_squared_to(enemigo.global_position)
		if distancia < limite and AreaDano.visible_entre(jugador, pos, enemigo.global_position):
			limite = distancia
			mejor = enemigo
	return mejor


## Un paso: caducan las marcas, se reponen los sacrificados, giran y disparan.
func avanzar(delta: float) -> void:
	edad += delta
	sierra = maxf(0.0, sierra - delta)
	for id: int in marcas.keys():
		var marca: Dictionary = marcas[id]
		marca["t"] = float(marca["t"]) - delta
		var enemigo: Variant = marca["enemigo"]
		if float(marca["t"]) <= 0.0 or not is_instance_valid(enemigo) or (enemigo as Enemigo).salud.vida <= 0.0:
			marcas.erase(id)
	ajustar()
	var total: int = maxi(1, _nodos.size())
	var en_sierra: bool = sierra > 0.0
	var radio: float = jugador.estadisticas.obtener(&"alcance") * 0.8 if en_sierra else DatosPersonajes.PROCESO_ORBITA
	var ritmo: float = DatosPersonajes.SIERRA_RITMO if en_sierra else DatosPersonajes.PROCESO_RITMO
	for nodo: Proceso in _nodos:
		if nodo.ausente > 0.0:
			nodo.ausente = maxf(0.0, nodo.ausente - delta)
			nodo.visible = nodo.ausente <= 0.0
			if nodo.ausente <= 0.0 and is_inside_tree():
				Efectos.disparar(&"daemon_vuelve", jugador.get_parent(), nodo.global_position, Vector2.UP)
			continue
		nodo.position = Vector2.from_angle(edad * ritmo + TAU * nodo.indice / total) * radio
		nodo.recarga = maxf(0.0, nodo.recarga - delta)
		if en_sierra or nodo.recarga > 0.0:
			continue
		var objetivo: Enemigo = marcado_cercano(nodo.global_position, DatosPersonajes.PROCESO_RADIO)
		var en_marca: bool = objetivo != null
		if objetivo == null:
			objetivo = jugador.mejoras.cercano(nodo.global_position, DatosPersonajes.PROCESO_RADIO)
		if objetivo == null:
			continue
		nodo.recarga = DatosPersonajes.PROCESO_INTERVALO
		disparar(nodo, objetivo, en_marca)
	queue_redraw()


## Daño de un disparo de proceso (con Prioridad en tiempo real y la concentración sobre el marcado).
func dano_disparo(en_marca: bool) -> float:
	var base: float = jugador.mejoras.relativo(DatosPersonajes.PROCESO_MULTIPLO) * (1.0 + jugador.gestor.valor(&"prioridad_rt"))
	return base * (DatosPersonajes.MARCA_FACTOR if en_marca else 1.0)


func disparar(nodo: Proceso, objetivo: Enemigo, en_marca: bool) -> void:
	var golpe: Golpe = jugador.mejoras.golpe_invocacion(dano_disparo(en_marca))
	golpe.etiquetas.append(&"proceso")
	var rumbo: Vector2 = nodo.global_position.direction_to(objetivo.global_position)
	var bala: Proyectil = Proyectil.new()
	bala.configurar(nodo.global_position, rumbo, DatosClases.BALA_VELOCIDAD, golpe, true)
	bala.sprite_id = &"bala_proceso"
	jugador.get_parent().add_child(bala)
	disparos += 1
	nodo.disparo()
	Sonido.sfx(&"proceso", nodo.global_position)


## sudo kill: el proceso presente más cercano a `destino` se sacrifica (vuelve a los SUDO_REGRESO s). Devuelve si había uno.
func sacrificar(destino: Vector2) -> bool:
	var elegido: Proceso
	var mejor: float = INF
	for nodo: Proceso in _nodos:
		if nodo.ausente > 0.0:
			continue
		var distancia: float = nodo.global_position.distance_squared_to(destino)
		if distancia < mejor:
			mejor = distancia
			elegido = nodo
	if elegido == null:
		return false
	if is_inside_tree():
		Efectos.arco_electrico(jugador.get_parent() as Node2D, elegido.global_position, destino)
	elegido.ausente = DatosPersonajes.SUDO_REGRESO
	elegido.visible = false
	return true


func _draw() -> void:
	# Retícula sobre cada marcado (gira despacio).
	for marca: Dictionary in marcas.values():
		var enemigo: Variant = marca["enemigo"]
		if not is_instance_valid(enemigo):
			continue
		var centro: Vector2 = to_local((enemigo as Enemigo).global_position)
		var alfa: float = clampf(float(marca["t"]) / DatosPersonajes.MARCA_DURACION, 0.35, 1.0)
		var color: Color = Color(DatosPersonajes.COLOR_MARCA, alfa)
		var giro: float = edad * 2.0
		for lado: int in range(4):
			var angulo: float = giro + lado * PI * 0.5
			draw_arc(centro, 11.0, angulo - 0.45, angulo + 0.45, 6, color, 1.5)
		draw_circle(centro, 1.5, color)
