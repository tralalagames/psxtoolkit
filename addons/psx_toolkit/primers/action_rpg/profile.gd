@tool
class_name PSXActionRPGProfile
extends PSXHorrorProfile

## Double the native resolution for this game only.
@export var double_resolution := false

@export_group("Field commands")
## Zero keeps the template sidearm unlimited.
@export_range(0, 99) var magazine_capacity := 0
@export_range(1, 60) var seconds_per_charge := 8.0
@export_range(0, 100) var charge_per_hit := 8.0
@export_range(1, 300) var burst_damage := 48
@export_range(1, 30) var burst_radius := 6.0
@export_range(1, 300) var mend_health := 48
