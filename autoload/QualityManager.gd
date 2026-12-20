extends Node
## Manages Low / Medium / High / Ultra shader-pack quality presets.

enum QualityPreset {
	LOW,
	MEDIUM,
	HIGH,
	ULTRA,
}

const PRESET_NAMES: Array[StringName] = [&"low", &"medium", &"high", &"ultra"]

var current_preset: QualityPreset = QualityPreset.HIGH
var _world_env: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null


func register_environment(world_env: WorldEnvironment, sun_light: DirectionalLight3D) -> void:
	_world_env = world_env
	_sun_light = sun_light
	apply_preset(current_preset)


func get_preset_name() -> StringName:
	return PRESET_NAMES[int(current_preset)]


func set_preset_by_name(preset_name: StringName) -> void:
	var idx: int = PRESET_NAMES.find(preset_name)
	if idx != -1:
		apply_preset(idx as QualityPreset)


func apply_preset(preset: QualityPreset) -> void:
	current_preset = preset
	var vp: Viewport = get_viewport()

	if vp != null:
		match preset:
			QualityPreset.LOW:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.use_taa = false
			QualityPreset.MEDIUM:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.use_taa = false
			QualityPreset.HIGH:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.use_taa = false
			QualityPreset.ULTRA:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.use_taa = true

	if _sun_light != null:
		match preset:
			QualityPreset.LOW:
				_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				_sun_light.directional_shadow_max_distance = 75.0
			QualityPreset.MEDIUM:
				_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				_sun_light.directional_shadow_max_distance = 120.0
			QualityPreset.HIGH, QualityPreset.ULTRA:
				_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
				_sun_light.directional_shadow_max_distance = 160.0

	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.glow_enabled = true
		env.glow_hdr_threshold = 1.05
		env.glow_intensity = 0.72
		env.glow_bloom = 0.14

		match preset:
			QualityPreset.LOW:
				env.sdfgi_enabled = false
				env.ssao_enabled = false
				env.ssil_enabled = false
				env.ssr_enabled = false
				env.volumetric_fog_enabled = false
			QualityPreset.MEDIUM:
				env.sdfgi_enabled = false
				env.ssao_enabled = true
				env.ssil_enabled = false
				env.ssr_enabled = true
				env.ssr_max_steps = 24
				env.volumetric_fog_enabled = true
				env.volumetric_fog_density = 0.008
			QualityPreset.HIGH:
				env.sdfgi_enabled = true
				env.sdfgi_use_occlusion = true
				env.ssao_enabled = true
				env.ssil_enabled = false
				env.ssr_enabled = true
				env.ssr_max_steps = 40
				env.volumetric_fog_enabled = true
				env.volumetric_fog_density = 0.011
			QualityPreset.ULTRA:
				env.sdfgi_enabled = true
				env.sdfgi_use_occlusion = true
				env.ssao_enabled = true
				env.ssil_enabled = true
				env.ssr_enabled = true
				env.ssr_max_steps = 64
				env.volumetric_fog_enabled = true
				env.volumetric_fog_density = 0.013
