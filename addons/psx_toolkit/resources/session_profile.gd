@tool
class_name PSXSessionProfile
extends Resource
@export var maximum_health := 5
@export var controls: PSXSideControls
@export var inventory_layout: PSXInventoryLayout
@export var starting_items: Array[PSXItem] = []
@export var starting_quantities: Array[int] = []
@export var save_profile: PSXSaveProfile
@export var transition: PSXTransition
@export_file("*.tscn") var entry_scene := ""
@export_file("*.tscn") var menu_scene := ""
