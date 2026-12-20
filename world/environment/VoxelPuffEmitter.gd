class_name VoxelPuffEmitter
extends RefCounted
## Builds a shared low-cost block-particle dust puff emitter for footsteps and bicycle tires.


static func attach_dust_puff(parent: Node3D, local_pos: Vector3, box_size: float = 0.085) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.position = local_pos
	particles.emitting = false
	particles.amount = 14
	particles.lifetime = 0.42
	particles.local_coords = false

	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ppm.emission_box_extents = Vector3(0.14, 0.04, 0.14)
	ppm.direction = Vector3(0.0, 1.0, 0.0)
	ppm.spread = 55.0
	ppm.initial_velocity_min = 0.45
	ppm.initial_velocity_max = 1.15
	ppm.gravity = Vector3(0.0, -0.6, 0.0)
	ppm.scale_min = 0.65
	ppm.scale_max = 1.15
	particles.process_material = ppm

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.84, 0.80, 0.74, 0.68)
	mat.roughness = 0.92

	var mesh := BoxMesh.new()
	mesh.size = Vector3(box_size, box_size, box_size)
	mesh.material = mat
	particles.draw_pass_1 = mesh

	parent.add_child(particles)
	return particles
