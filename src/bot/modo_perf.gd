class_name ModoPerf
extends Node

## Medición de rendimiento (`-- --perf`, fase 4): una partida con el bot (inmortal, a velocidad real) durante
## DatosArte.PERF_SEGUNDOS y un informe en logs/perf.json con fps medio, fps del 1 % peor, tiempo de fotograma máximo,
## nodos y luces. `--oclusores` enciende los LightOccluder2D de las paredes para comparar su coste.
## En headless dura DatosArte.PERF_SEGUNDOS_HEADLESS (solo comprueba que arranca y sale sin error).
## Opciones: `--segundos=N`, `--informe=ruta.json`, `--oclusores`, `--ventana=1920x1080`.
##
## Modo de capturas (fase 4B): `--capturas=carpeta --cada=N` guarda la pantalla cada N s (desde 0,05 s para ráfagas) y
## `--escena=` monta directamente lo que se quiere ver (DatosArte.ESCENAS_CAPTURA): menu, hub, sala, jefe, mapa, exploit,
## tienda, dialogo, pausa, muerte, arbol, archivo, selector, cinematica_intro, final_a y final_b. Con `--zona=1..3`,
## `--clase=`, `--arma=` y `--jefe=` (cerbero, archivista, arconte: elige su zona). En sala y jefe juega el bot; las
## pantallas de menú se montan sobre PantallaPrincipal (sin guardar nada). `--idioma=en` lo aplica Ajustes.
## Los fotogramas de carga de sala (tapados por el fundido) se cuentan aparte en "carga_max_ms".
## V2.2 (rendimiento): `--preset=bajo|medio|alto|ultra`, `--escala=0.5..1` y `--ajuste=clave:valor` (en memoria, no se guardan); en el informe
## medias de proceso/física, draw calls, objetos y primitivas dibujados, nodos y luces encendidas, la GPU y el preset.

var argumentos: PackedStringArray
var ruta: String = DatosArte.PERF_RUTA
var _flujo: Partida
var _hud: Hud
var _tiempos: PackedFloat32Array = []
var _anterior: int = 0
var _duracion: float = DatosArte.PERF_SEGUNDOS
var _transcurrido: float = 0.0
var _nodos_max: int = 0
var _luces_max: int = 0
var _encendidas_max: int = 0
var _hecho: bool = false
## `--capturas=carpeta` guarda una imagen de la pantalla cada `--cada=N` segundos (para que el arquitecto vea el juego real).
var _capturas: String = ""
var _cada: float = 3.0
var _proxima: float = 2.0
var _numero: int = 0
## Escena pedida (vacío = la partida de rendimiento de siempre) y sus opciones.
var escena: String = ""
var zona: int = 1
var clase: StringName = &""
var arma: StringName = &""
## V2-4: skin pedida con `--skin=` (id o "rotar").
var skin: String = ""
## V2-5: oleada forzada de la escena `arcade` (`--oleada=N`, p. ej. 30 para medir el Infinito avanzado).
var oleada: int = 1
## V2.1: `--puerta=N` encuadra la puerta N de la sala (el jugador se queda quieto a su lado) para revisar su sprite en las capturas.
var puerta_pedida: int = -1
## V2.1: `--casilla=X,Y` deja al jugador quieto en esa casilla (encuadre del hub: arcos, pasillos).
var casilla_pedida: Vector2i = Vector2i(-1, -1)
## Fotogramas tras entrar en una sala que no cuentan para el 1 % (carga tapada por el fundido) y el peor de ellos.
var _carga_pendiente: int = 0
var _carga_max: float = 0.0
## Escena montada (las pruebas lo consultan).
var montada: bool = false
## Al acabar cierra el juego (las pruebas lo apagan y lo liberan ellas).
var salir: bool = true
## Fase 6: los DatosArte.PERF_PEORES peores fotogramas con su instante y qué pasaba (sala, oleada, nodos creados).
var peores_fotogramas: Array[Dictionary] = []
var _tuberias: int = 0
var _nodos_previos: int = 0
var _sala: Sala
## V2.2: preset pedido con `--preset=` (vacío = el de los ajustes) y sumas de los fotogramas medidos.
var preset: String = ""
var _sumas: Dictionary[String, float] = {}
var _maximos: Dictionary[String, float] = {}
var _medidos: int = 0
## V2.2: tipos de los nodos creados en este fotograma y el anterior (en los peores fotogramas con tuberías nuevas dicen
## qué se dibujó por primera vez: lo que falta precalentar).
var _creados: PackedStringArray = []
var _creados_previos: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Arte.graficos():
		_duracion = DatosArte.PERF_SEGUNDOS_HEADLESS
	configurar(OS.has_feature("template"))
	Engine.time_scale = 1.0
	if Arte.graficos():
		if "--sin-hdr" in argumentos:
			get_viewport().use_hdr_2d = false
		if not "--sin-entorno" in argumentos:
			add_child(PantallaPrincipal.crear_entorno())
	Tema.aplicar()
	# Lo que el combate carga de forma perezosa se carga aquí (si no, el primer jefe o enemigo da un tirón de ~60 ms).
	Precalentar.recursos()
	if escena.is_empty():
		_flujo = _flujo_bot()
		_flujo.empezar(clase, 1, false)
	else:
		montar(escena)
	_anterior = Time.get_ticks_usec()
	get_tree().node_added.connect(_nodo_creado)
	# V2.2: tiempo de render medido por el motor (GPU y CPU de render), que no depende de la carga de la CPU del equipo.
	if Arte.graficos():
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


