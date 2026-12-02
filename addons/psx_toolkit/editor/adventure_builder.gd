@tool
extends RefCounted
const BASE = "res://addons/psx_toolkit/primers/action_adventure/"
const ROOM = preload(BASE + "room.gd")
const PORTAL = preload(BASE + "portal.gd")
const PIT = preload(BASE + "pit.gd")
const EFFECTS = preload(BASE + "player_effects.gd")

static func generate(folder: String, overwrite := false) -> Dictionary:
	if FileAccess.file_exists(folder + "/courtyard.tscn") and not overwrite:
		return {"error": ERR_ALREADY_EXISTS, "entry": ""}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error, "entry": ""}
	var profile := _controls()
	var save_profile := PSXSaveProfile.new()
	if folder != "res://examples/adventure": save_profile.game_id = "adventure_" + folder.sha256_text().left(12)
	error |= ResourceSaver.save(save_profile, folder + "/save_profile.tres")
	error |= ResourceSaver.save(profile, folder + "/controls.tres")
	profile = load(folder + "/controls.tres")
	var inventory_layout := PSXInventoryLayout.create()
	error |= ResourceSaver.save(inventory_layout, folder + "/inventory_layout.tres")
	var items := _items()
	var counts: Array[int] = [1, 1, 3, 1, 1, 20, 25, 1]
	for item in items: error |= ResourceSaver.save(item, folder + "/" + str(item.id) + ".tres")
	var loaded_items: Array[PSXItem] = []
	for item in items: loaded_items.append(load(folder + "/" + str(item.id) + ".tres"))
	var hero := _player(profile, loaded_items, counts)
	hero.inventory.layout = load(folder + "/inventory_layout.tres")
	error |= _save(hero, folder + "/player.tscn")
	error |= _save(_enemy(false), folder + "/sentinel.tscn")
	error |= _save(_enemy(true), folder + "/warden.tscn")
	var key := PSXItem.new()
	key.id = &"shrine_key"
	key.display_name = "Shrine Key"
	key.description = "Opens the Warden's sanctuary."
	key.icon = load(BASE + "art/key.svg")
	error |= ResourceSaver.save(key, folder + "/shrine_key.tres")
	key = load(folder + "/shrine_key.tres")
	var victory := PSXSequence.new()
	victory.title = "The shrine awakens"
	var speech := PSXStep.new()
	speech.kind = PSXStep.Kind.DIALOGUE
	speech.text = "The Warden rests. The shrine is yours to rebuild."
	victory.steps.append(speech)
	var mark := PSXStep.new()
	mark.kind = PSXStep.Kind.SET_FLAG
	mark.flag_name = &"adventure_complete"
	victory.steps.append(mark)
	error |= ResourceSaver.save(victory, folder + "/victory.tres")
	for index in 3:
		var room := _room(["Courtyard", "Moonwell", "Sanctuary"][index], index)
		room.save_profile = load(folder + "/save_profile.tres")
		var save_point := PSXAdventureSavePoint.new()
		save_point.name = "MemoryShrine"
		save_point.position = Vector2(40, 120)
		room.add_child(save_point)
		var player := (load(folder + "/player.tscn") as PackedScene).instantiate()
		player.name = "Player"
		player.position = Vector2(40, 158)
		room.add_child(player)
		var entry := Marker2D.new()
		entry.name = "Entry"
		entry.position = player.position
		entry.set_meta("psx_id", "entry")
		room.add_child(entry)
		if index == 0:
			room.objective = "WASD / stick: move. Double-tap: run. K/Space: jump. Face objects and press J."
			_interactable(room, "ControlsSign", Vector2(63, 90), 0, "Read controls", "Run + J/K/L: tackle. Hold J, then release: charge attack. Tab opens your inventory.")
			_interactable(room, "AbilitySign", Vector2(126, 67), 0, "Read abilities", "I / Y casts your ability. U/O or LB/RB cycles bow and magic. L / B uses your equipped herb.")
			_pot(room, Vector2(105, 154), "PracticePot")
			_wall(room, "LowFence", Rect2(150, 125, 10, 49), Color("857d64"), 4)
			var enemy := (load(folder + "/sentinel.tscn") as PackedScene).instantiate()
			enemy.name = "Sentinel"
			enemy.position = Vector2(229, 91)
			room.add_child(enemy)
			var chest := _interactable(room, "HerbChest", Vector2(244, 174), 2, "Open herb chest", "")
			chest.item = loaded_items[2]
			chest.quantity = 3
			chest.state_key = &"adventure_courtyard_chest"
			_portal(room, Vector2(400, 151), folder + "/moonwell.tscn")
		elif index == 1:
			room.objective = "Weight the moon plate with a pot, pull the lever, and find the key. The seal will open."
			_interactable(room, "PuzzleSign", Vector2(67, 79), 0, "Read the seal", "Place a pot on the moon plate. Throw from about 64 pixels away. Lever + plate + key opens the seal.")
			var lever := _interactable(room, "Lever", Vector2(101, 75), 1, "Pull lever", "The lever shifts the moonwell's gears.")
			lever.state_key = &"adventure_lever"
			_pot(room, Vector2(102, 149), "MoonPot")
			_pot(room, Vector2(91, 174), "SparePot")
			var plate := PSXAdventurePlate.new()
			plate.name = "MoonPlate"
			plate.position = Vector2(196, 149)
			plate.state_key = &"adventure_plate"
			room.add_child(plate)
			plate.visual = _rect(plate, "Visual", Rect2(-12, -8, 24, 16), Color("7f91a3"))
			_rect(plate.visual, "Inset", Rect2(3, 3, 18, 10), Color("415c74"))
			var chest := _interactable(room, "KeyChest", Vector2(239, 77), 2, "Open key chest", "")
			chest.item = key
			chest.state_key = &"adventure_key_chest"
			var gate := PSXAdventureGate.new()
			gate.name = "MoonGate"
			gate.position = Vector2(378, 145)
			gate.required_flags.assign([&"adventure_lever", &"adventure_plate"])
			gate.required_item = &"shrine_key"
			gate.solved_key = &"adventure_gate"
			room.add_child(gate)
			gate.visual = _rect(gate, "Visual", Rect2(-5, -28, 10, 56), Color("ccad78"))
			gate.collision = _collision(gate, Vector2(10, 56))
			_wall(room, "UpperGateWall", Rect2(373, 40, 10, 77), Color("5b6979"))
			_wall(room, "LowerGateWall", Rect2(373, 173, 10, 32), Color("5b6979"))
			var pit := Area2D.new()
			pit.set_script(PIT)
			pit.name = "JumpPit"
			pit.position = Vector2(164, 91)
			pit.collision_layer = 0
			pit.collision_mask = 2
			room.add_child(pit)
			_rect(pit, "Visual", Rect2(-12, -17, 24, 34), Color("111f30"))
			_collision(pit, Vector2(24, 34))
			_portal(room, Vector2(400, 145), folder + "/sanctuary.tscn", &"adventure_gate", PSXTransition.Style.SHATTER)
		else:
			room.objective = "WARDEN: dodge its marked charge, then strike during recovery. Jump over the sparks."
			room.victory_sequence = load(folder + "/victory.tres")
			var enemy := (load(folder + "/warden.tscn") as PackedScene).instantiate()
			enemy.name = "Warden"
			enemy.position = Vector2(290, 110)
			enemy.brain.detection_radius = 360
			room.add_child(enemy)
			_pot(room, Vector2(82, 168), "ArenaPot")
			var chest := _interactable(room, "ArenaHerbs", Vector2(66, 65), 2, "Open herb chest", "")
			chest.item = loaded_items[2]
			chest.quantity = 3
			chest.state_key = &"adventure_arena_chest"
			_portal(room, Vector2(400, 150), folder + "/courtyard.tscn", &"adventure_boss_defeated")
		error |= _save(room, folder + "/" + ["courtyard", "moonwell", "sanctuary"][index] + ".tscn")
	return {"error": error, "entry": folder + "/courtyard.tscn", "controls": folder + "/controls.tres"}

