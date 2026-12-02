@tool
class_name PSXSideControls
extends Resource
@export var bindings: Array[PSXAdventureBinding] = []
func install() -> void:
	for binding in bindings:
		if not InputMap.has_action(binding.action): InputMap.add_action(binding.action, 0.25)
		InputMap.action_erase_events(binding.action)
		for event in binding.events(): InputMap.action_add_event(binding.action, event)
func hint(action: StringName) -> String:
	for binding in bindings:
		if binding.action == action: return OS.get_keycode_string(binding.key)
	return str(action)
static func create() -> PSXSideControls:
	var controls := PSXSideControls.new()
	var rows := [
		["left", KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1],
		["right", KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1],
		["up", KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1],
		["down", KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1],
		["jump", KEY_SPACE, KEY_K, JOY_BUTTON_A],
		["run", KEY_SHIFT, KEY_NONE, JOY_BUTTON_INVALID, JOY_AXIS_TRIGGER_RIGHT, 1],
		["attack", KEY_J, KEY_NONE, JOY_BUTTON_X],
		["ability", KEY_I, KEY_NONE, JOY_BUTTON_Y],
		["dash", KEY_H, KEY_NONE, JOY_BUTTON_LEFT_STICK],
		["item", KEY_L, KEY_NONE, JOY_BUTTON_B],
		["previous", KEY_U, KEY_NONE, JOY_BUTTON_LEFT_SHOULDER],
		["next", KEY_O, KEY_NONE, JOY_BUTTON_RIGHT_SHOULDER],
		["inventory", KEY_TAB, KEY_NONE, JOY_BUTTON_BACK],
		["map", KEY_M, KEY_NONE, JOY_BUTTON_START],
		["interact", KEY_E, KEY_ENTER, JOY_BUTTON_INVALID]
	]
	for row in rows:
		var binding := PSXAdventureBinding.new()
		binding.action = StringName("pf_" + row[0])
		binding.title = str(row[0]).capitalize()
		binding.resource_name = binding.title
		binding.key = row[1]
		binding.alternate_key = row[2]
		binding.button = row[3]
		if row.size() > 4:
			binding.axis = row[4]
			binding.axis_direction = row[5]
		controls.bindings.append(binding)
	return controls
