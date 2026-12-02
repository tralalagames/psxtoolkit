@tool
class_name PSXTacticsBoard
extends Resource
@export_range(3, 16) var width := 8
@export_range(3, 16) var depth := 7
## Row-major elevations; omitted cells use zero.
@export var elevations: Array[int] = []
@export var blocked: Array[Vector2i] = []
@export var party_cells: Array[Vector2i] = [Vector2i(1, 4), Vector2i(1, 5), Vector2i(2, 5)]
@export var enemies: Array[PSXRPGCharacter] = []
@export var enemy_cells: Array[Vector2i] = []
@export_enum("Defeat all enemies", "Reach objective") var objective := 0
@export var objective_cell := Vector2i(6, 1)
@export var reward_xp := 25
@export var reward_gold := 40
func inside(cell: Vector2i) -> bool: return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < depth
func height_at(cell: Vector2i) -> int:
	var index := cell.y * width + cell.x
	return maxi(0,elevations[index]) if index >= 0 and index < elevations.size() else 0
func validate() -> String:
	if width < 3 or depth < 3 or width > 16 or depth > 16: return "Board dimensions must be between 3 and 16."
	if enemies.size() != enemy_cells.size(): return "Each enemy needs a starting cell."
	for elevation in elevations:
		if elevation < 0 or elevation > 10: return "Use elevations from 0 to 10."
	if objective == 1 and (not inside(objective_cell) or objective_cell in blocked): return "Place the objective on a walkable cell."
	var used: Array[Vector2i] = []
	for cell in party_cells + enemy_cells:
		if not inside(cell) or cell in blocked or cell in used: return "Starting cells must be distinct, inside the board and walkable."
		used.append(cell)
	for enemy in enemies:
		if enemy == null: return "Assign each enemy definition."
	return ""
