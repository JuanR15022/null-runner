class_name EscenarioGuardado
extends RefCounted

## Ayudas de las pruebas de guardar → recargar (fase X4): resumen canónico del guardado, "reinicio" del juego
## (la historia y la meta se vuelven a leer del disco) y copia del estado global para dejarlo como estaba.

## Lo que la foto del punto de control añade a la partida en memoria (`Partida.foto_sala`): la sala sumada al reloj
## y al recorrido, la vida del jugador, el azar de combate y la tienda. El resto debe ser idéntico en memoria y en disco.
const CAMPOS_FOTO: Array[String] = ["despejada", "rng_combate", "vida", "tiempo", "eliminados", "ataques", "habilidades_usadas",
	"danos", "presupuestos", "recorrido", "sala_registrada", "tienda_sala"]


## Margen numérico de la comparación (el JSON redondea los float).
const EPSILON: float = 0.000001


## Lo que puede cambiar solo con el paso de `segundos` sin que el guardado lo sepa (revisión X4, P3-2): la vida sube
## como mucho regenerar·segundos (solo si se tiene el exploit) y la recarga del firewall personal baja como mucho
## `segundos` (solo si se tiene). Sin esos exploits, o con 0 segundos, la tolerancia es cero.
static func tolerancias(partida: Dictionary, segundos: float) -> Dictionary:
	var exploits: Dictionary = partida.get("exploits", {})
	var regenerar: int = int(exploits.get("regenerar", 0))
	var firewall: int = int(exploits.get("firewall_personal", 0))
	return {
		"vida": DatosExploits.valor(&"regenerar", regenerar) * segundos if regenerar > 0 else 0.0,
		"firewall": segundos if firewall > 0 else 0.0,
	}


## Segundos de juego simulados desde el fotograma de física `fotograma` (para `tolerancias`).
static func segundos_desde(fotograma: int) -> float:
	return (Engine.get_physics_frames() - fotograma) * Engine.time_scale / float(Engine.physics_ticks_per_second)


## Vida para comparar: la guardada si la actual solo subió lo que permite la regeneración (`tolerancia` ≥ 0).
static func vida_comparable(guardada: float, actual: float, tolerancia: float = 0.0) -> float:
	var subida: float = actual - guardada
	return guardada if subida >= -EPSILON and subida <= tolerancia + EPSILON else actual


## Partida en memoria lista para comparar con la del disco: la vida es la del jugador y el contador de recarga del
## firewall personal se toma del disco solo si cambió dentro de `tol` (ver `tolerancias`; por defecto, igualdad exacta).
static func memoria_comparable(partida: Dictionary, disco: Dictionary, vida: float, tol: Dictionary = {}) -> Dictionary:
	var copia: Dictionary = partida.duplicate(true)
	copia["vida"] = vida_comparable(float(disco.get("vida", 0.0)), vida, float(tol.get("vida", 0.0)))
	var firewall: float = float(disco.get("firewall_restante", 0.0))
	var bajada: float = firewall - float(copia.get("firewall_restante", 0.0))
	if bajada >= -EPSILON and bajada <= float(tol.get("firewall", 0.0)) + EPSILON:
		copia["firewall_restante"] = disco.get("firewall_restante", 0.0)
	return copia


## Valor comparable: claves como texto, números como float redondeado (el JSON no distingue), StringName como String.
## La semilla va como texto (64 bits no caben en un float).
static func canonico(valor: Variant, clave: String = "") -> Variant:
	if clave == "semilla" and (valor is int or valor is float or valor is String):
		return str(int(valor))
	match typeof(valor):
		TYPE_DICTIONARY:
			var salida: Dictionary = {}
			for id: Variant in valor:
				salida[String(id)] = canonico(valor[id], String(id))
			return salida
		TYPE_ARRAY:
			var lista: Array = []
			for elemento: Variant in valor:
				lista.append(canonico(elemento))
			return lista
		TYPE_INT, TYPE_FLOAT:
			# El JSON puede perder el último dígito de un float: se compara con 6 decimales.
			return snappedf(float(valor), 0.000001)
		TYPE_STRING_NAME:
			return String(valor)
	return valor


static func texto(valor: Variant) -> String:
	return JSON.stringify(canonico(valor), "", true, true)


