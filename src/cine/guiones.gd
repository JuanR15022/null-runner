class_name GuionesCine
extends RefCounted

## Guiones de las cinemáticas (docs/GUION.md §1, §3 y §4–§7) para Cinematica.
## V2.2: finales A y B como espejo (el mismo Núcleo y el mismo Sótano, lectura opuesta) con epílogo por personaje, el
## final verdadero C, la coda corta tras los créditos de A y B, el aviso en los créditos de C y el poscréditos.

const CIAN: Color = Color("#29f0ff")
const AMBAR: Color = Color("#ffb13c")
const FRIO: Color = Color("#0b1626")
const CALIDO: Color = Color("#2a1a10")
const ROJO: Color = Color("#ff3b5c")
const LIMA: Color = Color("#b6ff3c")
const BLANCO: Color = Color("#e8f1ff")
const VIOLETA: Color = Color("#8a7dff")
const NUCLEO: Color = Color("#06070d")
const SOTANO_FRIO: Color = Color("#0d0f14")
const POS_FONDO: Color = Color("#05030a")
## Epílogo: fila de personajes en el Sótano (x inicial, separación, y) y zoom del plano de cada uno.
const EPILOGO_FILA: Vector3 = Vector3(-105.0, 30.0, 22.0)
const EPILOGO_ZOOM: float = 4.5


