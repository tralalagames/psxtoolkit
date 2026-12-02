@tool
extends RefCounted
static func types(game: PSXGameDefinition) -> Array[String]:
	if game.is_session(): return ["Key item","Currency"]
	if game.genre == "roam_platformer": return ["Key item", "Currency", "Armor", "Consumable"]
	var result: Array[String] = ["Key item", "Currency", "Weapon", "Armor", "Consumable"]
	if game.genre in ["adventure", "platformer", "run_and_gun", "metroidvania", "platformer_3d", "dungeon"]: result.append("Ability")
	return result
static func effects(game: PSXGameDefinition) -> Array[String]:
	if game.genre == "dungeon": return ["Restore health", "Increase maximum health", "Restore mana"]
	return ["Restore health", "Restore mana", "Revive"] if game.is_rpg() else ["Restore health", "Increase maximum health"]
static func files(game: PSXGameDefinition) -> Array[String]:
	var result: Array[String] = []
	for folder in [game.content_folder, game.folder + "/items"]:
		if not DirAccess.dir_exists_absolute(folder): continue
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() in ["tres", "res"] and load(folder + "/" + file) is PSXItem: result.append(folder + "/" + file)
	result.sort(); return result
static func describe(item: PSXItem) -> Dictionary:
	var data := {"id": str(item.id), "name": item.display_name, "description": item.description, "icon": item.icon.resource_path if item.icon != null else "", "type": "Key item", "amount": 4, "attack": 2, "defense": 1, "magic": 0, "speed": 0, "rate": 0.3, "range": 30.0, "ammo": "", "automatic": false, "weapon_mode": 0, "effect": 0, "stack_limit": 1}
	if item.category == PSXItem.Category.CURRENCY: data.type = "Currency"
	elif item.category == PSXItem.Category.CONSUMABLE: data.type = "Consumable"
	elif item.category == PSXItem.Category.EQUIPMENT: data.type = {1: "Weapon", 2: "Armor", 3: "Ability"}.get(item.equipment_kind, "Key item")
	var behavior := item.behavior
	if behavior is PSXRPGGear: data.attack = behavior.attack; data.defense = behavior.defense; data.magic = behavior.magic; data.speed = behavior.speed
	elif behavior is PSXAdventureArmor: data.defense = behavior.defense
	elif behavior is PSXAdventureWeapon:
		data.attack = behavior.damage
		data.charged_attack = behavior.charged_damage
		data.range = behavior.reach
		if behavior is PSXHorrorWeapon: data.rate = behavior.fire_interval; data.range = behavior.range_metres; data.ammo = str(behavior.ammunition); data.automatic = behavior.automatic
		elif behavior is PSXSideWeapon: data.weapon_mode = behavior.mode; data.rate = behavior.cooldown
	elif behavior is PSXAdventureHealAction: data.amount = behavior.healing
	elif behavior is PSXMaxHealthAction: data.effect = 1; data.amount = behavior.increase
	elif behavior is PSXRPGSkill: data.amount = behavior.power; data.effect = {1: 0, 2: 1, 3: 2}.get(behavior.effect, 0)
	elif behavior is PSXAdventureProjectileAction: data.attack = behavior.damage; data.rate = behavior.cooldown_seconds
	if behavior is PSXFPSWeapon: data.magazine = behavior.magazine_size; data.reload_seconds = behavior.reload_seconds
	if behavior is PSXDungeonWeapon: data.stamina_cost = behavior.stamina_cost
	if behavior is PSXDungeonSpell: data.attack = behavior.damage; data.mana_cost = behavior.mana_cost; data.rate = behavior.cooldown_seconds
	if behavior is PSXDungeonRestore: data.effect = 2; data.amount = behavior.amount
	return data
