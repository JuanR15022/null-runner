class_name Consumibles
extends RefCounted

## V2-3: consumibles de la ranura (Juego.partida["consumible"] y ["consumible_cargas"]; números en DatosConsumibles).
## Todo daño por `Salud.recibir`; todo azar, ninguno.


## Recibe un consumible: si es el mismo suma una carga (hasta el tope); si es otro, lo cambia (cargas 1).
## Devuelve las cargas que quedan del recibido (0 si no cabía).
static func recibir(id: StringName, cargas: int = 1) -> int:
	if not DatosConsumibles.CATALOGO.has(id):
		return 0
	var partida: Dictionary = Juego.partida
	if String(partida.get("consumible", "")) == String(id):
		partida["consumible_cargas"] = mini(DatosConsumibles.CARGAS_MAX, int(partida.get("consumible_cargas", 0)) + cargas)
	else:
		partida["consumible"] = String(id)
		partida["consumible_cargas"] = mini(DatosConsumibles.CARGAS_MAX, cargas)
	return int(partida["consumible_cargas"])


## ¿Se puede recibir (sin perder cargas de otro)? Vale si la ranura está vacía, es el mismo con hueco u otro distinto.
static func cabe(id: StringName) -> bool:
	var tenido: String = String(Juego.partida.get("consumible", ""))
	return tenido != String(id) or int(Juego.partida.get("consumible_cargas", 0)) < DatosConsumibles.CARGAS_MAX


## Icono de un consumible con el arte que ya hay (reparación, la bomba de ssh, el reloj de sistema y el camuflaje).
static func icono(id: StringName, tamano: int = 32) -> Texture2D:
	# V2-pulido: icono propio (tools/arte/gen_pulido.py); los de antes quedan de respaldo.
	var propio: Texture2D = Arte.icono(id, tamano, "consumibles") if id != &"" else null
	if propio != null:
		return propio
	match id:
		&"parche_rapido": return Arte.icono(&"reparacion", tamano, "recompensas")
		&"bomba_logica": return Arte.icono_habilidad(&"ssh", tamano)
		&"congelar_reloj": return Arte.icono_exploit(&"reloj", tamano)
		&"humo": return Arte.icono_habilidad(&"camuflaje", tamano)
	return null


static func actual() -> StringName:
	return StringName(Juego.partida.get("consumible", "")) if int(Juego.partida.get("consumible_cargas", 0)) > 0 else &""


## Usa una carga del consumible de la ranura. Devuelve si se usó.
static func usar(jugador: Jugador) -> bool:
	var id: StringName = actual()
	if id == &"" or jugador.salud.vida <= 0.0:
		return false
	match id:
		&"parche_rapido":
			if jugador.salud.vida >= jugador.salud.maxima():
				return false
			jugador.salud.curar(jugador.salud.maxima() * DatosConsumibles.PARCHE_CURA)
		&"bomba_logica":
			var dano: float = DatosArmas.dano_relativo(DatosConsumibles.BOMBA_MULTIPLO, jugador.clase)
			for enemigo: Enemigo in jugador.mejoras.enemigos():
				if enemigo.global_position.distance_to(jugador.global_position) <= DatosConsumibles.BOMBA_RADIO + DatosEnemigos.RADIO \
						and AreaDano.visible_entre(jugador, jugador.global_position, enemigo.global_position):
					var golpe: Golpe = Golpe.new(dano, jugador)
					golpe.direccion = jugador.global_position.direction_to(enemigo.global_position)
					golpe.empuje = DatosClases.EMPUJE
					enemigo.salud.recibir(golpe)
			Interactuable.golpear_grietas(jugador.get_tree(), jugador.global_position, DatosConsumibles.BOMBA_RADIO, true)
		&"congelar_reloj":
			for enemigo: Enemigo in jugador.mejoras.enemigos():
				for _vez: int in range(DatosConsumibles.RELOJ_LAG_VECES):
					enemigo.salud.estados.aplicar(&"lag", DatosConsumibles.RELOJ_DURACION)
			jugador.mejoras.frenar_balas(DatosConsumibles.RELOJ_DURACION)
		&"humo":
			jugador.humo = DatosConsumibles.HUMO_DURACION
			jugador.camuflaje = maxf(jugador.camuflaje, DatosConsumibles.HUMO_DURACION)
	Juego.partida["consumible_cargas"] = int(Juego.partida["consumible_cargas"]) - 1
	if int(Juego.partida["consumible_cargas"]) <= 0:
		Juego.partida["consumible"] = ""
		Juego.partida["consumible_cargas"] = 0
	var usados: Dictionary = Juego.partida.get_or_add("informe_armas", {}).get_or_add("consumibles", {})
	usados[String(id)] = int(usados.get(String(id), 0)) + 1
	if jugador.is_inside_tree():
		Efectos.disparar(StringName("consumible_" + String(id)), jugador.get_parent(), jugador.global_position, Vector2.UP, jugador.figura)
	return true


## Lo que haría el bot ahora (o &"" si nada): cura con poca vida, bomba con muchos enemigos cerca, reloj o humo con
## muchas balas enemigas en el aire.
static func quiere_bot(jugador: Jugador) -> bool:
	var id: StringName = actual()
	match id:
		&"parche_rapido":
			return jugador.salud.vida < jugador.salud.maxima() * DatosConsumibles.BOT_VIDA
		&"bomba_logica":
			var cerca: int = 0
			for enemigo: Enemigo in jugador.mejoras.enemigos():
				if enemigo.global_position.distance_to(jugador.global_position) <= DatosConsumibles.BOMBA_RADIO:
					cerca += 1
			return cerca >= DatosConsumibles.BOT_BOMBA_ENEMIGOS or (cerca > 0 and jugador.salud.vida < jugador.salud.maxima() * DatosConsumibles.BOT_VIDA)
		&"congelar_reloj", &"humo":
			var balas: int = jugador.get_tree().get_node_count_in_group(DatosCombate.GRUPO_PROYECTILES_ENEMIGOS)
			return balas >= DatosConsumibles.BOT_BALAS or (jugador.mejoras.enemigos().size() >= DatosConsumibles.BOT_BOMBA_ENEMIGOS and jugador.salud.vida < jugador.salud.maxima() * DatosConsumibles.BOT_VIDA)
	return false
