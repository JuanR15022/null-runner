class_name Hub
extends Node2D

## /dev/null (GDD §14.7): varias zonas unidas por pasillos que se abren con el progreso (DatosHub).
## Puestos: NPCs (ECO, LUCI, PARCHE, BIT y los 4 escondidos) y objetos (armario, Archivo, tablón, buzón, altar,
## Sobrecarga, mirador, gato). Solo detecta con quién se habla; la pantalla principal muestra el diálogo o el panel.
## Secretos: pared agrietada con la sala del desarrollador, gato que cambia de sitio y cartel según las muertes.

signal hablar(id: StringName)

var sala: Sala
var historia: Dictionary = Guardado.historia
var puestos: Dictionary[StringName, Node2D] = {}
var maniquies: Array[Enemigo] = []
var medidor: Label
var _reposo: float = 0.0
var _pista: Label
## Fase 6: la sala del desarrollador queda tapada (velo y créditos ocultos) hasta romper la pared agrietada.
var sala_dev_abierta: bool = false
var _velo_dev: Node2D
var _creditos: Array[Label] = []
var _nuevos: Dictionary[StringName, Label] = {}
## Daño a los maniquíes: [tiempo, cantidad] dentro de la ventana del medidor.
var _danos: Array[Vector2] = []
var _reloj: float = 0.0
var _cartel: Label
var _tablero: Figura
## V2.2: entradas a las zonas (zona → nodo): arco abierto (Sprite2D) o EntradaSellada con candado y cartel.
var entradas: Dictionary[StringName, Node2D] = {}
## V2.4: sprites de decoración alta y muebles del hub para evitar que cualquier rótulo los tape.
var decorados: Array[Sprite2D] = []


## Hub hecho por código: todo muro salvo las zonas abiertas, sus pasillos y la sala del desarrollador (cerrada por la grieta).
## V2-1: los muebles del atlas extra (DatosArte.MUEBLES_HUB) son sólidos (Tile.MUEBLE) y la decoración de la fila de arriba
## de cada zona también; ninguno a menos de 1 casilla de un puesto, del gato, de los maniquíes, de la grieta ni de los
## puntos clave, ni estrechando pasos (DatosSala.admite_objeto).
static func crear_datos(guardada: Dictionary = {}, meta: Dictionary = {}) -> DatosSala:
	var datos: DatosSala = DatosSala.new(DatosHub.TAMANO)
	datos.pintar(Rect2i(Vector2i.ZERO, DatosHub.TAMANO), DatosSala.Tile.PARED)
	var abiertas: Array[StringName] = DatosHub.abiertas(guardada, meta)
	for id: StringName in abiertas:
		var zona: Dictionary = DatosHub.ZONAS[id]
		var rect: Rect2i = zona["rect"]
		datos.pintar(rect, DatosSala.Tile.SUELO)
		var madre: StringName = zona.get("madre", &"")
		if madre != &"":
			_pasillo(datos, DatosHub.ZONAS[madre]["rect"], rect)
	datos.pintar(DatosHub.SALA_DEV_INTERIOR, DatosSala.Tile.SUELO)
	datos.grieta = DatosHub.GRIETA
	datos.oculta = DatosHub.SALA_DEV_INTERIOR
	datos.poner(DatosHub.GRIETA, DatosSala.Tile.PARED)
	var plaza: Rect2i = DatosHub.ZONAS[&"plaza"]["rect"]
	datos.entrada = plaza.position + Vector2i(2, plaza.size.y / 2)
	datos.puertas.assign([DatosHub.ZONAS[&"plaza"]["puestos"][&"portal"]])
	datos.apariciones.assign([plaza.get_center()])
	var protegidos: Array[Vector2i] = datos.puntos_clave()
	protegidos.append_array(sitios_protegidos())
	for id: StringName in abiertas:
		var rect: Rect2i = DatosHub.ZONAS[id]["rect"]
		for nombre: String in DatosArte.MUEBLES_HUB.get(id, {}):
			var sitio: Vector2i = rect.position + DatosArte.MUEBLES_HUB[id][nombre]
			if datos.admite_objeto(sitio, protegidos, true):
				datos.poner(sitio, DatosSala.Tile.MUEBLE)
	for id: StringName in abiertas:
		var rect: Rect2i = DatosHub.ZONAS[id]["rect"]
		for x: int in range(rect.position.x + 2, rect.end.x - 1, 4):
			# Solo contra la pared de arriba: nunca en la boca de un pasillo.
			var arriba: Vector2i = Vector2i(x, rect.position.y - 1)
			if datos.tile_en(arriba) == DatosSala.Tile.PARED and datos.admite_objeto(Vector2i(x, rect.position.y), protegidos, true):
				datos.poner(Vector2i(x, rect.position.y), DatosSala.Tile.DECORACION)
	return datos


## Casillas del hub que ningún objeto alto puede tapar ni rodear: puestos, sitios del gato, maniquíes, grieta y su frente.
static func sitios_protegidos() -> Array[Vector2i]:
	var lista: Array[Vector2i] = [DatosHub.GRIETA, DatosHub.GRIETA + Vector2i.RIGHT]
	for zona: StringName in DatosHub.ZONAS:
		for id: StringName in DatosHub.ZONAS[zona]["puestos"]:
			lista.append(DatosHub.ZONAS[zona]["puestos"][id])
	lista.append_array(DatosHub.GATO_SITIOS)
	lista.append_array(DatosHub.MANIQUIES)
	return lista


