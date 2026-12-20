extends Node
## Manages weather state transitions and continuous visual blend parameters.

const WEATHER_SUNNY: StringName = &"sunny"
const WEATHER_CLOUDY: StringName = &"cloudy"
const WEATHER_OVERCAST: StringName = &"overcast"
const WEATHER_RAINY: StringName = &"rainy"
const WEATHER_SNOW: StringName = &"snow"

const VALID_MVP_WEATHERS: Array[StringName] = [
	WEATHER_SUNNY,
	WEATHER_CLOUDY,
	WEATHER_OVERCAST,
	WEATHER_RAINY,
	WEATHER_SNOW,
]

@export var auto_cycle_enabled: bool = true
@export var cycle_interval_seconds: float = 300.0
@export var transition_speed: float = 0.25

var current_weather: StringName = WEATHER_SUNNY
var rain_intensity: float = 0.0
var snow_intensity: float = 0.0
var cloud_coverage: float = 0.15

var _target_rain: float = 0.0
var _target_snow: float = 0.0
var _target_clouds: float = 0.15
var _cycle_timer: float = 0.0


func _ready() -> void:
	_apply_targets_for(current_weather, true)
	GameEvents.weather_changed.emit(current_weather)


func _process(delta: float) -> void:
	if auto_cycle_enabled and cycle_interval_seconds > 0.0:
		_cycle_timer += delta
		if _cycle_timer >= cycle_interval_seconds:
			_cycle_timer = 0.0
			_pick_next_weather()

	var changed: bool = false
	if not is_equal_approx(rain_intensity, _target_rain):
		rain_intensity = move_toward(rain_intensity, _target_rain, transition_speed * delta)
		changed = true
	if not is_equal_approx(snow_intensity, _target_snow):
		snow_intensity = move_toward(snow_intensity, _target_snow, transition_speed * delta)
		changed = true
	if not is_equal_approx(cloud_coverage, _target_clouds):
		cloud_coverage = move_toward(cloud_coverage, _target_clouds, transition_speed * delta)
		changed = true

	if changed:
		GameEvents.weather_blend_updated.emit(rain_intensity, cloud_coverage)


func set_weather(weather_id: StringName, instant: bool = false) -> void:
	if weather_id != WEATHER_SNOW and weather_id not in VALID_MVP_WEATHERS:
		push_warning("WeatherManager: Unknown weather_id '%s', ignoring." % weather_id)
		return
	var weather_changed_now: bool = (weather_id != current_weather)
	current_weather = weather_id
	_apply_targets_for(weather_id, instant)
	if weather_changed_now:
		GameEvents.weather_changed.emit(current_weather)


func _apply_targets_for(weather_id: StringName, instant: bool) -> void:
	match weather_id:
		WEATHER_SUNNY:
			_target_rain = 0.0
			_target_snow = 0.0
			_target_clouds = 0.15
		WEATHER_CLOUDY:
			_target_rain = 0.0
			_target_snow = 0.0
			_target_clouds = 0.55
		WEATHER_OVERCAST:
			_target_rain = 0.0
			_target_snow = 0.0
			_target_clouds = 0.88
		WEATHER_RAINY:
			_target_rain = 1.0
			_target_snow = 0.0
			_target_clouds = 1.0
		WEATHER_SNOW:
			_target_rain = 0.0
			_target_snow = 1.0
			_target_clouds = 0.90

	if instant:
		rain_intensity = _target_rain
		snow_intensity = _target_snow
		cloud_coverage = _target_clouds
		GameEvents.weather_blend_updated.emit(rain_intensity, cloud_coverage)


func _pick_next_weather() -> void:
	var candidates: Array[StringName] = [
		WEATHER_SUNNY,
		WEATHER_CLOUDY,
		WEATHER_OVERCAST,
		WEATHER_SNOW if SeasonManager.current_season == SeasonManager.SEASON_WINTER else WEATHER_RAINY,
	]
	candidates.erase(current_weather)
	if candidates.is_empty():
		return
	var next_id: StringName = candidates[randi() % candidates.size()]
	set_weather(next_id, false)
