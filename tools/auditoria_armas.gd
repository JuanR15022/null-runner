extends SceneTree

## Desde un APPDATA aislado: Godot --headless --path . --fixed-fps 60 -s tools/auditoria_armas.gd
const RUTA: String = "res://docs/tareas/v2-5/rareza-tabla.md"

var _banco: GDScript
var _descripciones: GDScript


func _initialize() -> void:
	call_deferred("_generar")


func _generar() -> void:
	# Los autoloads están disponibles después del arranque, como en el corredor de pruebas.
	_banco = load("res://tools/medicion_armas.gd") as GDScript
	_descripciones = load("res://src/ui/descripciones.gd") as GDScript
	if not _banco.can_instantiate() or not _descripciones.can_instantiate():
		quit(1)
		return
	TranslationServer.set_locale("es")
	var archivo: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
	if archivo == null:
		printerr("No se pudo escribir ", RUTA)
		quit(1)
		return
	archivo.store_line("""# Auditoría de armas por rareza

Generada con `tools/auditoria_armas.gd`. Se simula fuego continuo a 60 Hz desde frío contra un Escáner inmóvil de frente, sin armadura, exploits, artefactos, críticos aleatorios, dash ni bajas. Se usa la clase propia o Geómetra para el botín sin afinidad. Se conserva la pasiva que necesita el ataque, incluida Asentada del mortero quieto. Los disparos de los procesos se excluyen de la consola. El banco fija la posición y conserva los relojes, proyectiles, estados y daño del juego.

«Base/golpe» es el daño normal del dato multiplicado por rareza antes de pasivas y firmware. En el láser se divide el DPS inicial por la cadencia de pulsos. «Ráfaga» suma el daño recibido en 1,5 s, incluido el vuelo. «DPS 10 s» es el daño recibido antes de terminar los 10 s dividido por 10. «Ciclos/s» es la activación real del ataque en esa ventana (disparos completados para el riel) y «golpes» cuenta los eventos que procesó el blanco, incluidos los de estado y firmware. Las cifras incluyen los perdigones, ondas, combos, retornos e invocaciones que alcanzan a ese blanco. La cadencia nominal está arriba de cada tabla, con su enfriamiento y los relojes adicionales. La comparación de rareza usa las filas «solo rareza». Los demás renglones enumeran las tiradas legales, sin duplicar el orden de módulos épicos.

Un único blanco inmortal no activa los efectos de baja ni mide la ventaja de apuntar a varios blancos, a la espalda o a través de escudos. El catálogo al final indica cómo se activan y sus magnitudes.
""")
	var bases: Array[StringName] = DatosArmasBotin.todas()
	var total: int = 0
	for familia: StringName in DatosArmasBotin.TIPOS:
		archivo.store_line("## " + String(familia) + "\n")
		for base: StringName in bases:
			if DatosArmasBotin.tipo_de(base) != familia:
				continue
			var fichas: Array[Dictionary] = _fichas(base)
			var medidas: Array[Dictionary] = await _banco.medir(self, fichas)
			_escribir_arma(archivo, base, fichas, medidas)
			total += fichas.size()
			print("Auditoría | ", base, " | ", fichas.size(), " filas | DPS sin módulos ",
				"%.2f / %.2f / %.2f / %.2f" % [medidas[0]["dps"], medidas[1]["dps"], medidas[2]["dps"], medidas[3]["dps"]])
	_catalogo(archivo)
	archivo.close()
	print("Auditoría | ", bases.size(), " armas | ", total, " filas | ", RUTA)
	quit(0)


func _fichas(base: StringName) -> Array[Dictionary]:
	var fichas: Array[Dictionary] = []
	for rareza: StringName in DatosRarezasArma.ORDEN:
		fichas.append(_banco.ficha(base, rareza))
	var modulos: Array[StringName] = DatosRarezasArma.MODULOS
	for i: int in range(modulos.size()):
		var modulo: StringName = modulos[i]
		fichas.append(_banco.ficha(base, DatosRarezasArma.RARA, [modulo]))
		for j: int in range(i + 1, modulos.size()):
			fichas.append(_banco.ficha(base, DatosRarezasArma.EPICA, [modulo, modulos[j]]))
		for legendario: StringName in DatosRarezasArma.legendarios_para(base):
			fichas.append(_banco.ficha(base, DatosRarezasArma.LEGENDARIA, [modulo], legendario))
	return fichas


