extends CanvasLayer
## Minimal immersion-first HUD (clock, district banner, prompt, dialogue line, character switcher & pocket inventory).

const CLOCK_DAY_TEX: Texture2D = preload("res://assets/textures/ui/clock_day.png")
const CLOCK_SUNSET_TEX: Texture2D = preload("res://assets/textures/ui/clock_sunset.png")
const CLOCK_NIGHT_TEX: Texture2D = preload("res://assets/textures/ui/clock_night.png")
const PhotoModeScript := preload("res://core/ui/PhotoModeController.gd")

const VEHICLE_SCENES: Dictionary = {
	"kei_car": "res://core/vehicles/models/KeiCar.tscn",
	"hatchback": "res://core/vehicles/models/Hatchback.tscn",
	"sedan": "res://core/vehicles/models/Sedan.tscn",
	"van": "res://core/vehicles/models/Van.tscn",
	"bicycle": "res://core/vehicles/Bicycle.tscn",
}

@onready var _clock_margin: MarginContainer = $MarginContainer
@onready var _clock_icon: TextureRect = $MarginContainer/ClockPanel/ClockRow/ClockIcon
@onready var _clock_label: Label = $MarginContainer/ClockPanel/ClockRow/ClockLabel
@onready var _reticle: Control = $ReticleDot
@onready var _photo_mode: PhotoModeScript = $PhotoMode
@onready var _photo_bar: PanelContainer = $PhotoBar
@onready var _photo_label: Label = $PhotoBar/PhotoLabel
@onready var _location_panel: PanelContainer = $LocationBanner
@onready var _location_label: Label = $LocationBanner/LocationLabel
@onready var _prompt_panel: PanelContainer = $PromptPanel
@onready var _prompt_label: Label = $PromptPanel/PromptLabel
@onready var _dialogue_panel: PanelContainer = $DialoguePanel
@onready var _dialogue_label: Label = $DialoguePanel/DialogueLabel
@onready var _speed_panel: PanelContainer = $SpeedometerPanel
@onready var _speed_label: Label = $SpeedometerPanel/SpeedLabel
@onready var _pause_overlay: ColorRect = $PauseOverlay
@onready var _inventory_overlay: ColorRect = $InventoryOverlay
@onready var _inventory_list: VBoxContainer = $InventoryOverlay/CenterContainer/Panel/VBox/ItemsList
@onready var _inventory_empty_label: Label = $InventoryOverlay/CenterContainer/Panel/VBox/EmptyLabel
@onready var _active_char_label: Label = $PauseOverlay/CenterContainer/PanelContainer/VBox/ActiveCharLabel

var _location_tween: Tween = null
var _dialogue_tween: Tween = null
var _is_paused: bool = false
var _is_inventory_open: bool = false
var _active_vehicle: Drivable = null


func _ready() -> void:
	_location_panel.modulate.a = 0.0
	_location_panel.visible = false
	_prompt_panel.visible = false
	_dialogue_panel.visible = false
	_speed_panel.visible = false
	_pause_overlay.visible = false
	_inventory_overlay.visible = false

	GameEvents.time_changed.connect(_on_time_changed)
	GameEvents.weather_changed.connect(_on_weather_changed)
	GameEvents.season_changed.connect(_on_season_changed)
	GameEvents.district_entered.connect(_on_district_entered)
	GameEvents.interaction_prompt_changed.connect(_on_interaction_prompt_changed)
	GameEvents.character_switched.connect(_on_character_switched)
	GameEvents.dialogue_line_requested.connect(_on_dialogue_line_requested)
	GameEvents.inventory_updated.connect(_on_inventory_updated)
	GameEvents.vehicle_state_changed.connect(_on_vehicle_state_changed)

	_refresh_clock()
	_refresh_active_character_label()
	_rebuild_inventory_list(SaveManager.inventory)
	if _photo_mode != null:
		_photo_mode.setup_ui(_photo_bar, _photo_label)
		_photo_mode.photo_mode_changed.connect(_on_photo_mode_changed)


