class_name DistrictZone
extends Area3D
## Emits district_entered when the active player enters a district boundary.

@export var district_id: StringName = &"residential"
@export var display_name: String = "Residential District"


func _ready() -> void:
	# Layer 7 = ZoneTrigger; monitors Player (Layer 2).
	collision_layer = 1 << 6
	collision_mask = 1 << 1
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(&"player"):
		GameEvents.district_entered.emit(district_id, display_name)