## Ruta del informe y opciones. En el .exe exportado (`plantilla`) la ruta por defecto va a user:// y `--informe=`
## la sigue pudiendo cambiar (B-026: antes se leía al revés y el .exe ignoraba --informe).
func configurar(plantilla: bool) -> void:
	if plantilla:
		ruta = "user://logs/perf.json"
	_leer_argumentos()


func _leer_argumentos() -> void:
	var segundos_pedidos: bool = false
	for argumento: String in argumentos:
		var valor: String = argumento.get_slice("=", 1) if argumento.contains("=") else ""
		if argumento.begins_with("--capturas="):
			_capturas = valor
			DirAccess.make_dir_recursive_absolute(_capturas)
		elif argumento.begins_with("--cada=") and valor.is_valid_float():
			_cada = maxf(DatosArte.CAPTURA_CADA_MIN, valor.to_float())
		elif argumento == "--oclusores":
			Luces.oclusores = true
			Ajustes.valores["sombras"] = true
		elif argumento.begins_with("--segundos=") and valor.is_valid_float():
			_duracion = maxf(0.5, valor.to_float())
			segundos_pedidos = true
		elif argumento.begins_with("--informe=") and not valor.is_empty():
			ruta = valor if valor.is_absolute_path() else "res://" + valor
		elif argumento.begins_with("--escena="):
			escena = valor
		elif argumento.begins_with("--zona=") and valor.is_valid_int():
			zona = clampi(valor.to_int(), 1, DatosZonas.JEFES.size())
		elif argumento.begins_with("--clase=") and DatosClases.CLASES.has(StringName(valor)):
			clase = StringName(valor)
		elif argumento.begins_with("--arma=") and DatosArmas.ARMAS.has(StringName(valor)):
			arma = StringName(valor)
		elif argumento.begins_with("--skin="):
			# V2-4: skin de NULL en las capturas (un id o "rotar": cambia en cada captura).
			skin = valor
		elif argumento.begins_with("--derrotar=") and valor.is_valid_float():
			# V2.1: a los N s de juego se mata al jefe (capturas de su derrota).
			derrotar_en = valor.to_float()
		elif argumento.begins_with("--fase2=") and valor.is_valid_float():
			# V2.1: a los N s de juego el jefe cruza su primer umbral de vida (capturas de la transición de fase).
			fase2_en = valor.to_float()
		elif argumento.begins_with("--codigo="):
			# V2.1: la partida de la escena va por el camino real del código secreto (HUD «MODO PRUEBA»).
			ModoPrueba.intentar(valor, "", false)
		elif argumento == "--cine":
			# V2.1: las cinemáticas de jefe también con el bot y siempre en su versión larga (capturas).
			CineJefe.con_bot = true
			CineJefe.larga_forzada = true
		elif argumento.begins_with("--preset=") and DatosGraficos.PRESETS.has(valor):
			# V2.2: solo en memoria (el modo de rendimiento nunca escribe ajustes).
			preset = valor
			Ajustes.poner_preset(Ajustes.valores, valor)
		elif argumento.begins_with("--ajuste=") and valor.contains(":"):
			# V2.2: `--ajuste=clave:valor` cambia un ajuste gráfico suelto (en memoria) para medir su coste.
			var clave_ajuste: String = valor.get_slice(":", 0)
			var texto_ajuste: String = valor.get_slice(":", 1)
			var anterior: Variant = Ajustes.valores.get(clave_ajuste, "")
			Ajustes.valores[clave_ajuste] = (texto_ajuste == "true") if anterior is bool else (texto_ajuste.to_float() if anterior is float else (texto_ajuste.to_int() if anterior is int else texto_ajuste))
			preset = preset if not preset.is_empty() else "ajustado"
		elif argumento.begins_with("--escala=") and valor.is_valid_float():
			Ajustes.valores["escala_resolucion"] = clampi(roundi(valor.to_float() * 100.0), DatosGraficos.ESCALA_MIN, DatosGraficos.ESCALA_NATIVA)
			preset = preset if not preset.is_empty() else Ajustes.deducir_preset(Ajustes.valores)
		elif argumento.begins_with("--oleada=") and valor.is_valid_int():
			oleada = clampi(valor.to_int(), 1, DatosArcade.OLEADA_MAX)
		elif argumento.begins_with("--puerta=") and valor.is_valid_int():
			puerta_pedida = valor.to_int()
		elif argumento.begins_with("--casilla=") and valor.split(",").size() == 2:
			casilla_pedida = Vector2i(valor.get_slice(",", 0).to_int(), valor.get_slice(",", 1).to_int())
		elif argumento.begins_with("--jefe=") and StringName(valor) in DatosZonas.JEFES:
			zona = DatosZonas.JEFES.find(StringName(valor)) + 1
		elif argumento.begins_with("--ventana=") and Arte.graficos():
			var partes: PackedStringArray = valor.split("x")
			if partes.size() == 2 and partes[0].to_int() > 0 and partes[1].to_int() > 0:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_size(Vector2i(partes[0].to_int(), partes[1].to_int()))
	if clase == &"" and arma != &"":
		clase = DatosArmas.ARMAS[arma]["clase"]
	if clase == &"":
		clase = DatosClases.ORDEN[0]
	if arma != &"" and DatosArmas.ARMAS[arma]["clase"] != clase:
		arma = &""
	if not escena.is_empty() and not segundos_pedidos and Arte.graficos():
		_duracion = DatosArte.ESTRES_DURACION if escena == "estres_dash" else DatosArte.CAPTURA_SEGUNDOS
	if not escena.is_empty():
		_proxima = minf(_proxima, DatosArte.CAPTURA_PRIMERA)
	if skin != "":
		DatosSkins.forzar(Guardado.historia, clase, DatosSkins.pedida(skin, 0))
	if not preset.is_empty():
		Ajustes.valores["preset"] = Ajustes.deducir_preset(Ajustes.valores)
		Ajustes.aplicar(false)


