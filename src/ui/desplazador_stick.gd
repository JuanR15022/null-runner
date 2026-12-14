class_name DesplazadorStick
extends Node

## Hijo interno de un ScrollContainer: lo desplaza con los ejes asignados a apuntar arriba y abajo (stick derecho de
## serie). Funciona con o sin foco y en pausa. `instalar(scroll)` lo añade una sola vez.
## V2.5: mide el tiempo real (con la velocidad de juego de Accesibilidad, un hit-stop o la cámara lenta desplazaba más
## despacio) y lee el eje como el resto del juego (ControlHumano.leer_eje): al desconectar el mando no sigue solo (B-043).


## Añade el desplazador al ScrollContainer (si ya lo tiene no hace nada) y lo devuelve.
static func instalar(scroll: ScrollContainer) -> DesplazadorStick:
	for hijo: Node in scroll.get_children(true):
		if hijo is DesplazadorStick:
			return hijo as DesplazadorStick
	var nuevo: DesplazadorStick = DesplazadorStick.new()
	scroll.add_child(nuevo, false, Node.INTERNAL_MODE_FRONT)
	return nuevo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ControlHumano.escuchar_conexion(ControlHumano.mando_conectado)


func _process(delta: float) -> void:
	desplazar(delta / Engine.time_scale if Engine.time_scale > 0.001 else 0.0)


## Mueve el scroll del padre según el eje derecho vertical; devuelve los px movidos (para las pruebas).
func desplazar(delta: float) -> int:
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll == null or not scroll.is_visible_in_tree():
		return 0
	var valor: float = ControlHumano.eje_hacia(&"apuntar_abajo") - ControlHumano.eje_hacia(&"apuntar_arriba")
	var zona: float = maxf(DatosControles.DESPLAZAR_STICK_ZONA, float(Ajustes.valores.get("zona_muerta_der", 0.25)))
	if absf(valor) <= zona:
		return 0
	var paso: int = roundi(valor * DatosControles.DESPLAZAR_STICK_VELOCIDAD * delta)
	var antes: int = scroll.scroll_vertical
	scroll.scroll_vertical = antes + paso
	return scroll.scroll_vertical - antes
