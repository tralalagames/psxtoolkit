@tool
class_name PSXFlightLeg
extends Resource

enum View { SIDE, OVERHEAD, CHASE }
enum Formation { NONE, INTERCEPTORS, BATTERIES, ESCORT }

@export var caption := "Test flight"
@export var view := View.SIDE
@export_range(2, 120, 0.1) var seconds := 18.0
@export_range(0, 6, 0.1) var blend_seconds := 2.2
@export var formation := Formation.NONE
@export_range(0, 12) var waves := 3
@export_range(1, 8) var ships_per_wave := 3
@export var repair_gate := false
## The leg continues until the carrier is destroyed.
@export var flagship := false
