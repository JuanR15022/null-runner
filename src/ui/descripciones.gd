class_name Descripciones
extends RefCounted

## Fase 8R (revisión 8Q, P3-8): ninguna descripción visible lleva un número escrito. Las filas de `i18n/textos.csv` de
## armas, habilidades, exploits (3 niveles), sinergias, artefactos, contratos, pactos, desafíos y eventos llevan
## marcadores (`{dano}`, `{pct}`, `{s}`…) y aquí se rellenan con los valores de `src/datos`. Los daños de exploits y
## sinergias se ven para la clase de la partida (son múltiplos de su arma de base: `DatosArmas.dano_relativo`).
## Uso: `Descripciones.texto("DESC_DRON_2")`; una clave sin marcadores sale igual que `tr()`.


## Texto traducido de `clave` con sus marcadores rellenos.
static func texto(clave: String, clase: StringName = &"") -> String:
	return formatear(TranslationServer.translate(clave), valores(clave, clase))


## Sustituye cada `{nombre}` de la plantilla por su valor (los números con el separador decimal del idioma).
static func formatear(plantilla: String, datos: Dictionary) -> String:
	var resultado: String = plantilla
	for nombre: String in datos:
		var valor: Variant = datos[nombre]
		resultado = resultado.replace("{%s}" % nombre, numero(float(valor)) if valor is float or valor is int else str(valor))
	return resultado


## Número para leer: entero si lo es; si no, con hasta 2 decimales (coma en español, punto en inglés).
static func numero(valor: float) -> String:
	var redondo: float = snappedf(valor, 0.01)
	if is_equal_approx(redondo, roundf(redondo)):
		return str(roundi(redondo))
	var cifras: String = ("%.2f" % redondo).rstrip("0").rstrip(".")
	return cifras.replace(".", ",") if TranslationServer.get_locale().begins_with("es") else cifras


## Daño para mostrar: entero desde 10; por debajo, con un decimal.
static func _dano(valor: float) -> float:
	return float(roundi(valor)) if valor >= 10.0 else snappedf(valor, 0.1)


static func _pct(fraccion: float) -> float:
	return snappedf(fraccion * 100.0, 0.01)


## Valores de los marcadores de una clave (vacío si la clave no lleva números de datos).
static func valores(clave: String, clase: StringName = &"") -> Dictionary:
	if clase == &"" or not DatosClases.CLASES.has(clase):
		clase = DatosArmas.clase_en_curso()
	if clave.begins_with("DESC_MOD_") or clave.begins_with("DESC_LEG_") or clave.begins_with("DESC_CONS_"):
		return _firmware(clave, clase)
	if clave.begins_with("DESC_ARMA_"):
		return _arma(StringName(clave.trim_prefix("DESC_ARMA_").to_lower()))
	if clave.begins_with("DESC_HAB_"):
		return _habilidad(StringName(clave.trim_prefix("DESC_HAB_").to_lower()))
	if clave.begins_with("DESC_CONTRATO_"):
		return _contrato(StringName(clave.trim_prefix("DESC_CONTRATO_").to_lower()))
	if clave.begins_with("PACTO_ESTADO_"):
		return {"n": absi(roundi(DatosSecretos.DASH_MENOS))}
	if clave.begins_with("PACTO_"):
		return _pacto(StringName(clave.trim_prefix("PACTO_").to_lower()))
	if clave.begins_with("REGLA_"):
		return _regla()
	if clave.begins_with("EVT_"):
		return _evento(clave)
	if clave.begins_with("DESC_"):
		var resto: String = clave.trim_prefix("DESC_")
		var corte: int = resto.rfind("_")
		if corte > 0 and resto.substr(corte + 1).is_valid_int():
			var id: String = resto.substr(0, corte).trim_suffix("_CAC").to_lower()
			if DatosExploits.CATALOGO.has(id):
				return _exploit(StringName(id), resto.substr(corte + 1).to_int(), clase)
		var otro: StringName = StringName(resto.to_lower())
		if DatosSinergias.COMBOS.has(otro):
			return _sinergia(clase)
		if otro in DatosArtefactos.CATALOGO:
			return _artefacto()
	return {}


