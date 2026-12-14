extends RefCounted

## Revisión final (docs/tareas/revision-final.md, sección B): B-032 y B-033 (P2) y los dos P3 del Archivo y el tablón.
## Cada prueba falla con el código de antes del arreglo.

const Escenario: GDScript = preload("res://tests/escenario_mejoras.gd")


## Invocaciones vivas (sin contar las que ya se están liberando).
func _invocaciones(escena: Node2D, solo_drones: bool = false) -> Array[Invocacion]:
	var lista: Array[Invocacion] = []
	for nodo: Node in escena.get_children():
		var invocacion: Invocacion = nodo as Invocacion
		if invocacion != null and not invocacion.is_queued_for_deletion() and (invocacion.dron or not solo_drones):
			lista.append(invocacion)
	return lista


## Foto del estado que dejan los exploits: valores de `ids`, fuentes de modificadores, escudo, temporizadores e invocaciones.
func _foto(escena: Node2D, ids: Array) -> Dictionary:
	var jugador: Jugador = escena.jugador
	var valores: Dictionary = {}
	for id: StringName in ids:
		valores[id] = jugador.estadisticas.obtener(id)
	var fuentes: Array = jugador.estadisticas._modificadores.keys()
	fuentes.sort()
	return {"valores": valores, "fuentes": fuentes, "escudos": jugador.salud.escudos,
		"firewall": float(Juego.partida.get("firewall_restante", 0.0)), "tormenta": jugador.mejoras._tormenta,
		"torreta": jugador.mejoras._torreta, "corazon": jugador.mejoras.corazon_activo(),
		"invocaciones": _invocaciones(escena).size(), "sinergias": jugador.gestor.sinergias.activas.duplicate()}


func _diferencia(antes: Dictionary, ahora: Dictionary) -> String:
	for clave: String in antes:
		if clave == "valores":
			for id: StringName in antes["valores"]:
				var valor: float = float(ahora["valores"][id])
				if is_nan(valor) or is_inf(valor) or not is_equal_approx(valor, float(antes["valores"][id])):
					return "%s = %s (antes %s)" % [id, valor, antes["valores"][id]]
		elif antes[clave] != ahora[clave]:
			return "%s = %s (antes %s)" % [clave, ahora[clave], antes[clave]]
	return ""


## Ids de estadística que pueden tocar los exploits: los de base, los de DatosExploits.EFECTOS y los de
## GestorExploits._modificar / GestorCombate (Corazón frío, DDoS).
func _ids() -> Array:
	var ids: Dictionary = {}
	for id: StringName in DatosCombate.ESTADISTICAS:
		ids[id] = true
	for exploit: String in DatosExploits.EFECTOS:
		for id: StringName in DatosExploits.EFECTOS[exploit]:
			ids[id] = true
	for id: StringName in [&"dash_cargas", &"dash_recarga", &"dano", &"proyectiles", &"proyectiles_fork", &"arco", &"alcance",
			&"distancia_cuchilla", &"armadura", &"robo_vida", &"cadencia"]:
		ids[id] = true
	return ids.keys()


## Drones vivos, uno por nivel y siempre en posición finita (sin la división por cero de Invocacion).
func _drones_bien(escena: Node2D, nivel: int) -> String:
	var drones: Array[Invocacion] = _invocaciones(escena, true)
	if drones.size() != nivel:
		return "%d drones con dron a nivel %d" % [drones.size(), nivel]
	for dron: Invocacion in drones:
		dron._physics_process(0.016)
		if not dron.global_position.is_finite():
			return "dron en %s con dron a nivel %d" % [dron.global_position, nivel]
	return ""


