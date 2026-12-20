class_name SkyLightingRig
extends Node3D
## Drives shader-pack sky, 4-split PSSM sun/moon lighting, volumetric god rays, and weather dimming.

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _moon_light: DirectionalLight3D = $MoonLight

var _sky_mat: ShaderMaterial = null
var _env: Environment = null


func _ready() -> void:
	_env = _world_env.environment
	if _env != null and _env.sky != null and _env.sky.sky_material is ShaderMaterial:
		_sky_mat = _env.sky.sky_material as ShaderMaterial
	QualityManager.register_environment(_world_env, _sun_light)
	GameEvents.time_changed.connect(_on_time_changed)
	GameEvents.weather_blend_updated.connect(_on_weather_blend_updated)
	_update_lighting(TimeManager.current_minutes)


func _on_time_changed(_hour: int, _minute: int, total_minutes: float) -> void:
	_update_lighting(total_minutes)


func _on_weather_blend_updated(_rain: float, _cloud_coverage: float) -> void:
	_update_lighting(TimeManager.current_minutes)


func _update_lighting(total_minutes: float) -> void:
	var day_frac: float = total_minutes / TimeManager.MINUTES_PER_DAY
	var sun_angle: float = (day_frac - 0.25) * TAU
	var sun_elevation: float = sin(sun_angle)

	_sun_light.rotation = Vector3(-sun_angle, deg_to_rad(145.0), 0.0)
	_moon_light.rotation = Vector3(sun_angle, deg_to_rad(-35.0), 0.0)

	var sun_active: bool = sun_elevation > -0.05
	_sun_light.visible = sun_active
	_sun_light.shadow_enabled = sun_elevation > 0.02

	var day_weight: float = clampf(sun_elevation * 2.2, 0.0, 1.0)
	var sunset_weight: float = clampf(1.0 - absf(sun_elevation) * 4.2, 0.0, 1.0)
	var night_weight: float = clampf(-sun_elevation * 2.5, 0.0, 1.0)

	var clouds: float = clampf(WeatherManager.cloud_coverage, 0.0, 1.0)
	var rain: float = clampf(WeatherManager.rain_intensity, 0.0, 1.0)
	var overcast_dim: float = clampf((clouds - 0.2) * 0.9, 0.0, 0.78)

	var noon_color := Color(1.0, 0.96, 0.90)
	var golden_color := Color(1.0, 0.56, 0.26)
	var storm_color := Color(0.72, 0.78, 0.86)
	_sun_light.light_color = noon_color.lerp(golden_color, sunset_weight).lerp(storm_color, overcast_dim * 0.7)
	_sun_light.light_energy = lerpf(0.0, 1.4, clampf(sun_elevation * 3.0 + 0.15, 0.0, 1.0)) * (1.0 - overcast_dim)

	_moon_light.visible = night_weight > 0.05
	_moon_light.light_color = Color(0.55, 0.70, 0.98)
	_moon_light.light_energy = 0.22 * night_weight * (1.0 - overcast_dim * 0.6)

	var day_top := Color(0.22, 0.56, 0.92)
	var sunset_top := Color(0.18, 0.26, 0.54)
	var night_top := Color(0.01, 0.02, 0.06)

	var day_horizon := Color(0.66, 0.84, 0.97)
	var sunset_horizon := Color(0.96, 0.54, 0.30)
	var night_horizon := Color(0.04, 0.07, 0.16)

	var storm_sky := Color(0.36, 0.43, 0.50)
	var top_col: Color = day_top.lerp(sunset_top, sunset_weight).lerp(night_top, night_weight).lerp(storm_sky * 0.8, overcast_dim * (1.0 - night_weight * 0.8))
	var hor_col: Color = day_horizon.lerp(sunset_horizon, sunset_weight).lerp(night_horizon, night_weight).lerp(storm_sky, overcast_dim * (1.0 - night_weight * 0.8))

	if _sky_mat != null:
		_sky_mat.set_shader_parameter(&"sky_top_color", top_col)
		_sky_mat.set_shader_parameter(&"sky_horizon_color", hor_col)
		_sky_mat.set_shader_parameter(&"sunset_strength", sunset_weight * (1.0 - overcast_dim))
		_sky_mat.set_shader_parameter(&"night_strength", night_weight)
		_sky_mat.set_shader_parameter(&"cloud_coverage", clampf(clouds, 0.18, 1.0))

	if _env != null:
		_env.ambient_light_energy = lerpf(0.08, 0.50, day_weight) * lerpf(1.0, 0.72, rain)
		_env.fog_light_color = hor_col
		_env.fog_density = lerpf(0.0016, 0.0065, maxf(rain, overcast_dim * 0.6)) * lerpf(1.0, 0.5, night_weight)
		_env.volumetric_fog_density = lerpf(0.0045, 0.0095, maxf(sunset_weight, rain * 0.7)) * lerpf(1.0, 0.35, night_weight)
		_env.volumetric_fog_albedo = hor_col.lerp(Color(1.0, 0.68, 0.40), sunset_weight * 0.6)
		_env.adjustment_saturation = lerpf(0.90, 1.10, maxf(day_weight, sunset_weight)) * lerpf(1.0, 0.82, rain)