## Partida propia con el bot inmortal (rendimiento, sala y jefe): sin guardar y con todo desbloqueado.
func _flujo_bot() -> Partida:
	var flujo: Partida = Partida.new()
	flujo.bot = true
	flujo.inmortal = true
	flujo.persistir = false
	flujo.todo_desbloqueado = true
	flujo.arma_elegida = arma
	flujo.sala_cambiada.connect(_al_entrar)
	add_child(flujo)
	return flujo


## Monta la escena pedida. Devuelve false si el nombre no existe (el informe lo indica y se sale igual).
func montar(nombre: String) -> bool:
	if not nombre in DatosArte.ESCENAS_CAPTURA:
		push_warning("Escena de captura desconocida: %s (válidas: %s)" % [nombre, ", ".join(DatosArte.ESCENAS_CAPTURA)])
		return false
	if nombre in ["sala", "jefe"]:
		_flujo = _flujo_bot()
		_flujo.empezar(clase, 1, false)
		saltar(_flujo, zona, &"jefe" if nombre == "jefe" else &"combate")
		montada = true
		return true
	# V2-5: la arena del Infinito en la oleada pedida, con el bot y la HUD del Arcade.
	if nombre == "arcade":
		_flujo = _flujo_bot()
		_flujo.modo_juego = DatosArcade.INFINITO
		_flujo.empezar(clase, 1, false)
		saltar_oleada(_flujo, oleada)
		montada = true
		return true
	# V2.4: escenario de estrés de dash continuo (60 s en ventana con 30 enemigos, estelas, ondas, hit-stop y golpes).
	if nombre == "estres_dash":
		if clase == &"" or not "--clase=" in " ".join(argumentos):
			clase = &"ping"
		_flujo = _flujo_bot()
		_flujo.empezar(clase, 2404, false)
		saltar(_flujo, maxi(zona, 2), &"combate")
		_preparar_estres_dash()
		montada = true
		return true
	var pantalla: PantallaPrincipal = get_parent() as PantallaPrincipal
	if pantalla == null:
		return false
	pantalla.persistir = false
	pantalla.preparar_interfaz()
	match nombre:
		"menu":
			pantalla._menu()
		"opciones", "teclas", "graficos", "pantalla_opciones":
			pantalla._menu()
			PanelOpciones.abrir(pantalla, pantalla._menu)
			if nombre == "teclas":
				PanelOpciones.controles(pantalla, DatosControles.TECLADO)
			elif nombre == "graficos":
				PanelOpciones.graficos(pantalla)
			elif nombre == "pantalla_opciones":
				PanelOpciones.pantalla_seccion(pantalla)
		"codigo":
			# V2.1: apartado «Código» de Opciones con el mando activo (teclado en pantalla y glifos de PlayStation).
			pantalla._menu()
			PanelOpciones.abrir(pantalla, pantalla._menu)
			ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_PLAYSTATION)
			PanelOpciones.codigo_secreto(pantalla)
		"cine_root", "cine_root_fuera":
			# V2.2: cinemática del código en vivo sobre NULL en una sala (fuera: se enciende sin verla y se ve el apagado).
			_partida_pantalla(pantalla, false)
			saltar(pantalla.flujo, zona, &"combate")
			pantalla.get_tree().paused = true
			if nombre == "cine_root_fuera":
				ModoPrueba.activar_en_vivo(pantalla.flujo)
				PanelPausa.rehacer_hud(pantalla)
			ModoPrueba.alternar_en_vivo(pantalla.flujo)
			PanelPausa.cinematica_codigo(pantalla, nombre == "cine_root_fuera")
		"creditos":
			# La cinemática de créditos (la de los finales); el panel del menú es «creditos_menu» (V2.2).
			pantalla._reproducir(GuionesCine.creditos_menu(), pantalla._menu)
		"ranuras":
			# V2.3: pantalla de selección de partida con ranuras de muestra (no lee ni escribe guardados).
			pantalla._menu()
			PanelRanuras.muestra = DatosRanuras.muestra(Guardado.nuevo(), func(id: StringName) -> Dictionary: return Juego.datos_iniciales(id, 1))
			PanelRanuras.abrir(pantalla)
		"creditos_menu":
			# V2.2: pantalla de créditos desplazable del menú principal (con Licencias).
			pantalla._menu()
			pantalla._creditos_menu()
		"victoria":
			_partida_pantalla(pantalla, false)
			pantalla._cierre_final({"final": "a", "sala_alcanzada": 24, "eliminados": 187, "datos": 142, "tiempo": 1325.0,
				"dano_hecho": 18450.0, "danos": [40.0, 22.0], "exploits": {"overclock": 2, "ojo_critico": 1}, "bonus_contratos": 20, "victoria": true})
		"cinematica_intro":
			pantalla._ver_intro(false)
		"final_a", "final_b":
			_partida_pantalla(pantalla, true)
			pantalla._reproducir(GuionesCine.final(nombre.right(1), Juego.partida.get("decisiones", {})), pantalla._menu)
		"final_c", "poscreditos":
			# V2.2: el final verdadero con todos los personajes del epílogo y la variante de los 24 fragmentos.
			_partida_pantalla(pantalla, true)
			var todos: Dictionary = {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": true, "cartero": true, "copias": 12}
			var pasos: Array[Dictionary] = GuionesCine.poscreditos(todos) if nombre == "poscreditos" else GuionesCine.final("c", {"bit": "liberar", "boveda": "copiar", "trono": "restaurar"}, todos)
			pantalla._reproducir(pasos, pantalla._menu)
		"hub", "arbol", "archivo", "selector", "dialogo":
			_partida_pantalla(pantalla, true)
			match nombre:
				"arbol":
					pantalla._arbol_meta()
				"archivo":
					PanelesHub.archivo(pantalla)
				"selector":
					# V2.2: selector de personaje con el de `--clase=` enfocado (vista previa, ficha y rareza).
					PanelesHub.selector_clase(pantalla, &"portal", clase)
				"dialogo":
					pantalla._mostrar_dialogo(DatosDialogos.pasos_decision(DatosJefes.DECISIONES[0], 1), func(_opcion: StringName) -> void: pantalla._reanudar())
		_:
			_partida_pantalla(pantalla, false)
			saltar(pantalla.flujo, zona, &"tienda" if nombre == "tienda" else &"combate")
			match nombre:
				"mando":
					# V2.1: sala con control humano y mando de PlayStation; el stick derecho se inclina solo (retícula).
					ControlHumano.fijar_dispositivo(true, 0, DatosControles.TIPO_PLAYSTATION)
					_stick_simulado = true
				"mapa":
					pantalla.get_tree().paused = true
					pantalla._mapa_abierto = true
					PanelPausa.mapa_sector(pantalla, false)
				"minimapa":
					# V2.2: el minimapa del sector a la vista sin despejar la sala.
					if is_instance_valid(pantalla._hud):
						pantalla._hud.forzar_minimapa = true
				"exploit":
					pantalla.flujo._ofrecer()
					if pantalla.flujo.ofertas.is_empty():
						pantalla._eleccion(DatosArte.CAPTURA_EXPLOITS)
				"pausa":
					pantalla.get_tree().paused = true
					pantalla._pausa_manual = true
					pantalla._mostrar_pausa()
				"muerte":
					pantalla._fin(false, {"sala_alcanzada": 4, "eliminados": 23, "datos": 37})
	_flujo = pantalla.flujo
	montada = true
	return true


## Partida de PantallaPrincipal (control humano quieto) en el hub o en la primera sala.
func _partida_pantalla(pantalla: PantallaPrincipal, en_hub: bool) -> void:
	pantalla._nuevo_flujo()
	pantalla.flujo.todo_desbloqueado = true
	pantalla.flujo.arma_elegida = arma
	pantalla.flujo.empezar(clase, 1, en_hub)


## Lleva la partida a un nodo del tipo pedido en la zona (combate: el primero tras la entrada; jefe: el del sector).
static func saltar(flujo: Partida, destino_zona: int, tipo: StringName) -> void:
	Juego.partida["zona"] = destino_zona
	var mapa: Dictionary = flujo.mapa(destino_zona)
	var id: int = nodo_de_tipo(mapa, tipo)
	Juego.partida["sala"] = int(MapaSector.buscar(mapa, id)["col"])
	Juego.partida["nodo"] = id
	flujo.hub = false
	flujo._entrar()


## V2-5: lleva una partida del Infinito a la oleada `numero` (la sala de la arena empieza en ella).
static func saltar_oleada(flujo: Partida, numero: int) -> void:
	var estado: Dictionary = Juego.partida.get_or_add("arcade", MarcadorArcade.nuevo(DatosArcade.INFINITO))
	estado["oleada"] = numero - 1
	estado["inicio"] = numero - 1
	Juego.partida["zona"] = ArenaInfinita.zona(numero)
	Juego.partida["nodo"] = ArenaInfinita.tramo(numero)
	Juego.partida["sala"] = 0
	flujo._entrar()


## Id del primer nodo (por columna) del tipo dado, sin contar la entrada; si no hay, el primer combate.
static func nodo_de_tipo(mapa: Dictionary, tipo: StringName) -> int:
	if tipo == &"jefe":
		return int(mapa["jefe"])
	var mejor: int = -1
	for id: int in mapa["nodos"]:
		var nodo: Dictionary = mapa["nodos"][id]
		if nodo["tipo"] == tipo and int(nodo["col"]) >= 1 and (mejor < 0 or int(nodo["col"]) < int(mapa["nodos"][mejor]["col"])):
			mejor = id
	if mejor < 0 and tipo != &"combate":
		return nodo_de_tipo(mapa, &"combate")
	return maxi(mejor, int(mapa["entrada"]))


## V2.1: deja al jugador quieto junto a la puerta o en la casilla pedida (`--puerta=`, `--casilla=`) para encuadrarla.
func _encuadrar() -> void:
	if puerta_pedida < 0 and casilla_pedida.x < 0:
		return
	var sala: Sala = _sala if is_instance_valid(_sala) else (_flujo.sala if is_instance_valid(_flujo) else null)
	if sala == null or not is_instance_valid(sala.jugador):
		return
	if casilla_pedida.x >= 0:
		sala.jugador.position = sala.datos.centro(casilla_pedida)
	elif sala.puertas.size() > puerta_pedida:
		sala.jugador.position = sala.puertas[puerta_pedida].position + Vector2(-DatosSala.TILE * 2.0, 0.0)


func _al_entrar(sala: Sala) -> void:
	if is_instance_valid(_hud):
		_hud.free()
	_hud = Hud.new()
	_hud.sala = sala
	_hud.flujo = _flujo
	add_child(_hud)
	_carga_pendiente = DatosArte.PERF_FOTOGRAMAS_CARGA
	_sala = sala
	if _flujo.modo.arcade():
		HudArcade.crear(_hud)
	# El planificador del bot no se recalcula cada fotograma durante la medida.
	if sala.control is ControlBot:
		(sala.control as ControlBot).replanificar = DatosArte.PERF_REPLANIFICAR


## V2.1: las escenas «mando» y «codigo» fijan el mando como dispositivo: al salir se deja todo como estaba.
func _exit_tree() -> void:
	if _stick_simulado or escena == "codigo":
		ControlHumano.valores_eje.clear()
		ControlHumano.fijar_dispositivo(false)


## V2.1: la escena «mando» mantiene inclinado el stick derecho (DatosArte.CAPTURA_STICK) para enseñar la retícula.
var _stick_simulado: bool = false


## V2.1: segundos tras los que se mata al jefe de la sala (< 0 = nunca); lo usan las capturas de la derrota.
var derrotar_en: float = -1.0


var fase2_en: float = -1.0


func _derrotar_jefe() -> void:
	if fase2_en >= 0.0 and _transcurrido >= fase2_en and is_instance_valid(_sala) and is_instance_valid(_sala.jefe):
		var primero: Jefe = _sala.jefe
		if primero.cine == null and primero.etapa != Jefe.Etapa.PRESENTACION and primero.fase == 1:
			primero.salud.invulnerable = false
			primero.salud.recibir(Golpe.new(primero.salud.maxima() * (1.0 - DatosJefes.UMBRALES[0]) + 5.0, _sala.jugador))
			fase2_en = -1.0
	if derrotar_en < 0.0 or _transcurrido < derrotar_en or not is_instance_valid(_sala) or not is_instance_valid(_sala.jefe):
		return
	var jefe: Jefe = _sala.jefe
	if jefe.salud.vida <= 0.0 or jefe.cine != null or jefe.etapa == Jefe.Etapa.PRESENTACION:
		return
	jefe.salud.invulnerable = false
	# V2.5: el suelo de fase (Salud.suelo) impide matar al jefe de un golpe; aquí se quiere derrotarlo ya.
	jefe.salud.suelo = 0.0
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * 2.0, _sala.jugador))
	derrotar_en = -1.0


