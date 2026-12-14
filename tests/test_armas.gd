extends RefCounted

## Armas por clase (GDD §14.6): daño, cadencia, efecto especial de cada una, matriz arma × exploits de ataque,
## multihilo/perforar/rebote según el modo del arma y exclusivos de clase.

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")

## Exploits que tocan el ataque (los que hay que probar con cada arma).
const DE_ATAQUE: Array[String] = ["ATQ", "CRIT", "FUEGO", "HIELO", "RAYO", "VENENO"]


func _escena(arbol: SceneTree, arma: StringName, habilidad: StringName = &"") -> Node2D:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, arma, habilidad)
	return escena


## Distancia a la que cada arma alcanza seguro a un blanco de frente.
func _distancia(arma: StringName) -> float:
	match DatosArmas.ARMAS[arma]["modo"]:
		&"cuerpo":
			return float(DatosArmas.ARMAS[arma]["alcance"]) * 0.6
		&"cuchilla":
			return 30.0
	return 40.0


func test_cada_arma_dano_cadencia_y_componente(arbol: SceneTree) -> String:
	for arma: StringName in DatosArmas.ARMAS:
		var escena: Node2D = _escena(arbol, arma)
		var jugador: Jugador = escena.jugador
		var fila: Dictionary = DatosArmas.ARMAS[arma]
		var datos: Dictionary = jugador.datos_combate()
		if datos["arma"] != arma or float(datos["dano"]) != float(fila["dano"]) or float(datos["cadencia"]) != float(fila["cadencia"]):
			escena.free()
			return "%s: daño o cadencia distintos de los datos" % arma
		if not String(fila["script"]).get_file().begins_with("ataque_"):
			escena.free()
			return "%s no es un componente ataque_*.gd" % arma
		var blanco: Enemigo = escena.blanco(Vector2(_distancia(arma), 0))
		await escena.atacar(arbol)
		var perdido: float = escena.perdido(blanco)
		escena.free()
		if perdido <= 0.0:
			return "%s no hizo daño a un blanco de frente" % arma
	return ""


func test_efectos_especiales_de_las_armas(arbol: SceneTree) -> String:
	# Martillo: 34 de daño y aturde 0,4 s.
	var escena: Node2D = _escena(arbol, &"martillo")
	var blanco: Enemigo = escena.blanco(Vector2(15, 0))
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var martillo: bool = escena.perdido(blanco) >= 34.0 and blanco.salud.estados.tiene(&"aturdido")
	escena.free()
	if not martillo:
		return "Martillo: daño 34 y aturdido"
	# Guanteletes: el cuarto golpe hace el doble.
	escena = _escena(arbol, &"guanteletes")
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	blanco = escena.blanco(Vector2(12, 0))
	var golpes: Array[float] = []
	for i: int in range(4):
		var antes: float = escena.perdido(blanco)
		await escena.atacar(arbol, Vector2.RIGHT, 1)
		golpes.append(escena.perdido(blanco) - antes)
	escena.free()
	if not (is_equal_approx(golpes[3], golpes[0] * DatosArmas.GUANTES_FACTOR) and is_equal_approx(golpes[0], float(DatosArmas.ARMAS[&"guanteletes"]["dano"]))):
		return "Guanteletes: su daño de datos y el cuarto ×2 (%s)" % str(golpes)
	# Escopeta: 6 perdigones (daño en DatosArmas) que no llegan lejos.
	escena = _escena(arbol, &"escopeta")
	escena.jugador._ataque.ejecutar(escena.jugador)
	var perdigones: Array[Node] = escena.hijos(Proyectil)
	var escopeta: bool = perdigones.size() == DatosArmas.ESCOPETA_PERDIGONES and is_equal_approx((perdigones[0] as Proyectil).golpe.dano, float(DatosArmas.ARMAS[&"escopeta"]["dano"]))
	escena.free()
	if not escopeta:
		return "Escopeta: 6 perdigones con el daño del arma"
	# Láser: el daño por segundo sube de 20 a 45 manteniendo el ataque.
	escena = _escena(arbol, &"laser")
	var laser: AccionClase = escena.jugador._ataque
	escena.control.ataque_pulsado = true
	var inicial: float = laser.dano_por_segundo(escena.jugador)
	for i: int in range(20):
		laser.ejecutar(escena.jugador)
		laser.avanzar(escena.jugador, 0.1)
	var final: float = laser.dano_por_segundo(escena.jugador)
	escena.free()
	if not (is_equal_approx(inicial, float(DatosArmas.ARMAS[&"laser"]["dano"])) and is_equal_approx(final, DatosArmas.LASER_DANO_MAXIMO)):
		return "Láser: rampa del daño de datos al máximo (%.1f → %.1f)" % [inicial, final]
	# Cuchillas: golpean a la ida y a la vuelta (dos veces el daño del arma).
	escena = _escena(arbol, &"cuchillas")
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	blanco = escena.blanco(Vector2(50, 0))
	await escena.atacar(arbol, Vector2.RIGHT, 120)
	var cuchillas: bool = is_equal_approx(escena.perdido(blanco), 2.0 * float(DatosArmas.ARMAS[&"cuchillas"]["dano"]))
	escena.free()
	if not cuchillas:
		return "Cuchillas: golpe de ida y de vuelta"
	# Látigo: aplica Corrupto. Dagas: por la espalda el doble.
	escena = _escena(arbol, &"latigo")
	blanco = escena.blanco(Vector2(30, 0))
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var latigo: bool = blanco.salud.estados.tiene(&"corrupto") and escena.perdido(blanco) >= 14.0
	escena.free()
	return "" if latigo else "Látigo: 14 de daño y Corrupto"


