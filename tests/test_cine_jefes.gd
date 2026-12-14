extends RefCounted

## V2.1: cinemáticas de jefe (entrada, fase, derrota). Sin pantalla la cinemática se enciende con `CineJefe.forzar` y se mueve a mano
## con `avanzar(dt)`: así se comprueba su reloj, sus estados finales y que nada corre mientras dura, sin esperas reales.

const PASO: float = 1.0 / 60.0


func _flujo_jefe(arbol: SceneTree, zona: int, clase: StringName = &"script_kiddie") -> Partida:
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	flujo.bot = true
	flujo.inmortal = true
	flujo.historia = {}
	arbol.root.add_child(flujo)
	var datos: Dictionary = Juego.datos_iniciales(clase, 300 + zona)
	datos.merge({"zona": zona, "sala": Sector.PASOS.size() - 1}, true)
	flujo.continuar(datos)
	return flujo


## Espera a que aparezca el jefe de la sala (devuelve null si no aparece).
func _esperar_jefe(arbol: SceneTree, flujo: Partida) -> Jefe:
	for i: int in range(ceili((DatosZonas.PAUSA_OLEADA + DatosZonas.AVISO_APARICION) * 60.0) + 90):
		await arbol.physics_frame
		if is_instance_valid(flujo.sala) and is_instance_valid(flujo.sala.jefe):
			break
	return flujo.sala.jefe if is_instance_valid(flujo.sala) and is_instance_valid(flujo.sala.jefe) else null


## Jefe de la zona con la cinemática ya creada y su reloj parado (lo mueve la prueba).
func _jefe_con_cine(arbol: SceneTree, zona: int) -> Array:
	CineJefe.forzar = true
	var flujo: Partida = _flujo_jefe(arbol, zona)
	var jefe: Jefe = await _esperar_jefe(arbol, flujo)
	if jefe != null and jefe.cine != null:
		jefe.cine.set_process(false)
	return [flujo, jefe]


func _limpiar(arbol: SceneTree, flujo: Partida) -> void:
	arbol.paused = false
	CineJefe.forzar = false
	Guardado.historia.erase("cine_jefes")
	Efectos.restaurar_lenta()
	if is_instance_valid(flujo):
		flujo.free()


## Mueve el reloj hasta el final y devuelve los segundos que hicieron falta desde el primer fotograma.
func _correr(cine: CineJefe) -> float:
	var inicio: float = cine.t
	var pasos: int = 0
	while not cine.acabada and pasos < 2000:
		cine.avanzar(PASO)
		pasos += 1
	return cine.t - inicio


func test_datos_de_cada_jefe_con_texto_es_en(_arbol: SceneTree) -> String:
	for id: StringName in DatosZonas.JEFES:
		if not DatosCineJefes.JEFES.has(id):
			return "Falta la cinemática de %s" % id
		var larga: float = DatosCineJefes.duracion(DatosCineJefes.etapas(id, false))
		var corta: float = DatosCineJefes.duracion(DatosCineJefes.etapas(id, true))
		if larga < DatosCineJefes.ENTRADA_MIN or larga > DatosCineJefes.ENTRADA_MAX:
			return "La entrada larga de %s dura %.2f s (debe ser 3–6)" % [id, larga]
		if corta > DatosCineJefes.CORTA_MAX or corta <= 0.0:
			return "La entrada corta de %s dura %.2f s (debe ser ≤ 1,5)" % [id, corta]
		for clave: String in DatosCineJefes.claves(id):
			TranslationServer.set_locale("es")
			var es: String = TranslationServer.translate(clave)
			TranslationServer.set_locale("en")
			var en: String = TranslationServer.translate(clave)
			TranslationServer.set_locale("es")
			if es == clave or en == clave or es.is_empty() or en.is_empty() or es == en:
				return "La clave %s de %s no tiene español e inglés distintos" % [clave, id]
		if not DatosCineJefes.datos(id)["color"] is Color:
			return "%s sin color" % id
	var fase: float = DatosCineJefes.duracion(DatosCineJefes.FASE_ETAPAS)
	var derrota: float = DatosCineJefes.duracion(DatosCineJefes.DERROTA_ETAPAS)
	if fase < 0.8 or fase > 1.5:
		return "La transición de fase dura %.2f s (debe ser 0,8–1,5)" % fase
	if derrota < 2.0 or derrota > 4.0:
		return "La derrota dura %.2f s (debe ser 2–4)" % derrota
	return ""