func _process(_delta: float) -> void:
	if _hecho:
		return
	if _stick_simulado:
		ControlHumano.valores_eje[JOY_AXIS_RIGHT_X] = DatosArte.CAPTURA_STICK.x
		ControlHumano.valores_eje[JOY_AXIS_RIGHT_Y] = DatosArte.CAPTURA_STICK.y
	_encuadrar()
	_derrotar_jefe()
	if escena == "estres_dash" and is_instance_valid(_sala) and _sala.is_inside_tree():
		_mantener_horda_estres()
	var ahora: int = Time.get_ticks_usec()
	var paso: float = float(ahora - _anterior) / 1000000.0
	_anterior = ahora
	_transcurrido += paso
	# El primer segundo (carga de la sala y compilación de shaders) no cuenta; tampoco la carga de cada sala nueva.
	var nodos: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var carga: bool = _carga_pendiente > 0
	if _carga_pendiente > 0:
		_carga_pendiente -= 1
		_carga_max = maxf(_carga_max, paso)
	elif _transcurrido > minf(1.0, _duracion * 0.25):
		_tiempos.append(paso)
		_muestrear(nodos)
	registrar_peor(paso, carga, nodos - _nodos_previos)
	_nodos_previos = nodos
	_nodos_max = maxi(_nodos_max, nodos)
	_creados_previos = _creados
	_creados = []
	var luces: Array[Node] = get_tree().get_nodes_in_group(DatosArte.GRUPO_LUCES)
	_luces_max = maxi(_luces_max, luces.size())
	_encendidas_max = maxi(_encendidas_max, Luces.encendidas(get_tree()))
	if not _capturas.is_empty() and Arte.graficos() and _transcurrido >= _proxima:
		_proxima += _cada
		_numero += 1
		var nombre: String = escena if not escena.is_empty() else "captura"
		get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [_capturas, nombre, _numero])
		# V2-4 (`--skin=rotar`): la siguiente captura sale con la siguiente skin.
		if skin == "rotar" and is_instance_valid(_flujo) and is_instance_valid(_flujo.sala) and is_instance_valid(_flujo.sala.jugador):
			DatosSkins.forzar(Guardado.historia, _flujo.sala.jugador.clase, DatosSkins.pedida(skin, _numero))
			_flujo.sala.jugador.aplicar_skin(DatosSkins.pedida(skin, _numero))
	if _transcurrido >= _duracion or (escena.is_empty() and is_instance_valid(_flujo) and _flujo.acabada):
		_terminar()