## Multihilo, perforar y rebote hacen lo definido en DatosArmas para cada modo de arma.
func test_multihilo_perforar_y_rebote_por_modo(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol, &"pistola")
	escena.aplicar(&"multihilo", 1)
	escena.aplicar(&"perforar", 2)
	escena.aplicar(&"rebote", 3)
	escena.jugador._ataque.ejecutar(escena.jugador)
	var balas: Array[Node] = escena.hijos(Proyectil)
	var pistola: bool = balas.size() == 2 and (balas[0] as Proyectil).perforaciones == 2 and (balas[0] as Proyectil).rebotes == 3
	escena.free()
	if not pistola:
		return "Pistola: multihilo = +1 bala, perforar y rebote en la bala"
	escena = _escena(arbol, &"escopeta")
	escena.aplicar(&"multihilo", 2)
	escena.jugador._ataque.ejecutar(escena.jugador)
	var escopeta: bool = escena.hijos(Proyectil).size() == DatosArmas.ESCOPETA_PERDIGONES + 2
	escena.free()
	if not escopeta:
		return "Escopeta: multihilo = más perdigones"
	# Láser: perforar atraviesa al segundo de la fila; rebote salta a uno fuera de la línea.
	escena = _escena(arbol, &"laser")
	var primero: Enemigo = escena.blanco(Vector2(40, 0))
	var segundo: Enemigo = escena.blanco(Vector2(80, 0))
	var lateral: Enemigo = escena.blanco(Vector2(80, 60))
	await escena.esperar(arbol, 2)
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var sin_exploits: bool = escena.perdido(primero) > 0.0 and escena.perdido(segundo) == 0.0 and escena.perdido(lateral) == 0.0
	escena.aplicar(&"perforar", 1)
	escena.aplicar(&"rebote", 1)
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var con_exploits: bool = escena.perdido(segundo) > 0.0 and escena.perdido(lateral) > 0.0
	escena.free()
	if not (sin_exploits and con_exploits):
		return "Láser: perforar atraviesa y rebote salta"
	# Cuchillas: multihilo = más cuchillas; perforar = más distancia.
	escena = _escena(arbol, &"cuchillas")
	var distancia: float = escena.jugador.estadisticas.obtener(&"distancia_cuchilla")
	escena.aplicar(&"multihilo", 1)
	escena.aplicar(&"perforar", 1)
	escena.jugador._ataque.ejecutar(escena.jugador)
	var cuchillas: int = 0
	for nodo: Node in escena.get_children():
		if nodo.has_method(&"_volver"):
			cuchillas += 1
	var mas_lejos: bool = is_equal_approx(escena.jugador.estadisticas.obtener(&"distancia_cuchilla"), distancia * (1.0 + DatosExploits.PERFORAR_ALCANCE))
	escena.free()
	if cuchillas != 2 or not mas_lejos:
		return "Cuchillas: multihilo = 2 cuchillas y perforar = +15 % de distancia"
	# Cuerpo a cuerpo: multihilo = +20° de arco, perforar = +15 % de alcance, rebote = reflejo.
	for arma: StringName in [&"hacha", &"martillo", &"guanteletes", &"dagas", &"latigo"]:
		escena = _escena(arbol, arma)
		var arco: float = escena.jugador.estadisticas.obtener(&"arco")
		var alcance: float = escena.jugador.estadisticas.obtener(&"alcance")
		escena.aplicar(&"multihilo", 1)
		escena.aplicar(&"perforar", 1)
		var correcto: bool = is_equal_approx(escena.jugador.estadisticas.obtener(&"arco"), arco + DatosExploits.MULTIHILO_ARCO)
		correcto = correcto and is_equal_approx(escena.jugador.estadisticas.obtener(&"alcance"), alcance * (1.0 + DatosExploits.PERFORAR_ALCANCE))
		escena.free()
		if not correcto:
			return "%s: multihilo y perforar de cuerpo a cuerpo" % arma
	return ""


