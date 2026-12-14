extends RefCounted

## Revisión de Gemini sobre la fase 8Q (docs/tareas/revision-fase8q.md, B-031): una prueba por punto que no tenga la suya
## en otro archivo. Cada una falla con el código de antes del arreglo.

const Escenario: GDScript = preload("res://tests/escenario_mejoras.gd")
const EscenarioArmas: GDScript = preload("res://tests/escenario_armas.gd")
## Vida del jefe de la prueba de robo de vida (pedido: un jefe de 60 000).
const JEFE_VIDA: float = 60000.0


func _referencia(clase: StringName) -> float:
	return float(DatosArmas.ARMAS[DatosArmas.POR_CLASE[clase]["armas"][0]]["dano"])


## P3-7 / fase 8R (1): los daños de exploits, sinergias, estados e invocaciones son múltiplos del daño por golpe del arma
## de base de la clase: el mismo exploit pega en proporción al arma de cada clase y el Quemado de NULL no cambia.
func test_p7_danos_planos_son_relativos_al_arma(arbol: SceneTree) -> String:
	var danos: Dictionary = {}
	for clase: StringName in DatosClases.ORDEN:
		var escena: Node2D = Escenario.new()
		escena.iniciar(arbol, clase)
		escena.aplicar(&"dash_golpe", 1)
		var rival: Enemigo = escena.enemigo(Vector2(10, 0))
		escena.jugador.mejoras.iniciar_dash()
		escena.jugador.mejoras.avanzar_dash(Vector2.ZERO, Vector2(20, 0), 0.02)
		var quemado: Enemigo = escena.enemigo(Vector2(0, 60))
		quemado.salud.estados.aplicar(&"quemado")
		quemado.salud.avanzar(1.0)
		danos[clase] = [1000.0 - rival.salud.vida, 1000.0 - quemado.salud.vida]
		# Sobre NULL el Quemado es daño enemigo: no depende del arma.
		var estados: Estados = escena.jugador.salud.estados
		estados.aplicar(&"quemado")
		var propio: float = estados.avanzar(1.0)
		escena.free()
		if not is_equal_approx(propio, DatosCombate.QUEMADO_DANO):
			return "El Quemado sobre NULL (%s) hace %.2f/s en vez de %.1f" % [clase, propio, DatosCombate.QUEMADO_DANO]
	var base: StringName = DatosClases.ORDEN[0]
	for clase: StringName in DatosClases.ORDEN:
		var proporcion: float = _referencia(clase) / _referencia(base)
		for indice: int in range(2):
			if danos[clase][indice] <= 0.0 or not is_equal_approx(danos[clase][indice], danos[base][indice] * proporcion):
				return "%s: daño %s de %.2f, no proporcional al arma de base (%.2f × %.2f)" % [clase, ["dash_golpe", "quemado"][indice], danos[clase][indice], danos[base][indice], proporcion]
	# Ningún número plano de los de antes: todos los multiplicadores están en la escala del arma (0 < m ≤ 3) y conservan
	# la proporción del GDD frente al golpe de 18 (p. ej. tormenta 25 → 1,39; Quemado 4/s → 0,22).
	var multiplos: Dictionary = {"QUEMADO": DatosCombate.QUEMADO_MULTIPLO, "RAYO": DatosExploits.RAYO_MULTIPLO,
		"CHOQUE": DatosSinergias.CHOQUE_MULTIPLO, "RED": DatosSinergias.RED_MULTIPLO, "DISIPADOR": DatosSinergias.DISIPADOR_MULTIPLO,
		"DRON": DatosInvocaciones.DRON_MULTIPLO, "TORRETA": DatosInvocaciones.TORRETA_MULTIPLO}
	for id: StringName in [&"estela_fuego", &"dash_golpe", &"dash_onda", &"combustion", &"espinas", &"avalancha"]:
		for nivel: int in range(1, DatosExploits.MAXIMO + 1):
			multiplos["%s_%d" % [id, nivel]] = DatosExploits.valor(id, nivel)
	for nombre: String in multiplos:
		if float(multiplos[nombre]) <= 0.0 or float(multiplos[nombre]) > 3.0:
			return "%s = %.2f no es un múltiplo del daño de referencia" % [nombre, multiplos[nombre]]
	var gdd: Dictionary = {"QUEMADO": 4.0, "RAYO": 25.0, "CHOQUE": 40.0, "RED": 15.0, "DISIPADOR": 20.0, "DRON": 6.0, "TORRETA": 8.0}
	for nombre: String in gdd:
		if absf(float(multiplos[nombre]) * 18.0 - float(gdd[nombre])) > 0.5:
			return "%s no conserva la proporción del GDD (%.1f frente a %.0f con un golpe de 18)" % [nombre, multiplos[nombre] * 18.0, gdd[nombre]]
	return ""


