class_name PSXRPGBattle
extends Node
signal changed()
signal action_played(event: Dictionary)
signal ended(outcome: String)
enum Phase { COMMAND, RESOLVE, RESULT }
var phase := Phase.COMMAND
var outcome := ""
var message := "Choose commands for your party."
var report := ""
var profile: PSXRPGProfile
var encounter: PSXRPGEncounter
var layout: PSXRPGBattleLayout
var party: PSXRPGParty
var inventory: PSXRPGInventory
var units: Array[Dictionary] = []
var commands: Array[Dictionary] = []
var queue: Array[Dictionary] = []
var current := 0
var round_number := 1
var rng := RandomNumberGenerator.new()
var rewards_given := false
func setup(owner_actor: Node, definition: PSXRPGEncounter) -> void:
	party = owner_actor.party
	inventory = owner_actor.inventory
	profile = party.profile
	encounter = definition
	layout = encounter.layout if encounter.layout != null else profile.layout
	rng.randomize()
	for index in party.members.size():
		units.append({"definition": party.definition(index), "state": party.members[index], "stats": party.stats(index), "enemy": false, "guard": false})
	for enemy in encounter.enemies:
		var stats := enemy.stats(1)
		units.append({"definition": enemy, "state": {"hp": stats.hp, "mp": stats.mp}, "stats": stats, "enemy": true, "guard": false})
	current = _first_party()
func title(index: int) -> String: return units[index].definition.title
func alive(index: int) -> bool: return index >= 0 and index < units.size() and units[index].state.hp > 0
func _first_party() -> int:
	for index in party.members.size():
		if alive(index): return index
	return -1
func targets(source: int, skill: PSXRPGSkill) -> Array[int]:
	var result: Array[int] = []
	for index in units.size():
		var ally: bool = units[index].enemy == units[source].enemy
		var valid := false
		match skill.target:
			PSXRPGSkill.Target.ENEMY, PSXRPGSkill.Target.ALL_ENEMIES: valid = not ally and alive(index)
			PSXRPGSkill.Target.ALLY, PSXRPGSkill.Target.ALL_ALLIES: valid = ally and alive(index)
			PSXRPGSkill.Target.SELF: valid = index == source and alive(index)
			PSXRPGSkill.Target.FALLEN_ALLY: valid = ally and not alive(index)
		if valid:
			if skill.effect == PSXRPGSkill.Effect.HEAL and units[index].state.hp >= units[index].stats.hp: continue
			if skill.effect == PSXRPGSkill.Effect.RESTORE_MP and units[index].state.mp >= units[index].stats.mp: continue
			result.append(index)
	return result
func available_items() -> Array[PSXItem]:
	var result: Array[PSXItem] = []
	for item in inventory.catalog().values():
		if item.category == PSXItem.Category.CONSUMABLE and item.behavior is PSXRPGSkill and remaining(item.id) > 0: result.append(item)
	return result
func remaining(id: StringName) -> int:
	var count := inventory.count(id)
	for command in commands:
		if command.item == id: count -= 1
	return count
func can_choose(skill: PSXRPGSkill, item: StringName = &"") -> bool:
	if phase != Phase.COMMAND or current < 0 or skill == null or not alive(current): return false
	if item != &"":
		var definition: PSXItem = inventory.catalog().get(item)
		if definition == null or definition.behavior != skill or remaining(item) <= 0: return false
	elif skill != profile.attack and skill != profile.guard and not party.skills(current).has(skill): return false
	return int(units[current].state.mp) >= skill.mp_cost and not targets(current, skill).is_empty()
func submit(skill: PSXRPGSkill, target: int, item: StringName = &"") -> bool:
	if not can_choose(skill, item) or not targets(current, skill).has(target): return false
	commands.append({"unit": current, "skill": skill, "target": target, "item": item, "speed": units[current].stats.speed})
	var next := current + 1
	while next < party.members.size() and not alive(next): next += 1
	if next < party.members.size(): current = next
	else: _begin_round()
	changed.emit()
	return true
func undo_command() -> bool:
	if phase != Phase.COMMAND or commands.is_empty(): return false
	current = commands.pop_back().unit
	changed.emit()
	return true