static func _controls() -> PSXAdventureControls:
	var profile := PSXAdventureControls.new()
	var definitions := [
		["left", "Walk left", KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0],
		["right", "Walk right", KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0],
		["up", "Walk up", KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0],
		["down", "Walk down", KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0],
		["primary", "Attack / interact / lift / throw", KEY_J, KEY_NONE, JOY_BUTTON_X, JOY_AXIS_INVALID, 1.0],
		["jump", "Jump", KEY_K, KEY_SPACE, JOY_BUTTON_A, JOY_AXIS_INVALID, 1.0],
		["item", "Use equipped consumable", KEY_L, KEY_NONE, JOY_BUTTON_B, JOY_AXIS_INVALID, 1.0],
		["ability", "Use selected ability / bow", KEY_I, KEY_NONE, JOY_BUTTON_Y, JOY_AXIS_INVALID, 1.0],
		["previous", "Previous ability", KEY_U, KEY_NONE, JOY_BUTTON_LEFT_SHOULDER, JOY_AXIS_INVALID, 1.0],
		["next", "Next ability", KEY_O, KEY_NONE, JOY_BUTTON_RIGHT_SHOULDER, JOY_AXIS_INVALID, 1.0],
		["inventory", "Open inventory", KEY_TAB, KEY_NONE, JOY_BUTTON_BACK, JOY_AXIS_INVALID, 1.0],
	]
	for values in definitions:
		var binding := PSXAdventureBinding.new()
		binding.action = StringName("adv_" + values[0])
		binding.title = values[1]
		binding.resource_name = values[1]
		binding.key = values[2]
		binding.alternate_key = values[3]
		binding.button = values[4]
		binding.axis = values[5]
		binding.axis_direction = values[6]
		profile.bindings.append(binding)
	return profile