## V2.3: intro subida de nivel (docs/GUION.md §1; números en DatosCineIntro). Cuatro actos: la Malla a oscuras y lo que
## hace cada noche; NULL trabajando (quién es: una rutina de borrado que nunca dudó) hasta el «¿Duele?» de BIT y su
## «…No.»; la alarma, la huida y BIT atrapado en el Perímetro; la caída por las tres capas de la red (las que luego se
## suben) hasta el Sótano, donde ECO le da el porqué del juego. Sin giros: no dice qué es BIT, ni gc, ni quién es ECO.
static func intro() -> Array[Dictionary]:
	var pasos: Array[Dictionary] = [
		# --- Acto 0: la Malla, de noche ---
		{"t": "musica", "id": "menu"},
		{"t": "fondo", "color": Color.BLACK},
		{"t": "terminal", "texto": "CINE_INTRO_1"},
		{"t": "terminal", "texto": "CINE_INTRO_A1"},
		{"t": "limpiar_terminal"},
		{"t": "terminal", "texto": "CINE_INTRO_A2"},
		{"t": "fundido", "a": 1.0, "s": 0.5},
		{"t": "limpiar_terminal"},
		# --- Acto 1: la rutina, trabajando ---
		{"t": "fondo", "color": FRIO},
		{"t": "escenario", "id": &"sala", "tipo": &"sala_datos", "tono": CIAN, "tono_b": ROJO, "encendidas": DatosCineIntro.ENCENDIDAS[0], "luz": 1.0},
		{"t": "actor", "id": &"null", "pos": DatosCineIntro.POS_NULL},
		{"t": "luz", "actor": &"null", "color": CIAN, "escala": 2.4, "energia": 0.9, "esperar": false},
		{"t": "actor", "id": &"viejo_1", "pos": DatosCineIntro.POS_VIEJO_1, "color": Color("#556070"), "radio": 5.0},
		{"t": "actor", "id": &"viejo_2", "pos": DatosCineIntro.POS_VIEJO_2, "color": Color("#556070"), "radio": 5.0},
		{"t": "actor", "id": &"bit", "pos": DatosCineIntro.POS_BIT, "radio": 4.0},
		{"t": "luz", "actor": &"bit", "color": LIMA, "escala": 1.6, "energia": 0.85, "esperar": false},
		_plano(DatosCineIntro.PLANO_GENERAL, 0.0),
		{"t": "fundido", "a": 0.0, "s": 1.0},
		{"t": "terminal", "texto": "CINE_INTRO_2"},
		_plano(DatosCineIntro.PLANO_TRABAJO, 2.4, false),
		{"t": "terminal", "texto": "CINE_INTRO_B1"},
		{"t": "limpiar_terminal"},
		{"t": "retrato", "id": &"arconte", "s": 1.6, "esperar": false},
		{"t": "linea", "quien": &"arconte", "texto": "CINE_INTRO_C0"},
	]
	pasos.append_array(_borrado(&"viejo_1", DatosCineIntro.POS_VIEJO_1, DatosCineIntro.ENCENDIDAS[1]))
	pasos.append({"t": "linea", "quien": &"arconte", "texto": "CINE_INTRO_3"})
	pasos.append_array(_borrado(&"viejo_2", DatosCineIntro.POS_VIEJO_2, DatosCineIntro.ENCENDIDAS[2]))
	pasos.append_array([
		{"t": "linea", "quien": &"arconte", "texto": "CINE_INTRO_4"},
		{"t": "mover", "id": &"null", "pos": DatosCineIntro.POS_BIT + Vector2(-16, 0), "s": 0.9},
		{"t": "animar", "id": &"bit", "prop": "scale", "valor": Vector2(1.2, 0.8), "s": 0.2},
		{"t": "linea", "quien": &"bit", "texto": "CINE_INTRO_5"},
		_plano(DatosCineIntro.PLANO_BIT, 1.8),
		{"t": "linea", "quien": &"arconte", "texto": "CINE_INTRO_6"},
		{"t": "animar", "id": &"bit", "prop": "scale", "valor": Vector2.ONE, "s": 0.3},
		{"t": "linea", "quien": &"null", "texto": "CINE_INTRO_7"},
		{"t": "terminal", "texto": "CINE_INTRO_B2", "s": 1.4},
		# --- Acto 2: la alarma ---
		{"t": "glitch", "f": 8.0, "s": 0.6},
		{"t": "destello", "color": ROJO, "s": 0.3, "esperar": false},
		{"t": "sonido", "id": "jefe_aviso"},
		{"t": "musica", "id": "jefe"},
		{"t": "limpiar_terminal"},
		{"t": "fondo", "color": Color("#2a0610")},
		{"t": "escenario_animar", "id": &"sala", "prop": "mezcla", "valor": 1.0, "s": 0.4, "esperar": false},
		_plano(DatosCineIntro.PLANO_TRABAJO, 0.4),
		{"t": "retrato", "id": &"arconte", "s": 1.4, "esperar": false},
		{"t": "linea", "quien": &"arconte", "texto": "CINE_INTRO_8"},
		{"t": "mover", "id": &"bit", "pos": DatosCineIntro.POS_FIREWALL + Vector2(40, 0), "s": 0.9, "esperar": false},
		{"t": "mover", "id": &"null", "pos": DatosCineIntro.POS_FIREWALL + Vector2(-34, 0), "s": 0.9},
		{"t": "linea", "quien": &"bit", "texto": "CINE_INTRO_D1"},
		{"t": "escenario", "id": &"firewall", "tipo": &"barrera", "pos": DatosCineIntro.POS_FIREWALL, "tono": ROJO, "abierto": 0.0, "z": 1},
		{"t": "sonido", "id": "jefe_aviso"},
		{"t": "escenario_animar", "id": &"firewall", "prop": "abierto", "valor": 1.0, "s": DatosCineIntro.BARRERA_CAIDA},
		{"t": "fx", "id": "onda", "pos": DatosCineIntro.POS_FIREWALL, "color": ROJO, "esperar": false},
		{"t": "particulas", "id": "fuego", "pos": DatosCineIntro.POS_FIREWALL, "esperar": false},
		{"t": "luz", "pos": DatosCineIntro.POS_FIREWALL, "color": ROJO, "escala": 2.6, "energia": 1.4, "s": 0.8, "esperar": false},
		{"t": "sacudida", "f": 5.0, "s": 0.4},
		{"t": "linea", "quien": &"arconte", "texto": "CINE_INTRO_D2"},
		# --- Acto 3: la caída ---
		{"t": "mover", "id": &"null", "pos": DatosCineIntro.POS_FIREWALL + Vector2(-34, 130), "s": 0.6},
		{"t": "fundido", "a": 1.0, "s": 0.4},
	])
	for id: StringName in [&"bit", &"firewall", &"viejo_1", &"viejo_2", &"sala"]:
		pasos.append({"t": "quitar", "id": id})
	pasos.append_array([
		{"t": "fondo", "color": NUCLEO},
		{"t": "escenario", "id": &"caida", "tipo": &"caida", "tono": CIAN, "presencia": 0.0, "luz": 1.0},
		{"t": "animar", "id": &"null", "prop": "position", "valor": Vector2.ZERO, "s": 0.01},
		{"t": "camara", "pos": Vector2.ZERO, "zoom": 3.0, "s": 0.0},
		{"t": "fundido", "a": 0.0, "s": 0.3},
		{"t": "sonido", "id": "teletransporte"},
		{"t": "escenario_animar", "id": &"caida", "prop": "presencia", "valor": 1.0, "s": DatosCineIntro.CAIDA_DURACION, "esperar": false},
		{"t": "animar", "id": &"null", "prop": "rotation", "valor": TAU * DatosCineIntro.CAIDA_VUELTAS, "s": DatosCineIntro.CAIDA_DURACION, "esperar": false},
		{"t": "sacudida", "f": 2.5, "s": DatosCineIntro.CAIDA_DURACION, "esperar": false},
		{"t": "terminal", "texto": "CINE_INTRO_E1", "s": DatosCineIntro.CAIDA_DURACION - 0.5},
		{"t": "fundido", "a": 1.0, "s": 0.5},
		{"t": "quitar", "id": &"caida"},
		{"t": "animar", "id": &"null", "prop": "rotation", "valor": 0.0, "s": 0.01},
		{"t": "limpiar_terminal"},
		# --- Acto 4: el Sótano ---
		{"t": "fondo", "color": CALIDO},
		{"t": "musica", "id": "hub"},
		{"t": "escenario", "id": &"sotano", "tipo": &"sotano", "tono": AMBAR, "encendidas": 0.7, "luz": 1.0},
		{"t": "animar", "id": &"null", "prop": "position", "valor": DatosCineIntro.POS_NULL_SOTANO, "s": 0.01},
		{"t": "actor", "id": &"eco", "pos": DatosCineIntro.POS_ECO},
		{"t": "luz", "actor": &"eco", "color": AMBAR, "escala": 2.2, "energia": 1.0, "esperar": false},
		# V2.2: en el borde del plano, algo mira cómo cae NULL (gc). La primera vez casi no se ve.
		{"t": "escenario", "id": &"gc", "tipo": &"gc", "pos": DatosCineIntro.POS_GC, "tono": VIOLETA, "presencia": 0.0, "z": 0},
		_plano(DatosCineIntro.PLANO_SOTANO, 0.0),
		# Primero se abre el plano (el velo negro tapa la terminal) y después se escribe dónde ha caído.
		{"t": "fundido", "a": 0.0, "s": 0.9},
		{"t": "particulas", "id": "datos", "pos": DatosCineIntro.POS_NULL_SOTANO, "esperar": false},
		{"t": "sacudida", "f": 3.0, "s": 0.25},
		{"t": "escenario_animar", "id": &"gc", "prop": "presencia", "valor": 0.55, "s": 0.12},
		{"t": "escenario_animar", "id": &"gc", "prop": "presencia", "valor": 0.0, "s": 0.35},
		{"t": "terminal", "texto": "CINE_INTRO_9"},
		{"t": "limpiar_terminal"},
		{"t": "linea", "quien": &"eco", "texto": "CINE_INTRO_10"},
		{"t": "susurro", "texto": "CINE_INTRO_GC", "s": 1.6},
		_plano(DatosCineIntro.PLANO_ECO, 1.2, false),
		{"t": "linea", "quien": &"eco", "texto": "CINE_INTRO_F1"},
		{"t": "linea", "quien": &"eco", "texto": "CINE_INTRO_F2"},
		{"t": "linea", "quien": &"eco", "texto": "CINE_INTRO_F3"},
		{"t": "linea", "quien": &"null", "texto": "CINE_INTRO_F4"},
		# La cámara sube hacia donde hay que volver y el cartel se descifra sobre negro.
		{"t": "camara", "pos": Vector2(0, -70), "zoom": 2.4, "s": 1.6},
		{"t": "fundido", "a": 1.0, "s": 0.7},
		{"t": "rotulo", "texto": "MENU_TITULO", "sub": "CINE_INTRO_SUB", "color": CIAN, "s": DatosCineIntro.ROTULO},
		{"t": "fundido", "a": 1.0, "s": 0.4},
	])
	return pasos


