@tool
class_name PSXGameDefinition
extends Resource
const GENRES := ["adventure", "platformer", "run_and_gun", "metroidvania", "platformer_3d", "rpg_2d", "rpg_3d", "survival_horror", "action_3d", "fps", "shmup", "brawler", "dungeon", "tactics", "rail_shooter_2d", "rail_shooter_3d", "rhythm"]
const TITLES := ["2D Action-Adventure", "Platformer", "Run and Gun", "Metroidvania", "3D Platformer", "2D Turn-Based RPG", "3D Turn-Based RPG", "Survival Horror", "3D Action-Adventure", "First-Person Shooter", "Shoot 'em Up", "Beat 'em Up", "First-Person Dungeon Crawler", "3D Tactical RPG", "2D Rail / Light-Gun Shooter", "3D Rail / Light-Gun Shooter", "Rhythm Game"]
@export var title := "My game"
@export_enum("adventure", "platformer", "run_and_gun", "metroidvania", "platformer_3d", "rpg_2d", "rpg_3d", "survival_horror", "action_3d", "fps", "shmup", "brawler", "dungeon", "tactics", "rail_shooter_2d", "rail_shooter_3d", "rhythm") var genre := "adventure"
@export_dir var folder := ""
@export_dir var content_folder := ""
@export_file("*.tscn") var entry_scene := ""
@export var player_settings: PSXPlayerSettings
@export var inventory_enabled := true
@export var options: Dictionary = {}
func is_3d() -> bool: return genre in ["platformer_3d", "rpg_3d", "survival_horror", "action_3d", "fps", "dungeon", "tactics", "rail_shooter_3d"]
func is_rpg() -> bool: return genre in ["rpg_2d", "rpg_3d", "tactics"]
func is_session() -> bool: return genre in ["rail_shooter_2d", "rail_shooter_3d", "rhythm"]
func is_side() -> bool: return genre in ["platformer", "run_and_gun", "metroidvania"]
func combat_profile_path() -> String:
	return content_folder + {"survival_horror": "/horror_profile.tres", "action_3d": "/action_profile.tres", "fps": "/fps_profile.tres", "shmup": "/shmup_profile.tres", "brawler": "/brawler_profile.tres", "dungeon": "/dungeon_profile.tres", "tactics": "/tactics_profile.tres", "rail_shooter_2d": "/rail_shooter_profile.tres", "rail_shooter_3d": "/rail_shooter_profile.tres", "rhythm": "/rhythm_profile.tres"}.get(genre, "")
func label() -> String: return TITLES[GENRES.find(genre)] if GENRES.has(genre) else genre



