class_name VistaMapa
extends Control

## Dibujo del mapa de nodos del sector (GDD §14.1). Sirve para la pantalla completa (Tab / Select; PanelPausa.mapa_sector)
## y para el minimapa de la HUD.
## V2.2: cada tipo de nodo tiene su FORMA dibujada por código (DatosMapa.FORMAS) con el icono del arte dentro: nunca se
## distinguen solo por el color. Caminos: recorrido = línea sólida, disponible = punteada animada, el resto tenue. Posición
## actual con marcador que late y «Estás aquí», visitados con marca, salas secretas descubiertas (grieta), cofres y llaves
## pendientes de las salas vistas, niebla (velo y volutas) más allá de la columna siguiente salvo con la antena, el nodo de
## meta del mapa o el comando ls. El jefe se señala siempre (es siempre el último nodo).
## En pantalla completa el foco va de nodo en nodo siguiendo los caminos (cruceta, flechas, WASD y stick izquierdo con
## repetición; el ratón enfoca al pasar por encima) y `foco_cambiado` alimenta el panel de detalle.
## Todo se dibuja en _draw con posiciones y estados en caché (se recalculan al cambiar el tamaño o el estado).

signal foco_cambiado(id: int)
signal leyenda_pedida
signal elegido(id: int)

var mapa: Dictionary = {}
var actual: int = 0
var visitados: Array = []
var revelado: bool = false
## Con rótulos y foco (pantalla completa) o solo formas (minimapa).
var detallado: bool = true
## Marcas de las salas ya vistas: {id: {"secreto": bool, "cofres": int, "llaves": int}} (ver anotar_sala).
var marcas: Dictionary = {}
## Nodo enfocado (pantalla completa).
var foco: int = 0
## Minimapa ampliado: algo más de detalle (iconos de todos los nodos visibles).
var ampliado: bool = false
const RADIO: float = 11.0
var _tiempo: float = 0.0
var _progreso: float = 1.0
var _col_sonada: int = -1
var _pos: Dictionary = {}
var _visibles: Dictionary = {}
var _estados: Dictionary = {}
var _camino: Array[Vector2i] = []
var _tam_cache: Vector2 = Vector2.ZERO
var _nav_dir: Vector2 = Vector2.ZERO
var _nav_reloj: float = 0.0
var _ping: float = 0.0
static var _fondo_mini: StyleBoxFlat


static func crear(flujo: Partida, completo: bool) -> VistaMapa:
	var vista: VistaMapa = VistaMapa.new()
	vista.process_mode = Node.PROCESS_MODE_ALWAYS
	vista.detallado = completo
	vista.refrescar(flujo)
	vista.foco = vista.actual
	vista._progreso = 0.0 if completo and Efectos.activados() else 1.0
	vista.custom_minimum_size = DatosMapa.VISTA_TAMANO if completo else DatosArte.HUD_MINIMAPA
	vista.mouse_filter = Control.MOUSE_FILTER_STOP if completo else Control.MOUSE_FILTER_IGNORE
	vista.focus_mode = Control.FOCUS_ALL if completo else Control.FOCUS_NONE
	vista.clip_contents = not completo
	return vista


## Vuelve a leer el mapa, la posición, los visitados, la niebla y las marcas de la partida (sin crear nada).
func refrescar(flujo: Partida) -> void:
	if is_instance_valid(flujo):
		mapa = flujo.mapa_sector()
		anotar_sala(flujo)
	actual = int(Juego.partida.get("nodo", 0))
	visitados = Juego.partida.get("visitados", []).duplicate()
	revelado = Exploracion.revelado()
	marcas = marcas_sector()
	_recalcular_estados()
	queue_redraw()


func _recalcular_estados() -> void:
	_visibles.clear()
	_estados.clear()
	_camino.clear()
	if mapa.is_empty():
		return
	var nodos: Dictionary = mapa["nodos"]
	var alcance: Dictionary = MapaSector.alcanzables(mapa, actual) if nodos.has(actual) else {}
	for id: int in nodos:
		_visibles[id] = MapaSector.visible(mapa, id, actual, visitados, revelado) or nodos[id]["tipo"] == &"jefe"
		_estados[id] = MapaSector.estado(mapa, id, actual, visitados, alcance)
	# Camino recorrido en orden (visitados se guarda en el orden de paso) hasta el nodo actual.
	var recorrido: Array = visitados.duplicate()
	recorrido.append(actual)
	for indice: int in range(recorrido.size() - 1):
		var desde: int = int(recorrido[indice])
		var hasta: int = int(recorrido[indice + 1])
		if nodos.has(desde) and hasta in nodos[desde]["salidas"]:
			_camino.append(Vector2i(desde, hasta))
	if not nodos.has(foco):
		foco = actual


## Estado de un nodo (actual, visitado, disponible, pendiente, perdido); &"" si no existe.
func estado_de(id: int) -> StringName:
	return _estados.get(id, &"")


## ¿Se ve el tipo del nodo (fuera de la niebla)?
func tipo_visible(id: int) -> bool:
	return bool(_visibles.get(id, false))


## Tipo que se dibuja: el real o «desconocido» bajo la niebla.
func tipo_mostrado(id: int) -> StringName:
	if mapa.is_empty() or not mapa["nodos"].has(id):
		return &"desconocido"
	return mapa["nodos"][id]["tipo"] if tipo_visible(id) else &"desconocido"