func test_entrada_pausa_dura_y_deja_el_estado_final(arbol: SceneTree) -> String:
	Guardado.historia.erase("cine_jefes")
	for zona: int in [1, 2, 3]:
		var piezas: Array = await _jefe_con_cine(arbol, zona)
		var flujo: Partida = piezas[0]
		var jefe: Jefe = piezas[1]
		if jefe == null or jefe.cine == null:
			_limpiar(arbol, flujo)
			return "No hubo entrada cinemática del jefe de la zona %d" % zona
		var id: StringName = jefe.id_jefe
		var cine: CineJefe = jefe.cine
		var error: String = ""
		if cine.corta:
			error = "%s: el primer encuentro debe ser largo" % id
		if not arbol.paused or jefe.visible or not jefe.con_cine:
			error = "%s: la entrada debe pausar el juego y esconder al jefe hasta su aparición" % id
		var segundos: float = _correr(cine)
		if segundos < DatosCineJefes.ENTRADA_MIN - 0.1 or segundos > DatosCineJefes.ENTRADA_MAX + 0.1:
			error = "%s: la entrada duró %.2f s" % [id, segundos]
		if arbol.paused or not jefe.visible or jefe.cine != null or jefe.presentacion > DatosCineJefes.GRACIA or jefe.process_mode != Node.PROCESS_MODE_INHERIT:
			error = "%s: estado final de la entrada incorrecto" % id
		if flujo.sala.camara_libre or Sonido.atenuada() or not jefe.is_physics_processing():
			error = "%s: la cámara, la música o el jefe no quedaron como antes" % id
		if int(Guardado.historia.get("cine_jefes", {}).get(String(id), 0)) != 1:
			error = "%s: el encuentro no quedó anotado" % id
		_limpiar(arbol, flujo)
		if not error.is_empty():
			return error
	return ""


func test_segundo_encuentro_es_corto(arbol: SceneTree) -> String:
	Guardado.historia.erase("cine_jefes")
	var primera: Array = await _jefe_con_cine(arbol, 1)
	var jefe: Jefe = primera[1]
	if jefe == null or jefe.cine == null or jefe.cine.corta:
		_limpiar(arbol, primera[0])
		return "El primer encuentro debía ser largo"
	_correr(jefe.cine)
	primera[0].free()
	arbol.paused = false
	var segunda: Array = await _jefe_con_cine(arbol, 1)
	var otro: Jefe = segunda[1]
	var error: String = ""
	if otro == null or otro.cine == null:
		error = "No hubo entrada en el segundo encuentro"
	elif not otro.cine.corta or otro.cine.duracion() > DatosCineJefes.CORTA_MAX:
		error = "El segundo encuentro debe ser corto (≤ 1,5 s): dura %.2f" % otro.cine.duracion()
	else:
		var segundos: float = _correr(otro.cine)
		if segundos > DatosCineJefes.CORTA_MAX + 0.05 or arbol.paused or not otro.visible:
			error = "La entrada corta no terminó bien (%.2f s)" % segundos
	_limpiar(arbol, segunda[0])
	return error


func test_se_salta_y_deja_el_estado_final(arbol: SceneTree) -> String:
	Guardado.historia.erase("cine_jefes")
	var piezas: Array = await _jefe_con_cine(arbol, 3)
	var flujo: Partida = piezas[0]
	var jefe: Jefe = piezas[1]
	if jefe == null or jefe.cine == null:
		_limpiar(arbol, flujo)
		return "No hubo entrada de ARCONTE"
	var cine: CineJefe = jefe.cine
	var estaba_pausado: bool = arbol.paused
	for i: int in range(50):
		cine.avanzar(PASO)
	var a_medias: bool = not cine.acabada and jefe.cine == cine and not jefe.visible
	cine.saltar()
	var error: String = ""
	if not estaba_pausado or not a_medias:
		error = "La entrada debía estar a medias y con el juego en pausa"
	elif not cine.acabada or not cine.saltada or arbol.paused or not jefe.visible or jefe.cine != null:
		error = "Saltar no dejó al jefe colocado y el juego en marcha"
	elif flujo.sala.camara_libre or Sonido.atenuada() or jefe.presentacion > DatosCineJefes.GRACIA or not jefe.is_physics_processing():
		error = "Saltar no restauró la cámara, la música o la calma del jefe"
	_limpiar(arbol, flujo)
	return error


