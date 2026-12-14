class_name Salud
extends RefCounted

signal danado(cantidad: float, golpe: Golpe)
signal muerto(golpe: Golpe)
signal escudo_consumido()
signal curado(cantidad: float)
signal bloqueado(golpe: Golpe)

signal preparando(golpe: Golpe)
signal confirmado(golpe: Golpe, cantidad: float, choque: bool)
signal agotada()

var estadisticas: Estadisticas
var estados: Estados = Estados.new()
var vida: float
var invulnerabilidad: float = 0.0
var invulnerable: bool = false
var retirada: bool = false
var inmortal: bool = false
var escudos: int = 0
## Maldición de altar: mientras dure no se cura nada.
var sin_curacion: bool = false
# Golpes que de verdad llegaron a aplicarse (daño, estado o escudo consumido).
var golpes_aplicados: int = 0
## V2-5: daño máximo por golpe (el Arcade lo fija para el jugador; 0 = sin tope). No limita la ejecución.
var tope_golpe: float = 0.0
## V2.5: vida por debajo de la cual no deja ningún golpe (0 = sin suelo; también limita la ejecución). Los jefes lo
## ponen justo bajo el umbral de su fase para que ninguna ráfaga se salte una fase.
var suelo: float = 0.0
## V2.5 (tope de ritmo, jefes): daño por segundo que entra entero (0 = sin tope). Cada golpe gasta «cupo», que se recarga a
## tope_ritmo por segundo hasta tope_reserva; lo que pase del cupo entra multiplicado por tope_exceso (no se pierde del
## todo: una build fuerte sigue matando antes, pero no en pocos segundos). No toca la ejecución.
var tope_ritmo: float = 0.0
var tope_reserva: float = 0.0
var tope_exceso: float = 1.0
var cupo: float = 0.0
## Daño que el último golpe traía por encima del cupo (antes de multiplicarlo por tope_exceso).
var ultimo_exceso: float = 0.0


func _init(base: Estadisticas) -> void:
	estadisticas = base
	vida = maxima()
	base.cambiado.connect(_al_cambiar)


func _al_cambiar(id: StringName, anterior: float, actual: float) -> void:
	if id == &"vida_max" and vida > 0.0:
		vida = clampf(vida + actual - anterior, 1.0, actual)


func maxima() -> float:
	return estadisticas.obtener(&"vida_max")


func curar(cantidad: float) -> void:
	if vida > 0.0 and not sin_curacion:
		var antes: float = vida
		vida = minf(maxima(), vida + maxf(0.0, cantidad))
		if vida > antes:
			curado.emit(vida - antes)


func recibir(golpe: Golpe) -> float:
	var periodico: bool = golpe.etiquetas.has(&"periodico")
	if retirada or vida <= 0.0 or (not periodico and (invulnerable or invulnerabilidad > 0.0)):
		return 0.0
	golpe = golpe.copia()
	preparando.emit(golpe)
	if golpe.bloqueado:
		bloqueado.emit(golpe)
		return 0.0
	var armadura: float = clampf(estadisticas.obtener(&"armadura"), 0.0, DatosCombate.ARMADURA_MAXIMA) * (1.0 - golpe.perforacion)
	var factor_critico: float = golpe.critico_dano if golpe.critico else 1.0
	var dano: float = maxf(golpe.dano * factor_critico * estados.factor_dano_recibido() * (1.0 - armadura) * estadisticas.obtener(&"dano_recibido"), 0.0)
	if not periodico and escudos > 0 and (dano > 0.0 or not golpe.estados.is_empty()):
		escudos -= 1
		golpes_aplicados += 1
		escudo_consumido.emit()
		return 0.0
	golpes_aplicados += 1
	var choque: bool = false
	for efecto: Dictionary in golpe.estados:
		var estado: StringName = efecto["id"]
		if golpe.termico:
			choque = choque or (estado == &"quemado" and estados.tiene(&"lag")) or (estado == &"lag" and estados.tiene(&"quemado"))
		# V2.2: quien pone el estado (silencio, marca) se puede golpear para romperlo.
		estados.aplicar(estado, efecto.get("duracion", 0.0), int(efecto.get("maximo", 1)), golpe.origen.get_instance_id() if is_instance_valid(golpe.origen) else 0)
	if choque:
		estados.limpiar_termicos()
	if tope_golpe > 0.0:
		dano = minf(dano, tope_golpe)
	if tope_ritmo > 0.0 and not golpe.ejecutar:
		var entero: float = minf(dano, maxf(0.0, cupo))
		ultimo_exceso = dano - entero
		if dano > entero:
			golpe.blindado = true
		dano = entero + (dano - entero) * tope_exceso
		cupo -= entero
	if golpe.ejecutar:
		dano = maxf(dano, vida)
	if suelo > 0.0:
		dano = minf(dano, maxf(0.0, vida - suelo))
	if dano > 0.0:
		vida = maxf(1.0 if inmortal else 0.0, vida - dano)
		if vida <= 0.0:
			agotada.emit()
		danado.emit(dano, golpe)
		if vida <= 0.0:
			muerto.emit(golpe)
	confirmado.emit(golpe, dano, choque)
	return dano


func avanzar(delta: float) -> void:
	invulnerabilidad = maxf(0.0, invulnerabilidad - delta)
	if tope_ritmo > 0.0:
		cupo = minf(tope_reserva, cupo + tope_ritmo * delta)
	var dano_quemado: float = estados.avanzar(delta)
	if dano_quemado > 0.0:
		var golpe: Golpe = Golpe.new(dano_quemado)
		golpe.etiquetas.append(&"periodico")
		recibir(golpe)
