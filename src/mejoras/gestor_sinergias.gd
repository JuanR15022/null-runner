class_name GestorSinergias
extends RefCounted

var activas: Array[StringName] = []

func actualizar(etiquetas: Dictionary, anunciar: bool = true) -> void:
	var anteriores: Array[StringName] = activas.duplicate()
	activas.clear()
	for id: StringName in DatosSinergias.COMBOS:
		var par: Array = DatosSinergias.COMBOS[id]
		if etiquetas.has(par[0]) and etiquetas.has(par[1]):
			activas.append(id)
			if anunciar and not anteriores.has(id):
				var historial: Array = Juego.partida.get_or_add("sinergias_activadas", [])
				if not id in historial:
					historial.append(id)
				Eventos.publicar_sinergia_activada(id)

func tiene(id: StringName) -> bool:
	return id in activas

func potencial(etiquetas: Dictionary, nuevas: Array) -> int:
	var puntos: int = 0
	for par: Array in DatosSinergias.COMBOS.values():
		if etiquetas.has(par[0]) and etiquetas.has(par[1]):
			continue
		var lados: int = int(etiquetas.has(par[0]) or par[0] in nuevas) + int(etiquetas.has(par[1]) or par[1] in nuevas)
		puntos += DatosPrototipo.BOT_BONO_SINERGIA if lados == 2 else int(lados == 1 and (par[0] in nuevas or par[1] in nuevas))
	return puntos
