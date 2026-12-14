extends RefCounted

const RUTA: String = "res://logs/test_guardado.tmp"


func test_ida_y_vuelta(_arbol: SceneTree) -> String:
	var datos: Dictionary = Guardado.nuevo()
	if Guardado.escribir(datos, RUTA) != OK:
		return "No pudo crear el archivo de prueba"
	var semilla: int = 9223372036854775000
	Juego.iniciar_partida(&"rootkit", semilla)
	datos["partida"] = Juego.partida
	datos["meta"]["datos"] = 321
	if Guardado.escribir(datos, RUTA) != OK:
		DirAccess.remove_absolute(RUTA)
		return "No pudo reemplazar el archivo de prueba"
	var leido: Dictionary = Guardado.leer(RUTA)
	DirAccess.remove_absolute(RUTA)
	var correcto: bool = leido["meta"]["datos"] == 321 and leido["partida"] != null and leido["partida"]["semilla"] == semilla
	return "" if correcto else "No conservó la meta y la semilla de 64 bits"


func test_corrupcion_con_respaldo(_arbol: SceneTree) -> String:
	for contenido: String in ["{roto", "{\"version\":1,\"meta\":null}"]:
		var archivo: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
		if archivo == null:
			return "No pudo crear el archivo de prueba"
		archivo.store_string(contenido)
		archivo.close()
		var leido: Dictionary = Guardado.leer(RUTA)
		var copia: String = FileAccess.get_file_as_string(RUTA + ".bak")
		DirAccess.remove_absolute(RUTA)
		DirAccess.remove_absolute(RUTA + ".bak")
		if leido["version"] != Guardado.VERSION or leido["meta"]["datos"] != 0 or copia != contenido:
			return "El archivo corrupto debe respaldarse y devolver un esquema limpio"
	return ""

func test_futura_y_recuperacion_temporal(_arbol: SceneTree) -> String:
	var archivo: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
	var futura: String = '{"version":97,"contenido":"intacto"}'
	archivo.store_string(futura)
	archivo.close()
	Guardado.leer(RUTA)
	var correcto: bool = Guardado.escribir(Guardado.nuevo(), RUTA) == ERR_UNAVAILABLE and FileAccess.get_file_as_string(RUTA) == futura and FileAccess.get_file_as_string(RUTA + ".bak") == futura
	DirAccess.remove_absolute(RUTA + ".bak")
	DirAccess.remove_absolute(RUTA)
	archivo = FileAccess.open(RUTA + ".tmp", FileAccess.WRITE)
	archivo.store_string('{"version":1,"meta":{"datos":532}}')
	archivo.close()
	var datos: Dictionary = Guardado.leer(RUTA)
	correcto = correcto and datos["meta"]["datos"] == 532 and datos["meta"].has("nodos") and FileAccess.file_exists(RUTA) and not FileAccess.file_exists(RUTA + ".tmp")
	DirAccess.remove_absolute(RUTA)
	return "" if correcto else "Versión futura o temporal recuperable"