## V2-3: módulos y efectos legendarios del arma con rareza y consumibles (DatosRarezasArma, DatosConsumibles).
static func _firmware(clave: String, clase: StringName) -> Dictionary:
	match clave:
		"DESC_MOD_ECO": return {"cada": DatosRarezasArma.ECO_CADA, "s": DatosRarezasArma.ECO_RETARDO, "pct": _pct(DatosRarezasArma.ECO_FACTOR)}
		"DESC_MOD_FRAGMENTACION": return {"n": DatosRarezasArma.FRAGMENTOS, "pct": _pct(DatosRarezasArma.FRAGMENTO_FACTOR)}
		"DESC_MOD_SOBRETENSION": return {"pct": _pct(DatosRarezasArma.SOBRETENSION_PASO), "max": _pct(DatosRarezasArma.SOBRETENSION_MAXIMO), "s": DatosRarezasArma.SOBRETENSION_VENTANA}
		"DESC_MOD_IMAN": return {"px": DatosRarezasArma.IMAN_TIRON}
		"DESC_MOD_DESFASE": return {"n": DatosRarezasArma.DESFASE_ATAQUES, "pct": _pct(DatosRarezasArma.DESFASE_CADENCIA)}
		"DESC_MOD_CENTINELA": return {"s": DatosRarezasArma.CENTINELA_QUIETO, "pct": _pct(DatosRarezasArma.CENTINELA_DANO), "alcance": _pct(DatosRarezasArma.CENTINELA_ALCANCE)}
		"DESC_MOD_PARASITO": return {"n": DatosRarezasArma.PARASITO_GOLPES, "pct": _pct(DatosRarezasArma.PARASITO_CURA)}
		"DESC_MOD_CARGA": return {"n": DatosRarezasArma.CARGA_CADA, "factor": DatosRarezasArma.CARGA_FACTOR}
		"DESC_MOD_MINERO": return {"n": DatosRarezasArma.MINERO_BITS, "pct": _pct(DatosRarezasArma.MINERO_LLAVE)}
		"DESC_MOD_POLARIDAD": return {"s": DatosRarezasArma.POLARIDAD_PERIODO, "pct": _pct(DatosRarezasArma.POLARIDAD_PROB)}
		"DESC_LEG_SEGFAULT": return {"s": DatosRarezasArma.SEGFAULT_DURACION, "pct": _pct(DatosRarezasArma.SEGFAULT_FACTOR), "n": DatosRarezasArma.SEGFAULT_MAXIMO}
		"DESC_LEG_FORK_FANTASMA": return {"pct": _pct(DatosRarezasArma.FANTASMA_FACTOR)}
		"DESC_LEG_KERNEL_PANIC": return {"n": DatosRarezasArma.PANICO_BAJAS, "s": DatosRarezasArma.PANICO_CONGELA}
		"DESC_LEG_DESBORDAMIENTO": return {"n": DatosRarezasArma.DESBORDAMIENTO_SALTOS}
		"DESC_LEG_TTL": return {"s": DatosRarezasArma.TTL_RETARDO, "pct": _pct(DatosRarezasArma.TTL_FACTOR)}
		"DESC_CONS_PARCHE_RAPIDO": return {"pct": _pct(DatosConsumibles.PARCHE_CURA)}
		"DESC_CONS_BOMBA_LOGICA": return {"dano": _dano(DatosArmas.dano_relativo(DatosConsumibles.BOMBA_MULTIPLO, clase))}
		"DESC_CONS_CONGELAR_RELOJ": return {"s": DatosConsumibles.RELOJ_DURACION}
		"DESC_CONS_HUMO": return {"s": DatosConsumibles.HUMO_DURACION}
	return {}


