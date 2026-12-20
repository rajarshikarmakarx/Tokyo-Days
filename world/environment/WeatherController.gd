class_name WeatherController
extends Node3D
## Drives GPU rain particles around the active camera and adjusts sky/fog for clouds & rain.

@onready var _rain_particles: GPUParticles3D = $RainParticles
@onready var _snow_particles: GPUParticles3D = get_node_or_null("SnowParticles") as GPUParticles3D

var _sky_rig: Node3D = null


func _ready() -> void:
	GameEvents.weather_blend_updated.connect(_on_weather_blend_updated)
	GameEvents.season_changed.connect(_on_season_changed)
	_apply_blend(WeatherManager.rain_intensity, WeatherManager.cloud_coverage)
	_sync_season_global(SeasonManager.current_season)


func _on_season_changed(new_season: StringName, _day: int) -> void:
	_sync_season_global(new_season)


func _sync_season_global(season_id: StringName) -> void:
	var idx: int = SeasonManager.SEASONS_ORDER.find(season_id)
	RenderingServer.global_shader_parameter_set(&"voxel_season_index", maxi(idx, 0))


func _process(_delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		if _rain_particles != null:
			_rain_particles.global_position = cam.global_position + Vector3(0.0, 11.0, 0.0)
		if _snow_particles != null:
			_snow_particles.global_position = cam.global_position + Vector3(0.0, 9.0, 0.0)


func _on_weather_blend_updated(rain_intensity: float, cloud_coverage: float) -> void:
	_apply_blend(rain_intensity, cloud_coverage)


func _apply_blend(rain_intensity: float, _cloud_coverage: float) -> void:
	var snow_intensity: float = WeatherManager.snow_intensity
	RenderingServer.global_shader_parameter_set(&"voxel_wetness", rain_intensity)
	RenderingServer.global_shader_parameter_set(&"voxel_snow_cover", snow_intensity)

	if _rain_particles != null:
		_rain_particles.emitting = rain_intensity > 0.08
		_rain_particles.amount_ratio = clampf(rain_intensity, 0.05, 1.0)
	if _snow_particles != null:
		_snow_particles.emitting = snow_intensity > 0.08
		_snow_particles.amount_ratio = clampf(snow_intensity, 0.05, 1.0)