func _notification(que: int) -> void:
	if que == NOTIFICATION_RESIZED:
		_pos.clear()
		queue_redraw()


func _process(delta: float) -> void:
	if detallado:
		_repetir_navegacion(delta)
	if _ping > 0.0:
		_ping = maxf(0.0, _ping - delta)
	if not is_visible_in_tree():
		return
	if not Efectos.activados():
		if _progreso < 1.0:
			_progreso = 1.0
			queue_redraw()
		return
	_tiempo += delta
	if _progreso < 1.0:
		_progreso = minf(1.0, _progreso + delta / DatosArte.MAPA_REVELADO_DUR)
		var col_actual: int = floori(_progreso * float(DatosMapa.COLUMNA_JEFE + 1))
		if col_actual > _col_sonada and col_actual <= DatosMapa.COLUMNA_JEFE:
			_col_sonada = col_actual
			Sonido.sfx(&"menu_mover", null, 0.9 + float(col_actual) * 0.06)
	queue_redraw()


# --- Posiciones ---

func _margenes() -> Vector4:
	# izquierda, arriba, derecha, abajo (arriba deja sitio a «Estás aquí»; abajo, a los rótulos).
	if detallado:
		return Vector4(8.0, 52.0, 8.0, 36.0)
	return Vector4(10.0, 10.0, 10.0, 10.0)


## Posición en el control de un nodo: columnas a lo ancho; los opcionales a media columna, bajo su padre.
func posicion(nodo: Dictionary) -> Vector2:
	var id: int = int(nodo["id"])
	if _tam_cache != size:
		_pos.clear()
		_tam_cache = size
	if _pos.has(id):
		return _pos[id]
	var m: Vector4 = _margenes()
	var ancho: float = maxf(1.0, size.x - m.x - m.z)
	var alto: float = maxf(1.0, size.y - m.y - m.w)
	var columnas: float = DatosMapa.COLUMNA_JEFE + 1
	var x: float = m.x + (float(nodo["col"]) + (0.5 if nodo["opcional"] else 0.0) + 0.5) / columnas * ancho
	var carril: float = float(nodo["carril"]) + (0.5 if nodo["opcional"] else 0.0)
	var y: float = m.y + carril / (float(DatosMapa.CARRILES_MAX) - 0.5) * alto
	var punto: Vector2 = Vector2(x, y)
	_pos[id] = punto
	return punto


func _lado_nodo(id: int) -> float:
	if detallado:
		return DatosMapa.VISTA_NODO * (1.12 if id == actual else 1.0)
	var base: float = DatosMapa.VISTA_NODO_MINI * (1.35 if ampliado else 1.0)
	if id == actual:
		return base * 1.6
	if estado_de(id) == &"disponible" or mapa["nodos"][id]["tipo"] == &"jefe":
		return base * 1.4
	return base


# --- Navegación (pantalla completa) ---

func _gui_input(evento: InputEvent) -> void:
	if not detallado or mapa.is_empty():
		return
	if evento is InputEventMouseMotion:
		var cerca: int = nodo_en((evento as InputEventMouseMotion).position)
		if cerca >= 0:
			enfocar(cerca)
		return
	if evento is InputEventMouseButton and evento.is_pressed() and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var tocado: int = nodo_en((evento as InputEventMouseButton).position)
		if tocado >= 0:
			enfocar(tocado)
			elegir()
			accept_event()
		return
	var direccion: Vector2 = _direccion_de(evento)
	if direccion != Vector2.ZERO:
		accept_event()
		# El stick se lee en _process con repetición (sus eventos llegan a chorro); teclas y cruceta, aquí.
		if evento is InputEventJoypadMotion:
			return
		mover_foco(direccion)
		_nav_dir = direccion
		_nav_reloj = DatosMapa.NAV_RETARDO
		return
	if evento.is_action_pressed("ui_accept"):
		accept_event()
		elegir()
	elif evento.is_action_pressed("interactuar"):
		accept_event()
		leyenda_pedida.emit()


static func _direccion_de(evento: InputEvent) -> Vector2:
	if evento.is_action_pressed("ui_right") or (evento is InputEventKey and evento.is_action_pressed("mover_der")):
		return Vector2.RIGHT
	if evento.is_action_pressed("ui_left") or (evento is InputEventKey and evento.is_action_pressed("mover_izq")):
		return Vector2.LEFT
	if evento.is_action_pressed("ui_up") or (evento is InputEventKey and evento.is_action_pressed("mover_arriba")):
		return Vector2.UP
	if evento.is_action_pressed("ui_down") or (evento is InputEventKey and evento.is_action_pressed("mover_abajo")):
		return Vector2.DOWN
	return Vector2.ZERO


## Dirección que se mantiene pulsada (cruceta, flechas o stick izquierdo) según el estado de Input.
static func direccion_mantenida() -> Vector2:
	if Input.is_action_pressed("ui_right"):
		return Vector2.RIGHT
	if Input.is_action_pressed("ui_left"):
		return Vector2.LEFT
	if Input.is_action_pressed("ui_up"):
		return Vector2.UP
	if Input.is_action_pressed("ui_down"):
		return Vector2.DOWN
	return Vector2.ZERO


