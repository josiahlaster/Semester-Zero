extends Node

signal device_changed

# The controller bindings use Godot's standard face button positions.
const KEYBOARD := {
	"move": "A / D or Arrows", "attack": "F", "jump": "Space", "dash": "Shift",
	"interact": "E", "notebook": "Tab", "accept": "Enter", "cancel": "Esc",
}
const XBOX := {
	"move": "Stick or D-pad", "attack": "X", "jump": "A", "dash": "B",
	"interact": "Y", "notebook": "LB", "accept": "A", "cancel": "B",
	"left_bumper": "LB", "right_bumper": "RB",
}
const PLAYSTATION := {
	"move": "Stick or D-pad", "attack": "Square", "jump": "Cross", "dash": "Circle",
	"interact": "Triangle", "notebook": "L1", "accept": "Cross", "cancel": "Circle",
	"left_bumper": "L1", "right_bumper": "R1",
}
var using_pad := false
var _device := -1
var _labels := KEYBOARD
var _cancel_frame := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_connection)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		_use_device(pads[0])

func _on_connection(id: int, connected: bool) -> void:
	if connected:
		_use_device(id)
	elif id == _device:
		var pads := Input.get_connected_joypads()
		_use_device(-1 if pads.is_empty() else pads[0])

func _input(event: InputEvent) -> void:
	track_input(event)

func track_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_use_device(event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.35:
		_use_device(event.device)
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_use_device(-1)

func _use_device(id: int) -> void:
	if id == _device:
		return
	_device = id
	using_pad = id >= 0
	_labels = KEYBOARD
	if using_pad:
		var model := Input.get_joy_name(id).to_lower()
		_labels = XBOX
		for name_part in ["playstation", "ps4", "ps5", "dualshock", "dualsense", "sony"]:
			if name_part in model:
				_labels = PLAYSTATION
				break
	device_changed.emit()

func label(action: String) -> String:
	return _labels.get(action, action)

# Closing a popup consumes the B press even though physics polls Input directly.
func consume_cancel() -> void:
	_cancel_frame = Engine.get_physics_frames()

func dash_pressed() -> bool:
	return Input.is_action_just_pressed("dash") and Engine.get_physics_frames() > _cancel_frame + 1
