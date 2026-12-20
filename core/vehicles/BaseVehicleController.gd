class_name BaseVehicleController
extends Drivable
## Custom raycast-grounded kinematic vehicle controller with RHD exit, turn roll, and dual cameras.

@export_group("Handling")
@export var max_forward_speed: float = 22.0
@export var max_reverse_speed: float = 7.0
@export var engine_accel: float = 11.5
@export var brake_decel: float = 22.0
@export var coast_decel: float = 3.2
@export var steer_speed_rad: float = 2.0
@export var wheel_radius: float = 0.34
@export var ride_height: float = 0.0

@export_group("Dimensions")
@export var half_width: float = 0.82
@export var half_length: float = 1.75

var forward_speed: float = 0.0
var is_hood_camera: bool = false
var _steer_visual_angle: float = 0.0
var _gear_label: String = "P"
var _chase_yaw_offset: float = 0.0

@onready var _chassis_visual: Node3D = $ChassisVisual
@onready var _front_left_wheel: Node3D = get_node_or_null("ChassisVisual/WheelFL") as Node3D
@onready var _front_right_wheel: Node3D = get_node_or_null("ChassisVisual/WheelFR") as Node3D
@onready var _rear_left_wheel: Node3D = get_node_or_null("ChassisVisual/WheelRL") as Node3D
@onready var _rear_right_wheel: Node3D = get_node_or_null("ChassisVisual/WheelRR") as Node3D
@onready var _seat_marker: Marker3D = $SeatMarker
@onready var _enter_interactable: Interactable = $EnterInteractable
@onready var _ground_ray: RayCast3D = $GroundRay
@onready var _front_ray: RayCast3D = $FrontRay
@onready var _rear_ray: RayCast3D = $RearRay
@onready var _exit_right_ray: RayCast3D = $ExitRightRay
@onready var _chase_pivot: Node3D = $ChasePivot
@onready var _chase_cam: Camera3D = $ChasePivot/SpringArm3D/ChaseCamera
@onready var _hood_cam: Camera3D = $HoodCamera
@onready var _headlights_ctrl: Node3D = get_node_or_null("NightLightController") as Node3D


func _ready() -> void:
	motorized = true
	if _enter_interactable != null:
		_enter_interactable.prompt_label = "Drive %s" % display_name
		_enter_interactable.interacted.connect(_on_enter_interacted)
	if _chase_cam != null:
		_chase_cam.current = false
	if _hood_cam != null:
		_hood_cam.current = false
	SaveManager.register_vehicle(self)


func _exit_tree() -> void:
	SaveManager.unregister_vehicle(self)


func _physics_process(delta: float) -> void:
	if not is_occupied():
		# Parking brake holds stationary on slopes; only gentle coast if exiting while rolling.
		if absf(forward_speed) > 0.05:
			forward_speed = move_toward(forward_speed, 0.0, brake_decel * 0.75 * delta)
			_move_vehicle(0.0, delta)
		else:
			forward_speed = 0.0
			_gear_label = "P"
	else:
		_chase_yaw_offset = lerpf(_chase_yaw_offset, 0.0, delta * 1.8)
		if _chase_pivot != null:
			_chase_pivot.rotation.y = _chase_yaw_offset


func enter_driver(actor: Node3D) -> void:
	super.enter_driver(actor)
	_gear_label = "D"
	_chase_yaw_offset = 0.0
	_apply_camera_state()


func exit_driver() -> Vector3:
	_gear_label = "P"
	if _chase_cam != null:
		_chase_cam.current = false
	if _hood_cam != null:
		_hood_cam.current = false
	super.exit_driver()

	# Right-Hand Drive exit check (+X is right/driver side). Fallback to left (-X) if blocked.
	if _exit_right_ray != null:
		_exit_right_ray.force_raycast_update()
		if not _exit_right_ray.is_colliding():
			return global_position + global_transform.basis.x * (half_width + 0.95)
	return global_position - global_transform.basis.x * (half_width + 0.95)


func toggle_camera() -> void:
	is_hood_camera = not is_hood_camera
	_apply_camera_state()