func test_continuar_reproduce_entrada(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rootkit", 7864303257993895111)
	Juego.partida.merge({"zona": 2, "sala": 4, "nodo": 4, "nivel": 4, "vida": 77.5, "datos": 91, "bits": 32, "xp": 8,
		"exploits": {"ram_extra": 2}, "artefactos": ["ventilador"], "recompensa": "exploit"}, true)
	Juego.rng.randi()
	Juego.partida["rng_combate"] = str(Juego.rng.state)
	var entrada: Dictionary = Juego.partida.duplicate(true)
	var primera: Partida = Partida.new()
	primera.ruta_guardado = RUTA
	arbol.root.add_child(primera)
	primera.continuar(entrada)
	primera.free()
	if not FileAccess.file_exists(RUTA):
		return "No escribió el punto de control al entrar"
	var rng: RandomNumberGenerator = Juego.rng_mundo(2, 4)
	var plano: DatosSala = GeneradorSala.generar(&"combate", 2, 4, rng)
	var oleadas: Array[Array] = GeneradorOleadas.generar(&"combate", 2, 4, rng)
	var critico: int = Juego.rng.randi()
	Juego.iniciar_partida(&"rompehielos", 1)
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	flujo.continuar(Guardado.leer(RUTA)["partida"])
	DirAccess.remove_absolute(RUTA)
	var sala: Sala = flujo.sala
	var correcto: bool = sala.datos.rejilla == plano.rejilla and sala.datos.apariciones == plano.apariciones and sala.oleadas == oleadas and sala.jugador.position == plano.centro(plano.entrada)
	if not correcto:
		print("Discrepancia en plano, posición u oleadas")
	correcto = correcto and sala.jugador.salud.vida == 77.5 and is_equal_approx(sala.jugador.salud.maxima(), float(DatosClases.CLASES[&"rootkit"]["vida"]) + 3 * DatosClases.NIVEL_VIDA + 2 * float(DatosExploits.EFECTOS["ram_extra"]["vida_max"][0])) and Juego.rng.randi() == critico
	if not correcto:
		print("Reanudada: vida=", sala.jugador.salud.vida, " máxima=", sala.jugador.salud.maxima())
	for clave: String in entrada:
		if entrada[clave] != Juego.partida[clave]:
			print("Discrepancia en ", clave, ": ", entrada[clave], " / ", Juego.partida[clave])
			correcto = false
	flujo.free()
	return "" if correcto else "Cambió el estado o la sala al reanudar"

func test_limites_y_catalogos_desconocidos(_arbol: SceneTree) -> String:
	var datos: Dictionary = Guardado.nuevo()
	datos["partida"] = Juego.datos_iniciales(&"rootkit", 33)
	var partida: Dictionary = datos["partida"]
	partida["nivel"] = DatosClases.NIVEL_MAXIMO + 1
	var correcto: bool = not Guardado._valido(datos)
	partida["nivel"] = 1
	partida["vida"] = 0
	correcto = correcto and not Guardado._valido(datos)
	partida["vida"] = 7
	partida["exploits"] = {"no_existe": 999, "overclock": 2}
	partida["artefactos"] = ["no_existe", "antena"]
	correcto = correcto and Guardado.escribir(datos, RUTA) == OK
	var leida: Dictionary = Guardado.leer(RUTA)["partida"]
	DirAccess.remove_absolute(RUTA)
	return "" if correcto and leida["exploits"] == {"overclock": 2} and leida["artefactos"] == ["antena"] else "Límites o filtrado de ids antiguos"


## Migración del esquema v1 (fila lineal de 8 salas) al v2 (mapa de nodos): nodo = sala y visitados las anteriores.
func test_migracion_v1_a_v2(arbol: SceneTree) -> String:
	var v1: Dictionary = {
		"version": 1,
		"meta": {"datos": 40, "nodos": {}, "partidas": 2, "victorias": 0, "finales": [], "sobrecarga": false},
		"historia": {"dialogos_vistos": {"eco": 2}, "bit_en_hub": true, "intro_vista": true},
		"ajustes": Guardado.nuevo()["ajustes"],
		"partida": {"clase": "rootkit", "semilla": "4242", "vida": 80, "nivel": 3, "xp": 4, "bits": 10, "datos": 5,
			"zona": 2, "sala": 4, "exploits": {"overclock": 1}, "artefactos": [], "decisiones": {"bit": "liberar"}, "rama": 1},
	}
	var archivo: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(v1))
	archivo.close()
	var leido: Dictionary = Guardado.leer(RUTA)
	var partida: Dictionary = leido["partida"]
	var correcto: bool = leido["version"] == Guardado.VERSION and partida["nodo"] == 4 and partida["visitados"] == [0, 1, 2, 3]
	correcto = correcto and partida["llaves"] == 0 and partida["efectos"] == {} and leido["historia"]["fragmentos"] == [] and leido["historia"]["bit_en_hub"]
	correcto = correcto and leido["meta"]["datos"] == 40 and partida["semilla"] == 4242
	correcto = correcto and Guardado.escribir(leido, RUTA) == OK and Guardado.leer(RUTA)["version"] == Guardado.VERSION
	DirAccess.remove_absolute(RUTA)
	DirAccess.remove_absolute(Guardado.ruta_respaldo(RUTA, 1))
	if correcto:
		var flujo: Partida = Partida.new()
		flujo.persistir = false
		flujo.historia = {}
		arbol.root.add_child(flujo)
		flujo.continuar(partida)
		var plano: DatosSala = GeneradorSala.generar(&"combate", 2, 4, Juego.rng_mundo(2, 4), flujo.sala.recompensas.size() > 2)
		correcto = flujo.sala.tipo == &"combate" and flujo.nodo_actual()["id"] == 4 and flujo.sala.datos.rejilla == plano.rejilla
		flujo.free()
	return "" if correcto else "La migración v1 → v2 debe conservar la partida en la columna vertebral"