func _process(_delta: float) -> void:
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _speed_panel.visible:
		var kmh: int = int(round(_active_vehicle.get_speed_kmh()))
		var gear: String = _active_vehicle.get_gear_label()
		_speed_label.text = "%d km/h · %s" % [kmh, gear]


func _unhandled_input(event: InputEvent) -> void:
	if _photo_mode != null and _photo_mode.is_active:
		if event.is_action_pressed(&"photo_mode") or event.is_action_pressed(&"pause_menu"):
			_photo_mode.exit_photo_mode()
		return
	if event.is_action_pressed(&"photo_mode") and not _is_paused and not _is_inventory_open:
		if _photo_mode != null:
			_photo_mode.enter_photo_mode()
		return
	if event.is_action_pressed(&"pause_menu"):
		if _is_inventory_open:
			_toggle_inventory()
			return
		_toggle_pause()
	elif event.is_action_pressed(&"inventory_menu") and not _is_paused:
		_toggle_inventory()


func _on_time_changed(_hour: int, _minute: int, _total_minutes: float) -> void:
	_refresh_clock()


func _on_weather_changed(_new_weather: StringName) -> void:
	_refresh_clock()


func _on_season_changed(_new_season: StringName, _day: int) -> void:
	_refresh_clock()


func _on_character_switched(_old_id: StringName, _new_id: StringName) -> void:
	_refresh_active_character_label()


func _refresh_clock() -> void:
	if _clock_label == null:
		return
	var phase: StringName = TimeManager.get_day_phase()
	var phase_label: String = String(phase).capitalize()
	var season_label: String = String(SeasonManager.current_season).capitalize()
	var weather_label: String = String(WeatherManager.current_weather).capitalize()
	_clock_label.text = "%s · %s · %s · %s" % [TimeManager.get_formatted_time(), phase_label, season_label, weather_label]
	if _clock_icon != null:
		if phase == &"night":
			_clock_icon.texture = CLOCK_NIGHT_TEX
		elif phase == &"evening" or phase == &"dawn":
			_clock_icon.texture = CLOCK_SUNSET_TEX
		else:
			_clock_icon.texture = CLOCK_DAY_TEX


func _refresh_active_character_label() -> void:
	if _active_char_label == null:
		return
	var data: CharacterData = CharacterManager.get_active_character_data()
	var char_name: String = data.display_name if data != null else String(CharacterManager.active_character_id).capitalize()
	_active_char_label.text = "Playing as: %s" % char_name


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


func _on_dialogue_line_requested(speaker_name: String, text: String, duration: float) -> void:
	_dialogue_label.text = "%s: %s" % [speaker_name, text]
	_dialogue_panel.visible = true
	_dialogue_panel.modulate.a = 1.0
	if _dialogue_tween != null and _dialogue_tween.is_valid():
		_dialogue_tween.kill()
	_dialogue_tween = create_tween()
	_dialogue_tween.tween_interval(duration)
	_dialogue_tween.tween_property(_dialogue_panel, "modulate:a", 0.0, 0.4)
	_dialogue_tween.tween_callback(func() -> void: _dialogue_panel.visible = false)


func _on_inventory_updated(items: Array[StringName]) -> void:
	_rebuild_inventory_list(items)


func _rebuild_inventory_list(items: Array[StringName]) -> void:
	if _inventory_list == null:
		return
	for child: Node in _inventory_list.get_children():
		child.queue_free()
	_inventory_empty_label.visible = items.is_empty()
	for item_id: StringName in items:
		var btn := Button.new()
		var display: String = String(item_id).replace("_", " ").capitalize()
		btn.text = "Drink %s" % display
		btn.pressed.connect(func() -> void:
			if SaveManager.remove_inventory_item(item_id):
				_on_dialogue_line_requested("Pocket", "Enjoyed %s!" % display, 2.2)
		)
		_inventory_list.add_child(btn)


