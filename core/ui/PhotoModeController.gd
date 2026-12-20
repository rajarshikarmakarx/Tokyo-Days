class_name PhotoModeController
extends Node
## Free-camera Photo Mode with HUD hiding, FOV zoom, and optional Depth of Field.

signal photo_mode_changed(active: bool)

@export var fly_speed: float = 9.0
@export var fast_multiplier: float = 2.6
@export var mouse_sensitivity: float = 0.0024

var is_active: bool = false
var dof_enabled: bool = false
var guide_visible: bool = true
var dof_focus_distance: float = 12.0

var _photo_cam: Camera3D = null
var _prev_cam: Camera3D = null
var _cam_attrs: CameraAttributesPractical = null
var _yaw: float = 0.0
var _pitch: float = 0.0
var _dragging: bool = false

var _bar_panel: PanelContainer = null
var _status_label: Label = null


func setup_ui(bar_panel: PanelContainer, status_label: Label) -> void:
	_bar_panel = bar_panel
	_status_label = status_label
	if _bar_panel != null:
		_bar_panel.visible = false


func toggle() -> void:
	if is_active:
		exit_photo_mode()
	else:
		enter_photo_mode()


func enter_photo_mode() -> void:
	if is_active:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	_prev_cam = vp.get_camera_3d()

	if _photo_cam == null:
		_photo_cam = Camera3D.new()
		_photo_cam.name = &"PhotoModeCamera"
		get_tree().root.add_child(_photo_cam)

	if _prev_cam != null and is_instance_valid(_prev_cam):
		_photo_cam.global_transform = _prev_cam.global_transform
		_photo_cam.fov = _prev_cam.fov
	else:
		_photo_cam.global_position = Vector3(0.0, 4.0, 8.0)
		_photo_cam.fov = 68.0

	var euler: Vector3 = _photo_cam.global_transform.basis.get_euler()
	_yaw = euler.y
	_pitch = clampf(euler.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	_photo_cam.current = true

	if _cam_attrs == null:
		_cam_attrs = CameraAttributesPractical.new()
	_apply_dof_settings()

	is_active = true
	guide_visible = true
	if _bar_panel != null:
		_bar_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_refresh_status_label()
	photo_mode_changed.emit(true)


func exit_photo_mode() -> void:
	if not is_active:
		return
	is_active = false
	if _photo_cam != null:
		_photo_cam.attributes = null
		_photo_cam.current = false
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	if _bar_panel != null:
		_bar_panel.visible = false
	_refresh_status_label()
	photo_mode_changed.emit(false)


func toggle_dof() -> void:
	dof_enabled = not dof_enabled
	_apply_dof_settings()
	_refresh_status_label()


func toggle_guide() -> void:
	guide_visible = not guide_visible
	if _bar_panel != null:
		_bar_panel.visible = is_active and guide_visible


func _exit_tree() -> void:
	if _photo_cam != null and is_instance_valid(_photo_cam):
		_photo_cam.queue_free()
		_photo_cam = null


func _input(event: InputEvent) -> void:
	if not is_active or _photo_cam == null:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if mb.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_photo_cam.fov = clampf(_photo_cam.fov - 3.0, 24.0, 100.0)
			_refresh_status_label()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_photo_cam.fov = clampf(_photo_cam.fov + 3.0, 24.0, 100.0)
			_refresh_status_label()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _dragging:
			_yaw -= mm.relative.x * mouse_sensitivity
			_pitch = clampf(_pitch - mm.relative.y * mouse_sensitivity, deg_to_rad(-85.0), deg_to_rad(85.0))
			_apply_cam_rotation()
	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			match ke.keycode:
				KEY_B:
					toggle_dof()
				KEY_H:
					toggle_guide()
				KEY_BRACKETLEFT:
					dof_focus_distance = clampf(dof_focus_distance - 2.0, 2.0, 80.0)
					_apply_dof_settings()
					_refresh_status_label()
				KEY_BRACKETRIGHT:
					dof_focus_distance = clampf(dof_focus_distance + 2.0, 2.0, 80.0)
					_apply_dof_settings()
					_refresh_status_label()
				KEY_SPACE, KEY_F12:
					_capture_photo()


func _process(delta: float) -> void:
	if not is_active or _photo_cam == null:
		return

	var key_yaw: float = Input.get_axis(&"ui_right", &"ui_left")
	var key_pitch: float = Input.get_axis(&"ui_down", &"ui_up")
	if absf(key_yaw) > 0.01 or absf(key_pitch) > 0.01:
		_yaw += key_yaw * 1.8 * delta
		_pitch = clampf(_pitch + key_pitch * 1.4 * delta, deg_to_rad(-85.0), deg_to_rad(85.0))
		_apply_cam_rotation()

	var move_vec := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		move_vec -= _photo_cam.global_transform.basis.z
	if Input.is_key_pressed(KEY_S):
		move_vec += _photo_cam.global_transform.basis.z
	if Input.is_key_pressed(KEY_A):
		move_vec -= _photo_cam.global_transform.basis.x
	if Input.is_key_pressed(KEY_D):
		move_vec += _photo_cam.global_transform.basis.x
	if Input.is_key_pressed(KEY_E):
		move_vec += Vector3.UP
	if Input.is_key_pressed(KEY_Q):
		move_vec += Vector3.DOWN

	if move_vec.length_squared() > 0.001:
		var spd: float = fly_speed * (fast_multiplier if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		_photo_cam.global_position += move_vec.normalized() * spd * delta


func _apply_cam_rotation() -> void:
	if _photo_cam != null:
		_photo_cam.global_basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)


func _apply_dof_settings() -> void:
	if _photo_cam == null or _cam_attrs == null:
		return
	if dof_enabled:
		_cam_attrs.dof_blur_far_enabled = true
		_cam_attrs.dof_blur_far_distance = dof_focus_distance + 4.0
		_cam_attrs.dof_blur_far_transition = maxf(4.0, dof_focus_distance * 0.65)
		_cam_attrs.dof_blur_near_enabled = true
		_cam_attrs.dof_blur_near_distance = maxf(0.8, dof_focus_distance - 2.5)
		_cam_attrs.dof_blur_near_transition = 1.8
		_cam_attrs.dof_blur_amount = 0.14
		_photo_cam.attributes = _cam_attrs
	else:
		_photo_cam.attributes = null


func _refresh_status_label() -> void:
	if _status_label == null:
		return
	var fov_deg: int = int(round(_photo_cam.fov)) if _photo_cam != null else 68
	var dof_str: String = "ON (%.0fm)" % dof_focus_distance if dof_enabled else "OFF"
	_status_label.text = "PHOTO MODE  [WASD/QE] Move  [Wheel] FOV %d  [B] DOF: %s  [[]/[]] Focus  [H] Hide  [Space] Snap  [P] Exit" % [fov_deg, dof_str]


func _capture_photo() -> void:
	if _bar_panel != null:
		_bar_panel.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://photos"))
		var out_path: String = "user://photos/tokyo_days_%d.png" % Time.get_ticks_msec()
		img.save_png(out_path)
	if _bar_panel != null and is_active and guide_visible:
		_bar_panel.visible = true
