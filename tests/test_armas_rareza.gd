extends RefCounted

## V2-3: armas por rareza («firmware»): tirada de rareza por sector y suerte, cada módulo y cada legendario hacen su
## efecto, equipar y desmontar, continuar conserva arma, módulos y cargas, y todo es reproducible con la semilla.

const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")
const RUTA: String = "res://logs/test_armas_rareza.tmp"
const TIRADAS: int = 10000
## Margen (puntos porcentuales) de cada rareza en 10.000 tiradas.
const MARGEN: float = 2.0


func _escena(arbol: SceneTree, arma: StringName = &"hacha") -> Node2D:
	var escena: Node2D = ESCENARIO.new()
	escena.iniciar(arbol, arma)
	escena.jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	return escena


## Pone el arma con esos módulos/legendario tal cual (sin la regla de módulos por rareza: para probar en aislamiento).
func _equipar(jugador: Jugador, modulos: Array, legendario: String = "", rareza: String = "comun") -> void:
	jugador.firmware.equipar({"base": String(jugador.arma), "rareza": rareza})
	jugador.firmware.arma["modulos"] = modulos.duplicate()
	jugador.firmware.arma["legendario"] = legendario
	jugador.firmware._actualizar_polaridad()


func _contar(rareza_por_tirada: Callable) -> Dictionary:
	var cuenta: Dictionary = {}
	for _i: int in range(TIRADAS):
		var rareza: StringName = rareza_por_tirada.call()
		cuenta[rareza] = int(cuenta.get(rareza, 0)) + 1
	return cuenta


func test_tirada_por_sector_y_suerte(_arbol: SceneTree) -> String:
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	for zona: int in range(1, 4):
		for suerte: float in [0.0, 2.0]:
			azar.seed = zona * 101 + int(suerte)
			var esperados: Array[float] = DatosRarezasArma.pesos(zona, suerte)
			var cuenta: Dictionary = _contar(func() -> StringName: return DatosRarezasArma.tirar(zona, suerte, azar))
			for i: int in range(DatosRarezasArma.ORDEN.size()):
				var real: float = 100.0 * int(cuenta.get(DatosRarezasArma.ORDEN[i], 0)) / TIRADAS
				if absf(real - esperados[i]) > MARGEN:
					return "Sector %d, suerte %d: %s salió %.1f %% (esperado %.1f %%)" % [zona, suerte, DatosRarezasArma.ORDEN[i], real, esperados[i]]
	# La tabla pedida: sector 1 62/28/9/1, sector 2 45/35/16/4, sector 3 30/38/24/8; la suerte baja la común.
	if DatosRarezasArma.pesos(1) != [62.0, 28.0, 9.0, 1.0] or DatosRarezasArma.pesos(3) != [30.0, 38.0, 24.0, 8.0]:
		return "La tabla de rarezas por sector no es la del pedido"
	if DatosRarezasArma.pesos(1, 2.0)[0] >= 62.0 or DatosRarezasArma.pesos(1, 2.0)[3] <= 1.0:
		return "La suerte no sube las rarezas"
	return ""


## Fuentes: el jefe nunca da común; tienda, tesoro y sala oculta no dan legendaria; la élite da legendaria al menos al 3 %.
func test_rareza_por_fuente(_arbol: SceneTree) -> String:
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = 77
	# V2.2: el jefe da épica o legendaria (legendaria al 15 %; DatosRarezasArma.FUENTES).
	var jefe: Dictionary = _contar(func() -> StringName: return DatosRarezasArma.rareza_fuente(&"jefe", 1, 0.0, azar))
	if jefe.has(DatosRarezasArma.COMUN) or jefe.has(DatosRarezasArma.RARA) or absf(100.0 * int(jefe.get(DatosRarezasArma.LEGENDARIA, 0)) / TIRADAS - 15.0) > MARGEN:
		return "El jefe debe dar épica o mejor y legendaria al 15 %%: %s" % str(jefe)
	var tienda: Dictionary = _contar(func() -> StringName: return DatosRarezasArma.rareza_fuente(&"tienda", 3, 0.0, azar))
	if tienda.has(DatosRarezasArma.LEGENDARIA):
		return "La tienda no vende legendarias"
	var elite: Dictionary = _contar(func() -> StringName: return DatosRarezasArma.rareza_fuente(&"elite", 1, 0.0, azar))
	if absf(100.0 * int(elite.get(DatosRarezasArma.LEGENDARIA, 0)) / TIRADAS - 3.0) > MARGEN:
		return "La élite da legendaria al 3 %% en el sector 1: %s" % str(elite)
	var comerciante: Dictionary = _contar(func() -> StringName: return DatosRarezasArma.rareza_fuente(&"comerciante", 1, 0.0, azar))
	if comerciante.has(DatosRarezasArma.COMUN) or comerciante.has(DatosRarezasArma.LEGENDARIA):
		return "El comerciante sube un escalón (sin comunes) y su legendaria va aparte"
	return ""