# --- V2-3: guardado v3 ---

const ESCENARIO_GUARDADO = preload("res://tests/escenario_guardado.gd")


## Muestra real de un guardado v2 (esquema de la v2 antes de la v3) con partida en curso y la historia llena.
static func muestra_v2() -> Dictionary:
	var partida: Dictionary = Juego.datos_iniciales(&"rompehielos", 0)
	for clave: String in ["modo", "arma_rareza", "arma_modulos", "arma_legendario", "consumible", "consumible_cargas", "comerciante", "reforjas", "armas_sala", "informe_armas", "arma_inicial"]:
		partida.erase(clave)
	partida.merge({"semilla": "8811223344556677", "zona": 2, "sala": 3, "nodo": 3, "visitados": [0, 1, 2], "vida": 101.5, "nivel": 5,
		"xp": 7, "bits": 64, "datos": 37, "arma": "martillo", "habilidad_clase": "muro_hielo", "exploits": {"overclock": 2, "blindaje": 1},
		"artefactos": ["antena", "ventilador"], "decisiones": {"bit": "liberar"}, "empatia": 1, "llaves": 2, "contratos": [],
		"recorrido": {"combate": 3, "tienda": 1}, "tiempo": 412.25, "eliminados": 96, "elecciones": {"overclock": 2}, "dano_hecho": 3210.5,
		"llaves_sector": {"1": 2}, "artefactos_sector": {"2": 1}, "rng_combate": "123456789"}, true)
	var historia: Dictionary = {"dialogos_vistos": {"eco": 4, "luci": 2}, "bit_en_hub": true, "intro_vista": true,
		"fragmentos": ["diario_1", "actas_2"], "series": [], "escondidos": {"cartero": 2}, "escondidos_hub": ["cartero"],
		"armas": ["martillo"], "habilidades": ["muro_hielo"], "seleccion": {"clase": "rompehielos", "arma": "martillo", "habilidad": "muro_hielo"},
		"logros": ["primera_victoria"], "contadores": {"grietas": 12}, "records": {"nivel_maximo": 9}, "vistos": ["escaner", "cerbero"],
		"eventos_distintos": ["fuente_entropia"], "cosmeticos": {"visor": "cian", "estela": "lima"}, "colores": ["lima"], "encargo": {},
		"contratos_activos": [], "contratos_desbloqueados": ["veloces"], "premios_serie": [], "artefacto_inicial": "",
		"retirada_extra": 1, "hub_abiertas": ["taller", "archivo"], "hub_nuevas": [], "visitas_hub": 14}
	return {"version": 2, "meta": {"datos": 233, "nodos": {"ataque_dano": 2, "defensa_vida": 1}, "partidas": 11, "victorias": 2,
		"finales": ["a"], "sobrecarga": false}, "historia": historia, "ajustes": Guardado.nuevo()["ajustes"], "partida": partida}


## Cada clave y valor de `antes` sigue en `despues` con el mismo valor (números con tolerancia de JSON, semilla como texto).
static func contiene(antes: Variant, despues: Variant, ruta: String = "") -> String:
	if antes is Dictionary:
		if not despues is Dictionary:
			return ruta + " ya no es un diccionario"
		for clave: Variant in antes:
			if ruta == "" and str(clave) == "version":
				continue
			if not (despues as Dictionary).has(clave):
				return "Falta la clave " + ruta + "/" + str(clave)
			var fallo: String = contiene(antes[clave], despues[clave], ruta + "/" + str(clave))
			if fallo != "":
				return fallo
		return ""
	var clave_final: String = ruta.get_file()
	if JSON.stringify(ESCENARIO_GUARDADO.canonico(antes, clave_final)) != JSON.stringify(ESCENARIO_GUARDADO.canonico(despues, clave_final)):
		return "Cambió %s: %s → %s" % [ruta, str(antes), str(despues)]
	return ""


