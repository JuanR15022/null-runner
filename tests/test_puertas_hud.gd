extends RefCounted

## V2.5 (bloque 4): con el minimapa en su tamaño máximo y la tarjeta de arma abiertos, ninguna puerta (sprite, iconos,
## texto, previsión de la Antena y la casilla desde la que se usa) queda bajo un panel opaco de la HUD. Matriz:
## 3 zonas × todos los tipos de sala (y la arena del Arcade) × 12 semillas × 5 resoluciones (16:9 y ultrawide, con el
## viewport lógico real de stretch canvas_items + aspect expand) × escala de texto 100 % y la máxima de Opciones.
## Dos partes: (a) con el minimapa fijo más grande y sin tarjeta, el generador ya deja las puertas fuera de la HUD sin
## atenuar nada; (b) con el minimapa ampliado o el de la sala actual (el más alto) y la tarjeta, lo que aún quede debajo
## atenúa el panel (Hud.atenuar_paneles).

const RESOLUCIONES: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440),
	Vector2i(2560, 1080), Vector2i(3440, 1440),
]
const SEMILLAS: int = 12
const ZONAS: Array[int] = [1, 2, 3]


func test_puertas_visibles_con_hud_maxima(arbol: SceneTree) -> String:
	var ajustes: Dictionary = Ajustes.valores.duplicate(true)
	var partida_previa: Dictionary = Juego.partida.duplicate(true)
	var escala_previa: float = Tema.escala_texto
	var salas: Array[Dictionary] = _salas()
	var fallos: PackedStringArray = []
	var por_caso: Dictionary = {}
	var casos: int = 0
	Ajustes.valores["minimapa_tamano"] = "grande"
	for escala: int in [100, DatosAccesibilidad.TAMANOS_TEXTO[-1]]:
		Tema.fijar_texto(float(escala) / 100.0, Tema.contraste_alto)
		var vistas: Array[Vector2i] = []
		for resolucion: Vector2i in RESOLUCIONES:
			# 1920×1080 y 2560×1440 dan el mismo viewport lógico que 1280×720: se prueba una vez.
			if tamano_logico(resolucion) in vistas:
				continue
			vistas.append(tamano_logico(resolucion))
			var vista: SubViewport = SubViewport.new()
			vista.size = tamano_logico(resolucion)
			arbol.root.add_child(vista)
			var flujo: Partida = Partida.new()
			flujo.persistir = false
			vista.add_child(flujo)
			flujo.empezar(&"rootkit", 888, false)
			flujo.process_mode = Node.PROCESS_MODE_DISABLED
			var sala: Sala = flujo.sala
			sala._crear_camara()
			var hud: Hud = Hud.new()
			hud.sala = sala
			hud.flujo = flujo
			hud.forzar_minimapa = true
			vista.add_child(hud)
			hud.set_process(false)
			# Sector con el tamaño fijo más grande (parte a); ampliado y sala actual (el más alto) con la tarjeta (parte b).
			for modo: StringName in DatosMapa.MINIMAPA_MODOS:
				var maximo: bool = modo != &"sector"
				hud.minimapa_modo = DatosMapa.MINIMAPA_MODOS.find(modo)
				hud._actualizar_minimapa()
				var arma: Interactuable = null
				if maximo:
					arma = Interactuable.new()
					arma.tipo = &"arma"
					arma.datos = {"arma": DatosRarezasArma.crear(&"rootkit", DatosRarezasArma.EPICA, Juego.rng_mundo(1, 888))}
				hud._actualizar_tarjeta(arma)
				if arma != null:
					arma.free()
				await arbol.process_frame
				await arbol.process_frame
				hud._ajustar_tarjeta()
				var contexto: String = "%s al %d %% (vista %s, %s)" % [resolucion, escala, vista.size, (String(modo) + "+tarjeta") if maximo else "minimapa grande"]
				if not hud.tiene_minimapa() or (maximo and not is_instance_valid(hud.tarjeta)):
					fallos.append("Falta el minimapa o la tarjeta en " + contexto)
					continue
				# (a) La reserva de DatosZonas cubre el panel real de arriba (si el arte crece, esta prueba avisa).
				if not maximo and hud._acciones.get_global_rect().end.y + DatosArte.HUD_MARGEN_ROTULOS > DatosZonas.alto_hud_arriba() + 0.5:
					fallos.append("El panel de acciones (%s) pasa de la reserva de DatosZonas (%.0f) en %s" % [hud._acciones.get_global_rect(), DatosZonas.alto_hud_arriba(), contexto])
				for datos_sala: Dictionary in salas:
					casos += 1
					var fallo: String = _probar_sala(sala, hud, vista, datos_sala, maximo)
					if not fallo.is_empty():
						var clave: String = contexto
						por_caso[clave] = int(por_caso.get(clave, 0)) + 1
						if fallos.size() < 6:
							fallos.append("%s z%d s%d en %s: %s" % [datos_sala["tipo"], datos_sala["zona"], datos_sala["semilla"], contexto, fallo])
			vista.free()
	Juego.partida = partida_previa
	Tema.fijar_texto(escala_previa, Tema.contraste_alto)
	Ajustes.valores.merge(ajustes, true)
	if fallos.is_empty():
		return ""
	var total: int = 0
	for valor: int in por_caso.values():
		total += valor
	return "%d de %d salas con una puerta bajo la HUD %s. Primeros: %s" % [total, casos, por_caso, " | ".join(fallos)]