func test_armas_creadas_validas_y_reproducibles(_arbol: SceneTree) -> String:
	for clase: StringName in DatosClases.ORDEN:
		for rareza: StringName in DatosRarezasArma.ORDEN:
			var a: RandomNumberGenerator = RandomNumberGenerator.new()
			var b: RandomNumberGenerator = RandomNumberGenerator.new()
			a.seed = 9
			b.seed = 9
			var arma: Dictionary = DatosRarezasArma.crear(clase, rareza, a)
			if arma != DatosRarezasArma.crear(clase, rareza, b):
				return "Crear un arma con la misma semilla no da la misma"
			if not StringName(arma["base"]) in DatosArmas.POR_CLASE[clase]["armas"] or arma["modulos"].size() != DatosRarezasArma.modulos_de(rareza):
				return "Arma inválida: %s" % str(arma)
			if (rareza == DatosRarezasArma.LEGENDARIA) != (arma["legendario"] != ""):
				return "Solo la legendaria lleva efecto legendario"
			if DatosRarezasArma.normalizar(clase, arma) != arma:
				return "Normalizar cambia un arma válida"
	return ""


# --- Cada módulo hace su efecto ---

func test_modulo_eco_carga_y_sobretension(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol)
	var jugador: Jugador = escena.jugador
	var blanco: Enemigo = escena.blanco(Vector2(18, 0))
	await escena.esperar(arbol, 1)
	_equipar(jugador, ["eco"])
	for _i: int in range(DatosRarezasArma.ECO_CADA):
		jugador.atacar_una_vez()
	var antes: float = escena.perdido(blanco)
	jugador.firmware.avanzar(DatosRarezasArma.ECO_RETARDO + 0.01)
	var eco: float = escena.perdido(blanco) - antes
	var golpe: float = antes / DatosRarezasArma.ECO_CADA
	if not is_equal_approx(eco, golpe * DatosRarezasArma.ECO_FACTOR):
		escena.free()
		return "Eco: el 4.º ataque debía repetirse al 60 %% (%.2f de %.2f)" % [eco, golpe]
	_equipar(jugador, ["carga"])
	var danos: Array[float] = []
	for _i: int in range(DatosRarezasArma.CARGA_CADA):
		var previo: float = escena.perdido(blanco)
		jugador.atacar_una_vez()
		danos.append(escena.perdido(blanco) - previo)
	if not is_equal_approx(danos[-1], danos[0] * DatosRarezasArma.CARGA_FACTOR):
		escena.free()
		return "Carga: el 6.º ataque debía hacer ×2,2 (%s)" % str(danos)
	_equipar(jugador, ["sobretension"])
	danos.clear()
	for _i: int in range(roundi(DatosRarezasArma.SOBRETENSION_MAXIMO / DatosRarezasArma.SOBRETENSION_PASO) + 2):
		var previo: float = escena.perdido(blanco)
		jugador.atacar_una_vez()
		danos.append(escena.perdido(blanco) - previo)
	escena.free()
	if not (danos[1] > danos[0] and is_equal_approx(danos[-1], danos[0] * (1.0 + DatosRarezasArma.SOBRETENSION_MAXIMO))):
		return "Sobretensión: sube por golpe al mismo blanco hasta su tope (%s)" % str(danos)
	return ""


