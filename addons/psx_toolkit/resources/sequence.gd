@tool
class_name PSXSequence
extends Resource
## Resources are definitions. Runtime progress belongs to the persistent director.

@export var title: String = "New sequence"
@export var lock_player: bool = true
@export var segments: Array[PSXSegment] = []
## Legacy commands (if present) run after the timeline segments.
@export var steps: Array[PSXStep] = []
