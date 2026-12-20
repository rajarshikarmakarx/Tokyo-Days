class_name MainCastNPC
extends CharacterBody3D
## Persistent world representation of non-controlled main cast members (Nobita, Shizuka, Suneo, Gian).

@export var character_id: StringName = &"shizuka"

var _data: CharacterData = null
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") as float

@onready var _visual_root: Node3D = $VisualRoot
@onready var _talk_interactable: Interactable = $TalkInteractable


func _ready() -> void:
	collision_layer = 1 << 2 # Layer 3 = NPC
	collision_mask = (1 << 0) | (1 << 1) # WorldStatic, Player
	_data = CharacterManager.get_character_data(character_id)
	if _data != null:
		_visual_root.scale = Vector3.ONE * _data.height_scale
		if _data.scene_rig != null:
			var rig: Node = _data.scene_rig.instantiate()
			_visual_root.add_child(rig)
		_talk_interactable.prompt_label = "Talk to %s" % _data.display_name
	_talk_interactable.interacted.connect(_on_interacted)
	CharacterManager.register_main_npc(character_id, self)


func _exit_tree() -> void:
	CharacterManager.unregister_main_npc(character_id)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()


func resume_autonomous_schedule() -> void:
	# Extended in Phase 4 with NavigationAgent3D daily schedules.
	pass


func _on_interacted(actor: Node3D) -> void:
	if _data == null:
		return
	var dir_to_actor: Vector3 = actor.global_position - global_position
	dir_to_actor.y = 0.0
	if dir_to_actor.length_squared() > 0.01:
		rotation.y = atan2(-dir_to_actor.x, -dir_to_actor.z)

	var phase: StringName = TimeManager.get_day_phase()
	var line: String = str(_data.greeting_lines.get(phase, "Hey there!"))
	GameEvents.dialogue_line_requested.emit(_data.display_name, line, 4.0)