func test_modulo_fragmentacion_minero_e_iman(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol)
	var jugador: Jugador = escena.jugador
	_equipar(jugador, ["fragmentacion", "minero"])
	var debil: Enemigo = escena.blanco(Vector2(18, 0), 5.0)
	await escena.esperar(arbol, 1)
	var bits: int = int(Juego.partida["bits"])
	jugador.atacar_una_vez()
	await escena.esperar(arbol, 1)
	var esquirlas: int = escena.hijos(Proyectil).size()
	if is_instance_valid(debil) and debil.salud.vida > 0.0:
		escena.free()
		return "No murió el blanco débil"
	if esquirlas != DatosRarezasArma.FRAGMENTOS or int(Juego.partida["bits"]) != bits + DatosRarezasArma.MINERO_BITS:
		escena.free()
		return "Fragmentación (%d esquirlas) o minero (+1 bit) no hicieron su efecto" % esquirlas
	escena.free()
	escena = _escena(arbol)
	jugador = escena.jugador
	_equipar(jugador, ["iman"])
	escena.blanco(Vector2(18, 0))
	var lejano: Enemigo = escena.blanco(Vector2(18, 50))
	await escena.esperar(arbol, 1)
	var distancia: float = lejano.global_position.distance_to(Vector2(18, 0) + escena.global_position)
	jugador.atacar_una_vez()
	var despues: float = lejano.global_position.distance_to(Vector2(18, 0) + escena.global_position)
	escena.free()
	return "" if despues < distancia - 10.0 else "Imán: el vecino debía acercarse al impacto (%.1f → %.1f)" % [distancia, despues]


func test_modulo_desfase_centinela_parasito_y_polaridad(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol)
	var jugador: Jugador = escena.jugador
	var blindado: Enemigo = escena.blanco(Vector2(18, 0))
	blindado.salud.estadisticas.modificar(&"prueba", &"armadura", 0.5)
	await escena.esperar(arbol, 1)
	_equipar(jugador, ["desfase"])
	var cadencia: float = jugador.estadisticas.obtener(&"cadencia")
	jugador.firmware.al_dash()
	if not is_equal_approx(jugador.estadisticas.obtener(&"cadencia"), cadencia * (1.0 + DatosRarezasArma.DESFASE_CADENCIA)):
		escena.free()
		return "Desfase: los ataques tras el dash deben salir un 30 % más rápido"
	var previo: float = escena.perdido(blindado)
	jugador.atacar_una_vez()
	var con_desfase: float = escena.perdido(blindado) - previo
	for _i: int in range(DatosRarezasArma.DESFASE_ATAQUES):
		jugador.atacar_una_vez()
	previo = escena.perdido(blindado)
	jugador.atacar_una_vez()
	var sin_desfase: float = escena.perdido(blindado) - previo
	if not is_equal_approx(con_desfase, sin_desfase * 2.0) or jugador.firmware.desfase_activo():
		escena.free()
		return "Desfase: debía ignorar la armadura 3 ataques (%.1f / %.1f)" % [con_desfase, sin_desfase]
	_equipar(jugador, ["centinela"])
	var alcance: float = jugador.estadisticas.obtener(&"alcance")
	jugador.firmware.avanzar(DatosRarezasArma.CENTINELA_QUIETO + 0.1)
	if not jugador.firmware.centinela_activo or not is_equal_approx(jugador.estadisticas.obtener(&"alcance"), alcance * (1.0 + DatosRarezasArma.CENTINELA_ALCANCE)) \
			or not is_equal_approx(jugador.firmware.factor_golpe(), 1.0 + DatosRarezasArma.CENTINELA_DANO):
		escena.free()
		return "Centinela: quieto 0,8 s debía dar más daño y alcance"
	jugador.control.movimiento = Vector2.RIGHT
	jugador.firmware.avanzar(0.05)
	jugador.control.movimiento = Vector2.ZERO
	if jugador.firmware.centinela_activo:
		escena.free()
		return "Centinela: al moverse se pierde"
	_equipar(jugador, ["parasito"])
	jugador.salud.vida = jugador.salud.maxima() * 0.5
	var vida: float = jugador.salud.vida
	for _i: int in range(DatosRarezasArma.PARASITO_GOLPES):
		jugador.atacar_una_vez()
	if not is_equal_approx(jugador.salud.vida, vida + jugador.salud.maxima() * DatosRarezasArma.PARASITO_CURA):
		escena.free()
		return "Parásito: cada 10 golpes cura el 2 %% (%.1f → %.1f)" % [vida, jugador.salud.vida]
	_equipar(jugador, ["polaridad"])
	if not jugador.gestor.etiquetas().has(&"FUEGO"):
		escena.free()
		return "Polaridad: empieza contando como FUEGO"
	jugador.firmware.avanzar(DatosRarezasArma.POLARIDAD_PERIODO)
	var hielo: bool = jugador.gestor.etiquetas().has(&"HIELO") and not jugador.gestor.etiquetas().has(&"FUEGO")
	for _i: int in range(40):
		jugador.atacar_una_vez()
	var aplico: bool = blindado.salud.estados.tiene(&"lag")
	escena.free()
	return "" if hielo and aplico else "Polaridad: debía pasar a HIELO y aplicar Lag"


