class_name EstelaPing
extends Node2D

## V2.2 · Pasiva de Ping: mientras hace dash deja una estela eléctrica que daña a los enemigos que la pisan
## (ESTELA_MULTIPLO del daño de referencia por tic; Estela iónica la sube). Cada enemigo recibe como mucho un golpe por
## tic. Recuerda cuándo acabó el último dash para Jitter. Va pegada al jugador con `top_level` (dibuja en coordenadas
## del mundo). Sin pantalla solo calcula.

var jugador: Jugador
## Puntos de la estela: {"pos": Vector2, "vida": float}.
var puntos: Array[Dictionary] = []
var golpes_dados: int = 0
var _paso: float = 0.0
var _tic: float = 0.0
var _en_dash: bool = false
var _desde_dash: float = INF
var _jitter_usado: bool = true


static func crear(dueno: Jugador) -> EstelaPing:
	var estela: EstelaPing = EstelaPing.new()
	estela.name = &"EstelaPing"
	estela.jugador = dueno
	estela.top_level = true
	estela.z_index = DatosArte.Z_SUELO
	dueno.add_child(estela)
	return estela


## Un paso (lo llama el arma de Ping desde el `avanzar` del jugador).
func avanzar(delta: float) -> void:
	var dash: bool = jugador._dash_restante > 0.0
	if dash:
		_paso -= delta
		if _paso <= 0.0:
			_paso = DatosPersonajes.ESTELA_PASO
			soltar(jugador.global_position)
	elif _en_dash:
		_desde_dash = 0.0
		_jitter_usado = false
	_en_dash = dash
	_desde_dash += delta
	var habia_puntos: bool = not puntos.is_empty()
	for i: int in range(puntos.size() - 1, -1, -1):
		var vida: float = float(puntos[i]["vida"]) - delta
		if vida <= 0.0:
			puntos.remove_at(i)
		else:
			puntos[i]["vida"] = vida
	_tic -= delta
	if _tic <= 0.0 and not puntos.is_empty():
		_tic = DatosPersonajes.ESTELA_TICK
		quemar()
	if habia_puntos or not puntos.is_empty():
		queue_redraw()


func soltar(pos: Vector2) -> void:
	puntos.append({"pos": pos, "vida": DatosPersonajes.ESTELA_DURACION})


## Daño por tic de la estela.
func dano_tic() -> float:
	return DatosArmas.dano_relativo(DatosPersonajes.ESTELA_MULTIPLO * (1.0 + jugador.gestor.valor(&"estela_ionica")), &"ping") * jugador.estadisticas.obtener(&"dano")


## Golpea una vez a cada enemigo que esté sobre la estela. Devuelve cuántos.
func quemar() -> int:
	var alcanzados: int = 0
	var limite: float = DatosPersonajes.ESTELA_RADIO * DatosPersonajes.ESTELA_RADIO
	# El grupo devuelve una copia: una muerte puede modificar la lista de la sala durante este tic.
	# También incluye los maniquíes del hub, que no pertenecen a Sala._enemigos.
	var lista: Array[Node] = jugador.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS)
	for nodo: Variant in lista:
		var enemigo: Node2D = nodo as Node2D
		if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
			continue
		for punto: Dictionary in puntos:
			if enemigo.global_position.distance_squared_to(punto["pos"]) <= limite:
				var golpe: Golpe = Golpe.new(dano_tic(), jugador)
				golpe.etiquetas.append(&"estela")
				golpe.etiquetas.append(&"periodico")
				var salud: Salud = enemigo.get("salud") as Salud
				if salud != null and salud.recibir(golpe) > 0.0:
					alcanzados += 1
				break
	golpes_dados += alcanzados
	return alcanzados


## El primer ataque tras acabar un dash (dentro de JITTER_VENTANA) cobra el bono de Jitter.
func jitter_listo() -> bool:
	return not _jitter_usado and _desde_dash <= DatosPersonajes.JITTER_VENTANA


func ataque_hecho() -> void:
	_jitter_usado = true


func _draw() -> void:
	var color: Color = DatosPersonajes.COLOR[&"ping"]
	for i: int in range(1, puntos.size()):
		var a: Dictionary = puntos[i - 1]
		var b: Dictionary = puntos[i]
		if (a["pos"] as Vector2).distance_to(b["pos"]) > DatosClases.DASH_DISTANCIA:
			continue
		var alfa: float = clampf(float(b["vida"]) / DatosPersonajes.ESTELA_DURACION, 0.0, 1.0)
		draw_line(a["pos"], b["pos"], Color(color, 0.8 * alfa), 3.0)
		draw_line(a["pos"], b["pos"], Color(1, 1, 1, 0.6 * alfa), 1.0)
