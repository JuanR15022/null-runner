extends RefCounted

## Contratos (GDD §14.5): los 10, hasta 3 a la vez, cada uno aplica su regla y su bonus de datos;
## ganar con 3 da créditos especiales.

func _flujo(arbol: SceneTree, contratos: Array, tipo: StringName = &"combate") -> Partida:
	var flujo: Partida = EscenarioExploracion.flujo_en(arbol, tipo, Callable(), &"rompehielos", {"contratos": contratos})
	return flujo


func test_son_diez_y_como_mucho_tres(_arbol: SceneTree) -> String:
	if DatosContratos.CONTRATOS.size() != 10:
		return "Deben ser 10 contratos"
	var historia: Dictionary = {}
	var seleccion: Array = []
	var aceptados: int = 0
	for id: StringName in Contratos.disponibles(historia):
		aceptados += int(Contratos.alternar(seleccion, id, historia))
	var correcto: bool = aceptados == DatosContratos.MAXIMO and seleccion.size() == DatosContratos.MAXIMO
	correcto = correcto and Contratos.alternar(seleccion, StringName(seleccion[0]), historia) and seleccion.size() == 2
	correcto = correcto and not Contratos.alternar(seleccion, DatosContratos.POR_SERIE, historia)
	Contratos.desbloquear(historia, DatosContratos.POR_SERIE)
	correcto = correcto and Contratos.alternar(seleccion, DatosContratos.POR_SERIE, historia)
	for id: StringName in DatosContratos.CONTRATOS:
		var bonus: float = float(DatosContratos.CONTRATOS[id]["bonus"])
		correcto = correcto and bonus >= 0.15 and bonus <= 0.30
	return "" if correcto else "Tope de 3, bloqueados y bonus del 15–30 %"


func test_la_partida_solo_acepta_tres_desbloqueados(arbol: SceneTree) -> String:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.historia = {}
	flujo.contratos_elegidos = ["veloces", "reloj", "niebla", "ciegos", "furia"]
	arbol.root.add_child(flujo)
	flujo.empezar(&"rootkit", 55, false)
	var contratos: Array = Juego.partida["contratos"]
	var correcto: bool = contratos == ["veloces", "niebla", "ciegos"]
	flujo.free()
	return "" if correcto else "Contratos de la partida: %s" % str(contratos)


func test_cada_contrato_aplica_su_regla(arbol: SceneTree) -> String:
	# Enemigos veloces.
	var flujo: Partida = _flujo(arbol, ["veloces"])
	var veloces: bool = is_equal_approx(Contratos.velocidad_enemigos(), DatosContratos.VELOCIDAD_ENEMIGOS)
	flujo.free()
	# Una sola vida: ni segunda vida ni reinicio.
	flujo = _flujo(arbol, ["una_vida"])
	flujo.sala.jugador.gestor.aplicar(&"segunda_vida")
	Juego.partida["meta_nodos"]["defensa_reinicio"] = 1
	var una_vida: bool = flujo.sala.jugador.mejoras.revivir() == 0.0
	flujo.free()
	# Niebla: el mapa no se revela ni con antena.
	flujo = _flujo(arbol, ["niebla"])
	Juego.partida["artefactos"].append(&"antena")
	var niebla: bool = not Exploracion.revelado()
	flujo.free()
	# Exploits ocultos.
	flujo = _flujo(arbol, ["ciegos"])
	var ciegos: bool = Contratos.ciegos()
	flujo.free()
	# Inflación: +50 % en la tienda.
	flujo = _flujo(arbol, ["inflacion"])
	var tienda: Tienda = Tienda.new()
	tienda.articulos[&"curar"] = &"curar"
	var inflacion: bool = tienda.precio(&"curar") == roundi(DatosZonas.PRECIOS[&"curar"] * DatosContratos.INFLACION)
	flujo.free()
	# Frágil: −40 % de vida máxima.
	flujo = _flujo(arbol, ["fragil"])
	var fragil: bool = is_equal_approx(flujo.sala.jugador.salud.maxima(), DatosClases.CLASES[&"rompehielos"]["vida"] * (1.0 + DatosContratos.FRAGIL_VIDA))
	flujo.free()
	# Reloj: pasados 30 minutos se pierde.
	flujo = _flujo(arbol, ["reloj"])
	var resultado: Array = []
	flujo.terminada.connect(func(victoria: bool, _resumen: Dictionary) -> void: resultado.append(victoria))
	Juego.partida["tiempo"] = DatosContratos.RELOJ_LIMITE + 1.0
	await arbol.physics_frame
	await arbol.physics_frame
	var reloj: bool = resultado == [false] and flujo.acabada
	flujo.free()
	if not (veloces and una_vida and niebla and ciegos and inflacion and fragil and reloj):
		return "veloces=%s una_vida=%s niebla=%s ciegos=%s inflacion=%s fragil=%s reloj=%s" % [veloces, una_vida, niebla, ciegos, inflacion, fragil, reloj]
	return ""


