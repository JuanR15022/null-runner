extends "res://src/enemigos/tipos/espejo.gd"

## Sombra del evento espejo_roto (B-008): un Espejo con tu build. Tiene vida según tu vida máxima, pega con tu
## multiplicador de daño y sus golpes llevan los estados de tus exploits de ataque (Sobrecalentar, Ping alto, Troyano).

func _ready() -> void:
	if is_instance_valid(objetivo):
		escala_vida = objetivo.salud.maxima() * DatosEventos.SOMBRA_VIDA / float(DatosEnemigos.TIPOS[tipo]["vida"])
		escala_dano *= minf(objetivo.estadisticas.obtener(&"dano"), DatosEventos.SOMBRA_DANO_MAX)
	super()


## Tu sombra usa tu propio sprite, oscurecido.
func id_sprite() -> StringName:
	return Arte.id_jugador(objetivo.clase, objetivo.arma) if is_instance_valid(objetivo) else tipo


func crear_figura() -> void:
	super()
	if figura != null:
		figura.modulate = DatosLogros.color_visor(Guardado.historia).darkened(0.55)


func golpe_base() -> Golpe:
	var golpe: Golpe = super()
	if is_instance_valid(objetivo):
		for id: StringName in DatosExploits.ESTADOS_ATAQUE:
			var probabilidad: float = objetivo.gestor.valor(id)
			if probabilidad > 0.0 and Juego.rng.randf() < probabilidad:
				golpe.agregar_estado(DatosExploits.ESTADOS_ATAQUE[id])
	return golpe


func dibujar_cuerpo(color: Color) -> void:
	var sombra: Color = DatosLogros.color_visor(Guardado.historia).darkened(0.5)
	draw_circle(Vector2.ZERO, DatosEnemigos.RADIO, Paleta.FONDO)
	draw_circle(Vector2.ZERO, DatosEnemigos.RADIO, sombra.lerp(color, 0.3), false, 2.0)
	draw_circle(Vector2.ZERO, 3.0, sombra)