## Plano de cámara de la intro: `plano` = (x, y, zoom).
static func _plano(plano: Vector3, segundos: float, esperar: bool = true) -> Dictionary:
	return {"t": "camara", "pos": Vector2(plano.x, plano.y), "zoom": plano.z, "s": segundos, "esperar": esperar}


## NULL va hasta un proceso viejo y lo borra: se apaga con un pitido y con él una parte de las luces de la sala.
static func _borrado(id: StringName, donde: Vector2, encendidas: float) -> Array[Dictionary]:
	return [
		{"t": "mover", "id": &"null", "pos": donde + Vector2(-12, 4), "s": 0.6},
		{"t": "particulas", "id": "muerte", "pos": donde, "esperar": false},
		{"t": "animar", "id": id, "prop": "modulate:a", "valor": 0.0, "s": 0.4, "esperar": false},
		{"t": "escenario_animar", "id": &"sala", "prop": "encendidas", "valor": encendidas, "s": 0.5, "esperar": false},
		{"t": "sonido", "id": "dialogo_avanza"},
		{"t": "esperar", "s": 0.5},
	]


## Presentación del jefe con sus líneas (la pelea sigue con su presentación propia de 3 s).
## V2.2: `segunda` 1 = ya se vio un final (variantes con doble lectura), 0 = no, -1 = según la meta del juego.
static func jefe(id: StringName, momento: String, segunda: int = -1) -> Array[Dictionary]:
	var es_segunda: bool = segunda > 0 if segunda >= 0 else DatosFinales.visto_alguno(Juego.meta)
	var pasos: Array[Dictionary] = []
	if momento == "presentacion":
		# Fase 6: música del jefe, retrato grande que entra con su nombre y sacudida sincronizados con el aviso.
		pasos.append({"t": "musica", "id": "jefe_final" if id == &"arconte" else "jefe"})
		pasos.append({"t": "sonido", "id": "jefe_aviso"})
		pasos.append({"t": "sacudida", "f": 3.0, "s": 0.4, "esperar": false})
		pasos.append({"t": "retrato", "id": id, "s": 2.2, "esperar": false})
		pasos.append({"t": "titulo", "texto": String(id).to_upper(), "s": 1.6, "esperar": false})
	else:
		pasos.append({"t": "sonido", "id": "jefe_muerte"})
		pasos.append({"t": "glitch", "f": 4.0, "s": 0.3, "esperar": false})
	for linea: Dictionary in DatosDialogos.lineas_jefe(id, momento, es_segunda):
		pasos.append({"t": "linea", "quien": linea["quien"], "texto": linea["texto"]})
	return pasos


## Líneas de una lista de pasos de diálogo como cinemática.
static func lineas(lista: Array) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = []
	for linea: Dictionary in lista:
		pasos.append({"t": "linea", "quien": linea["quien"], "texto": linea["texto"]})
	return pasos


## Final A ("Código abierto"), B ("Nuevo root") o C (el verdadero, "Punto de restauración") con sus variantes según las
## decisiones. `contexto` (DatosFinales.contexto): "presentes" (epílogo), "todos_fragmentos" (variante del C con los 24) y
## "cartero". Sin contexto: ECO, PARCHE y LUCI (más BIT si se liberó).
static func final(id: String, decisiones: Dictionary, contexto: Dictionary = {}) -> Array[Dictionary]:
	var presentes: Array = contexto.get("presentes", _presentes_base(decisiones, id))
	var pasos: Array[Dictionary] = []
	match id:
		"a":
			pasos = _final_a(decisiones, presentes)
		"c":
			pasos = _final_c(presentes, bool(contexto.get("todos_fragmentos", false)), bool(contexto.get("cartero", false)))
		_:
			pasos = _final_b(decisiones, presentes)
	pasos.append({"t": "fundido", "a": 1.0, "s": 1.0})
	return pasos