static func _items() -> Array[PSXItem]:
	var items: Array[PSXItem] = []
	for data in [["sword", "Bronze Sword", 3, 1, "sword"], ["tunic", "Traveler Tunic", 3, 2, "armor"], ["herb", "Healing Herb", 1, 0, "herb"], ["bow", "Bow", 3, 3, "bow"], ["spark", "Moon Spark", 3, 3, "spark"], ["arrows", "Arrows", 1, 0, "arrow"], ["coins", "Moon Coins", 2, 0, "coin"], ["greatsword", "Heavy Sword", 3, 1, "heavy_sword"]]:
		var item := PSXItem.new()
		item.id = StringName(data[0])
		item.display_name = data[1]
		item.category = data[2]
		item.equipment_kind = data[3]
		item.icon = load(BASE + "art/" + data[4] + ".svg")
		match item.id:
			&"sword", &"greatsword":
				var stats := PSXAdventureWeapon.new()
				if item.id == &"greatsword":
					stats.damage = 2
					stats.charged_damage = 4
					stats.charge_seconds = 1.0
				item.behavior = stats
				item.description = "Equip as weapon. Hold primary for a charged strike."
			&"tunic":
				item.behavior = PSXAdventureArmor.new()
				item.description = "Reduces incoming damage by 1, with a minimum of 1."
			&"herb":
				item.behavior = PSXAdventureHealAction.new()
				item.description = "Restores 4 health. Equip to the Item slot."
			&"bow", &"spark":
				var action := PSXAdventureProjectileAction.new()
				action.item_id = item.id
				action.title = item.display_name
				if item.id == &"bow":
					action.cost_item_id = &"arrows"
					action.tint = Color("e6d39a")
				else:
					action.damage = 1
					action.cooldown_seconds = 1.0
				item.behavior = action
				item.description = "Uses one arrow per shot." if item.id == &"bow" else "Free magic projectile with a 1-second cooldown."
			&"arrows": item.description = "Ammunition consumed by the Bow ability."
			&"coins": item.description = "Currency. Counted separately from equipment and consumables."
		items.append(item)
	return items

