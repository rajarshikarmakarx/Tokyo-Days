extends SceneTree
## Captures GreyboxShowcase screenshots at 08:00, 12:00, 18:00, 23:00, and in rain.

const SHOTS: Array[Dictionary] = [
	{"name": "greybox_0800", "hour": 8, "minute": 0, "weather": &"sunny"},
	{"name": "greybox_1200", "hour": 12, "minute": 0, "weather": &"sunny"},
	{"name": "greybox_1800", "hour": 18, "minute": 0, "weather": &"sunny"},
	{"name": "greybox_2300", "hour": 23, "minute": 0, "weather": &"sunny"},
	{"name": "greybox_rain", "hour": 16, "minute": 30, "weather": &"rainy"},
]

var _out_dir: String = "/home/rishi/.gemini/antigravity/brain/853572ad-521a-43e4-b49e-76fda0ce12b1/scratch/screenshots"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred(&"_run_capture")


func _run_capture() -> void:
	var scene: PackedScene = load("res://world/test/GreyboxShowcase.tscn") as PackedScene
	var inst: Node = scene.instantiate()
	root.add_child(inst)

	var tm: Node = root.get_node("TimeManager")
	var wm: Node = root.get_node("WeatherManager")
	tm.set(&"paused", true)

	await process_frame
	await process_frame

	for shot: Dictionary in SHOTS:
		tm.call(&"set_time", int(shot["hour"]), int(shot["minute"]))
		wm.call(&"set_weather", shot["weather"], true)
		var wait_frames: int = 24 if shot["weather"] == &"rainy" else 6
		for _f: int in range(wait_frames):
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var out_path: String = "%s/%s.png" % [_out_dir, str(shot["name"])]
		img.save_png(out_path)
		print("Saved screenshot:", out_path)

	quit(0)
