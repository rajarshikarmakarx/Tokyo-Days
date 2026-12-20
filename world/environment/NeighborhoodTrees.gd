class_name NeighborhoodTrees
extends MultiMeshInstance3D
## Renders stylized anime trees across yards, school courtyard, and riverbank in a single draw call.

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


func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 2.1
	sphere.height = 3.8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.62, 0.31)
	sphere.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sphere
	mm.instance_count = TREE_POSITIONS.size()

	for i: int in range(TREE_POSITIONS.size()):
		var pos: Vector3 = TREE_POSITIONS[i] + Vector3(0.0, 2.8, 0.0)
		var sc: float = 0.85 + fmod(float(i) * 0.27, 0.45)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))

	multimesh = mm
