@tool
class_name PSXSidePreset
extends Resource
## Independent switches, not exclusive genre rules. Duplicate to make a hybrid.
@export var title := "Platformer"
@export var stomp := true
@export var melee := false
@export var shooting := false
@export var show_inventory := false
@export var show_minimap := false
@export var walk_speed := 90.0
@export var run_speed := 140.0
@export var acceleration := 750.0
@export var gravity := 740.0
@export var jump_speed := 260.0
@export var jump_cut := 0.45
@export var coyote_seconds := 0.10
@export var buffer_seconds := 0.12
@export var double_jump_item: StringName = &"wing_charm"
@export var dash_item: StringName = &"dash_boots"
@export var maximum_health := 3

static func create(kind: int) -> PSXSidePreset:
	var preset := PSXSidePreset.new()
	if kind == 1:
		preset.title = "Run and Gun"
		preset.stomp = false
		preset.shooting = true
	elif kind == 2:
		preset.title = "Metroidvania"
		preset.melee = true
		preset.shooting = true
		preset.show_inventory = true
		preset.show_minimap = false
		preset.maximum_health = 6
	return preset