## Guarda el fotograma si está entre los PERF_PEORES más lentos: instante, sala (tipo, zona, nodo), oleada, si era carga
## de sala y cuántos nodos se crearon ese fotograma.
func registrar_peor(paso: float, carga: bool, creados: int) -> void:
	# V2: tuberías de dibujo compiladas en este fotograma (un tirón con tuberías nuevas es un shader sin precalentar).
	var tuberias: int = tuberias_compiladas()
	var nuevas: int = tuberias - _tuberias
	_tuberias = tuberias
	if peores_fotogramas.size() >= DatosArte.PERF_PEORES and paso * 1000.0 <= float(peores_fotogramas[-1]["ms"]):
		return
	var fila: Dictionary = {"ms": snappedf(paso * 1000.0, 0.01), "t": snappedf(_transcurrido, 0.01), "carga": carga,
		"nodos_creados": maxi(0, creados), "escena": escena if not escena.is_empty() else "partida",
		"proceso_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"fisica_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01), "tuberias": nuevas}
	if nuevas > 0 and not carga:
		var tipos: PackedStringArray = _creados_previos.duplicate()
		tipos.append_array(_creados)
		fila["nuevos"] = tipos.slice(0, 24)
	if is_instance_valid(_sala) and _sala.is_inside_tree():
		fila.merge({"sala": String(_sala.tipo), "zona": int(Juego.partida.get("zona", 0)), "nodo": int(Juego.partida.get("nodo", 0)),
			"oleada": _sala.oleada, "oleadas": _sala.oleadas.size(), "despejada": _sala.despejada,
			"enemigos": _sala.get_tree().get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS).size()})
	peores_fotogramas.append(fila)
	peores_fotogramas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ms"]) > float(b["ms"]))
	if peores_fotogramas.size() > DatosArte.PERF_PEORES:
		peores_fotogramas.resize(DatosArte.PERF_PEORES)


