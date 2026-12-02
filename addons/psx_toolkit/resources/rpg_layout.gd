@tool
class_name PSXRPGBattleLayout
extends Resource
enum Formation { SIDE, FRONT, REAR_PARTY }
@export var title := "Side formation"
@export var formation: Formation = Formation.SIDE
@export var use_3d := false
@export var mobile_arena := false
@export var moving_camera := true
@export var party_positions: Array[Vector2] = []
@export var enemy_positions: Array[Vector2] = []
@export var party_positions_3d: Array[Vector3] = []
@export var enemy_positions_3d: Array[Vector3] = []
@export var camera_position := Vector3(7, 5, 11)
@export var camera_focus := Vector3(0, 0.8, 0)
@export_range(0, 1) var camera_closeup := 0.3
@export_range(0.3, 3) var action_seconds := 0.9
@export var arena_scene: PackedScene
## Optional replacement Control implementing setup(model), refresh(), play_action(event).
@export var custom_view: PackedScene
func point(index: int, enemy: bool, count := 3) -> Vector2:
	var points := enemy_positions if enemy else party_positions
	if index < points.size(): return points[index]
	if formation == Formation.SIDE: return Vector2(84 if enemy else 320, 80 + (index - (count - 1) * 0.5) * 26)
	return Vector2(213 + (index - (count - 1) * 0.5) * 95, 73 if enemy else 132)
func point_3d(index: int, enemy: bool, count := 3) -> Vector3:
	var points := enemy_positions_3d if enemy else party_positions_3d
	if index < points.size(): return points[index]
	if formation == Formation.SIDE: return Vector3(3 if enemy else -3, 0, (index - (count - 1) * 0.5) * 2.2)
	return Vector3((index - (count - 1) * 0.5) * 2.6, 0, -2 if enemy else 3.5)
