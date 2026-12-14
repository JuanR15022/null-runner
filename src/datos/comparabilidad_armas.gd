class_name DatosComparabilidadArmas
extends RefCounted

## V2.5 · Regla de rareza (bloque 8): la usan tests/test_regla_rareza.gd y tools/auditoria_armas.gd.
##
## Criterio de «armas comparables»: dos bases se comparan si comparten la familia de DatosArmasBotin.tipo_de y el PAPEL
## declarado aquí (cómo entregan el daño: ritmo, alcance y utilidad principal). El papel se declara a mano al añadir un
## arma, sin deducirlo de su DPS; un arma sin papel hace fallar tests/test_regla_rareza.gd. Un arma siempre es comparable
## consigo misma. Entre comparables, a rareza menor nunca más daño base por golpe ni más DPS sostenido (10 s, un blanco).
##
## Por qué el revólver no comparte papel con la pistola: dispara a 2,6/s (la pistola a 5,0/s) con 15 de daño por bala y
## vive de los críticos de Overflow (Riesgo). Comparar daño por golpe entre un arma lenta de golpe pesado y una rápida no
## dice cuál es mejor; meterlos en el mismo papel obligaba a rehacer el revólver (bajar su golpe por debajo de 11,8 y
## subir su cadencia) y a cambiar el balance de Overflow. Mortero y lanzagranadas sí comparten papel (los dos ponen
## 40 de daño en área a distancia, a 0,9/s y 1,1/s) y la prueba los compara.
const PAPELES: Dictionary[StringName, StringName] = {
	&"hacha": &"barrido_frontal",
	&"martillo": &"interrupcion_en_area",
	&"guanteletes": &"presion_de_contacto",
	&"bujia": &"entrada_en_carrera",
	&"dagas": &"combo_de_flanco",
	&"latigo": &"barrido_con_corrupcion",
	&"pistola": &"fuego_directo",
	&"revolver": &"disparo_pesado",
	&"consola": &"marcado_para_procesos",
	&"baliza": &"control_con_enlaces",
	&"escopeta": &"rafaga_de_proximidad",
	&"laser": &"haz_sostenido",
	&"modem": &"cono_de_interrupcion",
	&"cuchillas": &"barrido_de_ida_y_vuelta",
	&"diapason": &"rebotes_con_area",
	&"enjambre": &"sierra_de_procesos",
	&"lanzadrones": &"fuego_autonomo",
	&"mortero": &"explosion_a_distancia",
	&"lanzagranadas": &"explosion_a_distancia",
	&"riel": &"linea_de_carga_perforante",
}

## Firmware: un módulo (en rara) o un efecto legendario (en legendaria) nunca baja el DPS sostenido de frente por debajo
## del de la misma arma y rareza sin firmware (y por tanto tampoco por debajo de la común). Margen por redondeo de la
## simulación (DPS).
const MARGEN_DPS: float = 0.05
## Ventana (s) de la prueba de firmware: cabe el cuarto ataque (eco) y el sexto (carga) del arma más lenta (0,9/s).
const VENTANA_FIRMWARE: float = 7.0

## Excepciones declaradas: {"base", "rareza", "firmware" (módulo o legendario), "dps": Vector2(sin firmware, con
## firmware) medido en VENTANA_FIRMWARE, "motivo": la compensación con números}. La prueba exige que el déficit medido
## coincida con el declarado (redondeo a centésimas) y que la excepción siga haciendo falta. Hoy no hay ninguna: los tres
## casos que salieron en la auditoría (guanteletes y baliza con fork fantasma, martillo con centinela) eran fallos de
## código y se corrigieron (docs/tareas/v2-5/rareza.md).
const EXCEPCIONES: Array[Dictionary] = []


static func comparables(a: StringName, b: StringName) -> bool:
	return PAPELES.has(a) and PAPELES.has(b) and PAPELES[a] == PAPELES[b] and DatosArmasBotin.tipo_de(a) == DatosArmasBotin.tipo_de(b)


static func excepcion(base: StringName, rareza: StringName, firmware: StringName) -> Dictionary:
	for fila: Dictionary in EXCEPCIONES:
		if fila["base"] == base and fila["rareza"] == rareza and fila["firmware"] == firmware:
			return fila
	return {}
