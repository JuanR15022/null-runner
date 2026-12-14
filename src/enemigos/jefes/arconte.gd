extends Jefe

## ARCONTE: IA de mando. F1 radiales + rayos barridos; F2 copia la habilidad de la clase del jugador e invoca guardias;
## F3 "borrado": la arena se encoge, ondas concéntricas con hueco y 20 s de supervivencia antes del golpe final.

var supervivencia: float = 0.0
var camuflado: float = 0.0


func _init() -> void:
	id_jefe = &"arconte"


func _ready() -> void:
	super()
	salud.preparando.connect(_amplificar)


func _amplificar(golpe: Golpe) -> void:
	if etapa == Etapa.EXPUESTO:
		golpe.dano *= DatosJefes.EXPUESTO_DANO


func preparar_patron(id: StringName) -> void:
	if id == &"copia" and objetivo.clase == &"rootkit":
		camuflado = DatosClases.CAMUFLAJE_DURACION
	_decir_eco(id)


## V2.2: ARCONTE reacciona a tus decisiones (DatosJefes.ECOS) y, si traes a BIT y el Diario, duda (DatosJefes.DUDA_*).
func ciclo_actual() -> Array:
	var ciclo: Array = super()
	var decisiones: Dictionary = Juego.partida.get("decisiones", {})
	for eco: Dictionary in DatosJefes.ECOS:
		if fase == int(eco["fase"]) and String(decisiones.get(eco["decision"], "")) == String(eco["opcion"]):
			ciclo.append(eco["patron"])
	if fase >= 3 and duda():
		var indice: int = ciclo.find(DatosJefes.DUDA_SUSTITUYE)
		if indice >= 0:
			ciclo[indice] = DatosJefes.DUDA_PATRON
	return ciclo


## BIT liberado en esta partida y la serie del Diario completa (o muchos fragmentos): ARCONTE reconoce algo suyo.
static func duda() -> bool:
	if String(Juego.partida.get("decisiones", {}).get("bit", "")) != "liberar":
		return false
	var historia: Dictionary = Guardado.historia
	return String(DatosFinales.SERIE_CLAVE) in historia.get("series", []) or historia.get("fragmentos", []).size() >= DatosJefes.FRAGMENTOS_DUDA


## La primera vez que usa un patrón de eco, lo dice.
func _decir_eco(id: StringName) -> void:
	var linea: String = ""
	for eco: Dictionary in DatosJefes.ECOS:
		if eco["patron"] == id:
			linea = eco["linea"]
	if id == DatosJefes.DUDA_PATRON:
		linea = DatosJefes.DUDA_LINEA
	elif id == &"copia_arma":
		linea = DatosJefes.COPIA_ARMA_LINEA
	var dichas: Array = registro.get_or_add("lineas", [])
	if linea.is_empty() or linea in dichas:
		return
	dichas.append(linea)
	Eventos.publicar_aviso(linea)


func al_cambiar_fase() -> void:
	if fase >= 3 and supervivencia <= 0.0 and etapa != Etapa.EXPUESTO:
		supervivencia = DatosJefes.SUPERVIVENCIA
		_puesto = Sala.libre_para(self, arena.get_center(), DatosJefes.RADIO)


func invulnerable_fijo() -> bool:
	return supervivencia > 0.0


func arena_actual() -> Rect2:
	if fase < 3:
		return arena
	var avance: float = 1.0 if etapa == Etapa.EXPUESTO else 1.0 - supervivencia / DatosJefes.SUPERVIVENCIA
	var tamano: Vector2 = arena.size.lerp(DatosJefes.ARENA_MINIMA, clampf(avance, 0.0, 1.0))
	return Rect2(arena.get_center() - tamano * 0.5, tamano)


func avanzar_jefe(delta: float) -> void:
	camuflado = maxf(0.0, camuflado - delta)
	if fase < 3:
		return
	if supervivencia > 0.0 and etapa != Etapa.TRANSICION:
		supervivencia -= delta
		if supervivencia <= 0.0:
			supervivencia = 0.0
			etapa = Etapa.EXPUESTO
			aviso_restante = 0.0
			_programa.clear()
			salud.invulnerable = false
			limpiar_patrones()
			Efectos.disparar(&"jefe_arconte_expuesto", get_parent(), global_position, Vector2.UP, figura)
	var limite: Rect2 = arena_actual()
	var pos: Vector2 = objetivo.global_position
	if not limite.has_point(pos):
		var golpe: Golpe = Golpe.new(DatosJefes.BORDE_DANO * escala_dano, self)
		golpe.etiquetas.append(tipo)
		golpe.etiquetas.append(&"borde")
		golpe.direccion = pos.direction_to(limite.get_center())
		golpe.empuje = DatosJefes.BORDE_EMPUJE
		objetivo.salud.recibir(golpe)


func refugio(pos: Vector2) -> Vector2:
	var limite: Rect2 = arena_actual().grow(-DatosClases.RADIO * 3.0)
	if fase >= 3 and not limite.has_point(pos):
		return Vector2(clampf(pos.x, limite.position.x, limite.end.x), clampf(pos.y, limite.position.y, limite.end.y))
	return super(pos)


func _draw() -> void:
	if camuflado > 0.0:
		modulate.a = 0.3
	else:
		modulate.a = 1.0
	super()
	if fase >= 3:
		var limite: Rect2 = arena_actual()
		draw_rect(Rect2(to_local(limite.position), limite.size), Paleta.ENEMIGO, false, 2.0)
	if etapa == Etapa.EXPUESTO:
		draw_arc(Vector2.ZERO, DatosJefes.RADIO + 8.0, 0.0, TAU, 32, Paleta.XP, 2.0)


func dibujar_cuerpo(color: Color) -> void:
	super(color)
	draw_rect(Rect2(-Vector2.ONE * DatosJefes.RADIO * 1.3, Vector2.ONE * DatosJefes.RADIO * 2.6), color, false, 1.5)
