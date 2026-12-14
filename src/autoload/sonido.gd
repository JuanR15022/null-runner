extends Node

## Sonido (fase 6): efectos con mezcla (los muy repetidos bajan y tienen tope de copias), música por contexto con
## fundidos y atenuación de la música mientras hay un diálogo o la pausa abierta. En headless no carga nada.

var _cache: Dictionary = {}
var _musica: AudioStreamPlayer
var _fundido: Tween
## Ajuste de volumen por atenuación en curso (se mata al pedir otro, B-026).
var _ajuste: Tween
## El reproductor usa el menor nivel entre el fundido y la atenuación vigente.
var _nivel_fundido_db: float = 0.0
var _nivel_atenuacion_db: float = 0.0
## Contexto de música pedido por última vez (aunque en headless no suene).
var contexto: StringName = &""
## Motivos que atenúan la música ahora mismo (diálogos, pausa).
var _atenuantes: Dictionary = {}
## Último instante (s) y repeticiones seguidas de cada efecto, y copias sonando.
var _ultimo: Dictionary = {}
var _repeticiones: Dictionary = {}
var _sonando: Dictionary = {}
## RNG propio de presentación para variación de tono (nunca usa Juego.rng).
var _rng: RandomNumberGenerator
## Fotograma del último efecto pedido: el sonido genérico de pulsar un botón no se suma si la acción ya sonó (7AF).
var _fotograma_sfx: int = -1
## V2.2: último instante (s) en que se rotuló cada efecto.
var _rotulado: Dictionary = {}
## V2.4: espera mínima por efecto y pools de reproductores para evitar alloc/free en combate.
var _ultimo_sfx_ms: Dictionary = {}
var _pool_planos: Array[AudioStreamPlayer] = []
var _pool_espaciales: Array[AudioStreamPlayer2D] = []
## V2.6 (voces habladas): clave -> duración (s). Hace que tiene_voz/duracion_voz/reproducir_voz respondan como si el archivo
## existiera (sin sonar): para las pruebas y para ver el ritmo de un guion sin grabar nada.
var voces_simuladas: Dictionary = {}
## Con `registrar_voces` (pruebas), cada voz pedida con éxito se anota en `voces_pedidas`.
var registrar_voces: bool = false
var voces_pedidas: Array[String] = []
## Un solo reproductor de voz; clave que suena; si es simulada, los segundos que le quedan.
var _voz: AudioStreamPlayer
var _voz_clave: String = ""
## Número de la reproducción en curso: una misma clave puede sonar dos veces seguidas y solo su dueño la corta.
var _voz_n: int = 0
var _voz_activa: bool = false
var _voz_simulada: bool = false
var _voz_restante: float = 0.0
var _voz_fundido: Tween
## Mientras la voz anterior se funde para dar paso a otra: su `finished` (si acaba en ese instante) no es de la voz nueva.
var _voz_cambiando: bool = false
## Caché de existencia: ruta -> AudioStream o null (no toca el disco en cada línea).
var _voces_cache: Dictionary = {}
## Ducking: ¿hay voz sonando?, efecto que baja el bus de efectos sin tocar el volumen del usuario y su rampa.
var _duck_activo: bool = false
var _duck_efecto: AudioEffectAmplify
var _duck_rampa: Tween

signal voz_terminada(clave: String)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng = Juego.rng_presentacion()
	set_process(false)
	Ajustes.cambiado.connect(_al_cambiar_ajuste)


## V2.2: bus de un efecto (Interfaz, Voces o SFX; DatosSonido.BUS_DE). Si el bus no existe aún, el de efectos.
static func bus_de(id: StringName) -> StringName:
	var bus: StringName = DatosSonido.BUS_DE.get(id, DatosSonido.BUS_EFECTOS)
	return bus if AudioServer.get_bus_index(bus) >= 0 else DatosSonido.BUS_EFECTOS


## V2.2 (accesibilidad): rótulo de un sonido importante («[Alarma: jefe]») si el ajuste «subtitulos» está activo; nunca
## más de uno por efecto cada DatosSonido.ROTULO_ESPERA s. Funciona también sin audio (headless). Devuelve si rotuló.
func rotular(id: StringName, ahora: float) -> bool:
	if not DatosSonido.ROTULOS.has(id) or not bool(Ajustes.valores.get("subtitulos", false)):
		return false
	if ahora - float(_rotulado.get(id, -100.0)) < DatosSonido.ROTULO_ESPERA:
		return false
	_rotulado[id] = ahora
	Eventos.publicar_aviso(DatosSonido.ROTULOS[id])
	return true


