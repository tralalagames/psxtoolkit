@tool
extends RefCounted
static func create() -> PSXSideControls:
	var controls := PSXSideControls.new()
	var rows := [
		["left", KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1],
		["right", KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1],
		["up", KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1],
		["down", KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1],
		["aim", KEY_Q, KEY_NONE, JOY_BUTTON_INVALID, JOY_AXIS_TRIGGER_LEFT, 1],
		["fire", KEY_J, KEY_NONE, JOY_BUTTON_INVALID, JOY_AXIS_TRIGGER_RIGHT, 1],
		["look_left", KEY_NONE, KEY_NONE, JOY_BUTTON_INVALID, JOY_AXIS_RIGHT_X, -1],
		["look_right", KEY_NONE, KEY_NONE, JOY_BUTTON_INVALID, JOY_AXIS_RIGHT_X, 1],
		["look_up", KEY_NONE, KEY_NONE, JOY_BUTTON_INVALID, JOY_AXIS_RIGHT_Y, -1],
		["look_down", KEY_NONE, KEY_NONE, JOY_BUTTON_INVALID, JOY_AXIS_RIGHT_Y, 1],
		["run", KEY_SHIFT, KEY_NONE, JOY_BUTTON_LEFT_STICK],
		["interact", KEY_E, KEY_ENTER, JOY_BUTTON_A],
		["item", KEY_L, KEY_NONE, JOY_BUTTON_B],
		["inventory", KEY_TAB, KEY_NONE, JOY_BUTTON_BACK],
		["view", KEY_V, KEY_NONE, JOY_BUTTON_Y]
	]
	for row in rows:
		var binding := PSXAdventureBinding.new()
		binding.action = StringName("sh_" + row[0]); binding.title = str(row[0]).capitalize()
		binding.key = row[1]; binding.alternate_key = row[2]; binding.button = row[3]
		if row.size() > 4: binding.axis = row[4]; binding.axis_direction = row[5]
		if row[0] == "aim": binding.mouse_button = MOUSE_BUTTON_RIGHT
		if row[0] == "fire": binding.mouse_button = MOUSE_BUTTON_LEFT
		controls.bindings.append(binding)
	return controls