func _escribir_texto(ruta: String, contenido: String) -> void:
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(contenido)
	archivo.close()


func _limpiar(ruta: String) -> void:
	for archivo: String in [ruta, ruta + ".bak", ruta + ".tmp", Guardado.ruta_respaldo(ruta, 1), Guardado.ruta_respaldo(ruta, 2)]:
		DirAccess.remove_absolute(archivo)


## v2 → v3: nada se pierde (comparación profunda), las claves nuevas valen lo de por defecto, se crea guardado.v2.bak al
## escribir (sin pisar uno anterior) y la partida en curso se puede continuar (misma sala, vida, exploits; arma común).
func test_migracion_v2_a_v3_sin_perder_nada(arbol: SceneTree) -> String:
	_limpiar(RUTA)
	var original: String = JSON.stringify(muestra_v2())
	_escribir_texto(RUTA, original)
	var leido: Dictionary = Guardado.leer(RUTA)
	var fallo: String = contiene(JSON.parse_string(original), leido)
	if fallo == "" and int(leido["version"]) != 3:
		fallo = "La versión migrada no es la 3"
	var partida: Dictionary = leido["partida"] if leido["partida"] is Dictionary else {}
	if fallo == "" and (partida.get("modo") != "historia" or partida.get("arma_rareza") != "comun" or partida.get("arma_modulos") != [] or partida.get("arma_legendario") != ""
			or partida.get("consumible") != "" or partida.get("consumible_cargas") != 0 or partida.get("comerciante") != {} or partida.get("reforjas") != 0):
		fallo = "Claves nuevas de la partida sin su valor por defecto"
	if fallo == "" and (leido["historia"]["skins"] != [] or leido["historia"]["skin"] != {} or leido["historia"]["personajes"] != [] or leido["historia"]["armeria_vista"] != []
			or leido["meta"]["records_arcade"] != {"infinito": [], "sprint": []}):
		fallo = "Claves nuevas de historia o meta sin su valor por defecto"
	# Escribir el migrado deja la copia del original; un segundo escrito no la pisa.
	if fallo == "" and (Guardado.escribir(leido, RUTA) != OK or FileAccess.get_file_as_string(Guardado.ruta_respaldo(RUTA, 2)) != original):
		fallo = "No dejó guardado.v2.bak con el original al escribir el migrado"
	if fallo == "":
		var otra: Dictionary = leido.duplicate(true)
		otra["meta"]["datos"] = 999
		if Guardado.escribir(otra, RUTA) != OK or FileAccess.get_file_as_string(Guardado.ruta_respaldo(RUTA, 2)) != original:
			fallo = "Un segundo escrito pisó guardado.v2.bak"
	# Releer el v3 escrito conserva todo lo de la v2.
	if fallo == "":
		fallo = contiene(JSON.parse_string(original)["historia"], Guardado.leer(RUTA)["historia"], "historia")
	_limpiar(RUTA)
	if fallo != "":
		return fallo
	return _continuar_migrada(arbol, partida)


## Continuar la partida migrada: misma sala (nodo), vida, exploits y arma común sin módulos.
func _continuar_migrada(arbol: SceneTree, partida: Dictionary) -> String:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(partida.duplicate(true))
	var sala: Sala = flujo.sala
	var fallo: String = ""
	if int(Juego.partida["zona"]) != 2 or int(Juego.partida["nodo"]) != 3 or flujo.nodo_actual().get("id", -1) != 3:
		fallo = "Continuar la migrada no volvió a su sala"
	elif not is_equal_approx(sala.jugador.salud.vida, 101.5) or sala.jugador.gestor.nivel(&"overclock") != 2:
		fallo = "Continuar la migrada cambió vida o exploits"
	elif sala.jugador.arma != &"martillo" or sala.jugador.firmware.rareza() != DatosRarezasArma.COMUN or not sala.jugador.firmware.modulos().is_empty():
		fallo = "El arma de la partida migrada no es el martillo común sin módulos"
	flujo.free()
	return fallo


