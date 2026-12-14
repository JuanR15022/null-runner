extends Node

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var partida: Dictionary = {}
var meta: Dictionary = {}
var _activa: bool = false
## V2.1: hay una partida de prueba (código «juanjose») en curso: ver ModoPrueba.
var prueba: bool = false


func iniciar_partida(clase: StringName, semilla: int) -> void:
	rng.seed = semilla
	_activa = true
	partida = datos_iniciales(clase, semilla)


func datos_iniciales(clase: StringName, semilla: int) -> Dictionary:
	return {
		"clase": String(clase), "semilla": semilla, "nivel": 1, "xp": 0, "bits": 0, "datos": 0,
		"vida": DatosClases.CLASES[clase]["vida"], "zona": 1, "sala": 0, "exploits": {},
		"eliminados": 0, "tiempo": 0.0, "danos": [], "rama": 0, "compras": 0, "elecciones": {}, "sinergias_activadas": [], "dano_por_tipo": {}, "recompensa": "",
		"artefactos": [], "decisiones": {}, "meta_nodos": {}, "sobrecarga": false, "retiradas": 0,
		"segunda_vida_usada": false, "reinicio_usado": false, "firewall_restante": 0.0,
		"empatia": 0, "control": 0,
		# Mapa de nodos y exploración (GDD §14): nodo actual, visitados del sector, recorrido por tipo,
		# llaves, efectos temporales (id → salas), pactos persistentes y registros para el informe.
		"nodo": 0, "visitados": [], "recorrido": {}, "llaves": 0, "efectos": {}, "pactos": [],
		"dano_extra": 0.0, "vida_extra": 0.0, "revelado": [], "sudo": false, "rm_tipo": "",
		"eventos_vistos": [], "eventos": [], "desafios": [], "secretos": {}, "banco": 0,
		"radio_zona": 0, "fork_zona": 0, "prestada": "", "cron": {}, "despejada": false,
		# Fase X2: arma y habilidad elegidas, contratos, daño hecho, enemigos vistos y jefes vencidos sin daño.
		"arma": String(DatosArmas.base_arma(clase)), "habilidad_clase": String(DatosArmas.base_habilidad(clase)),
		"contratos": [], "dano_hecho": 0.0, "vistos": [], "jefes_sin_dano": [], "mapa_version": DatosMapa.VERSION,
		# Fase X3: ataques y habilidades usados (informe), sala ya sumada al recorrido en el punto de control (B-013),
		# evento sorpresa de la sala (B-012), tienda de la sala (artículos y vendidos) y tipo borrado por rm en esta sala.
		"ataques": 0, "habilidades_usadas": 0, "sala_registrada": false, "evento_sorpresa": {}, "tienda_sala": {}, "rm_sala": "",
		# Fase 7B (revisión X4, P3-5): evento o NPC sorteado al entrar en la sala, para no cambiarlo al continuar.
		"sorteo_sala": {},
		# V2-3 (guardado v3): modo de juego, arma equipada con rareza (base = "arma"), consumible y cargas, comerciante
		# del sector (surtido guardado), reforjas hechas, armas en el suelo de la sala y contadores para el informe.
		"modo": "historia", "arma_rareza": "comun", "arma_modulos": [], "arma_legendario": "", "consumible": "",
		"consumible_cargas": 0, "comerciante": {}, "reforjas": 0, "armas_sala": [], "informe_armas": {}, "arma_inicial": "",
		# V2.1: partida de prueba (código secreto): no cuenta para nada y no toca el progreso guardado.
		"modo_prueba": false,
		# V2.2: segunda ranura de arma ({} = vacía), cofres de arma que aparecieron en la sala y paso del tutorial de armas.
		"arma_2": {}, "cofres_arma_sala": [], "tutorial_armas_paso": 0,
	}


func xp_siguiente() -> int:
	return DatosPrototipo.XP_BASE + (int(partida.get("nivel", 1)) - 1) * DatosPrototipo.XP_POR_NIVEL


func ganar_xp(cantidad: int) -> void:
	if not _activa or cantidad <= 0 or int(partida["nivel"]) >= DatosClases.NIVEL_MAXIMO:
		return
	partida["xp"] += cantidad
	Eventos.publicar_xp_ganada(cantidad)
	while int(partida["xp"]) >= xp_siguiente():
		partida["xp"] -= xp_siguiente()
		partida["nivel"] += 1
		Eventos.publicar_nivel_subido(partida["nivel"])
		if partida["nivel"] >= DatosClases.NIVEL_MAXIMO:
			partida["xp"] = 0
			break


func terminar_partida(victoria: bool, resumen: Dictionary) -> void:
	if not _activa:
		return
	_activa = false
	Eventos.publicar_partida_terminada(victoria, resumen)

# Constantes de splitmix64 (con signo, porque GDScript usa enteros de 64 bits con signo).
const _SPLIT_SUMA: int = -7046029254386353131
const _SPLIT_A: int = -4658895280553007687
const _SPLIT_B: int = -7723592293110705685

## Una pasada de splitmix64: biyección del entero que reparte bien los bits.
static func mezclar(valor: int) -> int:
	var z: int = valor + _SPLIT_SUMA
	z = (z ^ _desplazar(z, 30)) * _SPLIT_A
	z = (z ^ _desplazar(z, 27)) * _SPLIT_B
	return z ^ _desplazar(z, 31)

static func _desplazar(valor: int, bits: int) -> int:
	return (valor >> bits) & ((1 << (64 - bits)) - 1)

## Semilla del mundo: una pasada por componente (semilla, zona, sala) para evitar colisiones.
static func semilla_mundo(semilla: int, zona: int, sala: int) -> int:
	return mezclar(mezclar(mezclar(semilla) + zona) + sala)

func rng_mundo(zona: int, sala: int) -> RandomNumberGenerator:
	var mundo: RandomNumberGenerator = RandomNumberGenerator.new()
	mundo.seed = semilla_mundo(int(partida["semilla"]), zona, sala)
	return mundo

## Azar de presentación (fase 7AF): instancia propia para tono de sonidos, fondos y transiciones. Nunca toca `rng` ni
## el mundo, así que los efectos no cambian la partida. Con `semilla` < 0 sale al azar; si no, siempre igual.
func rng_presentacion(semilla: int = -1) -> RandomNumberGenerator:
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	if semilla < 0:
		azar.randomize()
	else:
		azar.seed = semilla
	return azar

func continuar(guardada: Dictionary) -> void:
	iniciar_partida(guardada["clase"], int(guardada["semilla"]))
	partida.merge(guardada.duplicate(true), true)
	if partida.has("rng_combate"):
		rng.state = int(partida["rng_combate"])

func moneda(tipo: StringName, cantidad: int) -> void:
	partida[tipo] += cantidad
	Eventos.publicar_moneda_cambiada(tipo, partida[tipo])

func con_bono(tipo: StringName, cantidad: int, factor: float) -> int:
	var clave: String = "resto_" + String(tipo)
	var total: float = cantidad * factor + float(partida.get(clave, 0.0))
	var entero: int = floori(total + 0.000001)
	partida[clave] = total - entero
	return entero
