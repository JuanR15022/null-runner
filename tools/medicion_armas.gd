extends RefCounted

## Banco de tiro para la auditoría y la prueba de rareza. Reutiliza los relojes del ataque del jugador,
## los proyectiles del motor y el camino de daño de Salud. El banco mantiene fijos al jugador y al blanco.
const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")
const SEGUNDOS: float = 10.0
const RAFAGA: float = 1.5
const VIDA_BLANCO: float = 1.0e9
const SEPARACION: float = 4096.0
const COLUMNAS: int = 12


static func ficha(base: StringName, rareza: StringName, modulos: Array = [], legendario: StringName = &"") -> Dictionary:
	return {"base": String(base), "rareza": String(rareza), "modulos": modulos, "legendario": String(legendario)}


static func clase_de(base: StringName) -> StringName:
	var clase: StringName = DatosArmasBotin.clase_de(base)
	# Geómetra no tiene afinidad con las armas de botín ni aplica una pasiva a sus ataques.
	return clase if clase != &"" else &"geometra"


static func distancia(base: StringName) -> float:
	var fila: Dictionary = DatosArmasBotin.fila(base)
	if fila["modo"] == &"cuerpo":
		return float(fila["alcance"]) * 0.6
	if base == &"lanzadrones":
		return DatosArmasBotin.DRON_DISTANCIA
	return float(fila.get("distancia_bot", 40.0))


## Magnitud de un golpe normal de datos (sin pasivas, críticos, módulos o efectos). El láser almacena DPS.
static func dano_base(base: StringName, rareza: StringName) -> float:
	var fila: Dictionary = DatosArmasBotin.fila(base)
	var dano: float = float(fila["dano"]) * DatosRarezasArma.multiplicador(rareza)
	return dano / float(fila["cadencia"]) if base == &"laser" else dano


## La auditoría agrupa por base para que los estados usen la clase correcta de Juego.
## La prueba de rareza puede mezclar bases sin firmware: no causa Quemado ni usa bonificaciones de la partida.
## `segundos` acorta la ventana (la prueba de firmware usa menos para no alargar check.sh); la ráfaga sigue en RAFAGA.
static func medir(arbol: SceneTree, fichas: Array[Dictionary], con_espalda: bool = false, segundos: float = SEGUNDOS) -> Array[Dictionary]:
	var partida_previa: Dictionary = Juego.partida
	var partida_activa: bool = Juego._activa
	var semilla_previa: int = Juego.rng.seed
	var azar_previo: int = Juego.rng.state
	var escenas: Array[Node2D] = []
	var blancos: Array[Enemigo] = []
	var traseros: Array[Enemigo] = []
	var rafagas: Array[float] = []
	for arma: Dictionary in fichas:
		var base: StringName = StringName(arma["base"])
		var escena: Node2D = ESCENARIO.new()
		@warning_ignore("integer_division")
		escena.position = SEPARACION * Vector2(escenas.size() % COLUMNAS, escenas.size() / COLUMNAS)
		escena.iniciar(arbol, base, &"", clase_de(base))
		var jugador: Jugador = escena.jugador
		jugador.set_physics_process(false)
		jugador.cambiar_arma(arma)
		jugador.estadisticas.quitar(&"clase")
		jugador.estadisticas.fijar_base(&"critico", 0.0)
		# La pasiva de Daemonista se mide aparte de la consola. El enjambre sigue usando sus procesos.
		if base == &"consola" and jugador.procesos != null:
			jugador.procesos.process_mode = Node.PROCESS_MODE_DISABLED
		escena.control.ataque_pulsado = true
		escenas.append(escena)
		var blanco: Enemigo = escena.blanco(Vector2(distancia(base), 0.0), VIDA_BLANCO)
		blanco.frente = Vector2.LEFT
		blancos.append(blanco)
		if con_espalda:
			var trasero: Enemigo = escena.blanco(Vector2(-distancia(base), 0.0), VIDA_BLANCO)
			trasero.frente = Vector2.RIGHT
			traseros.append(trasero)
		rafagas.append(0.0)

	var cuadros_por_segundo: int = Engine.physics_ticks_per_second
	var cuadros_rafaga: int = roundi(RAFAGA * cuadros_por_segundo)
	var cuadros_total: int = roundi(segundos * cuadros_por_segundo)
	var paso: float = 1.0 / cuadros_por_segundo
	for cuadro: int in range(cuadros_total + 1):
		await arbol.physics_frame
		for i: int in range(escenas.size()):
			var escena: Node2D = escenas[i]
			var jugador: Jugador = escena.jugador
			if cuadro == cuadros_rafaga:
				rafagas[i] = escena.perdido(blancos[i])
			if cuadro == cuadros_total:
				continue
			blancos[i].salud.avanzar(paso)
			if con_espalda:
				traseros[i].salud.avanzar(paso)
			jugador._avanzar_relojes(paso)
			jugador.mejoras.avanzar(paso)
			jugador.firmware.avanzar(paso)
			jugador._ataque.avanzar(jugador, paso)
			jugador._procesar_ataque(paso)

	var resultado: Array[Dictionary] = []
	for i: int in range(escenas.size()):
		var escena: Node2D = escenas[i]
		var jugador: Jugador = escena.jugador
		var dano: float = escena.perdido(blancos[i])
		var dano_trasero: float = escena.perdido(traseros[i]) if con_espalda else 0.0
		resultado.append({"rafaga": rafagas[i], "dps": dano / segundos,
			"dps_dos": (dano + dano_trasero) / segundos,
			"ataques": jugador.ataques_hechos, "impactos": blancos[i].salud.golpes_aplicados,
			"disparos": jugador._ataque.disparos if jugador.arma == &"riel" else jugador.ataques_hechos})
		escena.free()
	Juego.partida = partida_previa
	Juego._activa = partida_activa
	Juego.rng.seed = semilla_previa
	Juego.rng.state = azar_previo
	return resultado
