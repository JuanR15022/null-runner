class_name Modificadores
extends RefCounted

## Efectos de partida que vienen de pactos, eventos y atajos (GDD §14.2–14.3).
## Persistentes: Juego.partida["pactos"], "dano_extra", "vida_extra", "radio_zona", "fork_zona".
## Temporales: Juego.partida["efectos"] (id → salas que quedan; se descuentan al salir de cada sala).

const FUENTE: StringName = &"exploracion"


static func activo(id: StringName) -> bool:
	return int(Juego.partida.get("efectos", {}).get(String(id), 0)) > 0


static func pacto(id: StringName) -> bool:
	return String(id) in Juego.partida.get("pactos", [])


## Añade (o renueva) un efecto temporal: dura `salas` salas a partir de la siguiente (el número es real:
## la sala en la que se consigue no cuenta; ver entrar_sala y avanzar_sala).
static func agregar_temporal(id: StringName, salas: int) -> void:
	var efectos: Dictionary = Juego.partida.get_or_add("efectos", {})
	efectos[String(id)] = maxi(int(efectos.get(String(id), 0)), salas)


## Al entrar en una sala nueva: estos son los efectos que estuvieron activos en ella (los que se descuentan al salir).
static func entrar_sala() -> void:
	Juego.partida["efectos_sala"] = Juego.partida.get("efectos", {}).keys()


static func activo_en_sala(id: StringName) -> bool:
	return activo(id) and String(id) in Juego.partida.get("efectos_sala", [])


## Al salir de una sala: los efectos que estuvieron activos en ella pierden una sala; los ganados en ella no.
static func avanzar_sala() -> void:
	var efectos: Dictionary = Juego.partida.get_or_add("efectos", {})
	var en_sala: Array = Juego.partida.get("efectos_sala", [])
	for id: String in efectos.keys():
		if not id in en_sala:
			continue
		efectos[id] = int(efectos[id]) - 1
		if int(efectos[id]) <= 0:
			efectos.erase(id)
	Juego.partida["efectos_sala"] = []
	if not activo(&"prestada"):
		Juego.partida["prestada"] = ""


## Aplica al jugador recién creado todos los efectos de exploración vigentes.
static func aplicar(jugador: Jugador) -> void:
	var estadisticas: Estadisticas = jugador.estadisticas
	var zona: int = int(Juego.partida.get("zona", 1))
	var velocidad: float = 0.0
	var recibido: float = 0.0
	if pacto(&"prisa"):
		velocidad += DatosSecretos.PRISA_VELOCIDAD
	if int(Juego.partida.get("radio_zona", 0)) == zona:
		velocidad += DatosEventos.RADIO_VELOCIDAD
	if pacto(&"fragil"):
		recibido += DatosSecretos.FRAGIL_DANO_RECIBIDO
	if activo(&"inestable"):
		recibido += DatosSecretos.INESTABLE_DANO_RECIBIDO
	estadisticas.modificar(FUENTE, &"dano", 0.0, 1.0, float(Juego.partida.get("dano_extra", 0.0)))
	estadisticas.modificar(FUENTE, &"velocidad", 0.0, 1.0, velocidad)
	estadisticas.modificar(FUENTE, &"dano_recibido", 0.0, 1.0, recibido)
	estadisticas.modificar(&"exploracion_vida", &"vida_max", float(Juego.partida.get("vida_extra", 0.0)))
	estadisticas.modificar(&"exploracion_dash", &"dash_cargas", DatosSecretos.DASH_MENOS if pacto(&"dash_menos") else 0.0, 0.0 if activo(&"sin_dash") else 1.0)
	estadisticas.modificar(&"exploracion_bits", &"bits", 0.0, 0.0 if activo(&"sin_bits") else 1.0)
	jugador.salud.sin_curacion = activo(&"sin_curacion")
	var prestada: String = Juego.partida.get("prestada", "")
	if activo(&"prestada") and DatosClases.CLASES.has(StringName(prestada)):
		jugador._habilidad = load(DatosClases.CLASES[StringName(prestada)]["habilidad_script"]).new()
	if int(Juego.partida.get("fork_zona", 0)) == zona and not jugador.has_node(^"Clon"):
		var clon: Clon = Clon.new()
		clon.name = &"Clon"
		clon.jugador = jugador
		jugador.add_child(clon)
	if activo_en_sala(&"escolta") and not jugador.has_node(^"Escolta"):
		var escolta: Escolta = Escolta.new()
		escolta.name = &"Escolta"
		escolta.jugador = jugador
		jugador.add_child(escolta)


