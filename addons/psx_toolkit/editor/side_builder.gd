@tool
extends RefCounted
## Stage-based presets share geometry/components; exploration authors connected rooms.
const BASE := "res://addons/psx_toolkit/primers/side_scroller/"
const ART := "res://addons/psx_toolkit/primers/action_adventure/art/"
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")

static func generate(folder: String, kind := 0, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and FileAccess.file_exists(folder + "/world.tres") and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	var preset := PSXSidePreset.create(kind)
	error |= ResourceSaver.save(preset, folder + "/preset.tres")
	var controls := PSXSideControls.create()
	if kind == 2:
		for binding in controls.bindings:
			if binding.action == &"pf_map": binding.button = JOY_BUTTON_BACK
			if binding.action == &"pf_inventory": binding.button = JOY_BUTTON_START
	error |= ResourceSaver.save(controls, folder + "/controls.tres")
	var profile := PSXSaveProfile.new()
	profile.game_id = "side_" + folder.sha256_text().left(12)
	profile.currency_id = &"trail_coins"
	profile.currency_title = "Coins"
	profile.menu_title = ["TRAIL JOURNAL", "MISSION RECORD", "ARCHIVE MEMORIES"][kind]
	error |= ResourceSaver.save(profile, folder + "/save_profile.tres")
	var layout := PSXInventoryLayout.create()
	layout.sections[4].counter_item = &"trail_coins"
	error |= ResourceSaver.save(layout, folder + "/inventory_layout.tres")
	var items := _items()
	for item in items: error |= ResourceSaver.save(item, folder + "/" + str(item.id) + ".tres")
	var by_id := {}
	for item in items: by_id[item.id] = load(folder + "/" + str(item.id) + ".tres")
	var world := PSXStageWorld.new()
	world.id = StringName(profile.game_id)
	world.title = ["Skyseed Trail", "Copperline Patrol", "The Hollow Archive"][kind]
	world.exploration = kind == 2
	world.start = &"atrium" if world.exploration else &"camp"
	world.map_scene = folder + "/world_map.tscn" if not world.exploration else ""
	world.preset = load(folder + "/preset.tres")
	world.save_profile = load(folder + "/save_profile.tres")
	if world.exploration:
		_node(world, &"atrium", "Moon Atrium", Vector2(110, 125), folder + "/atrium.tscn")
		_node(world, &"laboratory", "Root Laboratory", Vector2(270, 180), folder + "/laboratory.tscn")
		_node(world, &"archive", "Sealed Archive", Vector2(275, 65), folder + "/archive.tscn")
		_route(world, &"atrium", &"laboratory")
		_route(world, &"atrium", &"archive", [], &"wing_charm")
		world.node(&"atrium").map_position = Vector2i(0, 2)
		world.node(&"laboratory").map_position = Vector2i(6, 2)
		world.node(&"archive").map_position = Vector2i(4, 0)
		for entry in world.nodes: entry.map_size = Vector2i(6, 2)
		world.node(&"atrium").map_save_room = true
		world.node(&"archive").map_save_room = true
	else:
		var camp := _node(world, &"camp", "Trail camp / Save", Vector2(50, 174), "")
		camp.save_point = true
		_node(world, &"meadow", "Copper Crossing" if kind == 1 else "Fernway", Vector2(140, 174), folder + "/meadow.tscn")
		var ridge := _node(world, &"ridge", "Relay Ridge" if kind == 1 else "Cloudstep Ridge", Vector2(242, 139), folder + "/ridge.tscn")
		ridge.required_flags.assign([world.flag(&"meadow")])
		var tower := _node(world, &"tower", "Foundry Gate" if kind == 1 else "Windbell Tower", Vector2(351, 98), folder + "/tower.tscn")
		tower.required_flags.assign([world.flag(&"ridge")])
		var grove := _node(world, &"grove", "Supply Cache" if kind == 1 else "Hidden Orchard", Vector2(155, 77), folder + "/grove.tscn")
		grove.required_flags.assign([world.flag(&"meadow", "secret")])
		_route(world, &"camp", &"meadow")
		_route(world, &"meadow", &"ridge", [world.flag(&"meadow")])
		_route(world, &"ridge", &"tower", [world.flag(&"ridge")])
		_route(world, &"meadow", &"grove", [world.flag(&"meadow", "secret")]).hidden_until_unlocked = true
	error |= ResourceSaver.save(world, folder + "/world.tres")
	world = load(folder + "/world.tres")
	var player := _player(folder, kind, by_id)
	error |= SAVE._save(player, folder + "/player.tscn")
	if not world.exploration:
		var map := Node2D.new()
		map.set_script(load(BASE + "world_map.gd"))
		map.name = "WorldMap"
		map.world = world
		var avatar: PSXSidePlayer = (load(folder + "/player.tscn") as PackedScene).instantiate()
		avatar.name = "Player"
		avatar.map_mode = true
		avatar.collision_layer = 0
		avatar.collision_mask = 0
		map.add_child(avatar)
		var entry := Marker2D.new()
		entry.name = "Entry"
		entry.position = world.node(world.start).position + Vector2(0, -5)
		entry.set_meta("psx_id", "entry")
		map.add_child(entry)
		error |= SAVE._save(map, world.map_scene)
	for index in world.nodes.size():
		var entry := world.nodes[index]
		if entry.save_point: continue
		var room := _room(world, entry, folder, kind, by_id, index)
		error |= SAVE._save(room, entry.scene_path)
	return {"error": error, "entry": world.node(world.start).scene_path if world.exploration else world.map_scene, "world": folder + "/world.tres"}

static func _items() -> Array[PSXItem]:
	var items: Array[PSXItem] = []
	for row in [["trail_coins", "Trail Coins", "coin", 2, 0], ["trail_tonic", "Trail Tonic", "herb", 1, 0], ["trail_sword", "Archive Blade", "sword", 3, 1], ["trail_gun", "Pulse Carbine", "bow", 3, 1], ["spread_gun", "Spread Carbine", "bow", 3, 1], ["moon_bolt", "Moon Bolt", "spark", 3, 3], ["wing_charm", "Wing Charm", "key", 0, 0], ["dash_boots", "Dash Boots", "armor", 0, 0]]:
		var item := PSXItem.new()
		item.id = StringName(row[0])
		item.display_name = row[1]
		item.icon = load(ART + row[2] + ".svg")
		item.category = row[3]
		item.equipment_kind = row[4]
		match item.id:
			&"trail_sword", &"trail_gun", &"spread_gun":
				var weapon := PSXSideWeapon.new()
				weapon.mode = PSXSideWeapon.Mode.SWORD if item.id == &"trail_sword" else PSXSideWeapon.Mode.GUN
				weapon.damage = 2 if item.id == &"trail_sword" else 1
				weapon.cooldown = 0.32 if item.id == &"trail_sword" else 0.18
				weapon.projectile_count = 3 if item.id == &"spread_gun" else 1
				item.behavior = weapon
				item.description = "J / X: slash. Equip to change the primary attack." if item.id == &"trail_sword" else "Hold J / X to fire. Aim with directions, including diagonals."
			&"trail_tonic":
				var action := PSXAdventureHealAction.new()
				action.item_id = item.id
				action.title = item.display_name
				action.healing = 3
				item.behavior = action
				item.description = "L / B: restore 3 HP. Consumed only when healing."
			&"moon_bolt":
				var action := PSXSideProjectileAction.new()
				action.damage = 2
				action.speed = 230
				action.cooldown_seconds = 0.55
				item.behavior = action
				item.description = "I / Y: cast a projectile. No ammo cost."
			&"wing_charm": item.description = "Jump again in midair. Opens the high route to the Sealed Archive."
			&"dash_boots": item.description = "H / left-stick click: dash, with a short cooldown."
			_: item.description = "Currency retained in save slots."
		items.append(item)
	return items
static func _player(folder: String, kind: int, items: Dictionary) -> PSXSidePlayer:
	var player := PSXSidePlayer.new()
	player.name = "Player"
	player.preset = load(folder + "/preset.tres")
	player.collision_layer = 2
	player.collision_mask = 1
	player.floor_snap_length = 4
	player.set_meta("psx_id", "hero")
	_shape(player, Vector2(12, 25), Vector2(0, -12.5))
	player.input_source = PSXSideInput.new()
	player.input_source.profile = load(folder + "/controls.tres")
	player.movement = PSXSideMotor.new()
	player.combat = PSXSideCombat.new()
	player.inventory = PSXAdventureInventory.new()
	player.inventory.starter_grant_key = StringName("side_starter:" + folder.sha256_text().left(12))
	player.inventory.layout = load(folder + "/inventory_layout.tres")
	player.inventory.starting_items.assign([items.trail_coins, items.trail_tonic])
	player.inventory.starting_quantities.assign([1, 2])
	if kind == 1:
		player.inventory.starting_items.append(items.trail_gun)
		player.inventory.starting_quantities.append(1)
	elif kind == 2:
		player.inventory.starting_items.append(items.trail_sword)
		player.inventory.starting_quantities.append(1)
		player.inventory.starting_items.append(items.moon_bolt)
		player.inventory.starting_quantities.append(1)
	player.equipment = PSXAdventureEquipment.new()
	player.health = PSXAdventureHealth.new()
	for pair in [["InputSource", player.input_source], ["Movement", player.movement], ["Combat", player.combat], ["Inventory", player.inventory], ["Equipment", player.equipment], ["Health", player.health]]:
		pair[1].name = pair[0]
		player.add_child(pair[1])
	return player
static func _room(world: PSXStageWorld, entry: PSXStageNode, folder: String, kind: int, items: Dictionary, index: int) -> Node2D:
	var room := Node2D.new()
	room.set_script(load(BASE + "stage.gd"))
	room.name = str(entry.id).capitalize()
	room.world = world
	room.stage_id = entry.id
	room.title = entry.title
	room.stage_width = 760.0 if world.exploration else 1360.0
	room.background = [Color("223f50"), Color("3d3847"), Color("302e4a")][kind]
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	room.add_child(terrain)
	var camera := Camera2D.new()
	camera.name = "Camera"
	camera.position = Vector2(213, 120)
	camera.limit_left = 0
	camera.limit_right = int(room.stage_width)
	camera.limit_top = 0
	camera.limit_bottom = 240
	room.add_child(camera)
	var player: PSXSidePlayer = (load(folder + "/player.tscn") as PackedScene).instantiate()
	player.name = "Player"
	player.position = Vector2(46, 196)
	room.add_child(player)
	_spawn(room, "entry", Vector2(46, 196))
	_spawn(room, "from_right", Vector2(room.stage_width - 100, 196))
	if world.exploration:
		_solid(terrain, "Floor", Rect2(0, 198, room.stage_width, 35), Color("62667c"))
		_solid(terrain, "LeftWall", Rect2(-8, 0, 8, 240), Color("62667c"))
		_solid(terrain, "RightWall", Rect2(room.stage_width, 0, 8, 240), Color("62667c"))
		if entry.id == &"atrium":
			_marker(room, "Save", Vector2(110, 198), PSXSideMarker.Kind.SAVE)
			_door(room, Vector2(716, 198), &"laboratory", &"entry")
			_solid(terrain, "HighLedge", Rect2(540, 112, 160, 12), Color("71758d"), true)
			_door(room, Vector2(640, 112), &"archive", &"entry", &"wing_charm")
			_spawn(room, "from_archive", Vector2(580, 108))
			_enemy(room, Vector2(340, 198), false, 3)
		elif entry.id == &"laboratory":
			_door(room, Vector2(22, 198), &"atrium", &"from_right")
			_solid(terrain, "StepOne", Rect2(180, 167, 60, 10), Color("71758d"), true)
			_solid(terrain, "StepTwo", Rect2(286, 135, 65, 10), Color("71758d"), true)
			_pickup(room, Vector2(620, 177), items.wing_charm, world.flag(entry.id, "wing"), true)
			_marker(room, "Checkpoint", Vector2(395, 198), PSXSideMarker.Kind.CHECKPOINT)
			_enemy(room, Vector2(470, 198), true, 3)
			_pickup(room, Vector2(320, 113), items.trail_gun, world.flag(entry.id, "gun"), true)
		else:
			_door(room, Vector2(22, 198), &"atrium", &"from_archive")
			_marker(room, "Save", Vector2(115, 198), PSXSideMarker.Kind.SAVE)
			_pickup(room, Vector2(650, 175), items.dash_boots, world.flag(entry.id, "dash"), true)
			var guardian := _enemy(room, Vector2(470, 198), true, 10)
			guardian.name = "ArchiveGuardian"
			guardian.defeated_flag = world.flag(entry.id)
	else:
		_solid(terrain, "GroundA", Rect2(0, 198, 480, 35), Color("628979") if kind == 0 else Color("737583"))
		_solid(terrain, "GroundB", Rect2(544, 198, 408, 35), Color("628979") if kind == 0 else Color("737583"))
		_solid(terrain, "GroundC", Rect2(1024, 198, 336, 35), Color("628979") if kind == 0 else Color("737583"))
		_solid(terrain, "LeftWall", Rect2(-8, 0, 8, 240), Color("628979"))
		_solid(terrain, "Step", Rect2(210, 165, 70, 10), Color("9ca886"), true)
		_solid(terrain, "UpperStep", Rect2(315, 132, 70, 10), Color("9ca886"), true)
		_mover(terrain, Vector2(940, 163))
		_marker(room, "Checkpoint", Vector2(620, 198), PSXSideMarker.Kind.CHECKPOINT)
		_marker(room, "Goal", Vector2(1305, 198), PSXSideMarker.Kind.GOAL)
		_enemy(room, Vector2(360, 198), kind == 1, 2)
		_enemy(room, Vector2(795, 198), kind == 1, 2 + index)
		if entry.id == &"meadow":
			_solid(terrain, "SecretBridge", Rect2(407, 105, 82, 10), Color("9ca886"), true)
			_marker(room, "SecretGoal", Vector2(468, 105), PSXSideMarker.Kind.SECRET_GOAL)
		if entry.id == &"ridge":
			_marker(room, "Spikes", Vector2(1130, 198), PSXSideMarker.Kind.HAZARD)
		if kind == 1:
			var pickup := _pickup(room, Vector2(260, 144), items.spread_gun, world.flag(entry.id, "spread"), true)
			pickup.auto_equip = &"weapon"
	for at in [Vector2(165, 177), Vector2(235, 144), Vector2(340, 112), Vector2(580, 177), Vector2(670, 177)]:
		_pickup(room, at, items.trail_coins, world.flag(entry.id, "coin_%d" % int(at.x)))
	return room

static func _node(world: PSXStageWorld, id: StringName, title: String, position: Vector2, scene: String) -> PSXStageNode:
	var entry := PSXStageNode.new()
	entry.id = id
	entry.title = title
	entry.position = position
	entry.scene_path = scene
	world.nodes.append(entry)
	return entry
static func _route(world: PSXStageWorld, from: StringName, to: StringName, flags: Array = [], item: StringName = &"") -> PSXStageRoute:
	var route := PSXStageRoute.new()
	route.from = from
	route.to = to
	route.required_flags.assign(flags)
	route.required_item = item
	world.routes.append(route)
	return route
static func _shape(parent: Node, size: Vector2, offset := Vector2.ZERO, one_way := false) -> CollisionShape2D:
	var collider := CollisionShape2D.new()
	collider.name = "Collision"
	var shape := RectangleShape2D.new()
	shape.size = size
	collider.shape = shape
	collider.position = offset
	collider.one_way_collision = one_way
	parent.add_child(collider)
	return collider
static func _solid(parent: Node, title: String, rect: Rect2, color: Color, one_way := false) -> void:
	var body := StaticBody2D.new()
	body.name = title
	body.position = rect.get_center()
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	_shape(body, rect.size, Vector2.ZERO, one_way)
	var visual := Polygon2D.new()
	var half := rect.size * 0.5
	visual.polygon = PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	visual.color = color
	body.add_child(visual)
	var stripe := Line2D.new()
	stripe.points = PackedVector2Array([Vector2(-half.x, -half.y + 1), Vector2(half.x, -half.y + 1)])
	stripe.width = 3
	stripe.default_color = color.lightened(0.25)
	body.add_child(stripe)
static func _mover(parent: Node, position: Vector2) -> void:
	var body := PSXSideMovingPlatform.new()
	body.name = "MovingPlatform"
	body.position = position
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	_shape(body, Vector2(48, 9), Vector2.ZERO, true)
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([Vector2(-24, -4), Vector2(24, -4), Vector2(24, 5), Vector2(-24, 5)])
	visual.color = Color("c6ac7a")
	body.add_child(visual)
static func _enemy(parent: Node, position: Vector2, shooter: bool, hp: int) -> PSXSideEnemy:
	var enemy := PSXSideEnemy.new()
	enemy.name = "Turret" if shooter else "Walker"
	enemy.position = position
	enemy.shooter = shooter
	enemy.hit_points = hp
	enemy.collision_layer = 4
	enemy.collision_mask = 1
	parent.add_child(enemy, true)
	_shape(enemy, Vector2(18, 16), Vector2(0, -8))
	return enemy
static func _pickup(parent: Node, position: Vector2, item: PSXItem, key: StringName, presentation := false) -> PSXSidePickup:
	var pickup := PSXSidePickup.new()
	pickup.name = str(item.id).capitalize().replace(" ", "")
	pickup.position = position
	pickup.item = item
	pickup.state_key = key
	pickup.presentation = presentation
	pickup.collision_layer = 0
	pickup.collision_mask = 2
	parent.add_child(pickup, true)
	_shape(pickup, Vector2(14, 18))
	return pickup
static func _marker(parent: Node, name: String, position: Vector2, kind: int) -> PSXSideMarker:
	var marker := PSXSideMarker.new()
	marker.name = name
	marker.position = position
	marker.kind = kind
	marker.collision_layer = 0
	marker.collision_mask = 2
	parent.add_child(marker, true)
	_shape(marker, Vector2(28, 44) if kind != PSXSideMarker.Kind.HAZARD else Vector2(32, 10), Vector2(0, -22) if kind != PSXSideMarker.Kind.HAZARD else Vector2(0, -5))
	return marker
static func _door(parent: Node, position: Vector2, target: StringName, spawn: StringName, item: StringName = &"") -> void:
	var marker := _marker(parent, "Door", position, PSXSideMarker.Kind.DOOR)
	marker.target_id = target
	marker.spawn_id = spawn
	marker.required_item = item
static func _spawn(parent: Node, id: String, position: Vector2) -> void:
	var marker := Marker2D.new()
	marker.name = id.capitalize().replace(" ", "")
	marker.position = position
	marker.set_meta("psx_id", id)
	parent.add_child(marker)
