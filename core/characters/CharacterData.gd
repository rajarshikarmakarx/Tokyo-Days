class_name CharacterData
extends Resource
## Defines visual, physical, and schedule/dialogue metadata for a main character.

@export var id: StringName = &"nobita"
@export var display_name: String = "Nobita"
@export var scene_rig: PackedScene = null
@export var home_anchor_id: StringName = &"nobita_house"
@export var height_scale: float = 1.0
@export var walk_speed_modifier: float = 1.0
@export var primary_color: Color = Color(0.95, 0.82, 0.22)
@export var greeting_lines: Dictionary = {
	&"morning": "Good morning!",
	&"afternoon": "Nice weather today.",
	&"evening": "The sky is turning orange...",
	&"night": "It's getting late.",
}