## P2-4 / fase 8R (2): contra un jefe de 60 000 de vida el robo de vida (sanguijuela 3 + Corazón frío) cura como mucho
## DatosCombate.ROBO_TOPE de la vida máxima por segundo, y nunca por el daño que sobra al matar.
func test_p4_robo_de_vida_con_tope_contra_jefe_de_60000(arbol: SceneTree) -> String:
	var escena: Node2D = Escenario.new()
	escena.iniciar(arbol, &"rompehielos")
	escena.aplicar(&"sanguijuela", 3)
	escena.aplicar(&"corazon_frio", 1)
	var jugador: Jugador = escena.jugador
	var jefe: Enemigo = escena.enemigo(Vector2(20, 0), true)
	jefe.salud.estadisticas.modificar(&"prueba", &"vida_max", JEFE_VIDA - jefe.salud.maxima())
	jefe.salud.vida = JEFE_VIDA
	(jefe as Jefe).presentacion = 0.0
	# Ya en su última fase: sin transiciones invulnerables (la escena no avanza la física del jefe).
	(jefe as Jefe).fase = DatosJefes.UMBRALES.size() + 1
	# V2.5: sin el tope de ritmo de los jefes (aquí se mide el robo de vida, no el blindaje).
	(jefe as Jefe).sin_tope = true
	jefe.salud.invulnerable = false
	var maxima: float = jugador.salud.maxima()
	jugador.salud.vida = maxima * 0.1
	jugador.mejoras.avanzar(0.0)
	if not jugador.mejoras.corazon_activo() or jugador.estadisticas.obtener(&"robo_vida") < 0.1:
		escena.free()
		return "No se activó el robo de vida de la prueba"
	# 10 s a 60 golpes de 400 por segundo (24 000 de daño por segundo: el jefe aguanta 2,5 s).
	var segundos: float = 10.0
	var curado: float = 0.0
	var hecho: float = 0.0
	var paso: float = 1.0 / 60.0
	var anterior: float = jugador.salud.vida
	for _cuadro: int in range(roundi(segundos / paso)):
		if jefe.salud.vida > 0.0:
			hecho += jefe.salud.recibir(escena.ataque(400.0))
		jugador.mejoras.avanzar(paso)
		curado += maxf(0.0, jugador.salud.vida - anterior)
		jugador.salud.vida = minf(jugador.salud.vida, maxima * 0.1)
		anterior = jugador.salud.vida
	var tope: float = maxima * DatosCombate.ROBO_TOPE * (segundos + 1.0)
	var fallo: String = ""
	if jefe.salud.vida > 0.0 or hecho < JEFE_VIDA:
		fallo = "El jefe de la prueba no murió"
	elif curado > tope + 0.01:
		fallo = "El robo de vida curó %.1f en %.0f s contra un jefe de %.0f (tope %.1f)" % [curado, segundos, JEFE_VIDA, tope]
	elif curado <= 0.0:
		fallo = "El robo de vida no curó nada"
	escena.free()
	if fallo != "":
		return fallo
	# Golpe que mata con mucho exceso: solo cuenta la vida que le quedaba (1).
	escena = Escenario.new()
	escena.iniciar(arbol, &"rompehielos")
	escena.aplicar(&"sanguijuela", 3)
	jugador = escena.jugador
	var rival: Enemigo = escena.enemigo(Vector2(20, 0))
	rival.salud.vida = 1.0
	jugador.salud.vida = jugador.salud.maxima() * 0.5
	var antes: float = jugador.salud.vida
	rival.salud.recibir(escena.ataque(50000.0))
	var cura: float = jugador.salud.vida - antes
	var esperado: float = 1.0 * jugador.estadisticas.obtener(&"robo_vida")
	escena.free()
	return "" if is_equal_approx(cura, esperado) else "Al matar con exceso curó %.2f en vez de %.2f (solo la vida que quedaba)" % [cura, esperado]