## Partida sin los campos que la foto cambia (para comparar la memoria con el disco).
static func sin_foto(partida: Dictionary) -> String:
	var copia: Dictionary = partida.duplicate(true)
	for campo: String in CAMPOS_FOTO:
		copia.erase(campo)
	return texto(copia)


## Resumen del progreso (meta, historia y partida). `tiempo` es el tiempo de juego y también tiene que coincidir.
static func resumen(guardado: Dictionary) -> String:
	return texto({"meta": guardado.get("meta"), "historia": guardado.get("historia"), "partida": guardado.get("partida")})


## Estado global que tocan estas pruebas (meta e historia del guardado).
static func copiar_estado() -> Dictionary:
	return {"meta": Juego.meta.duplicate(true), "historia": Guardado.historia.duplicate(true)}


static func restaurar_estado(estado: Dictionary) -> void:
	Juego.meta = estado["meta"]
	Guardado.historia.clear()
	Guardado.historia.merge(estado["historia"])


## Historia y meta recién creadas (en el mismo diccionario de historia: las partidas lo comparten por referencia).
static func estado_limpio(nodos: Dictionary = {}) -> void:
	var nuevo: Dictionary = Guardado.nuevo()
	Guardado.historia.clear()
	Guardado.historia.merge(nuevo["historia"])
	Juego.meta = nuevo["meta"]
	Juego.meta["nodos"] = nodos.duplicate()


## "Cierra y abre el juego": la historia y la meta se leen del disco y devuelve la partida guardada.
static func reiniciar(ruta: String) -> Variant:
	var leido: Dictionary = Guardado.leer(ruta)
	Guardado.historia.clear()
	Guardado.historia.merge(leido["historia"])
	Juego.meta = leido["meta"]
	return leido["partida"]


static func borrar(ruta: String) -> void:
	# V2.3: también el archivo de la partida de prueba que acompaña a ese guardado.
	var prueba: String = Guardado.ruta_prueba(ruta)
	for archivo: String in [ruta, ruta + ".tmp", ruta + ".bak", prueba, prueba + ".tmp", prueba + ".bak"]:
		if FileAccess.file_exists(archivo):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))


## Partida con guardado en `ruta` y la historia del guardado (lo que hace el juego).
static func nueva_partida(arbol: SceneTree, ruta: String, persistir: bool = true) -> Partida:
	var flujo: Partida = Partida.new()
	flujo.ruta_guardado = ruta
	flujo.persistir = persistir
	flujo.historia = Guardado.historia
	flujo.inmortal = true
	arbol.root.add_child(flujo)
	return flujo


## Un paso de "jugar lo pendiente": elige ofertas, mata enemigos, recoge el botín, sigue el hackeo y el minijuego.
static func paso(flujo: Partida, arbol: SceneTree) -> void:
	if not flujo.ofertas.is_empty():
		flujo.elegir(flujo.ofertas[0])
	var jugador: Jugador = flujo.sala.jugador
	for nodo: Node in arbol.get_nodes_in_group(DatosCombate.GRUPO_ENEMIGOS):
		var enemigo: Enemigo = nodo as Enemigo
		if enemigo != null and enemigo.salud.vida > 0.0 and not enemigo.salud.invulnerable:
			enemigo.salud.invulnerabilidad = 0.0
			enemigo.salud.recibir(Golpe.new(enemigo.salud.maxima() * 10.0))
	if flujo.exploracion.minijuego_activo():
		jugador.global_position = flujo.exploracion.siguiente_baldosa().global_position
	elif flujo.exploracion.hackeo_activo():
		jugador.global_position = (flujo.exploracion._hackeo["terminal"] as Interactuable).global_position
		# Los 6 s del hackeo pasan de golpe (junto a la terminal): el comando se ejecuta en el siguiente fotograma.
		flujo.exploracion._hackeo["progreso"] = DatosSecretos.HACKEO_DURACION
	# Sin esperas: la oleada siguiente y sus avisos de aparición llegan ya, y el botín va directo al jugador.
	flujo.sala._espera = 0.0
	for hijo: Node in flujo.sala.get_children():
		if hijo is AvisoAparicion:
			(hijo as AvisoAparicion)._restante = 0.0
		elif hijo is Recogible:
			(hijo as Recogible).global_position = jugador.global_position
