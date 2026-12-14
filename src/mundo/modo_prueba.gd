class_name ModoPrueba
extends RefCounted

## V2.1: modo prueba («juanjose» en Opciones → Código). El código deja pendiente UNA partida (la próxima que empiece, de la
## historia o del Arcade) con todo desbloqueado y al máximo. Esa partida va sobre una capa temporal:
##  - al empezar se hace una instantánea de la meta y la historia; mientras dura, `Guardado.guardar_partida` escribe SIEMPRE
##    la instantánea (nada de lo que pase en la partida llega al disco, ni siquiera si se cierra el juego a mitad);
##  - al acabar (o al abandonarla) la meta y la historia en memoria vuelven a la instantánea;
##  - los desbloqueos se responden con `visible()` (clases, armas, habilidades, skins, contratos, Sobrecarga y hub).
## La partida de prueba se puede continuar (su partida guardada lleva `modo_prueba`) y sigue siendo de prueba.
## V2.3 (B-054): la partida de prueba se guarda SIEMPRE en la ranura PRUEBA (`Guardado.ruta_prueba`), nunca en el hueco
## de la campaña: antes la pisaba y «Continuar» llevaba para siempre a la partida con todo desbloqueado. Al activar el
## código en vivo, la partida de campaña guardada se queda en su último punto de control de antes del código.

static var _instantanea: Dictionary = {}


## ¿Hay un código aceptado esperando a la próxima partida?
static func pendiente() -> bool:
	return bool(Guardado.historia.get(DatosCodigos.CLAVE_PENDIENTE, false))


## ¿Hay una partida de prueba en curso?
static func activa() -> bool:
	return Juego.prueba


## Los desbloqueos se muestran abiertos (selector del portal, Armario, tablón...): hay una partida de prueba o está pendiente.
static func visible() -> bool:
	return DatosCodigos.visible()


## Instantánea que escribe el guardado mientras dura la partida de prueba (vacía fuera de ella).
static func instantanea() -> Dictionary:
	return _instantanea if Juego.prueba else {}


## Prueba un código. Devuelve: ok (queda pendiente), ya_activo (ya estaba pendiente), en_curso (se está jugando una partida
## de prueba), incorrecto o error (no se pudo guardar).
static func intentar(texto: String, ruta: String = Guardado.RUTA, persistir: bool = true) -> StringName:
	if not DatosCodigos.es_prueba(texto):
		return &"incorrecto"
	if Juego.prueba:
		return &"en_curso"
	if pendiente():
		return &"ya_activo"
	Guardado.historia[DatosCodigos.CLAVE_PENDIENTE] = true
	if persistir and Guardado.guardar_meta(ruta) != OK:
		Guardado.historia.erase(DatosCodigos.CLAVE_PENDIENTE)
		return &"error"
	return &"ok"


## Empieza la capa temporal de la partida de prueba con la meta y la historia de ahora (con el código aún pendiente: si se
## abandona antes de entrar en una sala, al restaurar el código sigue pendiente).
static func iniciar(historia: Dictionary) -> void:
	_instantanea = {"meta": Juego.meta.duplicate(true), "historia": historia.duplicate(true)}
	Juego.prueba = true
	# Árbol de PARCHE completo también para lo que enseñe el Sótano (solo en memoria: se restaura al acabar).
	Juego.meta["nodos"] = DatosMeta.arbol_parcial(1.0)


## La partida entró en su primera sala: el código se gasta (ni en la instantánea ni en la historia queda pendiente).
static func consumir(historia: Dictionary) -> void:
	historia.erase(DatosCodigos.CLAVE_PENDIENTE)
	Guardado.historia.erase(DatosCodigos.CLAVE_PENDIENTE)
	if _instantanea.has("historia"):
		(_instantanea["historia"] as Dictionary).erase(DatosCodigos.CLAVE_PENDIENTE)


## Cierra la capa: la meta y la historia en memoria vuelven a como estaban al empezar (en el mismo diccionario, porque
## otros objetos tienen la referencia).
static func terminar(historia: Dictionary) -> void:
	if not Juego.prueba:
		return
	Juego.prueba = false
	if _instantanea.has("meta"):
		_volcar(Juego.meta, _instantanea["meta"])
		_volcar(historia, _instantanea["historia"])
		if not is_same(historia, Guardado.historia):
			Guardado.historia.erase(DatosCodigos.CLAVE_PENDIENTE)
			if (_instantanea["historia"] as Dictionary).has(DatosCodigos.CLAVE_PENDIENTE):
				Guardado.historia[DatosCodigos.CLAVE_PENDIENTE] = true
	_instantanea = {}


