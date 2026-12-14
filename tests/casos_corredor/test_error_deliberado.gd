extends RefCounted


func _provocar_error() -> void:
	var objeto: Object = self
	objeto.call("metodo_inexistente")


func test_error_en_auxiliar(arbol: SceneTree) -> String:
	await arbol.process_frame
	_provocar_error()
	return ""


func test_siguiente_prueba_sana(_arbol: SceneTree) -> String:
	return ""