static func _presentes_base(decisiones: Dictionary, id: String) -> Array:
	var lista: Array = DatosFinales.SIEMPRE.duplicate()
	if id == "c" or String(decisiones.get("bit", "")) == "liberar":
		lista.append(&"bit")
	return lista


## El Núcleo, igual en los tres finales (espejo): la Malla al fondo, compuertas, trono, ARCONTE de rodillas y NULL.
static func _nucleo(tono: Color, encendidas: float, grieta: Color) -> Array[Dictionary]:
	return [
		{"t": "fundido", "a": 1.0, "s": 0.0},
		{"t": "limpiar_terminal"},
		{"t": "fondo", "color": NUCLEO},
		{"t": "escenario", "id": &"nucleo", "tipo": &"nucleo", "tono": tono, "tono_b": AMBAR, "encendidas": encendidas, "luz": 0.9},
		{"t": "actor", "id": &"trono", "pos": Vector2(0, -24), "color": Color("#3a3a48"), "radio": 10.0},
		{"t": "escenario", "id": &"grieta", "tipo": &"grieta", "pos": Vector2(0, -24), "tono": grieta, "z": 1},
		{"t": "actor", "id": &"arconte", "pos": Vector2(28, -2), "radio": 9.0},
		{"t": "animar", "id": &"arconte", "prop": "scale", "valor": Vector2(1.0, 0.86), "s": 0.0},
		{"t": "luz", "actor": &"arconte", "color": ROJO, "escala": 1.8, "energia": 0.8, "esperar": false},
		{"t": "actor", "id": &"null", "pos": Vector2(0, 52)},
		{"t": "luz", "actor": &"null", "color": CIAN, "escala": 2.0, "energia": 0.9, "esperar": false},
		{"t": "camara", "pos": Vector2(0, 4), "zoom": 3.0, "s": 0.0},
		{"t": "fundido", "a": 0.0, "s": 0.9},
	]


## Cambio al Sótano: fuera los actores y decorados del Núcleo; farolillos encendidos (o no) y fila del epílogo.
static func _sotano(fondo: Color, tono: Color, encendidas: float) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = [{"t": "fundido", "a": 1.0, "s": 0.6}, {"t": "limpiar_terminal"}]
	for id: StringName in [&"null", &"arconte", &"trono", &"bit", &"nucleo", &"grieta", &"gc"]:
		pasos.append({"t": "quitar", "id": id})
	pasos.append_array([
		{"t": "fondo", "color": fondo},
		{"t": "escenario", "id": &"sotano", "tipo": &"sotano", "tono": tono, "encendidas": encendidas, "luz": 1.0},
		{"t": "camara", "pos": Vector2(0, 0), "zoom": 2.6, "s": 0.0},
		{"t": "fundido", "a": 0.0, "s": 0.8},
	])
	return pasos


## Epílogo: cada personaje presente entra en su sitio de la fila, la cámara va a él y dice su línea (distinta en A, B y C).
## A enciende un farolillo por personaje; B los apaga; C los deja encendidos. `propias` cambia la línea de alguno.
static func _epilogo(id_final: String, presentes: Array, propias: Dictionary = {}) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = []
	var orden: Array[StringName] = []
	for npc: StringName in DatosFinales.EPILOGO:
		if npc in presentes:
			orden.append(npc)
	for i: int in range(orden.size()):
		var npc: StringName = orden[i]
		var sitio: Vector2 = Vector2(EPILOGO_FILA.x + EPILOGO_FILA.y * i * 7.0 / maxf(orden.size() - 1, 1.0), EPILOGO_FILA.z)
		var tono: Color = DatosDialogos.PERSONAJES[npc]["color"]
		pasos.append_array([
			{"t": "actor", "id": npc, "pos": sitio, "alfa": 0.0, "radio": 4.0 if npc == &"bit" else 7.0},
			{"t": "animar", "id": npc, "prop": "modulate:a", "valor": 0.55 if id_final == "c" and npc == &"bit" else 1.0, "s": 0.3, "esperar": false},
			{"t": "luz", "actor": npc, "color": tono, "escala": 1.6, "energia": 0.9 if id_final != "b" else 0.6, "esperar": false},
			{"t": "camara", "pos": sitio + Vector2(0, -6), "zoom": EPILOGO_ZOOM, "s": 0.6},
			{"t": "linea", "quien": npc, "texto": propias.get(npc, DatosFinales.clave_epilogo(npc, id_final))},
		])
		match id_final:
			"a":
				pasos.append({"t": "escenario_animar", "id": &"sotano", "prop": "encendidas", "valor": 0.3 + 0.7 * (i + 1) / orden.size(), "s": 0.4, "esperar": false})
			"b":
				pasos.append({"t": "escenario_animar", "id": &"sotano", "prop": "encendidas", "valor": 1.0 - 0.85 * (i + 1) / orden.size(), "s": 0.4, "esperar": false})
				if npc == &"eco":
					# El precio del B: ECO se va.
					pasos.append({"t": "animar", "id": npc, "prop": "modulate:a", "valor": 0.0, "s": 0.8, "esperar": false})
	pasos.append({"t": "camara", "pos": Vector2(0, 10), "zoom": 2.4, "s": 1.2})
	return pasos


