class_name ChunkMetadata
extends Node3D
## Root metadata & district zone registry for each modular world chunk.

@export var district_id: StringName = &"residential"
@export var display_name: String = "Residential District"
@export var chunk_grid_coord: Vector2i = Vector2i.ZERO
@export var chunk_size_meters: Vector2 = Vector2(200.0, 200.0)


func get_road_anchors() -> Array[RoadAnchor]:
	var anchors: Array[RoadAnchor] = []
	for child: Node in get_children():
		if child is RoadAnchor:
			anchors.append(child as RoadAnchor)
	return anchors


func notify_player_entered() -> void:
	GameEvents.district_entered.emit(district_id, display_name)
