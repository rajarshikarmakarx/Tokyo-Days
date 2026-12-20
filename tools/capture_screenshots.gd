extends SceneTree
## Captures Showcase screenshots (defaults to ResidentialShowcase when --residential is passed, else GreyboxShowcase).

const SHOTS_GREYBOX: Array[Dictionary] = [
	{"name": "greybox_0800", "hour": 8, "minute": 0, "weather": &"sunny"},
	{"name": "greybox_1200", "hour": 12, "minute": 0, "weather": &"sunny"},
	{"name": "greybox_1800", "hour": 18, "minute": 0, "weather": &"sunny"},
	{"name": "greybox_2300", "hour": 23, "minute": 0, "weather": &"sunny"},
	{"name": "greybox_rain", "hour": 16, "minute": 30, "weather": &"rainy"},
]

const SHOTS_RESIDENTIAL: Array[Dictionary] = [
	{"name": "residential_0800", "hour": 8, "minute": 0, "weather": &"sunny"},
	{"name": "residential_1800", "hour": 18, "minute": 0, "weather": &"sunny"},
	{"name": "residential_2300", "hour": 23, "minute": 0, "weather": &"sunny"},
	{"name": "residential_rain", "hour": 16, "minute": 30, "weather": &"rainy"},
]

const SHOTS_DISTRICTS: Array[Dictionary] = [
	{"name": "district_recreation", "pos": Vector3(86, 5.5, 4), "rot": Vector3(-0.22, -0.35, 0), "hour": 17, "minute": 45},
	{"name": "district_school", "pos": Vector3(-4, 7.5, -86), "rot": Vector3(-0.18, 0.0, 0), "hour": 15, "minute": 30},
	{"name": "district_commercial", "pos": Vector3(-4, 5.5, 130), "rot": Vector3(-0.22, 0.12, 0), "hour": 18, "minute": 0},
]

var _out_dir: String = "/home/rishi/.gemini/antigravity/brain/853572ad-521a-43e4-b49e-76fda0ce12b1"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred(&"_run_capture")


func _run_capture() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--districts" in args:
		await _run_district_shots()
		quit(0)
		return
	if "--step4" in args:
		await _run_step4_shots()
		quit(0)
		return
	if "--step5" in args:
		await _run_step5_shots()
		quit(0)
		return
	if "--step6" in args:
		await _run_step6_shots()
		quit(0)
		return
	var use_res: bool = "--residential" in args
	var scene_path: String = "res://world/test/ResidentialShowcase.tscn" if use_res else "res://world/test/GreyboxShowcase.tscn"
	var shots: Array[Dictionary] = SHOTS_RESIDENTIAL if use_res else SHOTS_GREYBOX

	var scene: PackedScene = load(scene_path) as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)

	var tm: Node = root.get_node("TimeManager")
	var wm: Node = root.get_node("WeatherManager")
	tm.set(&"paused", true)

	await process_frame
	await process_frame

	for shot: Dictionary in shots:
		tm.call(&"set_time", int(shot["hour"]), int(shot["minute"]))
		wm.call(&"set_weather", shot["weather"], true)
		var wait_frames: int = 24 if shot["weather"] == &"rainy" else 8
		for _f: int in range(wait_frames):
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var out_path: String = "%s/%s.png" % [_out_dir, str(shot["name"])]
		img.save_png(out_path)
		print("Saved screenshot:", out_path)

	quit(0)


func _run_district_shots() -> void:
	var scene: PackedScene = load("res://world/WorldRoot.tscn") as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)

	var tm: Node = root.get_node("TimeManager")
	var wm: Node = root.get_node("WeatherManager")
	tm.set(&"paused", true)
	wm.call(&"set_weather", &"sunny", true)

	var hud: CanvasLayer = inst.get_node_or_null("MinimalHUD") as CanvasLayer
	if hud != null:
		hud.visible = false

	var cam := Camera3D.new()
	cam.fov = 68.0
	inst.add_child(cam)
	cam.current = true

	await process_frame
	await process_frame

	for shot: Dictionary in SHOTS_DISTRICTS:
		cam.global_position = shot["pos"] as Vector3
		cam.rotation = shot["rot"] as Vector3
		tm.call(&"set_time", int(shot["hour"]), int(shot["minute"]))
		for _f: int in range(8):
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var out_path: String = "%s/%s.png" % [_out_dir, str(shot["name"])]
		img.save_png(out_path)
		print("Saved screenshot:", out_path)


