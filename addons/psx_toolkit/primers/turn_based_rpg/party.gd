class_name PSXRPGParty
extends Node
@export var profile: PSXRPGProfile
var actor: Node
var members: Array = []
func setup(owner_actor: Node) -> void:
	actor = owner_actor
	var psx := get_node("/root/PSX")
	if not psx.game_state.has("rpg"):
		var initial := []
		for definition in profile.party:
			var stats := definition.stats(1)
			var equipment := {}
			if definition.weapon_id != &"": equipment["weapon"] = str(definition.weapon_id)
			if definition.armor_id != &"": equipment["armor"] = str(definition.armor_id)
			initial.append({"id": str(definition.id), "level": 1, "xp": 0, "hp": stats.hp, "mp": stats.mp, "equipment": equipment})
		psx.game_state.rpg = {"members": initial}
	members = psx.game_state.rpg.members
	sync_health()
func definition(index: int) -> PSXRPGCharacter: return profile.character(StringName(members[index].id))
func stats(index: int) -> Dictionary:
	var result := definition(index).stats(int(members[index].level))
	var catalog: Dictionary = get_node("/root/PSX").item_catalog
	for id in members[index].equipment.values():
		var item: PSXItem = catalog.get(StringName(id))
		if item != null and item.behavior is PSXRPGGear:
			for field in ["attack", "defense", "magic", "speed"]: result[field] += item.behavior.get(field)
	return result
func skills(index: int) -> Array[PSXRPGSkill]:
	var result: Array[PSXRPGSkill] = []
	for skill in definition(index).skills:
		if members[index].level >= skill.learn_level: result.append(skill)
	return result
func sync_health() -> void:
	if actor == null or actor.get("health") == null: return
	actor.health.current = 0
	actor.health.maximum = 0
	for index in members.size():
		actor.health.current += int(members[index].hp)
		actor.health.maximum += int(definition(index).stats(int(members[index].level)).hp)
	actor.health.changed.emit(actor.health.current, actor.health.maximum)
func rest() -> void:
	for index in members.size():
		var maximum := stats(index)
		members[index].hp = maximum.hp
		members[index].mp = maximum.mp
	sync_health()
func grant_xp(amount: int) -> PackedStringArray:
	var report := PackedStringArray()
	for index in members.size():
		var member: Dictionary = members[index]
		member.xp = mini(9999999, int(member.xp) + amount)
		while member.level < profile.rules.maximum_level and member.xp >= profile.rules.threshold(int(member.level) + 1):
			member.level += 1
			var maximum := stats(index)
			if profile.rules.heal_on_level: member.hp = maximum.hp; member.mp = maximum.mp
			report.append("%s reached level %d!" % [definition(index).title, member.level])
			for skill in definition(index).skills:
				if skill.learn_level == member.level: report.append("Learned " + skill.title)
	sync_health()
	return report
func apply_field_item(index: int, skill: PSXRPGSkill, source := -1) -> bool:
	if index < 0 or index >= members.size(): return false
	var member: Dictionary = members[index]
	var maximum := stats(index)
	var amount := profile.rules.amount(stats(index if source < 0 else source), maximum, skill, false, definition(index).weakness)
	match skill.effect:
		PSXRPGSkill.Effect.HEAL:
			if member.hp <= 0 or member.hp >= maximum.hp: return false
			member.hp = mini(maximum.hp, int(member.hp) + amount)
		PSXRPGSkill.Effect.RESTORE_MP:
			if member.hp <= 0 or member.mp >= maximum.mp: return false
			member.mp = mini(maximum.mp, int(member.mp) + amount)
		PSXRPGSkill.Effect.REVIVE:
			if member.hp > 0: return false
			member.hp = mini(maximum.hp, amount)
		_: return false
	sync_health()
	return true
func apply_field_action(index: int, skill: PSXRPGSkill, source := -1) -> bool:
	if skill.target == PSXRPGSkill.Target.ALL_ALLIES:
		var applied := false
		for target in members.size():
			if apply_field_item(target, skill, source): applied = true
		return applied
	return apply_field_item(source if skill.target == PSXRPGSkill.Target.SELF and source >= 0 else index, skill, source)
static func validate_state(data: Dictionary, config: PSXRPGProfile) -> String:
	if config == null or not config.validate().is_empty(): return "The RPG profile is incomplete."
	var rpg = data.get("game_state", {}).get("rpg")
	if not rpg is Dictionary or not rpg.get("members") is Array or rpg.members.size() != config.party.size(): return "Missing or incompatible RPG party."
	var gear_counts := {}
	var total_hp := 0
	var total_maximum := 0
	for index in rpg.members.size():
		var member = rpg.members[index]
		var definition: PSXRPGCharacter = config.party[index]
		if not member is Dictionary or member.get("id") != str(definition.id): return "Party member IDs have changed."
		for field in ["level", "xp", "hp", "mp"]:
			var value = member.get(field)
			if not (value is int or value is float) or not is_finite(value) or value != floor(value) or value < 0 or value > 9999999: return "Invalid party " + field
		if member.level < 1 or member.level > config.rules.maximum_level: return "Invalid party level."
		if member.xp < config.rules.threshold(int(member.level)) or (member.level < config.rules.maximum_level and member.xp >= config.rules.threshold(int(member.level) + 1)): return "Party XP does not match its level."
		var maximum := definition.stats(int(member.level))
		total_hp += int(member.hp)
		total_maximum += int(maximum.hp)
		if member.hp > maximum.hp or member.mp > maximum.mp: return "Party HP/MP exceeds its maximum."
		if not member.get("equipment") is Dictionary: return "Invalid party equipment."
		for slot in member.equipment:
			var id = member.equipment[slot]
			if slot not in ["weapon", "armor"] or not id is String or not data.catalog.has(id): return "Invalid party equipment assignment."
			var item = load(data.catalog[id]) if ResourceLoader.exists(data.catalog[id]) else null
			if not item is PSXItem or not item.behavior is PSXRPGGear or str(PSXAdventureInventory.slot_for(item)) != slot: return "Party equipment definition changed."
			gear_counts[id] = int(gear_counts.get(id, 0)) + 1
			if gear_counts[id] > data.inventory.get(id, 0): return "Party equips more copies than it owns."
	if total_hp != int(data.health.current) or total_maximum != int(data.health.maximum): return "Party health does not match the save summary."
	return ""
