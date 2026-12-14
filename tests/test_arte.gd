extends RefCounted

## Fase 4: manifiestos bien formados, cobertura de sprites e iconos, SpriteFrames con caché, TileSets por ambiente,
## luces con tope, partículas con respaldo CPU, FX, tema de la UI, shaders y resumen de rendimiento. Todo en headless.

const SHADERS: Dictionary[String, Array] = {
	"res://assets/shaders/entidad.gdshader": ["destello", "contorno", "disolver", "camuflaje", "tinte", "tinte_fuerza"],
	"res://assets/shaders/pantalla.gdshader": ["glitch", "aberracion", "vineta", "lineas"],
	"res://assets/shaders/onda_choque.gdshader": ["centro", "progreso", "fuerza"],
	"res://assets/shaders/aditivo.gdshader": ["brillo"],
}
## Ids usados por el juego que todavía no tienen sprite (se listan, no fallan).
## Fase 4B: el armario, la Sobrecarga, el trono y el retrato de SISTEMA ya tienen arte (tools/arte/gen_extra.py).
const SIN_ARTE: Array[String] = []


func _problemas_manifiesto(ruta: String) -> PackedStringArray:
	var problemas: PackedStringArray = []
	var datos: Variant = Arte.leer_manifiesto(ruta)
	if not datos is Dictionary:
		return PackedStringArray(["%s no es un JSON válido" % ruta])
	var sprites: Dictionary = datos.get("sprites", {})
	for id: String in sprites:
		var sprite: Dictionary = sprites[id]
		var ancho: int = int(sprite.get("ancho", 0))
		var alto: int = int(sprite.get("alto", 0))
		var animaciones: Dictionary = sprite.get("animaciones", {})
		if ancho <= 0 or alto <= 0 or animaciones.is_empty():
			problemas.append("%s: sin tamaño o sin animaciones" % id)
			continue
		for nombre: String in animaciones:
			var animacion: Dictionary = animaciones[nombre]
			var hoja: Texture2D = Arte.textura(String(animacion.get("archivo", "")))
			var cuantos: int = Arte.fotogramas(animacion)
			if not (animacion.has("fotogramas") or animacion.has("frames")):
				problemas.append("%s/%s: sin fotogramas ni frames" % [id, nombre])
			if hoja == null:
				problemas.append("%s/%s: no carga %s" % [id, nombre, animacion.get("archivo", "")])
			elif hoja.get_width() < cuantos * ancho or hoja.get_height() < (int(animacion.get("fila", 0)) + 1) * alto:
				problemas.append("%s/%s: la tira (%dx%d) no tiene %d fotogramas de %dx%d" % [id, nombre, hoja.get_width(), hoja.get_height(), cuantos, ancho, alto])
			if float(animacion.get("fps", 0)) <= 0.0 or cuantos <= 0:
				problemas.append("%s/%s: fps o fotogramas no válidos" % [id, nombre])
		if sprite.has("sombra") and Arte.textura(String(sprite["sombra"])) == null:
			problemas.append("%s: no carga su sombra" % id)
	var retratos: Dictionary = datos.get("retratos", {})
	for id: String in retratos:
		for variante: String in ["normal", "habla"]:
			if Arte.textura(String(retratos[id].get(variante, ""))) == null:
				problemas.append("retrato %s/%s no carga" % [id, variante])
	var iconos: Dictionary = datos.get("iconos", {})
	for categoria: String in iconos:
		for id: String in iconos[categoria]:
			for tamano: String in ["16", "32"]:
				if Arte.textura(String(iconos[categoria][id].get(tamano, ""))) == null:
					problemas.append("icono %s/%s/%s no carga" % [categoria, id, tamano])
	var atlas: Dictionary = datos.get("atlas", {})
	for id: String in atlas:
		var hoja: Texture2D = Arte.textura(String(atlas[id].get("ruta", "")))
		if hoja == null:
			problemas.append("atlas %s no carga" % id)
			continue
		var piezas: Dictionary = atlas[id].get("piezas", {})
		for pieza: String in piezas:
			var rect: Array = piezas[pieza]
			if rect.size() != 4 or int(rect[0]) + int(rect[2]) > hoja.get_width() or int(rect[1]) + int(rect[3]) > hoja.get_height():
				problemas.append("atlas %s: la pieza %s se sale de la hoja" % [id, pieza])
	var ui: Dictionary = datos.get("ui", {})
	for id: String in ui:
		if ui[id].has("ruta") and String(ui[id]["ruta"]).ends_with(".png") and Arte.textura(String(ui[id]["ruta"])) == null:
			problemas.append("ui %s no carga" % id)
	return problemas


