class_name CharacterRigVisual
extends Node3D
## Procedural limb swing, squash, and bob animation driver for blocky voxel character rigs.

@export var swing_speed_multiplier: float = 3.4
@export var max_swing_rad: float = 0.68
@export var bob_amplitude: float = 0.045

@onready var _head: Node3D = get_node_or_null("Head") as Node3D
@onready var _left_arm: Node3D = get_node_or_null("LeftArmPivot") as Node3D
@onready var _right_arm: Node3D = get_node_or_null("RightArmPivot") as Node3D
@onready var _left_leg: Node3D = get_node_or_null("LeftLegPivot") as Node3D
@onready var _right_leg: Node3D = get_node_or_null("RightLegPivot") as Node3D

var _walk_phase: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	_base_y = position.y


func get_head_nodes() -> Array[Node3D]:
	if _head != null:
		return [_head]
	return []


func update_pose(horiz_speed: float, is_seated: bool, is_cycling: bool, delta: float) -> void:
	if is_seated:
		position.y = lerpf(position.y, _base_y - 0.14, clampf(delta * 12.0, 0.0, 1.0))
		scale = scale.lerp(Vector3(1.03, 0.96, 1.03), clampf(delta * 12.0, 0.0, 1.0))
		_lerp_limbs(delta, -0.35, -0.35, -1.35, -1.35)
		return

	if is_cycling:
		_walk_phase += maxf(horiz_speed, 1.5) * 2.2 * delta
		var l_leg: float = -0.7 + sin(_walk_phase) * 0.45
		var r_leg: float = -0.7 - sin(_walk_phase) * 0.45
		position.y = lerpf(position.y, _base_y, clampf(delta * 12.0, 0.0, 1.0))
		scale = scale.lerp(Vector3.ONE, clampf(delta * 12.0, 0.0, 1.0))
		_lerp_limbs(delta, -0.75, -0.75, l_leg, r_leg)
		return

	if horiz_speed > 0.2:
		_walk_phase += horiz_speed * swing_speed_multiplier * delta
		var amp: float = clampf(horiz_speed / 5.5, 0.25, 1.0)
		var swing: float = sin(_walk_phase) * amp * max_swing_rad
		var bob: float = absf(sin(_walk_phase)) * bob_amplitude * amp
		position.y = lerpf(position.y, _base_y + bob, clampf(delta * 16.0, 0.0, 1.0))
		var stretch: float = 1.0 + sin(_walk_phase * 2.0) * 0.03 * amp
		var inv_sq: float = 1.0 / sqrt(stretch)
		scale = scale.lerp(Vector3(inv_sq, stretch, inv_sq), clampf(delta * 14.0, 0.0, 1.0))
		_lerp_limbs(delta, swing, -swing, -swing, swing)
	else:
		_walk_phase = 0.0
		position.y = lerpf(position.y, _base_y, clampf(delta * 12.0, 0.0, 1.0))
		scale = scale.lerp(Vector3.ONE, clampf(delta * 12.0, 0.0, 1.0))
		_lerp_limbs(delta, 0.0, 0.0, 0.0, 0.0)


func _lerp_limbs(delta: float, la: float, ra: float, ll: float, rl: float) -> void:
	var weight: float = clampf(delta * 14.0, 0.0, 1.0)
	if _left_arm != null:
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, la, weight)
	if _right_arm != null:
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, ra, weight)
	if _left_leg != null:
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, ll, weight)
	if _right_leg != null:
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, rl, weight)
