extends RefCounted

## V2.4: prueba automática de cero solapes de puertas, decoración, rótulos del mundo y paneles de HUD.
## Recorre el hub (cerrado y todo abierto), todas las salas por tipo (entrada, combate, élite, tienda, tesoro,
## bóveda, memoria, evento, desafío, jefe y arena) con múltiples semillas, y en es / en. Falla check.sh ante
## cualquier puerta pegada o tapada, texto fuera de límites, texto debajo de decoración o solapado con sprites/HUD.

const PRINCIPAL: PackedScene = preload("res://src/main.tscn")
const TIPOS_SALA: Array[StringName] = [&"combate", &"elite", &"desafio", &"tienda", &"tesoro", &"boveda", &"memoria", &"evento", &"jefe", &"arena"]
const SEMILLAS_PUERTAS: int = 12


static func _sin_solapes_cajas(cajas: Array[Rect2], nombres: PackedStringArray, contexto: String) -> String:
	for i: int in range(cajas.size()):
		for j: int in range(i + 1, cajas.size()):
			if cajas[i].grow(-1.0).intersects(cajas[j].grow(-1.0)):
				return "%s: solape entre '%s' %s y '%s' %s" % [contexto, nombres[i], str(cajas[i]), nombres[j], str(cajas[j])]
	return ""


