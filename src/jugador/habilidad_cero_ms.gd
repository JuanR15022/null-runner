extends AccionClase

## V2.2 · 0 ms (Ping): «latencia cero» para Ping y latencia enorme para todo lo demás. Los enemigos a CERO_RADIO reciben
## Lag CERO_DURACION s (por Salud.recibir, sin daño) y las balas enemigas de ese radio pasan a CERO_BALAS de su
## velocidad. No es un ataque (sin la etiqueta «ataque»).

func ejecutar(jugador: Jugador) -> void:
	var radio: float = DatosPersonajes.CERO_RADIO * jugador.estadisticas.obtener(&"area")
	var limite: float = radio * radio
	for nodo: Node in jugador.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Node2D = nodo as Node2D
		if enemigo.global_position.distance_squared_to(jugador.global_position) > limite:
			continue
		var golpe: Golpe = Golpe.new(0.0, jugador)
		golpe.agregar_estado(&"lag", DatosPersonajes.CERO_DURACION)
		var salud: Salud = enemigo.get("salud") as Salud
		if salud != null:
			salud.recibir(golpe)
	for nodo: Node in jugador.get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
		var bala: Proyectil = nodo as Proyectil
		if bala != null and bala.global_position.distance_squared_to(jugador.global_position) <= limite:
			bala.rapidez *= DatosPersonajes.CERO_BALAS
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(0.86, 1.2), 0.16)
	Fx.pegar(jugador, &"reloj_cero", Vector2.RIGHT, radio / 64.0)
	Efectos.disparar(&"hab_cero_ms", jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)
