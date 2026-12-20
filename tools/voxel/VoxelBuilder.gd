@tool
class_name VoxelBuilder
extends MeshInstance3D
## Builds greedy-meshed voxel ArrayMeshes with baked vertex AO, atlas UVs, and merged box collisions from JSON blueprints.

const ATLAS_INDEX_PATH: String = "res://assets/textures/atlas_index.json"
const DEFAULT_OPAQUE_MAT_PATH: String = "res://assets/materials/voxel_opaque.tres"
const DEFAULT_GLOW_MAT_PATH: String = "res://assets/materials/voxel_glow.tres"

const GLOW_TILES: Array[StringName] = [&"lamp_glow", &"window_glow", &"vending_display", &"kanji_konbini"]
const NON_SOLID_TILES: Array[StringName] = [&"water", &"grass_tuft", &"flower_tuft"]
const AO_CURVE: Array[float] = [1.0, 0.78, 0.58, 0.40]

static var _atlas_cache: Dictionary = {}

@export_file("*.json") var blueprint_path: String = "":
	set(value):
		blueprint_path = value
		if is_inside_tree():
			rebuild()

@export var voxel_scale: float = 1.0
@export var build_collision: bool = true
@export var collision_layer_bits: int = 1
@export var surface_group: StringName = &""
@export var opaque_material: Material = null
@export var glow_material: Material = null


func _ready() -> void:
	if not blueprint_path.is_empty():
		rebuild()


