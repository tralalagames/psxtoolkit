@tool
class_name PSXRPGEncounter
extends Resource
@export var id: StringName
@export var title := "Encounter"
@export var enemies: Array[PSXRPGCharacter] = []
@export var enemy_ai: PSXRPGEnemyAI
@export var layout: PSXRPGBattleLayout
@export var transition: PSXTransition
@export var can_escape := true
@export var repeatable := false
@export_range(0, 9999) var experience := 12
@export_range(0, 9999) var money := 8
@export var loot: Array[PSXItem] = []
@export var required_flags: Array[StringName] = []
@export var victory_flags: Array[StringName] = []
func defeated_flag() -> StringName: return StringName("rpg:defeated:" + str(id))
