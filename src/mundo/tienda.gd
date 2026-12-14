class_name Tienda
extends RefCounted

## Surtido de una tienda (o del comerciante PROXY, V2-3). `articulos`: ranura → producto. Ranuras: curar, exploit,
## exploit_N, artefacto (como antes) y, desde la V2-3, arma y arma_2 (el arma va en `armas`), llave, consumible y los
## servicios reforjar, mejorar y resurtir (no se agotan); en el comerciante, vender_<artefacto> (compra artefactos).

var articulos: Dictionary[StringName, StringName] = {}
var vendidos: Array[StringName] = []
## V2-3: armas en venta (ranura → arma {"base", "rareza", "modulos", "legendario"}).
var armas: Dictionary = {}
## V2-3: veces que se re-surtió esta tienda (sube el precio; la primera es gratis con el nodo de re-tirada).
var resurtidos: int = 0
## V2-3: es el comerciante ambulante (`final`: el de la sala anterior al jefe, que sube a legendaria).
var comerciante: bool = false
var final: bool = false

const SERVICIOS: Array[StringName] = [&"reforjar", &"mejorar", &"resurtir"]


func preparar(gestor: GestorExploits, rng: RandomNumberGenerator, extra: RandomNumberGenerator = null) -> void:
	articulos.clear()
	vendidos.clear()
	armas.clear()
	articulos[&"curar"] = &"curar"
	var mas: bool = DatosMeta.bono(&"utilidad_tienda_extra") > 0.0
	var exploits: Array[StringName] = gestor.ofrecer(rng, DatosZonas.EXPLOITS_TIENDA + int(mas))
	for i: int in range(exploits.size()):
		articulos[_ranura_exploit(i)] = exploits[i]
	var artefactos: Array[StringName] = DatosArtefactos.disponibles()
	if not artefactos.is_empty():
		articulos[&"artefacto"] = artefactos[rng.randi_range(0, artefactos.size() - 1)]
	# V2-3: lo nuevo sale de un azar propio (no mueve el de premios: exploits y artefacto siguen igual).
	if extra != null:
		_surtir_v2(gestor.clase, gestor.estadisticas.obtener(&"suerte"), extra)
		for servicio: StringName in SERVICIOS:
			articulos[servicio] = servicio


## ¿El modo actual tiene exploración (llaves)? El Arcade no usa llaves.
static func _con_exploracion() -> bool:
	return bool(DatosArcade.REGLAS.get(StringName(Juego.partida.get("modo", "historia")), {}).get("exploracion", true))


## Armas (2), llave y consumible de la tienda.
func _surtir_v2(clase: StringName, suerte: float, rng: RandomNumberGenerator) -> void:
	var zona: int = int(Juego.partida.get("zona", 1))
	for i: int in range(DatosTienda.ARMAS_TIENDA):
		var ranura: StringName = &"arma" if i == 0 else StringName("arma_%d" % (i + 1))
		var rareza: StringName = DatosRarezasArma.rareza_fuente(&"tienda", zona, suerte, rng)
		armas[ranura] = DatosRarezasArma.crear(clase, rareza, rng)
		articulos[ranura] = &"arma"
	if _con_exploracion():
		articulos[&"llave"] = &"llave"
	articulos[&"consumible"] = DatosConsumibles.IDS[rng.randi_range(0, DatosConsumibles.IDS.size() - 1)]