static func _final_a(decisiones: Dictionary, presentes: Array) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = _nucleo(CIAN, 0.12, AMBAR)
	pasos.append_array([
		{"t": "musica", "id": "final_a"},
		{"t": "rotulo", "texto": "FINAL_A_TITULO", "sub": "FINAL_A_SUB", "color": CIAN, "s": 3.0},
		{"t": "camara", "pos": Vector2(0, 14), "zoom": 3.6, "s": 1.4, "esperar": false},
		{"t": "mover", "id": &"null", "pos": Vector2(0, 24), "s": 1.0},
		{"t": "linea", "quien": &"null", "texto": "FINAL_A_1"},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_A_ARCONTE"},
		{"t": "linea", "quien": &"null", "texto": "FINAL_A_NULL_2"},
		# Se abre todo: compuertas, luces de la Malla; el trono se parte y ARCONTE se apaga (el precio del A).
		{"t": "sonido", "id": "puerta_abre"},
		{"t": "escenario_animar", "id": &"nucleo", "prop": "abierto", "valor": 1.0, "s": 2.2, "esperar": false},
		{"t": "escenario_animar", "id": &"nucleo", "prop": "encendidas", "valor": 1.0, "s": 2.8, "esperar": false},
		{"t": "escenario_animar", "id": &"grieta", "prop": "grieta", "valor": 1.0, "s": 0.5, "esperar": false},
		{"t": "sacudida", "f": 3.0, "s": 0.5, "esperar": false},
		{"t": "particulas", "id": "datos", "pos": Vector2(0, -30), "esperar": false},
		{"t": "animar", "id": &"arconte", "prop": "modulate", "valor": Color(0.35, 0.35, 0.45, 0.7), "s": 1.6},
		{"t": "terminal", "texto": "FINAL_A_APAGADO"},
		{"t": "animar", "id": &"arconte", "prop": "modulate:a", "valor": 0.0, "s": 0.8, "esperar": false},
		{"t": "camara", "pos": Vector2(0, -50), "zoom": 2.3, "s": 2.0, "esperar": false},
		{"t": "fx", "id": "onda", "pos": Vector2(0, -50), "color": CIAN, "esperar": false},
		{"t": "particulas", "id": "nivel", "pos": Vector2(0, -50)},
		{"t": "esperar", "s": 1.2},
	])
	# El Sótano, con la luz que entra: ECO, BIT si está y lo que pasó con los recuerdos.
	pasos.append_array(_sotano(CALIDO, AMBAR, 0.3))
	pasos.append_array([
		{"t": "actor", "id": &"eco", "pos": Vector2(-20, 8)},
		{"t": "luz", "actor": &"eco", "color": AMBAR, "escala": 2.0, "energia": 1.0, "esperar": false},
		{"t": "camara", "pos": Vector2(-10, 4), "zoom": 4.2, "s": 1.0, "esperar": false},
		{"t": "linea", "quien": &"eco", "texto": "FINAL_A_2"},
	])
	if &"bit" in presentes:
		pasos.append({"t": "actor", "id": &"bit", "pos": Vector2(8, 14), "radio": 4.0})
		pasos.append({"t": "linea", "quien": &"bit", "texto": "FINAL_A_BIT"})
	pasos.append({"t": "terminal", "texto": "FINAL_A_QUEMA" if String(decisiones.get("boveda", "")) == "quemar" else "FINAL_A_COPIA_1"})
	pasos.append({"t": "quitar", "id": &"eco"})
	pasos.append({"t": "quitar", "id": &"bit"})
	pasos.append({"t": "limpiar_terminal"})
	var propias: Dictionary = {}
	if String(decisiones.get("boveda", "")) != "quemar":
		propias[&"parche"] = "FINAL_A_COPIA_2"
	pasos.append_array(_epilogo("a", presentes, propias))
	pasos.append({"t": "terminal", "texto": "FINAL_A_FIN"})
	return pasos


