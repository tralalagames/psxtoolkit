@tool
class_name PSXRhythmNote
extends Resource
@export_range(0, 10000, 0.25) var beat := 4.0
@export_range(0, 7) var lane := 0
## Zero is a tap. Positive values hold for this many beats.
@export_range(0, 64, 0.25) var duration := 0.0