## Pasillo de dos casillas de ancho entre los centros de dos zonas alineadas.
static func _pasillo(datos: DatosSala, desde: Rect2i, hasta: Rect2i) -> void:
	var a: Vector2i = desde.get_center()
	var b: Vector2i = hasta.get_center()
	if a.x == b.x or absi(a.x - b.x) < absi(a.y - b.y):
		datos.pintar(Rect2i(a.x, mini(a.y, b.y), 2, absi(a.y - b.y) + 1), DatosSala.Tile.SUELO)
	else:
		datos.pintar(Rect2i(mini(a.x, b.x), a.y, absi(a.x - b.x) + 1, 2), DatosSala.Tile.SUELO)


## Puestos presentes según las zonas abiertas y el progreso.
static func presentes(guardada: Dictionary, meta: Dictionary = Juego.meta) -> Array[StringName]:
	var lista: Array[StringName] = []
	for zona: StringName in DatosHub.abiertas(guardada, meta):
		for id: StringName in DatosHub.ZONAS[zona]["puestos"]:
			if id in [&"portal", &"cartel"]:
				continue
			if id == &"sobrecarga" and not DatosMeta.sobrecarga_disponible():
				continue
			lista.append(id)
	return lista


func _ready() -> void:
	# Sus hijos (NPC, puestos, muebles) se ordenan por Y junto a NULL dentro de la sala (fase 4B).
	y_sort_enabled = true
	historia["visitas_hub"] = int(historia.get("visitas_hub", 0)) + 1
	for id: StringName in presentes(historia):
		var puesto: PuestoHub = PuestoHub.new()
		puesto.id = id
		puesto.historia = historia
		puesto.position = sala.datos.centro(_sitio(id))
		OrdenDibujo.preparar(puesto)
		add_child(puesto)
		puestos[id] = puesto
	var cartel: Label = Label.new()
	cartel.text = tr(DatosHub.cartel_muertes(Juego.meta))
	cartel.scale = Vector2.ONE * 0.4
	cartel.modulate = Paleta.TINTA
	# V2-pulido: el texto se parte en líneas a un ancho máximo (antes una línea larga se salía de la pantalla) y se
	# centra en el tablero. V2.4: caja legible y z_index de rótulos.
	cartel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	RotulosMundo.preparar(cartel)
	cartel.custom_minimum_size.x = maxf(40.0, DatosArte.CARTEL_HUB_ANCHO / cartel.scale.x - DatosArte.ROTULO_MARGEN.x * 2.0)
	cartel.position = sala.datos.centro(DatosHub.ZONAS[&"plaza"]["puestos"][&"cartel"]) - Vector2(30, 8)
	var tablero: Figura = Figura.crear(self, &"cartel", 4.0)
	if tablero != null:
		tablero.position += sala.datos.centro(DatosHub.ZONAS[&"plaza"]["puestos"][&"cartel"])
		tablero.z_index = DatosArte.Z_ENTIDADES
	add_child(cartel)
	_cartel = cartel
	_tablero = tablero
	_crear_entradas()
	_decorar()
	colocar_cartel()
	_crear_grieta()
	_crear_creditos()
	if puestos.has(&"bit"):
		var jardin: JardinBit = JardinBit.new()
		jardin.victorias = int(Juego.meta.get("victorias", 0))
		jardin.flores = mini(int(Juego.meta.get("victorias", 0)), DatosHub.JARDIN_MAXIMO)
		jardin.position = sala.datos.centro(DatosHub.ZONAS[&"rincon_bit"]["rect"].position + Vector2i(2, 7))
		add_child(jardin)
	if puestos.has(&"cuatro_cero_cuatro"):
		_crear_espejos()
	_pista = Label.new()
	_pista.text = tr("HUB_HABLAR")
	_pista.scale = Vector2.ONE * 0.45
	_pista.hide()
	RotulosMundo.preparar(_pista)
	add_child(_pista)
	marcar_comprables()
	separar_rotulos()


## V2-4: cartel NUEVO sobre el Armario (skins) y el portal (clases) cuando hay algo que se puede comprar por primera vez
## (se quita al abrir el panel: `DatosSkins.marcar_vistas`).
func marcar_comprables() -> void:
	var novedades: Array[String] = DatosSkins.novedades(historia, Juego.meta)
	for par: Array in [["skin:", &"armario"], ["clase:", &"portal"]]:
		var hay: bool = novedades.any(func(clave: String) -> bool: return clave.begins_with(String(par[0])))
		var clave_cartel: StringName = StringName("tienda_" + String(par[1]))
		if not hay or _nuevos.has(clave_cartel):
			continue
		# El portal no es un puesto (es la puerta de la sala): su sitio sale de DatosHub.
		var sitio: Vector2 = (puestos[par[1]] as Node2D).position if puestos.has(par[1]) else sala.datos.centro(_sitio(par[1]))
		if not puestos.has(par[1]) and par[1] != &"portal":
			continue
		var cartel: Label = Label.new()
		cartel.text = tr("HUB_NUEVO")
		cartel.scale = Vector2.ONE * 0.5
		cartel.modulate = DatosHub.NUEVO_COLOR
		cartel.position = sitio - Vector2(12, 34)
		RotulosMundo.preparar(cartel, Color(DatosHub.NUEVO_COLOR, DatosArte.ROTULO_BORDE_ALFA))
		add_child(cartel)
		_nuevos[clave_cartel] = cartel