func handle_look_input(relative: Vector2) -> void:
	if not is_hood_camera:
		_chase_yaw_offset = clampf(_chase_yaw_offset - relative.x * 0.0025, -1.2, 1.2)


func get_speed_kmh() -> float:
	return absf(forward_speed) * 3.6


func get_gear_label() -> String:
	return _gear_label


func get_seat_transform() -> Transform3D:
	return _seat_marker.global_transform if _seat_marker != null else global_transform


func apply_driver_input(throttle: float, steer: float, handbrake: bool, delta: float) -> void:
	if handbrake:
		forward_speed = move_toward(forward_speed, 0.0, brake_decel * 1.25 * delta)
	elif throttle > 0.05:
		if forward_speed < -0.5:
			forward_speed = move_toward(forward_speed, 0.0, brake_decel * delta)
		else:
			forward_speed = move_toward(forward_speed, max_forward_speed * throttle, engine_accel * delta)
	elif throttle < -0.05:
		if forward_speed > 0.5:
			forward_speed = move_toward(forward_speed, 0.0, brake_decel * delta)
		else:
			forward_speed = move_toward(forward_speed, -max_reverse_speed * absf(throttle), engine_accel * 0.65 * delta)
	else:
		forward_speed = move_toward(forward_speed, 0.0, coast_decel * delta)

	if forward_speed > 0.25:
		_gear_label = "D"
	elif forward_speed < -0.25:
		_gear_label = "R"
	else:
		_gear_label = "D" if throttle >= 0.0 else "R"

	_move_vehicle(steer, delta)


func _move_vehicle(steer: float, delta: float) -> void:
	if absf(forward_speed) > 0.2 and absf(steer) > 0.01:
		var speed_ratio: float = clampf(absf(forward_speed) / 6.0, 0.2, 1.0)
		var high_speed_damp: float = lerpf(1.0, 0.58, clampf(absf(forward_speed) / max_forward_speed, 0.0, 1.0))
		var dir_sign: float = 1.0 if forward_speed >= 0.0 else -1.0
		rotation.y += steer * steer_speed_rad * speed_ratio * high_speed_damp * dir_sign * delta

	var move_dir: Vector3 = -global_transform.basis.z
	if forward_speed > 0.05 and _front_ray != null:
		_front_ray.target_position = Vector3(0.0, 0.0, -(half_length + 0.45))
		_front_ray.force_raycast_update()
		if _front_ray.is_colliding():
			forward_speed = 0.0
	elif forward_speed < -0.05 and _rear_ray != null:
		_rear_ray.target_position = Vector3(0.0, 0.0, half_length + 0.45)
		_rear_ray.force_raycast_update()
		if _rear_ray.is_colliding():
			forward_speed = 0.0

	global_position += move_dir * forward_speed * delta

	if _ground_ray != null:
		_ground_ray.force_raycast_update()
		if _ground_ray.is_colliding():
			global_position.y = _ground_ray.get_collision_point().y + ride_height

	# Visual chassis body roll & wheel animations.
	_steer_visual_angle = lerpf(_steer_visual_angle, steer * 0.42, delta * 10.0)
	if _chassis_visual != null:
		var roll_target: float = steer * clampf(absf(forward_speed) / max_forward_speed, 0.0, 1.0) * 0.06
		_chassis_visual.rotation.z = lerpf(_chassis_visual.rotation.z, roll_target, delta * 7.0)

	var spin: float = (forward_speed / maxf(wheel_radius, 0.1)) * delta
	for w: Node3D in [_front_left_wheel, _front_right_wheel]:
		if w != null:
			w.rotation.y = _steer_visual_angle
			w.rotate_object_local(Vector3.RIGHT, -spin)
	for w: Node3D in [_rear_left_wheel, _rear_right_wheel]:
		if w != null:
			w.rotate_object_local(Vector3.RIGHT, -spin)


func _apply_camera_state() -> void:
	if not is_occupied():
		return
	if _hood_cam != null:
		_hood_cam.current = is_hood_camera
	if _chase_cam != null:
		_chase_cam.current = not is_hood_camera


func _on_enter_interacted(actor: Node3D) -> void:
	if can_enter(actor) and actor.has_method(&"enter_vehicle"):
		actor.call(&"enter_vehicle", self)
