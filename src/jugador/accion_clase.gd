class_name AccionClase
extends RefCounted

## Componente de ataque o habilidad de una clase (ataque_*.gd / habilidad_*.gd).

func ejecutar(_jugador: Jugador) -> void:
	pass


## Cada paso físico (armas con estado propio, como el láser).
func avanzar(_jugador: Jugador, _delta: float) -> void:
	pass


## Dibujo extra sobre el jugador (rayo del láser).
func dibujar(_jugador: Jugador) -> void:
	pass
