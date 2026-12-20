extends Node
## Manages continuous in-game time progression and day-phase transitions.

const MINUTES_PER_DAY: float = 1440.0

const PHASE_MORNING: StringName = &"morning"
const PHASE_AFTERNOON: StringName = &"afternoon"
const PHASE_EVENING: StringName = &"evening"
const PHASE_NIGHT: StringName = &"night"

## Default 60.0 = 1 in-game hour per real-world minute (24 real minutes per full day).
@export var time_scale: float = 60.0
@export var paused: bool = false

var current_minutes: float = 480.0 ## Starts at 08:00 AM.

var _last_emitted_minute: int = -1
var _current_phase: StringName = PHASE_MORNING


func _ready() -> void:
	_current_phase = _compute_day_phase(current_minutes)
	_emit_time_if_changed(true)


func _process(delta: float) -> void:
	if paused or time_scale <= 0.0:
		return
	# Convert real seconds to in-game minutes: (delta / 60.0) * time_scale
	current_minutes = fposmod(current_minutes + (delta / 60.0) * time_scale, MINUTES_PER_DAY)
	_emit_time_if_changed(false)


func get_hour() -> int:
	return int(floor(current_minutes / 60.0)) % 24


func get_minute() -> int:
	return int(floor(current_minutes)) % 60


func get_day_phase() -> StringName:
	return _current_phase


func get_formatted_time() -> String:
	return "%02d:%02d" % [get_hour(), get_minute()]


func is_night_lights_active() -> bool:
	return _current_phase == PHASE_EVENING or _current_phase == PHASE_NIGHT


func set_time(hour: int, minute: int) -> void:
	var clamped_hour: int = clampi(hour, 0, 23)
	var clamped_minute: int = clampi(minute, 0, 59)
	current_minutes = float(clamped_hour * 60 + clamped_minute)
	_emit_time_if_changed(true)


func set_total_minutes(total_minutes: float) -> void:
	current_minutes = fposmod(total_minutes, MINUTES_PER_DAY)
	_emit_time_if_changed(true)


func _emit_time_if_changed(force: bool) -> void:
	var whole_minute: int = int(floor(current_minutes))
	if force or whole_minute != _last_emitted_minute:
		_last_emitted_minute = whole_minute
		GameEvents.time_changed.emit(get_hour(), get_minute(), current_minutes)

	var next_phase: StringName = _compute_day_phase(current_minutes)
	if force or next_phase != _current_phase:
		_current_phase = next_phase
		GameEvents.day_phase_changed.emit(_current_phase)


func _compute_day_phase(minutes: float) -> StringName:
	if minutes >= 330.0 and minutes < 720.0:
		return PHASE_MORNING # 05:30 - 11:59
	if minutes >= 720.0 and minutes < 1020.0:
		return PHASE_AFTERNOON # 12:00 - 16:59
	if minutes >= 1020.0 and minutes < 1170.0:
		return PHASE_EVENING # 17:00 - 19:29
	return PHASE_NIGHT # 19:30 - 05:29