## V2-3: surtido del comerciante PROXY: 3–4 cosas (armas un escalón más raras, 12 % de una legendaria, consumible,
## llave, exploit) y, si es el de antes del jefe, subir a legendaria.
func preparar_comerciante(gestor: GestorExploits, rng: RandomNumberGenerator, es_final: bool) -> void:
	articulos.clear()
	vendidos.clear()
	armas.clear()
	comerciante = true
	final = es_final
	var zona: int = int(Juego.partida.get("zona", 1))
	var cantidad: int = rng.randi_range(DatosTienda.COMERCIANTE_ARTICULOS.x, DatosTienda.COMERCIANTE_ARTICULOS.y)
	var bolsa: Array[StringName] = [&"arma", &"consumible", &"exploit", &"arma_2"]
	if _con_exploracion():
		bolsa.append(&"llave")
	var puestos: int = 0
	if rng.randf() < DatosTienda.COMERCIANTE_LEGENDARIA:
		armas[&"arma_legendaria"] = DatosRarezasArma.crear(gestor.clase, DatosRarezasArma.LEGENDARIA, rng)
		articulos[&"arma_legendaria"] = &"arma"
		puestos += 1
	while puestos < cantidad and not bolsa.is_empty():
		var tipo: StringName = bolsa.pop_at(rng.randi_range(0, bolsa.size() - 1))
		match tipo:
			&"arma", &"arma_2":
				armas[tipo] = DatosRarezasArma.crear(gestor.clase, DatosRarezasArma.rareza_fuente(&"comerciante", zona, gestor.estadisticas.obtener(&"suerte"), rng), rng)
				articulos[tipo] = &"arma"
			&"consumible":
				articulos[&"consumible"] = DatosConsumibles.IDS[rng.randi_range(0, DatosConsumibles.IDS.size() - 1)]
			&"llave":
				articulos[&"llave"] = &"llave"
			&"exploit":
				var ofrecidos: Array[StringName] = gestor.ofrecer(rng, 1, [], "R")
				if ofrecidos.is_empty():
					continue
				articulos[&"exploit"] = ofrecidos[0]
		puestos += 1
	if es_final:
		articulos[&"mejorar"] = &"mejorar"


## Artículos y vendidos para el punto de control (al continuar en la tienda no cambian ni se recompran).
func exportar() -> Dictionary:
	var lista: Dictionary = {}
	for ranura: StringName in articulos:
		lista[String(ranura)] = String(articulos[ranura])
	var hechos: Array = []
	for ranura: StringName in vendidos:
		hechos.append(String(ranura))
	var en_venta: Dictionary = {}
	for ranura: Variant in armas:
		en_venta[String(ranura)] = (armas[ranura] as Dictionary).duplicate(true)
	return {"articulos": lista, "vendidos": hechos, "armas": en_venta, "resurtidos": resurtidos, "comerciante": comerciante, "final": final}

func restaurar(datos: Dictionary) -> void:
	articulos.clear()
	vendidos.clear()
	armas.clear()
	for ranura: Variant in datos.get("articulos", {}):
		articulos[StringName(ranura)] = StringName(datos["articulos"][ranura])
	for ranura: Variant in datos.get("vendidos", []):
		vendidos.append(StringName(ranura))
	for ranura: Variant in datos.get("armas", {}):
		armas[StringName(ranura)] = (datos["armas"][ranura] as Dictionary).duplicate(true)
	resurtidos = int(datos.get("resurtidos", 0))
	comerciante = bool(datos.get("comerciante", false))
	final = bool(datos.get("final", false))

func _ranura_exploit(indice: int) -> StringName:
	return &"exploit" if indice == 0 else StringName("exploit_%d" % (indice + 1))


## Categoría de una ranura: curar, exploit, artefacto, arma, llave, consumible, reforjar, mejorar, resurtir o vender.
func categoria(ranura: StringName) -> StringName:
	var texto: String = String(ranura)
	if texto.begins_with("exploit"):
		return &"exploit"
	if texto.begins_with("arma"):
		return &"arma"
	if texto.begins_with("vender_"):
		return &"vender"
	return ranura


## Categoría de la rejilla de la tienda (DatosTienda.CATEGORIAS).
func grupo(ranura: StringName) -> StringName:
	match categoria(ranura):
		&"curar": return &"cat_cura"
		&"exploit": return &"cat_exploits"
		&"arma": return &"cat_armas"
		&"artefacto", &"llave", &"consumible", &"vender": return &"cat_objetos"
	return &"cat_taller"


func es_servicio(ranura: StringName) -> bool:
	return categoria(ranura) in SERVICIOS


