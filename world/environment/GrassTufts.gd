class_name GrassTufts
extends MultiMeshInstance3D
## Renders wind-swaying crossed-quad voxel grass & flower tufts across yards and parks in 1 draw call.

const VOXEL_SHADER_PATH: String = "res://assets/shaders/voxel_lit.gdshader"
const ATLAS_ALBEDO_PATH: String = "res://assets/textures/atlas_albedo.png"
const ATLAS_NORMAL_PATH: String = "res://assets/textures/atlas_normal.png"
const ATLAS_ORM_PATH: String = "res://assets/textures/atlas_orm.png"
const ATLAS_EMISSION_PATH: String = "res://assets/textures/atlas_emission.png"

const TUFT_SPOTS: Array[Vector3] = [
	Vector3(-28, 0, -10), Vector3(-16, 0, -8), Vector3(-29, 0, 7),
	Vector3(16, 0, -10), Vector3(24, 0, -18), Vector3(74, 0, -10),
	Vector3(82, 0, -24), Vector3(92, 0, -10), Vector3(96, 0, 10),
	Vector3(106, 0, 18), Vector3(114, 0, -14), Vector3(150, 0, -12),
	Vector3(-28, 0, -110), Vector3(28, 0, -110), Vector3(-34, 0, -122),
	Vector3(-88, 0, -16), Vector3(-102, 0, 16), Vector3(-134, 0, -18),
]


func _ready() -> void:
	var shader: Shader = ResourceLoader.load(VOXEL_SHADER_PATH) as Shader
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter(&"use_atlas", true)
	mat.set_shader_parameter(&"use_world_tile_uv", false)
	mat.set_shader_parameter(&"alpha_cutout", true)
	mat.set_shader_parameter(&"wind_sway", 0.85)
	mat.set_shader_parameter(&"use_vertex_ao", false)
	mat.set_shader_parameter(&"atlas_albedo", ResourceLoader.load(ATLAS_ALBEDO_PATH))
	mat.set_shader_parameter(&"atlas_normal", ResourceLoader.load(ATLAS_NORMAL_PATH))
	mat.set_shader_parameter(&"atlas_orm", ResourceLoader.load(ATLAS_ORM_PATH))
	mat.set_shader_parameter(&"atlas_emission", ResourceLoader.load(ATLAS_EMISSION_PATH))

	var arr_mesh := _build_crossed_quad_mesh(mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = arr_mesh
	mm.instance_count = TUFT_SPOTS.size()
	for i: int in range(TUFT_SPOTS.size()):
		var rot_y: float = fmod(float(i) * 1.17, TAU)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rot_y), TUFT_SPOTS[i]))
	multimesh = mm


func _build_crossed_quad_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tile_origin := Vector2(12.0 / 16.0, 2.0 / 16.0) # grass_tuft

	var quads: Array[Array] = [
		[Vector3(-0.45, 0.0, -0.45), Vector3(0.45, 0.0, 0.45), Vector3(0.45, 0.85, 0.45), Vector3(-0.45, 0.85, -0.45)],
		[Vector3(0.45, 0.0, -0.45), Vector3(-0.45, 0.0, 0.45), Vector3(-0.45, 0.85, 0.45), Vector3(0.45, 0.85, -0.45)],
	]
	var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]

	for q: Array in quads:
		var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
		for idx: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_color(Color.WHITE)
			st.set_uv(uvs[idx])
			st.set_uv2(tile_origin)
			st.add_vertex(q[idx] as Vector3)
		for idx: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(-n)
			st.set_color(Color.WHITE)
			st.set_uv(uvs[idx])
			st.set_uv2(tile_origin)
			st.add_vertex(q[idx] as Vector3)

	st.generate_tangents()
	st.set_material(mat)
	return st.commit()