## El progreso se borró (Opciones) con una partida de prueba en curso: la capa pasa a guardar el progreso limpio, así el
## borrado no se deshace al guardar ni al acabar la partida (que sigue siendo de prueba).
static func rebasar(meta: Dictionary, historia: Dictionary) -> void:
	if Juego.prueba:
		_instantanea = {"meta": meta.duplicate(true), "historia": historia.duplicate(true)}


static func _volcar(destino: Dictionary, origen: Dictionary) -> void:
	destino.clear()
	destino.merge(origen.duplicate(true))


## Lo que da el código (sin aplicarlo; una sola lista para el código al empezar y el código en vivo): todos los exploits
## compatibles con la clase al máximo (con ellos, todas las sinergias), todos los artefactos, arma legendaria con sus
## módulos sobre la base equipada, consumible, llaves, moneda y el árbol de PARCHE completo.
static func kit(clase: StringName, partida: Dictionary) -> Dictionary:
	var exploits: Dictionary = {}
	for id: StringName in DatosExploits.CATALOGO:
		if DatosExploits.permitido(id, clase):
			exploits[id] = DatosCodigos.NIVEL_EXPLOITS
	var artefactos: Array = []
	for id: StringName in DatosArtefactos.CATALOGO:
		artefactos.append(id)
	# Arma legendaria sobre la equipada (determinista por la semilla; no toca el azar de la partida).
	var azar: RandomNumberGenerator = Juego.rng_presentacion(Juego.mezclar(int(partida.get("semilla", 0)) + 77))
	var arma: Dictionary = DatosRarezasArma.crear(clase, DatosRarezasArma.LEGENDARIA, azar, StringName(partida.get("arma", "")))
	return {
		"exploits": exploits, "artefactos": artefactos, "arma": arma, "llaves": DatosSecretos.LLAVES_MAX,
		"bits": DatosCodigos.BITS, "datos": DatosCodigos.DATOS, "consumible": String(DatosCodigos.CONSUMIBLE),
		"consumible_cargas": DatosConsumibles.CARGAS_MAX, "meta_nodos": DatosMeta.arbol_parcial(1.0),
	}


## Datos de la partida de prueba (antes de entrar en la sala, así el punto de control de entrada ya los lleva). El árbol
## de PARCHE completo va en `meta_nodos`.
static func aplicar(clase: StringName) -> void:
	var partida: Dictionary = Juego.partida
	var datos: Dictionary = kit(clase, partida)
	partida["modo_prueba"] = true
	partida[DatosCodigos.CLAVE_ACTIVA] = true
	partida["meta_nodos"] = datos["meta_nodos"]
	partida["exploits"] = datos["exploits"]
	partida["artefactos"] = datos["artefactos"]
	var arma: Dictionary = datos["arma"]
	partida["arma_rareza"] = arma["rareza"]
	partida["arma_modulos"] = arma["modulos"]
	partida["arma_legendario"] = arma["legendario"]
	for clave: String in ["llaves", "bits", "datos", "consumible", "consumible_cargas"]:
		partida[clave] = datos[clave]
	# El Sprint empieza con ofertas de exploit: con todo al máximo no queda nada que ofrecer.
	if partida.get("arcade") is Dictionary:
		(partida["arcade"] as Dictionary)["exploits_inicio"] = 0


# --- V2.2: código en vivo (pausa → «Código») ---

## ¿El modo prueba está encendido en la partida? (una partida que empezó con el código lo está siempre; una guardada
## antes de V2.2 no tiene la clave y vale su marca).
static func encendido(partida: Dictionary = Juego.partida) -> bool:
	return bool(partida.get(DatosCodigos.CLAVE_ACTIVA, partida.get("modo_prueba", false)))


## ¿La partida es de prueba? (marca para siempre: no cuenta para récords, logros, contadores, finales ni meta).
static func marcada(partida: Dictionary = Juego.partida) -> bool:
	return bool(partida.get("modo_prueba", false))


## ¿Hay foto de antes de encenderlo? (sin ella, encendido desde el inicio: no hay un antes al que volver).
static func tiene_foto(partida: Dictionary = Juego.partida) -> bool:
	var foto: Variant = partida.get(DatosCodigos.CLAVE_FOTO)
	return foto is Dictionary and not (foto as Dictionary).is_empty()


## ¿Se puede usar el código en vivo? Partida en curso fuera del hub, sin cambiar de sala y con NULL vivo.
static func en_vivo_disponible(flujo: Partida) -> bool:
	if not is_instance_valid(flujo) or flujo.acabada or flujo.hub or flujo.cambiando() or Juego.partida.is_empty():
		return false
	return is_instance_valid(flujo.sala) and is_instance_valid(flujo.sala.jugador) and flujo.sala.jugador.salud.vida > 0.0


## Código escrito en la pausa: si es el bueno, enciende el modo prueba o (si ya está encendido) lo apaga. Devuelve:
## incorrecto, no_disponible, activado, desactivado o sin_foto (encendido desde el inicio: no se puede apagar).
static func intentar_en_vivo(texto: String, flujo: Partida) -> StringName:
	if not DatosCodigos.es_prueba(texto):
		return &"incorrecto"
	return alternar_en_vivo(flujo)