static func _player(profile: PSXAdventureControls, items: Array[PSXItem], quantities: Array[int]) -> PSXAdventurePlayer:
	var player := PSXAdventurePlayer.new()
	player.name = "Player"
	player.set_meta("psx_id", "hero")
	player.collision_layer = 2
	player.collision_mask = 13
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_collision(player, Vector2(10, 8))
	_shadow(player, 7)
	var visual := Node2D.new()
	visual.name = "Visual"
	visual.set_script(EFFECTS)
	player.add_child(visual)
	_sprite(visual, "Sprite", "hero")
	player.visual = visual
	var components := {"InputSource": PSXAdventureInput.new(), "Movement": PSXAdventureMovement.new(), "Combat": PSXAdventureCombat.new(), "Interaction": PSXAdventureInteraction.new(), "Equipment": PSXAdventureEquipment.new(), "Inventory": PSXAdventureInventory.new(), "Health": PSXAdventureHealth.new()}
	for name in components:
		var component: Node = components[name]
		component.name = name
		player.add_child(component)
	player.input_source = components.InputSource
	player.input_source.profile = profile
	player.movement = components.Movement
	player.combat = components.Combat
	player.interaction = components.Interaction
	player.equipment = components.Equipment
	player.inventory = components.Inventory
	player.inventory.starting_items = items
	player.inventory.starting_quantities = quantities
	player.health = components.Health
	return player

static func _enemy(is_boss: bool) -> PSXAdventureEnemy:
	var enemy := PSXAdventureEnemy.new()
	enemy.name = "Warden" if is_boss else "Sentinel"
	enemy.boss = is_boss
	enemy.title = "Moonwell Warden" if is_boss else "Moss Sentinel"
	enemy.defeated_flag = &"adventure_boss_defeated" if is_boss else &"adventure_sentinel_defeated"
	enemy.collision_layer = 2
	enemy.collision_mask = 13
	enemy.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_collision(enemy, Vector2(20, 12) if is_boss else Vector2(12, 8))
	_shadow(enemy, 13 if is_boss else 8)
	enemy.visual = _sprite(enemy, "Visual", "warden" if is_boss else "slime")
	if is_boss: enemy.visual.scale = Vector2(1.5, 1.5)
	enemy.health = PSXAdventureHealth.new()
	enemy.health.name = "Health"
	enemy.health.maximum = 18 if is_boss else 3
	enemy.health.invulnerability_seconds = 0.25
	enemy.add_child(enemy.health)
	enemy.brain = PSXAdventureEnemyBrain.new()
	enemy.brain.name = "Brain"
	enemy.brain.vulnerable_only_in_recovery = is_boss
	enemy.brain.detection_radius = 360 if is_boss else 210
	var phase := PSXAdventureBossPhase.new()
	phase.resource_name = "Phase 1 - marked charge"
	if not is_boss:
		phase.speed = 55
		phase.recovery_seconds = 0.8
	enemy.brain.phases.append(phase)
	if is_boss:
		var second := PSXAdventureBossPhase.new()
		second.resource_name = "Phase 2 - charge and sparks"
		second.title = "Awakened"
		second.at_health_ratio = 0.5
		second.windup_seconds = 0.6
		second.speed = 140
		second.projectile_count = 5
		second.contact_damage = 2
		enemy.brain.phases.append(second)
	enemy.add_child(enemy.brain)
	return enemy