func _toggle_pause() -> void:
	_is_paused = not _is_paused
	_pause_overlay.visible = _is_paused
	_set_player_blocked(_is_paused or _is_inventory_open)


func _toggle_inventory() -> void:
	_is_inventory_open = not _is_inventory_open
	_inventory_overlay.visible = _is_inventory_open
	_set_player_blocked(_is_paused or _is_inventory_open)


func _set_player_blocked(blocked: bool) -> void:
	for p: Node in get_tree().get_nodes_in_group(&"player"):
		if p.has_method(&"set_ui_blocking"):
			p.call(&"set_ui_blocking", blocked)


func _on_resume_pressed() -> void:
	if _is_paused:
		_toggle_pause()


func _on_switch_char_pressed(char_id_str: String) -> void:
	CharacterManager.switch_character(StringName(char_id_str))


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


func _on_close_inventory_pressed() -> void:
	if _is_inventory_open:
		_toggle_inventory()


func _on_vehicle_state_changed(is_driving: bool, vehicle: Node3D) -> void:
	if is_driving and vehicle is Drivable and (vehicle as Drivable).is_motorized():
		_active_vehicle = vehicle as Drivable
		_speed_panel.visible = true
	else:
		_active_vehicle = null
		_speed_panel.visible = false


func _on_spawn_vehicle_pressed(vehicle_key: String) -> void:
	var path: String = str(VEHICLE_SCENES.get(vehicle_key, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var packed: PackedScene = ResourceLoader.load(path) as PackedScene
	if packed == null:
		return
	var players: Array[Node] = get_tree().get_nodes_in_group(&"player")
	if players.is_empty():
		return
	var player: Node3D = players[0] as Node3D
	var world_root: Node = get_tree().current_scene
	if world_root == null:
		return
	var instance: Node3D = packed.instantiate() as Node3D
	world_root.add_child(instance)
	var spawn_offset: Vector3 = -player.global_transform.basis.z * 3.8 + Vector3(0.0, 0.25, 0.0)
	instance.global_position = player.global_position + spawn_offset
	if _is_paused:
		_toggle_pause()


func _on_save_game_pressed() -> void:
	var err: Error = SaveManager.save_game()
	if err == OK:
		_on_dialogue_line_requested("System", "Game saved.", 2.2)
	else:
		_on_dialogue_line_requested("System", "Save failed (code %d)." % err, 2.5)


func _on_load_game_pressed() -> void:
	var err: Error = SaveManager.load_game()
	if err == OK:
		_on_dialogue_line_requested("System", "Save loaded.", 2.2)
		if _is_paused:
			_toggle_pause()
	else:
		_on_dialogue_line_requested("System", "No save file found.", 2.2)


func _on_quality_pressed(preset_name: String) -> void:
	QualityManager.set_preset_by_name(StringName(preset_name))
	_on_dialogue_line_requested("Graphics", "Quality preset: %s" % preset_name.capitalize(), 2.0)


func _on_photo_mode_pressed() -> void:
	if _is_paused:
		_toggle_pause()
	if _photo_mode != null:
		_photo_mode.enter_photo_mode()


func _on_photo_mode_changed(active: bool) -> void:
	if _clock_margin != null:
		_clock_margin.visible = not active
	if _reticle != null:
		_reticle.visible = not active
	if active:
		_location_panel.visible = false
		_prompt_panel.visible = false
		_dialogue_panel.visible = false
		_speed_panel.visible = false
	elif _active_vehicle != null and is_instance_valid(_active_vehicle) and _active_vehicle.is_motorized():
		_speed_panel.visible = true
	_set_player_blocked(active)


func get_photo_mode() -> PhotoModeScript:
	return _photo_mode


func _on_quit_pressed() -> void:
	get_tree().quit()