## Escala de vida y daño de los enemigos por los efectos vigentes.
static func escala_enemigos() -> float:
	return DatosSecretos.ENEMIGOS_DUROS if activo(&"enemigos_duros") else 1.0


## Precio de tienda con la maldición de inflación.
static func factor_precios() -> float:
	return (DatosSecretos.INFLACION if pacto(&"inflacion") else 1.0) * Contratos.factor_precios()


## Comando rm de la terminal: borra un tipo de enemigo de la siguiente sala de combate.
## El tipo borrado queda apuntado en la sala (`rm_sala`) para que al continuar en ella se vuelva a borrar.
static func filtrar_oleadas(sala: Sala) -> void:
	var tipo: StringName = StringName(Juego.partida.get("rm_tipo", ""))
	if tipo == &"":
		tipo = StringName(Juego.partida.get("rm_sala", ""))
	if tipo == &"" or not sala.tipo in [&"combate", &"elite", &"desafio"]:
		return
	var limpias: Array[Array] = []
	for mezcla: Array in sala.oleadas:
		var resto: Array = mezcla.filter(func(id: StringName) -> bool: return id != tipo)
		if not resto.is_empty():
			limpias.append(resto)
	sala.oleadas = limpias
	Juego.partida["rm_sala"] = String(tipo)
	Juego.partida["rm_tipo"] = ""


## Proceso huérfano escoltado (B-008): sigue a NULL una sala; si lo matan, se pierde el premio.
## Recibe las balas enemigas, los peligros y las áreas que lo tocan (está en el grupo del jugador con su propia Salud).
class Escolta extends Node2D:
	var jugador: Jugador
	var salud: Salud
	var frente: Vector2 = Vector2.RIGHT

	var _icono: Texture2D

	func _ready() -> void:
		position = DatosEventos.ESCOLTA_DESPLAZAMIENTO
		z_index = DatosArte.Z_ENTIDADES
		z_as_relative = false
		_icono = Arte.icono(&"proceso_huerfano", 16, "eventos")
		salud = Salud.new(Estadisticas.new({&"vida_max": DatosEventos.ESCOLTA_VIDA}))
		salud.muerto.connect(_al_morir)
		add_to_group(DatosCombate.GRUPO_JUGADOR)

	func _physics_process(delta: float) -> void:
		if salud.vida <= 0.0:
			return
		salud.avanzar(delta)
		var radio: float = DatosClases.RADIO * 0.7 + DatosCombate.PROYECTIL_RADIO
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
			var bala: Proyectil = nodo as Proyectil
			if bala.global_position.distance_to(global_position) <= radio:
				salud.recibir(bala.golpe.copia())
				bala.retirar()
		for nodo: Node in get_tree().get_nodes_in_group(&"peligros"):
			var peligro: Peligro = nodo as Peligro
			if peligro.tiempo >= peligro.aviso and peligro.amenaza(global_position):
				salud.recibir(peligro.golpe.copia())
		queue_redraw()

	func _al_morir(_golpe: Golpe) -> void:
		Juego.partida.get("efectos", {}).erase("escolta")
		Juego.partida.get_or_add("escoltas", []).append(false)
		Eventos.publicar_aviso("ESCOLTA_PERDIDA")
		remove_from_group(DatosCombate.GRUPO_JUGADOR)
		queue_free()

	func _draw() -> void:
		if _icono != null:
			draw_texture_rect(_icono, Rect2(-_icono.get_size() * 0.5, _icono.get_size()), false)
		else:
			draw_rect(Rect2(-4, -4, 8, 8), Paleta.FONDO)
			draw_rect(Rect2(-4, -4, 8, 8), Paleta.XP, false, 1.0)
		draw_rect(Rect2(-6, -8, 12 * salud.vida / salud.maxima(), 1.5), Paleta.XP)