## B-032: para cada clase y TODOS sus exploits, subir a nivel 3 (con efectos activos) y bajar a 0 de uno en uno (copia
## corrupta de copia_pirata) deja estadísticas, modificadores, escudo, temporizadores, sinergias e invocaciones como al
## empezar, sin NaN; los drones sobrantes se van al bajar de nivel.
func test_b032_todos_los_exploits_bajan_al_estado_inicial(arbol: SceneTree) -> String:
	for clase: StringName in DatosClases.ORDEN:
		var escena: Node2D = Escenario.new()
		escena.iniciar(arbol, clase)
		var jugador: Jugador = escena.jugador
		escena.enemigo(Vector2(400, 0))
		var ids: Array = _ids()
		for id: StringName in DatosExploits.CATALOGO:
			if not DatosExploits.permitido(id, clase):
				continue
			jugador.salud.vida = jugador.salud.maxima()
			jugador.mejoras.avanzar(0.0)
			var inicial: Dictionary = _foto(escena, ids)
			if not escena.aplicar(id, DatosExploits.MAXIMO):
				escena.free()
				return "%s: no sube a nivel %d" % [id, DatosExploits.MAXIMO]
			# Con los efectos en marcha: drones, torreta, DDoS con enemigos, Corazón frío bajo el umbral.
			jugador.salud.vida = jugador.salud.maxima() * 0.1
			jugador.mejoras.avanzar(0.02)
			jugador.mejoras.avanzar(DatosExploits.valor(&"torreta", 1) + 0.1)
			for nivel: int in range(DatosExploits.MAXIMO - 1, -1, -1):
				Sucesos.bajar_exploit(jugador, id)
				if jugador.gestor.nivel(id) != nivel:
					escena.free()
					return "%s: bajar_exploit deja nivel %d en vez de %d" % [id, jugador.gestor.nivel(id), nivel]
				if id == &"dron":
					var motivo: String = _drones_bien(escena, nivel)
					if motivo != "":
						escena.free()
						return motivo
			jugador.salud.vida = jugador.salud.maxima()
			jugador.mejoras.avanzar(0.02)
			await arbol.process_frame
			var diferencia: String = _diferencia(inicial, _foto(escena, ids))
			if diferencia != "":
				escena.free()
				return "%s (%s) a nivel 0: %s" % [id, clase, diferencia]
		escena.free()
	return ""


func test_b034_perder_otro_exploit_no_cura_con_ram_extra(arbol: SceneTree) -> String:
	var escena: Node2D = Escenario.new()
	escena.iniciar(arbol)
	var jugador: Jugador = escena.jugador
	if not escena.aplicar(&"ram_extra", 2) or not escena.aplicar(&"overclock", 1):
		escena.free()
		return "No se pudieron aplicar los dos exploits"
	var vida_critica: float = 0.5
	jugador.salud.vida = vida_critica
	var reajustes_vida: Array[float] = []
	jugador.estadisticas.cambiado.connect(func(id: StringName, _anterior: float, actual: float) -> void:
		if id == &"vida_max":
			reajustes_vida.append(actual))
	var maxima: float = jugador.salud.maxima()
	Sucesos.bajar_exploit(jugador, &"overclock")
	var vida: float = jugador.salud.vida
	var conserva_ram: bool = jugador.gestor.nivel(&"ram_extra") == 2 and is_equal_approx(jugador.salud.maxima(), maxima)
	var perdio_otro: bool = jugador.gestor.nivel(&"overclock") == 0
	escena.free()
	if not is_equal_approx(vida, vida_critica) or not reajustes_vida.is_empty():
		return "Perder otro exploit cambió la vida de %s a %s, recálculos: %s" % [vida_critica, vida, reajustes_vida]
	return "" if conserva_ram and perdio_otro else "RAM extra o el exploit perdido quedaron en un nivel incorrecto"


## B-032: Sala de espejos («Quitar todos») y actualizacion_forzosa también retiran drones, DDoS, firewall y torreta.
func test_b032_quitar_todos_y_actualizacion_forzosa(arbol: SceneTree) -> String:
	var escena: Node2D = Escenario.new()
	escena.iniciar(arbol, &"script_kiddie")
	var jugador: Jugador = escena.jugador
	escena.enemigo(Vector2(400, 0))
	jugador.mejoras.avanzar(0.0)
	var ids: Array = _ids()
	var inicial: Dictionary = _foto(escena, ids)
	for id: StringName in [&"dron", &"torreta", &"ddos", &"firewall_personal", &"overclock", &"multihilo"]:
		if not escena.aplicar(id, DatosExploits.MAXIMO):
			escena.free()
			return "%s no sube" % id
	jugador.mejoras.avanzar(0.02)
	jugador.mejoras.avanzar(DatosExploits.valor(&"torreta", DatosExploits.MAXIMO) + 0.1)
	if _invocaciones(escena).size() != DatosExploits.MAXIMO + 1 or jugador.salud.escudos != 1:
		escena.free()
		return "Preparación: faltan drones, torreta o escudo"
	PanelesHub.limpiar_exploits(jugador)
	var motivo: String = _drones_bien(escena, 0)
	jugador.mejoras.avanzar(0.02)
	await arbol.process_frame
	var diferencia: String = _diferencia(inicial, _foto(escena, ids))
	if motivo != "" or diferencia != "":
		escena.free()
		return "Quitar todos: %s %s" % [motivo, diferencia]
	# Actualización forzosa: dron pasa a otro exploit de su rareza; sus drones se van y ninguno queda en NaN.
	escena.aplicar(&"dron", 2)
	escena.aplicar(&"ddos", 1)
	jugador.mejoras.avanzar(0.02)
	Sucesos.retirar_exploits(jugador, Juego.rng)
	motivo = _drones_bien(escena, jugador.gestor.nivel(&"dron"))
	jugador.mejoras.avanzar(0.02)
	var ddos: bool = jugador.estadisticas._modificadores.has(&"ddos_activo") == (jugador.gestor.nivel(&"ddos") > 0)
	escena.free()
	if motivo != "":
		return "Actualización forzosa: " + motivo
	return "" if ddos else "Actualización forzosa: el modificador de DDoS no sigue al exploit"