## Toda puerta de toda sala (combate, tienda, jefe, arena...) tiene separación mínima, margen sin decoración ni muros
## encima, alineación dentro de la sala, accesibilidad real con NavegacionSala y rótulo/previsión sin solapes.
func test_puertas_sin_solapes_y_alcanzables(arbol: SceneTree) -> String:
	var prev_part: Dictionary = Juego.partida.duplicate(true)
	var prev_arte: Array = Juego.partida.get("artefactos", []).duplicate()
	var fallo: String = ""
	Juego.iniciar_partida(&"rompehielos", 2401)
	Juego.partida["artefactos"] = [&"antena"]
	var flujo_tmp: Partida = Partida.new()
	flujo_tmp.persistir = false
	flujo_tmp.historia = {}
	arbol.root.add_child(flujo_tmp)
	for zona: int in [1, 2, 3]:
		for semilla: int in range(SEMILLAS_PUERTAS):
			for tipo: StringName in TIPOS_SALA:
				for tercera: bool in ([false, true] if tipo not in [&"jefe", &"arena"] else [false]):
					var rng_sala: RandomNumberGenerator = Juego.rng_mundo(zona, semilla * 31 + TIPOS_SALA.find(tipo))
					var datos: DatosSala = GeneradorSala.generar(tipo, zona, semilla % 8, rng_sala, tercera)
					if not datos.valida():
						fallo = "Sala inválida (%s z%d s%d)" % [tipo, zona, semilla]
						break
					# Separación mínima entre puertas.
					for i: int in range(datos.puertas.size()):
						for j: int in range(i + 1, datos.puertas.size()):
							var sep: int = maxi(absi(datos.puertas[i].x - datos.puertas[j].x), absi(datos.puertas[i].y - datos.puertas[j].y))
							if sep < DatosZonas.PUERTA_SEPARACION_MIN:
								fallo = "Puertas muy juntas (%d < %d) en %s z%d s%d" % [sep, DatosZonas.PUERTA_SEPARACION_MIN, tipo, zona, semilla]
								break
						if not fallo.is_empty():
							break
					if not fallo.is_empty():
						break
					# Zona libre alrededor de puertas (sin DECORACION ni PELIGRO dentro de PUERTA_MARGEN_DECO).
					for puerta_celda: Vector2i in datos.puertas:
						for dy: int in range(-DatosZonas.PUERTA_MARGEN_DECO, DatosZonas.PUERTA_MARGEN_DECO + 1):
							for dx: int in range(-DatosZonas.PUERTA_MARGEN_DECO, DatosZonas.PUERTA_MARGEN_DECO + 1):
								var pt: Vector2i = puerta_celda + Vector2i(dx, dy)
								var tile: int = datos.tile_en(pt)
								if tile in [DatosSala.Tile.DECORACION, DatosSala.Tile.PELIGRO]:
									fallo = "%s (%d,%d) cerca de puerta %s en %s z%d s%d" % ["Decoración" if tile == DatosSala.Tile.DECORACION else "Peligro", pt.x, pt.y, str(puerta_celda), tipo, zona, semilla]
									break
							if not fallo.is_empty():
								break
						if not fallo.is_empty():
							break
					if not fallo.is_empty():
						break
					# Instanciar la sala real para comprobar cajas visuales de puertas, rótulos, previsión y ruta.
					Juego.partida["zona"] = zona
					var sala: Sala = Sala.new()
					sala.tipo = tipo
					sala.datos = datos
					sala.nodo_mapa = {"id": semilla, "tipo": tipo, "cerradura": false, "trampa": false}
					sala.clase = &"rompehielos"
					sala.control = ControlFuente.new()
					sala.modo = Modo.historia()
					sala.recompensas.assign([&"exploit", &"bits", &"artefacto"].slice(0, datos.puertas.size()))
					sala.tipos_destino.assign([&"combate", &"tienda", &"desafio"].slice(0, datos.puertas.size()))
					var prev0: Array[StringName] = [&"artefacto", &"bits"]
					var prev1: Array[StringName] = [&"reparacion"]
					var prev2: Array[StringName] = [&"exploit"]
					sala.previsiones.assign([prev0, prev1, prev2].slice(0, datos.puertas.size()))
					arbol.root.add_child(sala)
					flujo_tmp.exploracion.poblar(sala)
					var limites_sala: Rect2 = Rect2(Vector2.ZERO, Vector2(datos.tamano) * float(DatosSala.TILE))
					var limites_rotulo: Rect2 = RotulosMundo.limites_interiores(datos)
					var cajas_puerta: Array[Rect2] = []
					var cajas_rotulo: Array[Rect2] = []
					var cajas_obs: Array[Rect2] = []
					for obj: Interactuable in sala.interactuables:
						if not obj.oculto and is_instance_valid(obj.figura):
							cajas_obs.append(obj.figura.caja())
					for y: int in range(datos.tamano.y):
						for x: int in range(datos.tamano.x):
							var t_val: int = datos.rejilla[y * datos.tamano.x + x]
							if t_val in DatosSala.OBJETOS:
								var ts: float = float(DatosSala.TILE)
								cajas_obs.append(Rect2(float(x) * ts, float(y) * ts - ts * 0.5, ts, ts * 1.5))
					for k: int in range(sala.puertas.size()):
						var p: Puerta = sala.puertas[k]
						if p._etiqueta != null and p._etiqueta.visible and not p._iconos.is_empty():
							fallo = "Puerta mezcla etiqueta visible e iconos parciales en %s z%d s%d" % [tipo, zona, semilla]
							break
						if is_instance_valid(p.figura):
							var pc: Rect2 = p.figura.caja()
							if not limites_sala.encloses(pc):
								fallo = "Sprite de puerta fuera de sala en %s z%d s%d" % [tipo, zona, semilla]
								break
							cajas_puerta.append(pc)
						var rc: Rect2 = p.caja_rotulo()
						if rc.size != Vector2.ZERO:
							if not limites_rotulo.encloses(rc.grow(-0.5)):
								fallo = "Rótulo/previsión de puerta fuera de límites (%s vs %s) en %s z%d s%d" % [str(rc), str(limites_rotulo), tipo, zona, semilla]
								break
							for oc: Rect2 in cajas_obs:
								if oc.intersects(rc):
									fallo = "Rótulo de puerta pisa decoración/objeto en %s z%d s%d" % [tipo, zona, semilla]
									break
							if not fallo.is_empty():
								break
							cajas_rotulo.append(rc)
						# Alcanzabilidad por navegación desde la entrada.
						if sala.navegacion._rejilla.get_id_path(datos.entrada, sala.navegacion.celda(p.global_position)).is_empty():
							fallo = "Puerta %d inalcanzable por navegación en %s z%d s%d" % [k, tipo, zona, semilla]
							break
					if fallo.is_empty():
						for i: int in range(cajas_puerta.size()):
							for j: int in range(i + 1, cajas_puerta.size()):
								if cajas_puerta[i].intersects(cajas_puerta[j]):
									fallo = "Sprites de puertas solapados en %s z%d s%d" % [tipo, zona, semilla]
									break
							for rc: Rect2 in cajas_rotulo:
								# Los rótulos de una puerta nunca deben tapar el sprite de OTRA puerta.
								if cajas_puerta[i].grow(-1.0).intersects(rc.grow(-1.0)) and cajas_rotulo.find(rc) != i:
									fallo = "Rótulo de puerta pisa otra puerta en %s z%d s%d" % [tipo, zona, semilla]
									break
						if fallo.is_empty():
							for i: int in range(cajas_rotulo.size()):
								for j: int in range(i + 1, cajas_rotulo.size()):
									if cajas_rotulo[i].grow(-1.0).intersects(cajas_rotulo[j].grow(-1.0)):
										fallo = "Rótulos de puertas solapados en %s z%d s%d" % [tipo, zona, semilla]
										break
					sala.free()
					if not fallo.is_empty():
						break
				if not fallo.is_empty():
					break
			if not fallo.is_empty():
				break
		if not fallo.is_empty():
			break
	flujo_tmp.free()
	Juego.partida = prev_part
	Juego.partida["artefactos"] = prev_arte
	return fallo


