class_name RecordsArcade
extends RefCounted

## V2-5: récords del Arcade en `Juego.meta["records_arcade"]`: top 10 por modo (los modos no se mezclan), ordenados por
## puntos de mayor a menor; en un empate gana el más antiguo (el nuevo entra detrás). Cada fila: puntos, oleada (Infinito)
## o tiempo (Sprint), clase, arma (base + rareza al acabar), skin, semilla y fecha AAAA-MM-DD. La fecha sale del reloj del
## sistema solo para mostrarla: no entra en ningún azar. El Sprint guarda además su mejor tiempo y el Infinito su mejor
## oleada, aunque la partida no entre en el top 10 por puntos (de la mejor oleada salen desbloqueos: Phreaker, glitch).

const CLAVE_MEJOR_TIEMPO: String = "sprint_mejor_tiempo"
const CLAVE_MEJOR_OLEADA: String = "infinito_mejor_oleada"


static func todos(meta: Dictionary) -> Dictionary:
	var records: Variant = meta.get("records_arcade")
	if not records is Dictionary:
		records = {}
		meta["records_arcade"] = records
	for modo: StringName in DatosArcade.MODOS:
		if not (records as Dictionary).get(String(modo)) is Array:
			records[String(modo)] = []
	return records


static func tabla(meta: Dictionary, modo: StringName) -> Array:
	return todos(meta)[String(modo)]


## Mete la fila en la tabla del modo. Devuelve el puesto (1..10) o 0 si no entra.
static func registrar(meta: Dictionary, modo: StringName, fila: Dictionary) -> int:
	# V2.1: los récords de una partida de prueba (código secreto) no cuentan.
	if Juego.prueba:
		return 0
	var lista: Array = tabla(meta, modo)
	_mejores(meta, modo, fila)
	var puntos: int = int(fila.get("puntos", 0))
	var puesto: int = lista.size()
	for indice: int in range(lista.size()):
		# Estrictamente menor: con los mismos puntos, el récord antiguo sigue delante.
		if int((lista[indice] as Dictionary).get("puntos", 0)) < puntos:
			puesto = indice
			break
	if puesto >= DatosArcade.RECORDS_MAX:
		return 0
	lista.insert(puesto, fila.duplicate(true))
	while lista.size() > DatosArcade.RECORDS_MAX:
		lista.pop_back()
	return puesto + 1


## Mejor tiempo del Sprint y mejor oleada del Infinito, aparte del top 10 (se guardan aunque la fila no entre).
static func _mejores(meta: Dictionary, modo: StringName, fila: Dictionary) -> void:
	var records: Dictionary = todos(meta)
	if modo == DatosArcade.SPRINT and fila.has("tiempo"):
		var tiempo: float = float(fila["tiempo"])
		if not records.has(CLAVE_MEJOR_TIEMPO) or tiempo < float(records[CLAVE_MEJOR_TIEMPO]):
			records[CLAVE_MEJOR_TIEMPO] = tiempo
	if modo == DatosArcade.INFINITO and fila.has("oleada"):
		records[CLAVE_MEJOR_OLEADA] = maxi(int(records.get(CLAVE_MEJOR_OLEADA, 0)), int(fila["oleada"]))


## Mejor tiempo del Sprint (INF si no hay).
static func mejor_tiempo(meta: Dictionary) -> float:
	var records: Dictionary = todos(meta)
	return float(records[CLAVE_MEJOR_TIEMPO]) if records.has(CLAVE_MEJOR_TIEMPO) else INF


## Fila del récord de una partida acabada (`partida` = Juego.partida o su resumen).
static func crear_fila(partida: Dictionary, historia: Dictionary, puntos: int) -> Dictionary:
	var arma: Dictionary = DatosRarezasArma.equipada(partida)
	var clase: String = String(partida.get("clase", ""))
	var estado: Dictionary = partida.get("arcade", {})
	var datos: Dictionary = {"puntos": puntos, "clase": clase, "arma": {"base": String(arma.get("base", "")), "rareza": String(arma.get("rareza", "comun"))},
		"skin": skin(historia, clase), "semilla": str(int(partida.get("semilla", 0))), "fecha": fecha_hoy()}
	if String(estado.get("modo", "")) == String(DatosArcade.SPRINT):
		datos["tiempo"] = snappedf(float(partida.get("tiempo", 0.0)), 0.01)
	else:
		datos["oleada"] = int(estado.get("oleada", 0))
	# V2.2: una partida con el modo asistido (o a menos velocidad) cuenta igual, pero la tabla lo dice.
	if bool(partida.get("asistido", false)):
		datos["asistido"] = true
	return datos