# --- Cada legendario hace su efecto ---

func test_legendarios_segfault_ttl_y_dia_cero(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol)
	var jugador: Jugador = escena.jugador
	var blanco: Enemigo = escena.blanco(Vector2(18, 0))
	await escena.esperar(arbol, 1)
	_equipar(jugador, [], "segfault", "legendaria")
	jugador.estadisticas.quitar(&"prueba")
	jugador.estadisticas.modificar(&"prueba", &"critico", 1.0)
	jugador.atacar_una_vez()
	var tras_golpe: float = escena.perdido(blanco)
	jugador.firmware.avanzar(1.0)
	if jugador.firmware.grietas.size() != 1 or escena.perdido(blanco) <= tras_golpe:
		escena.free()
		return "Segfault: un crítico debía abrir una grieta que daña"
	jugador.estadisticas.quitar(&"prueba")
	jugador.estadisticas.modificar(&"prueba", &"critico", -1.0)
	_equipar(jugador, [], "ttl", "legendaria")
	jugador.firmware.grietas.clear()
	var previo: float = escena.perdido(blanco)
	jugador.atacar_una_vez()
	var golpe: float = escena.perdido(blanco) - previo
	jugador.firmware.avanzar(DatosRarezasArma.TTL_RETARDO + 0.01)
	var marca: float = escena.perdido(blanco) - previo - golpe
	if not is_equal_approx(marca, golpe * DatosRarezasArma.TTL_FACTOR):
		escena.free()
		return "TTL: la marca debía estallar por su fracción del golpe (%.2f de %.2f)" % [marca, golpe]
	_equipar(jugador, [], "dia_cero", "legendaria")
	var nuevo: Enemigo = escena.blanco(Vector2(18, 6))
	jugador.atacar_una_vez()
	var primero: float = escena.perdido(nuevo)
	var corrupto: bool = nuevo.salud.estados.tiene(&"corrupto")
	jugador.atacar_una_vez()
	var segundo: float = escena.perdido(nuevo) - primero
	# Primero crítico (×1,75); el segundo es normal aunque ya lleve Corrupto (×1,2).
	var critico: bool = corrupto and is_equal_approx(primero / segundo, DatosCombate.ESTADISTICAS[&"critico_dano"] / DatosCombate.CORRUPTO_FACTOR)
	escena.free()
	return "" if critico else "Día cero: el primer golpe a cada enemigo es crítico y aplica Corrupto"


func test_legendarios_fork_kernel_y_desbordamiento(arbol: SceneTree) -> String:
	var escena: Node2D = _escena(arbol)
	var jugador: Jugador = escena.jugador
	var detras: Enemigo = escena.blanco(Vector2(-18, 0))
	escena.blanco(Vector2(18, 0))
	await escena.esperar(arbol, 1)
	_equipar(jugador, [], "fork_fantasma", "legendaria")
	jugador.frente = Vector2.RIGHT
	jugador.atacar_una_vez()
	if escena.perdido(detras) <= 0.0:
		escena.free()
		return "Fork fantasma: el doble en espejo debía golpear detrás"
	_equipar(jugador, [], "kernel_panic", "legendaria")
	for _i: int in range(DatosRarezasArma.PANICO_BAJAS):
		jugador.firmware.al_matar(null)
	jugador.atacar_una_vez()
	if not detras.salud.estados.congelado():
		escena.free()
		return "Kernel panic: a las 20 bajas el siguiente ataque congela a todos"
	escena.free()
	escena = _escena(arbol)
	jugador = escena.jugador
	_equipar(jugador, [], "desbordamiento", "legendaria")
	escena.blanco(Vector2(18, 0), 3.0)
	var vecino: Enemigo = escena.blanco(Vector2(80, 0))
	await escena.esperar(arbol, 1)
	jugador.atacar_una_vez()
	var salto: float = escena.perdido(vecino)
	escena.free()
	return "" if salto > 0.0 else "Desbordamiento: el daño sobrante debía saltar al más cercano"


# --- Equipar, desmontar, continuar ---

func _flujo(arbol: SceneTree, partida: Dictionary = {}) -> Partida:
	if partida.is_empty():
		Juego.iniciar_partida(&"rompehielos", 31337)
		Juego.partida["sala"] = 1
		Juego.partida["nodo"] = 1
		partida = Juego.partida
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	arbol.root.add_child(flujo)
	flujo.continuar(partida)
	return flujo


