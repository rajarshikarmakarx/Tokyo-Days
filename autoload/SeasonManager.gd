extends Node
## Manages the 4-season calendar (Spring, Summer, Autumn, Winter) and day wrap-around.

const SEASON_SPRING: StringName = &"spring"
const SEASON_SUMMER: StringName = &"summer"
const SEASON_AUTUMN: StringName = &"autumn"
const SEASON_WINTER: StringName = &"winter"

const SEASONS_ORDER: Array[StringName] = [
	SEASON_SPRING,
	SEASON_SUMMER,
	SEASON_AUTUMN,
	SEASON_WINTER,
]

@export var days_per_season: int = 7

var current_season: StringName = SEASON_SUMMER
var day_of_season: int = 1
var _last_minutes: float = -1.0


func _ready() -> void:
	_last_minutes = TimeManager.current_minutes
	GameEvents.time_changed.connect(_on_time_changed)
	GameEvents.season_changed.emit(current_season, day_of_season)


func set_season(season_id: StringName, day: int = 1) -> void:
	if season_id not in SEASONS_ORDER:
		push_warning("SeasonManager: Unknown season '%s'." % season_id)
		return
	current_season = season_id
	day_of_season = clampi(day, 1, days_per_season)
	GameEvents.season_changed.emit(current_season, day_of_season)


func advance_day() -> void:
	day_of_season += 1
	if day_of_season > days_per_season:
		day_of_season = 1
		var idx: int = SEASONS_ORDER.find(current_season)
		current_season = SEASONS_ORDER[(idx + 1) % SEASONS_ORDER.size()]
	GameEvents.season_changed.emit(current_season, day_of_season)


func _on_time_changed(_hour: int, _minute: int, total_minutes: float) -> void:
	if _last_minutes > 1300.0 and total_minutes < 140.0:
		advance_day()
	_last_minutes = total_minutes