## B-033: Pausa → Build muestra los valores reales (base del arma × multiplicador) y el crítico en porcentaje.
func test_b033_build_muestra_valores_reales(arbol: SceneTree) -> String:
	var pantalla: PantallaPrincipal = PantallaPrincipal.new()
	for clase: StringName in DatosClases.ORDEN:
		var escena: Node2D = Escenario.new()
		escena.iniciar(arbol, clase)
		var jugador: Jugador = escena.jugador
		escena.aplicar(&"cache_veloz", 2)
		escena.aplicar(&"buffer_overflow", 1)
		var datos: Dictionary = jugador.datos_combate()
		var lineas: PackedStringArray = PanelPausa.texto_estadisticas(pantalla, jugador).split("\n")
		var esperadas: PackedStringArray = [
			pantalla.tr("BUILD_DANO") % (float(datos["dano"]) * jugador.estadisticas.obtener(&"dano")),
			pantalla.tr("BUILD_VELOCIDAD") % (float(datos["velocidad"]) * jugador.estadisticas.obtener(&"velocidad")),
			pantalla.tr("BUILD_CRITICO") % (jugador.estadisticas.obtener(&"critico") * 100.0),
			pantalla.tr("BUILD_CADENCIA") % (float(datos["cadencia"]) * jugador.estadisticas.obtener(&"cadencia"))]
		var velocidad: String = str(roundi(float(datos["velocidad"]) * jugador.estadisticas.obtener(&"velocidad")))
		escena.free()
		for indice: int in range(esperadas.size()):
			if lineas[indice + 1] != esperadas[indice]:
				pantalla.free()
				return "%s: «%s» en vez de «%s»" % [clase, lineas[indice + 1], esperadas[indice]]
		if not lineas[2].ends_with(velocidad) or not lineas[3].contains("%"):
			pantalla.free()
			return "%s: velocidad o crítico sin el valor real (%s / %s)" % [clase, lineas[2], lineas[3]]
	pantalla.free()
	return ""


## P3: la sombra de espejo_roto (sin ficha) no infla el contador de la Galería del Archivo.
func test_p3_galeria_no_cuenta_la_sombra(_arbol: SceneTree) -> String:
	var lineas: Array[Dictionary] = PanelesHub.lineas_archivo("galeria", {"vistos": ["sombra", "escaner"]})
	var args: Array = lineas[0]["args"]
	return "" if int(args[0]) == 1 and int(args[0]) <= int(args[1]) else "Galería: vistos %d/%d" % [args[0], args[1]]


func test_b035_el_tablon_deshabilita_solo_el_contrato_incompatible(arbol: SceneTree) -> String:
	var historia: Dictionary = Guardado.historia
	var pausado: bool = arbol.paused
	Guardado.historia = historia.duplicate(true)
	Guardado.historia["contratos_activos"] = ["inflacion"]
	var pantalla: PantallaPrincipal = PantallaPrincipal.new()
	pantalla.persistir = false
	arbol.root.add_child(pantalla)
	PanelesHub.contratos(pantalla)
	var estados: Dictionary[StringName, bool] = {}
	for nodo: Node in pantalla._caja.find_children("*", "Button", true, false):
		var boton: Button = nodo as Button
		for id: StringName in [&"sin_tiendas", &"inflacion", &"veloces"]:
			if boton.text.contains(pantalla.tr("CONTRATO_" + String(id).to_upper())):
				estados[id] = boton.disabled
	pantalla.free()
	arbol.paused = pausado
	Guardado.historia = historia
	var esperados: Dictionary = {&"sin_tiendas": true, &"inflacion": false, &"veloces": false}
	return "" if estados == esperados else "Botones del tablón habilitados incorrectamente: %s" % str(estados)
