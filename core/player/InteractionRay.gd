class_name InteractionRay
extends Node3D
## Combines a forward look ray and short proximity sphere to detect the best Interactable.

@export var max_distance: float = 2.6
@export var proximity_radius: float = 1.4

var current_target: Interactable = null

@onready var _raycast: RayCast3D = $RayCast3D
@onready var _proximity_area: Area3D = $ProximityArea


func _ready() -> void:
	_raycast.target_position = Vector3(0.0, 0.0, -max_distance)
	_raycast.collision_mask = 1 << 4 # Layer 5 = Interactable
	_raycast.collide_with_areas = true
	_raycast.collide_with_bodies = false

	_proximity_area.collision_layer = 0
	_proximity_area.collision_mask = 1 << 4 # Layer 5 = Interactable
	_proximity_area.monitoring = true
	_proximity_area.monitorable = false
	var shape_node: CollisionShape3D = _proximity_area.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node != null and shape_node.shape is SphereShape3D:
		(shape_node.shape as SphereShape3D).radius = proximity_radius


func update_target(actor: Node3D, allow_interact: bool) -> void:
	if not allow_interact:
		_set_current_target(null, actor)
		return

	var best: Interactable = null

	# Align raycast to active camera direction when available.
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		_raycast.global_transform = cam.global_transform
		_raycast.force_raycast_update()
		if _raycast.is_colliding():
			var hit: Object = _raycast.get_collider()
			if hit is Interactable and (hit as Interactable).can_interact(actor):
				best = hit as Interactable

	# Fallback to nearest overlapping interactable in proximity sphere.
	if best == null:
		var best_score: float = -INF
		for area: Area3D in _proximity_area.get_overlapping_areas():
			if area is Interactable:
				var candidate: Interactable = area as Interactable
				if not candidate.can_interact(actor):
					continue
				var dist: float = actor.global_position.distance_to(candidate.global_position)
				var score: float = float(candidate.interaction_priority) * 10.0 - dist
				if score > best_score:
					best_score = score
					best = candidate

	_set_current_target(best, actor)


func trigger_current(actor: Node3D) -> bool:
	if current_target != null and current_target.can_interact(actor):
		current_target.interact(actor)
		return true
	return false


func _set_current_target(next_target: Interactable, actor: Node3D) -> void:
	if next_target == current_target:
		if current_target != null:
			# Refresh prompt text in case object state changed (e.g. Open -> Close Door).
			GameEvents.interaction_prompt_changed.emit(current_target.get_prompt(actor), true)
		return

	current_target = next_target
	if current_target != null:
		GameEvents.interaction_prompt_changed.emit(current_target.get_prompt(actor), true)
	else:
		GameEvents.interaction_prompt_changed.emit("", false)