## Hub (cerrado y abierto), sala de entrada con tutorial y salas especiales en es / en sin textos tapados ni solapados.
func test_textos_mundo_sin_solapes_ni_cortes(arbol: SceneTree) -> String:
	var meta_previa: Dictionary = Juego.meta.duplicate(true)
	var prev_locale: String = TranslationServer.get_locale()
	var fallo: String = ""
	for locale: String in ["es", "en"]:
		TranslationServer.set_locale(locale)
		for todo_abierto: bool in [false, true]:
			Juego.meta = {"datos": 0, "victorias": 1 if todo_abierto else 0, "partidas": 30 if todo_abierto else 0,
				"finales": ["a"] if todo_abierto else [], "nodos": {}, "sobrecarga": todo_abierto}
			var main: PantallaPrincipal = PRINCIPAL.instantiate()
			main.persistir = false
			arbol.root.add_child(main)
			await arbol.process_frame
			main._nuevo_flujo()
			main.flujo.portal_manual = true
			main.flujo.historia = {
				"fragmentos": ["diario_1"] if todo_abierto else [],
				"bit_en_hub": todo_abierto,
				"visitas_hub": 1,
				"escondidos_hub": ["cartero", "abuela_cobol", "cuatro_cero_cuatro", "kernel_panico"] if todo_abierto else [],
				"hub_nuevas": ["taller"] if todo_abierto else [],
			}
			main.flujo.empezar(&"rompehielos", 404)
			for _f: int in range(3):
				await arbol.process_frame
			var hub: Hub = main.flujo.hub_nodo
			var cajas_lbl: Array[Rect2] = []
			var nombres_lbl: PackedStringArray = []
			var obs_hub: Array[Rect2] = hub.cajas_interactuables()
			var lim_hub: Rect2 = RotulosMundo.limites_interiores(main.flujo.sala.datos)
			for nodo: Node in hub.find_children("*", "Label", true, false):
				var lbl: Label = nodo as Label
				if lbl == null or not lbl.is_visible_in_tree() or lbl.text.is_empty() or lbl.self_modulate.a == 0.0:
					continue
				if lbl.z_as_relative or lbl.z_index < DatosArte.Z_ROTULOS:
					fallo = "Rótulo del hub '%s' (%s) debajo de capa Z_ROTULOS (%d)" % [lbl.text, locale, lbl.z_index]
					break
				var r: Rect2 = RotulosMundo.caja_de(lbl)
				if not lim_hub.encloses(r.grow(-0.5)):
					fallo = "Rótulo del hub '%s' (%s) fuera de límites" % [lbl.text, locale]
					break
				for ob: Rect2 in obs_hub:
					if ob.grow(-1.0).intersects(r.grow(-1.0)):
						fallo = "Rótulo del hub '%s' (%s) tapa un sprite %s" % [lbl.text, locale, str(ob)]
						break
				if not fallo.is_empty():
					break
				cajas_lbl.append(r)
				nombres_lbl.append(lbl.text)
			if fallo.is_empty():
				fallo = _sin_solapes_cajas(cajas_lbl, nombres_lbl, "Hub(%s,%s)" % [locale, str(todo_abierto)])
			main.free()
			arbol.paused = false
			if not fallo.is_empty():
				break
		if not fallo.is_empty():
			break
		# Entrar en partida real (sala de entrada con los 4 carteles de tutorial) y verificar z_index, límites y no solapes.
		Juego.meta = {"datos": 0, "victorias": 0, "partidas": 0, "finales": [], "nodos": {}, "sobrecarga": false}
		var main_run: PantallaPrincipal = PRINCIPAL.instantiate()
		main_run.persistir = false
		arbol.root.add_child(main_run)
		await arbol.process_frame
		main_run._nuevo_flujo()
		main_run.flujo.empezar(&"rompehielos", 512, false)
		for _f: int in range(3):
			await arbol.process_frame
		var obs_sala: Array[Rect2] = RotulosMundo.obstaculos_sala(main_run.flujo.sala)
		var lim_sala: Rect2 = RotulosMundo.limites_interiores(main_run.flujo.sala.datos)
		var tut_cajas: Array[Rect2] = []
		var tut_nombres: PackedStringArray = []
		for nodo: Node in arbol.get_nodes_in_group(Partida.GRUPO_TUTORIAL):
			var lbl: Label = nodo as Label
			if lbl == null or not main_run.flujo.is_ancestor_of(lbl):
				continue
			if lbl.z_as_relative or lbl.z_index < DatosArte.Z_ROTULOS:
				fallo = "Cartel tutorial '%s' (%s) sin z_index de rótulos" % [lbl.text, locale]
				break
			var r: Rect2 = RotulosMundo.caja_de(lbl)
			if not lim_sala.encloses(r.grow(-0.5)):
				fallo = "Cartel tutorial '%s' (%s) fuera de sala" % [lbl.text, locale]
				break
			for ob: Rect2 in obs_sala:
				if ob.grow(-1.0).intersects(r.grow(-1.0)):
					fallo = "Cartel tutorial '%s' (%s) tapa obstáculo %s" % [lbl.text, locale, str(ob)]
					break
			if not fallo.is_empty():
				break
			tut_cajas.append(r)
			tut_nombres.append(lbl.text)
		if fallo.is_empty():
			fallo = _sin_solapes_cajas(tut_cajas, tut_nombres, "Tutorial(%s)" % locale)
		if fallo.is_empty() and tut_cajas.size() < DatosDialogos.TUTORIAL.size():
			fallo = "Faltan carteles de tutorial (%s): %d/%d" % [locale, tut_cajas.size(), DatosDialogos.TUTORIAL.size()]
		main_run.free()
		arbol.paused = false
		if not fallo.is_empty():
			break
	TranslationServer.set_locale(prev_locale)
	Juego.meta = meta_previa
	return fallo


