extends RefCounted

func test_catalogo_precios_descuento_y_topes(arbol: SceneTree) -> String:
	Juego.iniciar_partida(&"rompehielos", 832)
	Juego.partida["sala"] = 3
	Juego.partida["vida"] = 30.0
	Juego.partida["bits"] = 100
	Juego.partida["meta_nodos"] = {"utilidad_tienda_extra": 1, "defensa_curacion_tienda": 1}
	Juego.partida["artefactos"] = ["llave_maestra"]
	var flujo: Partida = Partida.new()
	flujo.persistir = false
	arbol.root.add_child(flujo)
	flujo.continuar(Juego.partida)
	flujo._al_limpiar(true, {})
	var precios: Array[int] = [flujo.tienda.precio(&"curar"), flujo.tienda.precio(&"exploit"), flujo.tienda.precio(&"artefacto")]
	var correcto: bool = precios == [8, roundi(DatosZonas.PRECIOS_RAREZA[DatosExploits.CATALOGO[flujo.tienda.articulos[&"exploit"]]["rareza"]] * 0.7), 17] and _ranuras_esperadas(flujo.tienda)
	var vendidos: Dictionary = {}
	for id: StringName in flujo.tienda.articulos:
		# Las armas comparten producto (&"arma"; cada una va en `armas`).
		if flujo.tienda.categoria(id) == &"arma":
			continue
		var producto: StringName = flujo.tienda.articulos[id]
		correcto = correcto and not vendidos.has(producto) and producto != &"llave_maestra"
		vendidos[producto] = true
	var exploit: StringName = flujo.tienda.articulos[&"exploit"]
	Juego.partida["exploits"][exploit] = 3
	correcto = correcto and not flujo.comprar(&"exploit") and Juego.partida["bits"] == 100
	correcto = correcto and flujo.comprar(&"curar") and flujo.sala.jugador.salud.vida == 84.0
	var saldo: int = Juego.partida["bits"] - flujo.tienda.precio(&"exploit_2")
	correcto = correcto and not flujo.comprar(&"curar") and flujo.comprar(&"exploit_2") and Juego.partida["bits"] == saldo
	flujo.free()
	return "" if correcto else "Surtido, nivel máximo, descuentos o curación de tienda"


## Las 5 de siempre (curar, 3 exploits con el nodo de tienda extra y artefacto) y las de la V2-3: 2 armas, llave,
## consumible y los servicios reforjar, mejorar y re-surtir.
func _ranuras_esperadas(tienda: Tienda) -> bool:
	for ranura: StringName in [&"curar", &"exploit", &"exploit_2", &"exploit_3", &"artefacto", &"arma", &"arma_2", &"llave", &"consumible", &"reforjar", &"mejorar", &"resurtir"]:
		if not tienda.articulos.has(ranura):
			return false
	return tienda.articulos.size() == 12 and tienda.armas.size() == 2