func test_sin_tiendas_elites_dobles_y_furia(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol, ["sin_tiendas"], &"tienda")
	if flujo == null:
		return "No se encontró una tienda"
	await arbol.physics_frame
	await arbol.physics_frame
	var sin_tiendas: bool = not flujo.en_tienda and flujo.tienda.articulos.is_empty()
	flujo.free()
	flujo = _flujo(arbol, ["elites_dobles"], &"elite")
	var elites: bool = flujo.sala._forzar_elites == DatosContratos.ELITES_EXTRA
	flujo.free()
	# Furia: el jefe entra en furia bajo el 15 % (más rápido y más daño).
	Juego.iniciar_partida(&"rompehielos", 9)
	Juego.partida["contratos"] = ["furia"]
	var mundo: Node2D = load("res://tests/escenario_mejoras.gd").new()
	mundo.iniciar(arbol)
	Juego.partida["contratos"] = ["furia"]
	var jefe: Jefe = load(DatosJefes.GUIONES[&"cerbero"]).new()
	jefe.objetivo = mundo.jugador
	jefe.position = Vector2(80, 0)
	mundo.add_child(jefe)
	jefe.presentacion = 0.0
	jefe.salud.invulnerable = false
	jefe.fase = DatosJefes.UMBRALES.size() + 1
	var ritmo: float = jefe.ritmo()
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(jefe.salud.vida - jefe.salud.maxima() * 0.1))
	# Revisión 8Q (P2-5): en furia el ritmo (factor de la pausa entre patrones) baja: el jefe va más rápido.
	var furia: bool = jefe.furia and jefe.ritmo() < ritmo and jefe.golpe_patron(10.0).dano > 10.0 * jefe.escala_dano
	mundo.free()
	return "" if sin_tiendas and elites and furia else "sin_tiendas=%s elites=%s furia=%s" % [sin_tiendas, elites, furia]


func test_bonus_de_datos_y_creditos_con_tres(arbol: SceneTree) -> String:
	var flujo: Partida = _flujo(arbol, ["veloces", "niebla", "fragil"])
	for id: StringName in DatosLogros.LOGROS:
		flujo.historia.get_or_add("logros", []).append(String(id))
	var meta: Dictionary = Juego.meta.duplicate(true)
	Juego.partida["datos"] = 100
	var resumenes: Array[Dictionary] = []
	flujo.terminada.connect(func(_victoria: bool, resumen: Dictionary) -> void: resumenes.append(resumen))
	flujo._finalizar(true)
	var esperado: int = roundi(100 * (0.15 + 0.15 + 0.30))
	var correcto: bool = Juego.meta["datos"] == int(meta["datos"]) + 100 + esperado and int(resumenes[0]["bonus_contratos"]) == esperado
	correcto = correcto and resumenes[0]["tres_contratos"]
	Juego.meta = meta
	flujo.free()
	var claves: Array[String] = []
	for paso: Dictionary in GuionesCine.creditos(true):
		claves.append(String(paso.get("texto", "")))
	correcto = correcto and DatosDialogos.CREDITOS_CONTRATOS[0] in claves and not DatosDialogos.CREDITOS_CONTRATOS[0] in str(GuionesCine.creditos(false))
	return "" if correcto else "Bonus de contratos o créditos con tres"


## B-029 (punto 6): el contrato Reloj deja terminar una partida ganada larga (25–40 min a 0,7) y su texto dice el límite.
func test_reloj_cabe_una_partida_ganada(_arbol: SceneTree) -> String:
	if DatosContratos.RELOJ_LIMITE < DatosBalance.PARTIDA_GANADA.y:
		return "El Reloj (%d min) corta partidas ganadas normales (hasta %d min)" % [roundi(DatosContratos.RELOJ_LIMITE / 60.0), roundi(DatosBalance.PARTIDA_GANADA.y / 60.0)]
	var minutos: String = str(roundi(DatosContratos.RELOJ_LIMITE / 60.0))
	return "" if Descripciones.texto("DESC_CONTRATO_RELOJ").contains(minutos) else "El texto del Reloj no dice %s minutos" % minutos