## Rareza siguiente del arma equipada (o &"" si ya no se puede subir aquí).
func siguiente_rareza() -> StringName:
	var orden: int = DatosRarezasArma.orden(StringName(Juego.partida.get("arma_rareza", "comun")))
	if orden + 1 >= DatosRarezasArma.ORDEN.size():
		return &""
	var siguiente: StringName = DatosRarezasArma.ORDEN[orden + 1]
	if siguiente == DatosRarezasArma.LEGENDARIA and not (comerciante and final):
		return &""
	return siguiente


func precio(ranura: StringName) -> int:
	var tipo: StringName = categoria(ranura)
	var base: int = DatosZonas.PRECIOS.get(tipo, 0)
	match tipo:
		&"exploit":
			if articulos.has(ranura):
				base = DatosZonas.PRECIOS_RAREZA[DatosExploits.CATALOGO[articulos[ranura]]["rareza"]]
		&"arma":
			var arma: Dictionary = armas.get(ranura, {})
			base = DatosTienda.COMERCIANTE_LEGENDARIA_PRECIO if ranura == &"arma_legendaria" else int(DatosRarezasArma.RAREZAS.get(StringName(arma.get("rareza", "comun")), {}).get("precio", 0))
		&"llave":
			base = DatosTienda.LLAVE
		&"consumible":
			base = DatosConsumibles.precio(articulos.get(ranura, &""))
		&"reforjar":
			base = DatosTienda.REFORJAR + DatosTienda.REFORJAR_SUBIDA * int(Juego.partida.get("reforjas", 0))
		&"mejorar":
			base = int(DatosTienda.MEJORAR.get(siguiente_rareza(), 0))
		&"resurtir":
			var gratis: bool = DatosMeta.bono(&"utilidad_retirada") > 0.0
			if gratis and resurtidos == 0:
				return 0
			base = DatosTienda.RESURTIR + DatosTienda.RESURTIR_SUBIDA * (resurtidos - int(gratis))
		&"vender":
			return -DatosTienda.COMERCIANTE_COMPRA_ARTEFACTO
	base = roundi(base * Modificadores.factor_precios())
	return roundi(base * (1.0 - DatosArtefactos.DESCUENTO)) if DatosArtefactos.tiene(&"llave_maestra") else base

func disponible(ranura: StringName, jugador: Jugador) -> bool:
	var tipo: StringName = categoria(ranura)
	if tipo == &"vender":
		return comerciante and DatosArtefactos.tiene(StringName(String(ranura).trim_prefix("vender_")))
	if not articulos.has(ranura) or ranura in vendidos or Juego.partida["bits"] < precio(ranura):
		return false
	match tipo:
		&"curar": return jugador.salud.vida < jugador.salud.maxima()
		&"artefacto": return not DatosArtefactos.tiene(articulos[ranura])
		&"arma": return armas.has(ranura)
		&"llave": return Exploracion.cupo_llaves() > 0
		&"consumible": return Consumibles.cabe(articulos[ranura])
		&"reforjar": return DatosRarezasArma.modulos_de(StringName(Juego.partida.get("arma_rareza", "comun"))) > 0
		&"mejorar": return siguiente_rareza() != &""
		&"resurtir": return not comerciante
	return jugador.gestor.nivel(articulos[ranura]) < DatosExploits.MAXIMO


## Ranuras de venta de artefactos al comerciante (una por artefacto que se tiene).
func ventas() -> Array[StringName]:
	var lista: Array[StringName] = []
	if not comerciante:
		return lista
	for id: Variant in Juego.partida.get("artefactos", []):
		lista.append(StringName("vender_" + String(id)))
	return lista


## V2-3: vuelve a sacar exploits, artefacto, armas y consumible (lo vendido se repone; curar y servicios siguen).
func resurtir(gestor: GestorExploits, rng: RandomNumberGenerator) -> void:
	var curar_vendido: bool = &"curar" in vendidos
	resurtidos += 1
	var veces: int = resurtidos
	preparar(gestor, rng, rng)
	resurtidos = veces
	if curar_vendido:
		vendidos.append(&"curar")
