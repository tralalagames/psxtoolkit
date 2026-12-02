@tool
class_name PSXTransition
extends Resource
## Reusable room/battle transition. Duration includes cover and reveal.
enum Style { FADE, DISSOLVE, SHATTER }
@export var style: Style = Style.FADE
@export_range(0.05, 10, 0.05) var duration: float = 0.8
@export_range(3, 16) var shard_columns: int = 8
@export var random_seed: int = 7