## V2-4: quita el cartel NUEVO de la tienda (`&"armario"` o `&"portal"`) al abrir su panel.
func quitar_comprable(puesto: StringName) -> void:
	var clave: StringName = StringName("tienda_" + String(puesto))
	if _nuevos.has(clave):
		if is_instance_valid(_nuevos[clave]):
			_nuevos[clave].queue_free()
		_nuevos.erase(clave)


## V2-pulido + V2.4: cajas (globales) de lo que ningún rótulo del hub debe tapar: tablero, puestos, portal, arcos y muebles.
func cajas_interactuables() -> Array[Rect2]:
	var cajas: Array[Rect2] = []
	if is_instance_valid(_tablero):
		cajas.append(_tablero.caja())
	for id: StringName in puestos:
		var puesto: PuestoHub = puestos[id] as PuestoHub
		if puesto != null:
			cajas.append(puesto.figura.caja() if is_instance_valid(puesto.figura) else Rect2(puesto.global_position - Vector2.ONE * DatosSala.TILE * 0.5, Vector2.ONE * DatosSala.TILE))
	for puerta: Puerta in sala.puertas:
		if is_instance_valid(puerta):
			cajas.append(puerta.figura.caja() if is_instance_valid(puerta.figura) else Rect2(puerta.global_position - Vector2.ONE * DatosSala.TILE * 0.5, Vector2.ONE * DatosSala.TILE))
	for zona: StringName in entradas:
		var ent: Node2D = entradas[zona]
		if ent is Sprite2D:
			var spr: Sprite2D = ent as Sprite2D
			if spr.texture != null:
				cajas.append(Rect2(spr.global_position + spr.offset, spr.texture.get_size()))
		elif ent is EntradaSellada:
			var sellada: EntradaSellada = ent as EntradaSellada
			if is_instance_valid(sellada.arco) and sellada.arco.texture != null:
				cajas.append(Rect2(sellada.arco.global_position + sellada.arco.offset, sellada.arco.texture.get_size()))
			else:
				cajas.append(Rect2(sellada.global_position - Vector2(DatosSala.TILE, DatosSala.TILE * 2.0), Vector2(DatosSala.TILE * 2.0, DatosSala.TILE * 2.0)))
	for spr: Sprite2D in decorados:
		if is_instance_valid(spr) and spr.texture != null:
			cajas.append(Rect2(spr.global_position + spr.offset, spr.texture.get_size()))
	for maniqui: Maniqui in maniquies:
		if is_instance_valid(maniqui):
			cajas.append(maniqui.figura.caja() if is_instance_valid(maniqui.figura) else Rect2(maniqui.global_position - Vector2.ONE * DatosSala.TILE * 0.5, Vector2.ONE * DatosSala.TILE))
	return cajas


## V2-pulido (regla general): el cartel de bienvenida va centrado debajo del tablero; si ahí tocaría un interactuable,
## encima, a la derecha o a la izquierda (el primer sitio libre, con holgura). Sin sitio libre se queda debajo.
func colocar_cartel() -> void:
	if not is_instance_valid(_cartel):
		return
	var centro: Vector2 = sala.datos.centro(DatosHub.ZONAS[&"plaza"]["puestos"][&"cartel"])
	var base: Rect2 = _tablero.caja() if is_instance_valid(_tablero) else Rect2(centro - Vector2.ONE * DatosSala.TILE * 0.5, Vector2.ONE * DatosSala.TILE)
	var lado: Vector2 = Hub.caja_rotulo(_cartel).size
	var holgura: float = DatosArte.CARTEL_HUB_HOLGURA
	var candidatos: Array[Vector2] = [
		Vector2(base.get_center().x - lado.x * 0.5, base.end.y + holgura),
		Vector2(base.get_center().x - lado.x * 0.5, base.position.y - holgura - lado.y),
		Vector2(base.end.x + holgura, base.get_center().y - lado.y * 0.5),
		Vector2(base.position.x - holgura - lado.x, base.get_center().y - lado.y * 0.5),
	]
	var otras: Array[Rect2] = cajas_interactuables()
	var elegido: Vector2 = candidatos[0]
	for sitio: Vector2 in candidatos:
		var caja: Rect2 = Rect2(sitio, lado).grow(holgura)
		var libre: bool = true
		for otra: Rect2 in otras:
			libre = libre and not otra.intersects(caja)
		if libre:
			elegido = sitio
			break
	_cartel.global_position = elegido


## Rótulo del mundo del hub (cartel, nombres, NUEVO, medidor): por encima de personajes, decoración y muebles.
static func rotulo_encima(rotulo: Label) -> void:
	RotulosMundo.preparar(rotulo)


## Rótulos del mundo que no deben solaparse, en orden de prioridad: el cartel queda fijo y luego los nombres de los puestos
## y los carteles NUEVO.
func rotulos_mundo() -> Array[Label]:
	var lista: Array[Label] = []
	if is_instance_valid(_cartel):
		lista.append(_cartel)
	for id: StringName in puestos:
		var puesto: PuestoHub = puestos[id] as PuestoHub
		if puesto != null and is_instance_valid(puesto.nombre):
			lista.append(puesto.nombre)
	for zona: StringName in _nuevos:
		if is_instance_valid(_nuevos[zona]):
			lista.append(_nuevos[zona])
	if is_instance_valid(medidor):
		lista.append(medidor)
	return lista