## V2.2: con la ventana sin foco se silencia todo (ajuste «silenciar_foco», de serie activo) y vuelve al recuperarlo.
func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		silenciar_por_foco(true)
	elif que == NOTIFICATION_APPLICATION_FOCUS_IN:
		silenciar_por_foco(false)


## Devuelve si el maestro queda silenciado.
func silenciar_por_foco(sin_foco: bool) -> bool:
	var indice: int = AudioServer.get_bus_index(DatosSonido.BUS_MAESTRO)
	if indice < 0:
		return false
	var silenciar: bool = sin_foco and bool(Ajustes.valores.get("silenciar_foco", true))
	AudioServer.set_bus_mute(indice, silenciar)
	return silenciar


## ¿Ya se pidió un efecto en este fotograma? (para no doblar el sonido genérico de los botones).
func sono_en_este_fotograma() -> bool:
	return _fotograma_sfx == Engine.get_process_frames()


## Tono (pitch_scale) de un efecto: leve variación aleatoria (±6 %) en sonidos repetidos o de combate.
func tono_efecto(id: StringName, base: float = 1.0, repetido: bool = false) -> float:
	var factor: float = 1.0
	if _rng == null:
		_rng = Juego.rng_presentacion()
	if repetido or not id in DatosSonido.TONO_FIJO:
		factor += _rng.randf_range(-DatosSonido.TONO_VARIACION, DatosSonido.TONO_VARIACION)
	return clampf(base * factor, 0.4, 2.5)


## Volumen (dB) de un efecto según su base y cuántas veces seguidas ha sonado. Devuelve null si ya hay demasiadas copias.
func volumen_efecto(id: StringName, ahora: float) -> Variant:
	if int(_sonando.get(id, 0)) >= DatosSonido.MAX_SIMULTANEOS:
		return null
	var seguidas: int = int(_repeticiones.get(id, 0))
	seguidas = seguidas + 1 if ahora - float(_ultimo.get(id, -100.0)) <= DatosSonido.REPETICION_VENTANA else 0
	_repeticiones[id] = seguidas
	_ultimo[id] = ahora
	return float(DatosSonido.BASE_DB.get(id, 0.0)) + maxf(DatosSonido.REPETICION_MIN_DB, DatosSonido.REPETICION_DB * seguidas)


## marcar = false: sonido de fondo (entrada de panel) que no cuenta para sono_en_este_fotograma() y no calla el de pulsar.
func sfx(id: StringName, posicion: Variant = null, tono: float = 1.0, marcar: bool = true) -> void:
	var ahora_ms: int = Time.get_ticks_msec()
	if not id in DatosSonido.TONO_FIJO:
		var ultimo_ms: int = int(_ultimo_sfx_ms.get(id, -10000))
		if ahora_ms - ultimo_ms < DatosSonido.SFX_MIN_MS:
			return
	if marcar:
		_fotograma_sfx = Engine.get_process_frames()
	var recurso: AudioStream = _buscar("sfx", id)
	if recurso == null:
		return
	var volumen: Variant = volumen_efecto(id, float(ahora_ms) / 1000.0)
	if volumen == null:
		return
	rotular(id, float(ahora_ms) / 1000.0)
	_ultimo_sfx_ms[id] = ahora_ms
	var repetido: bool = int(_repeticiones.get(id, 0)) > 0
	var escala_tono: float = tono_efecto(id, tono, repetido)
	if posicion is Vector2:
		var espacial: AudioStreamPlayer2D = _obtener_espacial()
		espacial.bus = bus_de(id)
		espacial.position = posicion
		espacial.volume_db = float(volumen)
		espacial.pitch_scale = escala_tono
		espacial.stream = recurso
		espacial.set_meta(&"id", id)
		espacial.play()
	else:
		var plano: AudioStreamPlayer = _obtener_plano()
		plano.bus = bus_de(id)
		plano.volume_db = float(volumen)
		plano.pitch_scale = escala_tono
		plano.stream = recurso
		plano.set_meta(&"id", id)
		plano.play()
	_sonando[id] = int(_sonando.get(id, 0)) + 1


func _obtener_plano() -> AudioStreamPlayer:
	while not _pool_planos.is_empty():
		var p: AudioStreamPlayer = _pool_planos.pop_back()
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p.set_meta(&"en_pool", false)
			return p
	var nuevo: AudioStreamPlayer = AudioStreamPlayer.new()
	add_child(nuevo)
	nuevo.finished.connect(_terminado.bind(nuevo))
	return nuevo


