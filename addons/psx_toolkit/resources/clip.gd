@tool
class_name PSXClip
extends Resource
## Times are local to the room segment. Poses use the target's parent space.
enum Kind { CAMERA, ACTOR, DIALOGUE, EVENT, FLAG, GIVE_ITEM }
enum Easing { LINEAR, SMOOTH, EASE_IN, EASE_OUT }
@export var kind: Kind = Kind.ACTOR
@export var label: String = ""
@export_range(0, 3600, 0.1) var start: float = 0.0
@export_range(0.1, 3600, 0.1) var duration: float = 2.0
@export var target_id: StringName = &""
@export var is_3d: bool = false
@export var from_2d: Transform2D = Transform2D.IDENTITY
@export var to_2d: Transform2D = Transform2D.IDENTITY
@export var from_3d: Transform3D = Transform3D.IDENTITY
@export var to_3d: Transform3D = Transform3D.IDENTITY
@export var from_zoom: Vector2 = Vector2.ONE
@export var to_zoom: Vector2 = Vector2.ONE
@export_range(1, 179) var from_fov: float = 48.0
@export_range(1, 179) var to_fov: float = 48.0
@export var easing: Easing = Easing.SMOOTH
@export_multiline var text: String = ""
@export var wait_for_input: bool = true
@export var event_name: StringName = &""
@export var payload: Dictionary = {}
@export var flag_name: StringName = &""
@export var flag_value: bool = true
@export var item: PSXItem
@export_range(1, 999) var quantity: int = 1
## Optional unique award ID. Replaying this award will not grant it twice.
@export var grant_key: StringName = &""
## Optional scene with a PSXItemPresentation root; empty uses the default card.
@export var presentation_scene: PackedScene

func is_motion() -> bool:
	return kind == Kind.ACTOR or kind == Kind.CAMERA

func end_time() -> float:
	return start if kind in [Kind.EVENT, Kind.FLAG, Kind.GIVE_ITEM] else start + duration

func caption() -> String:
	if not label.is_empty():
		return label
	match kind:
		Kind.CAMERA: return "Camera: " + target_id
		Kind.ACTOR: return "Move: " + target_id
		Kind.DIALOGUE: return text.left(28) if not text.is_empty() else "Dialogue"
		Kind.EVENT: return "Event: " + event_name
		Kind.FLAG: return "Flag: " + flag_name
		Kind.GIVE_ITEM: return "Give: " + (item.display_name if item != null else "Choose item")
	return "Clip"

func weight(time: float) -> float:
	var value := clampf((time - start) / maxf(duration, 0.001), 0, 1)
	match easing:
		Easing.SMOOTH: return value * value * (3.0 - 2.0 * value)
		Easing.EASE_IN: return value * value
		Easing.EASE_OUT: return 1.0 - (1.0 - value) * (1.0 - value)
	return value