static func _final_b(decisiones: Dictionary, presentes: Array) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = _nucleo(AMBAR, 1.0, AMBAR)
	pasos.append_array([
		{"t": "musica", "id": "final_b"},
		{"t": "rotulo", "texto": "FINAL_B_TITULO", "sub": "FINAL_B_SUB", "color": AMBAR, "s": 3.0},
		{"t": "camara", "pos": Vector2(0, -10), "zoom": 3.6, "s": 1.6, "esperar": false},
		# Espejo del A: NULL sube al trono en vez de bajar.
		{"t": "mover", "id": &"null", "pos": Vector2(0, -22), "s": 1.6},
		{"t": "fx", "id": "onda", "pos": Vector2(0, -24), "color": AMBAR, "esperar": false},
		{"t": "particulas", "id": "fuego", "pos": Vector2(0, -24), "esperar": false},
		{"t": "sacudida", "f": 3.0, "s": 0.5, "esperar": false},
		{"t": "escenario_animar", "id": &"nucleo", "prop": "haz", "valor": 1.0, "s": 0.8, "esperar": false},
		{"t": "animar", "id": &"null", "prop": "color", "valor": AMBAR, "s": 1.0, "esperar": false},
		{"t": "animar", "id": &"null", "prop": "modulate", "valor": Color(1.6, 1.2, 0.6), "s": 1.0},
		{"t": "linea", "quien": &"null", "texto": "FINAL_B_1"},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_B_ARCONTE"},
		{"t": "linea", "quien": &"null", "texto": "FINAL_B_NULL_2"},
		# Las luces de la Malla se apagan una a una y ARCONTE se borra (el precio del B: NULL hace lo que él hacía).
		{"t": "sonido", "id": "proceso"},
		{"t": "escenario_animar", "id": &"nucleo", "prop": "encendidas", "valor": 0.0, "s": 2.8, "esperar": false},
		{"t": "particulas", "id": "muerte", "pos": Vector2(28, -2), "esperar": false},
		{"t": "animar", "id": &"arconte", "prop": "modulate:a", "valor": 0.0, "s": 1.2},
		{"t": "terminal", "texto": "FINAL_B_BORRADO"},
		{"t": "camara", "pos": Vector2(0, -50), "zoom": 2.3, "s": 2.0, "esperar": false},
		{"t": "terminal", "texto": "FINAL_B_QUEMA" if String(decisiones.get("boveda", "")) == "quemar" else "FINAL_B_COPIA"},
		{"t": "esperar", "s": 0.8},
	])
	pasos.append_array(_sotano(SOTANO_FRIO, AMBAR, 1.0))
	pasos.append_array([
		{"t": "actor", "id": &"eco", "pos": Vector2(-20, 8)},
		{"t": "luz", "actor": &"eco", "color": AMBAR, "escala": 1.6, "energia": 0.7, "esperar": false},
		{"t": "camara", "pos": Vector2(-10, 4), "zoom": 4.2, "s": 1.0, "esperar": false},
		{"t": "linea", "quien": &"eco", "texto": "FINAL_B_2"},
	])
	if &"bit" in presentes:
		pasos.append({"t": "actor", "id": &"bit", "pos": Vector2(8, 14), "radio": 4.0})
		pasos.append({"t": "linea", "quien": &"bit", "texto": "FINAL_B_BIT"})
		pasos.append({"t": "linea", "quien": &"null", "texto": "FINAL_B_BIT_2"})
	pasos.append({"t": "quitar", "id": &"eco"})
	pasos.append({"t": "quitar", "id": &"bit"})
	pasos.append_array(_epilogo("b", presentes))
	pasos.append_array([
		{"t": "fondo", "color": Color.BLACK},
		{"t": "quitar", "id": &"sotano"},
		{"t": "esperar", "s": 1.0},
		{"t": "glitch", "f": 3.0, "s": 0.25, "esperar": false},
		{"t": "sonido", "id": "enemigo_aviso"},
		{"t": "terminal", "texto": "FINAL_B_3"},
		{"t": "terminal", "texto": "FINAL_B_4"},
	])
	return pasos