## Repetición al mantener una dirección; el stick mueve al inclinarlo (una vez) y repite igual que la cruceta.
func _repetir_navegacion(delta: float) -> void:
	if not has_focus():
		_nav_dir = Vector2.ZERO
		return
	var direccion: Vector2 = direccion_mantenida()
	if direccion == Vector2.ZERO:
		_nav_dir = Vector2.ZERO
		return
	if direccion != _nav_dir:
		_nav_dir = direccion
		_nav_reloj = DatosMapa.NAV_RETARDO
		mover_foco(direccion)
		return
	_nav_reloj -= delta
	if _nav_reloj <= 0.0:
		_nav_reloj = DatosMapa.NAV_REPETICION
		mover_foco(direccion)


## Mueve el foco al nodo conectado (salida o entrada) que mejor sigue la dirección; arriba/abajo sin camino en esa
## dirección pasa al nodo más cercano de la misma columna. Devuelve si cambió; el foco nunca se pierde.
func mover_foco(direccion: Vector2) -> bool:
	if mapa.is_empty():
		return false
	var nodos: Dictionary = mapa["nodos"]
	if not nodos.has(foco):
		foco = actual
	var origen: Vector2 = _pos_logica(nodos[foco])
	var vecinos: Array[int] = []
	vecinos.append_array(nodos[foco]["salidas"])
	vecinos.append_array(MapaSector.entradas(mapa, foco))
	var mejor: int = _mejor_en(vecinos, origen, direccion, DatosMapa.NAV_COSENO)
	if mejor < 0 and direccion.y != 0.0:
		mejor = _mejor_en(nodos.keys(), origen, direccion, 0.7)
	if mejor < 0:
		return false
	enfocar(mejor)
	return true


func _mejor_en(candidatos: Array, origen: Vector2, direccion: Vector2, coseno_min: float) -> int:
	var mejor: int = -1
	var mejor_nota: float = INF
	for candidato: Variant in candidatos:
		var id: int = int(candidato)
		if id == foco:
			continue
		var delta: Vector2 = _pos_logica(mapa["nodos"][id]) - origen
		if delta.length() < 0.001:
			continue
		var coseno: float = delta.normalized().dot(direccion)
		if coseno < coseno_min:
			continue
		var nota: float = delta.length() * (2.0 - coseno)
		if nota < mejor_nota:
			mejor_nota = nota
			mejor = id
	return mejor


## Posición independiente del tamaño (columnas y carriles) para navegar.
static func _pos_logica(nodo: Dictionary) -> Vector2:
	return Vector2(float(nodo["col"]) + (0.5 if nodo["opcional"] else 0.0), (float(nodo["carril"]) + (0.5 if nodo["opcional"] else 0.0)) * 0.8)


func enfocar(id: int) -> void:
	if mapa.is_empty() or not mapa["nodos"].has(id) or id == foco:
		return
	foco = id
	Sonido.sfx(&"menu_mover")
	foco_cambiado.emit(foco)
	queue_redraw()


## A / Intro / clic: resalta el nodo enfocado (el panel de detalle ya lo enseña).
func elegir() -> void:
	_ping = 0.5
	Sonido.sfx(&"menu_aceptar")
	elegido.emit(foco)
	queue_redraw()


## Nodo bajo un punto del control (o -1).
func nodo_en(punto: Vector2) -> int:
	if mapa.is_empty():
		return -1
	var mejor: int = -1
	var mejor_d: float = DatosMapa.VISTA_NODO * DatosMapa.RATON_RADIO
	for id: int in mapa["nodos"]:
		var distancia: float = posicion(mapa["nodos"][id]).distance_to(punto)
		if distancia <= mejor_d:
			mejor_d = distancia
			mejor = id
	return mejor


# --- Detalle del nodo (panel lateral) ---

## Textos del nodo `id`: {"tipo": tipo mostrado, "nombre", "estado", "lineas": PackedStringArray}.
func detalle(id: int) -> Dictionary:
	if mapa.is_empty() or not mapa["nodos"].has(id):
		return {"tipo": &"desconocido", "nombre": "?", "estado": "", "lineas": PackedStringArray()}
	var nodo: Dictionary = mapa["nodos"][id]
	var tipo: StringName = tipo_mostrado(id)
	var lineas: PackedStringArray = []
	if tipo == &"desconocido":
		lineas.append(tr("MAPA_DET_NIEBLA"))
	else:
		lineas.append(tr("MAPA_DESC_" + String(tipo).to_upper()))
		var premio: StringName = nodo.get("premio", &"")
		if premio != &"":
			lineas.append(tr("MAPA_DET_PREMIO") % tr("MAPA_PREMIO_" + String(premio).to_upper()))
		if tipo == &"desafio" and nodo.get("regla", &"") != &"":
			lineas.append(tr("MAPA_DET_REGLA") % Descripciones.texto("REGLA_" + String(nodo["regla"]).to_upper()))
		if tipo == &"tesoro" and bool(nodo.get("cerradura", false)):
			lineas.append(tr("MAPA_DET_CERRADURA"))
	var marca: Dictionary = marcas.get(id, {})
	if bool(marca.get("secreto", false)):
		lineas.append(tr("MAPA_DET_SECRETO"))
	if int(marca.get("cofres", 0)) > 0:
		lineas.append(tr("MAPA_DET_COFRES") % int(marca["cofres"]))
	if int(marca.get("llaves", 0)) > 0:
		lineas.append(tr("MAPA_DET_LLAVES") % int(marca["llaves"]))
	var nombre: String = tr(DatosMapa.ICONOS.get(tipo, "MAPA_DESCONOCIDO")) if tipo != &"desconocido" else tr("MAPA_DESCONOCIDO")
	return {"tipo": tipo, "nombre": nombre, "estado": tr("MAPA_ESTADO_" + String(estado_de(id)).to_upper()), "lineas": lineas}


