class_name NPCAgent
extends CharacterBody3D
## Autonomous neighborhood pedestrian with NavigationAgent3D, crossing checks, and dialogue reactions.

const CharacterRigVisualScript := preload("res://core/characters/CharacterRigVisual.gd")

@export var archetype: StringName = &"resident" ## resident, student, dog_walker, shopper
@export var display_name: String = "Neighbor"
@export var walk_speed: float = 1.85
@export var waypoints: Array[Vector3] = []

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float
var _waypoint_index: int = 0
var _pause_timer: float = 0.0
var _rig_visual: CharacterRigVisualScript = null

@onready var _nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var _visual_root: Node3D = $VisualRoot
@onready var _talk_interactable: Interactable = $TalkInteractable
@onready var _shirt_mesh: MeshInstance3D = get_node_or_null("VisualRoot/PedestrianBody/Torso") as MeshInstance3D
@onready var _dog_node: Node3D = get_node_or_null("VisualRoot/DogCompanion") as Node3D


func _ready() -> void:
	collision_layer = 1 << 2 # Layer 3 = NPC
	collision_mask = (1 << 0) | (1 << 1) | (1 << 3)
	_nav_agent.avoidance_enabled = true
	_nav_agent.radius = 0.45
	_nav_agent.max_speed = walk_speed
	_nav_agent.path_desired_distance = 0.8
	_nav_agent.target_desired_distance = 1.0
	_nav_agent.velocity_computed.connect(_on_velocity_computed)

	_apply_archetype_visuals()
	_talk_interactable.prompt_label = "Talk to %s" % display_name
	_talk_interactable.interacted.connect(_on_interacted)

	if not waypoints.is_empty():
		call_deferred(&"_advance_to_current_waypoint")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	if _pause_timer > 0.0:
		_pause_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		move_and_slide()
		return

	if _is_blocked_by_crossing():
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if waypoints.is_empty():
		move_and_slide()
		return

	if _nav_agent.is_navigation_finished():
		_waypoint_index = (_waypoint_index + 1) % waypoints.size()
		_pause_timer = randf_range(0.5, 2.0)
		_advance_to_current_waypoint()
		move_and_slide()
		return

	var next_pos: Vector3 = _nav_agent.get_next_path_position()
	var dir: Vector3 = next_pos - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.01:
		# Fallback if navmesh has not finished baking yet.
		dir = waypoints[_waypoint_index] - global_position
		dir.y = 0.0
		if dir.length() < 1.2:
			_waypoint_index = (_waypoint_index + 1) % waypoints.size()
			_advance_to_current_waypoint()

	var desired_vel: Vector3 = dir.normalized() * walk_speed
	_nav_agent.set_velocity(desired_vel)


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	velocity.x = safe_velocity.x
	velocity.z = safe_velocity.z
	move_and_slide()

	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	if horiz.length() > 0.15:
		var target_yaw: float = atan2(-horiz.x, -horiz.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 0.15)
	if _rig_visual != null:
		_rig_visual.update_pose(horiz.length(), false, false, get_physics_process_delta_time())


func _advance_to_current_waypoint() -> void:
	if not waypoints.is_empty():
		_nav_agent.target_position = waypoints[_waypoint_index]


func _is_blocked_by_crossing() -> bool:
	for crossing: Node in get_tree().get_nodes_in_group(&"level_crossing"):
		if crossing is Node3D and crossing.has_method(&"is_gate_closed"):
			if bool(crossing.call(&"is_gate_closed")) and global_position.distance_to((crossing as Node3D).global_position) < 6.5:
				return true
	return false


func _apply_archetype_visuals() -> void:
	var shirt_col := Color(0.45, 0.62, 0.82)
	match archetype:
		&"student":
			display_name = "Student"
			shirt_col = Color(0.22, 0.3, 0.52)
			walk_speed = 2.15
		&"dog_walker":
			display_name = "Dog Walker"
			shirt_col = Color(0.58, 0.72, 0.48)
			walk_speed = 1.65
		&"shopper":
			display_name = "Shopper"
			shirt_col = Color(0.84, 0.56, 0.48)
			walk_speed = 1.75
		_:
			display_name = "Neighbor"

	if _shirt_mesh != null:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/voxel_lit.gdshader") as Shader
		mat.set_shader_parameter(&"albedo_color", shirt_col)
		mat.set_shader_parameter(&"roughness_val", 0.78)
		mat.set_shader_parameter(&"use_atlas", false)
		mat.set_shader_parameter(&"use_vertex_ao", false)
		_shirt_mesh.material_override = mat
	if _dog_node != null:
		_dog_node.visible = (archetype == &"dog_walker")


func _on_interacted(actor: Node3D) -> void:
	_pause_timer = 3.5
	var dir: Vector3 = actor.global_position - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)

	var line: String = "Nice day for a walk around the neighborhood."
	match archetype:
		&"student":
			line = "Heading past the schoolyard—catch you later!"
		&"dog_walker":
			line = "My dog loves walking along the canal and park."
		&"shopper":
			line = "Goda Shouten and the Konbini always have fresh snacks."

	GameEvents.dialogue_line_requested.emit(display_name, line, 3.5)
