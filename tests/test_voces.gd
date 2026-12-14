extends RefCounted

## V2.6: voces habladas pregrabadas. Hoy no existe ningún archivo: sin voz el juego va exactamente igual; con
## Sonido.voces_simuladas (clave -> duración) se comprueba todo lo demás sin audio.

const CLAVE_LARGA: String = "ECO_1"
const CLAVE_CORTA: String = "JEFE1_1"


func _previo() -> Dictionary:
	return {"valores": Ajustes.valores.duplicate(true), "persistir": Ajustes.persistir, "escala": Engine.time_scale}


func _restaurar(previo: Dictionary) -> void:
	Sonido.detener_voz()
	Sonido.voces_simuladas.clear()
	Sonido.registrar_voces = false
	Sonido.voces_pedidas.clear()
	Sonido.atenuar(&"prueba_voces", false)
	Sonido.atenuar(&"cine_jefe", false)
	Ajustes.valores.clear()
	Ajustes.valores.merge(previo["valores"])
	Ajustes.aplicar(false)
	Ajustes.persistir = previo["persistir"]
	Engine.time_scale = previo["escala"]


func _esperar(arbol: SceneTree, veces: int) -> void:
	for _vez: int in range(veces):
		await arbol.process_frame


func _dialogo(arbol: SceneTree, pasos: Array[Dictionary], auto: float = 0.0) -> Dialogo:
	var caja: Dialogo = Dialogo.new()
	caja.auto = auto
	arbol.root.add_child(caja)
	caja.mostrar(pasos)
	return caja


## Fotogramas (a 60 por segundo) que tarda en cerrarse un diálogo que avanza solo con una línea.
func _fotogramas_hasta_cerrar(arbol: SceneTree, clave: String, quien: StringName) -> int:
	var cerrado: Array[bool] = [false]
	var caja: Dialogo = Dialogo.new()
	caja.auto = DatosDialogos.ESPERA_LINEA
	caja.terminado.connect(func(_opcion: StringName) -> void: cerrado[0] = true)
	arbol.root.add_child(caja)
	caja.mostrar([{"quien": quien, "texto": clave}] as Array[Dictionary])
	var cuadros: int = 0
	while not cerrado[0] and cuadros < 1500:
		await arbol.process_frame
		cuadros += 1
	caja.free()
	return cuadros


## ¿Sonó algún efecto (el blip del letra a letra) durante los fotogramas que se esperan?
func _blips_durante(arbol: SceneTree, caja: Dialogo, veces: int) -> bool:
	var sono: bool = false
	for _vez: int in range(veces):
		Sonido._fotograma_sfx = -1
		await arbol.process_frame
		sono = sono or Sonido._fotograma_sfx != -1
		if caja.completo():
			break
	return sono


func _cine(arbol: SceneTree, bot: bool = false) -> Cinematica:
	var cine: Cinematica = Cinematica.new()
	cine.bot = bot
	arbol.root.add_child(cine)
	# Sin guion propio: las pruebas ejecutan los pasos a mano y miran lo que queda esperando.
	cine.set_process(false)
	return cine