func test_manifiestos_bien_formados(_arbol: SceneTree) -> String:
	var problemas: PackedStringArray = []
	for ruta: String in DatosArte.MANIFIESTOS:
		problemas.append_array(_problemas_manifiesto(ruta))
	problemas.append_array(Arte.errores)
	return "" if problemas.is_empty() else "Manifiestos: " + "; ".join(problemas)


func test_ids_del_juego_tienen_sprite_o_icono(_arbol: SceneTree) -> String:
	var faltan: PackedStringArray = Arte.faltantes()
	if not SIN_ARTE.is_empty():
		print("Arte sin sprite (usa marcador): ", ", ".join(SIN_ARTE))
	return "" if faltan.is_empty() else "Faltan sprites o iconos obligatorios: " + ", ".join(faltan)


func test_arte_que_faltaba_de_la_fase_4(_arbol: SceneTree) -> String:
	var correcto: bool = Arte.existe(Hub.PuestoHub.id_sprite(&"armario")) and Arte.existe(Hub.PuestoHub.id_sprite(&"sobrecarga"))
	var interruptor: SpriteFrames = Arte.frames(&"sobrecarga")
	correcto = correcto and interruptor != null and interruptor.has_animation(&"activa") and interruptor.has_animation(&"apagada")
	correcto = correcto and Arte.existe(DatosArte.ACTORES_CINE.get(&"trono", &"trono"))
	correcto = correcto and Arte.retrato(&"sistema") != null and Arte.retrato(&"sistema", true) != null
	correcto = correcto and Arte.retrato(&"sistema").get_width() == 96
	return "" if correcto else "Armario, Sobrecarga, trono y retrato de SISTEMA deben cargar su arte"


func test_spriteframes_con_cache_y_las_dos_claves(_arbol: SceneTree) -> String:
	# "fotogramas" (personajes) y "frames" (mundo) se leen igual.
	var jugador: SpriteFrames = Arte.frames(&"null_rompehielos")
	var moneda: SpriteFrames = Arte.frames(&"bits")
	var correcto: bool = jugador != null and moneda != null and jugador == Arte.frames(&"null_rompehielos")
	correcto = correcto and jugador.has_animation(&"correr") and jugador.get_frame_count(&"correr") == 6
	correcto = correcto and moneda.get_frame_count(&"default") == 4 and not jugador.get_animation_loop(&"muerte")
	correcto = correcto and Arte.frames(&"no_existe") == null and Arte.fotograma(&"no_existe") == null
	correcto = correcto and Arte.id_jugador(&"rompehielos", &"martillo") == &"null_rompehielos_martillo"
	correcto = correcto and Arte.id_jugador(&"rompehielos", &"hacha") == &"null_rompehielos"
	correcto = correcto and Arte.id_jefe(&"cerbero", 2) == &"cerbero_2" and Arte.id_jefe(&"arconte", 3) == &"arconte"
	correcto = correcto and Arte.retrato(&"eco", true) != Arte.retrato(&"eco") and Arte.retrato(&"terminal") != null
	return "" if correcto else "SpriteFrames, caché o ids de variante"


func test_figuras_de_entidades_y_marcador(arbol: SceneTree) -> String:
	var raiz: Node2D = Node2D.new()
	arbol.root.add_child(raiz)
	var correcto: bool = Figura.crear(raiz, &"no_existe") == null and raiz.get_child_count() == 0
	var figura: Figura = Figura.crear(raiz, &"escaner", DatosArte.PIE_ENEMIGO)
	correcto = correcto and figura != null and figura.cargada and figura.sprite.animation == &"mover"
	figura.mirar(Vector2.LEFT)
	correcto = correcto and figura.sprite.flip_h and figura.mirando_izquierda
	figura.animar(&"aviso")
	correcto = correcto and figura.sprite.animation == &"aviso"
	figura.animar(&"no_existe")
	correcto = correcto and figura.sprite.animation == &"mover"
	figura.configurar(&"cerbero_2")
	correcto = correcto and figura.id == &"cerbero_2" and figura.sprite.animation == &"quieto"
	for clase: StringName in DatosClases.ORDEN:
		for arma: StringName in DatosArmas.POR_CLASE[clase]["armas"]:
			var actor: Jugador = Jugador.new()
			actor.clase = clase
			actor.arma = arma
			actor.control = ControlFuente.new()
			raiz.add_child(actor)
			correcto = correcto and actor.figura != null and actor.figura.id == Arte.id_jugador(clase, arma)
	raiz.free()
	return "" if correcto else "Figura, volteo, animaciones o sprite por clase y arma"


