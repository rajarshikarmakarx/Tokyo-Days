class_name LevelCrossingController
extends Node3D
## Japanese fumikiri railway crossing with flashing lights, barrier gates, and periodic train pass-through.

@export var train_interval_seconds: float = 28.0
@export var gate_closed_duration: float = 7.5

var gate_closed: bool = false

var _cycle_timer: float = 0.0
var _flash_timer: float = 0.0

@onready var _gate_arm_a: Node3D = $GateArmA
@onready var _gate_arm_b: Node3D = $GateArmB
@onready var _lamp_left: MeshInstance3D = $LampLeft
@onready var _lamp_right: MeshInstance3D = $LampRight
@onready var _train_node: Node3D = get_node_or_null("PassingTrain") as Node3D


func _ready() -> void:
	add_to_group(&"level_crossing")
	_apply_gate_pose(1.0)


func _process(delta: float) -> void:
	_cycle_timer = fposmod(_cycle_timer + delta, train_interval_seconds)
	var window_start: float = train_interval_seconds - gate_closed_duration
	var should_close: bool = _cycle_timer >= window_start

	if should_close != gate_closed:
		gate_closed = should_close
		_animate_gates(gate_closed)

	if gate_closed:
		_flash_timer += delta * 6.0
		var left_on: bool = sin(_flash_timer) >= 0.0
		_set_lamp(_lamp_left, left_on)
		_set_lamp(_lamp_right, not left_on)

		if _train_node != null:
			var t: float = clampf((_cycle_timer - window_start) / gate_closed_duration, 0.0, 1.0)
			_train_node.visible = t > 0.15 and t < 0.85
			_train_node.position.z = lerpf(-55.0, 55.0, t)
	else:
		_set_lamp(_lamp_left, false)
		_set_lamp(_lamp_right, false)
		if _train_node != null:
			_train_node.visible = false


func is_gate_closed() -> bool:
	return gate_closed


func _animate_gates(closed: bool) -> void:
	var target_z: float = 0.0 if closed else deg_to_rad(82.0)
	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC)
	if _gate_arm_a != null:
		tween.tween_property(_gate_arm_a, "rotation:z", target_z, 1.1)
	if _gate_arm_b != null:
		tween.tween_property(_gate_arm_b, "rotation:z", -target_z, 1.1)


func _apply_gate_pose(open_frac: float) -> void:
	var ang: float = deg_to_rad(82.0) * open_frac
	if _gate_arm_a != null:
		_gate_arm_a.rotation.z = ang
	if _gate_arm_b != null:
		_gate_arm_b.rotation.z = -ang


func _set_lamp(mesh: MeshInstance3D, lit: bool) -> void:
	if mesh == null:
		return
	var mat: StandardMaterial3D = mesh.material_override as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mesh.material_override = mat
	mat.albedo_color = Color(1.0, 0.2, 0.2) if lit else Color(0.25, 0.12, 0.12)
	mat.emission_enabled = lit
	mat.emission = Color(1.0, 0.2, 0.2)
	mat.emission_energy_multiplier = 2.6 if lit else 0.0