static func _room(title: String, index: int) -> Node2D:
	var room := Node2D.new()
	room.name = title
	room.set_script(ROOM)
	room.title = title + " / Mossbound Shrine"
	var tiles := Node2D.new()
	tiles.name = "FloorTiles"
	room.add_child(tiles)
	var palette := [Color("385b50"), Color("394b60"), Color("4c4757")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 22 + index
	for y in range(29, 205, 16):
		for x in range(0, 426, 16):
			_rect(tiles, "Tile", Rect2(x, y, 16, 16), palette[index].lightened(rng.randf_range(0, 0.08)))
	_rect(room, "Walkway", Rect2(16, 143, 394, 30), Color("747866") if index == 0 else Color("626779"))
	for x in range(20, 406, 24):
		_rect(room, "Paving", Rect2(x, 146, 20, 24), Color("8b8c74") if index == 0 else Color("72788b"))
	_wall(room, "NorthWall", Rect2(0, 29, 426, 12), Color("667b70"))
	_wall(room, "SouthWall", Rect2(0, 198, 426, 8), Color("4c645c"))
	_wall(room, "WestWall", Rect2(0, 29, 12, 176), Color("536d63"))
	_wall(room, "EastWall", Rect2(414, 29, 12, 176), Color("536d63"))
	for x in [20, 393]:
		_rect(room, "Pillar", Rect2(x, 42, 12, 22), Color("a3a991"))
		_rect(room, "PillarCap", Rect2(x - 2, 40, 16, 5), Color("bac0a2"))
	var camera := Camera2D.new()
	camera.name = "RoomCamera"
	camera.position = Vector2(213, 120)
	camera.set_meta("psx_id", "room_camera")
	room.add_child(camera)
	return room

static func _interactable(room: Node, title: String, position: Vector2, kind: int, prompt: String, text: String) -> PSXAdventureInteractable:
	var node := PSXAdventureInteractable.new()
	node.name = title
	node.position = position
	node.kind = kind
	node.prompt = prompt
	node.text = text
	room.add_child(node)
	node.visual = _sprite(node, "Visual", ["sign", "lever", "chest"][kind])
	return node
static func _pot(room: Node, position: Vector2, title: String) -> void:
	var pot := PSXAdventureCarryable.new()
	pot.name = title
	pot.position = position
	pot.collision_layer = 8
	pot.collision_mask = 1
	room.add_child(pot)
	_collision(pot, Vector2(11, 9))
	_shadow(pot, 7)
	pot.visual = _sprite(pot, "Visual", "pot")
static func _portal(room: Node, position: Vector2, path: String, required: StringName = &"", style := PSXTransition.Style.FADE) -> void:
	var portal := PSXAdventurePortal.new()
	portal.name = "Exit"
	portal.position = position
	portal.destination = path
	portal.required_flag = required
	portal.profile = PSXTransition.new()
	portal.profile.style = style
	portal.collision_layer = 0
	portal.collision_mask = 2
	room.add_child(portal)
	_collision(portal, Vector2(14, 35))
	_rect(portal, "Visual", Rect2(-5, -16, 10, 32), Color("a1bca1"))
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-3, -4), Vector2(4, 0), Vector2(-3, 4)])
	arrow.color = Color("eff0bd")
	portal.add_child(arrow)
static func _collision(parent: Node, size: Vector2) -> CollisionShape2D:
	var collision := CollisionShape2D.new()
	collision.name = "Collision"
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	parent.add_child(collision)
	return collision
static func _wall(parent: Node, title: String, rect: Rect2, color: Color, layer := 1) -> void:
	var wall := StaticBody2D.new()
	wall.name = title
	wall.position = rect.get_center()
	wall.collision_layer = layer
	parent.add_child(wall)
	_collision(wall, rect.size)
	_rect(wall, "Visual", Rect2(-rect.size * 0.5, rect.size), color)
static func _rect(parent: Node, title: String, rect: Rect2, color: Color) -> ColorRect:
	var visual := ColorRect.new()
	visual.name = title
	visual.position = rect.position
	visual.size = rect.size
	visual.color = color
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(visual, true)
	return visual
static func _sprite(parent: Node, title: String, art: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = title
	sprite.texture = load(BASE + "art/" + art + ".svg")
	sprite.offset = Vector2(0, -10)
	parent.add_child(sprite)
	return sprite
static func _shadow(parent: Node, radius: float) -> void:
	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	var points := PackedVector2Array()
	for index in 12: points.append(Vector2(cos(index * TAU / 12) * radius, sin(index * TAU / 12) * 3))
	shadow.polygon = points
	shadow.color = Color(0.06, 0.1, 0.15, 0.45)
	parent.add_child(shadow)
static func _own(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		if child.scene_file_path.is_empty(): _own(child, root)
static func _save(node: Node, path: String) -> Error:
	if node == null: return ERR_INVALID_PARAMETER
	_own(node, node)
	var scene := PackedScene.new()
	var error := scene.pack(node)
	if error == OK: error = ResourceSaver.save(scene, path)
	node.free()
	return error