## Sala x de 8 (camino mínimo) del sector.
func progreso() -> Vector2i:
	return Vector2i(visitados.size() + 1, DatosMapa.CAMINO_MINIMO)


# --- Marcas de las salas (secretos, cofres y llaves vistos) ---

## Anota en la partida lo visto en la sala actual: grieta rota (sala secreta descubierta) y cofres / llaves que quedan
## a la vista. Aditivo en el guardado: `mapa_marcas` = {"zona": n, "nodos": {"id": {...}}}; se rehace al cambiar de sector.
static func anotar_sala(flujo: Partida) -> void:
	if not is_instance_valid(flujo) or flujo.hub or not is_instance_valid(flujo.sala) or not flujo.modo.tiene_mapa():
		return
	var marcas_partida: Dictionary = Juego.partida.get("mapa_marcas", {})
	var zona: int = int(Juego.partida.get("zona", 1))
	if int(marcas_partida.get("zona", -1)) != zona or not marcas_partida.get("nodos", {}) is Dictionary:
		marcas_partida = {"zona": zona, "nodos": {}}
		Juego.partida["mapa_marcas"] = marcas_partida
	var grieta_rota: bool = false
	var hay_grieta: bool = false
	for objeto: Interactuable in flujo.sala.interactuables:
		if is_instance_valid(objeto) and objeto.tipo == &"grieta":
			hay_grieta = true
			grieta_rota = grieta_rota or objeto.roto_ya()
	var cofres: int = 0
	var llaves: int = 0
	for objeto: Interactuable in flujo.sala.interactuables:
		if not is_instance_valid(objeto) or objeto.usado or (objeto.oculto and hay_grieta and not grieta_rota):
			continue
		if objeto.tipo in [&"cofre", &"boveda"]:
			cofres += 1
		elif objeto.tipo == &"llave":
			llaves += 1
	var nueva: Dictionary = {"secreto": grieta_rota, "cofres": cofres, "llaves": llaves}
	var clave: String = str(int(Juego.partida.get("nodo", 0)))
	var nodos: Dictionary = marcas_partida["nodos"]
	if nodos.get(clave, {}) != nueva:
		nodos[clave] = nueva


## Marcas del sector actual con ids enteros (vacío si son de otro sector).
static func marcas_sector() -> Dictionary:
	var marcas_partida: Dictionary = Juego.partida.get("mapa_marcas", {})
	var resultado: Dictionary = {}
	if int(marcas_partida.get("zona", -1)) != int(Juego.partida.get("zona", 1)) or not marcas_partida.get("nodos", {}) is Dictionary:
		return resultado
	var nodos: Dictionary = marcas_partida["nodos"]
	for clave: Variant in nodos:
		var fila: Variant = nodos[clave]
		if fila is Dictionary:
			resultado[int(str(clave))] = {"secreto": bool((fila as Dictionary).get("secreto", false)),
				"cofres": int((fila as Dictionary).get("cofres", 0)), "llaves": int((fila as Dictionary).get("llaves", 0))}
	return resultado


# --- Dibujo ---

func _draw() -> void:
	if not detallado:
		_draw_fondo_mini()
	if mapa.is_empty():
		return
	if _pos.is_empty() or _tam_cache != size:
		_pos.clear()
		_tam_cache = size
	var nodos: Dictionary = mapa["nodos"]
	var animar: bool = detallado and _progreso < 1.0 and Efectos.activados()
	var total_cols: float = float(DatosMapa.COLUMNA_JEFE + 2)
	var grosor: float = (1.0 if detallado else 0.5) * (1.5 if Tema.contraste_alto else 1.0)
	# Caminos: primero los tenues, luego los disponibles y encima los recorridos.
	for capa: int in range(3):
		for id: int in nodos:
			var nodo_a: Dictionary = nodos[id]
			var p1: Vector2 = posicion(nodo_a)
			for siguiente: int in nodo_a["salidas"]:
				var estilo: StringName = _estilo_camino(id, siguiente)
				var orden: int = 2 if estilo == &"visitado" else (1 if estilo == &"disponible" else 0)
				if orden != capa:
					continue
				var frac: float = 1.0
				if animar:
					var col_a: float = float(nodo_a["col"]) + (0.45 if nodo_a["opcional"] else 0.0)
					frac = clampf((_progreso - (col_a / total_cols + 0.08)) / 0.18, 0.0, 1.0)
					if frac <= 0.0:
						continue
				var p2: Vector2 = p1.lerp(posicion(nodos[siguiente]), frac)
				dibujar_camino(self, p1, p2, estilo, _tiempo, grosor)
	_draw_niebla()
	for id: int in nodos:
		var nodo: Dictionary = nodos[id]
		var frac_nodo: float = 1.0
		if animar:
			var col_n: float = float(nodo["col"]) + (0.45 if nodo["opcional"] else 0.0)
			frac_nodo = clampf((_progreso - col_n / total_cols) / 0.22, 0.0, 1.0)
			if frac_nodo <= 0.0:
				continue
		var rebote: float = 1.0 if frac_nodo >= 1.0 else frac_nodo + sin(frac_nodo * PI) * 0.25
		_draw_nodo(id, posicion(nodo), _lado_nodo(id) * rebote)
	if detallado and nodos.has(foco):
		_draw_foco(posicion(nodos[foco]), _lado_nodo(foco))
	if nodos.has(actual):
		_draw_actual(posicion(nodos[actual]), _lado_nodo(actual))


