@tool
class_name PSXStep
extends Resource
## One command in a sequence. Targets use node metadata: psx_id.

enum Kind { WAIT, DIALOGUE, CAMERA, ANIMATION, CHANGE_ROOM, SET_FLAG, EVENT, WAIT_FOR_FLAG }

@export var kind: Kind = Kind.WAIT
@export var label: String = ""
@export_range(0.0, 60.0, 0.05) var duration: float = 1.0
@export var target_id: StringName = &""
@export_multiline var text: String = ""
@export_file("*.tscn") var room_path: String = ""
@export var spawn_id: StringName = &""
@export var animation_name: StringName = &""
@export var flag_name: StringName = &""
@export var flag_value: bool = true
@export var event_name: StringName = &""
@export var payload: Dictionary = {}
@export_range(0.1, 600.0, 0.1) var timeout: float = 30.0

func caption() -> String:
	if not label.is_empty():
		return label
	return Kind.keys()[kind].capitalize()