func _obtener_espacial() -> AudioStreamPlayer2D:
	while not _pool_espaciales.is_empty():
		var e: AudioStreamPlayer2D = _pool_espaciales.pop_back()
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			e.set_meta(&"en_pool", false)
			return e
	var nuevo: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	add_child(nuevo)
	nuevo.finished.connect(_terminado.bind(nuevo))
	return nuevo


func _terminado(reproductor: Node) -> void:
	if not is_instance_valid(reproductor) or reproductor.is_queued_for_deletion() or bool(reproductor.get_meta(&"en_pool", false)):
		return
	var id: StringName = StringName(reproductor.get_meta(&"id", &""))
	if id != &"":
		_sonando[id] = maxi(0, int(_sonando.get(id, 0)) - 1)
	if reproductor is AudioStreamPlayer2D and _pool_espaciales.size() < DatosSonido.POOL_SFX:
		reproductor.set_meta(&"en_pool", true)
		_pool_espaciales.append(reproductor as AudioStreamPlayer2D)
	elif reproductor is AudioStreamPlayer and _pool_planos.size() < DatosSonido.POOL_SFX:
		reproductor.set_meta(&"en_pool", true)
		_pool_planos.append(reproductor as AudioStreamPlayer)
	else:
		reproductor.queue_free()


## Música de un contexto (DatosSonido.MUSICA) con fundido de salida y de entrada.
func musica(id: StringName) -> void:
	contexto = id
	var recurso: AudioStream = _buscar("musica", DatosSonido.MUSICA.get(id, id))
	if recurso == null:
		return
	poner_musica(recurso)


## Cambia a `recurso` con fundido de salida y de entrada. La atenuación se actualiza también durante el fundido.
func poner_musica(recurso: AudioStream) -> void:
	if _musica == null:
		_musica = AudioStreamPlayer.new()
		_musica.bus = &"Musica"
		add_child(_musica)
		_fijar_nivel_atenuacion(nivel_musica_db())
	if _musica.stream == recurso and _musica.playing:
		return
	if _fundido != null and _fundido.is_valid():
		_fundido.kill()
	_fundido = create_tween()
	if _musica.playing:
		_fundido.tween_method(_fijar_nivel_fundido, _nivel_fundido_db, DatosSonido.SILENCIO_DB, DatosSonido.FUNDIDO_SALIDA)
	_fundido.tween_callback(_iniciar_musica.bind(recurso))
	_fundido.tween_method(_fijar_nivel_fundido, DatosSonido.SILENCIO_DB, 0.0, DatosSonido.FUNDIDO_ENTRADA)


func _ajustar_nivel(segundos: float = DatosSonido.ATENUACION_SEGUNDOS) -> void:
	if _musica == null:
		return
	if _ajuste != null and _ajuste.is_valid():
		_ajuste.kill()
	_ajuste = create_tween()
	_ajuste.tween_method(_fijar_nivel_atenuacion, _nivel_atenuacion_db, nivel_musica_db(), segundos)


func _fijar_nivel_fundido(db: float) -> void:
	_nivel_fundido_db = db
	_musica.volume_db = minf(db, _nivel_atenuacion_db)


func _fijar_nivel_atenuacion(db: float) -> void:
	_nivel_atenuacion_db = db
	_musica.volume_db = minf(_nivel_fundido_db, db)


func _iniciar_musica(recurso: AudioStream) -> void:
	_musica.stream = recurso
	_fijar_nivel_fundido(DatosSonido.SILENCIO_DB)
	_musica.play()


## Baja (o devuelve) la música un 30 % mientras haya algún motivo activo (diálogo, pausa...).
func atenuar(motivo: StringName, activo: bool) -> void:
	if activo:
		_atenuantes[motivo] = true
	else:
		_atenuantes.erase(motivo)
	_ajustar_nivel()


func atenuada() -> bool:
	return not _atenuantes.is_empty()


## Volumen de la música (dB) según la atenuación y, V2.6, el ducking de la voz: se aplica el más fuerte, no se suman.
func nivel_musica_db() -> float:
	var nivel: float = 0.0
	# V2.1: durante la entrada de un jefe la música casi calla (el motivo `cine_jefe`) y vuelve de golpe con el golpe de cámara.
	if _atenuantes.has(&"cine_jefe"):
		nivel = DatosSonido.ATENUACION_CINE_DB
	elif atenuada():
		nivel = linear_to_db(1.0 - DatosSonido.ATENUACION_MUSICA)
	if _duck_activo:
		nivel = minf(nivel, DatosVoces.DUCKING_MUSICA_DB)
	return nivel


