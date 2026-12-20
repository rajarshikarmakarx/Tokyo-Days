class_name MainCastNPC
extends CharacterBody3D
## Persistent world representation & daily schedule driver for Nobita, Shizuka, Suneo, and Gian.

const CharacterRigVisualScript := preload("res://core/characters/CharacterRigVisual.gd")

@export var character_id: StringName = &"shizuka"
@export var walk_speed: float = 2.0

var _data: CharacterData = null
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float
var _rig_visual: CharacterRigVisualScript = null
var _target_position: Vector3 = Vector3.ZERO
var _has_target: bool = false
var _pause_timer: float = 0.0

@onready var _visual_root: Node3D = $VisualRoot
@onready var _talk_interactable: Interactable = $TalkInteractable
@onready var _nav_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D") as NavigationAgent3D


func _ready() -> void:
	collision_layer = 1 << 2 # Layer 3 = NPC
	collision_mask = (1 << 0) | (1 << 1)
	_data = CharacterManager.get_character_data(character_id)
	if _data != null:
		_visual_root.scale = Vector3.ONE * _data.height_scale
		if _data.scene_rig != null:
			var rig: Node = _data.scene_rig.instantiate()
			_visual_root.add_child(rig)
			if rig is CharacterRigVisualScript:
				_rig_visual = rig as CharacterRigVisualScript
		_talk_interactable.prompt_label = "Talk to %s" % _data.display_name
	_talk_interactable.interacted.connect(_on_interacted)

	if _nav_agent != null:
		_nav_agent.avoidance_enabled = true
		_nav_agent.radius = 0.42
		_nav_agent.max_speed = walk_speed
		_nav_agent.velocity_computed.connect(_on_velocity_computed)

	GameEvents.day_phase_changed.connect(_on_day_phase_changed)
	CharacterManager.register_main_npc(character_id, self)
	call_deferred(&"resume_autonomous_schedule")


func _exit_tree() -> void:
	CharacterManager.unregister_main_npc(character_id)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	if _pause_timer > 0.0:
		_pause_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		if _rig_visual != null:
			_rig_visual.update_pose(0.0, false, false, delta)
		return

	if not _has_target or global_position.distance_to(_target_position) < 1.6:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		move_and_slide()
		if _rig_visual != null:
			_rig_visual.update_pose(0.0, false, false, delta)
		return

	var next_pos: Vector3 = _target_position
	if _nav_agent != null and not _nav_agent.is_navigation_finished():
		next_pos = _nav_agent.get_next_path_position()

	var dir: Vector3 = next_pos - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.01:
		dir = _target_position - global_position
		dir.y = 0.0

	var desired: Vector3 = dir.normalized() * walk_speed
	if _nav_agent != null:
		_nav_agent.set_velocity(desired)
	else:
		_apply_horiz_velocity(desired, delta)


func resume_autonomous_schedule() -> void:
	_target_position = _resolve_schedule_position(TimeManager.get_day_phase())
	_has_target = true
	if _nav_agent != null:
		_nav_agent.target_position = _target_position


func _on_day_phase_changed(_phase: StringName) -> void:
	if process_mode != Node.PROCESS_MODE_DISABLED:
		resume_autonomous_schedule()


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	_apply_horiz_velocity(safe_velocity, get_physics_process_delta_time())


func _apply_horiz_velocity(vel: Vector3, delta: float) -> void:
	velocity.x = vel.x
	velocity.z = vel.z
	move_and_slide()

	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	if horiz.length() > 0.15:
		rotation.y = lerp_angle(rotation.y, atan2(-horiz.x, -horiz.z), 0.15)
	if _rig_visual != null:
		_rig_visual.update_pose(horiz.length(), false, false, delta)


func _resolve_schedule_position(phase: StringName) -> Vector3:
	match character_id:
		&"nobita":
			match phase:
				TimeManager.PHASE_MORNING:
					return Vector3(-6.0, 0.05, -108.0) # School courtyard
				TimeManager.PHASE_AFTERNOON:
					return Vector3(84.0, 0.05, -14.0) # Open Lot
				_:
					return Vector3(-20.0, 0.2, -11.5) # Nobita's House
		&"shizuka":
			match phase:
				TimeManager.PHASE_MORNING:
					return Vector3(-2.0, 0.05, -108.0) # School courtyard
				TimeManager.PHASE_AFTERNOON:
					return Vector3(92.0, 0.05, 16.0) # Riverbank park
				_:
					return Vector3(-24.0, 0.05, 7.0) # Shizuka's House
		&"suneo":
			match phase:
				TimeManager.PHASE_MORNING:
					return Vector3(4.0, 0.05, -108.0) # School courtyard
				TimeManager.PHASE_AFTERNOON:
					return Vector3(132.0, 0.05, 14.0) # Baseball diamond
				_:
					return Vector3(10.0, 0.05, -9.0) # Suneo's House
		&"gian":
			match phase:
				TimeManager.PHASE_MORNING:
					return Vector3(8.0, 0.05, -108.0) # School courtyard
				TimeManager.PHASE_AFTERNOON:
					return Vector3(86.0, 0.05, -13.0) # Open Lot concrete pipes
				TimeManager.PHASE_EVENING:
					return Vector3(12.0, 0.05, 114.0) # Goda Shouten
				_:
					return Vector3(12.0, 0.05, 114.0) # Goda Shouten
	return global_position


func _on_interacted(actor: Node3D) -> void:
	if _data == null:
		return
	_pause_timer = 4.0
	var dir_to_actor: Vector3 = actor.global_position - global_position
	dir_to_actor.y = 0.0
	if dir_to_actor.length_squared() > 0.01:
		rotation.y = atan2(-dir_to_actor.x, -dir_to_actor.z)

	var phase: StringName = TimeManager.get_day_phase()
	var line: String = str(_data.greeting_lines.get(phase, "Hey there!"))
	GameEvents.dialogue_line_requested.emit(_data.display_name, line, 4.0)