## HUD en 1280×720 con minimapa abierto, tarjeta de arma, sinergias y apilado máximo de carteles sin solaparse.
func test_hud_y_ui_sin_solapes(arbol: SceneTree) -> String:
	var fallo: String = ""
	var main: PantallaPrincipal = PRINCIPAL.instantiate()
	main.persistir = false
	arbol.root.add_child(main)
	await arbol.process_frame
	main._nuevo_flujo()
	main.flujo.empezar(&"rootkit", 888, false)
	for _f: int in range(3):
		await arbol.process_frame
	var hud: Hud = main._hud
	hud.forzar_minimapa = true
	if is_instance_valid(hud._minimapa):
		hud._minimapa.visible = true
	var arma_demo: Dictionary = DatosRarezasArma.crear(&"rootkit", DatosRarezasArma.EPICA, Juego.rng_mundo(1, 888))
	var obj_arma: Interactuable = Interactuable.new()
	obj_arma.tipo = &"arma"
	obj_arma.datos = {"arma": arma_demo}
	obj_arma.position = main.flujo.sala.jugador.position
	main.flujo.sala.agregar_interactuable(obj_arma)
	hud._actualizar_tarjeta(obj_arma)
	hud._mostrar_sinergia(&"choque_termico")
	for clave: String in ["HUB_ZONA_TALLER", "HUB_ZONA_ARCHIVO", "NIVEL_SUBIDO", "SALA_DESPEJADA"]:
		Eventos.publicar_aviso(clave)
	await arbol.process_frame
	var pantalla: Rect2 = main.get_viewport().get_visible_rect()
	if hud.carteles.size() > DatosArte.CARTEL_MAX_SIMULTANEOS:
		fallo = "Demasiados carteles HUD simultáneos: %d" % hud.carteles.size()
	elif is_instance_valid(hud._acciones) and is_instance_valid(hud.tarjeta):
		if hud._acciones.get_global_rect().intersects(hud.tarjeta.get_global_rect()):
			fallo = "Panel de acciones/minimapa solapa tarjeta de arma: %s vs %s" % [str(hud._acciones.get_global_rect()), str(hud.tarjeta.get_global_rect())]
	if fallo.is_empty() and is_instance_valid(hud.tarjeta) and not pantalla.encloses(hud.tarjeta.get_global_rect()):
		fallo = "Tarjeta de arma sale de pantalla: %s" % str(hud.tarjeta.get_global_rect())
	if fallo.is_empty():
		var sin_panel: PanelContainer = null
		for hijo: Node in hud.get_children():
			if hijo is PanelContainer and (hijo as PanelContainer).is_visible_in_tree():
				sin_panel = hijo as PanelContainer
				break
		if sin_panel == null:
			fallo = "No se encontró el aviso de sinergia"
		elif is_instance_valid(hud._estado) and sin_panel.get_global_rect().intersects(hud._estado.get_global_rect()):
			fallo = "Aviso de sinergia solapa panel de estado"
	# Los avisos retirados deben detener sus animaciones sin intentar acceder a nodos liberados.
	var tiempo_espera: float = 0.0
	var pasos_max: int = 0
	while tiempo_espera < 4.0 and pasos_max < 2400 and not hud.carteles.is_empty():
		await arbol.process_frame
		tiempo_espera += hud.get_process_delta_time()
		pasos_max += 1
	if fallo.is_empty() and not hud.carteles.is_empty():
		fallo = "Los carteles no terminaron su animación"
	main.free()
	arbol.paused = false
	return fallo
