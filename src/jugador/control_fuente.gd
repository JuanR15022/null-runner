class_name ControlFuente
extends RefCounted

var interaccion: bool = false
var movimiento: Vector2 = Vector2.ZERO
var punteria: Vector2 = Vector2.RIGHT
var ataque_pulsado: bool = false
var ataque_nuevo: bool = false
var habilidad_nueva: bool = false
var dash_nuevo: bool = false
var objeto_nuevo: bool = false
## V2.2: se pulsó cambiar de arma (acción cambiar_arma o la rueda del ratón).
var cambiar_arma_nuevo: bool = false
## V2.1: el stick derecho está inclinado (la puntería la fija él y no el movimiento ni el enemigo cercano).
var apuntando_stick: bool = false


func leer(_actor: CharacterBody2D) -> void:
	pass


func recibir_evento(_evento: InputEvent) -> void:
	pass