static func make(game: PSXGameDefinition, data: Dictionary) -> PSXItem:
	var item := PSXItem.new(); item.id = StringName(str(data.id).strip_edges()); item.display_name = str(data.name).strip_edges(); item.description = data.get("description", "")
	if not str(data.get("icon", "")).is_empty(): item.icon = load(data.icon) as Texture2D
	match data.type:
		"Currency": item.category = PSXItem.Category.CURRENCY
		"Weapon", "Armor":
			item.category = PSXItem.Category.EQUIPMENT; item.equipment_kind = PSXItem.EquipmentKind.WEAPON if data.type == "Weapon" else PSXItem.EquipmentKind.ARMOR
			if game.is_rpg():
				var gear := PSXRPGGear.new(); gear.attack = int(data.get("attack", 0)) if data.type == "Weapon" else 0; gear.defense = int(data.get("defense", 0)); gear.magic = int(data.get("magic", 0)); gear.speed = int(data.get("speed", 0)); item.behavior = gear
			elif data.type == "Armor":
				var armor := PSXAdventureArmor.new(); armor.defense = int(data.get("defense", 1)); item.behavior = armor
			elif game.genre == "dungeon":
				var weapon := PSXDungeonWeapon.new(); weapon.damage = int(data.get("attack", 18)); weapon.fire_interval = float(data.get("rate", 0.55)); weapon.range_metres = float(data.get("range", 2.3)); weapon.stamina_cost = float(data.get("stamina_cost", 20)); weapon.magazine_size = 0; weapon.ammunition = &""; item.behavior = weapon
			elif game.genre in ["survival_horror", "action_rpg", "action_3d", "fps"]:
				var gun: PSXHorrorWeapon = PSXFPSWeapon.new() if game.genre == "fps" else PSXHorrorWeapon.new(); gun.damage = int(data.get("attack", 10)); gun.fire_interval = float(data.get("rate", 0.3)); gun.range_metres = float(data.get("range", 30)); gun.ammunition = StringName(data.get("ammo", "")); gun.automatic = data.get("automatic", false); item.behavior = gun
				if gun is PSXFPSWeapon: gun.magazine_size = int(data.get("magazine", 12)); gun.reload_seconds = float(data.get("reload_seconds", 1.2))
			elif game.is_side() or game.genre in ["platformer_3d", "shmup"]:
				var weapon := PSXSideWeapon.new(); weapon.mode = int(data.get("weapon_mode", 0)); weapon.damage = int(data.get("attack", 2)); weapon.cooldown = float(data.get("rate", 0.3)); item.behavior = weapon
				if game.genre == "shmup": weapon.mode = PSXSideWeapon.Mode.GUN
			else:
				var weapon := PSXAdventureWeapon.new(); weapon.damage = int(data.get("attack", 2)); weapon.charged_damage = maxi(weapon.damage, int(data.get("charged_attack", weapon.damage * 3))); item.behavior = weapon
				if game.genre == "brawler": weapon.reach = float(data.get("range", 34))
		"Consumable":
			item.category = PSXItem.Category.CONSUMABLE
			var amount := int(data.get("amount", 4)); var effect := int(data.get("effect", 0))
			if game.is_rpg():
				var action := PSXRPGSkill.new(); action.id = item.id; action.item_id = item.id; action.title = item.display_name; action.power = amount; action.effect = [PSXRPGSkill.Effect.HEAL, PSXRPGSkill.Effect.RESTORE_MP, PSXRPGSkill.Effect.REVIVE][clampi(effect, 0, 2)]; action.target = PSXRPGSkill.Target.FALLEN_ALLY if effect == 2 else PSXRPGSkill.Target.ALLY; action.melee_motion = false; item.behavior = action
			elif game.genre == "dungeon" and effect == 2:
				var action := PSXDungeonRestore.new(); action.item_id = item.id; action.title = item.display_name; action.amount = amount; item.behavior = action
			elif effect == 1:
				var action := PSXMaxHealthAction.new(); action.item_id = item.id; action.title = item.display_name; action.increase = amount; item.behavior = action
			else:
				var action := PSXAdventureHealAction.new(); action.item_id = item.id; action.title = item.display_name; action.healing = amount; item.behavior = action
		"Ability":
			item.category = PSXItem.Category.EQUIPMENT; item.equipment_kind = PSXItem.EquipmentKind.ABILITY
			if game.genre == "dungeon":
				var spell := PSXDungeonSpell.new(); spell.item_id = item.id; spell.title = item.display_name; spell.damage = int(data.get("attack", 25)); spell.mana_cost = int(data.get("mana_cost", 6)); spell.cooldown_seconds = float(data.get("rate", 0.65)); item.behavior = spell
				return item
			var action: PSXAdventureProjectileAction = PSXRailProjectileAction.new() if game.genre == "platformer_3d" else (PSXSideProjectileAction.new() if game.is_side() else PSXAdventureProjectileAction.new())
			action.item_id = item.id; action.title = item.display_name; action.damage = int(data.get("attack", 2)); action.cooldown_seconds = float(data.get("rate", 0.5)); item.behavior = action
	return item