func test_durante_la_entrada_nada_corre_ni_hace_dano(arbol: SceneTree) -> String:
	Guardado.historia.erase("cine_jefes")
	var piezas: Array = await _jefe_con_cine(arbol, 1)
	var flujo: Partida = piezas[0]
	var jefe: Jefe = piezas[1]
	if jefe == null or jefe.cine == null:
		_limpiar(arbol, flujo)
		return "No hubo entrada de CERBERO"
	var jugador: Jugador = flujo.sala.jugador
	var vida: float = jugador.salud.vida
	var tiempo: float = flujo.sala.tiempo
	var presentacion: float = jefe.presentacion
	var duracion: float = float(jefe.registro["duracion"])
	var etapa: Jefe.Etapa = jefe.etapa
	var posicion: Vector2 = jefe.global_position
	for i: int in range(40):
		await arbol.physics_frame
	var error: String = ""
	if not arbol.paused:
		error = "El juego debe estar en pausa durante la entrada"
	elif jugador.salud.vida != vida or jefe.salud.vida != jefe.salud.maxima():
		error = "Nadie debe recibir daño durante la entrada"
	elif not is_equal_approx(flujo.sala.tiempo, tiempo) or not is_equal_approx(jefe.presentacion, presentacion):
		error = "El reloj de la sala o la presentación avanzaron durante la entrada"
	elif not is_equal_approx(float(jefe.registro["duracion"]), duracion) or jefe.etapa != etapa or jefe.global_position != posicion:
		error = "El jefe actuó durante la entrada (desgaste o patrones)"
	elif jefe.salud.recibir(Golpe.new(50.0)) != 0.0:
		error = "El jefe debe ser invulnerable durante la entrada"
	_limpiar(arbol, flujo)
	return error


func test_transicion_de_fase_es_breve_e_invulnerable(arbol: SceneTree) -> String:
	Guardado.historia.erase("cine_jefes")
	var piezas: Array = await _jefe_con_cine(arbol, 1)
	var flujo: Partida = piezas[0]
	var jefe: Jefe = piezas[1]
	if jefe == null or jefe.cine == null:
		_limpiar(arbol, flujo)
		return "No hubo entrada de CERBERO"
	_correr(jefe.cine)
	jefe.salud.invulnerable = false
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * (1.0 - DatosJefes.UMBRALES[0]) + 5.0))
	var cine: CineJefe = null
	for hijo: Node in flujo.sala.get_children():
		if hijo is CineJefe and (hijo as CineJefe).tipo == CineJefe.Tipo.FASE:
			cine = hijo as CineJefe
	var error: String = ""
	if jefe.fase != 2 or jefe.etapa != Jefe.Etapa.TRANSICION or not jefe.salud.invulnerable:
		error = "El jefe debe pasar a la fase 2 invulnerable"
	elif cine == null:
		error = "La transición de fase no tiene cinemática"
	elif arbol.paused:
		error = "La transición de fase no debe pausar el juego"
	else:
		cine.set_process(false)
		var segundos: float = _correr(cine)
		if segundos < 0.8 or segundos > 1.5:
			error = "La transición dura %.2f s" % segundos
		elif not cine.acabada or arbol.paused:
			error = "La transición de fase no terminó"
	_limpiar(arbol, flujo)
	return error


