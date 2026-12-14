extends RefCounted

## Habilidades por clase (GDD §14.6): enfriamiento, daño y efecto especial de cada una.

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")


func _escena(arbol: SceneTree, habilidad: StringName) -> Node2D:
	var clase: StringName = DatosArmas.HABILIDADES[habilidad]["clase"]
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, DatosArmas.base_arma(clase), habilidad)
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	return escena


func _usar(escena: Node2D, rumbo: Vector2 = Vector2.RIGHT) -> void:
	escena.jugador.frente = rumbo
	escena.jugador._usar_habilidad()


func test_enfriamiento_y_componente_de_cada_habilidad(arbol: SceneTree) -> String:
	for id: StringName in DatosArmas.HABILIDADES:
		var escena: Node2D = _escena(arbol, id)
		var fila: Dictionary = DatosArmas.HABILIDADES[id]
		var correcto: bool = escena.jugador.habilidad_id == id and String(fila["script"]).get_file().begins_with("habilidad_")
		_usar(escena)
		correcto = correcto and is_equal_approx(escena.jugador.habilidad_restante, float(fila["enfriamiento"]))
		await escena.esperar(arbol, 1)
		escena.free()
		if not correcto:
			return "%s: componente o enfriamiento de %s s" % [id, fila["enfriamiento"]]
	return ""


func test_habilidades_de_rompehielos(arbol: SceneTree) -> String:
	# Muro de hielo: borra balas enemigas y al romperse aplica Lag.
	var escena: Node2D = _escena(arbol, &"muro_hielo")
	var blanco: Enemigo = escena.blanco(Vector2(40, 0))
	_usar(escena)
	var bala: Proyectil = Proyectil.new()
	bala.configurar(Vector2(60, 0), Vector2.LEFT, 200.0, Golpe.new(5.0), false)
	escena.add_child(bala)
	await escena.esperar(arbol, 20)
	var borrada: bool = not is_instance_valid(bala) or bala.is_queued_for_deletion()
	await escena.esperar(arbol, ceili(DatosArmas.MURO_DURACION * 60) + 5)
	var muro: bool = borrada and blanco.salud.estados.tiene(&"lag") and escena.perdido(blanco) > 0.0
	escena.free()
	if not muro:
		return "Muro de hielo: bloquea balas y deja Lag al romperse"
	# Grito de guerra: +30 % de armadura 4 s, Lag alrededor y provoca.
	escena = _escena(arbol, &"grito_guerra")
	blanco = escena.blanco(Vector2(30, 0))
	var armadura: float = escena.jugador.estadisticas.obtener(&"armadura")
	_usar(escena)
	var grito: bool = is_equal_approx(escena.jugador.estadisticas.obtener(&"armadura"), armadura + DatosArmas.GRITO_ARMADURA) and blanco.salud.estados.tiene(&"lag") and blanco._detectado
	escena.jugador._avanzar_relojes(DatosArmas.GRITO_DURACION + 0.1)
	grito = grito and is_equal_approx(escena.jugador.estadisticas.obtener(&"armadura"), armadura)
	escena.free()
	if not grito:
		return "Grito de guerra: armadura temporal, Lag y provocación"
	# Embestida: daño y aturde (ya probada en test_jugador; aquí con el componente nuevo).
	escena = _escena(arbol, &"embestida")
	var embestida: bool = escena.jugador._habilidad.get_script().resource_path.ends_with("habilidad_embestida.gd")
	escena.free()
	return "" if embestida else "Embestida como componente de habilidad"