func _nodo_creado(nodo: Node) -> void:
	if _creados.size() >= 64:
		return
	var guion: Script = nodo.get_script() as Script
	var nombre: String = nodo.get_class() + (":" + guion.resource_path.get_file() if guion != null and not guion.resource_path.is_empty() else "")
	if nodo is CanvasItem and (nodo as CanvasItem).material != null:
		nombre += "+material"
	if not nombre in _creados:
		_creados.append(nombre)


## Total de tuberías de dibujo compiladas hasta ahora (canvas, malla, superficie, dibujo y especialización).
static func tuberias_compiladas() -> int:
	var total: int = 0
	for monitor: Performance.Monitor in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
			Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		total += int(Performance.get_monitor(monitor))
	return total


## V2.2: suma lo que cuesta este fotograma (solo los medidos): proceso, física, draw calls, objetos y primitivas
## dibujados, nodos y luces encendidas.
func _muestrear(nodos: int) -> void:
	_medidos += 1
	var fila: Dictionary[String, float] = {
		"proceso_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"fisica_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"dibujos": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		"objetos_dibujados": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)),
		"primitivas": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)),
		"nodos": float(nodos),
		"objetos": Performance.get_monitor(Performance.OBJECT_COUNT),
		"luces_encendidas": float(Luces.encendidas(get_tree())),
		"memoria_mb": float(OS.get_static_memory_usage()) / 1048576.0,
		"gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) if Arte.graficos() else 0.0,
		"render_cpu_ms": RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) if Arte.graficos() else 0.0,
		"video_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
	}
	# El motor a veces devuelve una medida de GPU inválida (enorme) en un fotograma: no cuenta.
	if fila["gpu_ms"] < 0.0 or fila["gpu_ms"] > 1000.0:
		fila["gpu_ms"] = _sumas.get("gpu_ms", 0.0) / maxf(1.0, float(_medidos - 1))
	for clave: String in fila:
		_sumas[clave] = _sumas.get(clave, 0.0) + fila[clave]
		_maximos[clave] = maxf(_maximos.get(clave, 0.0), fila[clave])