## Clon del evento fork: sigue al jugador y golpea al enemigo más cercano con una parte de su daño.
## Comparte la vida con NULL (GDD §14.3): está en el grupo del jugador con su misma Salud, así que lo que
## golpea al clon (áreas, balas, peligros) lo recibe NULL.
class Clon extends Node2D:
	var jugador: Jugador
	var salud: Salud
	var frente: Vector2 = Vector2.RIGHT
	var _espera: float = DatosEventos.FORK_INTERVALO
	var _figura: Figura

	func _ready() -> void:
		position = DatosEventos.FORK_DESPLAZAMIENTO
		z_index = DatosArte.Z_ENTIDADES
		z_as_relative = false
		salud = jugador.salud
		add_to_group(DatosCombate.GRUPO_JUGADOR)
		_figura = Figura.crear(self, Arte.id_jugador(jugador.clase, jugador.arma), DatosArte.PIE_JUGADOR * 0.8)
		if _figura != null:
			_figura.scale = Vector2.ONE * 0.8
			_figura.modulate = Color(Paleta.JUGADOR, 0.6)

	## Balas enemigas y peligros que tocan al clon dañan a NULL.
	func recibir_amenazas() -> void:
		var radio: float = DatosClases.RADIO * 0.8 + DatosCombate.PROYECTIL_RADIO
		for nodo: Node in get_tree().get_nodes_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS):
			var bala: Proyectil = nodo as Proyectil
			if bala.global_position.distance_to(global_position) <= radio:
				var golpe: Golpe = bala.golpe.copia()
				golpe.direccion = bala.rumbo
				salud.recibir(golpe)
				bala.retirar()
		for nodo: Node in get_tree().get_nodes_in_group(&"peligros"):
			var peligro: Peligro = nodo as Peligro
			if peligro.tiempo >= peligro.aviso and peligro.amenaza(global_position):
				salud.recibir(peligro.golpe.copia())

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(jugador) or jugador.salud.vida <= 0.0:
			return
		recibir_amenazas()
		_espera -= delta
		if _espera > 0.0:
			return
		_espera = DatosEventos.FORK_INTERVALO
		var objetivo: Enemigo = jugador.mejoras.cercano(global_position, DatosEventos.FORK_RADIO)
		if objetivo == null:
			return
		var datos: Dictionary = jugador.datos_combate()
		var golpe: Golpe = Golpe.new(float(datos["dano"]) * jugador.estadisticas.obtener(&"dano") * DatosEventos.FORK_DANO, jugador)
		golpe.etiquetas.append(&"clon")
		golpe.direccion = global_position.direction_to(objetivo.global_position)
		objetivo.salud.recibir(golpe)
		queue_redraw()

	func _draw() -> void:
		if _figura != null:
			_figura.mirar(jugador.frente if is_instance_valid(jugador) else Vector2.RIGHT)
			_figura.animar(&"atacar" if _espera > DatosEventos.FORK_INTERVALO * 0.7 else &"quieto")
			return
		draw_circle(Vector2.ZERO, DatosClases.RADIO * 0.8, Color(Paleta.JUGADOR, 0.35))
		draw_circle(Vector2.ZERO, DatosClases.RADIO * 0.8, Paleta.JUGADOR, false, 1.0)