func _estilo_camino(desde: int, hasta: int) -> StringName:
	if Vector2i(desde, hasta) in _camino:
		return &"visitado"
	if not tipo_visible(desde) or not tipo_visible(hasta):
		return &"niebla"
	if desde == actual:
		return &"disponible"
	return &"bloqueado"


## Velo de la niebla: degradado desde la primera columna oculta hasta el final, con volutas sobre los nodos ocultos.
func _draw_niebla() -> void:
	var primera_x: float = INF
	var ocultos: Array[int] = []
	for id: int in mapa["nodos"]:
		if not tipo_visible(id):
			ocultos.append(id)
			primera_x = minf(primera_x, posicion(mapa["nodos"][id]).x)
	if ocultos.is_empty():
		return
	var media_col: float = size.x / float(DatosMapa.COLUMNA_JEFE + 1) * 0.5
	var x0: float = maxf(0.0, primera_x - media_col * 1.2)
	var x1: float = maxf(x0 + 1.0, primera_x - media_col * 0.2)
	var alfa: float = DatosMapa.NIEBLA_ALFA * (0.7 if detallado else 0.5)
	var color: Color = Color(DatosMapa.NIEBLA_COLOR, alfa)
	var transparente: Color = Color(DatosMapa.NIEBLA_COLOR, 0.0)
	draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, size.y), Vector2(x0, size.y)]),
		PackedColorArray([transparente, color, color, transparente]))
	draw_rect(Rect2(x1, 0.0, maxf(0.0, size.x - x1), size.y), color)
	# Rayas de estática que bajan despacio (solo con efectos).
	if Efectos.activados() and detallado:
		for raya: int in range(5):
			var y: float = fmod(_tiempo * 9.0 + float(raya) * size.y / 5.0, size.y)
			draw_line(Vector2(x1, y), Vector2(size.x, y), Color(Paleta.TINTA, 0.05), 1.0)
	var lado: float = DatosMapa.VISTA_NODO if detallado else DatosMapa.VISTA_NODO_MINI * 1.4
	for id: int in ocultos:
		var centro: Vector2 = posicion(mapa["nodos"][id])
		for voluta: int in range(DatosMapa.NIEBLA_VOLUTAS):
			var fase: float = _tiempo * 0.6 + float(id) * 1.3 + float(voluta) * 2.1
			var desvio: Vector2 = Vector2(cos(fase), sin(fase * 0.8)) * lado * 0.35
			draw_circle(centro + desvio, lado * (0.45 + 0.1 * float(voluta)), Color(DatosMapa.NIEBLA_COLOR.lightened(0.15), 0.22))


func _draw_nodo(id: int, centro: Vector2, lado: float) -> void:
	var tipo: StringName = tipo_mostrado(id)
	var estado: StringName = estado_de(id)
	var color: Color = DatosMapa.COLORES.get(tipo, Paleta.BORDE.lightened(0.3)) if tipo != &"desconocido" else DatosMapa.NIEBLA_COLOR.lightened(0.45)
	var relleno: Color = Color(Paleta.FONDO, 0.92)
	if estado == &"visitado":
		color = color.darkened(0.4)
	elif estado == &"perdido":
		color = Color(color.darkened(0.55), 0.7)
	var con_icono: bool = detallado or ampliado or estado in [&"actual", &"disponible"] or tipo == &"jefe"
	dibujar_nodo(self, tipo, centro, lado, color, relleno, con_icono, 0.55 if estado == &"visitado" else 1.0)
	if estado == &"visitado":
		dibujar_marca(self, &"m_visitado", centro + Vector2(lado * 0.42, -lado * 0.42), lado * (0.45 if detallado else 0.6))
	var marca: Dictionary = marcas.get(id, {})
	var badge: float = lado * (0.42 if detallado else 0.7)
	if bool(marca.get("secreto", false)):
		dibujar_marca(self, &"m_secreto", centro + Vector2(lado * 0.45, lado * 0.42), badge)
	if detallado and int(marca.get("cofres", 0)) > 0:
		dibujar_marca(self, &"m_cofre", centro + Vector2(-lado * 0.45, lado * 0.42), badge)
	if detallado and int(marca.get("llaves", 0)) > 0:
		dibujar_marca(self, &"m_llave", centro + Vector2(-lado * 0.45, -lado * 0.42), badge)
	if detallado:
		var texto: String = tr(DatosMapa.ICONOS.get(tipo, "?")) if tipo != &"desconocido" else "?"
		var tam: int = Tema.tamano_letra(DatosMapa.VISTA_LETRA)
		var tinta: Color = Paleta.TINTA if estado in [&"actual", &"disponible"] or id == foco else color.lerp(Paleta.TINTA, 0.35)
		_texto_centrado(texto, Vector2(centro.x, centro.y + lado * 0.5 + float(tam) + 2.0), tam, tinta)