func _run_step4_shots() -> void:
	var sky_scene: PackedScene = load("res://world/environment/SkyLightingRig.tscn") as PackedScene
	var wx_scene: PackedScene = load("res://world/environment/WeatherController.tscn") as PackedScene
	var stage := Node3D.new()
	root.add_child(stage)
	stage.add_child(sky_scene.instantiate())
	stage.add_child(wx_scene.instantiate())

	# Flat 16px asphalt floor slab for crisp Step 4 showcase
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.position = Vector3(0.0, -0.2, 0.0)
	var floor_col := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(50.0, 0.4, 40.0)
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	stage.add_child(floor_body)

	var floor_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(50.0, 0.4, 40.0)
	floor_mesh.mesh = box
	floor_mesh.position = Vector3(0.0, -0.2, 0.0)
	var fmat := ShaderMaterial.new()
	fmat.shader = load("res://assets/shaders/voxel_lit.gdshader") as Shader
	fmat.set_shader_parameter(&"atlas_albedo", load("res://assets/textures/atlas_albedo.png"))
	fmat.set_shader_parameter(&"atlas_normal", load("res://assets/textures/atlas_normal.png"))
	fmat.set_shader_parameter(&"atlas_orm", load("res://assets/textures/atlas_orm.png"))
	fmat.set_shader_parameter(&"use_atlas", true)
	fmat.set_shader_parameter(&"use_world_tile_uv", true)
	fmat.set_shader_parameter(&"tile_coord", Vector2(3, 0))
	fmat.set_shader_parameter(&"use_vertex_ao", false)
	floor_mesh.material_override = fmat
	stage.add_child(floor_mesh)

	var cam := Camera3D.new()
	cam.fov = 58.0
	stage.add_child(cam)
	cam.current = true

	var tm: Node = root.get_node("TimeManager")
	var wm: Node = root.get_node("WeatherManager")
	tm.set(&"paused", true)

	var props_root := Node3D.new()
	stage.add_child(props_root)

	# Shot 1: Characters
	var char_paths: Array[String] = [
		"res://core/characters/rigs/NobitaRig.tscn",
		"res://core/characters/rigs/ShizukaRig.tscn",
		"res://core/characters/rigs/SuneoRig.tscn",
		"res://core/characters/rigs/GianRig.tscn",
	]
	for i: int in range(char_paths.size()):
		var inst: Node3D = (load(char_paths[i]) as PackedScene).instantiate() as Node3D
		inst.position = Vector3(-1.95 + float(i) * 1.3, 0.0, 0.0)
		inst.rotation.y = PI * 0.92
		props_root.add_child(inst)
	tm.call(&"set_time", 15, 30)
	wm.call(&"set_weather", &"sunny", true)
	cam.global_position = Vector3(0.0, 1.35, 3.6)
	cam.look_at(Vector3(0.0, 0.85, 0.0), Vector3.UP)
	for _f: int in range(8):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step4_characters.png" % _out_dir)
	print("Saved screenshot: %s/step4_characters.png" % _out_dir)

	for child: Node in props_root.get_children():
		child.queue_free()
	await process_frame

	# Shot 2: Vehicles in rainy dusk (headlights, wet road, glass rain streaks)
	var veh_specs: Array[Dictionary] = [
		{"path": "res://core/vehicles/models/KeiCar.tscn", "pos": Vector3(-5.5, 0.0, 0.0), "rot": PI - 0.42},
		{"path": "res://core/vehicles/models/Hatchback.tscn", "pos": Vector3(-2.6, 0.0, 0.6), "rot": PI - 0.42},
		{"path": "res://core/vehicles/models/Sedan.tscn", "pos": Vector3(0.6, 0.0, 0.0), "rot": PI - 0.42},
		{"path": "res://core/vehicles/models/Van.tscn", "pos": Vector3(4.0, 0.0, -0.5), "rot": PI - 0.42},
		{"path": "res://core/vehicles/Bicycle.tscn", "pos": Vector3(-1.0, 0.0, 3.6), "rot": PI - 0.75},
	]
	for spec: Dictionary in veh_specs:
		var v: Node3D = (load(str(spec["path"])) as PackedScene).instantiate() as Node3D
		v.position = spec["pos"] as Vector3
		v.rotation.y = float(spec["rot"])
		props_root.add_child(v)
	tm.call(&"set_time", 18, 30)
	wm.call(&"set_weather", &"rainy", true)
	cam.global_position = Vector3(-2.2, 2.7, 8.2)
	cam.look_at(Vector3(-0.6, 0.85, 0.2), Vector3.UP)
	for _f: int in range(20):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step4_vehicles.png" % _out_dir)
	print("Saved screenshot: %s/step4_vehicles.png" % _out_dir)

	for child: Node in props_root.get_children():
		child.queue_free()
	await process_frame

	# Shot 3: Props & NPCs at night
	var vend: Node3D = (load("res://core/interaction/VendingMachine.tscn") as PackedScene).instantiate() as Node3D
	vend.position = Vector3(-2.6, 0.0, 1.2)
	props_root.add_child(vend)

	var tl: Node3D = (load("res://world/road_network/TrafficLight.tscn") as PackedScene).instantiate() as Node3D
	tl.position = Vector3(-4.6, 0.0, 0.8)
	props_root.add_child(tl)

	var tc: Node3D = (load("res://core/npc/TrafficVehicleAI.tscn") as PackedScene).instantiate() as Node3D
	tc.position = Vector3(1.6, 0.0, 2.2)
	tc.rotation.y = PI - 0.35
	props_root.add_child(tc)

	var train: Node3D = (load("res://world/road_network/SuburbanTrain.tscn") as PackedScene).instantiate() as Node3D
	train.set_physics_process(false)
	props_root.add_child(train)
	train.position = Vector3(3.0, 0.0, -7.5)
	train.rotation.y = PI * 0.5

	var npc: Node3D = (load("res://core/npc/NPCAgent.tscn") as PackedScene).instantiate() as Node3D
	npc.set(&"archetype", &"dog_walker")
	npc.set_physics_process(false)
	npc.position = Vector3(-0.7, 0.0, 2.6)
	props_root.add_child(npc)

	tm.call(&"set_time", 21, 15)
	wm.call(&"set_weather", &"sunny", true)
	cam.global_position = Vector3(-1.4, 2.5, 9.0)
	cam.look_at(Vector3(-0.6, 1.3, -1.0), Vector3.UP)
	for _f: int in range(12):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step4_props_night.png" % _out_dir)
	print("Saved screenshot: %s/step4_props_night.png" % _out_dir)


