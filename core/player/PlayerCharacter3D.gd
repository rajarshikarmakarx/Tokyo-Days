class_name PlayerCharacter3D
extends CharacterBody3D
## Third/First-person exploration character controller with dynamic character rigs, seating, and vehicle/bicycle control.

const CameraRigScript := preload("res://core/player/CameraRig.gd")
const InteractionRayScript := preload("res://core/player/InteractionRay.gd")
const CharacterRigVisualScript := preload("res://core/characters/CharacterRigVisual.gd")
const VoxelPuffEmitterScript := preload("res://world/environment/VoxelPuffEmitter.gd")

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
var _active_rig_visual: CharacterRigVisualScript = null
var _step_puffs: GPUParticles3D = null

@onready var _visual_root: Node3D = $VisualRoot
@onready var _camera_rig: CameraRigScript = $CameraRig
@onready var _interaction_ray: InteractionRayScript = $InteractionRay
@onready var _surface_ray: RayCast3D = $SurfaceRay
@onready var _footstep_player: AudioStreamPlayer3D = $FootstepPlayer
@onready var _collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group(&"player")
	collision_layer = 1 << 1 # Layer 2 = Player
	collision_mask = (1 << 0) | (1 << 2) | (1 << 3) # WorldStatic, NPC, Vehicle
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.25

	_surface_ray.collision_mask = 1 << 0
	_camera_rig.set_initial_yaw(rotation.y)
	_camera_rig.set_mouse_captured(true)

	CharacterManager.register_player(self)
	SaveManager.register_player(self)
	_step_puffs = VoxelPuffEmitterScript.attach_dust_puff(self, Vector3(0.0, 0.06, 0.0), 0.08)


func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN) and not _ui_blocking_input:
		_camera_rig.set_mouse_captured(true)


