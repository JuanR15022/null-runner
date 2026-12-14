class_name PoliticaBot
extends RefCounted

## Política del bot en el mapa (revisión X1, punto 10): qué hace fuera de combate y qué puerta elige.
## La Partida solo la consulta; el bot no cambia el estado del juego desde aquí.

const PUNTOS_OPCIONAL: int = 300
const PUNTOS_TIPO_NUEVO: int = 700
const PUNTOS_COLUMNA_VERTEBRAL: int = 50
const PUNTOS_PRINCIPAL: int = 100
const PUNTOS_PREMIO: Dictionary[StringName, int] = {&"exploit": 20, &"artefacto": 15, &"bits": 5}
const PUNTOS_REPARACION_URGENTE: int = 40
const PUNTOS_REPARACION: int = 2


## Siguiente tarea del bot: objetos de exploración según su ruta y, con la sala despejada, una puerta.
static func tarea(partida: Partida) -> Dictionary:
	var sala: Sala = partida.sala
	if not is_instance_valid(sala) or partida.cambiando() or partida.acabada or partida.hub and not sala.despejada:
		return {}
	if not partida.hub and (partida.exploracion.hackeo_activo() or partida.exploracion.minijuego_activo()):
		return partida.exploracion.tarea_bot()
	if not sala.despejada or partida.en_tienda or not partida.ofertas.is_empty() or sala.puertas.is_empty():
		return {}
	var resultado: Dictionary = {}
	if not partida.hub:
		resultado = partida.exploracion.tarea_bot()
	if resultado.is_empty():
		var indice: int = elegir_puerta(partida)
		resultado = {"pos": sala.puertas[indice].global_position, "accion": &"usar", "puerta": indice}
	return resultado


## Puerta que elige el bot. corta: salas principales y el premio que más le sirve; explorar: tipos opcionales
## que aún no visitó y, si no, la columna vertebral; azar: cualquiera.
static func elegir_puerta(partida: Partida) -> int:
	var sala: Sala = partida.sala
	if sala.puertas.size() <= 1 or partida.hub:
		return 0
	if partida.ruta == &"azar":
		return partida.rng_bot().randi_range(0, sala.puertas.size() - 1)
	var recorrido: Dictionary = Juego.partida.get("recorrido", {})
	var mejor: int = 0
	var puntos_mejor: int = -1
	for i: int in range(sala.puertas.size()):
		var destino: Dictionary = MapaSector.buscar(partida.mapa_sector(), sala.destinos[i]) if i < sala.destinos.size() else {}
		var puntos: int = puntos_premio(sala, sala.puertas[i].premio)
		if partida.ruta == &"explorar":
			if destino.get("opcional", false):
				puntos += PUNTOS_OPCIONAL + (PUNTOS_TIPO_NUEVO if not recorrido.has(String(destino["tipo"])) else 0)
			elif int(destino.get("carril", 1)) == 0:
				puntos += PUNTOS_COLUMNA_VERTEBRAL
		elif not destino.get("opcional", false):
			puntos += PUNTOS_PRINCIPAL
		if puntos > puntos_mejor:
			puntos_mejor = puntos
			mejor = i
	return mejor


static func puntos_premio(sala: Sala, premio: StringName) -> int:
	if premio == &"reparacion":
		return PUNTOS_REPARACION_URGENTE if sala.jugador.salud.vida < sala.jugador.salud.maxima() * DatosZonas.BOT_VIDA_BAJA else PUNTOS_REPARACION
	return PUNTOS_PREMIO.get(premio, 0)
