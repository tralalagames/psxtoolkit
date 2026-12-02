@tool
class_name PSXRhythmProfile
extends PSXSessionProfile
@export_range(0.01, 0.2, 0.005) var perfect_window := 0.045
@export_range(0.02, 0.3, 0.005) var good_window := 0.09
@export_range(0.03, 0.5, 0.005) var hit_window := 0.16
## Positive values advance judged input relative to the audio clock.
@export_range(-300, 300, 1) var input_offset_ms := 0.0
@export var note_speed := 90.0
@export var miss_damage := 1