## Carga todos los efectos de sonido de una vez (fase 4B: el primer uso de cada uno ya no lee del disco en combate).
func precargar() -> int:
	if DisplayServer.get_name() == "headless":
		return 0
	var total: int = 0
	for archivo: String in DirAccess.get_files_at("res://assets/audio/sfx"):
		var nombre: String = archivo.trim_suffix(".import").trim_suffix(".remap")
		if nombre.ends_with(".wav") and _buscar("sfx", StringName(nombre.get_basename())) != null:
			total += 1
	# Fase 6: también la música (cambiar de zona o entrar al jefe ya no lee el .ogg del disco en mitad del juego).
	for id: StringName in DatosSonido.MUSICA.values():
		if _buscar("musica", id) != null:
			total += 1
	return total


func _buscar(carpeta: String, id: StringName) -> AudioStream:
	if DisplayServer.get_name() == "headless":
		return null
	var clave: String = carpeta + "/" + String(id)
	if not _cache.has(clave):
		var ruta: String = "res://assets/audio/" + clave + (".wav" if carpeta == "sfx" else ".ogg")
		_cache[clave] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _cache[clave]


# --- V2.6: voces habladas ---

## ¿Está activo el ajuste «voces_habladas» (de serie, sí)?
func voces_activadas() -> bool:
	return bool(Ajustes.valores.get(DatosVoces.AJUSTE, true))


## Duración (s) de la voz de una clave de texto; 0.0 si no hay archivo, las voces están apagadas o es headless sin simulación.
func duracion_voz(clave: String) -> float:
	if clave == "" or not voces_activadas():
		return 0.0
	if voces_simuladas.has(clave):
		return maxf(float(voces_simuladas[clave]), 0.0)
	var flujo: AudioStream = _flujo_voz(clave)
	return flujo.get_length() if flujo != null else 0.0


func tiene_voz(clave: String) -> bool:
	return duracion_voz(clave) > 0.0


## Flujo de audio de una voz con caché (también de las que no existen). En headless no carga nada.
func _flujo_voz(clave: String) -> AudioStream:
	if DisplayServer.get_name() == "headless":
		return null
	var ruta: String = DatosVoces.ruta(clave, TranslationServer.get_locale())
	if not _voces_cache.has(ruta):
		_voces_cache[ruta] = load(ruta) as AudioStream if ResourceLoader.exists(ruta) else null
	return _voces_cache[ruta]


## Reproduce la voz de una línea. Devuelve su duración (s) o 0.0 si no hay voz (sin archivo, apagada o no aplica); en ese
## caso no toca nada. Una voz nueva corta la anterior con un fundido muy corto. Mientras suena, baja la música y los efectos.
func reproducir_voz(clave: String) -> float:
	var duracion: float = duracion_voz(clave)
	if duracion <= 0.0:
		return 0.0
	if registrar_voces:
		voces_pedidas.append(clave)
	var simulada: bool = voces_simuladas.has(clave)
	var flujo: AudioStream = null if simulada else _flujo_voz(clave)
	var habia: bool = _voz_activa and not _voz_simulada and _voz != null and _voz.playing
	_voz_clave = clave
	_voz_n += 1
	_voz_activa = true
	_voz_simulada = simulada
	_voz_restante = duracion
	set_process(simulada)
	if _voz_fundido != null and _voz_fundido.is_valid():
		_voz_fundido.kill()
	if not simulada:
		if _voz == null:
			_voz = AudioStreamPlayer.new()
			_voz.bus = DatosVoces.BUS if AudioServer.get_bus_index(DatosVoces.BUS) >= 0 else DatosSonido.BUS_EFECTOS
			_voz.finished.connect(_voz_acabo)
			add_child(_voz)
		if habia:
			# Fundido corto de la voz que suena y, al acabar, empieza la nueva (sin chasquido).
			_voz_cambiando = true
			_voz_fundido = create_tween().set_ignore_time_scale(true)
			_voz_fundido.tween_property(_voz, "volume_db", DatosVoces.SILENCIO_DB, DatosVoces.FUNDIDO_CORTE)
			_voz_fundido.tween_callback(_iniciar_voz.bind(flujo))
		else:
			_iniciar_voz(flujo)
	elif _voz != null and _voz.playing:
		_parar_reproductor()
	_ducking(true)
	return duracion


