class_name NeighborhoodTrees
extends Node3D
## Renders blocky cube-cluster voxel trees across all 5 districts via batched MultiMeshes with seasonal leaves.

const VOXEL_SHADER_PATH: String = "res://assets/shaders/voxel_lit.gdshader"
const ATLAS_ALBEDO_PATH: String = "res://assets/textures/atlas_albedo.png"
const ATLAS_NORMAL_PATH: String = "res://assets/textures/atlas_normal.png"
const ATLAS_ORM_PATH: String = "res://assets/textures/atlas_orm.png"
const ATLAS_EMISSION_PATH: String = "res://assets/textures/atlas_emission.png"

const TREE_POSITIONS: Array[Vector3] = [
	Vector3(-27, 0, -14),
	Vector3(-13, 0, -14),
	Vector3(-30, 0, 12),
	Vector3(18, 0, -15),
	Vector3(78, 0, -24),
	Vector3(82, 0, -4),
	Vector3(96, 0, 18),
	Vector3(106, 0, 22),
	Vector3(154, 0, -18),
	Vector3(154, 0, 22),
	Vector3(-22, 0, -104),
	Vector3(22, 0, -104),
	Vector3(-36, 0, -132),
	Vector3(36, 0, -132),
	Vector3(-28, 0, 102),
	Vector3(24, 0, 102),
]

## Cube offsets forming a natural Minecraft-style stepped canopy around trunk top
const CANOPY_CUBES: Array[Vector3] = [
	Vector3(0, 3.5, 0),
	Vector3(-1, 3.5, 0),
	Vector3(1, 3.5, 0),
	Vector3(0, 3.5, -1),
	Vector3(0, 3.5, 1),
	Vector3(-1, 3.5, -1),
	Vector3(1, 3.5, 1),
	Vector3(0, 4.5, 0),
	Vector3(-0.5, 4.5, 0.5),
	Vector3(0.5, 4.5, -0.5),
]

var _leaves_mat: ShaderMaterial = null


func _ready() -> void:
	var shader: Shader = ResourceLoader.load(VOXEL_SHADER_PATH) as Shader
	var alb: Texture2D = ResourceLoader.load(ATLAS_ALBEDO_PATH) as Texture2D
	var nrm: Texture2D = ResourceLoader.load(ATLAS_NORMAL_PATH) as Texture2D
	var orm: Texture2D = ResourceLoader.load(ATLAS_ORM_PATH) as Texture2D
	var em: Texture2D = ResourceLoader.load(ATLAS_EMISSION_PATH) as Texture2D

	# Trunk MultiMesh (1x3x1 bark columns)
	var trunk_mat := ShaderMaterial.new()
	trunk_mat.shader = shader
	trunk_mat.set_shader_parameter(&"use_atlas", true)
	trunk_mat.set_shader_parameter(&"use_world_tile_uv", true)
	trunk_mat.set_shader_parameter(&"tile_coord", Vector2(14, 1)) # bark
	trunk_mat.set_shader_parameter(&"use_vertex_ao", false)
	trunk_mat.set_shader_parameter(&"atlas_albedo", alb)
	trunk_mat.set_shader_parameter(&"atlas_normal", nrm)
	trunk_mat.set_shader_parameter(&"atlas_orm", orm)
	trunk_mat.set_shader_parameter(&"atlas_emission", em)

	var trunk_mesh := BoxMesh.new()
	trunk_mesh.size = Vector3(1.0, 3.0, 1.0)
	trunk_mesh.material = trunk_mat

	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	trunk_mm.mesh = trunk_mesh
	trunk_mm.instance_count = TREE_POSITIONS.size()
	for i: int in range(TREE_POSITIONS.size()):
		trunk_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, TREE_POSITIONS[i] + Vector3(0.0, 1.5, 0.0)))

	var trunk_inst := MultiMeshInstance3D.new()
	trunk_inst.name = "TrunksMultiMesh"
	trunk_inst.multimesh = trunk_mm
	add_child(trunk_inst)

	# Foliage Cube-Cluster MultiMesh (alpha cutout + wind sway)
	_leaves_mat = ShaderMaterial.new()
	_leaves_mat.shader = shader
	_leaves_mat.set_shader_parameter(&"use_atlas", true)
	_leaves_mat.set_shader_parameter(&"use_world_tile_uv", true)
	_leaves_mat.set_shader_parameter(&"alpha_cutout", true)
	_leaves_mat.set_shader_parameter(&"wind_sway", 0.55)
	_leaves_mat.set_shader_parameter(&"use_vertex_ao", false)
	_leaves_mat.set_shader_parameter(&"atlas_albedo", alb)
	_leaves_mat.set_shader_parameter(&"atlas_normal", nrm)
	_leaves_mat.set_shader_parameter(&"atlas_orm", orm)
	_leaves_mat.set_shader_parameter(&"atlas_emission", em)

	var leaf_mesh := BoxMesh.new()
	leaf_mesh.size = Vector3(1.5, 1.2, 1.5)
	leaf_mesh.material = _leaves_mat

	var leaf_mm := MultiMesh.new()
	leaf_mm.transform_format = MultiMesh.TRANSFORM_3D
	leaf_mm.mesh = leaf_mesh
	leaf_mm.instance_count = TREE_POSITIONS.size() * CANOPY_CUBES.size()

	var idx: int = 0
	for base_pos: Vector3 in TREE_POSITIONS:
		for offset: Vector3 in CANOPY_CUBES:
			leaf_mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY, base_pos + offset))
			idx += 1

	var leaf_inst := MultiMeshInstance3D.new()
	leaf_inst.name = "LeavesMultiMesh"
	leaf_inst.multimesh = leaf_mm
	add_child(leaf_inst)

	GameEvents.season_changed.connect(_on_season_changed)
	_apply_season_tile(SeasonManager.current_season)


func _on_season_changed(new_season: StringName, _day_of_season: int) -> void:
	_apply_season_tile(new_season)


func _apply_season_tile(season_id: StringName) -> void:
	if _leaves_mat == null:
		return
	match season_id:
		SeasonManager.SEASON_SPRING:
			_leaves_mat.set_shader_parameter(&"tile_coord", Vector2(9, 1)) # leaves_spring
		SeasonManager.SEASON_SUMMER:
			_leaves_mat.set_shader_parameter(&"tile_coord", Vector2(10, 1)) # leaves_summer
		SeasonManager.SEASON_AUTUMN:
			_leaves_mat.set_shader_parameter(&"tile_coord", Vector2(11, 1)) # leaves_autumn
		SeasonManager.SEASON_WINTER:
			_leaves_mat.set_shader_parameter(&"tile_coord", Vector2(12, 1)) # leaves_snow