func _draw_actual(centro: Vector2, lado: float) -> void:
	var latido: float = (0.5 + 0.5 * sin(_tiempo * 5.2)) if Efectos.activados() else 0.0
	var grosor: float = (2.5 if detallado else 1.5) * (1.4 if Tema.contraste_alto else 1.0)
	draw_arc(centro, lado * 0.62 + latido * (5.0 if detallado else 2.5), 0.0, TAU, 32, Color(Paleta.JUGADOR, 0.55 + 0.45 * (1.0 - latido)), grosor, true)
	if not detallado:
		return
	var tam: int = Tema.tamano_letra(DatosMapa.VISTA_LETRA)
	var flota: float = sin(_tiempo * 4.5) * 2.0 if Efectos.activados() else 0.0
	var punta: Vector2 = centro + Vector2(0.0, -lado * 0.62 - 6.0 + flota)
	draw_colored_polygon(PackedVector2Array([punta, punta + Vector2(-6.0, -8.0), punta + Vector2(6.0, -8.0)]), Paleta.JUGADOR)
	_texto_centrado(tr("MAPA_ESTAS_AQUI"), Vector2(centro.x, punta.y - 12.0), tam, Paleta.JUGADOR)


## Corchetes del nodo enfocado (y el pulso al elegirlo).
func _draw_foco(centro: Vector2, lado: float) -> void:
	var r: float = lado * 0.5 + 7.0
	var brazo: float = lado * 0.28
	var color: Color = Paleta.XP if not Tema.contraste_alto else Color.WHITE
	var ancho: float = 2.5 if not Tema.contraste_alto else 3.5
	for esquina: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = centro + esquina * r
		draw_polyline(PackedVector2Array([p - Vector2(esquina.x * brazo, 0.0), p, p - Vector2(0.0, esquina.y * brazo)]), color, ancho)
	if _ping > 0.0:
		draw_arc(centro, r + (0.5 - _ping) * 40.0, 0.0, TAU, 32, Color(color, _ping * 2.0), 2.0, true)


func _draw_fondo_mini() -> void:
	if _fondo_mini == null:
		_fondo_mini = StyleBoxFlat.new()
		_fondo_mini.bg_color = Color(Paleta.FONDO, 0.82)
		_fondo_mini.border_color = Color(Paleta.BORDE.lightened(0.2), 0.9)
		_fondo_mini.set_border_width_all(1)
		_fondo_mini.set_corner_radius_all(4)
	draw_style_box(_fondo_mini, Rect2(Vector2.ZERO, size))