func _unhandled_input(event: InputEvent) -> void:
	if _ui_blocking_input:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_camera_rig.set_mouse_captured(true)
			return

	if event is InputEventMouseMotion:
		var captured: bool = (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
		var dragging: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		if captured or dragging:
			var rel: Vector2 = (event as InputEventMouseMotion).relative
			if state == MoveState.DRIVING and _active_vehicle != null and _active_vehicle.is_motorized():
				if _active_vehicle.has_method(&"handle_look_input"):
					_active_vehicle.call(&"handle_look_input", rel)
			else:
				_camera_rig.handle_look_input(rel)
			return

	if event.is_action_pressed(&"toggle_camera") or event.is_action_pressed(&"vehicle_camera"):
		if state == MoveState.DRIVING and _active_vehicle != null and _active_vehicle.has_method(&"toggle_camera"):
			_active_vehicle.call(&"toggle_camera")
		else:
			_camera_rig.toggle_perspective()
		return

	if event.is_action_pressed(&"interact"):
		if state == MoveState.SEATED:
			stand_up()
			return
		if state == MoveState.DRIVING:
			exit_vehicle()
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

	# Arrow-key camera look fallback for trackpads / Wayland unlocked cursor
	var key_yaw: float = Input.get_axis(&"ui_right", &"ui_left")
	var key_pitch: float = Input.get_axis(&"ui_down", &"ui_up")
	if absf(key_yaw) > 0.01 or absf(key_pitch) > 0.01:
		_camera_rig.handle_look_input(Vector2(-key_yaw * 900.0 * delta, -key_pitch * 700.0 * delta))

	match state:
		MoveState.SEATED:
			if _step_puffs != null:
				_step_puffs.emitting = false
			velocity = Vector3.ZERO
			_check_seated_exit_input()
			_interaction_ray.update_target(self, false)
			if _active_rig_visual != null:
				_active_rig_visual.update_pose(0.0, true, false, delta)
			return
		MoveState.DRIVING:
			if _step_puffs != null:
				_step_puffs.emitting = false
			velocity = Vector3.ZERO
			_process_driving_state(delta)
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

	for child: Node in _visual_root.get_children():
		child.queue_free()
	_active_rig_visual = null

	if data.scene_rig != null:
		var rig_instance: Node = data.scene_rig.instantiate()
		_visual_root.add_child(rig_instance)
		if rig_instance is CharacterRigVisualScript:
			_active_rig_visual = rig_instance as CharacterRigVisualScript
			_camera_rig.register_head_nodes(_active_rig_visual.get_head_nodes())


func prepare_for_character_switch() -> void:
	if state == MoveState.SEATED:
		stand_up()
	elif state == MoveState.DRIVING:
		exit_vehicle()


func sit_at(seat_node: Node3D, seat_transform: Transform3D, exit_transform: Transform3D) -> void:
	if state == MoveState.DRIVING:
		return
	_active_seat = seat_node
	_seat_exit_transform = exit_transform
	state = MoveState.SEATED
	velocity = Vector3.ZERO
	global_transform = seat_transform
	_visual_root.rotation.y = 0.0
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
	_visual_root.visible = not vehicle.is_motorized()
	_visual_root.rotation.y = 0.0
	if vehicle.is_motorized():
		_camera_rig.set_cameras_active(false)
	vehicle.enter_driver(self)


func exit_vehicle() -> void:
	if state != MoveState.DRIVING or _active_vehicle == null:
		return
	var was_motorized: bool = _active_vehicle.is_motorized()
	var exit_pos: Vector3 = _active_vehicle.exit_driver()
	_active_vehicle = null
	global_position = exit_pos
	rotation = Vector3.ZERO
	_visual_root.visible = true
	_set_collision_enabled(true)
	if was_motorized:
		_camera_rig.set_cameras_active(true)
	state = MoveState.IDLE


func get_safe_save_transform() -> Transform3D:
	if state == MoveState.SEATED:
		return _seat_exit_transform
	if state == MoveState.DRIVING and _active_vehicle != null:
		return Transform3D(Basis.IDENTITY, _active_vehicle.global_position + Vector3(1.6, 0.2, 0.0))
	return global_transform


func _process_driving_state(delta: float) -> void:
	if _active_vehicle == null or not is_instance_valid(_active_vehicle):
		_active_vehicle = null
		_visual_root.visible = true
		_set_collision_enabled(true)
		state = MoveState.IDLE
		return

	var throttle_val: float = Input.get_axis(&"brake_reverse", &"throttle")
	var steer_val: float = Input.get_axis(&"steer_right", &"steer_left")
	var handbrake_val: bool = Input.is_action_pressed(&"handbrake")
	if _active_vehicle.has_method(&"apply_driver_input"):
		_active_vehicle.call(&"apply_driver_input", throttle_val, steer_val, handbrake_val, delta)

	if _active_vehicle.has_method(&"get_seat_transform"):
		var seat_t: Transform3D = _active_vehicle.call(&"get_seat_transform")
		global_transform = seat_t
	else:
		global_position = _active_vehicle.global_position

	if not _active_vehicle.is_motorized() and _active_rig_visual != null:
		var spd: float = _active_vehicle.get_speed_kmh() / 3.6
		_active_rig_visual.update_pose(spd, false, true, delta)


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

	if _camera_rig.current_mode == CameraRigScript.CameraMode.FIRST_PERSON:
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, _camera_rig.yaw, rotation_speed * delta)
	elif next_horiz.length() > 0.15:
		var target_angle: float = atan2(-next_horiz.x, -next_horiz.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_angle, rotation_speed * delta)

	var horiz_speed: float = next_horiz.length()
	_update_move_state(horiz_speed)
	_update_footsteps(horiz_speed, delta)
	if _active_rig_visual != null:
		_active_rig_visual.update_pose(horiz_speed, false, false, delta)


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
	var moving_on_ground: bool = is_on_floor() and horiz_speed > 1.2
	if _step_puffs != null:
		_step_puffs.emitting = moving_on_ground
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