static func save_item(game: PSXGameDefinition, data: Dictionary, editing_path := "") -> Dictionary:
	var id := str(data.get("id", "")).strip_edges()
	if id.is_empty() or id.length() > 64: return {"ok": false, "error": "Use an ID of 1–64 lowercase letters, digits or underscores."}
	for character in id:
		if not character in "abcdefghijklmnopqrstuvwxyz0123456789_": return {"ok": false, "error": "Item IDs use lowercase letters, digits and underscores."}
	if str(data.get("name", "")).strip_edges().is_empty() or not data.get("type", "") in types(game): return {"ok": false, "error": "Enter a name and a type supported by this game."}
	var icon := str(data.get("icon", ""))
	if not icon.is_empty() and (not ResourceLoader.exists(icon) or not load(icon) is Texture2D): return {"ok": false, "error": "Choose an imported Texture2D icon from this project."}
	for path in files(game):
		var existing: PSXItem = load(path)
		if str(existing.id) == id and path != editing_path: return {"ok": false, "error": "An item with this ID already exists."}
	if not editing_path.is_empty() and (not files(game).has(editing_path) or str((load(editing_path) as PSXItem).id) != id): return {"ok": false, "error": "Existing item IDs are stable; create a new item to use another ID."}
	var item := make(game, data)
	if not editing_path.is_empty():
		var previous: PSXItem = load(editing_path)
		if previous.behavior != null and item.behavior != null and previous.category == item.category and previous.equipment_kind == item.equipment_kind:
			var effect_change: bool = previous.behavior.get_script() in [load("res://addons/psx_toolkit/primers/action_adventure/heal_action.gd"), load("res://addons/psx_toolkit/primers/action_adventure/max_health_action.gd"), load("res://addons/psx_toolkit/resources/dungeon_restore.gd")] and item.category == PSXItem.Category.CONSUMABLE
			if previous.behavior.get_script() != item.behavior.get_script() and not effect_change:
				return {"ok": false, "error": "This item has a custom behavior. Use Inspect resource to edit it without replacing that behavior."}
		if previous.behavior != null and item.behavior != null and previous.behavior.get_script() == item.behavior.get_script():
			# Keep advanced Inspector settings such as spread, speed, colors and costs.
			var merged: Resource = previous.behavior.duplicate(true)
			var fields: Array[String] = []
			if item.behavior is PSXRPGGear: fields.assign(["attack", "defense", "magic", "speed"])
			elif item.behavior is PSXAdventureArmor: fields.assign(["defense"])
			elif item.behavior is PSXDungeonWeapon: fields.assign(["damage", "fire_interval", "range_metres", "stamina_cost"])
			elif item.behavior is PSXDungeonSpell: fields.assign(["item_id", "title", "damage", "mana_cost", "cooldown_seconds"])
			elif item.behavior is PSXDungeonRestore: fields.assign(["item_id", "title", "amount"])
			elif item.behavior is PSXFPSWeapon: fields.assign(["damage", "fire_interval", "range_metres", "ammunition", "automatic", "magazine_size", "reload_seconds"])
			elif item.behavior is PSXHorrorWeapon: fields.assign(["damage", "fire_interval", "range_metres", "ammunition", "automatic"])
			elif item.behavior is PSXSideWeapon: fields.assign(["damage", "mode", "cooldown"])
			elif item.behavior is PSXAdventureWeapon: fields.assign(["damage", "charged_damage", "reach"])
			elif item.behavior is PSXAdventureHealAction: fields.assign(["item_id", "title", "healing"])
			elif item.behavior is PSXMaxHealthAction: fields.assign(["item_id", "title", "increase"])
			elif item.behavior is PSXRPGSkill:
				fields.assign(["id", "item_id", "title", "power", "effect"])
				if previous.behavior.effect != item.behavior.effect: fields.append("target")
			elif item.behavior is PSXAdventureProjectileAction: fields.assign(["item_id", "title", "damage", "cooldown_seconds"])
			for field in fields: merged.set(field, item.behavior.get(field))
			item.behavior = merged
	var folder := game.folder + "/items"; var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"ok": false, "error": error_string(error)}
	var target := editing_path if not editing_path.is_empty() else folder + "/" + id + ".tres"
	if editing_path.is_empty() and FileAccess.file_exists(target): return {"ok": false, "error": "That filename already exists."}
	if not editing_path.is_empty():
		var existing: PSXItem = load(target)
		for field in ["display_name", "description", "icon", "category", "equipment_kind", "behavior"]: existing.set(field, item.get(field))
		item = existing; item.emit_changed()
	error = ResourceSaver.save(item, target)
	if error != OK: return {"ok": false, "error": error_string(error)}
	if game.genre in ["survival_horror", "action_rpg", "roam_platformer", "stealth_shooter", "action_3d", "fps", "dungeon"]:
		var profile: PSXHorrorProfile = load(game.combat_profile_path()); profile.stack_limits[id] = maxi(1, int(data.get("stack_limit", 1))); ResourceSaver.save(profile, profile.resource_path)
	return {"ok": true, "item": load(target), "path": target}
static func add_starting(game: PSXGameDefinition, item: PSXItem, quantity: int) -> Dictionary:
	if game.player_settings == null: return {"ok": false, "error": "Create a game with PlayerManager first."}
	if quantity < 1: return {"ok": false, "error": "Quantity must be positive."}
	var settings := game.player_settings
	var index := settings.starting_items.find(item)
	if game.genre in ["survival_horror", "action_rpg", "roam_platformer", "stealth_shooter", "action_3d", "fps", "dungeon"]:
		var profile: PSXHorrorProfile = load(game.combat_profile_path())
		if quantity > profile.limit(item.id) or (index < 0 and settings.starting_items.size() >= settings.inventory_capacity): return {"ok": false, "error": "Starting inventory exceeds this game's slot or stack limits."}
	if index < 0: settings.starting_items.append(item); settings.starting_quantities.append(quantity)
	else: settings.starting_quantities[index] = quantity
	settings.emit_changed()
	var error := ResourceSaver.save(settings, settings.resource_path)
	return {"ok": error == OK, "error": error_string(error)}


