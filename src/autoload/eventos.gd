extends Node

signal enemigo_muerto(enemigo: Node2D, pos: Vector2)
signal jugador_danado(cant: float, vida: float)
signal jugador_muerto()
signal golpe_dado(info: Golpe)
signal xp_ganada(n: int)
signal nivel_subido(nivel: int)
signal exploit_obtenido(id: StringName, nivel: int)
signal sinergia_activada(id: StringName)
signal artefacto_obtenido(id: StringName)
signal sala_iniciada(sala: Node)
signal sala_despejada(sala: Node)
signal puerta_elegida(idx: int)
signal jefe_iniciado(id: StringName)
signal jefe_fase(id: StringName, fase: int)
signal jefe_derrotado(id: StringName)
## V2.1: terminó (o se saltó) la entrada cinematográfica de un jefe: el juego ya no está en pausa por ella.
signal cine_jefe_terminada(id: StringName)
signal moneda_cambiada(tipo: StringName, total: int)
signal partida_terminada(victoria: bool, resumen: Dictionary)
signal decision_tomada(id: StringName, opcion: StringName)
## Cartel breve en el HUD (clave de texto): fragmento nuevo, llave, comando ejecutado...
signal aviso(clave: String)
## Logro conseguido (GDD §14.5): el HUD lo anuncia.
signal logro_obtenido(id: StringName)
## V2-2: cambia el dispositivo o tipo de mando activo (teclado / playstation / xbox / generico).
signal dispositivo_cambiado(tipo: StringName)


func publicar_enemigo_muerto(enemigo: Node2D, pos: Vector2) -> void:
	enemigo_muerto.emit(enemigo, pos)


func publicar_jugador_danado(cant: float, vida: float) -> void:
	jugador_danado.emit(cant, vida)


func publicar_jugador_muerto() -> void:
	jugador_muerto.emit()


func publicar_golpe_dado(info: Golpe) -> void:
	golpe_dado.emit(info)


func publicar_xp_ganada(n: int) -> void:
	xp_ganada.emit(n)


func publicar_nivel_subido(nivel: int) -> void:
	nivel_subido.emit(nivel)


func publicar_exploit_obtenido(id: StringName, nivel: int) -> void:
	exploit_obtenido.emit(id, nivel)


func publicar_sinergia_activada(id: StringName) -> void:
	sinergia_activada.emit(id)


func publicar_artefacto_obtenido(id: StringName) -> void:
	artefacto_obtenido.emit(id)


func publicar_sala_iniciada(sala: Node) -> void:
	sala_iniciada.emit(sala)


func publicar_sala_despejada(sala: Node) -> void:
	sala_despejada.emit(sala)


func publicar_puerta_elegida(idx: int) -> void:
	puerta_elegida.emit(idx)


func publicar_jefe_iniciado(id: StringName) -> void:
	jefe_iniciado.emit(id)


func publicar_jefe_fase(id: StringName, fase: int) -> void:
	jefe_fase.emit(id, fase)


func publicar_jefe_derrotado(id: StringName) -> void:
	jefe_derrotado.emit(id)


func publicar_cine_jefe_terminada(id: StringName) -> void:
	cine_jefe_terminada.emit(id)


func publicar_moneda_cambiada(tipo: StringName, total: int) -> void:
	moneda_cambiada.emit(tipo, total)


func publicar_partida_terminada(victoria: bool, resumen: Dictionary) -> void:
	partida_terminada.emit(victoria, resumen)


func publicar_decision_tomada(id: StringName, opcion: StringName) -> void:
	decision_tomada.emit(id, opcion)


func publicar_aviso(clave: String) -> void:
	aviso.emit(clave)


func publicar_logro_obtenido(id: StringName) -> void:
	logro_obtenido.emit(id)


func publicar_dispositivo_cambiado(tipo: StringName) -> void:
	dispositivo_cambiado.emit(tipo)