func test_sin_archivos_el_juego_va_igual(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Sonido.voces_simuladas.clear()
	var fallos: PackedStringArray = []
	if Sonido.reproducir_voz(CLAVE_LARGA) != 0.0 or Sonido.duracion_voz(CLAVE_LARGA) != 0.0 or Sonido.tiene_voz(CLAVE_LARGA):
		fallos.append("hay voz sin archivo")
	if Sonido.voz_sonando() or Sonido.ducking_activo() or not is_equal_approx(Sonido.nivel_musica_db(), 0.0):
		fallos.append("la mezcla cambió sin voz")
	if DatosVoces.ruta(CLAVE_LARGA, "es") != "res://assets/voces/es/eco_1.ogg" or DatosVoces.ruta("X_1", "es_ES") != "res://assets/voces/es/x_1.ogg":
		fallos.append("ruta de archivo: %s" % DatosVoces.ruta(CLAVE_LARGA, "es"))
	var caja: Dialogo = _dialogo(arbol, [{"quien": &"eco", "texto": CLAVE_LARGA}] as Array[Dictionary])
	if caja._voz_clave != "" or not is_equal_approx(caja._seg_letra, DatosDialogos.LETRA):
		fallos.append("el diálogo cambió el ritmo sin voz")
	if not await _blips_durante(arbol, caja, 30):
		fallos.append("sin voz debe sonar el blip del letra a letra")
	caja.free()
	# Cinemática: el paso de terminal dura lo de siempre.
	var cine: Cinematica = _cine(arbol)
	var texto: String = cine.tr(CLAVE_LARGA)
	cine._ejecutar({"t": "terminal", "texto": CLAVE_LARGA})
	if not is_equal_approx(cine._espera, texto.length() * DatosDialogos.LETRA + DatosDialogos.ESPERA_LINEA):
		fallos.append("el terminal sin voz cambió de duración (%s)" % cine._espera)
	cine._espera = 0.0
	cine._ejecutar({"t": "terminal", "texto": CLAVE_LARGA, "s": 1.4})
	if not is_equal_approx(cine._espera, 1.4):
		fallos.append("el terminal con duración propia cambió (%s)" % cine._espera)
	cine.free()
	_restaurar(previo)
	return "; ".join(fallos)


func test_voz_simulada_duracion_estado_y_corte(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Sonido.voces_simuladas = {"A_1": 0.2, "B_1": 5.0}
	var fallos: PackedStringArray = []
	var fines: Array[String] = []
	var oyente: Callable = func(clave: String) -> void: fines.append(clave)
	Sonido.voz_terminada.connect(oyente)
	if not is_equal_approx(Sonido.duracion_voz("A_1"), 0.2) or not Sonido.tiene_voz("A_1") or Sonido.tiene_voz("NO_EXISTE"):
		fallos.append("duración simulada")
	var devuelta: float = Sonido.reproducir_voz("A_1")
	if not is_equal_approx(devuelta, 0.2) or not Sonido.voz_sonando() or Sonido.clave_voz() != "A_1" or not Sonido.ducking_activo():
		fallos.append("reproducir_voz no deja la voz sonando con ducking")
	await _esperar(arbol, 20)
	if Sonido.voz_sonando() or Sonido.ducking_activo() or fines != ["A_1"]:
		fallos.append("la voz simulada no acabó sola (%s)" % str(fines))
	# Una voz nueva corta la anterior; detener la suelta todo.
	Sonido.reproducir_voz("B_1")
	Sonido.reproducir_voz("A_1")
	if Sonido.clave_voz() != "A_1" or not Sonido.voz_sonando():
		fallos.append("la voz nueva no corta la anterior")
	Sonido.detener_voz()
	if Sonido.voz_sonando() or Sonido.ducking_activo() or Sonido.clave_voz() != "":
		fallos.append("detener_voz no suelta")
	Sonido.detener_voz()
	if Sonido.reproducir_voz("NO_EXISTE") != 0.0 or Sonido.reproducir_voz("") != 0.0:
		fallos.append("una clave sin archivo suena")
	Sonido.voz_terminada.disconnect(oyente)
	_restaurar(previo)
	return "; ".join(fallos)


func test_dialogo_con_voz_sin_blip_y_ritmo_repartido(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Sonido.voces_simuladas = {CLAVE_LARGA: 8.0}
	var fallos: PackedStringArray = []
	var caja: Dialogo = _dialogo(arbol, [{"quien": &"eco", "texto": CLAVE_LARGA}] as Array[Dictionary])
	var letras: int = caja._texto.get_total_character_count()
	if caja._voz_clave != CLAVE_LARGA or not Sonido.voz_sonando():
		fallos.append("la línea no pidió su voz")
	var esperado: float = DatosVoces.ritmo_letra(8.0, letras)
	if not is_equal_approx(caja._seg_letra, esperado) or caja._seg_letra < DatosVoces.LETRA_MIN or caja._seg_letra > DatosVoces.LETRA_MAX:
		fallos.append("ritmo fuera de lo acotado (%s)" % caja._seg_letra)
	if float(letras) * caja._seg_letra > 8.0:
		fallos.append("el texto acaba después que el audio")
	if await _blips_durante(arbol, caja, 400):
		fallos.append("con voz suena el blip del letra a letra")
	if not caja.completo() and float(letras) * caja._seg_letra < 6.0:
		fallos.append("no completó")
	# Ritmo acotado: una voz muy larga para pocas letras no baja de LETRA_MAX por carácter; una muy corta no sube de LETRA_MIN.
	if DatosVoces.ritmo_letra(60.0, 10) != DatosVoces.LETRA_MAX or DatosVoces.ritmo_letra(0.1, 500) != DatosVoces.LETRA_MIN:
		fallos.append("ritmo sin acotar")
	caja.free()
	if Sonido.voz_sonando() or Sonido.ducking_activo():
		fallos.append("liberar la caja no soltó la voz")
	_restaurar(previo)
	return "; ".join(fallos)


func test_linea_automatica_se_alarga_y_nunca_se_acorta(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Sonido.voces_simuladas.clear()
	var fallos: PackedStringArray = []
	var base: int = await _fotogramas_hasta_cerrar(arbol, CLAVE_CORTA, &"cerbero")
	# Voz más larga que lo previsto: dura voz + cola.
	Sonido.voces_simuladas = {CLAVE_CORTA: 3.0}
	var larga: int = await _fotogramas_hasta_cerrar(arbol, CLAVE_CORTA, &"cerbero")
	if larga < int((3.0 + DatosVoces.COLA) * 60.0) - 1:
		fallos.append("con voz de 3 s la línea dura %d fotogramas" % larga)
	if larga <= base:
		fallos.append("la línea no se alargó (%d -> %d)" % [base, larga])
	# Voz más corta que lo previsto: nunca dura menos que hoy.
	Sonido.voces_simuladas = {CLAVE_CORTA: 0.2}
	var corta: int = await _fotogramas_hasta_cerrar(arbol, CLAVE_CORTA, &"cerbero")
	if corta < base - 1:
		fallos.append("la línea con voz corta se acortó (%d < %d)" % [corta, base])
	if Sonido.voz_sonando() or Sonido.ducking_activo():
		fallos.append("quedó la voz sonando")
	_restaurar(previo)
	return "; ".join(fallos)


func test_cinematica_alarga_planos_y_nunca_los_acorta(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	var fallos: PackedStringArray = []
	var cine: Cinematica = _cine(arbol)
	var texto: String = cine.tr(CLAVE_CORTA)
	var previsto: float = texto.length() * DatosDialogos.LETRA + DatosDialogos.ESPERA_LINEA
	# Terminal con voz larga: voz + cola, sin blip.
	Sonido.voces_simuladas = {CLAVE_CORTA: 6.0}
	cine._ejecutar({"t": "terminal", "texto": CLAVE_CORTA})
	if not is_equal_approx(cine._espera, 6.0 + DatosVoces.COLA) or not Sonido.voz_sonando():
		fallos.append("terminal con voz larga: espera %s" % cine._espera)
	# Voz corta: la duración de siempre.
	Sonido.detener_voz()
	cine._espera = 0.0
	Sonido.voces_simuladas = {CLAVE_CORTA: 0.1}
	cine._ejecutar({"t": "terminal", "texto": CLAVE_CORTA})
	if not is_equal_approx(cine._espera, previsto):
		fallos.append("terminal con voz corta: espera %s, antes %s" % [cine._espera, previsto])
	# Con duración propia ("s") la voz larga la alarga y la corta no la acorta.
	Sonido.detener_voz()
	cine._espera = 0.0
	Sonido.voces_simuladas = {CLAVE_CORTA: 4.0}
	cine._ejecutar({"t": "terminal", "texto": CLAVE_CORTA, "s": 1.4})
	if not is_equal_approx(cine._espera, 4.0 + DatosVoces.COLA):
		fallos.append("terminal con s: %s" % cine._espera)
	Sonido.detener_voz()
	cine._espera = 0.0
	Sonido.voces_simuladas = {CLAVE_CORTA: 0.5}
	cine._ejecutar({"t": "terminal", "texto": CLAVE_CORTA, "s": 1.4})
	if not is_equal_approx(cine._espera, 1.4):
		fallos.append("terminal con s y voz corta: %s" % cine._espera)
	# Susurro de gc.
	Sonido.detener_voz()
	cine._espera = 0.0
	Sonido.voces_simuladas = {"CINE_INTRO_GC": 5.0}
	cine._ejecutar({"t": "susurro", "texto": "CINE_INTRO_GC", "s": 1.6})
	if not is_equal_approx(cine._espera, 5.0 + DatosVoces.COLA):
		fallos.append("susurro con voz larga: %s" % cine._espera)
	Sonido.detener_voz()
	cine._espera = 0.0
	Sonido.voces_simuladas = {"CINE_INTRO_GC": 0.3}
	cine._ejecutar({"t": "susurro", "texto": "CINE_INTRO_GC", "s": 1.6})
	if not is_equal_approx(cine._espera, 1.6):
		fallos.append("susurro con voz corta: %s" % cine._espera)
	# Texto con formato (args): nunca tiene voz, aunque exista un archivo con su clave.
	Sonido.detener_voz()
	Sonido.voces_simuladas = {"POS_5": 5.0}
	cine._espera = 0.0
	cine._ejecutar({"t": "linea", "quien": &"gc", "texto": "POS_5", "args": [3]})
	if Sonido.voz_sonando():
		fallos.append("una línea con formato suena")
	cine.free()
	# El bot no habla ni cambia sus tiempos.
	Sonido.voces_simuladas = {CLAVE_CORTA: 6.0}
	var bot: Cinematica = _cine(arbol, true)
	bot._ejecutar({"t": "terminal", "texto": CLAVE_CORTA})
	if Sonido.voz_sonando() or not is_equal_approx(bot._espera, previsto):
		fallos.append("el bot no debe cambiar de tiempos (%s)" % bot._espera)
	bot.free()
	_restaurar(previo)
	return "; ".join(fallos)


func test_saltar_corta_la_voz_y_los_buses_vuelven(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Ajustes.persistir = false
	Sonido.voces_simuladas = {CLAVE_CORTA: 9.0, CLAVE_LARGA: 9.0}
	var fallos: PackedStringArray = []
	var sfx: int = AudioServer.get_bus_index(DatosSonido.BUS_EFECTOS)
	var volumen_sfx: float = AudioServer.get_bus_volume_linear(sfx)
	# 1) Saltar una cinemática mientras habla un terminal.
	var cine: Cinematica = _cine(arbol)
	cine._ejecutar({"t": "terminal", "texto": CLAVE_CORTA})
	if not Sonido.voz_sonando() or not Sonido.ducking_activo():
		fallos.append("el terminal no habló")
	cine.saltar()
	if Sonido.voz_sonando() or Sonido.ducking_activo() or not is_equal_approx(Sonido.nivel_musica_db(), 0.0):
		fallos.append("saltar no soltó la voz")
	cine.free()
	# 2) Saltar mientras habla una línea de su diálogo y salir del árbol sin terminar.
	var otra: Cinematica = _cine(arbol)
	otra._ejecutar({"t": "linea", "quien": &"cerbero", "texto": CLAVE_CORTA})
	if not Sonido.voz_sonando():
		fallos.append("la línea de la cinemática no habló")
	otra.saltar()
	if Sonido.voz_sonando() or Sonido.ducking_activo():
		fallos.append("saltar no cortó la voz de la línea")
	otra.free()
	var tercera: Cinematica = _cine(arbol)
	tercera._ejecutar({"t": "terminal", "texto": CLAVE_CORTA})
	tercera.free()
	if Sonido.voz_sonando() or Sonido.ducking_activo():
		fallos.append("salir del árbol no soltó la voz")
	# 3) Los buses vuelven a su nivel (la rampa de subida acaba en menos de medio segundo).
	await _esperar(arbol, 45)
	if Sonido.efecto_ducking() == null or absf(Sonido.efecto_ducking().volume_db) > 0.05:
		fallos.append("el bus de efectos no vuelve a 0 dB")
	if not is_equal_approx(AudioServer.get_bus_volume_linear(sfx), volumen_sfx):
		fallos.append("cambió el volumen del usuario del bus de efectos")
	# 4) Saltar un diálogo (Esc): las líneas saltadas no suenan.
	var pasos: Array[Dictionary] = [{"quien": &"eco", "texto": CLAVE_LARGA}, {"quien": &"cerbero", "texto": CLAVE_CORTA}, {"quien": &"eco", "texto": CLAVE_LARGA}]
	var caja: Dialogo = _dialogo(arbol, pasos)
	Sonido.registrar_voces = true
	Sonido.voces_pedidas.clear()
	caja.saltar()
	if Sonido.voz_sonando() or not Sonido.voces_pedidas.is_empty():
		fallos.append("saltar el diálogo no debe sonar (%s)" % str(Sonido.voces_pedidas))
	caja.free()
	# 5) Avanzar a mano: la voz de la línea siguiente corta la anterior; cerrar la suelta.
	var manual: Dialogo = _dialogo(arbol, pasos)
	if Sonido.clave_voz() != CLAVE_LARGA:
		fallos.append("la primera línea no habló")
	manual.avanzar()
	if not Sonido.voz_sonando() or Sonido.clave_voz() != CLAVE_LARGA:
		fallos.append("completar el texto no debe cortar la voz")
	manual.avanzar()
	if Sonido.clave_voz() != CLAVE_CORTA:
		fallos.append("avanzar no arranca la voz siguiente (%s)" % Sonido.clave_voz())
	manual.avanzar()
	manual.avanzar()
	manual.avanzar()
	manual.avanzar()
	if manual.abierto() or Sonido.voz_sonando() or Sonido.ducking_activo():
		fallos.append("al cerrar el diálogo quedó la voz")
	manual.free()
	# 6) Una línea sin voz tras una con voz corta la anterior.
	Sonido.voces_simuladas = {CLAVE_LARGA: 9.0}
	var mixto: Dialogo = _dialogo(arbol, [{"quien": &"eco", "texto": CLAVE_LARGA}, {"quien": &"cerbero", "texto": CLAVE_CORTA}] as Array[Dictionary])
	mixto.avanzar()
	mixto.avanzar()
	if Sonido.voz_sonando():
		fallos.append("la línea sin voz no cortó la anterior")
	mixto.free()
	await _esperar(arbol, 45)
	if absf(Sonido.efecto_ducking().volume_db) > 0.05 or not is_equal_approx(Sonido.nivel_musica_db(), 0.0):
		fallos.append("los buses no volvieron tras los diálogos")
	_restaurar(previo)
	return "; ".join(fallos)


func test_ducking_el_mas_fuerte_y_volumen_del_usuario(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Ajustes.persistir = false
	Sonido.voces_simuladas = {"A_1": 30.0}
	var fallos: PackedStringArray = []
	var sfx: int = AudioServer.get_bus_index(DatosSonido.BUS_EFECTOS)
	var interfaz: int = AudioServer.get_bus_index(&"Interfaz")
	var efectos_interfaz: int = AudioServer.get_bus_effect_count(interfaz)
	var dialogo_db: float = linear_to_db(1.0 - DatosSonido.ATENUACION_MUSICA)
	Ajustes.cambiar("vol_sfx", 0.5)
	# Sin voz: la atenuación de siempre.
	Sonido.atenuar(&"prueba_voces", true)
	if not is_equal_approx(Sonido.nivel_musica_db(), dialogo_db):
		fallos.append("la atenuación de diálogo cambió")
	# Con voz: el más fuerte (-9 dB frente a -3,1 dB), no se suman.
	Sonido.reproducir_voz("A_1")
	if not is_equal_approx(Sonido.nivel_musica_db(), DatosVoces.DUCKING_MUSICA_DB):
		fallos.append("música con voz y diálogo: %s" % Sonido.nivel_musica_db())
	# Cine de jefe (-28 dB): sigue mandando la atenuación más fuerte.
	Sonido.atenuar(&"cine_jefe", true)
	if not is_equal_approx(Sonido.nivel_musica_db(), DatosSonido.ATENUACION_CINE_DB):
		fallos.append("el cine de jefe debe mandar: %s" % Sonido.nivel_musica_db())
	Sonido.atenuar(&"cine_jefe", false)
	await _esperar(arbol, 30)
	var efecto: AudioEffectAmplify = Sonido.efecto_ducking()
	if efecto == null or absf(efecto.volume_db - DatosVoces.DUCKING_SFX_DB) > 0.1:
		fallos.append("el bus de efectos no baja a %s dB" % DatosVoces.DUCKING_SFX_DB)
	# El usuario cambia el volumen de efectos en mitad de la voz: no se pisa ni se deshace el ducking.
	Ajustes.cambiar("vol_sfx", 0.3)
	await _esperar(arbol, 3)
	if not is_equal_approx(AudioServer.get_bus_volume_linear(sfx), 0.3):
		fallos.append("el volumen del usuario no se aplica durante la voz")
	if efecto == null or absf(efecto.volume_db - DatosVoces.DUCKING_SFX_DB) > 0.1:
		fallos.append("cambiar el volumen deshizo el ducking")
	# Termina la voz: todo vuelve, y el volumen del usuario queda como lo dejó.
	Sonido.detener_voz()
	if not is_equal_approx(Sonido.nivel_musica_db(), dialogo_db):
		fallos.append("la música no vuelve a la atenuación de diálogo")
	await _esperar(arbol, 45)
	if absf(efecto.volume_db) > 0.05 or not is_equal_approx(AudioServer.get_bus_volume_linear(sfx), 0.3):
		fallos.append("al acabar, efectos a %s dB y volumen %s" % [efecto.volume_db, AudioServer.get_bus_volume_linear(sfx)])
	Sonido.atenuar(&"prueba_voces", false)
	if not is_equal_approx(Sonido.nivel_musica_db(), 0.0):
		fallos.append("la música no vuelve a 0 dB")
	if AudioServer.get_bus_effect_count(interfaz) != efectos_interfaz:
		fallos.append("el bus Interfaz no se toca")
	_restaurar(previo)
	return "; ".join(fallos)


func test_ajuste_voces_habladas_apagado(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Ajustes.persistir = false
	Sonido.voces_simuladas = {CLAVE_CORTA: 5.0}
	var fallos: PackedStringArray = []
	if not bool(Guardado.nuevo()["ajustes"].get("voces_habladas", false)) or not Sonido.tiene_voz(CLAVE_CORTA):
		fallos.append("de serie deben sonar las voces")
	# Apagar el ajuste en mitad de una voz la corta.
	Sonido.reproducir_voz(CLAVE_CORTA)
	Ajustes.cambiar("voces_habladas", false)
	if Sonido.voz_sonando() or Sonido.ducking_activo():
		fallos.append("apagar el ajuste no corta la voz")
	if Sonido.tiene_voz(CLAVE_CORTA) or Sonido.duracion_voz(CLAVE_CORTA) != 0.0 or Sonido.reproducir_voz(CLAVE_CORTA) != 0.0:
		fallos.append("con el ajuste apagado suena una voz")
	# Y todo va como siempre: ritmo y blip.
	var caja: Dialogo = _dialogo(arbol, [{"quien": &"cerbero", "texto": CLAVE_CORTA}] as Array[Dictionary])
	if caja._voz_clave != "" or not is_equal_approx(caja._seg_letra, DatosDialogos.LETRA):
		fallos.append("con el ajuste apagado el diálogo cambia")
	caja.free()
	Ajustes.cambiar("voces_habladas", true)
	if not Sonido.tiene_voz(CLAVE_CORTA):
		fallos.append("al encenderlo vuelven las voces")
	await _esperar(arbol, 1)
	_restaurar(previo)
	return "; ".join(fallos)


func test_guardado_viejo_sin_el_ajuste(_arbol: SceneTree) -> String:
	var antiguo: Dictionary = Guardado.nuevo()
	(antiguo["ajustes"] as Dictionary).erase("voces_habladas")
	var migrado: Dictionary = Guardado._migrar(antiguo)
	if not bool(migrado["ajustes"].get("voces_habladas", false)):
		return "un guardado sin «voces_habladas» no carga con las voces activas"
	return ""


func test_fila_de_opciones_navegable(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Ajustes.persistir = false
	var main: PantallaPrincipal = (load("res://src/main.tscn") as PackedScene).instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await _esperar(arbol, 2)
	PanelOpciones.sonido(main)
	await _esperar(arbol, 2)
	var fallos: PackedStringArray = []
	var casilla: CheckButton = null
	for nodo: Node in main._caja.find_children("*", "CheckButton", true, false):
		var fila: Node = nodo.get_parent()
		for hijo: Node in fila.get_children():
			if hijo is Label and (hijo as Label).text == main.tr("OPCION_VOCES_HABLADAS"):
				casilla = nodo as CheckButton
	if casilla == null:
		fallos.append("falta la fila «Voces habladas»")
	else:
		if casilla.focus_mode != Control.FOCUS_ALL or not casilla.button_pressed:
			fallos.append("la casilla no es enfocable o no está activa de serie")
		casilla.grab_focus()
		await _esperar(arbol, 1)
		# Se llega a ella y se sale de ella con las flechas o el stick (vecinos de foco como las demás filas).
		var anterior: Control = casilla.find_valid_focus_neighbor(SIDE_TOP)
		var siguiente: Control = casilla.find_valid_focus_neighbor(SIDE_BOTTOM)
		if anterior == null or siguiente == null or anterior == casilla or siguiente == casilla:
			fallos.append("la casilla no tiene vecinos de foco")
		casilla.button_pressed = false
		if bool(Ajustes.valores.get("voces_habladas", true)):
			fallos.append("la casilla no apaga el ajuste")
		casilla.button_pressed = true
		if not bool(Ajustes.valores.get("voces_habladas", false)):
			fallos.append("la casilla no enciende el ajuste")
	# Los textos existen en es y en.
	for idioma: String in ["es", "en"]:
		var traduccion: Translation = TranslationServer.get_translation_object(idioma)
		if traduccion == null or String(traduccion.get_message(&"OPCION_VOCES_HABLADAS")) == "":
			fallos.append("falta OPCION_VOCES_HABLADAS en %s" % idioma)
	main.free()
	_restaurar(previo)
	arbol.paused = false
	return "; ".join(fallos)


func test_inventario_fiel_a_los_textos(_arbol: SceneTree) -> String:
	var inventario: Dictionary = DatosInventarioVoces.construir()
	var fallos: PackedStringArray = []
	var lineas: Array = inventario["lineas"]
	if lineas.size() < 200:
		fallos.append("inventario demasiado corto (%d)" % lineas.size())
	var vistas: Dictionary = {}
	var contextos: Dictionary = {}
	var es: Translation = TranslationServer.get_translation_object("es")
	var en: Translation = TranslationServer.get_translation_object("en")
	for fila: Dictionary in lineas:
		var clave: String = fila["clave"]
		if vistas.has(clave):
			fallos.append("clave repetida %s" % clave)
		vistas[clave] = true
		contextos[fila["contexto"]] = true
		if String(es.get_message(StringName(clave))) == "" or String(en.get_message(StringName(clave))) == "":
			fallos.append("%s no está en textos.csv (es y en)" % clave)
		if String(fila["texto_es"]) != String(es.get_message(StringName(clave))) or int(fila["caracteres"]) != String(fila["texto_es"]).length():
			fallos.append("%s: texto o caracteres no coinciden" % clave)
		if not StringName(fila["personaje"]) in DatosDialogos.PERSONAJES or String(fila["personaje"]) != String(fila["personaje"]).to_lower():
			fallos.append("%s: personaje desconocido «%s»" % [clave, fila["personaje"]])
		if DatosVoces.tiene_formato(String(fila["texto_es"])):
			fallos.append("%s lleva formato y está entre las que tendrán voz" % clave)
	for fila: Dictionary in inventario["con_formato"]:
		if vistas.has(fila["clave"]):
			fallos.append("%s está en las dos listas" % fila["clave"])
	for contexto: String in DatosInventarioVoces.CONTEXTOS:
		if not contextos.has(contexto):
			fallos.append("contexto sin líneas: %s" % contexto)
	# Claves clave del juego: líneas de cada tipo.
	for clave: String in ["CINE_INTRO_1", "CINE_INTRO_10", "JEFE1_1", "JEFE3_FASE2", "FINAL_A_1", "FINAL_B_ARCONTE", "FINAL_C_18", "EPI_A_ECO", "CODA_1",
			"POS_3", "ECO_1", "DEC1_1", "DEC3_C_PREVIO", "GC_1", "PROXY_1", "EVT_AUDITOR_1"]:
		if not vistas.has(clave):
			fallos.append("falta %s en el inventario" % clave)
	for clave: String in ["POS_5", "EVT_HUEVO_1"]:
		if vistas.has(clave):
			fallos.append("%s lleva formato y no debe estar" % clave)
	return "; ".join(fallos)


## Recorre lo que el juego muestra y comprueba que todo lo que pide a reproducir_voz está en el inventario.
func test_toda_voz_pedida_esta_en_el_inventario(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	var inventario: Dictionary = DatosInventarioVoces.construir()
	var claves: Array[String] = DatosInventarioVoces.claves(inventario)
	var fallos: PackedStringArray = []
	# Voz simulada (muy corta) para toda línea con texto, para que cada una se pida y se anote.
	Sonido.registrar_voces = true
	Sonido.voces_pedidas.clear()
	var todas: Dictionary = {}
	for guion: Array in _guiones_reales():
		for paso: Dictionary in guion:
			if paso.has("texto"):
				todas[String(paso["texto"])] = 0.05
	for npc: StringName in DatosDialogos.HUB:
		for clave: String in DatosDialogos.HUB[npc]:
			todas[clave] = 0.05
	Sonido.voces_simuladas = todas
	var cuantas: int = 0
	for guion: Array in _guiones_reales():
		var cine: Cinematica = _cine(arbol)
		for paso: Dictionary in guion:
			if String(paso["t"]) in ["linea", "terminal", "susurro"]:
				cine._ejecutar(paso)
				cuantas += 1
		cine.free()
	for npc: StringName in DatosDialogos.HUB:
		for clave: String in DatosDialogos.HUB[npc]:
			var caja: Dialogo = _dialogo(arbol, [{"quien": npc, "texto": clave}] as Array[Dictionary])
			caja.free()
	if Sonido.voces_pedidas.size() < 100:
		fallos.append("se pidieron muy pocas voces (%d de %d líneas)" % [Sonido.voces_pedidas.size(), cuantas])
	for clave: String in Sonido.voces_pedidas:
		if not clave in claves:
			fallos.append("%s se pide a reproducir_voz y no está en el inventario" % clave)
	# Garantía por construcción: solo hay tres sitios que piden voz y los tres pasan por DatosVoces.clave_de_paso.
	var llamadas: Dictionary = {}
	_buscar_llamadas("res://src", llamadas)
	var permitidas: Array[String] = ["res://src/autoload/sonido.gd", "res://src/ui/dialogo.gd", "res://src/cine/cinematica.gd", "res://src/main.gd"]
	for ruta: String in llamadas:
		if not ruta in permitidas:
			fallos.append("%s pide voces y no está en la lista de sitios revisados" % ruta)
		elif ruta != permitidas[0] and not FileAccess.get_file_as_string(ruta).contains("DatosVoces.clave_de_paso("):
			fallos.append("%s pide voces sin pasar por DatosVoces.clave_de_paso" % ruta)
	for ruta: String in permitidas.slice(1):
		if not llamadas.has(ruta):
			fallos.append("%s ya no pide voces (¿se movió la integración?)" % ruta)
	Sonido.detener_voz()
	_restaurar(previo)
	return "; ".join(fallos.slice(0, 12))


## Guiones reales de cinemática (intro, finales, coda, poscréditos, escena extra y jefes), igual que el inventario.
func _guiones_reales() -> Array[Array]:
	var todos: Dictionary = {"presentes": DatosFinales.EPILOGO, "todos_fragmentos": true, "cartero": true, "copias": 3}
	var lista: Array[Array] = [GuionesCine.intro(), GuionesCine.coda(), GuionesCine.poscreditos(todos), GuionesCine.creditos(true, true)]
	for final: String in DatosFinales.FINALES:
		lista.append(GuionesCine.final(final, {"bit": "liberar", "boveda": "copiar"}, todos))
		lista.append(GuionesCine.final(final, {"bit": "absorber", "boveda": "quemar"}))
	for id: StringName in DatosZonas.JEFES:
		lista.append(GuionesCine.jefe(id, "presentacion", 0))
		lista.append(GuionesCine.jefe(id, "presentacion", 1))
		lista.append(GuionesCine.jefe(id, "muerte", 0))
	return lista


func _buscar_llamadas(carpeta: String, llamadas: Dictionary) -> void:
	for archivo: String in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd") and FileAccess.get_file_as_string(carpeta + "/" + archivo).contains("reproducir_voz("):
			llamadas[carpeta + "/" + archivo] = true
	for sub: String in DirAccess.get_directories_at(carpeta):
		_buscar_llamadas(carpeta + "/" + sub, llamadas)


## Revisión de Codex: si la voz anterior termina justo durante el fundido de cambio, su `finished` no da por acabada la nueva.
func test_fin_de_la_anterior_durante_el_fundido_no_corta_la_nueva(_arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Sonido._voz_activa = true
	Sonido._voz_simulada = false
	Sonido._voz_clave = CLAVE_LARGA
	Sonido._voz_cambiando = true
	Sonido._voz_acabo()
	var sigue: bool = Sonido.voz_sonando() and Sonido.clave_voz() == CLAVE_LARGA
	Sonido._voz_cambiando = false
	Sonido._voz_acabo()
	var acabo: bool = not Sonido.voz_sonando()
	_restaurar(previo)
	if not sigue:
		return "el fin de la voz anterior durante el fundido no debe acabar la nueva"
	if not acabo:
		return "fuera del fundido, el fin de la voz sí la acaba"
	return ""


func test_salir_al_menu_libera_el_aviso_de_fase(arbol: SceneTree) -> String:
	var previo: Dictionary = _previo()
	Sonido.voces_simuladas = {"JEFE3_FASE2": 30.0}
	var main: PantallaPrincipal = (load("res://src/main.tscn") as PackedScene).instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	main._nuevo_flujo()
	Eventos.jefe_fase.emit(&"arconte", 2)
	var aviso_sono: bool = Sonido.clave_voz() == "JEFE3_FASE2" and Sonido.ducking_activo()
	main._menu()
	await _esperar(arbol, 2)
	var limpio: bool = not Sonido.voz_sonando() and not Sonido.ducking_activo()
	for hijo: Node in main.find_children("*", "CanvasLayer", true, false):
		if hijo is Dialogo:
			limpio = false
	main.free()
	_restaurar(previo)
	if not aviso_sono:
		return "no se reprodujo el aviso de fase antes de salir"
	return "" if limpio else "el aviso de fase quedó activo en el menú"


func test_ducking_musica_durante_el_fundido(arbol: SceneTree) -> String:
	var sonido: Node = Sonido.get_script().new()
	arbol.root.add_child(sonido)
	var bus: int = AudioServer.get_bus_index(DatosSonido.BUS_EFECTOS)
	var efectos_previos: int = AudioServer.get_bus_effect_count(bus)
	sonido.voces_simuladas = {CLAVE_LARGA: 30.0}
	sonido.poner_musica(AudioStreamWAV.new())
	var sono: bool = sonido.reproducir_voz(CLAVE_LARGA) > 0.0
	if sonido._ajuste != null and sonido._ajuste.is_valid():
		sonido._ajuste.custom_step(1.0)
	sonido._fundido.custom_step(DatosSonido.FUNDIDO_ENTRADA - 0.03)
	var durante: float = sonido._musica.volume_db
	sonido._fundido.custom_step(1.0)
	sonido.detener_voz()
	if sonido._ajuste != null and sonido._ajuste.is_valid():
		sonido._ajuste.custom_step(1.0)
	var despues: float = sonido._musica.volume_db
	if AudioServer.get_bus_effect_count(bus) > efectos_previos:
		AudioServer.remove_bus_effect(bus, efectos_previos)
	sonido._musica.stop()
	sonido._musica.stream = null
	sonido.free()
	await _esperar(arbol, 2)
	if not sono:
		return "no se reprodujo la voz durante el fundido"
	if durante > DatosVoces.DUCKING_MUSICA_DB + 0.1:
		return "durante la voz el fundido subió la música a %.1f dB" % durante
	return "" if is_zero_approx(despues) else "al acabar la voz no volvió el volumen de la pista"