func _run_step5_shots() -> void:
	var scene: PackedScene = load("res://world/WorldRoot.tscn") as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)

	var tm: Node = root.get_node("TimeManager")
	var wm: Node = root.get_node("WeatherManager")
	var sm: Node = root.get_node("SeasonManager")
	tm.set(&"paused", true)

	var hud: CanvasLayer = inst.get_node_or_null("MinimalHUD") as CanvasLayer
	if hud != null:
		hud.visible = false

	var cam := Camera3D.new()
	cam.fov = 66.0
	inst.add_child(cam)
	cam.current = true

	await process_frame
	await process_frame

	# 1) Spring canal water + cherry blossom petals
	sm.call(&"set_season", &"spring", 3)
	wm.call(&"set_weather", &"sunny", true)
	tm.call(&"set_time", 16, 45)
	cam.global_position = Vector3(26.5, 3.8, 12.0)
	cam.look_at(Vector3(32.5, 0.2, 2.0), Vector3.UP)
	for _f: int in range(30):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step5_canal_spring.png" % _out_dir)
	print("Saved screenshot: %s/step5_canal_spring.png" % _out_dir)

	# 2) Recreation river water + rain streaks & splashes
	sm.call(&"set_season", &"summer", 2)
	wm.call(&"set_weather", &"rainy", true)
	tm.call(&"set_time", 17, 15)
	cam.global_position = Vector3(148.0, 4.5, 16.0)
	cam.look_at(Vector3(166.0, 0.0, 2.0), Vector3.UP)
	for _f: int in range(24):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step5_river_rain.png" % _out_dir)
	print("Saved screenshot: %s/step5_river_rain.png" % _out_dir)

	# 3) Summer dusk/night fireflies + nearest-N night lights
	sm.call(&"set_season", &"summer", 4)
	wm.call(&"set_weather", &"sunny", true)
	tm.call(&"set_time", 20, 15)
	cam.global_position = Vector3(22.0, 3.2, 10.0)
	cam.look_at(Vector3(32.5, 0.8, 0.0), Vector3.UP)
	for _f: int in range(28):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step5_summer_fireflies.png" % _out_dir)
	print("Saved screenshot: %s/step5_summer_fireflies.png" % _out_dir)

	# 4) Winter snow squares + snow cover
	sm.call(&"set_season", &"winter", 5)
	wm.call(&"set_weather", &"snow", true)
	tm.call(&"set_time", 15, 30)
	cam.global_position = Vector3(-12.0, 4.2, 8.0)
	cam.look_at(Vector3(-20.0, 2.2, -12.0), Vector3.UP)
	for _f: int in range(28):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step5_winter_snow.png" % _out_dir)
	print("Saved screenshot: %s/step5_winter_snow.png" % _out_dir)


