@tool
class_name PSXStageWorld
extends Resource
@export var title := "Skyseed Trail"
@export var id: StringName = &"skyseed"
@export var exploration := false
@export var start: StringName = &"camp"
@export_file("*.tscn") var map_scene := ""
@export var save_profile: PSXSaveProfile
@export var preset: PSXSidePreset
@export var rail_preset: PSXRailPreset
@export var nodes: Array[PSXStageNode] = []
@export var routes: Array[PSXStageRoute] = []
func node(key: StringName) -> PSXStageNode:
	for entry in nodes:
		if entry.id == key: return entry
	return null
func flag(key: StringName, suffix := "clear") -> StringName:
	return StringName("world:%s:%s:%s" % [id, key, suffix])
func allowed(requirements: Array[StringName], director: Node) -> bool:
	for key in requirements:
		if not director.get_flag(key): return false
	return true
func route_open(route: PSXStageRoute, director: Node) -> bool:
	return allowed(route.required_flags, director) and (route.required_item == &"" or director.item_count(route.required_item) > 0)
func connection_open(from: StringName, to: StringName, director: Node) -> bool:
	for route in routes:
		if (route.from == from and route.to == to) or (route.from == to and route.to == from): return route_open(route, director)
	return false
func selected(director: Node) -> StringName:
	for entry in nodes:
		if director.get_flag(flag(entry.id, "selected")): return entry.id
	return start
func select(key: StringName, director: Node) -> void:
	for entry in nodes: director.set_flag(flag(entry.id, "selected"), entry.id == key)
func validate() -> PackedStringArray:
	var issues := PackedStringArray()
	var ids := {}
	for entry in nodes:
		if entry == null or entry.id == &"" or ids.has(entry.id):
			issues.append("World nodes need unique, non-empty IDs.")
			continue
		ids[entry.id] = true
		if not entry.save_point and not ResourceLoader.exists(entry.scene_path, "PackedScene"): issues.append("Missing stage: " + entry.scene_path)
	if not ids.has(start): issues.append("Starting node is missing.")
	for route in routes:
		if route == null or not ids.has(route.from) or not ids.has(route.to): issues.append("Route endpoint is missing.")
	return issues
