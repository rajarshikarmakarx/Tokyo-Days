class_name SeatInteractable
extends Interactable
## Allows the player to sit on benches or concrete pipes and stand up cleanly.

@export var seat_marker: Marker3D = null
@export var exit_marker: Marker3D = null

var occupant: Node3D = null


func _ready() -> void:
	super._ready()
	if prompt_label == "Interact":
		prompt_label = "Sit"


func can_interact(actor: Node3D) -> bool:
	return super.can_interact(actor) and occupant == null


func interact(actor: Node3D) -> void:
	if not can_interact(actor):
		return
	if not actor.has_method(&"sit_at"):
		return
	occupant = actor
	var seat_t: Transform3D = seat_marker.global_transform if seat_marker != null else global_transform
	var exit_t: Transform3D = exit_marker.global_transform if exit_marker != null else Transform3D(global_transform.basis, global_position + global_transform.basis.z * 0.9)
	actor.call(&"sit_at", self, seat_t, exit_t)
	super.interact(actor)


func release_seat(actor: Node3D) -> void:
	if occupant == actor:
		occupant = null
