class_name WorldNavBuilder
extends NavigationRegion3D
## Bakes a unified NavigationMesh across the connected 5-district suburban map at startup.


func _ready() -> void:
	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.geometry_collision_mask = 1 # WorldStatic
	nav_mesh.agent_radius = 0.5
	nav_mesh.agent_height = 1.75
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.cell_size = 0.5
	nav_mesh.cell_height = 0.25
	navigation_mesh = nav_mesh
	call_deferred(&"_bake_async_safe")


func _bake_async_safe() -> void:
	if navigation_mesh != null:
		bake_navigation_mesh(false)