## V2.2: medias y máximos de lo muestreado ({clave}_medio y {clave}_max).
func medias() -> Dictionary:
	var salida: Dictionary = {}
	for clave: String in _sumas:
		salida[clave + "_medio"] = snappedf(_sumas[clave] / maxf(1.0, float(_medidos)), 0.01)
		salida[clave + "_max"] = snappedf(_maximos[clave], 0.01)
	return salida


## Resumen de una lista de tiempos de fotograma (s): fps medio, fps del 1 % peor y fotograma máximo (ms).
static func resumen(tiempos: PackedFloat32Array) -> Dictionary:
	if tiempos.is_empty():
		return {"fps_medio": 0.0, "fps_1_por_ciento": 0.0, "frame_medio_ms": 0.0, "frame_max_ms": 0.0, "tirones_33ms": 0, "fotogramas": 0}
	var total: float = 0.0
	var tirones: int = 0
	var ordenados: Array = Array(tiempos)
	ordenados.sort()
	for valor: float in ordenados:
		var dt: float = float(valor)
		total += dt
		if dt * 1000.0 > DatosArte.ESTRES_TIRONES_MS:
			tirones += 1
	var peores: int = maxi(1, ceili(ordenados.size() * 0.01))
	var suma_peores: float = 0.0
	for indice: int in range(ordenados.size() - peores, ordenados.size()):
		suma_peores += float(ordenados[indice])
	return {
		"fps_medio": snappedf(ordenados.size() / maxf(total, 0.000001), 0.1),
		"fps_1_por_ciento": snappedf(peores / maxf(suma_peores, 0.000001), 0.1),
		"frame_medio_ms": snappedf((total * 1000.0) / float(ordenados.size()), 0.02),
		"frame_max_ms": snappedf(float(ordenados[-1]) * 1000.0, 0.01),
		"tirones_33ms": tirones,
		"fotogramas": ordenados.size(),
	}


