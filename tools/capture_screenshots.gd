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