## Caja (global) de un rótulo con su escala y su tamaño mínimo (el de su texto).
static func caja_rotulo(rotulo: Label) -> Rect2:
	return RotulosMundo.caja_de(rotulo)


## V2-1 + V2.4: cada rótulo evita obstáculos (arcos, muebles, puestos) y rótulos anteriores sin salirse del hub.
func separar_rotulos() -> void:
	var colocadas: Array[Rect2] = cajas_interactuables()
	var limites: Rect2 = RotulosMundo.limites_interiores(sala.datos) if is_instance_valid(sala) and sala.datos != null else Rect2()
	var primero: bool = true
	for rotulo: Label in rotulos_mundo():
		if primero and rotulo == _cartel:
			primero = false
			colocadas.append(caja_rotulo(rotulo).grow(DatosArte.ROTULO_SEPARACION))
			continue
		primero = false
		var caja: Rect2 = caja_rotulo(rotulo)
		var preferir_arriba: bool = rotulo in _nuevos.values()
		RotulosMundo.colocar_libre(rotulo, caja.position, colocadas, limites, preferir_arriba, DatosArte.ROTULO_SEPARACION)


func _sitio(id: StringName) -> Vector2i:
	if id == &"gato":
		return DatosHub.sitio_gato(historia)
	for zona: StringName in DatosHub.ZONAS:
		if DatosHub.ZONAS[zona]["puestos"].has(id):
			return DatosHub.ZONAS[zona]["puestos"][id]
	return sala.datos.entrada


func _crear_grieta() -> void:
	var grieta: Interactuable = Interactuable.new()
	grieta.tipo = &"grieta"
	grieta.celda = DatosHub.GRIETA
	grieta.position = sala.datos.centro(DatosHub.GRIETA)
	sala.agregar_interactuable(grieta)
	grieta.roto.connect(func(_objeto: Interactuable) -> void: abrir_sala_dev())


## Créditos jugables: nombres en el suelo de la sala del desarrollador. Ocultos (y la sala tapada por un velo
## oscuro) hasta romper la pared: antes se leían desde fuera.
func _crear_creditos() -> void:
	var interior: Rect2i = DatosHub.SALA_DEV_INTERIOR
	for indice: int in range(DatosDialogos.CREDITOS.size()):
		var linea: Label = Label.new()
		linea.text = tr(DatosDialogos.CREDITOS[indice])
		linea.scale = Vector2.ONE * 0.3
		linea.modulate = Paleta.XP
		linea.position = sala.datos.centro(interior.position + Vector2i(0, indice)) - Vector2(6, 6)
		linea.visible = false
		add_child(linea)
		_creditos.append(linea)
	var esquina: Vector2 = Vector2(interior.position) * DatosSala.TILE - Vector2.ONE * DatosSala.TILE
	# El velo no llega a la columna de la grieta (x = 29): la pared agrietada se ve.
	var lado: Vector2 = Vector2(interior.size + Vector2i(1, 2)) * DatosSala.TILE
	# V2.2: el velo se pinta con la misma pieza de muro macizo del hub (antes era un bloque negro en mitad del muro, que
	# delataba el secreto y parecía un fallo). Sin atlas de tiles (marcador) se mantiene el velo liso.
	var mapa: MapaSala = sala._mapa_sala
	var macizo: Vector2i = Vector2i(1, 1)
	if is_instance_valid(mapa) and not mapa.conjunto.is_empty() and mapa.get_cell_source_id(macizo) >= 0:
		var tapa: TileMapLayer = TileMapLayer.new()
		tapa.tile_set = mapa.tile_set
		tapa.collision_enabled = false
		for y: int in range(interior.position.y - 1, interior.end.y + 1):
			# Hasta la columna de la grieta incluida (su borde delataba la sala), salvo la propia pared agrietada.
			for x: int in range(interior.position.x - 1, interior.end.x + 1):
				if Vector2i(x, y) == DatosHub.GRIETA:
					continue
				tapa.set_cell(Vector2i(x, y), mapa.get_cell_source_id(macizo), mapa.get_cell_atlas_coords(macizo), mapa.get_cell_alternative_tile(macizo))
		_velo_dev = tapa
	else:
		var liso: Polygon2D = Polygon2D.new()
		liso.polygon = PackedVector2Array([esquina, esquina + Vector2(lado.x, 0), esquina + lado, esquina + Vector2(0, lado.y)])
		liso.color = DatosHub.VELO_DEV
		_velo_dev = liso
	_velo_dev.z_index = DatosArte.Z_VELO
	_velo_dev.z_as_relative = false
	add_child(_velo_dev)


