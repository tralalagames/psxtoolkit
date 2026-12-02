@tool
class_name PSXTacticsProfile
extends PSXRPGProfile
@export var jobs: Array[PSXTacticsJob] = []
@export var enemy_job: PSXTacticsJob
@export var turn_delay := 0.6
@export var tile_size := 1.5
@export var height_step := 0.45
@export_file("*.tscn") var menu_scene := ""
func job(index: int) -> PSXTacticsJob: return jobs[mini(index, jobs.size() - 1)] if not jobs.is_empty() else PSXTacticsJob.new()
func validate() -> PackedStringArray:
	var errors := super.validate()
	if enemy_job == null or jobs.size() < party.size() or jobs.any(func(value): return value == null): errors.append("Assign a job to every party member and to enemies.")
	if tile_size <= 0 or height_step <= 0: errors.append("Tile and elevation size must be positive.")
	return errors