static func _exploit(id: StringName, nivel: int, clase: StringName) -> Dictionary:
	var valor: float = DatosExploits.valor(id, nivel)
	var datos: Dictionary = {"n": valor, "pct": _pct(valor), "dano": _dano(DatosArmas.dano_relativo(valor, clase))}
	# Exploits de estadística (DatosExploits.EFECTOS: [suma, porcentaje] por nivel).
	for atributo: String in DatosExploits.EFECTOS.get(String(id), {}):
		var fila: Array = DatosExploits.EFECTOS[String(id)][atributo]
		datos[atributo] = float(fila[0]) * nivel
		datos[atributo + "_pct"] = _pct(float(fila[1] if float(fila[1]) != 0.0 else fila[0]) * nivel)
	match id:
		&"overclock": datos["pct"] = datos["cadencia_pct"]
		&"buffer_overflow": datos["pct"] = datos["dano_pct"]
		&"ram_extra": datos["n"] = datos["vida_max"]
		&"cache_veloz": datos["pct"] = datos["velocidad_pct"]
		&"blindaje": datos["pct"] = datos["armadura_pct"]
		&"ojo_critico": datos["pct"] = datos["critico_pct"]
		&"stack_smash": datos["pct"] = datos["critico_dano_pct"]
		&"sanguijuela":
			datos["pct"] = datos["robo_vida_pct"]
			datos["tope"] = _pct(DatosCombate.ROBO_TOPE)
		&"recolector":
			datos["radio"] = datos["alcance_recoger_pct"]
			datos["xp"] = datos["xp_pct"]
		&"minero": datos["pct"] = datos["bits_pct"]
		&"reloj": datos["pct"] = absf(datos["enfriamiento_pct"])
		&"suerte": datos["n"] = datos["suerte"]
		&"dash_extra": datos["recarga"] = _pct(1.0 - DatosExploits.DASH_RECARGA_FACTOR)
		&"estela_fuego": datos["s"] = DatosExploits.ESTELA_DURACION
		&"arco":
			datos["saltos"] = DatosExploits.ARCO_SALTOS
			datos["factor"] = _pct(DatosExploits.ARCO_FACTOR)
		&"tormenta": datos["dano"] = _dano(DatosArmas.dano_relativo(DatosExploits.RAYO_MULTIPLO, clase))
		&"dron":
			datos["dano"] = _dano(DatosArmas.dano_relativo(DatosInvocaciones.DRON_MULTIPLO, clase))
			datos["s"] = DatosInvocaciones.DRON_INTERVALO
		&"torreta":
			datos["dano"] = _dano(DatosArmas.dano_relativo(DatosInvocaciones.TORRETA_MULTIPLO, clase))
			datos["duracion"] = DatosInvocaciones.TORRETA_DURACION
			datos["cadencia"] = 1.0 / DatosInvocaciones.TORRETA_INTERVALO
		&"multihilo":
			datos["menos"] = _pct(-DatosExploits.MULTIHILO_DANO * nivel)
			datos["grados"] = DatosExploits.MULTIHILO_ARCO * nivel
		&"perforar": datos["pct"] = _pct(DatosExploits.PERFORAR_ALCANCE * nivel)
		&"rebote": datos["pct"] = _pct(DatosExploits.REBOTE_REFLEJO * nivel)
		&"permafrost": datos["factor"] = 1.0 + valor
		&"avalancha": datos["golpes"] = DatosExploits.AVALANCHA_GOLPES
		&"corazon_frio":
			datos["umbral"] = _pct(DatosExploits.CORAZON_UMBRAL)
			datos["robo"] = _pct(DatosExploits.CORAZON_ROBO)
			datos["tope"] = _pct(DatosCombate.ROBO_TOPE)
		&"ddos": datos["maximo"] = DatosExploits.DDOS_MAXIMO
		&"puerta_trasera": datos["base"] = DatosClases.DAGAS_ESPALDA_FACTOR
		&"trampa_osos": datos["minas"] = DatosExploits.TRAMPA_MINAS
		# V2-4
		&"blue_box": datos["s"] = DatosPersonajes.BLUE_BOX_ATURDIDO
		&"retroalimentacion": datos["pct"] = _pct(DatosPersonajes.RESONANCIA + valor)
		&"cancelacion": datos["pct"] = datos["armadura_pct"]
		# V2.2
		&"all_in": datos["umbral"] = _pct(DatosPersonajes.ALL_IN_UMBRAL)
	return datos


static func _sinergia(clase: StringName) -> Dictionary:
	return {"choque": _dano(DatosArmas.dano_relativo(DatosSinergias.CHOQUE_MULTIPLO, clase)), "fuga": DatosSinergias.FUGA_FACTOR,
		"red_s": DatosSinergias.RED_INTERVALO, "red": _dano(DatosArmas.dano_relativo(DatosSinergias.RED_MULTIPLO, clase)),
		"dia_cero": _pct(DatosSinergias.DIA_CERO_FACTOR - 1.0), "carrera": DatosSinergias.CARRERA_VENTANA,
		"disipador": _dano(DatosArmas.dano_relativo(DatosSinergias.DISIPADOR_MULTIPLO, clase)), "disipador_s": DatosSinergias.DISIPADOR_RECARGA}


static func _artefacto() -> Dictionary:
	return {"descuento": _pct(DatosArtefactos.DESCUENTO), "repeticion": _pct(DatosArtefactos.REPETICION),
		"velocidad": _pct(DatosArtefactos.VELOCIDAD), "dano": _pct(DatosArtefactos.DANO), "vida": _pct(1.0 - DatosArtefactos.VIDA),
		"recarga": DatosArtefactos.RECARGA, "cura": _pct(DatosArtefactos.COPIA_CURA), "bits": _pct(DatosArtefactos.BITS),
		"recibido": _pct(DatosArtefactos.DANO_RECIBIDO), "auto_s": DatosArtefactos.AUTO_INTERVALO, "auto": _pct(DatosArtefactos.AUTO_DANO),
		"opciones": DatosExploits.OPCIONES + 1}