func test_habilidades_de_script_kiddie(arbol: SceneTree) -> String:
	# Fork bomb: 12 proyectiles (daño en DatosArmas.HABILIDAD_DANO).
	var escena: Node2D = _escena(arbol, &"fork")
	_usar(escena)
	var balas: Array[Node] = escena.hijos(Proyectil)
	var fork: bool = balas.size() == DatosClases.FORK_CANTIDAD and is_equal_approx((balas[0] as Proyectil).golpe.dano, DatosArmas.dano_habilidad(&"fork"))
	escena.free()
	if not fork:
		return "Fork bomb: 12 proyectiles de 8"
	# Torreta desplegable: dispara sola 8 s y hereda los exploits de ataque (estados en sus golpes).
	escena = _escena(arbol, &"torreta_desplegable")
	escena.aplicar(&"troyano", 3)
	escena.aplicar(&"perforar", 1)
	var blanco: Enemigo = escena.blanco(Vector2(80, 0))
	_usar(escena)
	await escena.esperar(arbol, 90)
	var torreta: Node2D = null
	for nodo: Node in escena.get_children():
		if nodo.get(&"disparos") != null:
			torreta = nodo
	var dispara: bool = torreta != null and int(torreta.get(&"disparos")) > 0 and escena.perdido(blanco) > 0.0
	var hereda: bool = false
	for nodo: Node in escena.hijos(Proyectil):
		hereda = hereda or ((nodo as Proyectil).perforaciones == 1 and (nodo as Proyectil).golpe.etiquetas.has(&"ataque"))
	hereda = hereda or blanco.salud.estados.tiene(&"corrupto")
	await escena.esperar(arbol, ceili(DatosArmas.TORRETA_DURACION * 60))
	var se_va: bool = not is_instance_valid(torreta)
	escena.free()
	if not (dispara and hereda and se_va):
		return "Torreta: dispara=%s hereda=%s dura 8 s=%s" % [dispara, hereda, se_va]
	# ssh: teletransporte hacia donde apuntas y bomba lógica en la salida.
	escena = _escena(arbol, &"ssh")
	blanco = escena.blanco(Vector2(10, 20))
	await escena.esperar(arbol, 1)
	_usar(escena)
	var lejos: bool = is_equal_approx(escena.jugador.position.x, DatosArmas.SSH_DISTANCIA)
	await escena.esperar(arbol, ceili(DatosArmas.SSH_BOMBA_RETARDO * 60) + 3)
	var ssh: bool = lejos and is_equal_approx(escena.perdido(blanco), DatosArmas.dano_habilidad(&"ssh"))
	escena.free()
	return "" if ssh else "ssh: 110 px y bomba de 35"


func test_habilidades_de_rootkit(arbol: SceneTree) -> String:
	# Camuflaje: invisible 2,5 s, una mina y crítico al salir.
	var escena: Node2D = _escena(arbol, &"camuflaje")
	_usar(escena)
	var camuflaje: bool = is_equal_approx(escena.jugador.camuflaje, DatosClases.CAMUFLAJE_DURACION) and escena.hijos(Mina).size() == 1 and escena.jugador._critico_camuflaje
	escena.free()
	if not camuflaje:
		return "Camuflaje: invisible, mina y crítico"
	# Señuelo: atrae a los enemigos cercanos y explota (daño en DatosArmas.HABILIDAD_DANO).
	escena = _escena(arbol, &"senuelo")
	var blanco: Enemigo = escena.blanco(Vector2(40, 0))
	_usar(escena)
	await escena.esperar(arbol, 1)
	var senuelos: Array[Node] = arbol.get_nodes_in_group(DatosArmas.GRUPO_SENUELOS)
	var atrae: bool = senuelos.size() == 1 and blanco.destino_persecucion() == (senuelos[0] as Node2D).global_position
	await escena.esperar(arbol, ceili(DatosArmas.SENUELO_DURACION * 60) + 3)
	var senuelo: bool = atrae and is_equal_approx(escena.perdido(blanco), DatosArmas.dano_habilidad(&"senuelo")) and arbol.get_nodes_in_group(DatosArmas.GRUPO_SENUELOS).is_empty()
	escena.free()
	if not senuelo:
		return "Señuelo: atrae y explota con 45"
	# Cadena de minas: 3 minas en línea que se encadenan.
	escena = _escena(arbol, &"cadena_minas")
	_usar(escena)
	var minas: Array[Node] = escena.hijos(Mina)
	var en_cadena: bool = minas.size() == DatosArmas.CADENA_MINAS
	for nodo: Node in minas:
		en_cadena = en_cadena and (nodo as Mina).cadena
	blanco = escena.blanco((minas[0] as Mina).position + Vector2(0, 30))
	var lejano: Enemigo = escena.blanco((minas[2] as Mina).position + Vector2(0, 30))
	await escena.esperar(arbol, 20)
	(minas[0] as Mina).explotar()
	await escena.esperar(arbol, 3)
	var cadena: bool = en_cadena and escena.perdido(blanco) > 0.0 and escena.perdido(lejano) > 0.0 and escena.hijos(Mina).is_empty()
	escena.free()
	return "" if cadena else "Cadena de minas: 3 minas que estallan en cadena"