func _begin_round() -> void:
	for unit in units: unit.guard = false
	var ai := encounter.enemy_ai if encounter.enemy_ai != null else PSXRPGEnemyAI.new()
	for index in range(party.members.size(), units.size()):
		if alive(index):
			var choice := ai.choose(self, index)
			if not choice.is_empty(): commands.append(choice)
	# Defend protects the whole round for either side, regardless of initiative.
	for command in commands:
		if command.skill.effect == PSXRPGSkill.Effect.GUARD: units[command.unit].guard = true
	queue = profile.rules.turn_order(commands)
	phase = Phase.RESOLVE
	message = "Round %d" % round_number
func flee() -> bool:
	if phase != Phase.COMMAND or not encounter.can_escape: return false
	if rng.randf() <= profile.rules.escape_chance:
		_finish("escape")
	else:
		commands.clear()
		_begin_round()
		message = "Could not escape!"
		changed.emit()
	return true
func resolve_next() -> void:
	if phase != Phase.RESOLVE: return
	if queue.is_empty():
		round_number += 1
		commands.clear()
		current = _first_party()
		phase = Phase.COMMAND
		message = "Choose commands for your party."
		changed.emit()
		return
	var command: Dictionary = queue.pop_front()
	var source := int(command.unit)
	if not alive(source): changed.emit(); return
	var skill: PSXRPGSkill = command.skill
	var valid := targets(source, skill)
	if valid.is_empty() or units[source].state.mp < skill.mp_cost: changed.emit(); return
	if command.item != &"" and not inventory.consume(command.item): changed.emit(); return
	units[source].state.mp -= skill.mp_cost
	var affected: Array[int] = []
	if skill.target in [PSXRPGSkill.Target.ALL_ENEMIES, PSXRPGSkill.Target.ALL_ALLIES]: affected.assign(valid)
	else: affected.append(int(command.target) if valid.has(int(command.target)) else valid[0])
	var amounts: Array[int] = []
	for target in affected:
		var amount := profile.rules.amount(units[source].stats, units[target].stats, skill, units[target].guard, units[target].definition.weakness)
		match skill.effect:
			PSXRPGSkill.Effect.DAMAGE: units[target].state.hp = maxi(0, int(units[target].state.hp) - amount)
			PSXRPGSkill.Effect.HEAL: units[target].state.hp = mini(int(units[target].stats.hp), int(units[target].state.hp) + amount)
			PSXRPGSkill.Effect.RESTORE_MP: units[target].state.mp = mini(int(units[target].stats.mp), int(units[target].state.mp) + amount)
			PSXRPGSkill.Effect.REVIVE: units[target].state.hp = mini(int(units[target].stats.hp), maxi(1, amount))
			PSXRPGSkill.Effect.GUARD: amount = 0
		amounts.append(amount)
	message = "%s: %s" % [title(source), skill.title]
	party.sync_health()
	action_played.emit({"source": source, "targets": affected, "amounts": amounts, "skill": skill})
	var living_party := false
	var living_enemies := false
	for unit in units:
		if unit.state.hp > 0:
			if unit.enemy: living_enemies = true
			else: living_party = true
	if not living_party: _finish("defeat")
	elif not living_enemies: _finish("victory")
	else: changed.emit()
func _finish(result: String) -> void:
	if phase == Phase.RESULT: return
	outcome = result
	phase = Phase.RESULT
	if result == "victory": grant_rewards()
	elif result == "defeat": report = "The party has fallen.\nReturn to the room's entrance and recover."
	else: report = "The party escaped.\nNo experience or rewards gained."
	party.sync_health()
	ended.emit(result)
	changed.emit()
func grant_rewards() -> void:
	if rewards_given: return
	rewards_given = true
	var psx := get_node("/root/PSX")
	var levels := party.grant_xp(encounter.experience)
	for index in party.members.size(): units[index].stats = party.stats(index)
	inventory.grant(profile.currency, encounter.money) if encounter.money > 0 else false
	for item in encounter.loot: inventory.grant(item)
	psx.set_flag(encounter.defeated_flag(), true)
	for flag in encounter.victory_flags: psx.set_flag(flag, true)
	report = "Victory!  +%d XP each / +%d gold" % [encounter.experience, encounter.money]
	for item in encounter.loot: report += "\nFound " + item.display_name
	for line in levels: report += "\n" + line
