class_name DoorInteractable
extends Interactable
## Hinged or sliding door interactable with smooth tween animation.

@export var target_node: Node3D = null
@export var is_sliding: bool = false
@export var open_angle_deg: float = 95.0
@export var slide_offset: Vector3 = Vector3(1.05, 0.0, 0.0)
@export var anim_duration: float = 0.35
@export var open_prompt: String = "Open Door"
@export var close_prompt: String = "Close Door"

var is_open: bool = false
var _closed_position: Vector3 = Vector3.ZERO
var _closed_rotation_y: float = 0.0
var _tween: Tween = null


func _ready() -> void:
	super._ready()
	if target_node == null:
		target_node = get_parent() as Node3D
	if target_node != null:
		_closed_position = target_node.position
		_closed_rotation_y = target_node.rotation.y


func get_prompt(_actor: Node3D) -> String:
	return close_prompt if is_open else open_prompt


func interact(actor: Node3D) -> void:
	if not can_interact(actor) or target_node == null:
		return
	is_open = not is_open
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if is_sliding:
		var dest_pos: Vector3 = _closed_position + (slide_offset if is_open else Vector3.ZERO)
		_tween.tween_property(target_node, "position", dest_pos, anim_duration)
	else:
		var dest_rot: float = _closed_rotation_y + (deg_to_rad(open_angle_deg) if is_open else 0.0)
		_tween.tween_property(target_node, "rotation:y", dest_rot, anim_duration)

	super.interact(actor)
