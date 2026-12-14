extends Node2D

var jugador: Jugador

func iniciar(arbol: SceneTree, clase: StringName = &"rompehielos") -> void:
	Juego.iniciar_partida(clase, 41)
	process_mode = Node.PROCESS_MODE_DISABLED
	arbol.root.add_child(self)
	jugador = Jugador.new()
	jugador.clase = clase
	jugador.control = ControlFuente.new()
	add_child(jugador)
	jugador.mejoras.activar()

func enemigo(pos: Vector2, jefe: bool = false) -> Enemigo:
	var rival: Enemigo = Jefe.new() if jefe else Enemigo.new()
	rival.tipo = &"escaner"
	rival.objetivo = jugador
	rival.position = pos
	add_child(rival)
	rival.salud.estadisticas.modificar(&"prueba", &"vida_max", 1000.0 - rival.salud.maxima())
	return rival

func aplicar(id: StringName, nivel: int) -> bool:
	for rango: int in range(1, nivel + 1):
		if not jugador.gestor.aplicar(id) or jugador.gestor.nivel(id) != rango:
			return false
	return true

func ataque(dano: float, critico: bool = false) -> Golpe:
	var golpe: Golpe = Golpe.new(dano, jugador)
	golpe.etiquetas.append(&"ataque")
	golpe.critico = critico
	return golpe

func disparos() -> Array[Proyectil]:
	var balas: Array[Proyectil] = []
	for nodo: Node in get_children():
		if nodo is Proyectil:
			balas.append(nodo)
	return balas
