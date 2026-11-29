extends Node2D
## Responsive on-screen controls for touch devices. The web canvas is sized by Godot;
## positions are recalculated whenever the phone rotates or the viewport changes.

const TOUCH_BUTTON_DEFS: Array[Dictionary] = [
	{"action": "move_left", "texture": "res://assets/ui/mobile/mobile_left.svg"},
	{"action": "move_right", "texture": "res://assets/ui/mobile/mobile_right.svg"},
	{"action": "touch_climb_up", "texture": "res://assets/ui/mobile/mobile_up.svg"},
	{"action": "touch_climb_down", "texture": "res://assets/ui/mobile/mobile_down.svg"},
	{"action": "jump", "texture": "res://assets/ui/mobile/mobile_jump.svg"},
	{"action": "touch_interact", "texture": "res://assets/ui/mobile/mobile_use.svg"},
]

const BUTTON_TEXTURE_SIZE: float = 128.0
const BUTTON_SHAPE_RADIUS: float = 58.0

var _buttons: Dictionary = {}


func _ready() -> void:
	visible = _supports_touch_input()
	if not visible:
		return

	for definition in TOUCH_BUTTON_DEFS:
		var button := TouchScreenButton.new()
		button.action = str(definition["action"])
		button.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
		button.texture_normal = load(str(definition["texture"])) as Texture2D
		button.texture_pressed = button.texture_normal
		button.shape = CircleShape2D.new()
		(button.shape as CircleShape2D).radius = BUTTON_SHAPE_RADIUS
		button.shape_centered = true
		button.passby_press = false
		add_child(button)
		_buttons[button.action] = button

	_layout_buttons()
	get_viewport().size_changed.connect(_layout_buttons)


func _layout_buttons() -> void:
	if _buttons.is_empty():
		return

	var viewport_size := get_viewport().get_visible_rect().size
	var diameter := clampf(minf(viewport_size.x, viewport_size.y) * 0.15, 58.0, 90.0)
	var radius := diameter * 0.5
	var margin := maxf(20.0, diameter * 0.55)
	var bottom_y := viewport_size.y - margin - radius
	var spacing := diameter * 1.10
	var cross_x := maxf(margin + radius + spacing, viewport_size.x * 0.30)
	var cross_y := bottom_y - spacing
	var action_x := viewport_size.x - margin - radius
	var button_scale := diameter / BUTTON_TEXTURE_SIZE

	var positions := {
		"move_left": Vector2(cross_x - spacing, cross_y),
		"move_right": Vector2(cross_x + spacing, cross_y),
		"touch_climb_up": Vector2(cross_x, cross_y - spacing),
		"touch_climb_down": Vector2(cross_x, cross_y + spacing),
		"jump": Vector2(action_x, bottom_y),
		"touch_interact": Vector2(action_x, bottom_y - spacing),
	}
	for action in positions:
		var button := _buttons[action] as TouchScreenButton
		button.position = positions[action]
		button.scale = Vector2.ONE * button_scale


func _supports_touch_input() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || ('ontouchstart' in window)"))
	return false
