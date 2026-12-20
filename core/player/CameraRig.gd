class_name CameraRig
extends Node3D
## Dual Third-Person / First-Person camera controller with smooth orbit and collision avoidance.

enum CameraMode {
	THIRD_PERSON,
	FIRST_PERSON,
}

@export var mouse_sensitivity: float = 0.0025
@export var min_pitch_deg: float = -70.0
@export var max_pitch_deg: float = 75.0
@export var third_person_distance: float = 3.6
@export var seated_distance: float = 2.8
@export var distance_lerp_speed: float = 8.0

var current_mode: CameraMode = CameraMode.THIRD_PERSON
var yaw: float = 0.0
var pitch: float = -0.22
var is_seated: bool = false

@onready var _yaw_pivot: Node3D = $YawPivot
@onready var _pitch_pivot: Node3D = $YawPivot/PitchPivot
@onready var _spring_arm: SpringArm3D = $YawPivot/PitchPivot/SpringArm3D
@onready var _tp_camera: Camera3D = $YawPivot/PitchPivot/SpringArm3D/ThirdPersonCamera
@onready var _fp_camera: Camera3D = $YawPivot/PitchPivot/FirstPersonCamera

var _head_nodes_to_hide: Array[Node3D] = []


func _ready() -> void:
	_spring_arm.spring_length = third_person_distance
	_spring_arm.collision_mask = 1 # WorldStatic (Layer 1)
	_apply_camera_mode()


func register_head_nodes(nodes: Array[Node3D]) -> void:
	_head_nodes_to_hide = nodes
	_update_head_visibility()


func set_mouse_captured(captured: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


func handle_look_input(relative: Vector2) -> void:
	yaw -= relative.x * mouse_sensitivity
	pitch = clampf(
		pitch - relative.y * mouse_sensitivity,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	_yaw_pivot.rotation.y = yaw
	_pitch_pivot.rotation.x = pitch


func toggle_perspective() -> void:
	if current_mode == CameraMode.THIRD_PERSON:
		current_mode = CameraMode.FIRST_PERSON
	else:
		current_mode = CameraMode.THIRD_PERSON
	_apply_camera_mode()


func set_seated_mode(seated: bool) -> void:
	is_seated = seated


func set_cameras_active(active: bool) -> void:
	if not active:
		if _tp_camera != null:
			_tp_camera.current = false
		if _fp_camera != null:
			_fp_camera.current = false
	else:
		_apply_camera_mode()


func get_planar_basis() -> Basis:
	return Basis(Vector3.UP, yaw)


func set_initial_yaw(new_yaw: float) -> void:
	yaw = new_yaw
	if _yaw_pivot != null:
		_yaw_pivot.rotation.y = yaw


func _process(delta: float) -> void:
	var target_len: float = seated_distance if is_seated else third_person_distance
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_len, distance_lerp_speed * delta)


func _apply_camera_mode() -> void:
	if _tp_camera == null or _fp_camera == null:
		return
	var is_fp: bool = (current_mode == CameraMode.FIRST_PERSON)
	_fp_camera.current = is_fp
	_tp_camera.current = not is_fp
	_update_head_visibility()


func _update_head_visibility() -> void:
	var show_head: bool = (current_mode == CameraMode.THIRD_PERSON)
	for node: Node3D in _head_nodes_to_hide:
		if is_instance_valid(node):
			node.visible = show_head