## v1 → v2 → v3 encadenada: nada de la v1 se pierde y queda guardado.v1.bak al escribir.
func test_migracion_v1_encadenada_a_v3(_arbol: SceneTree) -> String:
	_limpiar(RUTA)
	var v1: Dictionary = {
		"version": 1,
		"meta": {"datos": 55, "nodos": {"ataque_dano": 1}, "partidas": 3, "victorias": 1, "finales": ["b"], "sobrecarga": false},
		"historia": {"dialogos_vistos": {"eco": 1}, "bit_en_hub": false, "intro_vista": true},
		"ajustes": Guardado.nuevo()["ajustes"],
		"partida": {"clase": "script_kiddie", "semilla": "77", "vida": 60, "nivel": 2, "xp": 3, "bits": 9, "datos": 4,
			"zona": 1, "sala": 2, "exploits": {"overclock": 1}, "artefactos": [], "decisiones": {}, "rama": 0},
	}
	var original: String = JSON.stringify(v1)
	_escribir_texto(RUTA, original)
	var leido: Dictionary = Guardado.leer(RUTA)
	var fallo: String = contiene(JSON.parse_string(original), leido)
	if fallo == "" and (int(leido["version"]) != Guardado.VERSION or leido["partida"]["arma_rareza"] != "comun" or not leido["historia"].has("armeria_vista")):
		fallo = "La v1 no llegó a la v3 con sus claves nuevas"
	if fallo == "" and (Guardado.escribir(leido, RUTA) != OK or FileAccess.get_file_as_string(Guardado.ruta_respaldo(RUTA, 1)) != original):
		fallo = "No dejó guardado.v1.bak"
	_limpiar(RUTA)
	return fallo


## Un guardado.v2.bak que ya existía (de otra migración) no se pisa.
func test_respaldo_por_version_no_se_pisa(_arbol: SceneTree) -> String:
	_limpiar(RUTA)
	_escribir_texto(Guardado.ruta_respaldo(RUTA, 2), "copia previa")
	_escribir_texto(RUTA, JSON.stringify(muestra_v2()))
	var leido: Dictionary = Guardado.leer(RUTA)
	var correcto: bool = Guardado.escribir(leido, RUTA) == OK and FileAccess.get_file_as_string(Guardado.ruta_respaldo(RUTA, 2)) == "copia previa"
	correcto = correcto and int(Guardado.leer(RUTA)["version"]) == Guardado.VERSION
	_limpiar(RUTA)
	return "" if correcto else "Pisó un guardado.v2.bak previo"


## Una v2 que no se puede migrar (partida con clase desconocida) no se escribe encima: el original queda intacto.
func test_migracion_fallida_no_escribe(_arbol: SceneTree) -> String:
	_limpiar(RUTA)
	var mala: Dictionary = muestra_v2()
	mala["partida"]["clase"] = "no_existe"
	var original: String = JSON.stringify(mala)
	_escribir_texto(RUTA, original)
	var leido: Dictionary = Guardado.leer(RUTA)
	var correcto: bool = leido["partida"] == null and Guardado.escribir(Guardado.nuevo(), RUTA) == ERR_UNAVAILABLE
	correcto = correcto and FileAccess.get_file_as_string(RUTA) == original and FileAccess.get_file_as_string(Guardado.ruta_respaldo(RUTA, 2)) == original
	_limpiar(RUTA)
	# Sin el archivo antiguo ya se puede escribir.
	correcto = correcto and Guardado.escribir(Guardado.nuevo(), RUTA) == OK
	_limpiar(RUTA)
	return "" if correcto else "Una migración fallida escribió encima del original"


## Guardado de la versión 4 (futura): no se toca ni se pisa; se avisa y se arranca sin borrar.
func test_version_futura_cuatro(_arbol: SceneTree) -> String:
	_limpiar(RUTA)
	var futura: Dictionary = muestra_v2()
	futura["version"] = Guardado.VERSION + 1
	var original: String = JSON.stringify(futura)
	_escribir_texto(RUTA, original)
	Guardado.version_futura = false
	var leido: Dictionary = Guardado.leer(RUTA)
	var correcto: bool = Guardado.version_futura and leido["partida"] == null and int(leido["meta"]["datos"]) == 0
	correcto = correcto and Guardado.escribir(leido, RUTA) == ERR_UNAVAILABLE and FileAccess.get_file_as_string(RUTA) == original
	Guardado.version_futura = false
	_limpiar(RUTA)
	return "" if correcto else "Un guardado v4 se tocó o se pisó"
