extends Jefe

## LA ARCHIVISTA: daemon indexador. F1 expedientes que rebotan + gusanos; F2 salta entre 4 pedestales y lanza
## rejillas de láseres; F3 archiva la sala (zonas seguras nuevas cada ARCHIVO_CADA s durante toda la fase) + lluvia de proyectiles.

var pedestales: Array[Vector2] = []
var _pedestal: int = -1
var _archivo: float = 0.0


func _init() -> void:
	id_jefe = &"archivista"


func _ready() -> void:
	super()
	var sala: Sala = get_parent() as Sala
	if sala != null and not sala.datos.pedestales.is_empty():
		for punto: Vector2i in sala.datos.pedestales:
			pedestales.append(sala.global_position + sala.datos.centro(punto))
	else:
		var centro: Vector2 = arena.get_center()
		var medio: Vector2 = arena.size * DatosJefes.PEDESTALES
		for esquina: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pedestales.append(centro + medio * esquina)


func preparar_patron(id: StringName) -> void:
	if id != &"rejilla" or pedestales.is_empty():
		return
	# El primer salto puede ir a cualquiera de los pedestales; los siguientes, a uno distinto del actual.
	var siguiente: int = Juego.rng.randi_range(0, pedestales.size() - 1)
	if _pedestal >= 0:
		siguiente = Juego.rng.randi_range(0, pedestales.size() - 2)
		if siguiente >= _pedestal:
			siguiente += 1
	var antes: Vector2 = global_position
	_pedestal = siguiente
	Efectos.disparar(&"jefe_archivista_tp", get_parent(), antes)
	# V2-1: los pedestales son sólidos: salta al sitio libre más cercano a su pedestal.
	global_position = Sala.libre_para(self, pedestales[_pedestal], DatosJefes.RADIO)
	_puesto = global_position
	Efectos.disparar(&"jefe_archivista_tp", get_parent(), global_position, Vector2.UP, figura)


## V2.5 (movimiento propio): en la fase 1 se reubica entre estantes: al sitio libre junto a uno de los dos pedestales más
## cercanos (sin contar el suyo), al azar. En la fase 3 se reubica sin parar por toda la sala (lo de Jefe).
func punto_reubica(alcance: float) -> Vector2:
	if fase >= 3 or pedestales.size() < 3:
		return super(alcance)
	var orden: Array[int] = []
	for i: int in range(pedestales.size()):
		orden.append(i)
	orden.sort_custom(func(a: int, b: int) -> bool: return global_position.distance_to(pedestales[a]) < global_position.distance_to(pedestales[b]))
	var elegido: int = orden[Juego.rng.randi_range(1, 2)]
	return Sala.libre_para(self, pedestales[elegido], DatosJefes.RADIO)


func al_cambiar_fase() -> void:
	_archivo = 0.0


## Fase 3: la sala se archiva de nuevo cada ARCHIVO_CADA s, a la vez que el resto de patrones.
func avanzar_jefe(delta: float) -> void:
	if fase < 3 or etapa == Etapa.TRANSICION or etapa == Etapa.PRESENTACION:
		return
	_archivo -= delta
	if _archivo > 0.0:
		return
	_archivo = DatosJefes.ARCHIVO_CADA
	var contexto: Dictionary = {"centro": global_position, "objetivo": objetivo.global_position, "arena": arena_actual(), "rng": Juego.rng, "clase": objetivo.clase}
	for desc: Dictionary in Emisor.programa(datos_patron(&"archivo", objetivo.clase), contexto):
		crear_amenaza(desc, 0.0)


func dibujar_cuerpo(color: Color) -> void:
	super(color)
	for i: int in range(4):
		var angulo: float = _reloj * 1.5 + i * TAU / 4.0
		draw_rect(Rect2(Vector2.from_angle(angulo) * (DatosJefes.RADIO + 5.0) - Vector2(2, 3), Vector2(4, 6)), color)
