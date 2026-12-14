class_name Precalentar
extends Node2D

## Contra los tirones (fase 4B, rehecho en la fase 6): nada de cargar texturas, sonidos o guiones ni de compilar shaders
## en pleno combate.
## - `recursos()` (una vez por ejecución): todos los SpriteFrames de los manifiestos, los efectos de sonido y la música,
##   los guiones de enemigos, jefes, ataques y habilidades, y los materiales de partículas.
## - Un nodo Precalentar en la primera sala de la ejecución (solo con pantalla; B-026: antes en cada sala): durante DatosArte.PRECALENTAR_FOTOGRAMAS fotogramas dibuja DE
##   VERDAD (opacidad 1), junto al jugador, cada sistema de partículas, el material de las balas, el de entidad con un
##   sprite de cada enemigo, los FX, una luz y un rayo, con la pantalla tapada por un velo negro propio. La primera vez
##   rasteriza además los glifos de la fuente en los tamaños y contornos de la HUD y los números de daño. Después quita
##   todo y el velo se funde: nada de esto se ve nunca (fase 6: antes se veía "0123456789" junto al jugador).

static var _recursos_listos: bool = false
static var _textos_listos: bool = false
## La muestra de pipelines ya se dibujó en esta ejecución (una vez por sesión, no por sala).
static var _pipelines_listos: bool = false
## Guiones cargados (se mantienen vivos para que `load()` en combate salga de la caché).
static var _guiones: Array[Resource] = []

var _restantes: int = DatosArte.PRECALENTAR_FOTOGRAMAS
var _velo: CanvasLayer
var _muestras: Array[Node] = []


## Carga una vez todo lo que el combate pide de forma perezosa. Devuelve cuántos sprites quedaron listos.
static func recursos() -> int:
	var listos: int = 0
	for id: String in Arte.sprites():
		if Arte.frames(StringName(id)) != null:
			listos += 1
	if _recursos_listos:
		return listos
	_recursos_listos = true
	for ruta: Variant in DatosEnemigos.GUIONES.values() + DatosJefes.GUIONES.values():
		_cargar_guion(String(ruta))
	for clase: StringName in DatosClases.CLASES:
		_cargar_guion(String(DatosClases.CLASES[clase].get("ataque_script", "")))
		_cargar_guion(String(DatosClases.CLASES[clase].get("habilidad_script", "")))
	for tabla: Dictionary in [DatosArmas.ARMAS, DatosArmas.HABILIDADES]:
		for id: StringName in tabla:
			_cargar_guion(String(tabla[id].get("script", "")))
	Sonido.precargar()
	for id: StringName in DatosArte.PARTICULAS:
		Particulas.material(id)
	# Aura de élite (7AF): su material queda hecho antes del primer combate.
	Particulas._material_aura(DatosArte.CONTORNO_ELITE, DatosArte.AURA_ELITE_RADIO)
	# Los estilos 9-patch escalados y las tarjetas se crean aquí (Image en caliente = tirón al abrir el primer menú).
	for id: StringName in [&"panel_normal", &"panel_destacado", &"boton_normal", &"boton_foco", &"boton_pulsado", &"panel_mapa", &"marco_pagina_archivo"]:
		Arte.estilo(id)
		Arte.estilo(id, DatosArte.HUD_PANEL_ESCALA)
	for id: StringName in [&"tarjeta_comun", &"tarjeta_raro", &"tarjeta_epico"]:
		Arte.estilo_tarjeta(id)
	return listos


static func _cargar_guion(ruta: String) -> void:
	if not ruta.is_empty() and ResourceLoader.exists(ruta):
		_guiones.append(load(ruta))


## Muestra de calentamiento de la primera sala (null sin pantalla, con los efectos apagados o si ya se hizo en esta
## ejecución: los pipelines quedan compilados para toda la sesión, B-026).
static func crear() -> Precalentar:
	if _pipelines_listos or not Efectos.activados():
		return null
	_pipelines_listos = true
	return Precalentar.new()


## ¿Sigue tapada la pantalla? (las pruebas y el modo de rendimiento lo consultan).
func tapando() -> bool:
	return _restantes > 0


