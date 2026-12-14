extends RefCounted

const Escenario = preload("res://tests/escenario_mejoras.gd")
const COMBINACIONES: Dictionary = {
	&"choque_termico": [&"sobrecalentar", &"ping_alto"], &"fuga_memoria": [&"sobrecalentar", &"troyano"],
	&"superconductor": [&"arco", &"ping_alto"], &"red_en_malla": [&"tormenta", &"dron"],
	&"dia_cero": [&"ojo_critico", &"troyano"], &"condicion_carrera": [&"dash_extra", &"ojo_critico"],
	&"disipador": [&"blindaje", &"sobrecalentar"], &"enjambre": [&"dron", &"troyano"],
}

func test_ocho_combos_aviso_activacion_y_efecto(arbol: SceneTree) -> String:
	for id: StringName in COMBINACIONES:
		var escena: Escenario = Escenario.new()
		escena.iniciar(arbol)
		var combo: Array = COMBINACIONES[id]
		var jugador: Jugador = escena.jugador
		var recibidas: Array[StringName] = []
		var observar: Callable = func(aviso: StringName) -> void: recibidas.append(aviso)
		Eventos.sinergia_activada.connect(observar)
		jugador.gestor.aplicar(combo[0])
		var correcto: bool = not jugador.gestor.sinergias.tiene(id)
		jugador.gestor.aplicar(combo[1])
		jugador.gestor.aplicar(combo[1])
		correcto = correcto and jugador.gestor.sinergias.tiene(id) and recibidas == [id]
		correcto = correcto and _efecto(escena, id)
		jugador.gestor.sinergias.actualizar({})
		correcto = correcto and not jugador.gestor.sinergias.tiene(id) and recibidas == [id]
		Eventos.sinergia_activada.disconnect(observar)
		escena.free()
		if not correcto:
			return "Activación, aviso o efecto de %s" % id
	return ""

func _efecto(escena: Escenario, id: StringName) -> bool:
	var jugador: Jugador = escena.jugador
	var mejoras: GestorCombate = jugador.mejoras
	var rival: Enemigo = escena.enemigo(Vector2(10, 0))
	# Revisión 8Q: daños de sinergia y de Quemado como múltiplos del golpe del arma de base de la clase.
	var ref: float = float(DatosArmas.ARMAS[DatosArmas.base_arma(jugador.clase)]["dano"])
	var choque: float = 1000.0 - DatosSinergias.CHOQUE_MULTIPLO * ref
	match id:
		&"choque_termico":
			var vecino: Enemigo = escena.enemigo(Vector2(20, 0))
			var golpe: Golpe = Golpe.new(0.0, jugador)
			rival.salud.estados.aplicar(&"lag")
			golpe.agregar_estado(&"quemado")
			rival.salud.recibir(golpe)
			return is_equal_approx(vecino.salud.vida, choque) and is_equal_approx(rival.salud.vida, choque) and not rival.salud.estados.tiene(&"lag") and not rival.salud.estados.tiene(&"quemado")
		&"fuga_memoria":
			rival.salud.estados.aplicar(&"quemado")
			rival.salud.estados.aplicar(&"corrupto")
			rival.salud.avanzar(1.0)
			return is_equal_approx(1000.0 - rival.salud.vida, DatosCombate.QUEMADO_MULTIPLO * ref * DatosSinergias.FUGA_FACTOR * DatosCombate.CORRUPTO_FACTOR)
		&"superconductor":
			var vecino: Enemigo = escena.enemigo(Vector2(20, 0))
			var lejos: Enemigo = escena.enemigo(Vector2(30, 0))
			rival.salud.estados.aplicar(&"lag")
			vecino.salud.estados.aplicar(&"lag")
			mejoras._encadenar(rival, 20.0, true)
			return vecino.salud.vida == 980.0 and lejos.salud.vida == 1000.0
		&"red_en_malla":
			mejoras.avanzar(2.9)
			var dron: Invocacion = mejoras._invocaciones[0]
			dron.position = Vector2(30, 0)
			var antes: float = rival.salud.vida
			mejoras.avanzar(0.11)
			return antes == 1000.0 and is_equal_approx(1000.0 - rival.salud.vida, DatosSinergias.RED_MULTIPLO * ref)
		&"dia_cero":
			rival.salud.estados.aplicar(&"corrupto")
			var dano: float = rival.salud.recibir(escena.ataque(20.0, true))
			return is_equal_approx(dano, 20.0 * 1.75 * 1.2 * 1.5) and rival.salud.estados.duracion_corrupto() > 4.0
		&"condicion_carrera":
			jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
			jugador._iniciar_dash()
			if mejoras.consumir_carrera():
				return false
			mejoras.acabar_dash()
			jugador.control.ataque_pulsado = true
			jugador._procesar_ataque(0.0)
			var primero: float = rival.salud.vida
			jugador._ataque_restante = 0.0
			jugador._procesar_ataque(0.0)
			var hacha: float = DatosArmas.ARMAS[&"hacha"]["dano"]
			return is_equal_approx(1000.0 - primero, hacha * DatosCombate.ESTADISTICAS[&"critico_dano"]) and is_equal_approx(primero - rival.salud.vida, hacha)
		&"disipador":
			jugador.salud.recibir(Golpe.new(20.0))
			var onda: float = DatosSinergias.DISIPADOR_MULTIPLO * ref
			var correcto: bool = is_equal_approx(rival.salud.vida, 1000.0 - onda) and rival.salud.estados.tiene(&"quemado")
			jugador.salud.invulnerabilidad = 0.0
			jugador.salud.recibir(Golpe.new(20.0))
			correcto = correcto and is_equal_approx(rival.salud.vida, 1000.0 - onda)
			mejoras.avanzar(3.0)
			jugador.salud.invulnerabilidad = 0.0
			jugador.salud.recibir(Golpe.new(20.0))
			return correcto and is_equal_approx(rival.salud.vida, 1000.0 - 2.0 * onda)
		&"enjambre":
			rival.salud.recibir(mejoras.golpe_invocacion(6.0))
			return rival.salud.vida == 994.0 and rival.salud.estados.tiene(&"corrupto")
	return false
