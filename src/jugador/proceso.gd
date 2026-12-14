class_name Proceso
extends Node2D

## V2-4: un proceso (dron) de la Daemonista. Lo mueve y lo hace disparar `Procesos`; aquí solo su estado y su dibujo
## (sprite `proceso` del manifiesto o un marcador si no carga).

var indice: int = 0
var recarga: float = 0.0
## Segundos que faltan para volver tras un `sudo kill` (0 = presente).
var ausente: float = 0.0
var _figura: Figura


func _ready() -> void:
	_figura = Figura.crear(self, &"proceso", 3.0)
	if _figura != null:
		_figura.aparecer()


func disparo() -> void:
	if _figura != null:
		_figura.pulso(Vector2(1.2, 0.84), 0.1)


func _draw() -> void:
	if _figura != null:
		return
	draw_circle(Vector2.ZERO, 3.0, DatosPersonajes.COLOR_MARCA)
	draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 12, Paleta.JUGADOR, 1.0)