## Matriz: cada arma con cada exploit de ataque a nivel 3 (y sus exclusivos) ataca sin errores y hace daño.
func test_matriz_arma_por_exploits_de_ataque(arbol: SceneTree) -> String:
	var combinaciones: int = 0
	for arma: StringName in DatosArmas.ARMAS:
		var clase: StringName = DatosArmas.ARMAS[arma]["clase"]
		for id: StringName in DatosExploits.CATALOGO:
			var fila: Dictionary = DatosExploits.CATALOGO[id]
			var de_ataque: bool = false
			for etiqueta: String in fila["etiquetas"]:
				de_ataque = de_ataque or etiqueta in DE_ATAQUE
			if not de_ataque or not DatosExploits.permitido(id, clase):
				continue
			var escena: Node2D = _escena(arbol, arma)
			if not escena.aplicar(id, DatosExploits.MAXIMO):
				escena.free()
				return "%s no sube a nivel 3 con %s" % [id, arma]
			var blanco: Enemigo = escena.blanco(Vector2(_distancia(arma), 0))
			escena.blanco(Vector2(_distancia(arma), 30))
			await escena.esperar(arbol, 1)
			await escena.atacar(arbol, Vector2.RIGHT, 8 if DatosArmas.ARMAS[arma]["modo"] in [&"proyectil", &"cuchilla"] else 1)
			var perdido: float = escena.perdido(blanco)
			escena.free()
			combinaciones += 1
			if perdido <= 0.0:
				return "%s con %s no hizo daño" % [arma, id]
	return "" if combinaciones >= 9 * 20 else "Pocas combinaciones probadas: %d" % combinaciones


func test_exclusivos_solo_salen_a_su_clase(_arbol: SceneTree) -> String:
	for clase: StringName in DatosClases.ORDEN:
		# V2.2: los 5 de siempre tienen 4 exclusivos; los personajes nuevos, al menos 2.
		var cuantos: int = DatosExploits.exclusivos(clase).size()
		if cuantos != 4 and (cuantos < 2 or DatosClases.ORDEN.find(clase) < 5):
			return "%s debe tener 4 exclusivos (los nuevos de V2.2, al menos 2)" % clase
		Juego.iniciar_partida(clase, 77)
		var gestor: GestorExploits = GestorExploits.new(Estadisticas.new(), clase)
		var propios: Dictionary = {}
		for tirada: int in range(3000):
			for id: StringName in gestor.ofrecer(Juego.rng):
				if not DatosExploits.permitido(id, clase):
					return "A %s se le ofreció %s" % [clase, id]
				if id in DatosExploits.exclusivos(clase):
					propios[id] = true
		if propios.size() != cuantos:
			return "%s no recibe sus %d exclusivos en las ofertas" % [clase, cuantos]
	return ""