## El interruptor «Modo prueba: sí/no» del panel (y el código escrito otra vez).
static func alternar_en_vivo(flujo: Partida) -> StringName:
	if not en_vivo_disponible(flujo):
		return &"no_disponible"
	return desactivar_en_vivo(flujo) if encendido() else activar_en_vivo(flujo)


## Enciende el modo prueba sobre la partida y el NULL de ahora (sin reiniciar la sala). Antes guarda la foto (en la propia
## partida: se guarda y se continúa con ella) y abre la capa temporal de meta e historia: desde ahora nada cuenta y la
## partida queda marcada para siempre.
static func activar_en_vivo(flujo: Partida) -> StringName:
	if not en_vivo_disponible(flujo):
		return &"no_disponible"
	if encendido():
		return &"ya_activo"
	var jugador: Jugador = flujo.sala.jugador
	var partida: Dictionary = Juego.partida
	partida["vida"] = jugador.salud.vida
	var foto: Dictionary = foto_estado(jugador)
	if not Juego.prueba:
		iniciar(flujo.historia)
	flujo.prueba = true
	partida["modo_prueba"] = true
	partida[DatosCodigos.CLAVE_ACTIVA] = true
	partida[DatosCodigos.CLAVE_FOTO] = foto
	_dar_todo(jugador)
	flujo.marcar_punto_control()
	guardar_marca(flujo)
	return &"activado"


## Apaga el modo prueba: la partida y NULL vuelven exactamente a la foto (lo ganado o perdido con él se va). La marca de
## partida de prueba y la capa temporal siguen (si no, se podría vencer al jefe con todo y luego «limpiar» la partida).
static func desactivar_en_vivo(flujo: Partida) -> StringName:
	if not en_vivo_disponible(flujo):
		return &"no_disponible"
	if not encendido():
		return &"ya_apagado"
	if not tiene_foto():
		return &"sin_foto"
	var partida: Dictionary = Juego.partida
	var foto: Dictionary = partida[DatosCodigos.CLAVE_FOTO]
	restaurar(flujo.sala.jugador, foto.get("partida", {}), foto.get("jugador", {}))
	partida[DatosCodigos.CLAVE_ACTIVA] = false
	partida.erase(DatosCodigos.CLAVE_FOTO)
	_quitar_previsiones(flujo)
	flujo.marcar_punto_control()
	guardar_marca(flujo)
	return &"desactivado"


## Foto de antes de encender: las claves de poder de la partida (DatosCodigos.FOTO_CLAVES, copia profunda) y lo vivo del
## jugador que no está en ella (vida, escudo, recargas, estado del parche beta). Solo tipos que pasan por el JSON.
static func foto_estado(jugador: Jugador) -> Dictionary:
	var antes: Dictionary = {}
	for clave: String in DatosCodigos.FOTO_CLAVES:
		if Juego.partida.has(clave):
			antes[clave] = _copia(Juego.partida[clave])
	return {"partida": antes, "jugador": {
		"vida": jugador.salud.vida, "escudos": jugador.salud.escudos, "habilidad_restante": jugador.habilidad_restante,
		"dash_disponibles": jugador.dash_disponibles, "dash_recarga": jugador.dash_recarga,
		"estado_beta": String(jugador.mejoras.estado_beta),
	}}


## Da todo al NULL de ahora: árbol de PARCHE, arma legendaria, exploits al máximo (con sus sinergias), artefactos, llaves,
## consumible, moneda, vida llena y recargas listas.
static func _dar_todo(jugador: Jugador) -> void:
	var partida: Dictionary = Juego.partida
	var datos: Dictionary = kit(jugador.clase, partida)
	partida["meta_nodos"] = datos["meta_nodos"]
	DatosMeta.aplicar(jugador.estadisticas)
	jugador.cambiar_arma(datos["arma"])
	# B-032: la vía única para fijar niveles (quita y vuelve a poner modificadores, sinergias e invocaciones).
	jugador.gestor.fijar_niveles(datos["exploits"])
	for id: StringName in datos["artefactos"]:
		if not DatosArtefactos.tiene(id):
			(partida["artefactos"] as Array).append(id)
			jugador.aplicar_artefacto(id)
	partida["llaves"] = maxi(int(partida.get("llaves", 0)), int(datos["llaves"]))
	partida["consumible"] = datos["consumible"]
	partida["consumible_cargas"] = datos["consumible_cargas"]
	for tipo: StringName in [&"bits", &"datos"]:
		Juego.moneda(tipo, maxi(0, int(datos[String(tipo)]) - int(partida.get(String(tipo), 0))))
	jugador.salud.vida = jugador.salud.maxima()
	partida["vida"] = jugador.salud.vida
	jugador.habilidad_restante = 0.0
	jugador.dash_disponibles = jugador.dash_maximo()
	jugador.dash_recarga = 0.0