func _escribir_arma(archivo: FileAccess, base: StringName, fichas: Array[Dictionary], medidas: Array[Dictionary]) -> void:
	var datos: Dictionary = DatosArmasBotin.fila(base)
	var cadencia: float = float(datos["cadencia"])
	archivo.store_line("### %s\n" % base)
	archivo.store_line("Papel `%s`. Blanco a %.1f px. Cadencia nominal %.2f activaciones/s, enfriamiento %.3f s. %s\n" %
		[DatosComparabilidadArmas.PAPELES.get(base, &"sin_clasificar"), _banco.distancia(base), cadencia, 1.0 / cadencia, _utilidad(base)])
	archivo.store_line("| Rareza | Firmware | Base/golpe | Ráfaga 1,5 s | DPS 10 s | Ciclos/s | Golpes |")
	archivo.store_line("|---|---|---:|---:|---:|---:|---:|")
	for i: int in range(fichas.size()):
		var ficha: Dictionary = fichas[i]
		var medida: Dictionary = medidas[i]
		var rareza: StringName = StringName(ficha["rareza"])
		var mejoras: PackedStringArray = PackedStringArray(ficha["modulos"])
		if ficha["legendario"] != "":
			mejoras.append(ficha["legendario"])
		archivo.store_line("| %s | %s | %.2f | %.2f | %.2f | %.2f | %d |" % [
			rareza, "solo rareza" if mejoras.is_empty() else " + ".join(mejoras), _banco.dano_base(base, rareza),
			medida["rafaga"], medida["dps"], int(medida["disparos"]) / _banco.SEGUNDOS, medida["impactos"]])
	archivo.store_line("")
	archivo.flush()