func test_tilesets_por_ambiente(_arbol: SceneTree) -> String:
	for ambiente: StringName in [&"zona1", &"zona2", &"zona3", &"hub"]:
		var conjunto: Dictionary = TilesAmbiente.crear(ambiente)
		if conjunto.is_empty():
			return "No se construye el TileSet de " + String(ambiente)
		var piezas: Dictionary = conjunto["piezas"]
		var tiles: TileSet = conjunto["tile_set"]
		var fuente: TileSetAtlasSource = tiles.get_source(0) as TileSetAtlasSource
		if tiles.get_physics_layers_count() != 1 or conjunto["suelos"].size() < 2 or conjunto["decos"].is_empty():
			return "TileSet incompleto en " + String(ambiente)
		for mascara: int in range(16):
			for grupo: String in ["pared", "hueco"]:
				var nombre: String = "%s_%d" % [grupo, mascara]
				if not piezas.has(nombre) or fuente.get_tile_data(piezas[nombre], 0).get_collision_polygons_count(0) != 1:
					return "Falta %s o su colisión en %s" % [nombre, ambiente]
		if fuente.get_tile_data(piezas["suelo_0"], 0).get_collision_polygons_count(0) != 0:
			return "El suelo choca en " + String(ambiente)
		if ambiente != &"hub" and fuente.get_tile_animation_frames_count(piezas["peligro_0"]) != 4:
			return "El peligro no está animado en " + String(ambiente)
	return ""


func test_autotile_y_mapa_de_sala(arbol: SceneTree) -> String:
	var datos: DatosSala = DatosSala.new(Vector2i(5, 4))
	datos.pintar(Rect2i(1, 1, 3, 2), DatosSala.Tile.SUELO)
	datos.pintar(Rect2i(0, 0, 5, 1), DatosSala.Tile.PARED)
	datos.pintar(Rect2i(0, 3, 5, 1), DatosSala.Tile.PARED)
	datos.pintar(Rect2i(0, 0, 1, 4), DatosSala.Tile.PARED)
	datos.pintar(Rect2i(4, 0, 1, 4), DatosSala.Tile.PARED)
	datos.poner(Vector2i(2, 2), DatosSala.Tile.HUECO)
	var grupo: Array[int] = [DatosSala.Tile.PARED, DatosSala.Tile.GRIETA]
	# Pared de arriba en medio: vecinos pared a izquierda y derecha, arriba fuera del mapa (cuenta), abajo suelo.
	var correcto: bool = TilesAmbiente.mascara(datos, Vector2i(2, 0), grupo) == 1 | 2 | 8
	correcto = correcto and TilesAmbiente.mascara(datos, Vector2i(2, 2), [DatosSala.Tile.HUECO]) == 0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var sala: DatosSala = GeneradorSala.generar(&"combate", 2, 3, rng, false)
	var mapa: MapaSala = MapaSala.new()
	arbol.root.add_child(mapa)
	mapa.construir(sala, 2, false, rng)
	for y: int in range(sala.tamano.y):
		for x: int in range(sala.tamano.x):
			var celda: Vector2i = Vector2i(x, y)
			var choca: bool = mapa.get_cell_tile_data(celda) != null and mapa.get_cell_tile_data(celda).get_collision_polygons_count(0) > 0
			if choca != (not sala.transitable(y * sala.tamano.x + x)):
				correcto = false
	correcto = correcto and mapa.decoracion != null and not mapa.conjunto.is_empty()
	mapa.free()
	return "" if correcto else "Máscara de autotile o colisiones del mapa con el arte"


func test_luces_respetan_el_tope(arbol: SceneTree) -> String:
	var raiz: Node2D = Node2D.new()
	arbol.root.add_child(raiz)
	var importantes: Array[PointLight2D] = []
	for indice: int in range(60):
		var luz: PointLight2D = Luces.crear(raiz, &"decoracion", Vector2(indice * 10.0, 0.0), Color(0, 0, 0, 0), true)
		if indice % 10 == 0:
			luz.set_meta(&"prioridad", 10)
			importantes.append(luz)
	var encendidas: int = Luces.repartir(arbol.get_nodes_in_group(DatosArte.GRUPO_LUCES), Vector2(590, 0))
	var correcto: bool = encendidas == DatosArte.LUCES_MAX and Luces.encendidas(arbol) == DatosArte.LUCES_MAX
	for luz: PointLight2D in importantes:
		correcto = correcto and luz.enabled
	correcto = correcto and Luces.crear(raiz, &"jugador") == null
	raiz.free()
	return "" if correcto else "Más de %d luces encendidas o se apagó una prioritaria" % DatosArte.LUCES_MAX


