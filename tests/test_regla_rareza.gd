extends RefCounted

## V2.5 · Bloque 8: regla de rareza. Entre armas comparables (src/datos/comparabilidad_armas.gd) una de rareza menor no
## supera ni el daño base ni el DPS sostenido de una de rareza mayor, y ningún firmware (módulo o legendario) baja el DPS
## de frente de su arma por debajo del de la misma arma sin firmware, salvo excepción declarada en datos.

const BANCO: GDScript = preload("res://tools/medicion_armas.gd")
const ESCENARIO: GDScript = preload("res://tests/escenario_armas.gd")


func test_catalogo_clasificado(_arbol: SceneTree) -> String:
	var bases: Array[StringName] = DatosArmasBotin.todas()
	for base: StringName in bases:
		var papel: StringName = DatosComparabilidadArmas.PAPELES.get(base, &"")
		if papel == &"" or not DatosArmasBotin.tipo_de(base) in DatosArmasBotin.TIPOS:
			return "%s debe declarar familia y papel en comparabilidad_armas.gd" % base
	for base: StringName in DatosComparabilidadArmas.PAPELES:
		if not base in bases:
			return "%s está clasificada pero ya no existe" % base
	for fila: Dictionary in DatosComparabilidadArmas.EXCEPCIONES:
		for clave: String in ["base", "rareza", "firmware", "dps", "motivo"]:
			if not fila.has(clave):
				return "Excepción sin %s: %s" % [clave, str(fila)]
	return ""


func test_dano_base_y_dps_suben_con_la_rareza(arbol: SceneTree) -> String:
	var fichas: Array[Dictionary] = []
	for base: StringName in DatosArmasBotin.todas():
		for rareza: StringName in DatosRarezasArma.ORDEN:
			fichas.append(BANCO.ficha(base, rareza))
	var medidas: Array[Dictionary] = await BANCO.medir(arbol, fichas)
	var fallos: PackedStringArray = []
	for i: int in range(fichas.size()):
		var baja: Dictionary = fichas[i]
		var base_baja: StringName = StringName(baja["base"])
		var rareza_baja: StringName = StringName(baja["rareza"])
		var dps_bajo: float = medidas[i]["dps"]
		if dps_bajo <= 0.0:
			fallos.append("%s/%s no alcanzó al blanco" % [base_baja, rareza_baja])
		for j: int in range(fichas.size()):
			var alta: Dictionary = fichas[j]
			var base_alta: StringName = StringName(alta["base"])
			var rareza_alta: StringName = StringName(alta["rareza"])
			if DatosRarezasArma.orden(rareza_baja) >= DatosRarezasArma.orden(rareza_alta) or not DatosComparabilidadArmas.comparables(base_baja, base_alta):
				continue
			var dano_bajo: float = BANCO.dano_base(base_baja, rareza_baja)
			var dano_alto: float = BANCO.dano_base(base_alta, rareza_alta)
			var dps_alto: float = medidas[j]["dps"]
			if _supera(dano_bajo, dano_alto) or _supera(dps_bajo, dps_alto):
				fallos.append("%s/%s > %s/%s (daño %.3f/%.3f, DPS %.3f/%.3f)" % [
					base_baja, rareza_baja, base_alta, rareza_alta, dano_bajo, dano_alto, dps_bajo, dps_alto])
	return "\n".join(fallos)


func _supera(a: float, b: float) -> bool:
	return a > b and not is_equal_approx(a, b)


