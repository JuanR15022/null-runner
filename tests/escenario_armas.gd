extends Node2D

## Escenario para probar armas y habilidades: NULL con el arma y la habilidad pedidas y maniquíes quietos.

var jugador: Jugador
var control: ControlFuente


func iniciar(arbol: SceneTree, arma: StringName, habilidad: StringName = &"", clase: StringName = &"") -> void:
	if clase == &"":
		clase = DatosArmasBotin.clase_de(arma)
	Juego.iniciar_partida(clase, 4242)
	Juego.partida["arma"] = String(arma)
	if habilidad != &"":
		Juego.partida["habilidad_clase"] = String(habilidad)
	arbol.root.add_child(self)
	jugador = Jugador.new()
	jugador.clase = clase
	control = ControlFuente.new()
	jugador.control = control
	jugador.set_physics_process(false)
	add_child(jugador)
	jugador.mejoras.activar()


## Enemigo quieto con mucha vida (no se mueve ni ataca, pero sigue en la física para recibir balas).
func blanco(pos: Vector2, vida: float = 5000.0) -> Enemigo:
	var rival: Enemigo = Enemigo.new()
	rival.tipo = &"escaner"
	rival.objetivo = jugador
	rival.position = pos
	add_child(rival)
	rival.set_physics_process(false)
	rival.salud.estadisticas.modificar(&"prueba", &"vida_max", vida - rival.salud.maxima())
	rival.salud.vida = rival.salud.maxima()
	return rival


func aplicar(id: StringName, nivel: int) -> bool:
	for rango: int in range(nivel):
		if not jugador.gestor.aplicar(id):
			return false
	return true


## Un ataque del arma apuntando a `rumbo`, y fotogramas de física para que vuelen proyectiles y cuchillas.
func atacar(arbol: SceneTree, rumbo: Vector2 = Vector2.RIGHT, cuadros: int = 30) -> void:
	jugador.frente = rumbo
	control.punteria = rumbo
	jugador._ataque.ejecutar(jugador)
	await esperar(arbol, cuadros)


func esperar(arbol: SceneTree, cuadros: int) -> void:
	for i: int in range(cuadros):
		await arbol.physics_frame


func perdido(rival: Enemigo) -> float:
	return rival.salud.maxima() - rival.salud.vida


func hijos(tipo: Variant) -> Array[Node]:
	var lista: Array[Node] = []
	for nodo: Node in get_children():
		if is_instance_of(nodo, tipo):
			lista.append(nodo)
	return lista
