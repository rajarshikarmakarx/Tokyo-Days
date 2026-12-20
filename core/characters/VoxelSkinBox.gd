@tool
class_name VoxelSkinBox
extends MeshInstance3D
## Generates a 64x64 Minecraft-style UV-mapped cuboid mesh with NEAREST pixel filtering.

@export var skin_texture: Texture2D = null:
	set(value):
		skin_texture = value
		if is_inside_tree():
			_rebuild()

@export var box_px: Vector3i = Vector3i(8, 8, 8):
	set(value):
		box_px = value
		if is_inside_tree():
			_rebuild()

@export var uv_origin_px: Vector2i = Vector2i.ZERO:
	set(value):
		uv_origin_px = value
		if is_inside_tree():
			_rebuild()

@export var pixel_size_m: float = 0.052:
	set(value):
		pixel_size_m = value
		if is_inside_tree():
			_rebuild()

@export var expand_m: float = 0.0:
	set(value):
		expand_m = value
		if is_inside_tree():
			_rebuild()

@export var alpha_cutout: bool = false
@export var center_offset: Vector3 = Vector3.ZERO


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	var w: int = box_px.x
	var h: int = box_px.y
	var d: int = box_px.z
	var hx: float = float(w) * pixel_size_m * 0.5 + expand_m
	var hy: float = float(h) * pixel_size_m * 0.5 + expand_m
	var hz: float = float(d) * pixel_size_m * 0.5 + expand_m

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 8 corners centered + center_offset
	var c000 := Vector3(-hx, -hy, -hz) + center_offset
	var c100 := Vector3(hx, -hy, -hz) + center_offset
	var c110 := Vector3(hx, hy, -hz) + center_offset
	var c010 := Vector3(-hx, hy, -hz) + center_offset
	var c001 := Vector3(-hx, -hy, hz) + center_offset
	var c101 := Vector3(hx, -hy, hz) + center_offset
	var c111 := Vector3(hx, hy, hz) + center_offset
	var c011 := Vector3(-hx, hy, hz) + center_offset

	var ox: int = uv_origin_px.x
	var oy: int = uv_origin_px.y

	# Note: Character faces -Z in Godot local space, so Front = -Z face!
	_add_face(st, [c100, c000, c010, c110], Vector3(0, 0, -1), ox + d, oy + d, w, h) # Front (-Z)
	_add_face(st, [c001, c101, c111, c011], Vector3(0, 0, 1), ox + d + w + d, oy + d, w, h) # Back (+Z)
	_add_face(st, [c000, c001, c011, c010], Vector3(-1, 0, 0), ox, oy + d, d, h) # Right (-X)
	_add_face(st, [c101, c100, c110, c111], Vector3(1, 0, 0), ox + d + w, oy + d, d, h) # Left (+X)
	_add_face(st, [c010, c011, c111, c110], Vector3(0, 1, 0), ox + d, oy, w, d) # Top (+Y)
	_add_face(st, [c001, c000, c100, c101], Vector3(0, -1, 0), ox + d + w, oy, w, d) # Bottom (-Y)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = skin_texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.85
	if alpha_cutout:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.4

	st.set_material(mat)
	mesh = st.commit()


func _add_face(st: SurfaceTool, pts: Array[Vector3], n: Vector3, u_px: int, v_px: int, pw: int, ph: int) -> void:
	var u0: float = (float(u_px) + 0.02) / 64.0
	var v0: float = (float(v_px) + 0.02) / 64.0
	var u1: float = (float(u_px + pw) - 0.02) / 64.0
	var v1: float = (float(v_px + ph) - 0.02) / 64.0

	var uvs: Array[Vector2] = [
		Vector2(u0, v1),
		Vector2(u1, v1),
		Vector2(u1, v0),
		Vector2(u0, v0),
	]

	var e1: Vector3 = pts[1] - pts[0]
	var e2: Vector3 = pts[2] - pts[0]
	var order: PackedInt32Array = PackedInt32Array([0, 3, 2, 0, 2, 1]) if e1.cross(e2).dot(n) > 0.0 else PackedInt32Array([0, 1, 2, 0, 2, 3])
	for idx: int in order:
		st.set_normal(n)
		st.set_uv(uvs[idx])
		st.add_vertex(pts[idx])