## Vuelve la partida y NULL a la foto (`antes`: claves de la partida; `estado`: lo vivo del jugador). Sirve en la misma sala
## o en otra (y tras continuar): quita los modificadores de lo que dio el código y vuelve a poner los de antes.
static func restaurar(jugador: Jugador, antes: Dictionary, estado: Dictionary) -> void:
	var partida: Dictionary = Juego.partida
	var estadisticas: Estadisticas = jugador.estadisticas
	for id: StringName in DatosMeta.ATRIBUTOS:
		estadisticas.quitar(id)
	var previos: Array = antes.get("artefactos", [])
	for id: Variant in (partida["artefactos"] as Array).duplicate():
		if not _contiene(previos, id):
			estadisticas.quitar(StringName(str(id)))
	# Primero el arma (su polaridad entra en las etiquetas de las sinergias) y después los exploits.
	jugador.cambiar_arma(DatosRarezasArma.equipada(antes))
	jugador.gestor.fijar_niveles(antes.get("exploits", {}))
	for clave: String in DatosCodigos.FOTO_CLAVES:
		if clave == "exploits":
			continue
		if antes.has(clave):
			partida[clave] = _tipado(partida.get(clave), _copia(antes[clave]))
		else:
			partida.erase(clave)
	DatosMeta.aplicar(estadisticas)
	jugador._aplicar_nivel(int(partida.get("nivel", 1)))
	jugador.mejoras.estado_beta = StringName(str(estado.get("estado_beta", ""))) if DatosArtefactos.tiene(&"parche_beta") else &""
	jugador.salud.vida = clampf(float(estado.get("vida", partida.get("vida", 1.0))), 1.0, jugador.salud.maxima())
	jugador.salud.escudos = int(estado.get("escudos", jugador.salud.escudos))
	jugador.habilidad_restante = float(estado.get("habilidad_restante", 0.0))
	jugador.dash_disponibles = mini(int(estado.get("dash_disponibles", jugador.dash_maximo())), jugador.dash_maximo())
	jugador.dash_recarga = float(estado.get("dash_recarga", 0.0))
	partida["vida"] = jugador.salud.vida


## Guardado inmediato al encender o apagar (partida persistente): si se cierra el juego antes del siguiente punto de
## control estable, la partida de prueba ya está en su ranura (V2.3: la PRUEBA; la de campaña no se toca). Se escribe el último punto de control (la entrada de la sala o la
## última foto estable: nunca a mitad de un combate) con la marca y con el poder de antes (sin foto: modo apagado); la meta
## y la historia van por la capa temporal. Devuelve si escribió.
static func guardar_marca(flujo: Partida) -> bool:
	if not flujo.persistir or flujo.hub or flujo.acabada:
		return false
	var punto: Dictionary = (flujo._punto_control if not flujo._punto_control.is_empty() else Juego.partida).duplicate(true)
	var foto: Variant = punto.get(DatosCodigos.CLAVE_FOTO)
	if foto is Dictionary and (foto as Dictionary).get("partida") is Dictionary:
		var antes: Dictionary = (foto as Dictionary)["partida"]
		for clave: String in antes:
			punto[clave] = _copia(antes[clave])
	punto["modo_prueba"] = true
	punto[DatosCodigos.CLAVE_ACTIVA] = false
	punto.erase(DatosCodigos.CLAVE_FOTO)
	if Guardado.guardar_partida(punto, flujo.ruta_guardado, flujo.modo.hueco()) != OK:
		push_error("No se pudo guardar la marca de partida de prueba.")
		return false
	return true


## La antena del modo prueba (en salas entradas con él) deja de prever las salas siguientes.
static func _quitar_previsiones(flujo: Partida) -> void:
	if DatosArtefactos.tiene(&"antena") or not is_instance_valid(flujo.sala):
		return
	flujo._preparar_salidas()
	for puerta: Puerta in flujo.sala.puertas:
		if is_instance_valid(puerta._prevision):
			puerta._prevision.queue_free()
		puerta._prevision = null


static func _copia(valor: Variant) -> Variant:
	if valor is Dictionary:
		return (valor as Dictionary).duplicate(true)
	if valor is Array:
		return (valor as Array).duplicate(true)
	return valor


## Un número leído del JSON vuelve como float: si la partida lo tenía entero, sigue entero.
static func _tipado(actual: Variant, valor: Variant) -> Variant:
	if actual is int and valor is float:
		return int(valor)
	return valor


static func _contiene(lista: Array, id: Variant) -> bool:
	for elemento: Variant in lista:
		if str(elemento) == str(id):
			return true
	return false