func test_exclusivos_rompehielos(arbol: SceneTree) -> String:
	# Permafrost: los congelados reciben más daño.
	var escena: Node2D = _escena(arbol, &"hacha")
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	var blanco: Enemigo = escena.blanco(Vector2(15, 0))
	for i: int in range(DatosCombate.LAG_PARA_CONGELAR):
		blanco.salud.estados.aplicar(&"lag")
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var sin: float = escena.perdido(blanco)
	escena.aplicar(&"permafrost", 1)
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var con: float = escena.perdido(blanco) - sin
	escena.free()
	if not is_equal_approx(con, sin * 2.0):
		return "Permafrost: ×2 a congelados (%.1f vs %.1f)" % [sin, con]
	# Rompeguardias: el escudo frontal del Cortafuegos no bloquea.
	escena = _escena(arbol, &"hacha")
	var muro: Enemigo = load(DatosEnemigos.GUIONES[&"cortafuegos"]).new()
	muro.objetivo = escena.jugador
	muro.position = Vector2(15, 0)
	muro.process_mode = Node.PROCESS_MODE_DISABLED
	escena.add_child(muro)
	muro.frente = Vector2.LEFT
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var bloqueado: bool = muro.salud.vida == muro.salud.maxima()
	escena.aplicar(&"rompeguardias", 1)
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var atraviesa: bool = muro.salud.vida < muro.salud.maxima()
	escena.free()
	if not (bloqueado and atraviesa):
		return "Rompeguardias: ignora el escudo frontal"
	# Avalancha: cada 5.º golpe suelta una onda que alcanza a otro enemigo.
	escena = _escena(arbol, &"hacha")
	escena.aplicar(&"avalancha", 1)
	blanco = escena.blanco(Vector2(15, 0))
	var vecino: Enemigo = escena.blanco(Vector2(15, -40))
	for i: int in range(DatosExploits.AVALANCHA_GOLPES):
		await escena.atacar(arbol, Vector2.RIGHT, 1)
	var avalancha: bool = escena.perdido(vecino) >= 20.0
	escena.free()
	if not avalancha:
		return "Avalancha: onda al 5.º golpe"
	# Corazón frío: bajo el 30 % de vida, más armadura y robo de vida.
	escena = _escena(arbol, &"hacha")
	escena.aplicar(&"corazon_frio", 1)
	var armadura: float = escena.jugador.estadisticas.obtener(&"armadura")
	escena.jugador.salud.vida = escena.jugador.salud.maxima() * 0.2
	escena.jugador.mejoras.avanzar(0.016)
	var frio: bool = escena.jugador.estadisticas.obtener(&"armadura") > armadura and escena.jugador.estadisticas.obtener(&"robo_vida") > 0.0
	escena.jugador.salud.vida = escena.jugador.salud.maxima()
	escena.jugador.mejoras.avanzar(0.016)
	frio = frio and is_equal_approx(escena.jugador.estadisticas.obtener(&"armadura"), armadura)
	escena.free()
	return "" if frio else "Corazón frío: armadura y robo de vida bajo el 30 %"


func test_exclusivos_script_kiddie(arbol: SceneTree) -> String:
	# Copiar-pegar: algunos disparos salen dobles.
	var escena: Node2D = _escena(arbol, &"pistola")
	escena.aplicar(&"copiar_pegar", 3)
	for i: int in range(60):
		escena.jugador._ataque.ejecutar(escena.jugador)
	var copias: int = escena.hijos(Proyectil).size()
	escena.free()
	if copias <= 60 or copias >= 120:
		return "Copiar-pegar: ~35 %% de copias (%d balas en 60 disparos)" % copias
	# Macro: cada 12 disparos, uno gigante que atraviesa.
	escena = _escena(arbol, &"pistola")
	escena.aplicar(&"macro", 1)
	for i: int in range(12):
		escena.jugador._ataque.ejecutar(escena.jugador)
	var balas: Array[Node] = escena.hijos(Proyectil)
	var gigante: Proyectil = balas.back() as Proyectil
	var macro: bool = gigante.radio > (balas[0] as Proyectil).radio and gigante.perforaciones >= DatosExploits.MACRO_PERFORA and gigante.golpe.dano > (balas[0] as Proyectil).golpe.dano
	escena.free()
	if not macro:
		return "Macro: el 12.º disparo es gigante y perforante"
	# Latencia cero: proyectiles más rápidos.
	escena = _escena(arbol, &"pistola")
	escena.aplicar(&"latencia_cero", 1)
	escena.jugador._ataque.ejecutar(escena.jugador)
	var bala: Proyectil = escena.hijos(Proyectil)[0] as Proyectil
	var latencia: bool = is_equal_approx(bala.rapidez, DatosClases.BALA_VELOCIDAD * 1.25) and bala.bono_distancia > 0.0
	escena.free()
	if not latencia:
		return "Latencia cero: +25 % de velocidad y bono por distancia"
	# DDoS: más cadencia cuantos más enemigos.
	escena = _escena(arbol, &"pistola")
	escena.aplicar(&"ddos", 1)
	escena.jugador.mejoras.avanzar(0.016)
	var sola: float = escena.jugador.estadisticas.obtener(&"cadencia")
	for i: int in range(5):
		escena.blanco(Vector2(60, i * 20))
	escena.jugador.mejoras.avanzar(0.016)
	var ddos: bool = is_equal_approx(escena.jugador.estadisticas.obtener(&"cadencia"), sola + 5 * 0.03)
	escena.free()
	return "" if ddos else "DDoS: +3 % de cadencia por enemigo"