func _ready() -> void:
	# Corre aunque la sala empiece en pausa (diálogo, elección): si no, el velo se quedaría puesto.
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = DatosArte.Z_FX
	_velo = CanvasLayer.new()
	_velo.layer = DatosArte.PRECALENTAR_CAPA
	add_child(_velo)
	var negro: ColorRect = ColorRect.new()
	negro.color = Color.BLACK
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.add_child(negro)
	for id: StringName in DatosArte.PARTICULAS:
		var sistema: Node2D = Particulas.crear(id)
		_muestra(sistema)
		if sistema is GPUParticles2D:
			(sistema as GPUParticles2D).emitting = true
		else:
			(sistema as CPUParticles2D).emitting = true
	_muestra(Particulas.aura(Paleta.ENEMIGO, DatosArte.AURA_JEFE_RADIO))
	for id: StringName in DatosArte.PRECALENTAR_FX:
		var efecto: AnimatedSprite2D = Fx.crear(id)
		if efecto != null:
			_muestra(efecto)
			efecto.play()
	for id: StringName in [&"bala_jugador", &"bala_enemiga", &"bala_jefe", &"perdigon", &"orden_consola", &"bala_proceso", &"diapason_bala"]:
		var conjunto: SpriteFrames = Arte.frames(id)
		if conjunto == null:
			continue
		var bala: AnimatedSprite2D = AnimatedSprite2D.new()
		bala.sprite_frames = conjunto
		bala.material = Proyectil.material_aditivo()
		_muestra(bala)
	# Material de entidad con cada sprite de enemigo (un pipeline por combinación de textura y material).
	for id: StringName in DatosArte.PRECALENTAR_FIGURAS:
		var muestra: Figura = Figura.crear(self, id, 0.0)
		if muestra != null:
			_muestras.append(muestra)
			muestra.emitir(DatosArte.EMISION_ENEMIGO)
			muestra.contorno(DatosArte.CONTORNO_ENEMIGO, DatosArte.CONTORNO_ENEMIGO_ALFA)
			if id == &"null_daemonista":
				muestra.aplicar_skin(&"glitch")
	# V2.2: el aviso de aparición (figura con material, círculo y arco con antialias, en HDR) compilaba 1–2 tuberías al
	# empezar la primera oleada (visto con `--perf`: «nuevos» en los peores fotogramas). Se va antes de que nazca nada.
	_muestra(AvisoAparicion.new())
	var luz: PointLight2D = Luces.crear(self, &"recompensa", Vector2.ZERO, Color(0, 0, 0, 0), true)
	if luz != null:
		_muestras.append(luz)
	# V2: la onda de choque (shader de pantalla, oculta hasta su primer uso) compilaba su tubería al aparecer el jefe o en
	# la primera explosión: 30 ms de tirón (74–90 ms con la caché en frío). Se dibuja una vez aquí, bajo el velo.
	Efectos.precalentar_onda()
	var rayo: Line2D = Line2D.new()
	rayo.points = PackedVector2Array([Vector2.ZERO, Vector2(12, -6), Vector2(24, 0)])
	rayo.width = 2.0
	rayo.default_color = Paleta.JUGADOR
	_muestra(rayo)
	if not _textos_listos:
		_textos_listos = true
		_glifos()


func _muestra(nodo: Node) -> void:
	if nodo == null:
		return
	add_child(nodo)
	_muestras.append(nodo)


## Glifos de la fuente en los tamaños y contornos que usan la HUD, los carteles y los números de daño, dibujados una vez
## bajo el velo (cada tamaño y contorno se rasteriza aparte la primera vez que sale en pantalla).
func _glifos() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	capa.layer = DatosArte.PRECALENTAR_CAPA - 1
	add_child(capa)
	_muestras.append(capa)
	var fila: int = 0
	for tamano: int in DatosArte.PRECALENTAR_TAMANOS:
		for contorno: int in DatosArte.PRECALENTAR_CONTORNOS:
			var texto: Label = Label.new()
			texto.text = DatosArte.PRECALENTAR_GLIFOS
			texto.add_theme_font_size_override("font_size", tamano)
			texto.add_theme_constant_override("outline_size", contorno)
			texto.add_theme_color_override("font_outline_color", Paleta.FONDO)
			texto.position = Vector2(0, (fila % 20) * 30)
			capa.add_child(texto)
			fila += 1
	# V2.1: los rótulos de las cinemáticas de jefe (nombre, título, fase) en sus tamaños y contornos.
	for muestra_cine: Vector2i in DatosCineJefes.PRECALENTAR:
		var rotulo: Label = Label.new()
		rotulo.text = DatosCineJefes.GLIFOS_CIFRADO + "ABCDEFGHIJKLMNOPQRSTUVWXYZÁÉÍÓÚÑ0123456789"
		rotulo.add_theme_font_size_override("font_size", muestra_cine.x)
		rotulo.add_theme_constant_override("outline_size", muestra_cine.y)
		rotulo.add_theme_color_override("font_outline_color", Paleta.FONDO)
		if muestra_cine.x == DatosCineJefes.TAM_TITULO:
			rotulo.add_theme_font_override("font", CineJefe.fuente_titulo())
		rotulo.position = Vector2(0, 40.0 * (fila % 20))
		capa.add_child(rotulo)
		fila += 1
	# Los números de daño van en el mundo, a escala 0,4 y con contorno 3.
	for critico: bool in [false, true]:
		var digitos: Label = Label.new()
		digitos.text = "0123456789"
		digitos.add_theme_color_override("font_color", Paleta.XP if critico else Paleta.TINTA)
		digitos.add_theme_color_override("font_outline_color", Paleta.FONDO)
		digitos.add_theme_constant_override("outline_size", 3)
		digitos.scale = Vector2.ONE * 0.4
		_muestra(digitos)


func _process(_delta: float) -> void:
	if _restantes <= 0:
		return
	_restantes -= 1
	if _restantes > 0:
		return
	for nodo: Node in _muestras:
		if is_instance_valid(nodo):
			nodo.queue_free()
	_muestras.clear()
	var negro: ColorRect = _velo.get_child(0) as ColorRect
	var fundido: Tween = create_tween()
	fundido.tween_property(negro, "modulate:a", 0.0, DatosArte.PRECALENTAR_FUNDIDO)
	fundido.tween_callback(queue_free)
