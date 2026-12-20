class_name ShopInteractable
extends Interactable
## Shop counter interactable for buying neighborhood snacks & drinks into inventory.

const SHOP_ITEMS: Array[Dictionary] = [
	{"id": &"dorayaki", "label": "Dorayaki (¥180)"},
	{"id": &"onigiri", "label": "Salmon Onigiri (¥150)"},
	{"id": &"melon_pan", "label": "Melon Pan (¥160)"},
	{"id": &"ramune", "label": "Ramune Soda (¥150)"},
]

@export var shop_name: String = "Neighborhood Shop"

var _active_actor: Node3D = null
var _menu_layer: CanvasLayer = null


func _ready() -> void:
	super._ready()
	prompt_label = "Browse %s" % shop_name
	_build_menu_ui()


func _unhandled_input(event: InputEvent) -> void:
	if _menu_layer != null and _menu_layer.visible and event.is_action_pressed(&"pause_menu"):
		_close_menu()
		get_viewport().set_input_as_handled()


func interact(actor: Node3D) -> void:
	if not can_interact(actor) or _menu_layer == null:
		return
	_active_actor = actor
	_menu_layer.visible = true
	if actor.has_method(&"set_ui_blocking"):
		actor.call(&"set_ui_blocking", true)
	super.interact(actor)


func _build_menu_ui() -> void:
	_menu_layer = CanvasLayer.new()
	_menu_layer.layer = 20
	_menu_layer.visible = false
	add_child(_menu_layer)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300.0, 0.0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 8)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = shop_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	for item: Dictionary in SHOP_ITEMS:
		var btn := Button.new()
		var item_id: StringName = item["id"] as StringName
		btn.text = str(item["label"])
		btn.pressed.connect(func() -> void:
			SaveManager.add_inventory_item(item_id)
			var nice_name: String = String(item_id).replace("_", " ").capitalize()
			GameEvents.dialogue_line_requested.emit(shop_name, "Purchased %s!" % nice_name, 2.5)
			_close_menu()
		)
		vbox.add_child(btn)

	var close_btn := Button.new()
	close_btn.text = "Leave Counter"
	close_btn.pressed.connect(_close_menu)
	vbox.add_child(close_btn)


func _close_menu() -> void:
	if _menu_layer != null:
		_menu_layer.visible = false
	if _active_actor != null and is_instance_valid(_active_actor) and _active_actor.has_method(&"set_ui_blocking"):
		_active_actor.call(&"set_ui_blocking", false)
	_active_actor = null
