extends CanvasLayer
## Minimal immersion-first HUD (clock, transient location banner, interaction prompt, pause overlay).

@onready var _clock_label: Label = $MarginContainer/ClockPanel/ClockLabel
@onready var _location_panel: PanelContainer = $LocationBanner
@onready var _location_label: Label = $LocationBanner/LocationLabel
@onready var _prompt_panel: PanelContainer = $PromptPanel
@onready var _prompt_label: Label = $PromptPanel/PromptLabel
@onready var _pause_overlay: ColorRect = $PauseOverlay

var _location_tween: Tween = null
var _is_paused: bool = false


func _ready() -> void:
	_location_panel.modulate.a = 0.0
	_location_panel.visible = false
	_prompt_panel.visible = false
	_pause_overlay.visible = false

	GameEvents.time_changed.connect(_on_time_changed)
	GameEvents.weather_changed.connect(_on_weather_changed)
	GameEvents.district_entered.connect(_on_district_entered)
	GameEvents.interaction_prompt_changed.connect(_on_interaction_prompt_changed)

	_refresh_clock()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_menu"):
		_toggle_pause()


func _on_time_changed(_hour: int, _minute: int, _total_minutes: float) -> void:
	_refresh_clock()


func _on_weather_changed(_new_weather: StringName) -> void:
	_refresh_clock()


func _refresh_clock() -> void:
	if _clock_label == null:
		return
	var phase_label: String = String(TimeManager.get_day_phase()).capitalize()
	var weather_label: String = String(WeatherManager.current_weather).capitalize()
	_clock_label.text = "%s  ·  %s  ·  %s" % [TimeManager.get_formatted_time(), phase_label, weather_label]


func _on_district_entered(_district_id: StringName, display_name: String) -> void:
	_location_label.text = display_name
	_location_panel.visible = true
	if _location_tween != null and _location_tween.is_valid():
		_location_tween.kill()
	_location_tween = create_tween()
	_location_tween.tween_property(_location_panel, "modulate:a", 1.0, 0.35)
	_location_tween.tween_interval(2.2)
	_location_tween.tween_property(_location_panel, "modulate:a", 0.0, 0.6)
	_location_tween.tween_callback(func() -> void: _location_panel.visible = false)


func _on_interaction_prompt_changed(prompt_text: String, is_visible: bool) -> void:
	_prompt_panel.visible = is_visible and not prompt_text.is_empty()
	if _prompt_panel.visible:
		_prompt_label.text = "[E]  %s" % prompt_text


func _toggle_pause() -> void:
	_is_paused = not _is_paused
	_pause_overlay.visible = _is_paused
	for p: Node in get_tree().get_nodes_in_group(&"player"):
		if p.has_method(&"set_ui_blocking"):
			p.call(&"set_ui_blocking", _is_paused)


func _on_resume_pressed() -> void:
	if _is_paused:
		_toggle_pause()


func _on_morning_pressed() -> void:
	TimeManager.set_time(8, 0)


func _on_afternoon_pressed() -> void:
	TimeManager.set_time(14, 0)


func _on_evening_pressed() -> void:
	TimeManager.set_time(17, 45)


func _on_night_pressed() -> void:
	TimeManager.set_time(21, 30)


func _on_speed_1x_pressed() -> void:
	TimeManager.paused = false
	TimeManager.time_scale = 60.0


func _on_speed_10x_pressed() -> void:
	TimeManager.paused = false
	TimeManager.time_scale = 600.0


func _on_speed_pause_pressed() -> void:
	TimeManager.paused = not TimeManager.paused


func _on_quit_pressed() -> void:
	get_tree().quit()
