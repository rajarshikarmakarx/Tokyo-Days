@tool
class_name RoadAnchor
extends Marker3D
## Standardized chunk-edge road socket for left-hand traffic chunk assembly.

@export var anchor_id: StringName = &"road_north"
@export var road_width: float = 6.0
@export var lane_count: int = 2
@export var is_left_hand_traffic: bool = true
@export var connected_chunk_id: StringName = &""