## Abre la sala del desarrollador: el velo se funde y los créditos aparecen uno tras otro.
func abrir_sala_dev() -> void:
	if sala_dev_abierta:
		return
	sala_dev_abierta = true
	if is_inside_tree():
		Efectos.disparar(&"hub_sala_dev", self, sala.datos.centro(DatosHub.SALA_DEV_INTERIOR.get_center()))
	var animacion: Tween = create_tween()
	if is_instance_valid(_velo_dev):
		animacion.tween_property(_velo_dev, "modulate:a", 0.0, 0.6)
		animacion.tween_callback(_velo_dev.queue_free)
	for linea: Label in _creditos:
		linea.visible = true
		linea.modulate.a = 0.0
		animacion.tween_property(linea, "modulate:a", 1.0, 0.25)


## ¿Se ve algún crédito de la sala del desarrollador? (las pruebas lo consultan).
func creditos_visibles() -> bool:
	for linea: Label in _creditos:
		if linea.visible:
			return true
	return false


## Sala de espejos (404): maniquíes que no atacan y un medidor de daño por segundo.
func _crear_espejos() -> void:
	for celda: Vector2i in DatosHub.MANIQUIES:
		var maniqui: Maniqui = Maniqui.new()
		maniqui.objetivo = sala.jugador
		maniqui.position = sala.datos.centro(celda)
		add_child(maniqui)
		maniqui.salud.danado.connect(func(cantidad: float, _golpe: Golpe) -> void: _danos.append(Vector2(_reloj, cantidad)))
		maniquies.append(maniqui)
	medidor = Label.new()
	medidor.scale = Vector2.ONE * 0.4
	medidor.modulate = Paleta.XP
	medidor.text = tr("HUB_DPS") % 0.0
	medidor.position = sala.datos.centro(DatosHub.MANIQUIES[0]) + Vector2(-30, -26)
	Hub.rotulo_encima(medidor)
	add_child(medidor)


## Daño por segundo de los últimos DPS_VENTANA segundos contra los maniquíes.
func dps() -> float:
	var total: float = 0.0
	for dano: Vector2 in _danos:
		total += dano.y
	return total / DatosHub.DPS_VENTANA


## Cartel NUEVO sobre las zonas recién abiertas hasta que se pisan.
func marcar_nuevas() -> void:
	for id: Variant in historia.get("hub_nuevas", []):
		var zona: StringName = StringName(id)
		if not DatosHub.ZONAS.has(zona) or _nuevos.has(zona):
			continue
		var cartel: Label = Label.new()
		cartel.text = tr("HUB_NUEVO")
		cartel.scale = Vector2.ONE * 0.55
		cartel.modulate = DatosHub.NUEVO_COLOR
		cartel.position = sala.datos.centro(DatosHub.ZONAS[zona]["rect"].get_center()) - Vector2(16, 24)
		Hub.rotulo_encima(cartel)
		add_child(cartel)
		var letrero: Figura = Figura.crear(self, &"cartel_nuevo", 0.0)
		if letrero != null:
			# El sprite del cartel ya dice NUEVO: el texto queda como respaldo invisible y se borra con él.
			letrero.position = sala.datos.centro(DatosHub.ZONAS[zona]["rect"].get_center()) - Vector2(0, 26)
			letrero.z_as_relative = false
			letrero.z_index = DatosArte.Z_ROTULOS
			RotulosMundo.preparar(cartel, Color(DatosHub.NUEVO_COLOR, DatosArte.ROTULO_BORDE_ALFA), false)
			cartel.self_modulate.a = 0.0
			cartel.position = letrero.position - Vector2(16, 10)
			cartel.tree_exiting.connect(letrero.queue_free)
		else:
			RotulosMundo.preparar(cartel, Color(DatosHub.NUEVO_COLOR, DatosArte.ROTULO_BORDE_ALFA))
		_nuevos[zona] = cartel
	separar_rotulos()


func zona_de(pos: Vector2) -> StringName:
	var celda: Vector2i = Vector2i((pos - sala.global_position) / DatosSala.TILE)
	for id: StringName in DatosHub.ZONAS:
		if DatosHub.ZONAS[id]["rect"].has_point(celda):
			return id
	if DatosHub.SALA_DEV_INTERIOR.has_point(celda):
		return &"sala_dev"
	return &""


## Pausa breve tras cerrar un diálogo para que la misma tecla no lo vuelva a abrir.
func reposo() -> void:
	_reposo = DatosDialogos.SALTAR_MANTENER * 0.5


func cercano() -> StringName:
	var mejor: StringName = &""
	var distancia: float = DatosDialogos.RADIO_HABLAR
	for id: StringName in puestos:
		var actual: float = sala.jugador.global_position.distance_to(puestos[id].global_position)
		if actual <= distancia:
			mejor = id
			distancia = actual
	return mejor


func _physics_process(delta: float) -> void:
	_reloj += delta
	while not _danos.is_empty() and _danos[0].x < _reloj - DatosHub.DPS_VENTANA:
		_danos.pop_front()
	if is_instance_valid(medidor):
		medidor.text = tr("HUB_DPS") % dps()
	if not is_instance_valid(sala.jugador):
		return
	_pisar(zona_de(sala.jugador.global_position))
	var id: StringName = cercano()
	_pista.visible = id != &""
	if id != &"":
		_pista.reset_size()
		var ancho_pista: float = _pista.get_combined_minimum_size().x * _pista.scale.x
		var alto_pista: float = _pista.get_combined_minimum_size().y * _pista.scale.y
		_pista.position = puestos[id].position + Vector2(-ancho_pista * 0.5, -DatosSala.TILE * 1.4 - alto_pista)
	if _reposo > 0.0:
		_reposo -= delta
		return
	if id != &"" and sala.jugador.control.interaccion:
		reposo()
		hablar.emit(id)


