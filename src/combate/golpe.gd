class_name Golpe
extends RefCounted

var bloqueado: bool = false
var ejecutar: bool = false
var termico: bool = false
## V2.5: el tope de ritmo de un jefe (Salud.tope_ritmo) recortó este golpe: su número sale atenuado.
var blindado: bool = false
## Fracción de armadura que ignora (Rompeguardias).
var perforacion: float = 0.0
var dano: float
var critico: bool = false
var critico_dano: float = DatosCombate.ESTADISTICAS[&"critico_dano"]
var origen: Node2D
var direccion: Vector2 = Vector2.ZERO
var empuje: float = 0.0
var estados: Array[Dictionary] = []
var etiquetas: Array[StringName] = []


func _init(cantidad: float = 0.0, fuente: Node2D = null) -> void:
	dano = cantidad
	origen = fuente


func agregar_estado(id: StringName, duracion: float = 0.0) -> void:
	for efecto: Dictionary in estados:
		if efecto["id"] == id:
			efecto["duracion"] = maxf(efecto.get("duracion", 0.0), duracion)
			return
	estados.append({"id": id, "duracion": duracion})

func copia() -> Golpe:
	var golpe: Golpe = Golpe.new(dano, origen if is_instance_valid(origen) else null)
	golpe.critico = critico
	golpe.critico_dano = critico_dano
	golpe.perforacion = perforacion
	golpe.direccion = direccion
	golpe.empuje = empuje
	golpe.estados.assign(estados.duplicate(true))
	golpe.etiquetas.assign(etiquetas)
	return golpe