## Viewport lógico con stretch canvas_items + aspect expand: la altura de referencia se mantiene y sobra ancho.
static func tamano_logico(resolucion: Vector2i) -> Vector2i:
	var base: Vector2 = Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	var factor: float = minf(float(resolucion.x) / base.x, float(resolucion.y) / base.y)
	return Vector2i((Vector2(resolucion) / factor).round())


static func _salas() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	Juego.iniciar_partida(&"rootkit", 888)
	var tipos: Array[StringName] = DatosMapa.TIPOS.duplicate()
	tipos.append(&"arena")
	for zona: int in ZONAS:
		for tipo: StringName in tipos:
			for semilla: int in range(SEMILLAS):
				var tercera: bool = semilla % 2 == 0 and tipo != &"arena"
				var datos: DatosSala = GeneradorSala.generar(tipo, zona, semilla % 8, Juego.rng_mundo(zona, semilla * 31 + tipos.find(tipo)), tercera)
				lista.append({"tipo": tipo, "zona": zona, "semilla": semilla, "datos": datos})
	return lista


## Pone las puertas de la sala (abiertas, con iconos y previsión de la Antena), coloca al jugador delante de cada una
## (y, en la parte b, lejos con la cámara en su límite) y devuelve el primer solape con un panel no atenuado.
static func _probar_sala(sala: Sala, hud: Hud, vista: SubViewport, datos_sala: Dictionary, maximo: bool) -> String:
	var datos: DatosSala = datos_sala["datos"]
	Juego.partida["zona"] = int(datos_sala["zona"])
	var camara: Camera2D = sala.camara()
	camara.limit_right = datos.tamano.x * DatosSala.TILE
	camara.limit_bottom = datos.tamano.y * DatosSala.TILE
	var puertas: Array[Puerta] = []
	for celda: Vector2i in datos.puertas:
		var puerta: Puerta = Puerta.new()
		puerta.position = datos.centro(celda)
		puerta.rotulo_abajo = Puerta.rotulo_debajo(celda)
		puerta.premio = &"bits"
		puerta.tipo = &"elite"
		puerta.abierta = true
		sala.add_child(puerta)
		puertas.append(puerta)
		puerta.mostrar_prevision([&"tesoro", &"elite", &"boveda"] as Array[StringName])
		puerta.ajustar_limites(RotulosMundo.limites_interiores(datos))
	sala.puertas.assign(puertas)
	var fallo: String = ""
	for puerta: Puerta in puertas:
		var celda: Vector2i = Vector2i(puerta.position / DatosSala.TILE)
		var aproximacion: Vector2i = celda + Vector2i.LEFT
		if not datos.alcanzable(aproximacion):
			aproximacion = celda
		var cerca: Vector2 = datos.centro(aproximacion)
		var posiciones: Array[Vector2] = [cerca]
		if maximo:
			posiciones.append(Vector2(cerca.x, datos.tamano.y * DatosSala.TILE * 0.5))
			posiciones.append(Vector2(datos.tamano.x * DatosSala.TILE * 0.5, cerca.y))
		for jugador: Vector2 in posiciones:
			sala.jugador.position = jugador
			camara.position = jugador + Vector2.RIGHT * DatosZonas.CAMARA_ADELANTO
			camara.force_update_scroll()
			var lienzo: Transform2D = vista.get_canvas_transform()
			# Dos pasadas: el rótulo elige lado según Hud.zonas y la atenuación según el rótulo ya colocado.
			for _pasada: int in range(2):
				hud.actualizar_zonas()
				for otra: Puerta in puertas:
					otra.ajustar_a_hud(lienzo, Hud.zonas)
				if maximo and hud.has_method(&"atenuar_paneles"):
					hud.call(&"atenuar_paneles")
			var sprite: Rect2 = puerta.figura.caja() if is_instance_valid(puerta.figura) else Rect2(puerta.position - Vector2(11, 12), Vector2(22, 24))
			var pantalla: Rect2 = Rect2(Vector2.ZERO, Vector2(vista.size))
			if jugador != cerca and not pantalla.intersects(lienzo * sprite):
				continue
			var acceso: Rect2 = Rect2(cerca - Vector2.ONE * DatosSala.TILE * 0.5, Vector2.ONE * DatosSala.TILE)
			var caja: Rect2 = lienzo * sprite.merge(acceso).merge(puerta.caja_rotulo())
			for panel: Control in paneles(hud):
				var panel_caja: Rect2 = panel.get_global_rect()
				if panel.modulate.a > DatosArte.HUD_ATENUADO_ALFA + 0.01 and panel_caja.intersects(caja):
					fallo = "puerta %s %s tapada por %s %s (alfa %.2f, jugador en %s)" % [celda, caja, panel.get_class(), panel_caja, panel.modulate.a, jugador]
					break
			if fallo.is_empty() and puerta.rotulo_oculto():
				fallo = "rótulo de la puerta %s oculto (jugador en %s)" % [celda, jugador]
			if not fallo.is_empty():
				break
		if not fallo.is_empty():
			break
	for puerta: Puerta in puertas:
		puerta.free()
	sala.puertas.clear()
	return fallo


## Paneles opacos de la HUD (los mismos que cuentan para Hud.zonas).
static func paneles(hud: Hud) -> Array[Control]:
	var lista: Array[Control] = []
	for hijo: Node in hud._raiz.get_children():
		if (hijo is PanelContainer or hijo is HudArcade) and (hijo as Control).is_visible_in_tree():
			lista.append(hijo as Control)
	return lista
