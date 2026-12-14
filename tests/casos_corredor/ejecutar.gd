extends "res://tests/run_tests.gd"


func _initialize() -> void:
	call_deferred("_ejecutar", "res://tests/casos_corredor")