## Al pisar una zona nueva se quita su cartel; la sala del desarrollador cuenta para su logro.
func _pisar(zona: StringName) -> void:
	if zona == &"sala_dev" and Logros.contador(historia, "sala_dev") == 0:
		Logros.sumar(historia, "sala_dev")
		Logros.comprobar(historia, Juego.meta)
		Eventos.publicar_aviso("HUB_SALA_DEV")
		if is_instance_valid(get_parent()) and get_parent().get_parent() is Partida:
			(get_parent().get_parent() as Partida).guardar_historia()
	if _nuevos.has(zona):
		var marcador: Label = _nuevos[zona]
		if is_instance_valid(marcador):
			Particulas.lanzar(self, &"datos", marcador.global_position)
		Sonido.sfx(&"recoger_datos")
		_nuevos[zona].queue_free()
		_nuevos.erase(zona)
		historia.get("hub_nuevas", []).erase(String(zona))


class PuestoHub extends Node2D:
	var id: StringName
	var historia: Dictionary
	var figura: Figura
	var nombre: Label

	func _ready() -> void:
		nombre = Label.new()
		nombre.text = tr(PuestoHub.rotulo(id))
		nombre.scale = Vector2.ONE * 0.4
		RotulosMundo.preparar(nombre)
		nombre.reset_size()
		nombre.position = Vector2(-nombre.get_combined_minimum_size().x * nombre.scale.x * 0.5, 9)
		add_child(nombre)
		figura = Figura.crear(self, PuestoHub.id_sprite(id), DatosArte.PIE_NPC)
		if figura == null:
			return
		if id == &"gato":
			figura.animar([&"sentado", &"dormido", &"caminar"][int(historia.get("visitas_hub", 0)) % 3])
		elif id == &"buzon":
			figura.animar(&"carta" if not historia.get("encargo", {}).is_empty() else &"vacio")
		elif id == &"sobrecarga":
			figura.animar(&"activa" if Juego.meta.get("sobrecarga", false) else &"apagada")
		var color: Color = DatosDialogos.PERSONAJES[id]["color"] if DatosDialogos.PERSONAJES.has(id) else Color(0, 0, 0, 0)
		Luces.crear(self, &"npc", Vector2(0, -8), color)

	## Sprite del puesto: el NPC con su id o el objeto (tablón, buzón, altar, telescopio...).
	static func id_sprite(clave: StringName) -> StringName:
		return DatosArte.PUESTOS_HUB.get(clave, clave)

	func reaccionar(efecto_id: StringName) -> void:
		if is_inside_tree():
			Efectos.disparar(efecto_id, get_parent(), global_position, Vector2.UP, figura)

	static func rotulo(clave: StringName) -> String:
		if DatosDialogos.PERSONAJES.has(clave):
			return DatosDialogos.PERSONAJES[clave]["nombre"]
		return "HUB_" + String(clave).to_upper()

	func _draw() -> void:
		if figura != null:
			# El interruptor pide redibujarse al cambiar: su sprite pasa a activa / apagada.
			if id == &"sobrecarga":
				figura.animar(&"activa" if Juego.meta.get("sobrecarga", false) else &"apagada")
			return
		match id:
			&"sobrecarga":
				var activa: bool = Juego.meta.get("sobrecarga", false)
				draw_rect(Rect2(-6, -8, 12, 16), Paleta.FONDO)
				draw_rect(Rect2(-6, -8, 12, 16), Paleta.ENEMIGO if activa else Color.DIM_GRAY, false, 2.0)
				draw_rect(Rect2(-3, -5 if activa else 1, 6, 4), Paleta.ENEMIGO if activa else Color.DIM_GRAY)
				return
			&"gato":
				draw_rect(Rect2(-4, -2, 8, 5), Paleta.TINTA)
				draw_rect(Rect2(-4, -5, 2, 3), Paleta.TINTA)
				draw_rect(Rect2(2, -5, 2, 3), Paleta.TINTA)
				draw_rect(Rect2(4, 0, 3, 1), Paleta.TINTA)
				return
			&"vista":
				var finales: Array = Juego.meta.get("finales", [])
				var cielo: Color = Color("#29f0ff") if DatosFinales.malla_viva(finales) else Color("#ffb02e")
				draw_rect(Rect2(-10, -8, 20, 12), Paleta.FONDO)
				draw_rect(Rect2(-10, -8, 20, 12), cielo, false, 1.5)
				for x: int in range(-8, 9, 4):
					draw_line(Vector2(x, 3), Vector2(x, -2 - absi(x) % 5), cielo, 1.0)
				return
		if not DatosDialogos.PERSONAJES.has(id):
			draw_rect(Rect2(-6, -6, 12, 12), Paleta.FONDO)
			draw_rect(Rect2(-6, -6, 12, 12), Paleta.XP, false, 1.5)
			return
		var color: Color = DatosDialogos.PERSONAJES[id]["color"]
		draw_circle(Vector2.ZERO, 7.0, Paleta.FONDO)
		draw_circle(Vector2.ZERO, 7.0, color, false, 2.0)
		draw_circle(Vector2(0, -1), 2.5, color)


