@tool
class_name PSXStageNode
extends Resource
@export var id: StringName
@export var title := "Stage"
@export var position := Vector2(100, 100)
@export var position_3d := Vector3.ZERO
## Exploration-map footprint in grid cells, independent of the stage-map cursor.
@export var map_position := Vector2i.ZERO
@export var map_size := Vector2i(4, 2)
@export var map_color := Color("426bb4")
@export var map_save_room := false
func map_rect() -> Rect2i: return Rect2i(map_position, Vector2i(maxi(1, map_size.x), maxi(1, map_size.y)))
@export_file("*.tscn") var scene_path := ""
@export var save_point := false
@export var required_flags: Array[StringName] = []