static func _arma(id: StringName) -> Dictionary:
	if not DatosArmas.ARMAS.has(id):
		return {}
	var fila: Dictionary = DatosArmas.ARMAS[id]
	var datos: Dictionary = {"dano": float(fila["dano"]), "cadencia": float(fila["cadencia"]), "aturdido": DatosArmas.MARTILLO_ATURDIDO,
		"cuarto": DatosArmas.GUANTES_CUARTO, "factor": DatosArmas.GUANTES_FACTOR, "perdigones": DatosArmas.ESCOPETA_PERDIGONES,
		"abanico": DatosArmas.ESCOPETA_ABANICO, "maximo": DatosArmas.LASER_DANO_MAXIMO, "golpes": DatosClases.DAGAS_GOLPES,
		"espalda": DatosClases.DAGAS_ESPALDA_FACTOR}
	# V2-4: números de las armas de la Daemonista y el Phreaker.
	match id:
		&"consola":
			datos["s"] = DatosPersonajes.MARCA_DURACION
			datos["pct"] = _pct(DatosPersonajes.MARCA_FACTOR - 1.0)
		&"modem":
			datos["cada"] = DatosPersonajes.MODEM_CADA
			datos["aturdido"] = DatosPersonajes.MODEM_ATURDIDO
		&"diapason":
			datos["rebotes"] = DatosPersonajes.DIAPASON_REBOTES
			datos["pct"] = _pct(DatosPersonajes.DIAPASON_ANILLO_FACTOR)
		# V2.2: armas de los personajes nuevos.
		&"mortero":
			datos["radio"] = DatosPersonajes.MORTERO_RADIO
			datos["pct"] = _pct(DatosPersonajes.ASENTADA_DANO)
		&"bujia": datos["pct"] = _pct(DatosPersonajes.BUJIA_BONO)
		&"baliza":
			datos["n"] = DatosPersonajes.BALIZA_MAXIMO
			datos["s"] = DatosPersonajes.BALIZA_VIDA
			datos["enlace"] = _dano(DatosArmas.dano_relativo(DatosPersonajes.BALIZA_ENLACE_MULTIPLO, &"geometra"))
		&"revolver":
			datos["pct"] = _pct(DatosPersonajes.RIESGO_MAXIMO)
			datos["critico"] = _pct(DatosPersonajes.RIESGO_CRITICO_DANO)
	return datos


static func _habilidad(id: StringName) -> Dictionary:
	if not DatosArmas.HABILIDADES.has(id):
		return {}
	var datos: Dictionary = {"dano": _dano(DatosArmas.dano_habilidad(id))}
	match id:
		&"embestida":
			datos["distancia"] = DatosClases.EMBESTIDA_DISTANCIA
			datos["aturdido"] = DatosClases.EMBESTIDA_ATURDIDO
		&"muro_hielo": datos["s"] = DatosArmas.MURO_DURACION
		&"grito_guerra":
			datos["pct"] = _pct(DatosArmas.GRITO_ARMADURA)
			datos["s"] = DatosArmas.GRITO_DURACION
		&"fork": datos["n"] = DatosClases.FORK_CANTIDAD
		&"torreta_desplegable":
			datos["s"] = DatosArmas.TORRETA_DURACION
		&"camuflaje": datos["s"] = DatosClases.CAMUFLAJE_DURACION
		&"cadena_minas": datos["n"] = DatosArmas.CADENA_MINAS
		# V2-4
		&"cron": datos["n"] = DatosPersonajes.CRON_PROCESOS
		&"sudo_kill": datos["s"] = DatosPersonajes.SUDO_REGRESO
		&"tono_2600": datos["s"] = DatosPersonajes.TONO_ATURDIDO
		&"ruido_blanco": datos["s"] = DatosPersonajes.RUIDO_DURACION
		# V2.2
		&"bombardeo": datos["n"] = DatosPersonajes.BOMBARDEO_OBUSES
		&"cero_ms":
			datos["s"] = DatosPersonajes.CERO_DURACION
			datos["pct"] = _pct(1.0 - DatosPersonajes.CERO_BALAS)
		&"chmod":
			datos["s"] = DatosPersonajes.CHMOD_DURACION
			datos["cura"] = DatosPersonajes.CHMOD_CURA / DatosPersonajes.CHMOD_TICK
		&"doble_o_nada":
			datos["pct"] = _pct(DatosPersonajes.DOBLE_COSTE)
			datos["prob"] = _pct(DatosPersonajes.DOBLE_PROBABILIDAD)
			datos["gana"] = _pct(DatosPersonajes.DOBLE_GANA_DANO)
			datos["s"] = DatosPersonajes.DOBLE_DURACION
	return datos