## Cada módulo en rara y cada legendario compatible en legendaria, contra la misma arma y rareza sin firmware.
func test_firmware_no_baja_el_dps(arbol: SceneTree) -> String:
	var fichas: Array[Dictionary] = []
	for base: StringName in DatosArmasBotin.todas():
		fichas.append(BANCO.ficha(base, DatosRarezasArma.RARA))
		fichas.append(BANCO.ficha(base, DatosRarezasArma.LEGENDARIA))
		for modulo: StringName in DatosRarezasArma.MODULOS:
			fichas.append(BANCO.ficha(base, DatosRarezasArma.RARA, [String(modulo)]))
		for legendario: StringName in DatosRarezasArma.legendarios_para(base):
			fichas.append(BANCO.ficha(base, DatosRarezasArma.LEGENDARIA, [], legendario))
	var medidas: Array[Dictionary] = await BANCO.medir(arbol, fichas, false, DatosComparabilidadArmas.VENTANA_FIRMWARE)
	var referencia: Dictionary = {}
	for i: int in range(fichas.size()):
		var ficha: Dictionary = fichas[i]
		if ficha["modulos"].is_empty() and ficha["legendario"] == "":
			referencia[ficha["base"] + "/" + ficha["rareza"]] = float(medidas[i]["dps"])
	var fallos: PackedStringArray = []
	var vistas: Array[Dictionary] = []
	for i: int in range(fichas.size()):
		var ficha: Dictionary = fichas[i]
		var firmware: String = ficha["legendario"] if ficha["legendario"] != "" else ("" if ficha["modulos"].is_empty() else str(ficha["modulos"][0]))
		if firmware == "":
			continue
		var base: StringName = StringName(ficha["base"])
		var rareza: StringName = StringName(ficha["rareza"])
		var sin: float = referencia[ficha["base"] + "/" + ficha["rareza"]]
		var con: float = medidas[i]["dps"]
		var fila: Dictionary = DatosComparabilidadArmas.excepcion(base, rareza, StringName(firmware))
		if not fila.is_empty():
			vistas.append(fila)
		if con + DatosComparabilidadArmas.MARGEN_DPS >= sin:
			if not fila.is_empty():
				fallos.append("Excepción sobrante: %s/%s · %s ya no baja el DPS (%.2f → %.2f)" % [base, rareza, firmware, sin, con])
			continue
		if fila.is_empty():
			fallos.append("%s/%s · %s baja el DPS de frente: %.2f → %.2f" % [base, rareza, firmware, sin, con])
			continue
		if not Vector2(sin, con).snapped(Vector2(0.01, 0.01)).is_equal_approx(fila["dps"]):
			fallos.append("Excepción %s/%s · %s declara %s y se mide (%.2f, %.2f)" % [base, rareza, firmware, str(fila["dps"]), sin, con])
	for fila: Dictionary in DatosComparabilidadArmas.EXCEPCIONES:
		if not fila in vistas:
			fallos.append("Excepción que no corresponde a ninguna tirada medida: %s" % str(fila))
	return "\n".join(fallos)


## Caso concreto 1: la onda del martillo con Centinela dejaba de dar al blanco que tenía justo detrás de su centro.
func test_martillo_con_centinela_conserva_la_onda(arbol: SceneTree) -> String:
	var golpes: Array[int] = []
	for modulos: Array in [[], ["centinela"]]:
		var escena: Node2D = ESCENARIO.new()
		escena.iniciar(arbol, &"martillo")
		var jugador: Jugador = escena.jugador
		jugador.cambiar_arma({"base": "martillo", "rareza": "rara", "modulos": modulos, "legendario": ""})
		var blanco: Enemigo = escena.blanco(Vector2(18.0, 0.0), 1.0e9)
		for _i: int in range(60):
			await arbol.physics_frame
			jugador.firmware.avanzar(1.0 / 60.0)
		jugador.atacar_una_vez()
		golpes.append(blanco.salud.golpes_aplicados)
		escena.free()
	if golpes[1] != golpes[0]:
		return "Martillo raro: %d golpes por ataque sin módulo y %d con Centinela (tajo + onda = 2)" % golpes
	return ""


## Casos concretos 2 y 3: el ataque del fork fantasma no avanza la serie de los guanteletes ni planta balizas.
func test_fork_fantasma_no_quita_dano_de_frente(arbol: SceneTree) -> String:
	var fallos: PackedStringArray = []
	for base: StringName in [&"guanteletes", &"baliza"]:
		var fichas: Array[Dictionary] = [BANCO.ficha(base, DatosRarezasArma.COMUN),
			BANCO.ficha(base, DatosRarezasArma.LEGENDARIA, [], &"fork_fantasma")]
		var medidas: Array[Dictionary] = await BANCO.medir(arbol, fichas)
		print("Fork fantasma | %s común %.2f DPS, legendario %.2f DPS" % [base, medidas[0]["dps"], medidas[1]["dps"]])
		if float(medidas[1]["dps"]) < float(medidas[0]["dps"]):
			fallos.append("%s legendario con fork fantasma %.2f DPS < común %.2f" % [base, medidas[1]["dps"], medidas[0]["dps"]])
	return "\n".join(fallos)
