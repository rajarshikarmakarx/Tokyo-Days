class_name PlayerCharacter3D
extends CharacterBody3D
## Third/First-person exploration character controller with surface-aware movement and seating/driving states.

const CameraRigScript := preload("res://core/player/CameraRig.gd")
const InteractionRayScript := preload("res://core/player/InteractionRay.gd")

enum MoveState {
	IDLE,
	WALK,
	RUN,
	SPRINT,
	JUMP_AIR,
	SEATED,
	DRIVING,
}

@export_group("Movement")
@export var walk_speed: float = 2.4
@export var run_speed: float = 4.6
@export var sprint_speed: float = 7.2
@export var ground_accel: float = 14.0
@export var ground_decel: float = 16.0
@export var air_accel: float = 4.5
@export var jump_velocity: float = 5.2
@export var rotation_speed: float = 12.0
@export var footstep_stride_walk: float = 1.15
@export var footstep_stride_run: float = 1.65

@export_group("Surface")
@export var default_surface: StringName = &"asphalt"

var state: MoveState = MoveState.IDLE
var active_character_data: CharacterData = null
var current_surface: StringName = &"asphalt"

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float
var _speed_modifier: float = 1.0
var _active_seat: Node3D = null
var _seat_exit_transform: Transform3D = Transform3D.IDENTITY
var _active_vehicle: Drivable = null
var _footstep_distance_accum: float = 0.0
var _walk_toggle: bool = false
var _ui_blocking_input: bool = false

@onready var _visual_root: Node3D = $VisualRoot
@onready var _camera_rig: CameraRigScript = $CameraRig
@onready var _interaction_ray: InteractionRayScript = $InteractionRay
@onready var _surface_ray: RayCast3D = $SurfaceRay
@onready var _footstep_player: AudioStreamPlayer3D = $FootstepPlayer
@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _shirt_mesh: MeshInstance3D = $VisualRoot/BodyVisual/ShirtMesh
@onready var _head_mesh: MeshInstance3D = $VisualRoot/BodyVisual/HeadMesh
@onready var _hair_mesh: MeshInstance3D = $VisualRoot/BodyVisual/HeadMesh/HairMesh
@onready var _glasses_node: Node3D = $VisualRoot/BodyVisual/HeadMesh/Glasses


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = 1 << 1 # Layer 2 = Player
	collision_mask = (1 << 0) | (1 << 2) | (1 << 3) # WorldStatic, NPC, Vehicle
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.25

	_surface_ray.collision_mask = 1 << 0
	_camera_rig.register_head_nodes([_head_mesh])
	_camera_rig.set_initial_yaw(rotation.y)
	_camera_rig.set_mouse_captured(true)

	CharacterManager.register_player(self)
	SaveManager.register_player(self)


func _unhandled_input(event: InputEvent) -> void:
	if _ui_blocking_input:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_camera_rig.handle_look_input((event as InputEventMouseMotion).relative)
		return

	if event.is_action_pressed(&"toggle_camera"):
		_camera_rig.toggle_perspective()
		return

	if event.is_action_pressed(&"interact"):
		if state == MoveState.SEATED:
			stand_up()
			return
		_interaction_ray.trigger_current(self)
		return

	if event.is_action_pressed(&"sit_exit") and state == MoveState.SEATED:
		stand_up()
		return

	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ALT:
			_walk_toggle = not _walk_toggle


func _physics_process(delta: float) -> void:
	if _ui_blocking_input:
		_interaction_ray.update_target(self, false)
		return

	match state:
		MoveState.SEATED:
			velocity = Vector3.ZERO
			_check_seated_exit_input()
			_interaction_ray.update_target(self, false)
			return
		MoveState.DRIVING:
			velocity = Vector3.ZERO
			_interaction_ray.update_target(self, false)
			return
		_:
			_process_on_foot_movement(delta)
			_update_surface_material()
			_interaction_ray.update_target(self, true)


func set_ui_blocking(blocking: bool) -> void:
	_ui_blocking_input = blocking
	_camera_rig.set_mouse_captured(not blocking)


