class_name Drivable
extends Node3D
## Base contract for motorized vehicles and bicycles.

@export var vehicle_type: StringName = &"kei_car"
@export var display_name: String = "Vehicle"
@export var motorized: bool = true

var current_driver: Node3D = null


func is_motorized() -> bool:
	return motorized


func is_occupied() -> bool:
	return current_driver != null


func can_enter(_actor: Node3D) -> bool:
	return not is_occupied()


func enter_driver(actor: Node3D) -> void:
	current_driver = actor
	GameEvents.vehicle_state_changed.emit(true, self)


func exit_driver() -> Vector3:
	current_driver = null
	GameEvents.vehicle_state_changed.emit(false, self)
	# Default right-hand-drive exit offset (+X is driver side in Godot -Z forward space).
	return global_position + global_transform.basis.x * 1.6


func get_speed_kmh() -> float:
	return 0.0


func get_gear_label() -> String:
	return "P"
