@tool
class_name PSXArcadeProfile
extends Resource
@export var maximum_health := 8
@export var walk_speed := 110.0
@export var run_speed := 155.0
@export var gravity := 500.0
@export var jump_speed := 180.0
@export var controls: PSXSideControls
@export var inventory_layout: PSXInventoryLayout
@export var starting_items: Array[PSXItem] = []
@export var starting_quantities: Array[int] = []
@export var save_profile: PSXSaveProfile
@export var transition: PSXTransition
@export_file("*.tscn") var entry_scene := ""
@export_file("*.tscn") var menu_scene := ""
