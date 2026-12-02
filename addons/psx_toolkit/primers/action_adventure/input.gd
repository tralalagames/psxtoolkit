class_name PSXAdventureInput
extends PSXAdventureModule
@export var profile: PSXAdventureControls
@export_range(0.1, 0.6, 0.01) var double_tap_window := 0.26
@export_range(0.1, 0.9, 0.05) var stick_threshold := 0.6
var clock := 0.0
var last_taps := {}
var directions_down := {}
const DIRECTIONS = [&"adv_left", &"adv_right", &"adv_up", &"adv_down"]
const VECTORS = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

static func install_defaults(persist := false) -> void:
	var bindings := {
		&"adv_left": [KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0],
		&"adv_right": [KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0],
		&"adv_up": [KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0],
		&"adv_down": [KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0],
		&"adv_primary": [KEY_J, 0, JOY_BUTTON_X],
		&"adv_jump": [KEY_K, KEY_SPACE, JOY_BUTTON_A],
		&"adv_item": [KEY_L, 0, JOY_BUTTON_B],
		&"adv_ability": [KEY_I, 0, JOY_BUTTON_Y],
		&"adv_previous": [KEY_U, 0, JOY_BUTTON_LEFT_SHOULDER],
		&"adv_next": [KEY_O, 0, JOY_BUTTON_RIGHT_SHOULDER],
		&"adv_inventory": [KEY_TAB, 0, JOY_BUTTON_BACK],
	}
	for action in bindings:
		# Existing bindings, including intentionally empty maps, are never overwritten.
		if InputMap.has_action(action): continue
		InputMap.add_action(action, 0.24)
		var values: Array = bindings[action]
		for key in values.slice(0, 2):
			if key == 0: continue
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		var button := InputEventJoypadButton.new()
		button.button_index = values[2]
		InputMap.action_add_event(action, button)
		if values.size() == 5:
			var axis := InputEventJoypadMotion.new()
			axis.axis = values[3]
			axis.axis_value = values[4]
			InputMap.action_add_event(action, axis)
		if persist:
			ProjectSettings.set_setting("input/" + action, {"deadzone": 0.24, "events": InputMap.action_get_events(action)})
	if persist: ProjectSettings.save()

func sample(delta: float) -> Dictionary:
	clock += delta
	var run := Vector2.ZERO
	for index in DIRECTIONS.size():
		var action: StringName = DIRECTIONS[index]
		var down := Input.get_action_strength(action) >= stick_threshold
		if down and not directions_down.get(action, false):
			if clock - float(last_taps.get(action, -100.0)) <= double_tap_window:
				run = VECTORS[index]
			last_taps[action] = clock
		directions_down[action] = down
	return {
		"move": Input.get_vector("adv_left", "adv_right", "adv_up", "adv_down"),
		"run": run,
		"primary_pressed": Input.is_action_just_pressed("adv_primary"),
		"primary_released": Input.is_action_just_released("adv_primary"),
		"primary_down": Input.is_action_pressed("adv_primary"),
		"jump_pressed": Input.is_action_just_pressed("adv_jump"),
		"item_pressed": Input.is_action_just_pressed("adv_item"),
		"ability_pressed": Input.is_action_just_pressed("adv_ability"),
		"previous_pressed": Input.is_action_just_pressed("adv_previous"),
		"next_pressed": Input.is_action_just_pressed("adv_next")
	}

func cancel_action() -> void:
	last_taps.clear()

static func install_profile(value: PSXAdventureControls, persist := false) -> bool:
	if value == null:
		install_defaults(persist)
		return true
	var issues := value.validate()
	if not issues.is_empty():
		push_error("Invalid controls profile: " + "; ".join(issues))
		return false
	for entry in value.bindings:
		if not InputMap.has_action(entry.action): InputMap.add_action(entry.action, value.deadzone)
		InputMap.action_erase_events(entry.action)
		InputMap.action_set_deadzone(entry.action, value.deadzone)
		for event in entry.events(): InputMap.action_add_event(entry.action, event)
		if persist: ProjectSettings.set_setting("input/" + entry.action, {"deadzone": value.deadzone, "events": entry.events()})
	if persist: ProjectSettings.save()
	return true

func hint(action: StringName) -> String:
	var entry := profile.binding(action) if profile != null else null
	if entry == null: return str(action).trim_prefix("adv_")
	var buttons := {JOY_BUTTON_A: "A/Cross", JOY_BUTTON_B: "B/Circle", JOY_BUTTON_X: "X/Square", JOY_BUTTON_Y: "Y/Triangle", JOY_BUTTON_LEFT_SHOULDER: "LB/L1", JOY_BUTTON_RIGHT_SHOULDER: "RB/R1", JOY_BUTTON_BACK: "View/Select"}
	return OS.get_keycode_string(entry.key) + "/" + str(buttons.get(entry.button, "D-pad"))
