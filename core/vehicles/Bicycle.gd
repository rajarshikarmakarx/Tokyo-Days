class_name Bicycle
extends Drivable
## Rideable neighborhood bicycle with coasting, speed-scaled steering, turn lean, and wheel spin.

const VoxelPuffEmitterScript := preload("res://world/environment/VoxelPuffEmitter.gd")

@export var max_speed: float = 9.5
@export var max_reverse_speed: float = 2.2
@export var pedal_accel: float = 9.5
@export var brake_decel: float = 15.0
@export var coast_decel: float = 2.2
@export var turn_rate: float = 2.1

var forward_speed: float = 0.0
var _wheel_puffs: GPUParticles3D = null

@onready var _visual_root: Node3D = $VisualRoot
@onready var _front_wheel: MeshInstance3D = $VisualRoot/FrontWheel
@onready var _rear_wheel: MeshInstance3D = $VisualRoot/RearWheel
@onready var _seat_marker: Marker3D = $SeatMarker
@onready var _mount_interactable: Interactable = $MountInteractable
@onready var _ground_ray: RayCast3D = $GroundRay
@onready var _obstacle_ray: RayCast3D = $ObstacleRay


func _ready() -> void:
	vehicle_type = &"bicycle"
	display_name = "Neighborhood Bicycle"
	motorized = false

	_mount_interactable.prompt_label = "Ride Bicycle"
	_mount_interactable.interacted.connect(_on_mount_interacted)
	SaveManager.register_vehicle(self)
	_wheel_puffs = VoxelPuffEmitterScript.attach_dust_puff(self, Vector3(0.0, 0.06, 0.56), 0.09)


func _exit_tree() -> void:
	SaveManager.unregister_vehicle(self)


func _physics_process(delta: float) -> void:
	# Apply coasting deceleration even after dismounting.
	if not is_occupied() and absf(forward_speed) > 0.01:
		forward_speed = move_toward(forward_speed, 0.0, coast_decel * 1.8 * delta)
		_advance_bicycle(0.0, delta)


func can_enter(_actor: Node3D) -> bool:
	return not is_occupied()


func get_seat_transform() -> Transform3D:
	return _seat_marker.global_transform if _seat_marker != null else global_transform


func get_speed_kmh() -> float:
	return absf(forward_speed) * 3.6


func apply_driver_input(throttle: float, steer: float, handbrake: bool, delta: float) -> void:
	if handbrake:
		forward_speed = move_toward(forward_speed, 0.0, brake_decel * delta)
	elif throttle > 0.05:
		forward_speed = move_toward(forward_speed, max_speed * throttle, pedal_accel * delta)
	elif throttle < -0.05:
		if forward_speed > 0.3:
			forward_speed = move_toward(forward_speed, 0.0, brake_decel * delta)
		else:
			forward_speed = move_toward(forward_speed, -max_reverse_speed, pedal_accel * 0.6 * delta)
	else:
		forward_speed = move_toward(forward_speed, 0.0, coast_decel * delta)

	_advance_bicycle(steer, delta)


func _advance_bicycle(steer: float, delta: float) -> void:
	if absf(forward_speed) > 0.15 and absf(steer) > 0.01:
		var speed_factor: float = clampf(absf(forward_speed) / 3.5, 0.25, 1.0)
		var dir_sign: float = 1.0 if forward_speed >= 0.0 else -1.0
		rotation.y += steer * turn_rate * speed_factor * dir_sign * delta

	var forward_dir: Vector3 = -global_transform.basis.z
	if forward_speed < 0.0:
		forward_dir = -forward_dir

	if _obstacle_ray != null:
		_obstacle_ray.target_position = Vector3(0.0, 0.0, -0.95 if forward_speed >= 0.0 else 0.95)
		_obstacle_ray.force_raycast_update()
		if _obstacle_ray.is_colliding():
			forward_speed = 0.0

	global_position += forward_dir * forward_speed * delta

	if _ground_ray != null:
		_ground_ray.force_raycast_update()
		if _ground_ray.is_colliding():
			global_position.y = _ground_ray.get_collision_point().y

	# Visual turn lean and wheel spin.
	var target_lean: float = steer * clampf(absf(forward_speed) / max_speed, 0.0, 1.0) * 0.26
	_visual_root.rotation.z = lerpf(_visual_root.rotation.z, target_lean, delta * 8.0)

	var wheel_spin: float = (forward_speed / 0.34) * delta
	if _front_wheel != null:
		_front_wheel.rotate_x(-wheel_spin)
	if _rear_wheel != null:
		_rear_wheel.rotate_x(-wheel_spin)
	if _wheel_puffs != null:
		_wheel_puffs.emitting = absf(forward_speed) > 2.2


func _on_mount_interacted(actor: Node3D) -> void:
	if can_enter(actor) and actor.has_method(&"enter_vehicle"):
		actor.call(&"enter_vehicle", self)
