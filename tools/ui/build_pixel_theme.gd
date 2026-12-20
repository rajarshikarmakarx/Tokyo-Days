extends SceneTree
## Builds res://assets/ui/voxel_pixel_theme.tres using the generated OFL pixel font and 9-slice textures.


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui"))

	var font: FontFile = load("res://assets/fonts/TokyoDaysPixel.ttf") as FontFile
	if font != null:
		font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		font.hinting = TextServer.HINTING_NONE
		font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 14

	var sb_dark := _make_nine_slice("res://assets/textures/ui/panel_dark.png", 14, 10)
	var sb_warm := _make_nine_slice("res://assets/textures/ui/panel_warm.png", 14, 10)
	var sb_btn_norm := _make_nine_slice("res://assets/textures/ui/btn_normal.png", 12, 8)
	var sb_btn_hov := _make_nine_slice("res://assets/textures/ui/btn_hover.png", 12, 8)
	var sb_btn_prs := _make_nine_slice("res://assets/textures/ui/btn_pressed.png", 12, 8)

	theme.set_stylebox(&"panel", &"PanelContainer", sb_dark)
	theme.set_stylebox(&"panel", &"Panel", sb_dark)
	theme.set_stylebox(&"normal", &"Button", sb_btn_norm)
	theme.set_stylebox(&"hover", &"Button", sb_btn_hov)
	theme.set_stylebox(&"pressed", &"Button", sb_btn_prs)
	theme.set_stylebox(&"focus", &"Button", sb_btn_hov)

	theme.set_color(&"font_color", &"Label", Color(0.95, 0.96, 0.98))
	theme.set_color(&"font_shadow_color", &"Label", Color(0.05, 0.06, 0.09, 0.85))
	theme.set_constant(&"shadow_offset_x", &"Label", 2)
	theme.set_constant(&"shadow_offset_y", &"Label", 2)

	theme.set_color(&"font_color", &"Button", Color(0.95, 0.97, 1.0))
	theme.set_color(&"font_hover_color", &"Button", Color(1.0, 0.94, 0.68))
	theme.set_color(&"font_pressed_color", &"Button", Color(0.84, 0.9, 0.98))

	ResourceSaver.save(theme, "res://assets/ui/voxel_pixel_theme.tres")
	ResourceSaver.save(sb_warm, "res://assets/ui/panel_warm_style.tres")
	print("Saved voxel_pixel_theme.tres and panel_warm_style.tres")
	quit(0)


func _make_nine_slice(tex_path: String, pad_x: float, pad_y: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(tex_path) as Texture2D
	sb.texture_margin_left = 6.0
	sb.texture_margin_top = 6.0
	sb.texture_margin_right = 6.0
	sb.texture_margin_bottom = 6.0
	sb.content_margin_left = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_right = pad_x
	sb.content_margin_bottom = pad_y
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return sb
