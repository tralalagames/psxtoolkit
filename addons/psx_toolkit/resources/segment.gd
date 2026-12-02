@tool
class_name PSXSegment
extends Resource
@export var title: String = "Room segment"
@export_file("*.tscn") var room_path: String = ""
@export var spawn_id: StringName = &"entry"
@export var gameplay_camera_id: StringName = &""
@export_range(0, 10, 0.05) var fade_duration: float = 0.5
## Transition INTO this room. Empty uses fade_duration for older sequences.
@export var transition: PSXTransition
## Used when this is the final segment, before returning to gameplay.
@export var exit_transition: PSXTransition
@export_range(0.1, 3600, 0.1) var minimum_duration: float = 1.0
@export var clips: Array[PSXClip] = []

func length() -> float:
	var result := minimum_duration
	for clip in clips:
		if clip != null:
			result = maxf(result, clip.end_time())
	return result

func ordered_clips() -> Array[PSXClip]:
	var result: Array[PSXClip] = clips.duplicate()
	result.sort_custom(func(a: PSXClip, b: PSXClip):
		if a == null: return false
		if b == null: return true
		return clips.find(a) < clips.find(b) if a.start == b.start else a.start < b.start
	)
	return result