func _iniciar_voz(flujo: AudioStream) -> void:
	_voz_cambiando = false
	_voz.stop()
	_voz.stream = flujo
	_voz.volume_db = DatosVoces.VOLUMEN_DB
	_voz.play()


func _parar_reproductor() -> void:
	_voz_cambiando = false
	if _voz != null:
		_voz.stop()
		_voz.volume_db = DatosVoces.VOLUMEN_DB


func _voz_acabo() -> void:
	# Una voz cortada con stop() no emite `finished`; la que acaba de verdad, sí. Si acaba la ANTERIOR durante el
	# fundido de cambio, no es la nueva la que terminó: se ignora (la nueva empieza al final del fundido).
	if _voz_cambiando:
		return
	if _voz_activa and not _voz_simulada:
		_acabar_voz()


func _acabar_voz() -> void:
	var clave: String = _voz_clave
	_voz_activa = false
	_voz_clave = ""
	_voz_restante = 0.0
	set_process(false)
	_ducking(false)
	voz_terminada.emit(clave)


func _process(delta: float) -> void:
	if _voz_activa and _voz_simulada:
		# Como el audio real, la voz simulada dura segundos reales aunque el juego vaya más lento o más rápido.
		_voz_restante -= delta / maxf(Engine.time_scale, 0.01)
		if _voz_restante <= 0.0:
			_acabar_voz()


## Corta la voz que suene (fundido corto) y suelta el ducking. Sin voz, no hace nada.
func detener_voz() -> void:
	if not _voz_activa:
		return
	if _voz_fundido != null and _voz_fundido.is_valid():
		_voz_fundido.kill()
	_voz_cambiando = false
	if _voz != null and _voz.playing:
		_voz_fundido = create_tween().set_ignore_time_scale(true)
		_voz_fundido.tween_property(_voz, "volume_db", DatosVoces.SILENCIO_DB, DatosVoces.FUNDIDO_CORTE)
		_voz_fundido.tween_callback(_parar_reproductor)
	_acabar_voz()


func voz_sonando() -> bool:
	return _voz_activa


## Identificador de la reproducción que suena (0 si ninguna): distingue dos reproducciones de la misma clave.
func id_voz() -> int:
	return _voz_n if _voz_activa else 0


## Clave de la voz que suena ("" si ninguna).
func clave_voz() -> String:
	return _voz_clave


func _al_cambiar_ajuste(clave: String) -> void:
	if clave == DatosVoces.AJUSTE and not voces_activadas():
		detener_voz()
	elif clave == "idioma":
		detener_voz()


## ¿Está bajada la mezcla por una voz?
func ducking_activo() -> bool:
	return _duck_activo


## Efecto que baja el bus de efectos (null si aún no se creó). Su volumen es la mezcla de la voz; el del bus es del usuario.
func efecto_ducking() -> AudioEffectAmplify:
	return _duck_efecto


## Baja (o devuelve) la música y el bus de efectos con rampa. La música pasa por nivel_musica_db (el más fuerte con la
## atenuación); los efectos, por un AudioEffectAmplify propio, así el volumen del usuario en el bus no se pisa.
func _ducking(activo: bool) -> void:
	_duck_activo = activo
	var rampa: float = DatosVoces.RAMPA_BAJADA if activo else DatosVoces.RAMPA_SUBIDA
	_ajustar_nivel(rampa)
	var efecto: AudioEffectAmplify = _asegurar_efecto_ducking()
	if efecto == null:
		return
	if _duck_rampa != null and _duck_rampa.is_valid():
		_duck_rampa.kill()
	_duck_rampa = create_tween().set_ignore_time_scale(true)
	_duck_rampa.tween_property(efecto, "volume_db", DatosVoces.DUCKING_SFX_DB if activo else 0.0, rampa)


func _asegurar_efecto_ducking() -> AudioEffectAmplify:
	var bus: int = AudioServer.get_bus_index(DatosSonido.BUS_EFECTOS)
	if bus < 0:
		return null
	if _duck_efecto != null:
		for i: int in range(AudioServer.get_bus_effect_count(bus)):
			if AudioServer.get_bus_effect(bus, i) == _duck_efecto:
				return _duck_efecto
	_duck_efecto = AudioEffectAmplify.new()
	_duck_efecto.volume_db = 0.0
	AudioServer.add_bus_effect(bus, _duck_efecto)
	return _duck_efecto
