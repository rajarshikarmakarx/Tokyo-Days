class_name SuburbanTrain
extends Drivable
## Automated passenger train looping through TransportChunk with station stops.

@export var cruise_speed: float = 11.0
@export var station_stop_z: float = -34.0
@export var south_turnaround_z: float = 54.0
@export var north_turnaround_z: float = -58.0
@export var station_dwell_seconds: float = 6.0

var is_stopped_at_station: bool = true
var _direction: float = 1.0 # +1 = heading south across fumikiri, -1 = heading north to station
var _dwell_timer: float = 6.0
var _current_speed: float = 0.0

@onready var _seat_marker: Marker3D = $SeatMarker
@onready var _board_interactable: Interactable = $BoardInteractable


func _ready() -> void:
	vehicle_type = &"suburban_train"
	display_name = "Suburban Train"
	motorized = false
	add_to_group(&"suburban_train")
	position.z = station_stop_z
	_board_interactable.prompt_label = "Board Train"
	_board_interactable.interacted.connect(_on_board_interacted)


func _physics_process(delta: float) -> void:
	if is_stopped_at_station:
		_current_speed = 0.0
		_dwell_timer -= delta
		if _dwell_timer <= 0.0:
			is_stopped_at_station = false
			_direction = 1.0
		return

	_current_speed = move_toward(_current_speed, cruise_speed, 5.5 * delta)
	position.z += _direction * _current_speed * delta

	if _direction > 0.0 and position.z >= south_turnaround_z:
		_direction = -1.0
	elif _direction < 0.0 and position.z <= station_stop_z:
		position.z = station_stop_z
		is_stopped_at_station = true
		_dwell_timer = station_dwell_seconds
		_current_speed = 0.0


func can_enter(_actor: Node3D) -> bool:
	return not is_occupied() and (is_stopped_at_station or _current_speed < 2.5)


func exit_driver() -> Vector3:
	super.exit_driver()
	# Disembark on the StationPlatform side (+X).
	return global_position + Vector3(2.8, 0.45, 0.0)


func get_seat_transform() -> Transform3D:
	return _seat_marker.global_transform if _seat_marker != null else global_transform


func get_speed_kmh() -> float:
	return _current_speed * 3.6


func apply_driver_input(_throttle: float, _steer: float, _handbrake: bool, _delta: float) -> void:
	# Train runs on an automated rail timetable; player rides as passenger.
	pass


func _on_board_interacted(actor: Node3D) -> void:
	if can_enter(actor) and actor.has_method(&"enter_vehicle"):
		actor.call(&"enter_vehicle", self)
		GameEvents.dialogue_line_requested.emit("Station PA", "All aboard! Next crossing: Residential Line.", 3.5)