## Final verdadero: NULL no abre ni manda; devuelve a ARCONTE la pieza que se arrancó (BIT) y se entiende, a medias,
## quién recoge lo borrado (gc). Con los 24 fragmentos, además, el paquete del Cartero llega por fin.
static func _final_c(presentes: Array, todos_fragmentos: bool, cartero: bool) -> Array[Dictionary]:
	var pasos: Array[Dictionary] = _nucleo(CIAN, 0.1, CIAN)
	pasos.append_array([
		{"t": "musica", "id": "final_b"},
		{"t": "rotulo", "texto": "FINAL_C_TITULO", "sub": "FINAL_C_SUB", "color": BLANCO, "s": 3.4},
		{"t": "camara", "pos": Vector2(0, 8), "zoom": 3.6, "s": 1.4, "esperar": false},
		{"t": "mover", "id": &"null", "pos": Vector2(0, 22), "s": 1.0},
		{"t": "linea", "quien": &"null", "texto": "FINAL_C_1"},
		# BIT, que siguió a NULL hasta el Núcleo, se acerca a ARCONTE.
		{"t": "actor", "id": &"bit", "pos": Vector2(-90, 30), "radio": 4.0},
		{"t": "luz", "actor": &"bit", "color": LIMA, "escala": 1.6, "energia": 0.9, "esperar": false},
		{"t": "mover", "id": &"bit", "pos": Vector2(-12, 18), "s": 1.4},
		{"t": "linea", "quien": &"bit", "texto": "FINAL_C_2"},
		{"t": "terminal", "texto": "FINAL_C_3"},
		{"t": "terminal", "texto": "FINAL_C_4"},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_C_5"},
		{"t": "camara", "pos": Vector2(10, 6), "zoom": 5.0, "s": 1.2, "esperar": false},
		{"t": "linea", "quien": &"bit", "texto": "FINAL_C_6"},
		{"t": "esperar", "s": 1.0},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_C_7"},
		{"t": "limpiar_terminal"},
		# La pieza vuelve a su sitio (el precio del C: BIT deja el Sótano).
		{"t": "mover", "id": &"bit", "pos": Vector2(26, -6), "s": 0.9},
		{"t": "sonido", "id": "subir_nivel"},
		{"t": "destello", "color": CIAN, "s": 0.5, "esperar": false},
		{"t": "fx", "id": "onda", "pos": Vector2(28, -4), "color": CIAN, "esperar": false},
		{"t": "particulas", "id": "nivel", "pos": Vector2(28, -4), "esperar": false},
		{"t": "quitar", "id": &"bit"},
		{"t": "animar", "id": &"arconte", "prop": "modulate", "valor": Color(0.9, 1.4, 1.6), "s": 1.2, "esperar": false},
		{"t": "animar", "id": &"arconte", "prop": "scale", "valor": Vector2.ONE, "s": 1.2, "esperar": false},
		{"t": "luz", "pos": Vector2(28, -4), "color": CIAN, "escala": 3.0, "energia": 1.4, "s": 2.4, "esperar": false},
		{"t": "musica", "id": "final_a"},
		{"t": "escenario_animar", "id": &"nucleo", "prop": "encendidas", "valor": 1.0, "s": 3.0, "esperar": false},
		{"t": "escenario_animar", "id": &"nucleo", "prop": "mezcla", "valor": 0.5, "s": 3.0, "esperar": false},
		{"t": "escenario_animar", "id": &"nucleo", "prop": "abierto", "valor": 0.5, "s": 3.0, "esperar": false},
		{"t": "escenario_animar", "id": &"nucleo", "prop": "haz", "valor": 0.6, "s": 1.2, "esperar": false},
		{"t": "terminal", "texto": "FINAL_C_8"},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_C_9"},
		# Bloques de terminal cortos: a 150 % de texto caben en su caja (test_final_verdadero).
		{"t": "limpiar_terminal"},
		{"t": "terminal", "texto": "FINAL_C_10"},
		{"t": "terminal", "texto": "FINAL_C_11"},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_C_12"},
		{"t": "linea", "quien": &"null", "texto": "FINAL_C_13"},
		{"t": "limpiar_terminal"},
		# El giro: lo borrado no desaparecía; alguien lo recogía, y guardaba las copias de NULL.
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_C_14"},
		{"t": "camara", "pos": Vector2(0, 60), "zoom": 2.6, "s": 1.6, "esperar": false},
		{"t": "escenario", "id": &"gc", "tipo": &"gc", "pos": Vector2(74, 84), "tono": VIOLETA, "presencia": 0.0, "z": 0, "escala": 1.4},
		{"t": "sonido", "id": "glitch"},
		{"t": "escenario_animar", "id": &"gc", "prop": "presencia", "valor": 0.9, "s": 0.5},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_C_15"},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_C_16"},
		{"t": "linea", "quien": &"null", "texto": "FINAL_C_17"},
		{"t": "linea", "quien": &"arconte", "texto": "FINAL_C_18"},
		{"t": "susurro", "texto": "GC_C", "s": 2.2},
		{"t": "escenario_animar", "id": &"gc", "prop": "presencia", "valor": 0.0, "s": 0.3, "esperar": false},
		{"t": "glitch", "f": 2.0, "s": 0.3},
	])
	pasos.append_array(_sotano(CALIDO, CIAN, 1.0))
	pasos.append({"t": "escenario_animar", "id": &"sotano", "prop": "mezcla", "valor": 0.5, "s": 0.1, "esperar": false})
	pasos.append_array(_epilogo("c", presentes))
	if todos_fragmentos:
		# Premio al completista: el paquete que el Cartero nunca entregó llega a su destino (la copia de la ingeniera).
		pasos.append({"t": "terminal", "texto": "FINAL_C_EXTRA_1"})
		if cartero:
			pasos.append({"t": "linea", "quien": &"cartero", "texto": "FINAL_C_EXTRA_2"})
		else:
			pasos.append({"t": "terminal", "texto": "FINAL_C_EXTRA_2B"})
		pasos.append_array([
			{"t": "camara", "pos": Vector2(EPILOGO_FILA.x, EPILOGO_FILA.z - 6.0), "zoom": EPILOGO_ZOOM, "s": 0.8},
			{"t": "sonido", "id": "pagina"},
			{"t": "linea", "quien": &"eco", "texto": "FINAL_C_EXTRA_3"},
			{"t": "linea", "quien": &"eco", "texto": "FINAL_C_EXTRA_4"},
			{"t": "limpiar_terminal"},
		])
	pasos.append({"t": "terminal", "texto": "FINAL_C_FIN"})
	return pasos


## Créditos tras cualquier final. Ganar con 3 contratos añade su texto propio (GDD §14.5) y tener los 24
## fragmentos, la escena extra del Archivo (GDD §14.4). V2.2: tras el C, un aviso discreto de que hay algo después
## (el poscréditos va aparte, GuionesCine.poscreditos); tras A y B, la coda corta que insinúa que hay más.
static func creditos(tres_contratos: bool = false, todos_fragmentos: bool = false, id_final: String = "") -> Array[Dictionary]:
	var pasos: Array[Dictionary] = [{"t": "fondo", "color": Color.BLACK}, {"t": "fundido", "a": 0.0, "s": 0.3}]
	if id_final == "c":
		pasos.append({"t": "nota", "texto": "CREDITOS_AVISO_POS"})
	for clave: String in DatosDialogos.CREDITOS:
		pasos.append({"t": "titulo", "texto": clave, "s": 2.4})
	if tres_contratos:
		for clave: String in DatosDialogos.CREDITOS_CONTRATOS:
			pasos.append({"t": "titulo", "texto": clave, "s": 2.4})
	if todos_fragmentos and id_final != "c":
		pasos.append({"t": "limpiar_terminal"})
		for clave: String in DatosDialogos.ESCENA_EXTRA:
			pasos.append({"t": "terminal", "texto": clave})
	if id_final in ["a", "b"]:
		pasos.append_array(coda())
	return pasos