## P3-9: dos recortes negativos (valor < 0 y porcentaje < −100 %) no se vuelven positivos al multiplicarse.
func test_p9_recortes_negativos_no_dan_positivo(_arbol: SceneTree) -> String:
	var stats: Estadisticas = Estadisticas.new({&"armadura": 0.1})
	stats.modificar(&"a", &"armadura", -0.5, 1.0, -1.5)
	var valor: float = stats.obtener(&"armadura")
	return "" if valor == 0.0 else "Valor −0,4 con porcentaje −150 %% da %.2f (debe ser 0)" % valor


## P3-10: una habilidad prestada pega lo de su clase (fork en Rompehielos = fork en Script-Kiddie) y el martillo cuenta
## su onda en GOLPES_POR_ATAQUE (el daño real de un ataque a un solo blanco es el que dice dps_efectivo).
func test_p10_habilidad_prestada_y_onda_del_martillo(arbol: SceneTree) -> String:
	var escena: Node2D = Escenario.new()
	escena.iniciar(arbol, &"rompehielos")
	var jugador: Jugador = escena.jugador
	jugador._habilidad = load(DatosArmas.HABILIDADES[&"fork"]["script"]).new()
	jugador._habilidad.ejecutar(jugador)
	var balas: Array[Proyectil] = escena.disparos()
	var dano: float = balas[0].golpe.dano if not balas.is_empty() else 0.0
	escena.free()
	var esperado: float = DatosArmas.HABILIDAD_DANO[&"fork"] * _referencia(&"script_kiddie")
	if not is_equal_approx(dano, esperado):
		return "Fork prestado a Rompehielos: %.1f por proyectil en vez de %.1f (el de Script-Kiddie)" % [dano, esperado]
	var armas: Node2D = EscenarioArmas.new()
	armas.iniciar(arbol, &"martillo")
	armas.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	var blanco: Enemigo = armas.blanco(Vector2(18, 0))
	await armas.atacar(arbol)
	var real: float = armas.perdido(blanco)
	armas.free()
	var nominal: float = float(DatosArmas.ARMAS[&"martillo"]["dano"]) * float(DatosArmas.GOLPES_POR_ATAQUE.get(&"martillo", 1.0))
	return "" if is_equal_approx(real, nominal) else "Un martillazo quita %.1f a un blanco y GOLPES_POR_ATAQUE dice %.1f" % [real, nominal]


## P2-6: la escopeta, a la distancia a la que se usa ("distancia_bot"), mete en un blanco los perdigones que dice
## ESCOPETA_IMPACTOS (que es lo que cuenta dps_efectivo); así su DPS real queda a ± DPS_MARGEN de la media de su clase.
func test_p6_escopeta_dps_real_a_su_distancia(arbol: SceneTree) -> String:
	var distancia: float = float(DatosArmas.ARMAS[&"escopeta"].get("distancia_bot", DatosPrototipo.BOT_DISTANCIA_TIRO))
	var escena: Node2D = EscenarioArmas.new()
	escena.iniciar(arbol, &"escopeta")
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	var blanco: Enemigo = escena.blanco(Vector2(distancia, 0))
	await escena.atacar(arbol, Vector2.RIGHT, 40)
	var impactos: float = escena.perdido(blanco) / float(DatosArmas.ARMAS[&"escopeta"]["dano"])
	escena.free()
	print("Escopeta a %.0f px: %.1f perdigones de %d en el blanco" % [distancia, impactos, DatosArmas.ESCOPETA_PERDIGONES])
	if absf(impactos - DatosArmas.ESCOPETA_IMPACTOS) > 0.5:
		return "A %.0f px entran %.1f perdigones y GOLPES_POR_ATAQUE cuenta %.1f" % [distancia, impactos, DatosArmas.ESCOPETA_IMPACTOS]
	var clase: Array[float] = []
	for id: StringName in DatosArmas.POR_CLASE[&"script_kiddie"]["armas"]:
		clase.append(DatosArmas.dps_efectivo(id))
	var media: float = (clase[0] + clase[1] + clase[2]) / 3.0
	var real: float = float(DatosArmas.ARMAS[&"escopeta"]["dano"]) * float(DatosArmas.ARMAS[&"escopeta"]["cadencia"]) * impactos
	return "" if absf(real / media - 1.0) <= DatosArmas.DPS_MARGEN else "DPS real de la escopeta %.1f frente a la media de su clase %.1f" % [real, media]
