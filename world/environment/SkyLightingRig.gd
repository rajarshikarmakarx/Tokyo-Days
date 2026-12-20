class_name SkyLightingRig
extends Node3D
## Drives procedural sky, directional sun/moon lighting, and ambient curves from TimeManager.

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _moon_light: DirectionalLight3D = $MoonLight

var _sky_mat: ProceduralSkyMaterial = null
var _env: Environment = null


func _ready() -> void:
	_env = _world_env.environment
	if _env != null and _env.sky != null and _env.sky.sky_material is ProceduralSkyMaterial:
		_sky_mat = _env.sky.sky_material as ProceduralSkyMaterial
	GameEvents.time_changed.connect(_on_time_changed)
	_update_lighting(TimeManager.current_minutes)


func _on_time_changed(_hour: int, _minute: int, total_minutes: float) -> void:
	_update_lighting(total_minutes)


func _update_lighting(total_minutes: float) -> void:
	var day_frac: float = total_minutes / TimeManager.MINUTES_PER_DAY
	# Noon (0.5) = overhead (+90 deg pitch down = -PI/2); Sunrise (0.25) = horizon; Sunset (0.75) = horizon.
	var sun_angle: float = (day_frac - 0.25) * TAU
	var sun_elevation: float = sin(sun_angle) # +1 at noon, 0 at 06:00 & 18:00, -1 at midnight

	# Rotate directional sun around X/Y for pleasant diagonal shadows.
	_sun_light.rotation = Vector3(-sun_angle, deg_to_rad(32.0), 0.0)
	_moon_light.rotation = Vector3(sun_angle, deg_to_rad(-148.0), 0.0)

	var sun_active: bool = sun_elevation > -0.05
	_sun_light.visible = sun_active
	_sun_light.shadow_enabled = sun_elevation > 0.02

	var day_weight: float = clampf(sun_elevation * 2.2, 0.0, 1.0)
	var sunset_weight: float = clampf(1.0 - absf(sun_elevation) * 4.5, 0.0, 1.0)
	var night_weight: float = clampf(-sun_elevation * 2.5, 0.0, 1.0)

	# Sun color & intensity
	var noon_color := Color(1.0, 0.97, 0.92)
	var golden_color := Color(1.0, 0.58, 0.30)
	_sun_light.light_color = noon_color.lerp(golden_color, sunset_weight)
	_sun_light.light_energy = lerpf(0.0, 1.25, clampf(sun_elevation * 3.0 + 0.1, 0.0, 1.0))

	# Soft moonlight at night
	_moon_light.visible = night_weight > 0.05
	_moon_light.light_color = Color(0.62, 0.74, 0.96)
	_moon_light.light_energy = 0.22 * night_weight

	if _sky_mat != null:
		var day_top := Color(0.24, 0.58, 0.92)
		var sunset_top := Color(0.22, 0.30, 0.56)
		var night_top := Color(0.04, 0.06, 0.14)

		var day_horizon := Color(0.68, 0.85, 0.97)
		var sunset_horizon := Color(0.98, 0.55, 0.34)
		var night_horizon := Color(0.09, 0.13, 0.24)

		var top_col: Color = day_top.lerp(sunset_top, sunset_weight).lerp(night_top, night_weight)
		var hor_col: Color = day_horizon.lerp(sunset_horizon, sunset_weight).lerp(night_horizon, night_weight)

		_sky_mat.sky_top_color = top_col
		_sky_mat.sky_horizon_color = hor_col
		_sky_mat.ground_horizon_color = hor_col.lerp(Color(0.2, 0.22, 0.25), 0.45)
		_sky_mat.ground_bottom_color = night_top.lerp(Color(0.14, 0.16, 0.18), day_weight)

	if _env != null:
		_env.ambient_light_energy = lerpf(0.28, 0.55, day_weight)
		_env.fog_light_color = Color(0.68, 0.83, 0.95).lerp(Color(0.95, 0.56, 0.38), sunset_weight).lerp(Color(0.08, 0.11, 0.20), night_weight)
