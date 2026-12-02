extends Node
enum Kind { BATTLE, SAVE, REST, DOOR }
@export var kind: Kind = Kind.BATTLE
@export var caption := "Encounter"
@export var encounter: PSXRPGEncounter
@export_file("*.tscn") var destination := ""
@export var chapter := "Chapter 1: The sleeping Starwell"
var pending := false
func _ready() -> void: add_to_group("rpg_interactable")
func _process(_delta: float) -> void:
	if kind == Kind.BATTLE and encounter != null: set("visible", available())
func available() -> bool:
	return kind != Kind.BATTLE or encounter == null or encounter.repeatable or not get_node("/root/PSX").get_flag(encounter.defeated_flag())
func activate(actor: Node) -> bool:
	var psx := get_node("/root/PSX")
	if pending or psx.player_locked or not available(): return false
	match kind:
		Kind.BATTLE:
			if encounter == null: return false
			for key in encounter.required_flags:
				if not psx.get_flag(key): actor.message.emit("Win a field encounter before facing the guardian."); return false
			_start(actor)
		Kind.SAVE: return psx.saves.open_menu(actor, chapter)
		Kind.REST: actor.party.rest(); actor.message.emit("The party recovered all HP and MP.")
		Kind.DOOR: _travel(actor.profile)
	return true
func _start(actor: Node) -> void:
	pending = true
	await get_node("/root/PSX").rpg.start(actor, encounter)
	pending = false
func _travel(profile: PSXRPGProfile) -> void:
	pending = true
	if not await get_node("/root/PSX").rpg.enter(profile, destination): pending = false
