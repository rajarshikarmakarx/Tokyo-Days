extends Node
## Registry and player/NPC handoff coordinator for Nobita, Shizuka, Suneo, and Gian.

const DEFAULT_CHARACTER_ID: StringName = &"nobita"
const CHARACTER_RESOURCE_PATHS: Dictionary = {
	&"nobita": "res://core/characters/nobita.tres",
	&"shizuka": "res://core/characters/shizuka.tres",
	&"suneo": "res://core/characters/suneo.tres",
	&"gian": "res://core/characters/gian.tres",
}

var active_character_id: StringName = DEFAULT_CHARACTER_ID

var _roster: Dictionary = {} ## StringName -> CharacterData
var _player_node: Node3D = null
var _npc_nodes: Dictionary = {} ## StringName -> Node3D
var _cached_states: Dictionary = {} ## StringName -> Dictionary (position, rotation_y)


func _ready() -> void:
	_load_roster()


func get_roster_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for key: StringName in CHARACTER_RESOURCE_PATHS.keys():
		ids.append(key)
	return ids


func get_character_data(character_id: StringName) -> CharacterData:
	return _roster.get(character_id, null) as CharacterData


func get_active_character_data() -> CharacterData:
	return get_character_data(active_character_id)


func register_player(player_node: Node3D) -> void:
	_player_node = player_node
	if _player_node != null and _player_node.has_method(&"apply_character_data"):
		var data: CharacterData = get_active_character_data()
		if data != null:
			_player_node.call(&"apply_character_data", data)


func register_main_npc(character_id: StringName, npc_node: Node3D) -> void:
	if character_id not in CHARACTER_RESOURCE_PATHS:
		push_warning("CharacterManager: Attempted to register unknown NPC id '%s'." % character_id)
		return
	_npc_nodes[character_id] = npc_node
	if character_id == active_character_id and npc_node != null:
		# Active player character should not also walk around as a duplicate NPC.
		npc_node.visible = false
		npc_node.process_mode = Node.PROCESS_MODE_DISABLED


func unregister_main_npc(character_id: StringName) -> void:
	_npc_nodes.erase(character_id)


func switch_character(target_id: StringName) -> bool:
	if target_id not in CHARACTER_RESOURCE_PATHS:
		push_warning("CharacterManager: Cannot switch to unknown character '%s'." % target_id)
		return false
	if target_id == active_character_id:
		return true

	var previous_id: StringName = active_character_id

	# Cleanly exit vehicles or seats before swapping active character control.
	if _player_node != null and _player_node.has_method(&"prepare_for_character_switch"):
		_player_node.call(&"prepare_for_character_switch")

	var old_transform: Transform3D = _player_node.global_transform if _player_node != null else Transform3D.IDENTITY
	_cached_states[previous_id] = {
		"position": old_transform.origin,
		"rotation_y": old_transform.basis.get_euler().y,
	}

	var target_transform: Transform3D = _resolve_target_transform(target_id, old_transform)

	# Hand off previous character back to its NPC instance if present.
	var prev_npc: Node3D = _npc_nodes.get(previous_id, null) as Node3D
	if prev_npc != null:
		prev_npc.global_transform = old_transform
		prev_npc.visible = true
		prev_npc.process_mode = Node.PROCESS_MODE_INHERIT
		if prev_npc.has_method(&"resume_autonomous_schedule"):
			prev_npc.call(&"resume_autonomous_schedule")

	# Disable the target's NPC body while player controls them.
	var next_npc: Node3D = _npc_nodes.get(target_id, null) as Node3D
	if next_npc != null:
		next_npc.visible = false
		next_npc.process_mode = Node.PROCESS_MODE_DISABLED

	active_character_id = target_id

	if _player_node != null:
		_player_node.global_transform = target_transform
		var next_data: CharacterData = get_active_character_data()
		if next_data != null and _player_node.has_method(&"apply_character_data"):
			_player_node.call(&"apply_character_data", next_data)

	GameEvents.character_switched.emit(previous_id, active_character_id)
	return true


func serialize_cast_states() -> Dictionary:
	var result: Dictionary = {}
	for id: StringName in CHARACTER_RESOURCE_PATHS.keys():
		if id == active_character_id and _player_node != null:
			result[String(id)] = _transform_to_dict(_player_node.global_transform)
		elif _npc_nodes.has(id) and _npc_nodes[id] != null:
			var npc: Node3D = _npc_nodes[id] as Node3D
			result[String(id)] = _transform_to_dict(npc.global_transform)
		elif _cached_states.has(id):
			var cached: Dictionary = _cached_states[id] as Dictionary
			var pos: Vector3 = cached.get("position", Vector3.ZERO)
			result[String(id)] = {
				"position": [pos.x, pos.y, pos.z],
				"rotation_y": float(cached.get("rotation_y", 0.0)),
			}
	return result


func restore_cast_states(cast_data: Dictionary, active_id: StringName) -> void:
	if active_id in CHARACTER_RESOURCE_PATHS:
		active_character_id = active_id
	for id_str: String in cast_data.keys():
		var id: StringName = StringName(id_str)
		if id not in CHARACTER_RESOURCE_PATHS:
			continue
		var entry: Dictionary = cast_data[id_str] as Dictionary
		var pos_arr: Array = entry.get("position", [0.0, 0.0, 0.0]) as Array
		if pos_arr.size() == 3:
			var pos := Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
			var rot_y: float = float(entry.get("rotation_y", 0.0))
			_cached_states[id] = {"position": pos, "rotation_y": rot_y}
			if _npc_nodes.has(id) and _npc_nodes[id] != null and id != active_character_id:
				var npc: Node3D = _npc_nodes[id] as Node3D
				npc.global_position = pos
				npc.rotation.y = rot_y
	if _player_node != null:
		register_player(_player_node)


func _load_roster() -> void:
	_roster.clear()
	for id: StringName in CHARACTER_RESOURCE_PATHS.keys():
		var path: String = CHARACTER_RESOURCE_PATHS[id]
		if ResourceLoader.exists(path):
			var res: Resource = ResourceLoader.load(path)
			if res is CharacterData:
				_roster[id] = res
			else:
				push_warning("CharacterManager: Resource at '%s' is not CharacterData." % path)


func _resolve_target_transform(target_id: StringName, fallback: Transform3D) -> Transform3D:
	var target_npc: Node3D = _npc_nodes.get(target_id, null) as Node3D
	if target_npc != null:
		return target_npc.global_transform
	if _cached_states.has(target_id):
		var cached: Dictionary = _cached_states[target_id] as Dictionary
		var pos: Vector3 = cached.get("position", fallback.origin)
		var rot_y: float = float(cached.get("rotation_y", 0.0))
		return Transform3D(Basis(Vector3.UP, rot_y), pos)
	return fallback


func _transform_to_dict(t: Transform3D) -> Dictionary:
	return {
		"position": [t.origin.x, t.origin.y, t.origin.z],
		"rotation_y": t.basis.get_euler().y,
	}
