class_name WeatherController
extends Node3D
## Drives GPU rain particles around the active camera and adjusts sky/fog for clouds & rain.

@onready var _rain_particles: GPUParticles3D = $RainParticles
@onready var _snow_particles: GPUParticles3D = get_node_or_null("SnowParticles") as GPUParticles3D

var _sky_rig: Node3D = null


func _ready() -> void:
	GameEvents.weather_blend_updated.connect(_on_weather_blend_updated)
	_apply_blend(WeatherManager.rain_intensity, WeatherManager.cloud_coverage)


func _process(_delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		if _rain_particles != null:
			_rain_particles.global_position = cam.global_position + Vector3(0.0, 11.0, 0.0)
		if _snow_particles != null:
			_snow_particles.global_position = cam.global_position + Vector3(0.0, 9.0, 0.0)


func _on_weather_blend_updated(rain_intensity: float, cloud_coverage: float) -> void:
	_apply_blend(rain_intensity, cloud_coverage)


func _apply_blend(rain_intensity: float, cloud_coverage: float) -> void:
	var snow_intensity: float = WeatherManager.snow_intensity
	if _rain_particles != null:
		_rain_particles.emitting = rain_intensity > 0.08
		_rain_particles.amount_ratio = clampf(rain_intensity, 0.05, 1.0)
	if _snow_particles != null:
		_snow_particles.emitting = snow_intensity > 0.08
		_snow_particles.amount_ratio = clampf(snow_intensity, 0.05, 1.0)

	if _sky_rig == null:
		_sky_rig = get_tree().current_scene.get_node_or_null("SkyLightingRig") as Node3D
	if _sky_rig != null:
		var world_env: WorldEnvironment = _sky_rig.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if world_env != null and world_env.environment != null:
			world_env.environment.fog_density = lerpf(0.0022, 0.0085, maxf(maxf(rain_intensity, snow_intensity * 0.7), cloud_coverage * 0.45))
			world_env.environment.ambient_light_energy = lerpf(0.55, 0.34, cloud_coverage * 0.7)