## Jardín de píxeles de BIT: una flor por victoria.
class JardinBit extends Node2D:
	var flores: int = 0
	var victorias: int = 0
	var _figura: Figura

	func _ready() -> void:
		_figura = Figura.crear(self, &"jardin", 0.0)
		if _figura != null:
			_figura.position = Vector2(30, 4)
			_figura.fijar(&"etapas", JardinBit.etapa(flores))
		if flores > 0 and Efectos.activados():
			var pos: Vector2 = _figura.position if _figura != null else Vector2(30, 4)
			add_child(Particulas.ambiente(Rect2(pos - Vector2(20.0, 12.0), Vector2(40.0, 24.0)), Color("#b6ff3c")))
			Luces.crear(self, &"recompensa", pos)

	## Etapa del sprite del jardín (0 = semillas … 4 = florecido) según las flores.
	static func etapa(cuantas: int) -> int:
		return clampi(ceili(float(cuantas) / DatosHub.JARDIN_MAXIMO * 4.0), 0, 4)

	func _draw() -> void:
		if _figura != null:
			return
		for indice: int in range(flores):
			var punto: Vector2 = Vector2((indice % 8) * 9, -(indice / 8) * 9)
			draw_line(punto, punto + Vector2(0, -4), Color("#5dff8a"), 1.0)
			draw_rect(Rect2(punto + Vector2(-1.5, -7), Vector2(3, 3)), Color("#b6ff3c") if indice % 2 == 0 else Color("#ff6fd8"))


## Maniquí de la Sala de espejos: no se mueve, no ataca y no se rompe.
class Maniqui extends Enemigo:
	func _init() -> void:
		tipo = &"escaner"

	func _ready() -> void:
		super()
		salud.estadisticas.modificar(&"maniqui", &"vida_max", DatosHub.MANIQUI_VIDA)
		salud.vida = salud.maxima()
		salud.inmortal = true

	func _physics_process(delta: float) -> void:
		salud.avanzar(delta)
		salud.vida = salud.maxima()
		queue_redraw()

	func id_sprite() -> StringName:
		return &"maniqui"

	func pie_sprite() -> float:
		return DatosArte.PIE_NPC

	func crear_figura() -> void:
		super()
		if figura != null:
			figura.modulate = Color.WHITE

	func actualizar_figura() -> void:
		figura.animar(&"golpeado" if has_meta(&"destello") else &"quieto")

	func _al_recibir(cantidad: float, golpe: Golpe) -> void:
		super(cantidad, golpe)
		if figura != null:
			figura.balancear(golpe.direccion.x, 0.28)

	func dibujar_cuerpo(color: Color) -> void:
		draw_rect(Rect2(-6, -8, 12, 16), Paleta.FONDO)
		draw_rect(Rect2(-6, -8, 12, 16), color.lerp(Paleta.TINTA, 0.5), false, 1.5)


## Decoración del hub ampliado con el atlas extra (arcos de entrada, farolillos, alfombra de la Plaza y muebles por zona).
func _decorar() -> void:
	var atlas: Dictionary = Arte.atlas(&"hub_extra")
	var hoja: Texture2D = Arte.textura(String(atlas.get("ruta", "")))
	if hoja == null:
		return
	var piezas: Dictionary = atlas.get("piezas", {})
	for zona: StringName in DatosHub.abiertas(historia, Juego.meta):
		var rect: Rect2i = DatosHub.ZONAS[zona]["rect"]
		if piezas.has("farolillo_pie"):
			for esquina: Vector2i in [rect.position, Vector2i(rect.end.x - 1, rect.position.y)]:
				var pie: Vector2 = sala.datos.centro(esquina + Vector2i(0, 1)) + Vector2(0, DatosSala.TILE * 0.5)
				_pieza(hoja, piezas["farolillo_pie"], pie)
				Luces.crear(self, &"decoracion", pie - Vector2(0, DatosSala.TILE * 1.5), DatosArte.COLOR_FAROLILLO)
		for nombre: String in DatosArte.MUEBLES_HUB.get(zona, {}):
			if piezas.has(nombre):
				var sitio: Vector2i = DatosArte.MUEBLES_HUB[zona][nombre]
				_pieza(hoja, piezas[nombre], sala.datos.centro(rect.position + sitio) + Vector2(0, DatosSala.TILE * 0.5))
	if piezas.has("alfombra_1_1"):
		var plaza: Rect2i = DatosHub.ZONAS[&"plaza"]["rect"]
		var centro: Vector2i = plaza.get_center() - Vector2i(2, 1)
		for y: int in range(3):
			for x: int in range(5):
				var columna: int = 0 if x == 0 else (2 if x == 4 else 1)
				var nombre: String = "alfombra_%d_%d" % [columna, y]
				if piezas.has(nombre):
					# La alfombra va en el suelo: encima de los tiles (con -2 quedaba tapada) y debajo de todo lo demás.
					_pieza(hoja, piezas[nombre], sala.datos.centro(centro + Vector2i(x, y)) + Vector2(0, DatosSala.TILE * 0.5), DatosArte.Z_SUELO)
	if puestos.has(&"vista"):
		var ventanal: String = "mirador_ventanal_a" if DatosFinales.malla_viva(Juego.meta.get("finales", [])) else "mirador_ventanal_b"
		if piezas.has(ventanal):
			var mirador: Rect2i = DatosHub.ZONAS[&"mirador"]["rect"]
			_pieza(hoja, piezas[ventanal], sala.datos.centro(mirador.position + Vector2i(8, 0)) + Vector2(0, DatosSala.TILE * 1.5))


