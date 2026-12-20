class_name TrafficLightController
extends Node3D
## Deterministic traffic signal controller (Green -> Yellow -> Red) for LHT intersections.

enum SignalState {
	GREEN,
	YELLOW,
	RED,
}

@export var green_duration: float = 10.0
@export var yellow_duration: float = 3.0
@export var red_duration: float = 10.0
@export var start_offset_seconds: float = 0.0

var current_state: SignalState = SignalState.GREEN
var _timer: float = 0.0

@onready var _red_lamp: MeshInstance3D = $RedLamp
@onready var _yellow_lamp: MeshInstance3D = $YellowLamp
@onready var _green_lamp: MeshInstance3D = $GreenLamp


func _ready() -> void:
	add_to_group(&"traffic_light")
	_timer = start_offset_seconds
	_evaluate_state()


func _process(delta: float) -> void:
	var cycle_len: float = green_duration + yellow_duration + red_duration
	_timer = fposmod(_timer + delta, cycle_len)
	_evaluate_state()


func is_green() -> bool:
	return current_state == SignalState.GREEN


func is_stop_required() -> bool:
	return current_state == SignalState.RED or current_state == SignalState.YELLOW


func _evaluate_state() -> void:
	var next_state: SignalState = SignalState.RED
	if _timer < green_duration:
		next_state = SignalState.GREEN
	elif _timer < green_duration + yellow_duration:
		next_state = SignalState.YELLOW

	if next_state != current_state or not is_inside_tree():
		current_state = next_state
	_update_lamps()


func _update_lamps() -> void:
	_set_lamp(_red_lamp, current_state == SignalState.RED, Color(1.0, 0.2, 0.2))
	_set_lamp(_yellow_lamp, current_state == SignalState.YELLOW, Color(1.0, 0.82, 0.2))
	_set_lamp(_green_lamp, current_state == SignalState.GREEN, Color(0.22, 0.92, 0.42))


func _set_lamp(mesh: MeshInstance3D, lit: bool, col: Color) -> void:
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
	mat.set_shader_parameter(&"albedo_color", col if lit else Color(0.14, 0.14, 0.16))
	mat.set_shader_parameter(&"emission_color", col)
	mat.set_shader_parameter(&"emission_energy", 2.4 if lit else 0.0)
