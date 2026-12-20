extends SceneTree
## Headless unit & integration verification for TOKYO DAYS Phase 0-4 core systems.

var _failures: int = 0


func _init() -> void:
	print("=== TOKYO DAYS Headless Test Suite ===")
	call_deferred(&"_run_all")


func _run_all() -> void:
	_test_time_manager()
	_test_season_manager()
	_test_weather_manager()
	_test_character_manager()
	_test_save_payload_round_trip()

	if _failures == 0:
		print("ALL TESTS PASSED")
		quit(0)
	else:
		printerr("TESTS FAILED: %d failure(s)" % _failures)
		quit(1)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("ASSERTION FAILED: %s" % msg)
		_failures += 1


func _test_time_manager() -> void:
	var tm: Node = root.get_node("TimeManager")
	tm.call(&"set_time", 8, 0)
	_assert_true(tm.call(&"get_day_phase") == &"morning", "08:00 should be morning")
	_assert_true(not bool(tm.call(&"is_night_lights_active")), "08:00 lights should be off")

	tm.call(&"set_time", 14, 30)
	_assert_true(tm.call(&"get_day_phase") == &"afternoon", "14:30 should be afternoon")

	tm.call(&"set_time", 17, 45)
	_assert_true(tm.call(&"get_day_phase") == &"evening", "17:45 should be evening")
	_assert_true(bool(tm.call(&"is_night_lights_active")), "17:45 lights should be on")

	tm.call(&"set_time", 22, 15)
	_assert_true(tm.call(&"get_day_phase") == &"night", "22:15 should be night")
	_assert_true(tm.call(&"get_formatted_time") == "22:15", "Formatted time should be 22:15")


func _test_season_manager() -> void:
	var sea: Node = root.get_node("SeasonManager")
	sea.call(&"set_season", &"spring", 7)
	_assert_true(sea.get(&"current_season") == &"spring", "Season should be spring")
	sea.call(&"advance_day")
	_assert_true(sea.get(&"current_season") == &"summer", "Advancing past day 7 should roll to summer")
	_assert_true(int(sea.get(&"day_of_season")) == 1, "Day should reset to 1 on new season")


func _test_weather_manager() -> void:
	var wm: Node = root.get_node("WeatherManager")
	wm.call(&"set_weather", &"rainy", true)
	_assert_true(wm.get(&"current_weather") == &"rainy", "Weather should be rainy")
	_assert_true(is_equal_approx(float(wm.get(&"rain_intensity")), 1.0), "Instant rainy intensity should be 1.0")

	wm.call(&"set_weather", &"snow", true)
	_assert_true(wm.get(&"current_weather") == &"snow", "Weather should be snow")
	_assert_true(is_equal_approx(float(wm.get(&"snow_intensity")), 1.0), "Instant snow intensity should be 1.0")
	_assert_true(is_equal_approx(float(wm.get(&"rain_intensity")), 0.0), "Snow should clear rain intensity")

	wm.call(&"set_weather", &"sunny", true)
	_assert_true(wm.get(&"current_weather") == &"sunny", "Weather should be sunny")
	_assert_true(is_equal_approx(float(wm.get(&"rain_intensity")), 0.0), "Instant sunny rain intensity should be 0.0")
	_assert_true(is_equal_approx(float(wm.get(&"snow_intensity")), 0.0), "Instant sunny snow intensity should be 0.0")


func _test_character_manager() -> void:
	var cm: Node = root.get_node("CharacterManager")
	var ids: Array = cm.call(&"get_roster_ids") as Array
	_assert_true(ids.size() == 4, "Roster should have 4 main characters")
	for id: StringName in [&"nobita", &"shizuka", &"suneo", &"gian"]:
		var data: Variant = cm.call(&"get_character_data", id)
		_assert_true(data != null, "CharacterData should exist for %s" % id)

	_assert_true(bool(cm.call(&"switch_character", &"shizuka")), "Switch to shizuka should succeed")
	_assert_true(cm.get(&"active_character_id") == &"shizuka", "Active character should be shizuka")
	_assert_true(bool(cm.call(&"switch_character", &"nobita")), "Switch back to nobita should succeed")


func _test_save_payload_round_trip() -> void:
	var sm: Node = root.get_node("SaveManager")
	var tm: Node = root.get_node("TimeManager")
	var wm: Node = root.get_node("WeatherManager")
	var sea: Node = root.get_node("SeasonManager")

	tm.call(&"set_time", 16, 20)
	sea.call(&"set_season", &"winter", 3)
	wm.call(&"set_weather", &"snow", true)
	sm.call(&"add_inventory_item", &"melon_soda")

	var payload: Dictionary = sm.call(&"build_save_payload") as Dictionary
	tm.call(&"set_time", 6, 0)
	sea.call(&"set_season", &"spring", 1)
	wm.call(&"set_weather", &"sunny", true)
	sm.call(&"remove_inventory_item", &"melon_soda")

	sm.call(&"apply_save_payload", payload)
	_assert_true(tm.call(&"get_formatted_time") == "16:20", "Restored time should be 16:20")
	_assert_true(sea.get(&"current_season") == &"winter", "Restored season should be winter")
	_assert_true(int(sea.get(&"day_of_season")) == 3, "Restored day of season should be 3")
	_assert_true(wm.get(&"current_weather") == &"snow", "Restored weather should be snow")
	var inv: Array = sm.get(&"inventory") as Array
	_assert_true(&"melon_soda" in inv, "Restored inventory should contain melon_soda")