static func _contrato(id: StringName) -> Dictionary:
	match id:
		&"veloces": return {"pct": _pct(DatosContratos.VELOCIDAD_ENEMIGOS - 1.0)}
		&"elites_dobles": return {"n": 1 + DatosContratos.ELITES_EXTRA}
		&"furia": return {"pct": _pct(DatosContratos.FURIA_UMBRAL)}
		&"reloj": return {"min": roundi(DatosContratos.RELOJ_LIMITE / 60.0)}
		&"inflacion": return {"pct": _pct(DatosContratos.INFLACION - 1.0)}
		&"fragil": return {"pct": _pct(-DatosContratos.FRAGIL_VIDA)}
	return {}


## Valores de los efectos de un pacto (poder y maldición, en DatosSecretos.PACTOS).
static func _pacto(id: StringName) -> Dictionary:
	if not DatosSecretos.PACTOS.has(id):
		return {}
	var datos: Dictionary = {"inflacion": DatosSecretos.INFLACION, "prisa": _pct(DatosSecretos.PRISA_VELOCIDAD),
		"fragil": _pct(DatosSecretos.FRAGIL_DANO_RECIBIDO), "dash": absi(roundi(DatosSecretos.DASH_MENOS))}
	for parte: String in ["poder", "maldicion"]:
		for efecto: Dictionary in DatosSecretos.PACTOS[id][parte]:
			match String(efecto.get("t", "")):
				"dano": datos["dano"] = _pct(float(efecto["f"]))
				"vida_max": datos["vida"] = _pct(absf(float(efecto["n"])))
				"bits": datos["bits"] = int(efecto["n"])
				"llaves": datos["llaves"] = int(efecto["n"])
				"nivel": datos["n"] = int(efecto["n"])
				"temporal": datos["salas"] = int(efecto["salas"])
	return datos


static func _regla() -> Dictionary:
	return {"impactos": DatosSecretos.SIN_DANO_IMPACTOS, "s": DatosSecretos.CONTRARRELOJ, "horda": DatosSecretos.HORDA_EXTRA,
		"horda_s": DatosSecretos.HORDA_TIEMPO, "oscuras": _pct(DatosSecretos.OSCURAS_DANO),
		"factor": snappedf(1.0 / DatosSecretos.SOLO_HABILIDAD_ENFRIAMIENTO, 0.1)}


## Eventos: lo que cuesta o da cada opción (de sus efectos en DatosEventos.EVENTOS) y los números de su intro.
static func _evento(clave: String) -> Dictionary:
	var datos: Dictionary = {"salas_prestar": DatosEventos.PRESTAR_SALAS, "baldosas": DatosEventos.MINIJUEGO_BALDOSAS,
		"s": DatosEventos.MINIJUEGO_TIEMPO, "interes": _pct(DatosEventos.BANCO_INTERES), "radio": _pct(DatosEventos.RADIO_VELOCIDAD),
		"clon": _pct(DatosEventos.FORK_DANO), "margen": DatosEventos.CRON_MARGEN, "apuesta": _pct(DatosEventos.APUESTA_FRACCION)}
	for evento: Dictionary in DatosEventos.EVENTOS.values():
		for opcion: Dictionary in evento["opciones"]:
			if String(opcion["texto"]) != clave:
				continue
			var resultados: Array = opcion["resultados"]
			for indice: int in range(resultados.size()):
				var resultado: Dictionary = resultados[indice]
				datos["p%d" % indice] = roundi(float(resultado["prob"]) * 100.0)
				for efecto: Dictionary in resultado["efectos"]:
					match String(efecto.get("t", "")):
						"vida_max": datos["vida"] = absf(float(efecto["n"]))
						"bits": datos["bits"] = absi(int(efecto["n"]))
						"llaves": datos["llaves"] = int(efecto["n"])
						"temporal": datos["salas"] = int(efecto["salas"])
						"apuesta": datos["x%d" % indice] = int(efecto["x"])
						"pelea": datos["elites"] = int(efecto.get("elites", 0))
	return datos