func test_exclusivos_rootkit(arbol: SceneTree) -> String:
	# Puerta trasera: por la espalda ×3.
	var escena: Node2D = _escena(arbol, &"dagas")
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	escena.aplicar(&"puerta_trasera", 1)
	var blanco: Enemigo = escena.blanco(Vector2(12, 0))
	blanco.frente = Vector2.RIGHT
	escena.jugador._tajo(true)
	var espalda: bool = is_equal_approx(escena.perdido(blanco), float(DatosArmas.ARMAS[&"dagas"]["dano"]) * DatosExploits.valor(&"puerta_trasera", 1))
	escena.free()
	if not espalda:
		return "Puerta trasera: por la espalda ×3"
	# Inyección letal: Corrupto se acumula.
	escena = _escena(arbol, &"latigo")
	escena.aplicar(&"inyeccion_letal", 1)
	blanco = escena.blanco(Vector2(30, 0))
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	await escena.atacar(arbol, Vector2.RIGHT, 1)
	var inyeccion: bool = blanco.salud.estados.cargas_corrupto() == 2 and is_equal_approx(blanco.salud.estados.factor_dano_recibido(), 1.0 + (DatosCombate.CORRUPTO_FACTOR - 1.0) * 2)
	escena.free()
	if not inyeccion:
		return "Inyección letal: 2 cargas de Corrupto"
	# Persistencia: matar estando invisible deja invisible.
	escena = _escena(arbol, &"dagas")
	escena.aplicar(&"persistencia", 1)
	blanco = escena.blanco(Vector2(12, 0), 1.0)
	escena.jugador.camuflaje = 1.0
	escena.jugador.ataque_invisible = true
	escena.jugador._tajo()
	var persistencia: bool = escena.jugador.camuflaje >= 1.0
	escena.free()
	if not persistencia:
		return "Persistencia: sigue invisible tras matar"
	# Trampa para osos: una mina más y aturden.
	escena = _escena(arbol, &"dagas", &"camuflaje")
	escena.aplicar(&"trampa_osos", 1)
	escena.jugador._habilidad.ejecutar(escena.jugador)
	var minas: Array[Node] = escena.hijos(Mina)
	var trampa: bool = minas.size() == 2
	for nodo: Node in minas:
		var aturde: bool = false
		for efecto: Dictionary in (nodo as Mina).golpe.estados:
			aturde = aturde or efecto["id"] == &"aturdido"
		trampa = trampa and aturde
	escena.free()
	return "" if trampa else "Trampa para osos: +1 mina que aturde"


## B-029 (punto 4): cada arma queda a ± DPS_MARGEN del daño por segundo efectivo medio de su clase (las desbloqueables
## no pueden quedarse a un tercio de la de base).
func test_armas_igualadas_dentro_de_su_clase(_arbol: SceneTree) -> String:
	for clase: StringName in DatosArmas.POR_CLASE:
		var lista: Array = DatosArmas.POR_CLASE[clase]["armas"]
		var media: float = 0.0
		for id: StringName in lista:
			media += DatosArmas.dps_efectivo(id) / lista.size()
		for id: StringName in lista:
			var dps: float = DatosArmas.dps_efectivo(id)
			if absf(dps - media) > media * DatosArmas.DPS_MARGEN:
				return "%s: %.1f de DPS efectivo frente a %.1f de media de %s (± %d %%)" % [id, dps, media, clase, roundi(DatosArmas.DPS_MARGEN * 100)]
	return ""



# --- V2-3: armas por rareza en el simulador (maniquí) ---

## Segundos simulados por medida y paso de los relojes del arma.
const SIM_SEGUNDOS: float = 20.0
const SIM_PASO: float = 0.05


