extends RefCounted

## V2-pulido: arte propio generado con tools/arte/gen_pulido.py (manifiesto_pulido.json): sprite y retrato de PROXY,
## iconos de los 10 módulos y de los 4 consumibles, y su uso en el juego (comerciante, HUD, ranura del consumible).


func test_proxy_con_sprite_y_retrato_propios(arbol: SceneTree) -> String:
	if not "res://assets/sprites/manifiesto_pulido.json" in DatosArte.MANIFIESTOS:
		return "manifiesto_pulido.json no está en DatosArte.MANIFIESTOS"
	var cuadros: SpriteFrames = Arte.frames(&"proxy")
	if cuadros == null or not cuadros.has_animation(&"quieto") or cuadros.get_frame_count(&"quieto") != 4:
		return "PROXY sin su animación quieto de 4 fotogramas"
	if Interactuable.COMERCIANTE_SPRITE != &"proxy":
		return "el comerciante no usa el sprite de PROXY"
	for habla: bool in [false, true]:
		var propio: Texture2D = Arte.retrato(&"proxy", habla)
		if propio == null or propio == Arte.retrato(&"parche", habla):
			return "PROXY sin retrato propio (habla=%s)" % habla
	# En la sala: el comerciante dibuja a PROXY sin el tinte de PARCHE.
	var soporte: Node2D = Node2D.new()
	arbol.root.add_child(soporte)
	var objeto: Interactuable = Interactuable.new()
	objeto.tipo = &"comerciante"
	soporte.add_child(objeto)
	var fallo: String = ""
	if objeto.figura == null or objeto.figura.id != &"proxy":
		fallo = "el comerciante no lleva la figura de PROXY"
	elif objeto.figura.modulate != Color.WHITE:
		fallo = "el comerciante sigue teñido: %s" % str(objeto.figura.modulate)
	soporte.free()
	return fallo


func test_iconos_de_modulos_y_consumibles(_arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	var vistos: Array[Texture2D] = []
	for id: StringName in DatosRarezasArma.MODULOS:
		for lado: int in [16, 32]:
			var icono: Texture2D = Arte.icono(id, lado, "modulos")
			if icono == null or icono.get_width() != lado:
				fallos.append("módulo %s sin icono de %d" % [id, lado])
			elif lado == 32:
				if icono in vistos:
					fallos.append("módulo %s repite icono" % id)
				vistos.append(icono)
	for id: StringName in DatosConsumibles.IDS:
		var propio: Texture2D = Arte.icono(id, 32, "consumibles")
		if propio == null or Arte.icono(id, 16, "consumibles") == null:
			fallos.append("consumible %s sin icono propio" % id)
		elif Consumibles.icono(id, 32) != propio:
			fallos.append("la ranura del consumible %s no usa su icono propio" % id)
	# La HUD pinta el icono de cada módulo (no un rombo de color) junto al nombre del arma.
	var texto: String = Hud.texto_arma({"base": "hacha", "rareza": "epica", "modulos": ["eco", "iman"], "legendario": ""})
	if texto.contains("◆") or texto.count("[img=") != 2:
		fallos.append("la HUD no usa los iconos de módulo: %s" % texto)
	if not Arte.errores.is_empty():
		fallos.append("errores al leer manifiestos: %s" % ", ".join(Arte.errores))
	return "; ".join(fallos)
