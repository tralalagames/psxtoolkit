@tool
class_name PSXRPGSkill
extends PSXAdventureItemAction
enum Effect { DAMAGE, HEAL, RESTORE_MP, REVIVE, GUARD }
enum Target { ENEMY, ALL_ENEMIES, ALLY, ALL_ALLIES, SELF, FALLEN_ALLY }
@export var id: StringName = &"attack"
@export var effect: Effect = Effect.DAMAGE
@export var target: Target = Target.ENEMY
@export var magic := false
@export_range(0, 99) var mp_cost := 0
@export_range(0, 999) var power := 5
@export_range(1, 99) var learn_level := 1
@export var element: StringName = &"physical"
@export var tint := Color("f5c57c")
@export var melee_motion := true
func use(actor: Node) -> bool:
	if actor.get("party") == null or effect not in [Effect.HEAL, Effect.RESTORE_MP, Effect.REVIVE]: return false
	var party: PSXRPGParty = actor.party
	if actor.inventory.count(item_id) < 1: return false
	var member: int = actor.inventory.selected_member if actor.inventory is PSXRPGInventory else 0
	if not party.apply_field_action(member, self, member): return false
	return actor.inventory.consume(item_id)
