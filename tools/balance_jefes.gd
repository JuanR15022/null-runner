extends SceneTree

## Combates aislados con el mismo ControlBot de la historia. Un proceso por zona y build.
## -- --zona=1 --build=normal --semilla=2501 --partidas=12 [--clase=rompehielos]
const FPS: int = 60
const CLASE: StringName = &"script_kiddie"
## NORMAL: lo que lleva un jugador medio al llegar a cada jefe, sin meta y con el arma de base de la clase (común en el
## sector 1, rara después). Sacado de las partidas reales del bot 0,7 sin meta (logs/balance de la tanda base: al final de
## una partida ganada lleva ≈ 24 puntos de exploits y 8 artefactos): ≈ 6 / 14 / 20 puntos y 0 / 3 / 6 artefactos.
const NORMAL: Array[Dictionary] = [
	{"overclock": 2, "buffer_overflow": 2, "ram_extra": 1, "blindaje": 1},
	{"overclock": 2, "buffer_overflow": 2, "ram_extra": 1, "blindaje": 1, "troyano": 1, "stack_smash": 1, "arco": 2,
		"dron": 1, "regenerar": 1, "ping_alto": 1, "congelar_proceso": 1},
	{"overclock": 2, "buffer_overflow": 2, "ram_extra": 1, "blindaje": 1, "troyano": 1, "stack_smash": 1, "arco": 2,
		"dron": 2, "regenerar": 1, "ping_alto": 2, "congelar_proceso": 2, "berserker": 1, "combustion": 1, "espinas": 1},
]
const ARTEFACTOS_NORMAL: Array[Array] = [
	[],
	["semilla_rota", "nucleo_frio", "bateria"],
	["semilla_rota", "nucleo_frio", "bateria", "antena", "copia_seguridad", "parche_beta"],
]
## Variación por semilla: la pelea de un jefe casi no usa el azar (su ciclo de patrones es fijo), así que sin esto 12
## semillas darían casi la misma pelea. Cada semilla mueve un poco al jugador al empezar y su habilidad (± esto).
const DESPLAZAMIENTO: float = 60.0
const VARIACION_HABILIDAD: float = 0.05
const FUERTE: Dictionary = {"overclock": 3, "buffer_overflow": 3, "ojo_critico": 3,
	"stack_smash": 2, "blindaje": 2, "sobrecalentar": 3, "troyano": 3, "sanguijuela": 1}


func _initialize() -> void:
	call_deferred("_medir")


func _medir() -> void:
	var config: Dictionary = {"zona": "1", "build": "normal", "semilla": "2501", "partidas": "12", "clase": String(CLASE)}
	for argumento: String in OS.get_cmdline_user_args():
		var clave: String = argumento.get_slice("=", 0).trim_prefix("--")
		if not config.has(clave):
			push_error("Argumento desconocido: " + argumento)
			quit(2)
			return
		config[clave] = argumento.get_slice("=", 1)
	var zona: int = int(config["zona"])
	var partidas: int = int(config["partidas"])
	var build: String = config["build"]
	if zona < 1 or zona > NORMAL.size() or partidas < 1 or build not in ["normal", "fuerte"]:
		push_error("Zona, build o número de partidas inválidos")
		quit(2)
		return
	for i: int in range(partidas):
		var semilla: int = int(config["semilla"]) + i
		var fila: Dictionary = await _pelea(zona, semilla, build == "fuerte", StringName(config["clase"]))
		if fila.is_empty():
			push_error("No apareció el jefe de zona %d, semilla %d" % [zona, semilla])
			quit(1)
			return
		fila.merge({"zona": zona, "build": build, "semilla": semilla})
		print("PELEA ", JSON.stringify(fila))
	quit()


func _pelea(zona: int, semilla: int, fuerte: bool, clase: StringName = CLASE) -> Dictionary:
	var juego: Node = root.get_node("Juego")
	var datos: Dictionary = juego.datos_iniciales(clase, semilla)
	var meta: Dictionary = root.get_node("Guardado").nuevo()["meta"]
	meta["nodos"] = load("res://src/datos/meta.gd").arbol_parcial(1.0 if fuerte else 0.0)
	juego.meta = meta
	datos.merge({"zona": zona, "sala": DatosMapa.COLUMNA_JEFE, "meta_nodos": meta["nodos"],
		"exploits": (FUERTE if fuerte else NORMAL[zona - 1]).duplicate()}, true)
	if fuerte:
		datos.merge({"arma_rareza": "legendaria", "arma_legendario": "ttl",
			"arma_modulos": ["sobretension"]}, true)
	else:
		datos["artefactos"] = ARTEFACTOS_NORMAL[zona - 1].duplicate()
		if zona > 1:
			datos["arma_rareza"] = "rara"
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = semilla
	var flujo: Node = load("res://src/mundo/partida.gd").new()
	flujo.persistir = false
	flujo.bot = true
	flujo.habilidad = 0.7 + azar.randf_range(-VARIACION_HABILIDAD, VARIACION_HABILIDAD)
	flujo.historia = {}
	root.add_child(flujo)
	flujo.continuar(datos)
	var sala: Node = flujo.sala
	sala.jugador.salud.curar(sala.jugador.salud.maxima())
	for i: int in range(10 * FPS):
		await physics_frame
		if is_instance_valid(sala.jefe):
			break
	if not is_instance_valid(sala.jefe):
		flujo.free()
		return {}
	var salida: Vector2 = Vector2(azar.randf_range(-1.0, 1.0), azar.randf_range(-1.0, 1.0)) * DESPLAZAMIENTO
	sala.jugador.global_position = sala.punto_libre(sala.jugador.global_position + salida)
	var registro: Dictionary = sala.jefe.registro
	var fases: Array[float] = [0.0, 0.0, 0.0]
	var golpe_recibido: Array[float] = [0.0]
	var muertes: Array[int] = [0]
	sala.jugador.salud.danado.connect(func(dano: float, _golpe: Variant) -> void: golpe_recibido[0] += dano)
	sala.jugador.salud.agotada.connect(func() -> void: muertes[0] += 1)
	while is_instance_valid(sala.jefe) and sala.jugador.salud.vida > 0.0 and not registro["derrotado"]:
		var duracion: float = registro["duracion"]
		if duracion >= DatosJefes.PELEA_MAXIMA:
			break
		var fase: int = sala.jefe.fase
		await physics_frame
		fases[fase - 1] += float(registro["duracion"]) - duracion
	var resultado: Dictionary = {"derrotado": registro["derrotado"], "duracion": registro["duracion"],
		"fases": fases, "dano": golpe_recibido[0], "muertes": muertes[0], "intentos": 1,
		"vida_jugador": sala.jugador.salud.maxima() if is_instance_valid(sala.jugador) else 0.0,
		"patrones": registro.get("usados", {}), "danos": registro.get("danos", {}),
		"recorrido": registro.get("recorrido", []),
		"vida_jefe": sala.jefe.salud.vida / sala.jefe.salud.maxima() if is_instance_valid(sala.jefe) else 0.0}
	flujo.free()
	return resultado
