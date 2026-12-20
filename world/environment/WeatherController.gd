class_name WeatherController
extends Node3D
## Drives blocky rain, splashes, seasonal flakes/petals/leaves, and ambient dusk fireflies/dust motes.

@onready var _rain_particles: GPUParticles3D = $RainParticles
@onready var _splash_particles: GPUParticles3D = get_node_or_null("RainSplashParticles") as GPUParticles3D
@onready var _snow_particles: GPUParticles3D = get_node_or_null("SnowParticles") as GPUParticles3D
@onready var _petal_particles: GPUParticles3D = get_node_or_null("CherryPetalParticles") as GPUParticles3D
@onready var _leaf_particles: GPUParticles3D = get_node_or_null("AutumnLeafParticles") as GPUParticles3D
@onready var _firefly_particles: GPUParticles3D = get_node_or_null("FireflyParticles") as GPUParticles3D
@onready var _dust_particles: GPUParticles3D = get_node_or_null("DustMoteParticles") as GPUParticles3D


func _ready() -> void:
	GameEvents.weather_blend_updated.connect(_on_weather_blend_updated)
	GameEvents.season_changed.connect(_on_season_changed)
	GameEvents.time_changed.connect(_on_time_changed)
	_apply_blend(WeatherManager.rain_intensity, WeatherManager.cloud_coverage)
	_sync_season_global(SeasonManager.current_season)
	_update_ambient_particles()


func _on_season_changed(new_season: StringName, _day: int) -> void:
	_sync_season_global(new_season)
	_update_ambient_particles()


func _on_time_changed(_hour: int, _minute: int, _total_minutes: float) -> void:
	_update_ambient_particles()


func _sync_season_global(season_id: StringName) -> void:
	var idx: int = SeasonManager.SEASONS_ORDER.find(season_id)
	RenderingServer.global_shader_parameter_set(&"voxel_season_index", maxi(idx, 0))


func _process(_delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var base: Vector3 = cam.global_position
		if _rain_particles != null:
			_rain_particles.global_position = base + Vector3(0.0, 11.0, 0.0)
		if _splash_particles != null:
			_splash_particles.global_position = Vector3(base.x, 0.06, base.z)
		if _snow_particles != null:
			_snow_particles.global_position = base + Vector3(0.0, 5.5, 0.0)
		if _petal_particles != null:
			_petal_particles.global_position = base + Vector3(0.0, 4.5, 0.0)
		if _leaf_particles != null:
			_leaf_particles.global_position = base + Vector3(0.0, 4.5, 0.0)
		if _firefly_particles != null:
			_firefly_particles.global_position = Vector3(base.x, 1.6, base.z)
		if _dust_particles != null:
			_dust_particles.global_position = Vector3(base.x, 2.2, base.z)


func _on_weather_blend_updated(rain_intensity: float, cloud_coverage: float) -> void:
	_apply_blend(rain_intensity, cloud_coverage)
	_update_ambient_particles()


func _apply_blend(rain_intensity: float, _cloud_coverage: float) -> void:
	var snow_intensity: float = WeatherManager.snow_intensity
	RenderingServer.global_shader_parameter_set(&"voxel_wetness", rain_intensity)
	RenderingServer.global_shader_parameter_set(&"voxel_snow_cover", snow_intensity)

	if _rain_particles != null:
		_rain_particles.emitting = rain_intensity > 0.08
		_rain_particles.amount_ratio = clampf(rain_intensity, 0.05, 1.0)
	if _splash_particles != null:
		_splash_particles.emitting = rain_intensity > 0.12
		_splash_particles.amount_ratio = clampf(rain_intensity, 0.1, 1.0)
	if _snow_particles != null:
		_snow_particles.emitting = snow_intensity > 0.08
		_snow_particles.amount_ratio = clampf(snow_intensity, 0.05, 1.0)


func _update_ambient_particles() -> void:
	var season: StringName = SeasonManager.current_season
	var rain: float = WeatherManager.rain_intensity
	var snow: float = WeatherManager.snow_intensity
	var hour: float = TimeManager.current_minutes / 60.0
	var is_dusk_or_night: bool = (hour >= 17.5 or hour <= 5.0)
	var is_sunlit_day: bool = (hour >= 7.5 and hour <= 17.2 and rain < 0.2 and snow < 0.2)

	if _petal_particles != null:
		_petal_particles.emitting = (season == SeasonManager.SEASON_SPRING and rain < 0.25)
	if _leaf_particles != null:
		_leaf_particles.emitting = (season == SeasonManager.SEASON_AUTUMN and rain < 0.25)
	if _firefly_particles != null:
		_firefly_particles.emitting = (season == SeasonManager.SEASON_SUMMER and is_dusk_or_night and rain < 0.25)
	if _dust_particles != null:
		_dust_particles.emitting = is_sunlit_day