func _utilidad(base: StringName) -> String:
	var datos: Dictionary = DatosArmasBotin.fila(base)
	var cuerpo: String = "Alcance %.0f px, arco %.0f°." % [datos["alcance"], datos["arco"]]
	var alcance_bala: float = DatosClases.BALA_VELOCIDAD * DatosCombate.PROYECTIL_DURACION
	match base:
		&"hacha":
			return cuerpo
		&"martillo":
			return cuerpo + " Onda de %.0f px al %.0f %% y aturdimiento de %.2f s." % [
				DatosArmas.MARTILLO_ONDA_RADIO, DatosArmas.MARTILLO_ONDA_FACTOR * 100, DatosArmas.MARTILLO_ATURDIDO]
		&"guanteletes":
			return cuerpo + " Cada %d golpes pega ×%.2f y empuja ×%.2f." % [
				DatosArmas.GUANTES_CUARTO, DatosArmas.GUANTES_FACTOR, DatosArmas.GUANTES_EMPUJE]
		&"bujia":
			return cuerpo + " Daño +%.0f %% al correr a más de %.0f px/s. Jitter puede mejorar el golpe tras dash." % [
				DatosPersonajes.BUJIA_BONO * 100, DatosPersonajes.BUJIA_CARRERA]
		&"dagas":
			return cuerpo + " Combo de %d golpes, %.3f s entre cortes, con condición de espalda." % [
				DatosClases.DAGAS_GOLPES, DatosClases.DAGAS_INTERVALO]
		&"latigo":
			return cuerpo + " Aplica Corrupto durante %.2f s." % DatosArmas.LATIGO_CORRUPTO
		&"pistola", &"revolver", &"consola", &"baliza":
			var bala: String = "Alcance nominal de bala %.0f px. Perforación y rebote por exploit." % alcance_bala
			if base == &"consola":
				return bala + " Marca para procesos durante %.2f s." % DatosPersonajes.MARCA_DURACION
			if base == &"baliza":
				return bala + " Hasta %d balizas de %.1f s a %.0f px, enlazadas hasta %.0f px, con daño cada %.2f s." % [
					DatosPersonajes.BALIZA_MAXIMO, DatosPersonajes.BALIZA_VIDA, DatosPersonajes.BALIZA_DISTANCIA,
					DatosPersonajes.BALIZA_ENLACE_LARGO, DatosPersonajes.BALIZA_TICK]
			if base == &"revolver":
				return bala + " Overflow tiene daño crítico adicional por Riesgo."
			return bala
		&"escopeta":
			return "%d perdigones en %.0f°, alcance nominal %.0f px y retroceso %.0f px/s." % [
				DatosArmas.ESCOPETA_PERDIGONES, DatosArmas.ESCOPETA_ABANICO, DatosArmasBotin.alcance(base),
				DatosArmasBotin.SENSACION[&"escopeta"]["retroceso"]]
		&"laser":
			return "Haz de %.0f px, rampa de %.2f s hasta %.2f DPS sin rareza. Perforación y rebote por exploit." % [
				DatosArmas.LASER_ALCANCE, DatosArmas.LASER_RAMPA, DatosArmas.LASER_DANO_MAXIMO]
		&"modem":
			return "Cono de %.0f px y %.0f°, hasta %d blancos; cada %d ondas aturde %.2f s." % [
				DatosPersonajes.MODEM_ALCANCE, DatosPersonajes.MODEM_ARCO, DatosPersonajes.MODEM_BLANCOS,
				DatosPersonajes.MODEM_CADA, DatosPersonajes.MODEM_ATURDIDO]
		&"cuchillas":
			return "Ida de %.0f px; atraviesa y puede golpear al volver." % DatosArmas.CUCHILLA_DISTANCIA
		&"diapason":
			return "Viaja hasta %.0f px, rebota %d veces en paredes y hace un anillo de %.0f px al %.0f %%." % [
				DatosPersonajes.DIAPASON_VELOCIDAD * DatosPersonajes.DIAPASON_DURACION, DatosPersonajes.DIAPASON_REBOTES,
				DatosPersonajes.DIAPASON_ANILLO_RADIO, DatosPersonajes.DIAPASON_ANILLO_FACTOR * 100]
		&"enjambre":
			return cuerpo + " Escala con procesos activos y reemplaza sus disparos por la sierra."
		&"lanzadrones":
			return "Pulso de %.0f px a %.0f px; hasta %d drones de %.1f s, blancos a %.0f px y un tiro cada %.2f s por dron." % [
				DatosArmasBotin.DRON_PULSO_RADIO, DatosArmasBotin.DRON_DISTANCIA, DatosArmasBotin.DRON_MAXIMO,
				DatosArmasBotin.DRON_DURACION, DatosArmasBotin.DRON_RADIO, DatosArmasBotin.DRON_INTERVALO]
		&"mortero":
			return "Obús en arco de %.0f px, radio %.0f px y +%.0f %% por Asentada." % [
				DatosPersonajes.MORTERO_ALCANCE, DatosPersonajes.MORTERO_RADIO, DatosPersonajes.ASENTADA_DANO * 100]
		&"lanzagranadas":
			return "Granada de %.0f px, radio %.0f px; estalla por proximidad o al llegar." % [
				DatosArmasBotin.GRANADA_DISTANCIA, DatosArmasBotin.GRANADA_RADIO]
		&"riel":
			return "Haz perforante de %.0f px y carga de %.2f s; soltar pronto reduce daño hasta %.0f %%." % [
				DatosArmasBotin.RIEL_ALCANCE, DatosArmasBotin.RIEL_CARGA, DatosArmasBotin.RIEL_MINIMO * 100]
	return ""


func _catalogo(archivo: FileAccess) -> void:
	archivo.store_line("## Utilidad del firmware\n")
	for modulo: StringName in DatosRarezasArma.MODULOS:
		archivo.store_line("- **%s** — %s" % [modulo, _descripciones.texto("DESC_MOD_" + String(modulo).to_upper())])
	for legendario: StringName in DatosRarezasArma.LEGENDARIOS:
		archivo.store_line("- **%s** — %s" % [legendario, _descripciones.texto("DESC_LEG_" + String(legendario).to_upper())])
