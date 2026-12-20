class_name Interactable
extends Area3D
## Base component for all interactive props (doors, benches, vending machines, shops, NPCs).

signal interacted(actor: Node3D)

@export var prompt_label: String = "Interact"
@export var interaction_priority: int = 0
@export var enabled: bool = true


func _ready() -> void:
	# Standardized collision setup: Layer 5 = Interactable.
	collision_layer = 1 << 4
	collision_mask = 0
	monitoring = false
	monitorable = true


func can_interact(_actor: Node3D) -> bool:
	return enabled


func get_prompt(_actor: Node3D) -> String:
	return prompt_label


func interact(actor: Node3D) -> void:
	if not can_interact(actor):
		return
	interacted.emit(actor)