## DPS (suma sobre los blancos) del hacha con esos módulos/legendario y ese multiplicador de rareza, contra 1 o 3
## maniquíes quietos de frente. Los ataques van a la cadencia del arma (con la del desfase si toca) y los relojes del
## arma (eco, grietas, marcas, centinela, polaridad) avanzan entre ataques.
func dps_maniqui(arbol: SceneTree, modulos: Array, legendario: String, rareza: String, blancos: int) -> float:
	var escena: Node2D = _escena(arbol, &"hacha")
	var jugador: Jugador = escena.jugador
	jugador.firmware.equipar({"base": "hacha", "rareza": rareza})
	jugador.firmware.arma["modulos"] = modulos.duplicate()
	jugador.firmware.arma["legendario"] = legendario
	jugador.firmware._actualizar_polaridad()
	var rivales: Array[Enemigo] = []
	for i: int in range(blancos):
		rivales.append(escena.blanco(Vector2(20, (i - (blancos - 1) * 0.5) * 9.0), 1.0e9))
	await escena.esperar(arbol, 1)
	var tiempo: float = 0.0
	var siguiente: float = 0.0
	while tiempo < SIM_SEGUNDOS:
		if tiempo >= siguiente:
			jugador.atacar_una_vez()
			siguiente = tiempo + 1.0 / (float(jugador.datos_combate()["cadencia"]) * jugador.estadisticas.obtener(&"cadencia"))
		jugador.firmware.avanzar(SIM_PASO)
		for rival: Enemigo in rivales:
			rival.salud.avanzar(SIM_PASO)
		tiempo += SIM_PASO
	var total: float = 0.0
	for rival: Enemigo in rivales:
		total += escena.perdido(rival)
	escena.free()
	return total / SIM_SEGUNDOS


## Cada módulo y cada legendario en aislamiento contra 1 y 3 blancos (relación con la común sin nada). El DPS esperado
## de un arma épica (2 módulos al azar) y de una legendaria (1 módulo + 1 legendario al azar), con su multiplicador,
## queda como mucho en DatosRarezasArma.DPS_TOPE (+35 %) frente a la común. Los módulos de bajas (fragmentación,
## minero, desbordamiento, kernel panic) y el desfase (necesita dash) no suben el DPS contra maniquíes inmortales: su
## efecto se prueba en tests/test_armas_rareza.gd.
func test_dps_de_rarezas_con_maniqui(arbol: SceneTree) -> String:
	var lineas: Array[String] = []
	var fallos: Array[String] = []
	for blancos: int in [1, 3]:
		var base: float = await dps_maniqui(arbol, [], "", "comun", blancos)
		var relacion: Dictionary = {}
		for id: StringName in DatosRarezasArma.MODULOS:
			relacion[id] = await dps_maniqui(arbol, [String(id)], "", "comun", blancos) / base
		var legendarios: Dictionary = {}
		for id: StringName in DatosRarezasArma.LEGENDARIOS:
			legendarios[id] = await dps_maniqui(arbol, [], String(id), "comun", blancos) / base
		for id: StringName in relacion:
			if float(relacion[id]) < 0.999:
				fallos.append("%s baja el DPS (%.2f)" % [id, relacion[id]])
		var pares: float = 0.0
		var cuantos: int = 0
		for a: int in range(DatosRarezasArma.MODULOS.size()):
			for b: int in range(a + 1, DatosRarezasArma.MODULOS.size()):
				pares += float(relacion[DatosRarezasArma.MODULOS[a]]) * float(relacion[DatosRarezasArma.MODULOS[b]])
				cuantos += 1
		var media_mod: float = 0.0
		for valor: Variant in relacion.values():
			media_mod += float(valor) / relacion.size()
		var media_leg: float = 0.0
		for valor: Variant in legendarios.values():
			media_leg += float(valor) / legendarios.size()
		var esperado: Dictionary = {
			"rara": DatosRarezasArma.multiplicador(&"rara") * media_mod,
			"epica": DatosRarezasArma.multiplicador(&"epica") * pares / cuantos,
			"legendaria": DatosRarezasArma.multiplicador(&"legendaria") * media_mod * media_leg,
		}
		var texto: Array[String] = []
		for id: StringName in relacion:
			texto.append("%s %.2f" % [id, relacion[id]])
		for id: StringName in legendarios:
			texto.append("%s %.2f" % [id, legendarios[id]])
		lineas.append("%d blanco(s): %s | esperado rara %.2f, épica %.2f, legendaria %.2f" % [blancos, ", ".join(texto), esperado["rara"], esperado["epica"], esperado["legendaria"]])
		for rareza: String in esperado:
			if float(esperado[rareza]) > DatosRarezasArma.DPS_TOPE:
				fallos.append("%s con %d blanco(s): ×%.2f (tope ×%.2f)" % [rareza, blancos, esperado[rareza], DatosRarezasArma.DPS_TOPE])
	for linea: String in lineas:
		print("DPS firmware | ", linea)
	return "" if fallos.is_empty() else "; ".join(fallos)