## Tras los créditos de A y B (5–8 s, sin spoilers): un objeto nuevo en la papelera y algo que lo mira.
static func coda() -> Array[Dictionary]:
	return [
		{"t": "limpiar_terminal"},
		{"t": "fondo", "color": Color.BLACK},
		{"t": "camara", "pos": Vector2(0, -16), "zoom": 4.0, "s": 0.0},
		{"t": "escenario", "id": &"gc", "tipo": &"gc", "pos": Vector2(0, 0), "tono": VIOLETA, "presencia": 0.0, "z": 0},
		{"t": "esperar", "s": 0.8},
		{"t": "terminal", "texto": "CODA_1"},
		{"t": "escenario_animar", "id": &"gc", "prop": "presencia", "valor": 0.8, "s": 0.6},
		{"t": "susurro", "texto": "CODA_GC", "s": 2.0},
		{"t": "glitch", "f": 2.0, "s": 0.3, "esperar": false},
		{"t": "escenario_animar", "id": &"gc", "prop": "presencia", "valor": 0.0, "s": 0.2},
		{"t": "esperar", "s": 0.6},
	]


## Poscréditos del final verdadero (≈25 s, saltable): la red de arriba (TESELA, 1.204 redes), gc, la copia de NULL que
## abre los ojos (secuela), «yo también dije no» (precuela) y un «continuará» honesto. `contexto`: "copias".
static func poscreditos(contexto: Dictionary = {}) -> Array[Dictionary]:
	var malla: Vector2 = EscenarioCine.centro_tesela(DatosFinales.MOSAICO_MALLA)
	var ojo: Vector2 = EscenarioCine.centro_tesela(DatosFinales.MOSAICO_OJO)
	return [
		{"t": "fundido", "a": 1.0, "s": 0.0},
		{"t": "limpiar_terminal"},
		{"t": "musica", "id": "menu"},
		{"t": "fondo", "color": POS_FONDO},
		{"t": "escenario", "id": &"mosaico", "tipo": &"mosaico", "tono": CIAN, "luz": 1.0, "presencia": 0.0},
		{"t": "camara", "pos": malla, "zoom": 9.0, "s": 0.0},
		{"t": "fundido", "a": 0.0, "s": 1.2},
		{"t": "terminal", "texto": "POS_1"},
		{"t": "terminal", "texto": "POS_2"},
		{"t": "camara", "pos": Vector2(-40, 0), "zoom": 1.7, "s": 4.0},
		{"t": "escenario", "id": &"gc", "tipo": &"gc", "pos": Vector2(-235, 120), "tono": VIOLETA, "presencia": 0.0, "z": 1, "escala": 2.4},
		{"t": "escenario_animar", "id": &"gc", "prop": "presencia", "valor": 1.0, "s": 0.8},
		{"t": "limpiar_terminal"},
		{"t": "linea", "quien": &"gc", "texto": "POS_3"},
		{"t": "linea", "quien": &"tesela", "texto": "POS_4"},
		{"t": "linea", "quien": &"gc", "texto": "POS_5", "args": [maxi(1, int(contexto.get("copias", 1)))]},
		{"t": "camara", "pos": ojo, "zoom": 7.0, "s": 1.4, "esperar": false},
		{"t": "sonido", "id": "teletransporte"},
		{"t": "escenario_animar", "id": &"mosaico", "prop": "presencia", "valor": 1.0, "s": 1.2},
		{"t": "linea", "quien": &"gc", "texto": "POS_6"},
		{"t": "glitch", "f": 2.5, "s": 0.3, "esperar": false},
		{"t": "fundido", "a": 1.0, "s": 0.8},
		{"t": "rotulo", "texto": "POS_CONTINUARA", "sub": "POS_TITULO", "color": CIAN, "s": 4.5},
	]


## Créditos desde el menú principal: los de siempre y el resumen de CREDITS.md (arte, sonido, motor).
static func creditos_menu() -> Array[Dictionary]:
	var pasos: Array[Dictionary] = [{"t": "musica", "id": "creditos"}]
	pasos.append_array(creditos())
	for clave: String in DatosDialogos.CREDITOS_MENU:
		pasos.append({"t": "titulo", "texto": clave, "s": 2.6})
	pasos.append({"t": "fundido", "a": 1.0, "s": 0.6})
	return pasos


## Todas las claves de texto de las cinemáticas (para la prueba de textos).
static func claves() -> Array[String]:
	var lista: Array[String] = ["CINE_SALTAR", "CINE_SALTAR_MANDO"]
	var todos: Dictionary = {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": true, "cartero": true, "copias": 3}
	var guiones: Array[Array] = [intro(), creditos(true, true), creditos_menu(), final("a", {"bit": "liberar", "boveda": "copiar"}), final("a", {"boveda": "quemar"}), final("b", {})]
	guiones.append_array([final("a", {"boveda": "copiar"}, todos), final("b", {"boveda": "quemar"}, todos), final("b", {"boveda": "copiar"}, todos),
		final("c", {}, todos), final("c", {}, {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": true, "cartero": false}),
		creditos(false, false, "a"), creditos(false, false, "c"), poscreditos(todos)])
	for id: StringName in DatosZonas.JEFES:
		guiones.append(jefe(id, "presentacion", 0))
		guiones.append(jefe(id, "presentacion", 1))
		guiones.append(jefe(id, "muerte", 0))
	for guion: Array in guiones:
		for paso: Dictionary in guion:
			for campo: String in ["texto", "sub"]:
				if paso.has(campo) and not String(paso[campo]) in lista:
					lista.append(paso[campo])
	return lista