func rebuild() -> void:
	if blueprint_path.is_empty() or not FileAccess.file_exists(blueprint_path):
		return

	_ensure_atlas_loaded()
	var file: FileAccess = FileAccess.open(blueprint_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("VoxelBuilder: Invalid JSON in '%s'." % blueprint_path)
		return

	var bp: Dictionary = parsed as Dictionary
	var effective_scale: float = float(bp.get("voxel_scale", voxel_scale))
	var grid_data: Dictionary = _populate_voxel_grid(bp)
	var min_pt: Vector3i = grid_data["min"] as Vector3i
	var size: Vector3i = grid_data["size"] as Vector3i
	var voxels: PackedInt32Array = grid_data["voxels"] as PackedInt32Array
	var id_to_tile: Array[StringName] = grid_data["id_to_tile"] as Array[StringName]

	if size.x <= 0 or size.y <= 0 or size.z <= 0:
		return

	var built_mesh: ArrayMesh = _generate_greedy_mesh(min_pt, size, voxels, id_to_tile, effective_scale)
	mesh = built_mesh

	if build_collision:
		_rebuild_merged_collision(min_pt, size, voxels, id_to_tile, effective_scale)


func set_glow_active(active: bool, energy: float = 2.0, color: Color = Color(1.0, 0.84, 0.5)) -> void:
	if mesh == null:
		return
	for surf_idx: int in range(mesh.get_surface_count()):
		var mat: Material = get_active_material(surf_idx)
		if mat is ShaderMaterial:
			var smat: ShaderMaterial = mat as ShaderMaterial
			# Only modulate glow surface (index 1 when present, or explicitly tagged).
			if surf_idx == 1:
				smat.set_shader_parameter(&"emission_energy", energy if active else 0.0)
				smat.set_shader_parameter(&"emission_color", color)


func _ensure_atlas_loaded() -> void:
	if not _atlas_cache.is_empty():
		return
	if not FileAccess.file_exists(ATLAS_INDEX_PATH):
		return
	var file: FileAccess = FileAccess.open(ATLAS_INDEX_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		var root_dict: Dictionary = parsed as Dictionary
		_atlas_cache = root_dict.get("tiles", {}) as Dictionary


func _populate_voxel_grid(bp: Dictionary) -> Dictionary:
	var palette: Dictionary = bp.get("palette", {}) as Dictionary
	var tile_to_id: Dictionary = {}
	var id_to_tile: Array[StringName] = [&""]
	var sparse: Dictionary = {}

	var set_cell := func(x: int, y: int, z: int, tile_name: StringName) -> void:
		if tile_name == &"" or tile_name == &"air":
			sparse.erase(Vector3i(x, y, z))
			return
		var tid: int = int(tile_to_id.get(tile_name, 0))
		if tid == 0:
			tid = id_to_tile.size()
			id_to_tile.append(tile_name)
			tile_to_id[tile_name] = tid
		sparse[Vector3i(x, y, z)] = tid

	# 1. Process coarse boxes first (solid or hollow rectangular fills)
	var boxes: Array = bp.get("boxes", []) as Array
	for box_var: Variant in boxes:
		var box: Dictionary = box_var as Dictionary
		var bmin: Array = box.get("min", [0, 0, 0]) as Array
		var bmax: Array = box.get("max", [0, 0, 0]) as Array
		var tile_name: StringName = StringName(str(box.get("tile", "concrete")))
		var hollow: bool = bool(box.get("hollow", false))
		var x0: int = int(bmin[0])
		var y0: int = int(bmin[1])
		var z0: int = int(bmin[2])
		var x1: int = int(bmax[0])
		var y1: int = int(bmax[1])
		var z1: int = int(bmax[2])
		for y: int in range(y0, y1 + 1):
			for z: int in range(z0, z1 + 1):
				for x: int in range(x0, x1 + 1):
					if hollow and x > x0 and x < x1 and y > y0 and y < y1 and z > z0 and z < z1:
						continue
					set_cell.call(x, y, z, tile_name)

	# 2. Process ASCII Y-layers (overrides boxes so doorways/windows carve cleanly!)
	var layers: Array = bp.get("layers", []) as Array
	for layer_var: Variant in layers:
		var layer: Dictionary = layer_var as Dictionary
		var y: int = int(layer.get("y", 0))
		var y_repeat: int = maxi(1, int(layer.get("repeat_y", 1)))
		var origin: Array = layer.get("origin", [0, 0]) as Array
		var ox: int = int(origin[0])
		var oz: int = int(origin[1]) if origin.size() > 1 else 0
		var rows: Array = layer.get("rows", []) as Array
		for dy: int in range(y_repeat):
			for rz: int in range(rows.size()):
				var row_str: String = str(rows[rz])
				for rx: int in range(row_str.length()):
					var ch: String = row_str.substr(rx, 1)
					if ch == " ":
						continue
					if ch == ".":
						set_cell.call(ox + rx, y + dy, oz + rz, &"air")
						continue
					if palette.has(ch):
						set_cell.call(ox + rx, y + dy, oz + rz, StringName(str(palette[ch])))

	if sparse.is_empty():
		return {"min": Vector3i.ZERO, "size": Vector3i.ZERO, "voxels": PackedInt32Array(), "id_to_tile": id_to_tile}

	var min_x: int = 999999
	var min_y: int = 999999
	var min_z: int = 999999
	var max_x: int = -999999
	var max_y: int = -999999
	var max_z: int = -999999
	for pos_key: Variant in sparse.keys():
		var p: Vector3i = pos_key as Vector3i
		min_x = mini(min_x, p.x)
		min_y = mini(min_y, p.y)
		min_z = mini(min_z, p.z)
		max_x = maxi(max_x, p.x)
		max_y = maxi(max_y, p.y)
		max_z = maxi(max_z, p.z)

	var size := Vector3i(max_x - min_x + 1, max_y - min_y + 1, max_z - min_z + 1)
	var min_pt := Vector3i(min_x, min_y, min_z)
	var total: int = size.x * size.y * size.z
	var voxels := PackedInt32Array()
	voxels.resize(total)
	voxels.fill(0)

	for pos_key: Variant in sparse.keys():
		var p: Vector3i = pos_key as Vector3i
		var lx: int = p.x - min_x
		var ly: int = p.y - min_y
		var lz: int = p.z - min_z
		voxels[lx + size.x * (ly + size.y * lz)] = int(sparse[pos_key])

	return {
		"min": min_pt,
		"size": size,
		"voxels": voxels,
		"id_to_tile": id_to_tile,
	}


func _get_voxel(voxels: PackedInt32Array, size: Vector3i, x: int, y: int, z: int) -> int:
	if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
		return 0
	return voxels[x + size.x * (y + size.y * z)]


func _is_occluding(voxels: PackedInt32Array, size: Vector3i, id_to_tile: Array[StringName], x: int, y: int, z: int) -> bool:
	var tid: int = _get_voxel(voxels, size, x, y, z)
	if tid == 0:
		return false
	var tname: StringName = id_to_tile[tid]
	return tname != &"glass" and tname != &"water" and tname != &"grass_tuft" and tname != &"flower_tuft"


func _generate_greedy_mesh(min_pt: Vector3i, size: Vector3i, voxels: PackedInt32Array, id_to_tile: Array[StringName], vscale: float) -> ArrayMesh:
	var arr_mesh := ArrayMesh.new()
	var st_opaque := SurfaceTool.new()
	var st_glow := SurfaceTool.new()
	st_opaque.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_opaque: bool = false
	var has_glow: bool = false

	var dims: Array[int] = [size.x, size.y, size.z]

	# Sweep along each axis d in {0: X, 1: Y, 2: Z} and both face signs (+1 and -1)
	for d: int in range(3):
		var u: int = (d + 1) % 3
		var v: int = (d + 2) % 3
		var du: int = dims[u]
		var dv: int = dims[v]

		for sign_dir: int in [1, -1]:
			var normal := Vector3.ZERO
			normal[d] = float(sign_dir)

			for slice: int in range(dims[d]):
				# Mask encodes packed key: (tile_id << 8) | ao_packed, 0 = empty/culled
				var mask := PackedInt32Array()
				mask.resize(du * dv)
				mask.fill(0)

				for j: int in range(dv):
					for i: int in range(du):
						var pos := [0, 0, 0]
						pos[d] = slice
						pos[u] = i
						pos[v] = j

						var tid: int = _get_voxel(voxels, size, pos[0], pos[1], pos[2])
						if tid == 0:
							continue

						var npos := [pos[0], pos[1], pos[2]]
						npos[d] += sign_dir
						if _is_occluding(voxels, size, id_to_tile, npos[0], npos[1], npos[2]):
							continue

						var ao4: Array[int] = _compute_face_ao(voxels, size, id_to_tile, npos, d, u, v)
						var ao_packed: int = ao4[0] | (ao4[1] << 2) | (ao4[2] << 4) | (ao4[3] << 6)
						mask[i + j * du] = (tid << 8) | ao_packed

				# Greedy merge 2D mask
				var j: int = 0
				while j < dv:
					var i: int = 0
					while i < du:
						var key: int = mask[i + j * du]
						if key == 0:
							i += 1
							continue

						var w: int = 1
						while i + w < du and mask[(i + w) + j * du] == key:
							w += 1

						var h: int = 1
						var can_grow: bool = true
						while j + h < dv and can_grow:
							for k: int in range(w):
								if mask[(i + k) + (j + h) * du] != key:
									can_grow = false
									break
							if can_grow:
								h += 1

						for hj: int in range(h):
							for wi: int in range(w):
								mask[(i + wi) + (j + hj) * du] = 0

						var tid: int = key >> 8
						var ao_packed: int = key & 0xFF
						var tile_name: StringName = id_to_tile[tid]
						var resolved_tile: StringName = _resolve_face_tile(tile_name, d, sign_dir)
						var is_glow: bool = resolved_tile in GLOW_TILES

						var st: SurfaceTool = st_glow if is_glow else st_opaque
						if is_glow:
							has_glow = true
						else:
							has_opaque = true

						_emit_greedy_quad(st, min_pt, d, u, v, sign_dir, slice, i, j, w, h, normal, ao_packed, resolved_tile, vscale)
						i += w
					j += 1

	if has_opaque:
		var omat: Material = opaque_material if opaque_material != null else ResourceLoader.load(DEFAULT_OPAQUE_MAT_PATH) as Material
		st_opaque.generate_tangents()
		st_opaque.set_material(omat)
		st_opaque.commit(arr_mesh)

	if has_glow:
		var base_gmat: Material = glow_material if glow_material != null else ResourceLoader.load(DEFAULT_GLOW_MAT_PATH) as Material
		# Duplicate so each building's NightLightController modulates independently if needed.
		st_glow.generate_tangents()
		st_glow.set_material(base_gmat.duplicate() as Material)
		st_glow.commit(arr_mesh)

	return arr_mesh


func _resolve_face_tile(tile_name: StringName, axis: int, sign_dir: int) -> StringName:
	# Automatic top/side face mapping for grass blocks!
	if tile_name == &"grass_top" and axis != 1:
		return &"grass_side"
	if tile_name == &"grass_top" and axis == 1 and sign_dir < 0:
		return &"dirt"
	return tile_name


func _compute_face_ao(voxels: PackedInt32Array, size: Vector3i, id_to_tile: Array[StringName], npos: Array, d: int, u: int, v: int) -> Array[int]:
	# 4 corners at (su, sv) in {(-1,-1), (+1,-1), (+1,+1), (-1,+1)}
	var corners: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
	var result: Array[int] = [0, 0, 0, 0]
	for idx: int in range(4):
		var c: Vector2i = corners[idx]
		var s1_pos := [npos[0], npos[1], npos[2]]
		s1_pos[u] += c.x
		var s2_pos := [npos[0], npos[1], npos[2]]
		s2_pos[v] += c.y
		var cr_pos := [npos[0], npos[1], npos[2]]
		cr_pos[u] += c.x
		cr_pos[v] += c.y

		var s1: int = 1 if _is_occluding(voxels, size, id_to_tile, s1_pos[0], s1_pos[1], s1_pos[2]) else 0
		var s2: int = 1 if _is_occluding(voxels, size, id_to_tile, s2_pos[0], s2_pos[1], s2_pos[2]) else 0
		var cr: int = 1 if _is_occluding(voxels, size, id_to_tile, cr_pos[0], cr_pos[1], cr_pos[2]) else 0
		result[idx] = 3 if (s1 == 1 and s2 == 1) else (s1 + s2 + cr)
	return result


func _emit_greedy_quad(
	st: SurfaceTool,
	min_pt: Vector3i,
	d: int,
	u: int,
	v: int,
	sign_dir: int,
	slice: int,
	i: int,
	j: int,
	w: int,
	h: int,
	normal: Vector3,
	ao_packed: int,
	tile_name: StringName,
	vscale: float
) -> void:
	var plane_d: float = float(slice + (1 if sign_dir > 0 else 0) + min_pt[d]) * vscale
	var u0: float = float(i + min_pt[u]) * vscale
	var u1: float = float(i + w + min_pt[u]) * vscale
	var v0: float = float(j + min_pt[v]) * vscale
	var v1: float = float(j + h + min_pt[v]) * vscale

	var p0 := Vector3.ZERO
	var p1 := Vector3.ZERO
	var p2 := Vector3.ZERO
	var p3 := Vector3.ZERO

	p0[d] = plane_d; p0[u] = u0; p0[v] = v0
	p1[d] = plane_d; p1[u] = u1; p1[v] = v0
	p2[d] = plane_d; p2[u] = u1; p2[v] = v1
	p3[d] = plane_d; p3[u] = u0; p3[v] = v1

	var tile_info: Dictionary = _atlas_cache.get(String(tile_name), _atlas_cache.get("concrete", {})) as Dictionary
	var uv_off_arr: Array = tile_info.get("uv_offset", [0.0, 0.0]) as Array
	var tile_origin := Vector2(float(uv_off_arr[0]), float(uv_off_arr[1]))

	var ao0: float = AO_CURVE[ao_packed & 3]
	var ao1: float = AO_CURVE[(ao_packed >> 2) & 3]
	var ao2: float = AO_CURVE[(ao_packed >> 4) & 3]
	var ao3: float = AO_CURVE[(ao_packed >> 6) & 3]

	# Map local UVs so textures orient upright on vertical faces.
	var uv0 := Vector2(0.0, 0.0)
	var uv1 := Vector2(float(w), 0.0)
	var uv2 := Vector2(float(w), float(h))
	var uv3 := Vector2(0.0, float(h))
	if d == 0: # +/-X wall: u=Y (vertical), v=Z (horizontal)
		uv0 = Vector2(0.0, float(w))
		uv1 = Vector2(0.0, 0.0)
		uv2 = Vector2(float(h), 0.0)
		uv3 = Vector2(float(h), float(w))
	elif d == 2: # +/-Z wall: u=X (horizontal), v=Y (vertical)
		uv0 = Vector2(0.0, float(h))
		uv1 = Vector2(float(w), float(h))
		uv2 = Vector2(float(w), 0.0)
		uv3 = Vector2(0.0, 0.0)

	# Godot ArrayMesh front-faces use clockwise (CW) winding from outside:
	# (p1 - p0).cross(p2 - p0) points opposite `normal` for CW triangles.
	var e1: Vector3 = p1 - p0
	var e2: Vector3 = p2 - p0
	var flip_winding: bool = e1.cross(e2).dot(normal) > 0.0

	var pts: Array[Vector3] = [p0, p1, p2, p3]
	var uvs: Array[Vector2] = [uv0, uv1, uv2, uv3]
	var aos: Array[float] = [ao0, ao1, ao2, ao3]

	# Diagonal flip when AO anisotropy differs (eliminates diamond artifacts)
	var indices: PackedInt32Array
	if ao0 + ao2 > ao1 + ao3:
		indices = PackedInt32Array([0, 1, 2, 0, 2, 3]) if not flip_winding else PackedInt32Array([0, 2, 1, 0, 3, 2])
	else:
		indices = PackedInt32Array([1, 2, 3, 1, 3, 0]) if not flip_winding else PackedInt32Array([1, 3, 2, 1, 0, 3])

	for idx: int in indices:
		st.set_normal(normal)
		st.set_color(Color(aos[idx], aos[idx], aos[idx], 1.0))
		st.set_uv(uvs[idx])
		st.set_uv2(tile_origin)
		st.add_vertex(pts[idx])


func _rebuild_merged_collision(min_pt: Vector3i, size: Vector3i, voxels: PackedInt32Array, id_to_tile: Array[StringName], vscale: float) -> void:
	var old_col: Node = get_node_or_null("VoxelCollisionBody")
	if old_col != null:
		old_col.queue_free()

	var body := StaticBody3D.new()
	body.name = "VoxelCollisionBody"
	body.collision_layer = collision_layer_bits
	body.collision_mask = 0
	if surface_group != &"":
		body.add_to_group(surface_group)
	add_child(body)

	# 3D greedy box merging along X -> Z -> Y for minimal collision shapes
	var visited := PackedByteArray()
	visited.resize(size.x * size.y * size.z)
	visited.fill(0)

	for y: int in range(size.y):
		for z: int in range(size.z):
			var x: int = 0
			while x < size.x:
				var idx: int = x + size.x * (y + size.y * z)
				if visited[idx] != 0 or not _is_collidable(voxels[idx], id_to_tile):
					x += 1
					continue

				var wx: int = 1
				while x + wx < size.x:
					var nidx: int = (x + wx) + size.x * (y + size.y * z)
					if visited[nidx] != 0 or not _is_collidable(voxels[nidx], id_to_tile):
						break
					wx += 1

				var wz: int = 1
				var grow_z: bool = true
				while z + wz < size.z and grow_z:
					for kx: int in range(wx):
						var nidx: int = (x + kx) + size.x * (y + size.y * (z + wz))
						if visited[nidx] != 0 or not _is_collidable(voxels[nidx], id_to_tile):
							grow_z = false
							break
					if grow_z:
						wz += 1

				var wy: int = 1
				var grow_y: bool = true
				while y + wy < size.y and grow_y:
					for kz: int in range(wz):
						for kx: int in range(wx):
							var nidx: int = (x + kx) + size.x * ((y + wy) + size.y * (z + kz))
							if visited[nidx] != 0 or not _is_collidable(voxels[nidx], id_to_tile):
								grow_y = false
								break
						if not grow_y:
							break
					if grow_y:
						wy += 1

				for ky: int in range(wy):
					for kz: int in range(wz):
						for kx: int in range(wx):
							visited[(x + kx) + size.x * ((y + ky) + size.y * (z + kz))] = 1

				var col_shape := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(float(wx), float(wy), float(wz)) * vscale
				col_shape.shape = box
				col_shape.position = (Vector3(float(x + min_pt.x) + float(wx) * 0.5, float(y + min_pt.y) + float(wy) * 0.5, float(z + min_pt.z) + float(wz) * 0.5)) * vscale
				body.add_child(col_shape)

				x += wx


func _is_collidable(tid: int, id_to_tile: Array[StringName]) -> bool:
	if tid == 0:
		return false
	return id_to_tile[tid] not in NON_SOLID_TILES
