class_name LevelCrossingController
extends Node3D
## Japanese fumikiri railway crossing synced to SuburbanTrain proximity.

@export var warning_distance_z: float = 28.0

var gate_closed: bool = false
var _flash_timer: float = 0.0

@onready var _gate_arm_a: Node3D = $GateArmA
@onready var _gate_arm_b: Node3D = $GateArmB
@onready var _lamp_left: MeshInstance3D = $LampLeft
@onready var _lamp_right: MeshInstance3D = $LampRight
@onready var _train_node: Node3D = get_node_or_null("PassingTrain") as Node3D


func _ready() -> void:
	add_to_group(&"level_crossing")
	_apply_gate_pose(1.0)
	if _train_node != null:
		_train_node.visible = false


func _process(delta: float) -> void:
	var should_close: bool = false
	for train: Node in get_tree().get_nodes_in_group(&"suburban_train"):
		if train is Node3D:
			var dist_z: float = absf((train as Node3D).global_position.z - global_position.z)
			if dist_z < warning_distance_z:
				should_close = true
				break

	if should_close != gate_closed:
		gate_closed = should_close
		_animate_gates(gate_closed)

	if gate_closed:
		_flash_timer += delta * 6.0
		var left_on: bool = sin(_flash_timer) >= 0.0
		_set_lamp(_lamp_left, left_on)
		_set_lamp(_lamp_right, not left_on)
	else:
		_set_lamp(_lamp_left, false)
		_set_lamp(_lamp_right, false)


func is_gate_closed() -> bool:
	return gate_closed


func _animate_gates(closed: bool) -> void:
	var target_z: float = 0.0 if closed else deg_to_rad(82.0)
	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC)
	if _gate_arm_a != null:
		tween.tween_property(_gate_arm_a, "rotation:z", target_z, 1.0)
	if _gate_arm_b != null:
		tween.tween_property(_gate_arm_b, "rotation:z", -target_z, 1.0)


func _apply_gate_pose(open_frac: float) -> void:
	var ang: float = deg_to_rad(82.0) * open_frac
	if _gate_arm_a != null:
		_gate_arm_a.rotation.z = ang
	if _gate_arm_b != null:
		_gate_arm_b.rotation.z = -ang


func _set_lamp(mesh: MeshInstance3D, lit: bool) -> void:
	if mesh == null:
		return
	var mat: ShaderMaterial = mesh.material_override as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/voxel_lit.gdshader") as Shader
		mat.set_shader_parameter(&"use_atlas", false)
		mat.set_shader_parameter(&"use_vertex_ao", false)
		mat.set_shader_parameter(&"roughness_val", 0.35)
		mesh.material_override = mat
	var col := Color(1.0, 0.2, 0.2)
	mat.set_shader_parameter(&"albedo_color", col if lit else Color(0.22, 0.1, 0.1))
	mat.set_shader_parameter(&"emission_color", col)
	mat.set_shader_parameter(&"emission_energy", 2.6 if lit else 0.0)