func _preparar_estres_dash() -> void:
	if not is_instance_valid(_flujo) or not is_instance_valid(_flujo.sala) or not is_instance_valid(_flujo.sala.jugador):
		return
	var j: Jugador = _flujo.sala.jugador
	if j.control is ControlBot:
		(j.control as ControlBot).modo_estres_dash = true
	j.estadisticas.modificar(&"estres", &"dash_cargas", 4.0)
	j.estadisticas.modificar(&"estres", &"dash_recarga", 0.0, 0.25)
	j.dash_disponibles = j.dash_maximo()
	for exp_id: StringName in [&"dash_golpe", &"dash_onda", &"estela_fuego", &"dash_extra"]:
		if DatosExploits.CATALOGO.has(exp_id):
			j.gestor.aplicar(exp_id)
	_mantener_horda_estres(DatosArte.ESTRES_ENEMIGOS)


func _mantener_horda_estres(max_lote: int = 6) -> void:
	if not is_instance_valid(_sala) or _sala.datos == null or _sala._termino:
		return
	var vivos: int = _sala._enemigos.size()
	if vivos >= DatosArte.ESTRES_ENEMIGOS:
		return
	var faltan: int = mini(DatosArte.ESTRES_ENEMIGOS - vivos, max_lote)
	var tipos: Array[StringName] = [&"escaner", &"centinela", &"cuarentena", &"glitch", &"gusano"]
	for i: int in range(faltan):
		var ap: Vector2i = _sala.datos.apariciones[(vivos + i) % maxi(1, _sala.datos.apariciones.size())]
		var pos: Vector2 = _sala.punto_libre(_sala.datos.centro(ap), DatosEnemigos.RADIO)
		_sala._en_vista += 1
		_sala._aparecer(tipos[(vivos + i) % tipos.size()], pos)


func _terminar() -> void:
	_hecho = true
	if not salir:
		return
	get_tree().paused = false
	var informe: Dictionary = resumen(_tiempos)
	informe.merge({
		"segundos": snappedf(_transcurrido, 0.01),
		"escena": escena if not escena.is_empty() else "partida",
		"capturas": _numero,
		"carga_max_ms": snappedf(_carga_max * 1000.0, 0.01),
		"nodos_max": _nodos_max,
		"luces_max": _luces_max,
		"luces_encendidas_max": _encendidas_max,
		"limite_luces": DatosArte.LUCES_MAX,
		"oclusores": Luces.oclusores,
		"pantalla": DisplayServer.get_name(),
		"ventana": "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y] if Arte.graficos() else "headless",
		"renderizador": RenderingServer.get_current_rendering_method(),
		"particulas_gpu": Particulas.gpu_disponible(),
		"gpu": InfoGpu.resumen(InfoGpu.detectar()),
		"preset": String(Ajustes.valores.get("preset", Ajustes.deducir_preset(Ajustes.valores))),
		"escala_resolucion": Ajustes.escala_resolucion(),
		"escala_real": Ajustes.escala_real(DisplayServer.window_get_size(), Vector2i(get_viewport().get_visible_rect().size)) if Arte.graficos() and Ajustes.escala_resolucion() < DatosGraficos.ESCALA_NATIVA else DatosGraficos.ESCALA_NATIVA,
		"vsync": DisplayServer.window_get_vsync_mode() if Arte.graficos() else -1,
		"fps_max": Engine.max_fps,
		"peores": peores_fotogramas,
	})
	informe.merge(medias())
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo escribir " + ruta)
		get_tree().quit(1)
		return
	archivo.store_string(JSON.stringify(informe, "  "))
	archivo.close()
	print("Perf: %s fps medio, %s fps (1 %%), %s ms máx. | %s" % [informe["fps_medio"], informe["fps_1_por_ciento"], informe["frame_max_ms"], ruta])
	get_tree().quit(0)