func test_particulas_fx_y_shaders(_arbol: SceneTree) -> String:
	for id: StringName in DatosArte.PARTICULAS:
		var sistema: Node2D = Particulas.crear(id, true)
		if not sistema is CPUParticles2D or (sistema as CPUParticles2D).amount != int(DatosArte.PARTICULAS[id]["cantidad"]):
			return "Partículas sin respaldo CPU: " + String(id)
		sistema.free()
	var ambiente: Node2D = Particulas.ambiente(Rect2(0, 0, 640, 400), Paleta.JUGADOR, true)
	var correcto: bool = ambiente is CPUParticles2D
	ambiente.free()
	for id: StringName in [&"tajo", &"dagas", &"explosion", &"impacto", &"onda_martillo", &"golpe_guantelete", &"fogonazo_escopeta", &"latigo", &"grito", &"teleport", &"marca_ssh", &"hielo"]:
		var efecto: AnimatedSprite2D = Fx.crear(id, Vector2.DOWN)
		correcto = correcto and efecto != null and is_equal_approx(efecto.rotation, PI * 0.5)
		if efecto != null:
			efecto.free()
	for ruta: String in SHADERS:
		var shader: Shader = load(ruta) as Shader
		if shader == null:
			return "No carga " + ruta
		var nombres: Array[String] = []
		for uniforme: Dictionary in shader.get_shader_uniform_list():
			nombres.append(String(uniforme["name"]))
		for nombre: String in SHADERS[ruta]:
			if not nombre in nombres:
				return "Falta el uniforme %s en %s" % [nombre, ruta]
	correcto = correcto and DatosArte.GLITCH_MAX <= 0.25 and DatosArte.GLITCH_DANO <= DatosArte.GLITCH_MAX
	correcto = correcto and DatosArte.GLITCH_TRANSICION <= DatosArte.GLITCH_MAX and DatosArte.GLITCH_FASE <= DatosArte.GLITCH_MAX
	return "" if correcto else "Partículas de ambiente, FX girados o duración del glitch"


func test_tema_tarjetas_e_iconos_de_control(_arbol: SceneTree) -> String:
	var tema: Theme = Theme.new()
	var correcto: bool = Tema.aplicar(tema) >= 6 and tema.get_stylebox(&"panel", &"PanelContainer") is StyleBoxTexture
	for rareza: String in ["C", "R", "E"]:
		correcto = correcto and Tema.tarjeta(rareza) != null
	for accion: StringName in DatosArte.CONTROLES:
		for mando: bool in [false, true]:
			correcto = correcto and Tema.control(accion, mando)["textura"] != null
	var barra: BarraArte = BarraArte.crear(&"barra_vida_marco", &"barra_vida_relleno", DatosArte.BARRA_VIDA, Paleta.JUGADOR)
	correcto = correcto and barra.con_arte()
	barra.free()
	for estado: StringName in DatosArtefactos.ESTADOS:
		correcto = correcto and Arte.icono(estado, 32, "estados") != null
	for nombre: String in ["nodos", "contratos", "desafios", "comandos", "eventos", "logros", "lore", "meta", "sinergias"]:
		for id: String in Arte.iconos(nombre):
			correcto = correcto and Arte.icono(StringName(id), 16, nombre) != null
	return "" if correcto else "Tema, tarjetas, barras o iconos de la interfaz"


func test_resumen_de_rendimiento(_arbol: SceneTree) -> String:
	var tiempos: PackedFloat32Array = []
	for indice: int in range(99):
		tiempos.append(1.0 / 60.0)
	tiempos.append(0.1)
	var resumen: Dictionary = ModoPerf.resumen(tiempos)
	var correcto: bool = absf(float(resumen["fps_medio"]) - 100.0 / (99.0 / 60.0 + 0.1)) < 0.2
	correcto = correcto and is_equal_approx(float(resumen["fps_1_por_ciento"]), 10.0) and is_equal_approx(float(resumen["frame_max_ms"]), 100.0)
	correcto = correcto and int(ModoPerf.resumen(PackedFloat32Array())["fotogramas"]) == 0
	return "" if correcto else "Resumen de perf.json: %s" % str(resumen)