## V2.2: recoger un arma la pone en la mano y la que llevabas pasa a la segunda ranura (sin perder bits ni el arma);
## el bot desmonta las que no le mejoran.
func test_equipar_desmontar_y_dejar(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol)
	var jugador: Jugador = flujo.sala.jugador
	var epica: Dictionary = {"base": "martillo", "rareza": "epica", "modulos": ["eco", "iman"], "legendario": ""}
	var objeto: Interactuable = flujo.armeria.dejar_en_suelo(epica, jugador.global_position)
	if objeto.tipo != &"arma" or Juego.partida["armas_sala"].size() != 1:
		flujo.free()
		return "El arma no quedó en el suelo ni apuntada"
	var antes: Dictionary = DatosRarezasArma.equipada(Juego.partida)
	var bits: int = int(Juego.partida["bits"])
	flujo.exploracion.interactuar(objeto)
	var correcto: bool = objeto.usado and jugador.arma == &"martillo" and Juego.partida["arma_rareza"] == "epica"
	correcto = correcto and Juego.partida["arma_modulos"] == ["eco", "iman"] and int(Juego.partida["bits"]) == bits and Juego.partida["arma_2"] == antes
	correcto = correcto and jugador.firmware.tiene(&"eco") and is_equal_approx(jugador.firmware.factor_golpe(), 1.12)
	correcto = correcto and "martillo" in flujo.historia.get("armeria_vista", []) and "iman" in flujo.historia.get("armeria_vista", [])
	# Una común peor que las dos que lleva: el bot la desmonta (+6 bits) y se queda con las suyas.
	flujo.bot = true
	var comun: Interactuable = flujo.armeria.dejar_en_suelo({"base": "hacha", "rareza": "comun", "modulos": [], "legendario": ""}, jugador.global_position)
	bits = int(Juego.partida["bits"])
	flujo.exploracion.interactuar(comun)
	correcto = correcto and comun.usado and int(Juego.partida["bits"]) == bits + DatosRarezasArma.bits_desmontar(&"comun") and jugador.arma == &"martillo"
	flujo.free()
	return "" if correcto else "Recoger (a la mano y la otra a la segunda ranura) o desmontar (bot) no hicieron lo suyo"


func test_continuar_conserva_arma_modulos_y_cargas(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"script_kiddie", 4040)
	Juego.partida.merge({"sala": 2, "nodo": 2, "arma": "escopeta", "arma_rareza": "legendaria", "arma_modulos": ["centinela"],
		"arma_legendario": "ttl", "consumible": "humo", "consumible_cargas": 2}, true)
	var flujo: Partida = _flujo(arbol, Juego.partida)
	flujo.armeria.dejar_en_suelo({"base": "laser", "rareza": "rara", "modulos": ["eco"], "legendario": ""}, flujo.sala.jugador.global_position)
	var datos: Dictionary = Guardado.nuevo()
	datos["partida"] = flujo.foto_sala()
	flujo.free()
	if Guardado.escribir(datos, RUTA) != OK:
		return "No se pudo escribir"
	var leida: Dictionary = Guardado.leer(RUTA)["partida"]
	DirAccess.remove_absolute(RUTA)
	flujo = _flujo(arbol, leida)
	var jugador: Jugador = flujo.sala.jugador
	var correcto: bool = jugador.arma == &"escopeta" and jugador.firmware.rareza() == DatosRarezasArma.LEGENDARIA and jugador.firmware.tiene(&"centinela") and jugador.firmware.tiene(&"ttl")
	correcto = correcto and Consumibles.actual() == &"humo" and int(Juego.partida["consumible_cargas"]) == 2
	var en_suelo: Array = []
	for objeto: Interactuable in flujo.sala.interactuables:
		if objeto.tipo == &"arma" and not objeto.usado:
			en_suelo.append(objeto.datos["arma"]["base"])
	correcto = correcto and en_suelo == ["laser"]
	var armas_texto: String = str(jugador.firmware.arma)
	flujo.free()
	return "" if correcto else "Continuar no conservó el arma, sus módulos, las cargas o el arma del suelo (%s, %s, %s)" % [armas_texto, Consumibles.actual(), str(en_suelo)]


func test_soltar_reproducible_con_la_semilla(arbol: SceneTree) -> String:
	var armas: Array[Dictionary] = []
	for _vez: int in range(2):
		var flujo: Partida = _flujo(arbol)
		armas.append(flujo.armeria.soltar(&"jefe"))
		flujo.free()
	return "" if armas[0] == armas[1] and not armas[0].is_empty() else "La misma semilla debía soltar la misma arma"