## V2.2: una entrada por zona, en el muro de su madre y sobre el hueco del pasillo: arco abierto si la zona existe y,
## si aún no (progreso), el mismo arco apagado con candado y un cartel que dice qué la abre. Ninguna puerta a ninguna parte.
func _crear_entradas() -> void:
	var atlas: Dictionary = Arte.atlas(&"hub_extra")
	var hoja: Texture2D = Arte.textura(String(atlas.get("ruta", "")))
	var piezas: Dictionary = atlas.get("piezas", {})
	for entrada: Dictionary in DatosHub.entradas(historia, Juego.meta):
		var zona: StringName = entrada["zona"]
		var pie: Vector2 = entrada["pie"]
		var arco: String = DatosArte.ARCOS_HUB.get(zona, "")
		var sprite: Sprite2D = _pieza(hoja, piezas[arco], pie) if hoja != null and piezas.has(arco) else null
		if bool(entrada["abierta"]):
			if sprite != null:
				entradas[zona] = sprite
			continue
		var sellada: EntradaSellada = EntradaSellada.new()
		sellada.zona = zona
		sellada.hub = self
		sellada.lado = entrada["lado"]
		sellada.position = pie
		add_child(sellada)
		if sprite != null:
			sprite.modulate = DatosHub.SELLADA_TINTE
			sellada.arco = sprite
		entradas[zona] = sellada


## V2.2: entrada a una zona que aún no existe: candado sobre el arco apagado y, al acercarse, cartel con lo que la abre.
class EntradaSellada extends Node2D:
	var zona: StringName
	var hub: Hub
	var arco: Sprite2D
	var cartel: Label
	## Lado del muro en el que está (el cartel se pone hacia dentro de la sala, donde nada lo tapa).
	var lado: Vector2i = Vector2i.UP

	func _ready() -> void:
		z_index = DatosArte.Z_ENCIMA
		z_as_relative = false
		cartel = Label.new()
		cartel.text = texto()
		cartel.scale = Vector2.ONE * 0.4
		cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cartel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		RotulosMundo.preparar(cartel, Color(DatosHub.SELLADA_METAL, DatosArte.ROTULO_BORDE_ALFA))
		cartel.custom_minimum_size.x = maxf(40.0, DatosArte.CARTEL_SELLADA_ANCHO / cartel.scale.x - DatosArte.ROTULO_MARGEN.x * 2.0)
		var ancho: float = DatosArte.CARTEL_SELLADA_ANCHO
		cartel.position = Vector2(-ancho * 0.5, 4.0)
		if lado == Vector2i.DOWN:
			cartel.position = Vector2(-ancho * 0.5, -DatosSala.TILE * 4.0)
		elif lado == Vector2i.LEFT:
			cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cartel.position = Vector2(DatosSala.TILE * 1.25, -DatosSala.TILE * 1.5)
		elif lado == Vector2i.RIGHT:
			cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cartel.position = Vector2(-DatosSala.TILE * 1.25 - ancho, -DatosSala.TILE * 1.5)
		cartel.modulate = DatosHub.SELLADA_METAL
		cartel.visible = false
		add_child(cartel)

	## «Sellado» y lo que abre la zona.
	func texto() -> String:
		return tr("HUB_SELLADA") + "\n" + tr(DatosHub.motivo_sellada(zona))

	func _physics_process(_delta: float) -> void:
		if hub == null or hub.sala == null or not is_instance_valid(hub.sala.jugador):
			return
		cartel.visible = hub.sala.jugador.global_position.distance_to(global_position + Vector2(0, -DatosSala.TILE)) <= DatosHub.RADIO_SELLADA

	## Hueco del arco tapado, dos barras cruzadas y un candado (el arco mide 32 x 32 con los pies en el origen).
	func _draw() -> void:
		draw_rect(Rect2(-9, -24, 18, 24), DatosHub.SELLADA_FONDO)
		var metal: Color = DatosHub.SELLADA_METAL
		draw_line(Vector2(-9, -22), Vector2(9, -2), metal.darkened(0.45), 2.0)
		draw_line(Vector2(9, -22), Vector2(-9, -2), metal.darkened(0.45), 2.0)
		draw_arc(Vector2(0, -15), 3.0, PI, TAU, 10, metal, 1.5)
		draw_rect(Rect2(-5, -15, 10, 8), metal)
		draw_rect(Rect2(-1, -13, 2, 4), DatosHub.SELLADA_FONDO)


## Una pieza del atlas extra con los pies (borde inferior) en `pie`.
func _pieza(hoja: Texture2D, rect: Array, pie: Vector2, capa: int = DatosArte.Z_ENTIDADES) -> Sprite2D:
	var region: AtlasTexture = AtlasTexture.new()
	region.atlas = hoja
	region.region = Rect2(float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3]))
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = region
	sprite.centered = false
	sprite.offset = Vector2(-float(rect[2]) * 0.5, -float(rect[3]))
	sprite.position = pie
	sprite.z_index = capa
	add_child(sprite)
	if capa >= DatosArte.Z_ENTIDADES:
		decorados.append(sprite)
	return sprite
