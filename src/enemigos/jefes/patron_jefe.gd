class_name PatronJefe
extends Node2D

## Amenaza de jefe que no es una bala (muro, láser, rayo, onda, zona, explosión). Usa la geometría de Emisor.

const GRUPO: StringName = &"patrones_jefe"

var desc: Dictionary
var objetivo: Jugador
var golpe: Golpe
var arena: Rect2
var edad: float = 0.0
var _impactado: bool = false
var _encendido_visto: bool = false


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	add_to_group(GRUPO)
	z_index = DatosArte.Z_SUELO
	self_modulate = DatosArte.hdr(DatosArte.AVISO_HDR)


func tiempo() -> float:
	return float(desc["t0"]) + edad


func activo() -> bool:
	var local: float = edad - float(desc["aviso"])
	return local >= 0.0 and local <= float(desc["duracion"])


func _physics_process(delta: float) -> void:
	edad += delta
	if not _encendido_visto and activo():
		_encendido_visto = true
		_disparar_activacion()
	if not _impactado and is_instance_valid(objetivo) and objetivo.salud.vida > 0.0 and Emisor.golpea(desc, objetivo.global_position, tiempo(), arena):
		var impacto: Golpe = golpe.copia()
		impacto.direccion = Vector2.RIGHT.rotated(edad) if desc["tipo"] == &"zona" else _empuje_desde(objetivo.global_position)
		# V2.2: cuenta como impacto si el daño o el estado se aplicaron (no con invulnerabilidad).
		var antes: int = objetivo.salud.golpes_aplicados
		objetivo.salud.recibir(impacto)
		if objetivo.salud.golpes_aplicados != antes:
			_impactado = true
	if edad > float(desc["aviso"]) + float(desc["duracion"]):
		queue_free()
	queue_redraw()


func _empuje_desde(pos: Vector2) -> Vector2:
	match desc["tipo"]:
		&"onda", &"explosion":
			return (desc["centro"] as Vector2).direction_to(pos)
		&"muro":
			return (desc["mov"] as Vector2).normalized()
	return Vector2.ZERO


func esquiva(pos: Vector2, velocidad: float, horizonte: float) -> Vector2:
	if _impactado:
		return Vector2.ZERO
	return Emisor.escape(desc, pos, tiempo(), arena, velocidad, horizonte)


## Punto seguro que conviene buscar (hueco del muro o zona segura); Vector2.INF si no aplica.
func refugio(pos: Vector2) -> Vector2:
	if _impactado and desc["tipo"] != &"zona":
		return Vector2.INF
	match desc["tipo"]:
		&"muro":
			var activo_t: float = maxf(0.0, edad - float(desc["aviso"]))
			var frente: float = (desc["desde"] as Vector2).x + (desc["mov"] as Vector2).x * activo_t
			var hacia: float = signf((desc["mov"] as Vector2).x)
			if (pos.x - frente) * hacia < -DatosClases.RADIO * 2.0:
				return Vector2.INF
			var hueco: float = (desc["desde"] as Vector2).y + float(desc["hueco"]) * (desc["segmento"] as Vector2).length()
			return Vector2(pos.x, hueco)
		&"zona":
			if desc["segura"] and edad <= float(desc["aviso"]) + float(desc["duracion"]):
				return (desc["rect"] as Rect2).get_center()
		&"onda":
			var centro: Vector2 = desc["centro"]
			if _llegada(pos) >= 0.0:
				return centro + Vector2.from_angle(float(desc["hueco_angulo"])) * maxf(centro.distance_to(pos), DatosJefes.BOT_DISTANCIA_ONDA)
	return Vector2.INF


## Segundos hasta que la amenaza alcance `pos` (negativo si ya pasó). Solo las ondas tienen orden.
func _llegada(pos: Vector2) -> float:
	if desc["tipo"] != &"onda":
		return 0.0
	var borde: float = maxf(0.0, edad - float(desc["aviso"])) * float(desc["vel"])
	return ((desc["centro"] as Vector2).distance_to(pos) + DatosClases.RADIO - borde) / float(desc["vel"])


## Orden para el bot: primero lo que llega antes.
func prioridad(pos: Vector2) -> float:
	return _llegada(pos)


