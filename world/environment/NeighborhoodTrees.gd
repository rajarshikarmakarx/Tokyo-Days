class_name NeighborhoodTrees
extends MultiMeshInstance3D
## Renders stylized anime trees across all 5 districts with seasonal palette swaps.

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

var _foliage_mat: StandardMaterial3D = null


func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 2.1
	sphere.height = 3.8
	_foliage_mat = StandardMaterial3D.new()
	sphere.material = _foliage_mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sphere
	mm.instance_count = TREE_POSITIONS.size()

	for i: int in range(TREE_POSITIONS.size()):
		var pos: Vector3 = TREE_POSITIONS[i] + Vector3(0.0, 2.8, 0.0)
		var sc: float = 0.85 + fmod(float(i) * 0.27, 0.45)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))

	multimesh = mm
	GameEvents.season_changed.connect(_on_season_changed)
	_apply_season_color(SeasonManager.current_season)


func _on_season_changed(new_season: StringName, _day_of_season: int) -> void:
	_apply_season_color(new_season)


func _apply_season_color(season_id: StringName) -> void:
	if _foliage_mat == null:
		return
	match season_id:
		SeasonManager.SEASON_SPRING:
			_foliage_mat.albedo_color = Color(0.96, 0.72, 0.80) # Sakura blossoms
		SeasonManager.SEASON_SUMMER:
			_foliage_mat.albedo_color = Color(0.28, 0.62, 0.31) # Vivid summer green
		SeasonManager.SEASON_AUTUMN:
			_foliage_mat.albedo_color = Color(0.86, 0.45, 0.18) # Autumn foliage
		SeasonManager.SEASON_WINTER:
			_foliage_mat.albedo_color = Color(0.76, 0.82, 0.88) # Frosted winter canopy
