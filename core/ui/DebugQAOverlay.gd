extends CanvasLayer
## Lightweight developer QA overlay (F3) for testing time, weather, district teleports, and FPS.

const DISTRICT_TELEPORTS: Dictionary = {
	"Residential": Vector3(-20.0, 0.3, -4.0),
	"School": Vector3(-8.0, 0.3, -98.0),
	"Commercial": Vector3(-8.0, 0.3, 112.0),
	"Recreation": Vector3(86.0, 0.3, -4.0),
	"Transport": Vector3(-118.0, 0.3, 8.0),
}

@onready var _panel: PanelContainer = $Panel
@onready var _stats_label: Label = $Panel/VBox/StatsLabel
@onready var _time_slider: HSlider = $Panel/VBox/TimeSlider


func _ready() -> void:
	_panel.visible = false
	_time_slider.value = TimeManager.current_minutes


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_overlay"):
		_panel.visible = not _panel.visible
		for p: Node in get_tree().get_nodes_in_group(&"player"):
			if p.has_method(&"set_ui_blocking"):
				p.call(&"set_ui_blocking", _panel.visible)


func _process(_delta: float) -> void:
	if not _panel.visible:
		return
	var fps: int = int(Engine.get_frames_per_second())
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_stats_label.text = "FPS: %d  |  Draw Calls: %d  |  Char: %s" % [
		fps,
		draws,
		String(CharacterManager.active_character_id).capitalize(),
	]


func _on_time_slider_changed(value: float) -> void:
	TimeManager.set_total_minutes(value)


func _on_weather_pressed(weather_id: String) -> void:
	WeatherManager.set_weather(StringName(weather_id), false)


func _on_season_pressed(season_id: String) -> void:
	SeasonManager.set_season(StringName(season_id), 1)


func _on_teleport_pressed(district_name: String) -> void:
	if not DISTRICT_TELEPORTS.has(district_name):
		return
	var target_pos: Vector3 = DISTRICT_TELEPORTS[district_name] as Vector3
	for p: Node in get_tree().get_nodes_in_group(&"player"):
		if p is Node3D:
			if p.has_method(&"prepare_for_character_switch"):
				p.call(&"prepare_for_character_switch")
			(p as Node3D).global_position = target_pos
