class_name StreetSignInteractable
extends Interactable
## Displays readable neighborhood street directions when inspected.

@export var sign_title: String = "Neighborhood Sign"
@export_multiline var directions_text: String = "North: School · East: Riverbank · West: Station · South: Shopping Street"


func _ready() -> void:
	super._ready()
	if prompt_label == "Interact":
		prompt_label = "Read Street Sign"


func interact(actor: Node3D) -> void:
	if not can_interact(actor):
		return
	GameEvents.dialogue_line_requested.emit(sign_title, directions_text, 4.5)
	super.interact(actor)