## Skin elegida para la clase (V2-4), validada (comprada o desbloqueada); si no, la de serie.
static func skin(historia: Dictionary, clase: String) -> String:
	return String(DatosSkins.skin_de(historia, StringName(clase), Juego.meta))


## Fecha del sistema AAAA-MM-DD (solo para mostrar).
static func fecha_hoy() -> String:
	return Time.get_date_string_from_system()


## Siguiente récord a batir con `puntos`: {"puesto", "faltan"} (vacío si ya va el primero o no hay tabla).
static func a_batir(meta: Dictionary, modo: StringName, puntos: int) -> Dictionary:
	var lista: Array = tabla(meta, modo)
	for indice: int in range(lista.size() - 1, -1, -1):
		var objetivo: int = int((lista[indice] as Dictionary).get("puntos", 0))
		if objetivo >= puntos:
			return {"puesto": indice + 1, "faltan": objetivo - puntos + 1}
	return {}


## Número con separador de miles a la española (1.240).
static func miles(numero: int) -> String:
	var texto: String = str(absi(numero))
	var salida: String = ""
	while texto.length() > 3:
		salida = "." + texto.right(3) + salida
		texto = texto.left(texto.length() - 3)
	return ("-" if numero < 0 else "") + texto + salida


static func reloj(segundos: float) -> String:
	var total: int = roundi(segundos)
	return "%d:%02d" % [total / 60, total % 60]


## Texto de una fila de la tabla (puesto, puntos, oleada o tiempo, clase, arma, semilla y fecha).
static func texto_fila(puesto: int, datos: Dictionary) -> String:
	var progreso: String = TranslationServer.translate("ARCADE_FILA_TIEMPO") % reloj(float(datos["tiempo"])) if datos.has("tiempo") \
		else TranslationServer.translate("ARCADE_FILA_OLEADA") % int(datos.get("oleada", 0))
	var arma: Dictionary = datos.get("arma", {})
	var nombre_arma: String = DatosRarezasArma.nombre({"base": String(arma.get("base", "")), "rareza": String(arma.get("rareza", "comun")), "modulos": []})
	var clase: String = TranslationServer.translate(String(DatosClases.CLASES.get(StringName(datos.get("clase", "")), {}).get("nombre", "")))
	var texto: String = TranslationServer.translate("ARCADE_FILA") % [puesto, miles(int(datos.get("puntos", 0))), progreso, clase, nombre_arma,
		String(datos.get("semilla", "")), String(datos.get("fecha", ""))]
	if bool(datos.get("asistido", false)):
		texto += "  " + TranslationServer.translate("ARCADE_ASISTIDO")
	return texto


## Líneas del Archivo (pestaña Récords): las dos tablas del Arcade.
static func lineas_archivo(meta: Dictionary) -> Array[Dictionary]:
	var lineas: Array[Dictionary] = []
	for modo: StringName in DatosArcade.MODOS:
		lineas.append({"texto": "ARCADE_TABLA_" + String(modo).to_upper(), "titulo": true})
		var lista: Array = tabla(meta, modo)
		if lista.is_empty():
			lineas.append({"texto": "ARCADE_SIN_RECORDS"})
		for indice: int in range(lista.size()):
			lineas.append({"texto": "ARCADE_TEXTO", "args": [texto_fila(indice + 1, lista[indice])]})
		if modo == DatosArcade.SPRINT and mejor_tiempo(meta) < INF:
			lineas.append({"texto": "ARCADE_MEJOR_TIEMPO", "args": [reloj(mejor_tiempo(meta))]})
	return lineas
