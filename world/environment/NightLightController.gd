class_name NightLightController
extends Node3D
## Toggles emissive window/lamp materials and Point/Spot lights based on TimeManager dusk/night state.

@export var lights_to_toggle: Array[Light3D] = []
@export var emissive_meshes: Array[MeshInstance3D] = []
@export var night_emission_energy: float = 2.0
@export var night_emission_color: Color = Color(1.0, 0.84, 0.5, 1.0)


func _ready() -> void:
	GameEvents.day_phase_changed.connect(_on_day_phase_changed)
	_apply_state(TimeManager.is_night_lights_active())


func _on_day_phase_changed(_phase: StringName) -> void:
	_apply_state(TimeManager.is_night_lights_active())


func _apply_state(active: bool) -> void:
	for light: Light3D in lights_to_toggle:
		if is_instance_valid(light):
			light.visible = active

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
