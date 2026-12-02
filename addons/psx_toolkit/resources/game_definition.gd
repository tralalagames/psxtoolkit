@tool
class_name PSXGameDefinition
extends Resource
const GENRES := ["adventure", "platformer", "run_and_gun", "metroidvania", "platformer_3d", "rpg_2d", "rpg_3d", "survival_horror", "action_3d", "fps", "shmup", "brawler", "dungeon", "tactics", "rail_shooter_2d", "rail_shooter_3d", "rhythm", "action_rpg", "vector_shmup", "roam_platformer", "stealth_shooter"]
const EXAMPLE_ROOMS := {"adventure": "courtyard", "platformer": "meadow", "run_and_gun": "meadow", "metroidvania": "atrium", "platformer_3d": "windway", "rpg_2d": "hamlet", "rpg_3d": "hamlet", "survival_horror": "entrance", "action_3d": "plaza", "fps": "outpost", "shmup": "channel", "brawler": "docks", "dungeon": "vestibule", "tactics": "crossing", "rail_shooter_2d": "route", "rail_shooter_3d": "route", "rhythm": "pulse", "action_rpg": "relay", "vector_shmup": "sortie", "roam_platformer": "isle", "stealth_shooter": "depot"}
const TITLES := ["2D Action-Adventure", "Platformer", "Run and Gun", "Metroidvania", "3D Platformer", "2D Turn-Based RPG", "3D Turn-Based RPG", "Survival Horror", "3D Action-Adventure", "First-Person Shooter", "Shoot 'em Up", "Beat 'em Up", "First-Person Dungeon Crawler", "3D Tactical RPG", "2D Rail / Light-Gun Shooter", "3D Rail / Light-Gun Shooter", "Rhythm Game", "Cinematic Action RPG", "Perspective-Shifting 3D Shmup", "Free-Roaming 3D Platformer", "Third-Person Stealth Shooter"]
@export var title := "My game"
@export_enum("adventure", "platformer", "run_and_gun", "metroidvania", "platformer_3d", "rpg_2d", "rpg_3d", "survival_horror", "action_3d", "fps", "shmup", "brawler", "dungeon", "tactics", "rail_shooter_2d", "rail_shooter_3d", "rhythm", "action_rpg", "vector_shmup", "roam_platformer", "stealth_shooter") var genre := "adventure"
@export_dir var folder := ""
@export_dir var content_folder := ""
@export_file("*.tscn") var entry_scene := ""
@export var player_settings: PSXPlayerSettings
@export var inventory_enabled := true
@export var options: Dictionary = {}
func is_3d() -> bool: return genre in ["platformer_3d", "rpg_3d", "survival_horror", "action_3d", "fps", "dungeon", "tactics", "rail_shooter_3d", "action_rpg", "vector_shmup", "roam_platformer", "stealth_shooter"]
func is_rpg() -> bool: return genre in ["rpg_2d", "rpg_3d", "tactics"]
func is_session() -> bool: return genre in ["rail_shooter_2d", "rail_shooter_3d", "rhythm", "vector_shmup"]
func is_side() -> bool: return genre in ["platformer", "run_and_gun", "metroidvania"]
func combat_profile_path() -> String:
	return content_folder + {"survival_horror": "/horror_profile.tres", "action_3d": "/action_profile.tres", "fps": "/fps_profile.tres", "shmup": "/shmup_profile.tres", "brawler": "/brawler_profile.tres", "dungeon": "/dungeon_profile.tres", "tactics": "/tactics_profile.tres", "rail_shooter_2d": "/rail_shooter_profile.tres", "rail_shooter_3d": "/rail_shooter_profile.tres", "rhythm": "/rhythm_profile.tres", "action_rpg": "/ward_profile.tres", "vector_shmup": "/vector_shmup_profile.tres", "roam_platformer": "/roam_profile.tres", "stealth_shooter": "/stealth_profile.tres"}.get(genre, "")
func label() -> String: return TITLES[GENRES.find(genre)] if GENRES.has(genre) else genre



