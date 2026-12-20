class_name NightLightController
extends Node3D
## Toggles emissive meshes at night and budgets real Point/Spot Light3D nodes to the nearest N sources.

const MAX_LIGHTS_BY_QUALITY: Dictionary = {
	0: 4,
	1: 8,
	2: 14,
	3: 24,
}
const BUDGET_UPDATE_INTERVAL_MS: int = 150

static var _registry: Array[NightLightController] = []
static var _last_budget_ms: int = -1000
static var _last_active_real_lights: int = 0

@export var lights_to_toggle: Array[Light3D] = []
@export var emissive_meshes: Array[MeshInstance3D] = []
@export var night_emission_energy: float = 2.0
@export var night_emission_color: Color = Color(1.0, 0.84, 0.5, 1.0)
@export var light_priority_meters: float = 0.0

var _is_night_active: bool = false
var _budget_allowed: bool = true


func _ready() -> void:
	if not _registry.has(self):
		_registry.append(self)
	GameEvents.day_phase_changed.connect(_on_day_phase_changed)
	_apply_state(TimeManager.is_night_lights_active())


func _exit_tree() -> void:
	_registry.erase(self)


func _process(_delta: float) -> void:
	if not _is_night_active or lights_to_toggle.is_empty():
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_budget_ms >= BUDGET_UPDATE_INTERVAL_MS:
		_last_budget_ms = now_ms
		_update_light_budget()


func _on_day_phase_changed(_phase: StringName) -> void:
	_apply_state(TimeManager.is_night_lights_active())


func _apply_state(active: bool) -> void:
	_is_night_active = active
	for mesh_inst: MeshInstance3D in emissive_meshes:
		if not is_instance_valid(mesh_inst):
			continue
		if mesh_inst.has_method(&"set_glow_active"):
			mesh_inst.call(&"set_glow_active", active, night_emission_energy, night_emission_color)
			continue
		var mat: Material = mesh_inst.get_active_material(0)
		if mat is ShaderMaterial:
			var smat: ShaderMaterial = mat as ShaderMaterial
			smat.set_shader_parameter(&"emission_energy", night_emission_energy if active else 0.0)
			smat.set_shader_parameter(&"emission_color", night_emission_color)
		elif mat is StandardMaterial3D:
			var std: StandardMaterial3D = mat as StandardMaterial3D
			std.emission_enabled = active
			std.emission = night_emission_color
			std.emission_energy_multiplier = night_emission_energy if active else 0.0

	if not active:
		_budget_allowed = false
		_sync_light_nodes()
	else:
		_update_light_budget()


func _sync_light_nodes() -> void:
	var show_lights: bool = _is_night_active and _budget_allowed
	for light: Light3D in lights_to_toggle:
		if is_instance_valid(light):
			light.visible = show_lights


static func get_active_real_light_count() -> int:
	return _last_active_real_lights


func _update_light_budget() -> void:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return
	var cam: Camera3D = tree.root.get_viewport().get_camera_3d()
	var ref_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
	var max_lights: int = int(MAX_LIGHTS_BY_QUALITY.get(int(QualityManager.current_preset), 12))

	var candidates: Array[Dictionary] = []
	for i: int in range(_registry.size() - 1, -1, -1):
		var ctrl: NightLightController = _registry[i]
		if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
			_registry.remove_at(i)
			continue
		if not ctrl._is_night_active or ctrl.lights_to_toggle.is_empty():
			ctrl._budget_allowed = false
			ctrl._sync_light_nodes()
			continue
		var score: float = ctrl.global_position.distance_to(ref_pos) - ctrl.light_priority_meters
		candidates.append({"ctrl": ctrl, "score": score})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) < float(b["score"])
	)

	var used: int = 0
	for entry: Dictionary in candidates:
		var ctrl: NightLightController = entry["ctrl"] as NightLightController
		var valid_count: int = 0
		for light: Light3D in ctrl.lights_to_toggle:
			if is_instance_valid(light):
				valid_count += 1
		var allow: bool = (used + valid_count) <= max_lights or used == 0
		ctrl._budget_allowed = allow
		ctrl._sync_light_nodes()
		if allow:
			used += valid_count
	_last_active_real_lights = used
