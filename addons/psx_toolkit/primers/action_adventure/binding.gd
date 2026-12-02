@tool
class_name PSXAdventureBinding
extends Resource
@export var action: StringName = &"adv_primary"
@export var title := "Primary / attack / interact"
@export var key: Key = KEY_J
@export var alternate_key: Key = KEY_NONE
@export var button: JoyButton = JOY_BUTTON_X
@export var mouse_button: MouseButton = MOUSE_BUTTON_NONE
@export var axis: JoyAxis = JOY_AXIS_INVALID
@export_range(-1, 1, 2) var axis_direction := 1.0
func events() -> Array[InputEvent]:
	var result: Array[InputEvent] = []
	if mouse_button != MOUSE_BUTTON_NONE:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = mouse_button
		result.append(mouse)
	for value in [key, alternate_key]:
		if value == KEY_NONE: continue
		var event := InputEventKey.new()
		event.physical_keycode = value
		result.append(event)
	if button != JOY_BUTTON_INVALID:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		result.append(event)
	if axis != JOY_AXIS_INVALID:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = axis_direction
		result.append(event)
	return result
