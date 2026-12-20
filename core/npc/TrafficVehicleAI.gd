class_name TrafficVehicleAI
extends Node3D
## Left-hand-traffic ambient AI vehicle obeying road waypoints, traffic lights, and fumikiri gates.

@export var cruise_speed: float = 8.5
@export var body_color: Color = Color(0.86, 0.88, 0.9)
@export var waypoints: Array[Vector3] = []

var _wp_index: int = 0
var _current_speed: float = 0.0

@onready var _front_ray: RayCast3D = $FrontRay
@onready var _body_mesh: MeshInstance3D = $BodyMesh


func _ready() -> void:
	if _body_mesh != null:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/voxel_lit.gdshader") as Shader
		mat.set_shader_parameter(&"albedo_color", body_color)
		mat.set_shader_parameter(&"roughness_val", 0.16)
		mat.set_shader_parameter(&"use_atlas", false)
		mat.set_shader_parameter(&"use_vertex_ao", false)
		_body_mesh.material_override = mat
	if not waypoints.is_empty():
		global_position = waypoints[0]
		if waypoints.size() > 1:
			look_at(Vector3(waypoints[1].x, global_position.y, waypoints[1].z), Vector3.UP)


func _physics_process(delta: float) -> void:
	if waypoints.size() < 2:
		return

	var target: Vector3 = waypoints[_wp_index]
	var to_target: Vector3 = target - global_position
	to_target.y = 0.0
	if to_target.length() < 2.2:
		_wp_index = (_wp_index + 1) % waypoints.size()
		target = waypoints[_wp_index]
		to_target = target - global_position
		to_target.y = 0.0

	var blocked: bool = _check_obstacles_and_signals()
	var desired_speed: float = 0.0 if blocked else cruise_speed
	_current_speed = move_toward(_current_speed, desired_speed, 12.0 * delta)

	if to_target.length_squared() > 0.01 and _current_speed > 0.1:
		var target_yaw: float = atan2(-to_target.x, -to_target.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 5.5 * delta)

	global_position += (-global_transform.basis.z) * _current_speed * delta


func _check_obstacles_and_signals() -> bool:
	if _front_ray != null:
		_front_ray.force_raycast_update()
		if _front_ray.is_colliding():
			return true

	for crossing: Node in get_tree().get_nodes_in_group(&"level_crossing"):
		if crossing is Node3D and crossing.has_method(&"is_gate_closed"):
			if bool(crossing.call(&"is_gate_closed")) and global_position.distance_to((crossing as Node3D).global_position) < 9.0:
				return true

	for tl: Node in get_tree().get_nodes_in_group(&"traffic_light"):
		if tl is Node3D and tl.has_method(&"is_stop_required"):
			if bool(tl.call(&"is_stop_required")) and global_position.distance_to((tl as Node3D).global_position) < 9.5:
				return true

	return false