func _run_step6_shots() -> void:
	var scene: PackedScene = load("res://world/WorldRoot.tscn") as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)

	var tm: Node = root.get_node("TimeManager")
	var wm: Node = root.get_node("WeatherManager")
	var sm: Node = root.get_node("SeasonManager")
	tm.set(&"paused", true)
	sm.call(&"set_season", &"summer", 1)
	wm.call(&"set_weather", &"sunny", true)
	tm.call(&"set_time", 17, 45)

	await process_frame
	await process_frame
	await process_frame

	var hud: CanvasLayer = inst.get_node("MinimalHUD") as CanvasLayer
	hud.call(&"_on_district_entered", &"residential", "Residential District")
	hud.call(&"_on_interaction_prompt_changed", "Sit on Pipe / Open Gate", true)

	# Stage golden-hour showcase camera & wet-after-rain ground gleam
	wm.call(&"set_weather", &"rainy", true)
	for _f: int in range(8):
		await process_frame
	# Switch instantly back to sunny with residual wetness for golden-hour puddle sheen + sunset god rays
	wm.call(&"set_weather", &"sunny", true)
	RenderingServer.global_shader_parameter_set(&"voxel_wetness", 0.72)

	var pm: Node = hud.call(&"get_photo_mode") as Node

	# 1) Gameplay HUD with pixel clock, 9-slice warm banners, pixel reticle
	var cam_tmp := Camera3D.new()
	cam_tmp.fov = 66.0
	inst.add_child(cam_tmp)
	cam_tmp.global_position = Vector3(-9.0, 3.6, 10.5)
	cam_tmp.look_at(Vector3(-20.0, 2.2, -13.0), Vector3.UP)
	cam_tmp.current = true
	RenderingServer.global_shader_parameter_set(&"voxel_wetness", 0.72)
	for _f: int in range(16):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step6_hud_pixel.png" % _out_dir)
	print("Saved screenshot: %s/step6_hud_pixel.png" % _out_dir)

	# 2) Pause overlay with pixel-art 9-slice buttons & quality presets
	hud.call(&"_toggle_pause")
	for _f: int in range(6):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step6_pause_menu.png" % _out_dir)
	print("Saved screenshot: %s/step6_pause_menu.png" % _out_dir)
	hud.call(&"_toggle_pause")

	# 3) Photo Mode active with HUD hidden + Depth of Field ON (Definition-of-Done Golden Hour Residential)
	pm.call(&"enter_photo_mode")
	var pm_cam: Camera3D = root.get_viewport().get_camera_3d()
	if pm_cam != null:
		pm_cam.global_position = Vector3(-8.0, 3.4, 9.8)
		pm_cam.look_at(Vector3(-20.0, 2.3, -13.5), Vector3.UP)
	pm.set(&"dof_focus_distance", 18.0)
	pm.call(&"toggle_dof")
	pm.call(&"toggle_guide")
	RenderingServer.global_shader_parameter_set(&"voxel_wetness", 0.75)
	for _f: int in range(16):
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/step6_golden_hour_photo.png" % _out_dir)
	print("Saved screenshot: %s/step6_golden_hour_photo.png" % _out_dir)
