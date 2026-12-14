extends AccionClase

## V2.2 · Bujía (Ping): golpe eléctrico corto y rápido; corriendo (más de BUJIA_CARRERA px/s) pega +BUJIA_BONO, y el
## primer golpe tras un dash suma Jitter. Lleva también la pasiva de Ping: la estela del dash que daña (EstelaPing).
## Modo "cuerpo": multihilo = más arco; perforar = más alcance; rebote = devuelve balas.

var estela: EstelaPing


func ejecutar(jugador: Jugador) -> void:
	_asegurar_estela(jugador)
	jugador._tajo(false, factor(jugador))
	# V2.5 (B-072): un ataque repetido (script_auto) no gasta el Jitter: es del primer golpe del jugador tras el dash.
	if not jugador.ataque_repetido:
		estela.ataque_hecho()
	if jugador.figura != null:
		jugador.figura.pulso(Vector2(1.12, 0.9), 0.08)
	Efectos.disparar(&"arma_bujia", jugador.get_parent(), jugador.global_position + jugador.frente * 10.0, jugador.frente)


func avanzar(jugador: Jugador, delta: float) -> void:
	_asegurar_estela(jugador)
	estela.avanzar(delta)


## Multiplicador del golpe: corriendo y Jitter (primer golpe tras un dash).
func factor(jugador: Jugador) -> float:
	_asegurar_estela(jugador)
	var resultado: float = 1.0
	if jugador.velocity.length() > DatosPersonajes.BUJIA_CARRERA:
		resultado += DatosPersonajes.BUJIA_BONO
	if estela.jitter_listo() and not jugador.ataque_repetido:
		resultado += jugador.gestor.valor(&"jitter")
	return resultado


func _asegurar_estela(jugador: Jugador) -> void:
	if estela == null or not is_instance_valid(estela):
		estela = EstelaPing.crear(jugador)