func apply_character_data(data: CharacterData) -> void:
	active_character_data = data
	if data == null:
		return
	_speed_modifier = data.walk_speed_modifier
	_visual_root.scale = Vector3.ONE * data.height_scale

	if _shirt_mesh != null and _shirt_mesh.material_override is StandardMaterial3D:
		var mat: StandardMaterial3D = (_shirt_mesh.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		mat.albedo_color = data.primary_color
		_shirt_mesh.material_override = mat
	if _glasses_node != null:
		_glasses_node.visible = (data.id == &"nobita")


func prepare_for_character_switch() -> void:
	if state == MoveState.SEATED:
		stand_up()
	elif state == MoveState.DRIVING and _active_vehicle != null:
		var exit_pos: Vector3 = _active_vehicle.exit_driver()
		global_position = exit_pos
		_active_vehicle = null
		_set_collision_enabled(true)
		_visual_root.visible = true
		state = MoveState.IDLE


func sit_at(seat_node: Node3D, seat_transform: Transform3D, exit_transform: Transform3D) -> void:
	if state == MoveState.DRIVING:
		return
	_active_seat = seat_node
	_seat_exit_transform = exit_transform
	state = MoveState.SEATED
	velocity = Vector3.ZERO
	global_transform = seat_transform
	_camera_rig.set_seated_mode(true)


func stand_up() -> void:
	if state != MoveState.SEATED:
		return
	if _active_seat != null and _active_seat.has_method(&"release_seat"):
		_active_seat.call(&"release_seat", self)
	_active_seat = null
	global_transform = _seat_exit_transform
	state = MoveState.IDLE
	_camera_rig.set_seated_mode(false)


func enter_vehicle(vehicle: Drivable) -> void:
	if state == MoveState.SEATED:
		stand_up()
	_active_vehicle = vehicle
	state = MoveState.DRIVING
	_set_collision_enabled(false)
	_visual_root.visible = false
	vehicle.enter_driver(self)


func get_safe_save_transform() -> Transform3D:
	if state == MoveState.SEATED:
		return _seat_exit_transform
	return global_transform


func _process_on_foot_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed(&"jump"):
		velocity.y = jump_velocity

	var input_vec: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backward")
	var cam_basis: Basis = _camera_rig.get_planar_basis()
	var move_dir: Vector3 = (cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	var target_speed: float = 0.0
	if move_dir.length_squared() > 0.001:
		if Input.is_action_pressed(&"sprint"):
			target_speed = sprint_speed
		elif _walk_toggle:
			target_speed = walk_speed
		else:
			target_speed = run_speed
		target_speed *= _speed_modifier

	var target_horiz: Vector3 = move_dir * target_speed
	var current_horiz := Vector3(velocity.x, 0.0, velocity.z)
	var accel_rate: float = ground_accel if move_dir.length_squared() > 0.001 else ground_decel
	if not is_on_floor():
		accel_rate = air_accel

	var next_horiz: Vector3 = current_horiz.move_toward(target_horiz, accel_rate * delta)
	velocity.x = next_horiz.x
	velocity.z = next_horiz.z

	move_and_slide()

	# Face travel direction smoothly while in 3rd-person, or camera yaw in 1st-person.
	if _camera_rig.current_mode == CameraRigScript.CameraMode.FIRST_PERSON:
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, _camera_rig.yaw, rotation_speed * delta)
	elif next_horiz.length() > 0.15:
		var target_angle: float = atan2(-next_horiz.x, -next_horiz.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_angle, rotation_speed * delta)

	_update_move_state(next_horiz.length())
	_update_footsteps(next_horiz.length(), delta)


func _update_move_state(horiz_speed: float) -> void:
	if not is_on_floor():
		state = MoveState.JUMP_AIR
	elif horiz_speed < 0.15:
		state = MoveState.IDLE
	elif Input.is_action_pressed(&"sprint"):
		state = MoveState.SPRINT
	elif _walk_toggle or horiz_speed <= walk_speed * 1.1:
		state = MoveState.WALK
	else:
		state = MoveState.RUN


func _update_surface_material() -> void:
	if not is_on_floor() or not _surface_ray.is_colliding():
		return
	var collider: Object = _surface_ray.get_collider()
	if collider is Node:
		var node: Node = collider as Node
		if node.has_meta(&"surface_type"):
			current_surface = StringName(str(node.get_meta(&"surface_type")))
			return
		for surf: StringName in [&"asphalt", &"grass", &"dirt", &"wood"]:
			if node.is_in_group(surf):
				current_surface = surf
				return
	current_surface = default_surface


func _update_footsteps(horiz_speed: float, delta: float) -> void:
	if not is_on_floor() or horiz_speed < 0.35:
		_footstep_distance_accum = 0.0
		return
	_footstep_distance_accum += horiz_speed * delta
	var stride: float = footstep_stride_walk if state == MoveState.WALK else footstep_stride_run
	if _footstep_distance_accum >= stride:
		_footstep_distance_accum = 0.0
		if _footstep_player != null and _footstep_player.stream != null:
			_footstep_player.pitch_scale = randf_range(0.92, 1.08)
			_footstep_player.play()


func _check_seated_exit_input() -> void:
	var input_vec: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backward")
	if input_vec.length_squared() > 0.25:
		stand_up()


func _set_collision_enabled(enabled: bool) -> void:
	if _collision_shape != null:
		_collision_shape.disabled = not enabled
