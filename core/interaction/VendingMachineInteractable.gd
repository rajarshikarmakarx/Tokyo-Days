class_name VendingMachineInteractable
extends Interactable
## Interactive Japanese drink vending machine with lightweight drink selection UI.

const DRINKS: Array[Dictionary] = [
	{"id": &"canned_coffee", "label": "Canned Coffee (¥130)"},
	{"id": &"melon_soda", "label": "Melon Soda (¥140)"},
	{"id": &"green_tea", "label": "Iced Green Tea (¥140)"},
	{"id": &"ramune", "label": "Ramune Soda (¥150)"},
]

var _active_actor: Node3D = null

@onready var _menu_layer: CanvasLayer = get_node_or_null("../MenuLayer") as CanvasLayer
@onready var _status_label: Label = get_node_or_null("../MenuLayer/CenterContainer/Panel/VBox/StatusLabel") as Label


func _ready() -> void:
	super._ready()
	prompt_label = "Use Vending Machine"
	if _menu_layer != null:
		_menu_layer.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _menu_layer != null and _menu_layer.visible and event.is_action_pressed(&"pause_menu"):
		_close_menu()
		get_viewport().set_input_as_handled()


func interact(actor: Node3D) -> void:
	if not can_interact(actor) or _menu_layer == null:
		return
	_active_actor = actor
	if _status_label != null:
		_status_label.text = "Select a drink"
	_menu_layer.visible = true
	if actor.has_method(&"set_ui_blocking"):
		actor.call(&"set_ui_blocking", true)
	super.interact(actor)


func _on_drink_pressed(index: int) -> void:
	if index < 0 or index >= DRINKS.size():
		return
	var drink: Dictionary = DRINKS[index]
	var item_id: StringName = drink["id"] as StringName
	SaveManager.add_inventory_item(item_id)
	if _status_label != null:
		_status_label.text = "Dispensed: %s!" % String(item_id).replace("_", " ").capitalize()
	GameEvents.dialogue_line_requested.emit("Vending Machine", "*Clunk!* Bought %s." % String(item_id).replace("_", " ").capitalize(), 2.5)
	_close_menu()


func _close_menu() -> void:
	if _menu_layer != null:
		_menu_layer.visible = false
	if _active_actor != null and is_instance_valid(_active_actor) and _active_actor.has_method(&"set_ui_blocking"):
		_active_actor.call(&"set_ui_blocking", false)
	_active_actor = null