func _draw() -> void:
	var local: float = edad - float(desc["aviso"])
	var encendido: bool = local >= 0.0
	var progreso: float = clampf(edad / maxf(float(desc["aviso"]), 0.01), 0.0, 1.0)
	# V2.2: las amenazas con estado se ven en su color y con su glifo (nunca solo color).
	var estado: StringName = StringName(desc.get("estado", &""))
	var base_color: Color = Paleta.ENEMIGO if estado == &"" else DibujoEstados.color(estado)
	var color: Color = Color(base_color, 1.0 if encendido else DatosJefes.DIBUJO_ALFA_AVISO + DatosJefes.DIBUJO_ALFA_AVISO_RANGO * progreso)
	if estado != &"":
		DibujoEstados.sello(self, estado, _centro_dibujo(), color.a)
	if desc.has("invoca") and not encendido:
		DibujoEstados.sello(self, &"marcado", desc["centro"], color.a)
	match desc["tipo"]:
		&"muro":
			var desde: Vector2 = (desc["desde"] as Vector2) + (desc["mov"] as Vector2) * maxf(0.0, local)
			var segmento: Vector2 = desc["segmento"]
			var largo: float = segmento.length()
			var centro: float = float(desc["hueco"]) * largo
			var medio: float = float(desc["hueco_ancho"]) * 0.5
			var rumbo: Vector2 = segmento / largo
			var grosor: float = float(desc["ancho"]) * 2.0 if encendido else 1.5
			draw_line(desde, desde + rumbo * (centro - medio), color, grosor)
			draw_line(desde + rumbo * (centro + medio), desde + segmento, color, grosor)
			draw_circle(desde + rumbo * centro, DatosJefes.DIBUJO_PUNTO_HUECO, Paleta.XP)
		&"laser":
			draw_line(desc["desde"], desc["hasta"], Color(color, DatosJefes.DIBUJO_ALFA_LASER if encendido else DatosJefes.DIBUJO_ALFA_LASER_AVISO), float(desc["ancho"]) * 2.0 + 4.0)
			draw_line(desc["desde"], desc["hasta"], color, float(desc["ancho"]) * 2.0 if encendido else 1.0)
		&"rayo":
			var angulo: float = float(desc["angulo"]) + float(desc["giro"]) * maxf(0.0, local)
			var pivote: Vector2 = desc["pivote"]
			draw_line(pivote, pivote + Vector2.from_angle(angulo) * float(desc["largo"]), color, float(desc["ancho"]) * 2.0 if encendido else 1.0)
			if not encendido:
				draw_arc(pivote, DatosJefes.DIBUJO_RAYO_RADIO, float(desc["angulo"]), float(desc["angulo"]) + float(desc["giro"]) * float(desc["duracion"]), 16, color, 1.0)
		&"onda":
			if encendido:
				var medio_hueco: float = float(desc["hueco"]) * 0.5
				var base: float = float(desc["hueco_angulo"])
				draw_arc(desc["centro"], maxf(1.0, local * float(desc["vel"])), base + medio_hueco, base + TAU - medio_hueco, 64, color, float(desc["grosor"]) * 2.0)
		&"zona":
			var rect: Rect2 = desc["rect"]
			if desc["segura"]:
				draw_rect(rect.grow(-2.0), Color(Paleta.XP, DatosJefes.DIBUJO_ALFA_SEGURA))
				draw_rect(rect.grow(-2.0), Paleta.XP, false, 2.0)
			else:
				draw_rect(rect, Color(base_color, DatosJefes.DIBUJO_ALFA_ZONA if encendido else DatosJefes.DIBUJO_ALFA_ZONA_AVISO + DatosJefes.DIBUJO_ALFA_ZONA_RANGO * progreso))
		&"explosion":
			draw_circle(desc["centro"], float(desc["radio"]), Color(color, DatosJefes.DIBUJO_ALFA_EXPLOSION if encendido else DatosJefes.DIBUJO_ALFA_EXPLOSION_AVISO))
			draw_arc(desc["centro"], float(desc["radio"]), 0.0, TAU, 32, color, 2.0)


## V2.2: dónde va el glifo del estado (centro de la zona, del láser, de la explosión...).
func _centro_dibujo() -> Vector2:
	match desc["tipo"]:
		&"zona": return (desc["rect"] as Rect2).get_center()
		&"laser": return ((desc["desde"] as Vector2) + (desc["hasta"] as Vector2)) * 0.5
		&"rayo": return desc["pivote"]
		&"muro": return (desc["desde"] as Vector2) + (desc["segmento"] as Vector2) * 0.5
		&"onda", &"explosion": return desc["centro"]
	return Vector2.ZERO


func _disparar_activacion() -> void:
	# V2.2: la marca de CERBERO llama perros-proceso al cerrarse.
	if desc.has("invoca") and is_instance_valid(golpe.origen) and golpe.origen is Jefe:
		var jefe: Jefe = golpe.origen as Jefe
		if jefe.salud.vida > 0.0:
			jefe.invocar_en(desc["centro"], desc["invoca"], int(desc["cantidad"]), int(desc["maximo"]))
	match desc["tipo"]:
		&"laser":
			Efectos.disparar(&"jefe_archivista_laser", get_parent(), desc["desde"], (desc["desde"] as Vector2).direction_to(desc["hasta"]))
		&"rayo":
			Efectos.disparar(&"jefe_archivista_laser", get_parent(), desc["pivote"], Vector2.from_angle(float(desc["angulo"])))
		&"muro":
			Efectos.disparar(&"jefe_cerbero_fuego", get_parent(), (desc["desde"] as Vector2) + (desc["segmento"] as Vector2) * 0.5)
		&"onda":
			Efectos.disparar(&"jefe_arconte_onda", get_parent(), desc["centro"])
		&"explosion":
			Efectos.disparar(&"peligro_explosion", get_parent(), desc["centro"])
		&"zona":
			if not desc["segura"]:
				Particulas.lanzar(get_parent(), &"corrupcion", (desc["rect"] as Rect2).get_center())