func _texto_centrado(texto: String, base: Vector2, tam: int, color: Color) -> void:
	var fuente: Font = Tema.fuente()
	var ancho: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var punto: Vector2 = Vector2(base.x - ancho * 0.5, base.y)
	draw_string_outline(fuente, punto, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(Paleta.FONDO, 0.9))
	draw_string(fuente, punto, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


# --- Piezas de dibujo compartidas (mapa, minimapa y leyenda) ---

## Puntos del contorno de una forma (DatosMapa.FORMAS) de radio `r`.
static func puntos_forma(forma: StringName, centro: Vector2, r: float) -> PackedVector2Array:
	var puntos: PackedVector2Array = []
	match forma:
		&"cuadrado":
			for p: Vector2 in [Vector2(-0.82, -0.82), Vector2(0.82, -0.82), Vector2(0.82, 0.82), Vector2(-0.82, 0.82)]:
				puntos.append(centro + p * r)
		&"escudo":
			for p: Vector2 in [Vector2(-0.88, -0.85), Vector2(0.88, -0.85), Vector2(0.88, 0.15), Vector2(0.0, 1.0), Vector2(-0.88, 0.15)]:
				puntos.append(centro + p * r)
		&"corona":
			for p: Vector2 in [Vector2(-1.0, 0.75), Vector2(1.0, 0.75), Vector2(1.0, -0.65), Vector2(0.5, -0.1), Vector2(0.0, -1.0),
					Vector2(-0.5, -0.1), Vector2(-1.0, -0.65)]:
				puntos.append(centro + p * r)
		&"flecha":
			for p: Vector2 in [Vector2(-1.0, -0.8), Vector2(0.15, -0.8), Vector2(1.0, 0.0), Vector2(0.15, 0.8), Vector2(-1.0, 0.8),
					Vector2(-0.4, 0.0)]:
				puntos.append(centro + p * r)
		&"estrella":
			for i: int in range(10):
				var radio: float = r if i % 2 == 0 else r * 0.48
				puntos.append(centro + Vector2.from_angle(-PI * 0.5 + float(i) * PI / 5.0) * radio)
		&"nube":
			for i: int in range(20):
				var angulo: float = float(i) / 20.0 * TAU
				puntos.append(centro + Vector2.from_angle(angulo) * r * (0.84 + 0.16 * cos(angulo * 5.0)))
		_:
			var lados: int = {&"triangulo": 3, &"triangulo_inv": 3, &"rombo": 4, &"pentagono": 5, &"hexagono": 6, &"octogono": 8}.get(forma, 16)
			var giro: float = {&"triangulo": -PI * 0.5, &"triangulo_inv": PI * 0.5, &"rombo": 0.0, &"pentagono": -PI * 0.5,
				&"hexagono": 0.0, &"octogono": PI / 8.0}.get(forma, 0.0)
			var escala: float = 1.12 if lados == 3 else 1.0
			var bajar: Vector2 = Vector2(0.0, r * 0.18) if forma == &"triangulo" else (Vector2(0.0, -r * 0.18) if forma == &"triangulo_inv" else Vector2.ZERO)
			for i: int in range(lados):
				puntos.append(centro + bajar + Vector2.from_angle(giro + float(i) * TAU / float(lados)) * r * escala)
	return puntos


## Nodo de un tipo: forma rellena con su borde de color y el icono del arte dentro (o la letra si no carga).
static func dibujar_nodo(lienzo: CanvasItem, tipo: StringName, centro: Vector2, lado: float, color: Color, relleno: Color, con_icono: bool, brillo: float = 1.0) -> void:
	var forma: StringName = DatosMapa.FORMAS.get(tipo, &"circulo")
	var puntos: PackedVector2Array = puntos_forma(forma, centro, lado * 0.5)
	lienzo.draw_colored_polygon(puntos, relleno if con_icono else color.darkened(0.25))
	var cerrado: PackedVector2Array = puntos.duplicate()
	cerrado.append(puntos[0])
	lienzo.draw_polyline(cerrado, color, maxf(1.0, lado * 0.07) * (1.4 if Tema.contraste_alto else 1.0), true)
	if not con_icono:
		return
	var icono: Texture2D = Arte.icono(tipo, 32 if lado >= 24.0 else 16, "nodos")
	var tinte: Color = Color(brillo, brillo, brillo)
	if icono != null:
		var cara: float = lado * 0.58
		lienzo.draw_texture_rect(icono, Rect2(centro - Vector2.ONE * cara * 0.5, Vector2.ONE * cara), false, tinte)
	elif lado >= 14.0:
		var letra: String = DatosMapa.LETRAS.get(tipo, "?")
		var fuente: Font = ThemeDB.fallback_font
		var tam: int = maxi(DatosAccesibilidad.FUENTE_MINIMA, roundi(lado * 0.42))
		var medida: Vector2 = fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
		lienzo.draw_string(fuente, centro + Vector2(-medida.x * 0.5, float(tam) * 0.36), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color * tinte)


## Marca pequeña sobre un nodo: visitado (✓), sala secreta descubierta (grieta), cofre, llave o posición actual.
static func dibujar_marca(lienzo: CanvasItem, marca: StringName, centro: Vector2, lado: float) -> void:
	var r: float = lado * 0.5
	match marca:
		&"m_visitado":
			lienzo.draw_circle(centro, r, Color(Paleta.FONDO, 0.95))
			lienzo.draw_polyline(PackedVector2Array([centro + Vector2(-0.5, 0.0) * r, centro + Vector2(-0.1, 0.45) * r, centro + Vector2(0.55, -0.45) * r]),
				Paleta.XP, maxf(1.5, r * 0.3), true)
		&"m_secreto":
			lienzo.draw_circle(centro, r, Color(Paleta.FONDO, 0.95))
			lienzo.draw_arc(centro, r, 0.0, TAU, 16, DatosMapa.SALA_OCULTA, maxf(1.0, r * 0.18), true)
			lienzo.draw_polyline(PackedVector2Array([centro + Vector2(-0.15, -0.75) * r, centro + Vector2(0.2, -0.25) * r, centro + Vector2(-0.2, 0.1) * r,
				centro + Vector2(0.25, 0.4) * r, centro + Vector2(0.0, 0.75) * r]), DatosMapa.SALA_OCULTA, maxf(1.5, r * 0.25), true)
		&"m_cofre":
			lienzo.draw_circle(centro, r, Color(Paleta.FONDO, 0.95))
			var caja: Rect2 = Rect2(centro + Vector2(-0.6, -0.35) * r, Vector2(1.2, 0.85) * r)
			lienzo.draw_rect(caja, Paleta.DATOS)
			lienzo.draw_line(centro + Vector2(-0.6, -0.05) * r, centro + Vector2(0.6, -0.05) * r, Paleta.FONDO, maxf(1.0, r * 0.15))
		&"m_llave":
			lienzo.draw_circle(centro, r, Color(Paleta.FONDO, 0.95))
			lienzo.draw_arc(centro + Vector2(-0.3, 0.0) * r, r * 0.3, 0.0, TAU, 12, Paleta.BITS, maxf(1.0, r * 0.2), true)
			lienzo.draw_line(centro, centro + Vector2(0.7, 0.0) * r, Paleta.BITS, maxf(1.0, r * 0.2))
			lienzo.draw_line(centro + Vector2(0.45, 0.0) * r, centro + Vector2(0.45, 0.3) * r, Paleta.BITS, maxf(1.0, r * 0.2))
		&"m_actual":
			lienzo.draw_arc(centro, r * 0.9, 0.0, TAU, 24, Paleta.JUGADOR, maxf(1.5, r * 0.18), true)
			lienzo.draw_circle(centro, r * 0.4, Paleta.JUGADOR)


## Camino entre dos nodos: visitado (sólido), disponible (punteado que avanza), bloqueado (tenue) o bajo la niebla.
static func dibujar_camino(lienzo: CanvasItem, desde: Vector2, hasta: Vector2, estilo: StringName, tiempo: float, grosor: float) -> void:
	match estilo:
		&"visitado":
			lienzo.draw_line(desde, hasta, Paleta.JUGADOR, 3.5 * grosor, true)
		&"disponible":
			var largo: float = desde.distance_to(hasta)
			if largo < 1.0:
				return
			var rumbo: Vector2 = (hasta - desde) / largo
			var periodo: float = (DatosMapa.TRAZO + DatosMapa.HUECO) * maxf(0.6, grosor)
			var trazo: float = DatosMapa.TRAZO * maxf(0.6, grosor)
			var inicio: float = fmod(tiempo * DatosMapa.TRAZO_VELOCIDAD, periodo) - periodo
			while inicio < largo:
				var a: float = maxf(0.0, inicio)
				var b: float = minf(largo, inicio + trazo)
				if b > a:
					lienzo.draw_line(desde + rumbo * a, desde + rumbo * b, Paleta.TINTA, 2.5 * grosor, true)
				inicio += periodo
		&"bloqueado":
			lienzo.draw_line(desde, hasta, Color(Paleta.BORDE.lightened(0.25 if Tema.contraste_alto else 0.0), 0.6 if Tema.contraste_alto else 0.4), 1.5 * grosor, true)
		_:
			lienzo.draw_line(desde, hasta, Color(DatosMapa.NIEBLA_COLOR.lightened(0.3), 0.3), 1.2 * grosor, true)


## Muestra de la leyenda: un tipo de nodo, una marca o un estilo de camino, con el mismo dibujo que el mapa.
class IconoLeyenda extends Control:
	var clave: StringName = &"combate"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var centro: Vector2 = size * 0.5
		var lado: float = minf(size.x, size.y) * 0.85
		var texto: String = String(clave)
		if texto.begins_with("l_"):
			VistaMapa.dibujar_camino(self, Vector2(2.0, centro.y), Vector2(size.x - 2.0, centro.y), StringName(texto.substr(2)), 0.0, 0.8)
		elif texto.begins_with("m_"):
			VistaMapa.dibujar_marca(self, clave, centro, lado * 0.8)
		else:
			var color: Color = DatosMapa.COLORES.get(clave, DatosMapa.NIEBLA_COLOR.lightened(0.45))
			VistaMapa.dibujar_nodo(self, clave, centro, lado, color, Color(Paleta.FONDO, 0.92), true)


## Fila de ayuda con los glifos del dispositivo en uso (se rehace solo al cambiar de teclado a mando o de mando).
class AyudaMapa extends HBoxContainer:
	var _familia_vista: String = ""

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		alignment = BoxContainer.ALIGNMENT_CENTER
		add_theme_constant_override("separation", 6)
		rehacer()

	func _process(_delta: float) -> void:
		var familia: String = "%s:%d" % [String(Controles.familia_actual()), Ajustes.valores.get("teclas", {}).hash()]
		if familia != _familia_vista:
			rehacer()

	func rehacer() -> void:
		_familia_vista = "%s:%d" % [String(Controles.familia_actual()), Ajustes.valores.get("teclas", {}).hash()]
		for hijo: Node in get_children():
			remove_child(hijo)
			hijo.queue_free()
		if ControlHumano.mando_activo:
			_entrada([&"ui_left", &"mover_der"], "MAPA_AYUDA_MOVER")
		else:
			_entrada([], "MAPA_AYUDA_MOVER_TECLADO")
		_entrada([&"ui_accept"], "MAPA_AYUDA_DETALLE")
		_entrada([&"interactuar"], "MAPA_AYUDA_LEYENDA")
		_entrada([&"ui_cancel", &"mapa"], "MAPA_AYUDA_CERRAR")

	func _entrada(acciones: Array[StringName], clave_texto: String) -> void:
		for accion: StringName in acciones:
			var datos: Dictionary = Controles.icono_de(accion)
			var icono: TextureRect = TextureRect.new()
			icono.texture = datos["textura"]
			icono.custom_minimum_size = Vector2.ONE * 24.0
			icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(icono)
			var letra: String = String(datos["letra"])
			if not letra.is_empty():
				var etiqueta_letra: Label = Label.new()
				# Pulido v2.2: el ancho sale del texto ya traducido («E», no «TECLA_LETRA_E»: dejaba un hueco enorme) y la
				# tecla se estira bajo los nombres largos («Escape», «Enter») en vez de quedarse pequeña detrás.
				letra = TranslationServer.translate(letra) if letra.begins_with("TECLA_") else letra
				etiqueta_letra.text = letra
				etiqueta_letra.add_theme_font_size_override("font_size", 12)
				etiqueta_letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				etiqueta_letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				etiqueta_letra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				icono.add_child(etiqueta_letra)
				icono.custom_minimum_size.x = maxf(24.0, float(letra.length()) * 8.0 + 8.0)
				if icono.custom_minimum_size.x > 24.0:
					icono.stretch_mode = TextureRect.STRETCH_SCALE
		var nombre: Label = Label.new()
		nombre.text = TranslationServer.translate(clave_texto) + "   "
		nombre.add_theme_font_size_override("font_size", 13)
		nombre.add_theme_color_override("font_color", Paleta.TINTA.darkened(0.15))
		add_child(nombre)
