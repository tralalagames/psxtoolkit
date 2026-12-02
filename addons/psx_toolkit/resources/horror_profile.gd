@tool
class_name PSXHorrorProfile
extends Resource
enum CombatView { FIXED, SHOULDER }
@export var combat_view: CombatView = CombatView.FIXED
@export var allow_view_switch := true
@export var walk_speed := 3.2
@export var run_multiplier := 1.6
@export var maximum_health := 100
@export var inventory_capacity := 8
## One item type per slot; its stack cannot exceed these limits.
@export var stack_limits: Dictionary = {"handgun_ammo": 30, "herb": 3}
@export var default_stack_limit := 1
@export var starting_items: Array[PSXItem] = []
@export var starting_quantities: Array[int] = []
@export var controls: PSXSideControls
@export var inventory_layout: PSXInventoryLayout
@export var save_profile: PSXSaveProfile
@export var transition: PSXTransition
@export_file("*.tscn") var entry_scene: String
@export_file("*.tscn") var menu_scene: String
@export var menu_caption := "Return to menu"
@export var aim_speed := 1.8
@export var mouse_sensitivity := 0.003
@export var pitch_limit_degrees := 65.0
@export var shoulder_offset := Vector3(0.55, 1.65, -2.4)
@export var shoulder_fov := 55.0
func limit(id: StringName) -> int: return maxi(1, int(stack_limits.get(str(id), default_stack_limit)))
