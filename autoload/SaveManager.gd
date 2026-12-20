extends Node
## JSON-based save and load manager with safe fallback recovery.

const SAVE_PATH: String = "user://save_data.json"
const SAVE_VERSION: int = 1

var inventory: Array[StringName] = []
var _registered_player: Node3D = null
var _vehicle_registry: Array[Node3D] = []


func register_player(player_node: Node3D) -> void:
	_registered_player = player_node


func register_vehicle(vehicle_node: Node3D) -> void:
	if vehicle_node != null and vehicle_node not in _vehicle_registry:
		_vehicle_registry.append(vehicle_node)


func unregister_vehicle(vehicle_node: Node3D) -> void:
	_vehicle_registry.erase(vehicle_node)


func add_inventory_item(item_id: StringName) -> void:
	inventory.append(item_id)
	GameEvents.inventory_updated.emit(inventory.duplicate())


func remove_inventory_item(item_id: StringName) -> bool:
	var idx: int = inventory.find(item_id)
	if idx == -1:
		return false
	inventory.remove_at(idx)
	GameEvents.inventory_updated.emit(inventory.duplicate())
	return true


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> Error:
	var payload: Dictionary = build_save_payload()
	var json_text: String = JSON.stringify(payload, "\t")
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(json_text)
	file.close()
	return OK


func load_game() -> Error:
	if not has_save_file():
		return ERR_FILE_NOT_FOUND
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveManager: Corrupt save file JSON.")
		return ERR_PARSE_ERROR

	apply_save_payload(parsed as Dictionary)
	return OK


func build_save_payload() -> Dictionary:
	var player_pos: Vector3 = Vector3.ZERO
	var player_rot_y: float = 0.0
	if _registered_player != null:
		# Ensure vehicles/seats do not save mid-transition or airborne.
		if _registered_player.has_method(&"get_safe_save_transform"):
			var safe_t: Transform3D = _registered_player.call(&"get_safe_save_transform")
			player_pos = safe_t.origin
			player_rot_y = safe_t.basis.get_euler().y
		else:
			player_pos = _registered_player.global_position
			player_rot_y = _registered_player.rotation.y

	var inv_strings: Array[String] = []
	for item: StringName in inventory:
		inv_strings.append(String(item))

	var vehicles_data: Array[Dictionary] = []
	for v: Node3D in _vehicle_registry:
		if not is_instance_valid(v):
			continue
		var v_type: String = String(v.get(&"vehicle_type")) if &"vehicle_type" in v else "unknown"
		vehicles_data.append({
			"type": v_type,
			"position": [v.global_position.x, v.global_position.y, v.global_position.z],
			"rotation_y": v.rotation.y,
		})

	return {
		"version": SAVE_VERSION,
		"active_character_id": String(CharacterManager.active_character_id),
		"player": {
			"position": [player_pos.x, player_pos.y, player_pos.z],
			"rotation_y": player_rot_y,
			"is_inside_building": false,
			"building_id": "",
		},
		"main_cast": CharacterManager.serialize_cast_states(),
		"time": {
			"current_minutes": TimeManager.current_minutes,
			"time_scale": TimeManager.time_scale,
		},
		"season": {
			"id": String(SeasonManager.current_season),
			"day": SeasonManager.day_of_season,
		},
		"weather": String(WeatherManager.current_weather),
		"inventory": inv_strings,
		"vehicles": vehicles_data,
	}


func apply_save_payload(data: Dictionary) -> void:
	var time_dict: Dictionary = data.get("time", {}) as Dictionary
	if time_dict.has("current_minutes"):
		TimeManager.set_total_minutes(float(time_dict["current_minutes"]))
	if time_dict.has("time_scale"):
		TimeManager.time_scale = float(time_dict["time_scale"])

	var season_dict: Dictionary = data.get("season", {}) as Dictionary
	if season_dict.has("id"):
		SeasonManager.set_season(StringName(str(season_dict["id"])), int(season_dict.get("day", 1)))

	var weather_str: String = str(data.get("weather", String(WeatherManager.WEATHER_SUNNY)))
	WeatherManager.set_weather(StringName(weather_str), true)

	inventory.clear()
	var raw_inv: Array = data.get("inventory", []) as Array
	for item_val: Variant in raw_inv:
		inventory.append(StringName(str(item_val)))
	GameEvents.inventory_updated.emit(inventory.duplicate())

	var active_id: StringName = StringName(str(data.get("active_character_id", String(CharacterManager.DEFAULT_CHARACTER_ID))))
	var cast_dict: Dictionary = data.get("main_cast", {}) as Dictionary
	CharacterManager.restore_cast_states(cast_dict, active_id)

	var player_dict: Dictionary = data.get("player", {}) as Dictionary
	var pos_arr: Array = player_dict.get("position", []) as Array
	if _registered_player != null and pos_arr.size() == 3:
		_registered_player.global_position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
		_registered_player.rotation.y = float(player_dict.get("rotation_y", 0.0))
