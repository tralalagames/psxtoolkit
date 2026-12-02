@tool
class_name PSXAdventureControls
extends Resource
## Assign this one resource to InputSource. B/Y swaps only change binding.button.
@export var title := "Adventure / standard controls"
@export_range(0.05, 0.8, 0.01) var deadzone := 0.24
@export var bindings: Array[PSXAdventureBinding] = []
func binding(action: StringName) -> PSXAdventureBinding:
	for entry in bindings:
		if entry.action == action: return entry
	return null
func validate() -> PackedStringArray:
	var issues := PackedStringArray()
	var seen := {}
	var used_inputs := {}
	for entry in bindings:
		if entry == null:
			issues.append("Empty binding")
			continue
		if seen.has(entry.action): issues.append("Duplicate action: " + str(entry.action))
		seen[entry.action] = true
		if not str(entry.action).begins_with("adv_"): issues.append("Use an adv_ action ID")
		if entry.events().is_empty(): issues.append("Unbound action: " + str(entry.action))
		for event in entry.events():
			var token := event.as_text()
			if used_inputs.has(token) and used_inputs[token] != entry.action:
				issues.append("Input conflict: " + token + " is used by " + str(used_inputs[token]) + " and " + str(entry.action))
			used_inputs[token] = entry.action
	for required in ["left", "right", "up", "down", "primary", "jump", "item", "ability", "previous", "next", "inventory"]:
		if not seen.has(StringName("adv_" + required)): issues.append("Missing action: adv_" + required)
	return issues