func test_derrota_restaura_la_escala_y_la_recompensa_es_unica(arbol: SceneTree) -> String:
	Guardado.historia.erase("cine_jefes")
	var piezas: Array = await _jefe_con_cine(arbol, 2)
	var flujo: Partida = piezas[0]
	var jefe: Jefe = piezas[1]
	if jefe == null or jefe.cine == null:
		_limpiar(arbol, flujo)
		return "No hubo entrada de la Archivista"
	_correr(jefe.cine)
	var escala: float = Engine.time_scale
	var sala: Sala = flujo.sala
	jefe.salud.invulnerable = false
	# V2.5: sin el suelo de fase (Salud.suelo), que impide matarlo de un golpe desde la fase 1.
	jefe.salud.suelo = 0.0
	jefe.sin_tope = true
	jefe.salud.recibir(Golpe.new(jefe.salud.maxima() * 2.0))
	var cine: CineJefe = null
	for hijo: Node in sala.get_children():
		if hijo is CineJefe and (hijo as CineJefe).tipo == CineJefe.Tipo.DERROTA:
			cine = hijo as CineJefe
	var error: String = ""
	if cine == null:
		error = "La derrota no tiene cinemática"
	else:
		cine.set_process(false)
		var segundos: float = _correr(cine)
		if segundos < 2.0 or segundos > 4.0:
			error = "La derrota dura %.2f s" % segundos
		elif not is_equal_approx(Engine.time_scale, escala) or Efectos.lenta_activa():
			error = "La derrota no restauró la escala de tiempo"
		elif sala.camara_libre:
			error = "La derrota dejó la cámara libre"
	if error.is_empty():
		# La recompensa de la sala: una sola vez por derrota (aunque Partida y Modo la pidan a la vez).
		var primera: bool = CineJefe.recompensa(sala, Vector2(100, 100))
		var segunda: bool = CineJefe.recompensa(sala, Vector2(100, 100))
		if not primera or segunda:
			error = "La recompensa debe soltarse una sola vez"
	_limpiar(arbol, flujo)
	return error


func test_camara_lenta_convive_con_hit_stop_y_se_restaura(arbol: SceneTree) -> String:
	var anterior: float = Engine.time_scale
	var forzado: bool = Efectos.forzar
	Efectos.forzar = true
	var error: String = ""
	if not Efectos.camara_lenta(0.25, 5.0) or not is_equal_approx(Engine.time_scale, anterior * 0.25) or not Efectos.lenta_activa():
		error = "La cámara lenta no aplicó su escala"
	Efectos.restaurar_lenta()
	if error.is_empty() and (not is_equal_approx(Engine.time_scale, anterior) or Efectos.lenta_activa()):
		error = "restaurar_lenta no devolvió la escala"
	# Hit-stop dentro de la cámara lenta: al acabar la lenta mientras dura el impacto, el impacto restaura la escala de antes.
	if error.is_empty():
		Efectos.camara_lenta(0.25, 5.0)
		Efectos.hit_stop(40.0)
		Efectos.restaurar_lenta()
		await arbol.create_timer(0.12, true, false, true).timeout
		while Efectos._pausa_impacto != null:
			await arbol.process_frame
		if not is_equal_approx(Engine.time_scale, anterior):
			error = "Hit-stop + cámara lenta dejaron la escala en %s" % Engine.time_scale
	# Cambio de escena: liberar la cinemática de derrota restaura la escala.
	Engine.time_scale = anterior
	Efectos.restaurar_lenta()
	Efectos.forzar = forzado
	return error


func test_sin_pantalla_no_hay_cinematica_y_queda_la_presentacion(arbol: SceneTree) -> String:
	CineJefe.forzar = false
	var flujo: Partida = _flujo_jefe(arbol, 1)
	var jefe: Jefe = await _esperar_jefe(arbol, flujo)
	var error: String = ""
	if jefe == null:
		error = "No apareció el jefe"
	elif jefe.cine != null or jefe.con_cine or arbol.paused or not jefe.visible:
		error = "Sin pantalla (headless/bot) no debe haber cinemática: queda la presentación de siempre"
	elif jefe.presentacion <= 0.0 or not jefe.salud.invulnerable:
		error = "La presentación de siempre debe seguir invulnerable"
	_limpiar(arbol, flujo)
	return error


func test_infinito_solo_la_primera_entrada_es_larga(_arbol: SceneTree) -> String:
	var modo: Modo = Modo.de(DatosArcade.INFINITO)
	var sala: Sala = Sala.new()
	var error: String = ""
	Juego.partida["arcade"] = {"inicio": 0}
	sala.oleada = 1
	if modo.cine_jefe_corta(sala):
		error = "El primer jefe del Infinito debe poder ser largo"
	Juego.partida["arcade"] = {"inicio": DatosArcade.JEFE_CADA}
	sala.oleada = 5
	if not modo.cine_jefe_corta(sala):
		error = "Del segundo jefe del Infinito en adelante la entrada es corta"
	if Modo.historia().cine_jefe_corta(sala) or Modo.de(DatosArcade.SPRINT).cine_jefe_corta(sala):
		error = "La historia y el Sprint siguen la regla de segundo encuentro"
	Juego.partida.erase("arcade")
	sala.free()
	return error
