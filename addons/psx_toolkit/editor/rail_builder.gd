@tool
extends RefCounted
const BASE := "res://addons/psx_toolkit/primers/rail_platformer/"
const ART := "res://addons/psx_toolkit/primers/action_adventure/art/"
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if FileAccess.file_exists(folder + "/world.tres") and not overwrite: return {"error": ERR_ALREADY_EXISTS}
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK: return {"error": error}
	error |= ResourceSaver.save(PSXRailPreset.new(), folder + "/preset.tres")
	error |= ResourceSaver.save(PSXSideControls.create(), folder + "/controls.tres")
	var save := PSXSaveProfile.new()
	save.game_id = "rail_" + folder.sha256_text().left(12)
	save.currency_id = &"sky_coins"
	save.currency_title = "Coins"
	save.menu_title = "SKYBOUND MEMORIES"
	error |= ResourceSaver.save(save, folder + "/save_profile.tres")
	var layout := PSXInventoryLayout.create()
	layout.sections[4].counter_item = &"sky_coins"
	error |= ResourceSaver.save(layout, folder + "/inventory_layout.tres")
	var definitions := _items()
	var items := {}
	for item in definitions:
		error |= ResourceSaver.save(item, folder + "/" + str(item.id) + ".tres")
		items[item.id] = load(folder + "/" + str(item.id) + ".tres")
	var world := PSXStageWorld.new()
	world.title = "Cloudbound Isles"
	world.id = StringName(save.game_id)
	world.start = &"camp"
	world.map_scene = folder + "/world_map.tscn"
	world.save_profile = load(folder + "/save_profile.tres")
	world.rail_preset = load(folder + "/preset.tres")
	for row in [["camp", "Memory camp", Vector3(-10, 0, 7)], ["windway", "Windway Ruins", Vector3(-8, 0, -4)], ["spiral", "Spiral Observatory", Vector3(5, 0, -7)], ["garden", "Hidden Skygarden", Vector3(10, 0, 6)]]:
		var node := PSXStageNode.new()
		node.id = StringName(row[0])
		node.title = row[1]
		node.position_3d = row[2]
		node.save_point = node.id == &"camp"
		if not node.save_point: node.scene_path = folder + "/" + str(node.id) + ".tscn"
		world.nodes.append(node)
	world.node(&"spiral").required_flags.assign([world.flag(&"windway")])
	world.node(&"garden").required_flags.assign([world.flag(&"windway", "secret")])
	for row in [[&"camp", &"windway", []], [&"windway", &"spiral", [world.flag(&"windway")]], [&"windway", &"garden", [world.flag(&"windway", "secret")]]]:
		var route := PSXStageRoute.new()
		route.from = row[0]
		route.to = row[1]
		route.required_flags.assign(row[2])
		world.routes.append(route)
	error |= ResourceSaver.save(world, folder + "/world.tres")
	world = load(folder + "/world.tres")
	error |= SAVE._save(_player(folder, items), folder + "/player.tscn")
	error |= SAVE._save(_map(folder, world, items), world.map_scene)
	for index in 3:
		var node := world.nodes[index + 1]
		error |= SAVE._save(_stage(folder, world, node, items, index), node.scene_path)
	return {"error": error, "entry": world.map_scene, "world": folder + "/world.tres"}
static func _items() -> Array[PSXItem]:
	var result: Array[PSXItem] = []
	for row in [["sky_coins", "Sky Coins", "coin", 2, 0], ["sky_tonic", "Cloud Tonic", "herb", 1, 0], ["sky_blade", "Sky Blade", "sword", 3, 1], ["sky_carbine", "Cloud Carbine", "bow", 3, 1], ["sky_bolt", "Star Bolt", "spark", 3, 3], ["sky_relic", "Skygarden Relic", "key", 0, 0]]:
		var item := PSXItem.new()
		item.id = StringName(row[0])
		item.display_name = row[1]
		item.icon = load(ART + row[2] + ".svg")
		item.category = row[3]
		item.equipment_kind = row[4]
		match item.id:
			&"sky_tonic":
				var action := PSXAdventureHealAction.new()
				action.item_id = item.id
				action.title = item.display_name
				action.healing = 3
				item.behavior = action
				item.description = "L / B: restore 3 HP. Uses the shared item system."
			&"sky_blade", &"sky_carbine":
				var weapon := PSXSideWeapon.new()
				weapon.mode = PSXSideWeapon.Mode.SWORD if item.id == &"sky_blade" else PSXSideWeapon.Mode.GUN
				weapon.reach = 1.7
				weapon.projectile_speed = 17
				weapon.cooldown = 0.28
				weapon.damage = 2
				item.behavior = weapon
				item.description = "Optional weapon: enable Melee or Shooting in preset.tres, then equip. Distances use 3D units."
			&"sky_bolt":
				var action := PSXRailProjectileAction.new()
				action.speed = 15
				action.cooldown_seconds = 0.5
				item.behavior = action
				item.description = "I / Y: cast along the route. Requires Shooting enabled."
			&"sky_relic": item.description = "A keepsake from the hidden island. Saved as a key item."
			_: item.description = "Collectible currency, shared with save-slot summaries."
		result.append(item)
	return result
static func _player(folder: String, items: Dictionary) -> PSXRailPlayer:
	var actor := PSXRailPlayer.new()
	actor.name = "Player"
	actor.set_meta("psx_id", "hero")
	actor.preset = load(folder + "/preset.tres")
	actor.collision_layer = 2
	actor.collision_mask = 1
	actor.floor_snap_length = 0.15
	actor.safe_margin = 0.02
	_shape(actor, Vector3(0.48, 1.2, 0.48), Vector3(0, 0.6, 0))
	actor.visual = Node3D.new()
	actor.visual.name = "Visual"
	actor.add_child(actor.visual)
	_box(actor.visual, "Coat", Vector3(0, 0.64, 0), Vector3(0.5, 0.55, 0.34), Color("72bda7"), false)
	_box(actor.visual, "Head", Vector3(0, 1.07, 0), Vector3(0.42, 0.37, 0.38), Color("f0d0a5"), false)
	_box(actor.visual, "Cap", Vector3(0, 1.28, 0), Vector3(0.55, 0.14, 0.44), Color("618bb4"), false)
	_box(actor.visual, "Scarf", Vector3(0, 0.88, 0.03), Vector3(0.52, 0.1, 0.38), Color("e8b96b"), false)
	for x in [-0.14, 0.14]: _box(actor.visual, "Boot", Vector3(x, 0.17, 0.03), Vector3(0.22, 0.33, 0.38), Color("324b6d"), false)
	for x in [-0.1, 0.1]: _box(actor.visual, "Eye", Vector3(x, 1.1, 0.197), Vector3(0.055, 0.065, 0.02), Color("172838"), false)
	actor.input_source = PSXSideInput.new()
	actor.input_source.profile = load(folder + "/controls.tres")
	actor.movement = PSXRailMotor.new()
	actor.combat = PSXRailCombat.new()
	actor.health = PSXAdventureHealth.new()
	actor.inventory = PSXAdventureInventory.new()
	actor.inventory.layout = load(folder + "/inventory_layout.tres")
	actor.inventory.starter_grant_key = StringName("rail_starter:" + folder.sha256_text().left(12))
	actor.inventory.starting_items.assign([items.sky_coins, items.sky_tonic, items.sky_blade, items.sky_carbine, items.sky_bolt])
	actor.inventory.starting_quantities.assign([1, 2, 1, 1, 1])
	actor.equipment = PSXAdventureEquipment.new()
	for row in [["InputSource", actor.input_source], ["Movement", actor.movement], ["Combat", actor.combat], ["Health", actor.health], ["Inventory", actor.inventory], ["Equipment", actor.equipment]]:
		row[1].name = row[0]
		actor.add_child(row[1])
	return actor
static func _base(world: PSXStageWorld, title: String) -> Node3D:
	var room := Node3D.new()
	room.set_script(load(BASE + "room.gd"))
	room.name = title.replace(" ", "")
	room.title = title
	room.world = world
	var environment := WorldEnvironment.new()
	environment.name = "Environment"
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("688caa")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("c4d4e2")
	environment.environment.ambient_light_energy = 0.35
	room.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_color = Color("ffedce")
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	room.add_child(sun)
	return room
static func _map(folder: String, world: PSXStageWorld, items: Dictionary) -> Node3D:
	var room := _base(world, world.title)
	room.map_mode = true
	_box(room, "Island", Vector3(0, -1, 0), Vector3(30, 2, 26), Color("5e8e7b"))
	_box(room, "RockBase", Vector3(0, -3, 0), Vector3(27, 3, 23), Color("596c81"), false)
	for x in [-15, 15]: _box(room, "Edge", Vector3(x, 0.45, 0), Vector3(0.6, 0.9, 26), Color("99a794"))
	for z in [-13, 13]: _box(room, "Edge", Vector3(0, 0.45, z), Vector3(30, 0.9, 0.6), Color("99a794"))
	for position in [Vector3(-3, 0, -5), Vector3(1, 0, 2), Vector3(8, 0, -1), Vector3(-5, 0, 6), Vector3(11, 0, -8)]:
		_box(room, "TreeTrunk", position + Vector3.UP * 0.8, Vector3(0.65, 1.6, 0.65), Color("8d7b65"))
		_cone(room, position + Vector3.UP * 2.2, 1.4, 2.2, Color("537e70"))
	for entry in world.nodes:
		var marker := _marker(room, entry.position_3d, PSXRailMarker.Kind.CAMP if entry.save_point else PSXRailMarker.Kind.ENTRANCE, entry.title)
		marker.name = str(entry.id).capitalize() + "Entrance"
		marker.node_id = entry.id
		_box(room, "Plaza", entry.position_3d + Vector3(0, -0.01, 0), Vector3(3.4, 0.04, 3.4), Color("b6b69a"), false)
	var actor: PSXRailPlayer = (load(folder + "/player.tscn") as PackedScene).instantiate()
	actor.map_mode = true
	actor.position = world.node(world.start).position_3d + Vector3(0, 0.06, 2.4)
	room.add_child(actor)
	_spawn(room, "entry", actor.position)
	var camera := PSXRailCamera.new()
	camera.name = "CameraRig"
	camera.preset = world.rail_preset
	camera.target = actor
	camera.map_mode = true
	camera.set_meta("psx_id", "room_camera")
	camera.position = Vector3(0, 22, 18)
	camera.rotation_degrees.x = -50
	room.add_child(camera)
	for position in [Vector3(-6, 0.6, 3), Vector3(7, 0.6, 5), Vector3(4, 0.6, -4)]:
		_pickup(room, position, items.sky_coins, world.flag(&"camp", "coin_" + str(position.x)))
	return room
static func _stage(folder: String, world: PSXStageWorld, entry: PSXStageNode, items: Dictionary, index: int) -> Node3D:
	var room := _base(world, entry.title)
	room.stage_id = entry.id
	var rail := PSXGameplayRail3D.new()
	rail.name = "MovementRail"
	var points: Array[Vector3] = [Vector3.ZERO, Vector3(10, 0, 0), Vector3(18, 0, -3), Vector3(24, 0, -11), Vector3(34, 0, -13)]
	if index == 1: points.assign([Vector3.ZERO, Vector3(9, 0, 0), Vector3(16, 0, 7), Vector3(15, 0, 16), Vector3(5, 0, 23), Vector3(-5, 0, 21)])
	if index == 2: points.assign([Vector3.ZERO, Vector3(7, 0, 0), Vector3(14, 0, -5), Vector3(22, 0, -4)])
	rail.curve = _curve(points)
	room.add_child(rail)
	var camera_rail := Path3D.new()
	camera_rail.name = "CameraRail"
	var camera_points: Array[Vector3] = []
	for sample in 13:
		var distance := rail.length() * sample / 12.0
		camera_points.append(_point(rail, distance) + _tangent(rail, distance).cross(Vector3.UP) * 10.0 + Vector3.UP * 4.5)
	camera_rail.curve = _curve(camera_points)
	room.add_child(camera_rail)
	var ground := Node3D.new()
	ground.name = "Platforms"
	room.add_child(ground)
	var distance := 0.0
	while distance < rail.length():
		var next := minf(distance + 0.65, rail.length())
		var middle := (distance + next) * 0.5
		if not (index != 2 and ((middle > 9 and middle < 11.5) or (middle > 26 and middle < 28))):
			var start := _point(rail, distance)
			var finish := _point(rail, next)
			var solid := _box(ground, "PathTile", (start + finish) * 0.5 + Vector3.DOWN * 0.45, Vector3(start.distance_to(finish) + 0.06, 0.9, 2.7), Color("82a997") if index != 1 else Color("8897b0"))
			var tangent := (finish - start).normalized()
			solid.rotation.y = atan2(-tangent.z, tangent.x)
		distance = next
	for support in range(0, int(rail.length()), 5):
		_box(ground, "Pillar", _point(rail, support) + Vector3.DOWN * 2.2, Vector3(1.4, 3.6, 1.4), Color("6a7d8e"), false)
		_cone(room, _point(rail, support) + Vector3(0, -6, -6), 3.5, 5.5, Color("6d91a6"))
	_spawn(room, "entry", _point(rail, 1.2) + Vector3.UP * 0.06)
	var actor: PSXRailPlayer = (load(folder + "/player.tscn") as PackedScene).instantiate()
	actor.position = _point(rail, 1.2) + Vector3.UP * 0.06
	actor.rail = rail
	room.add_child(actor)
	var camera := PSXRailCamera.new()
	camera.name = "CameraRig"
	camera.target = actor
	camera.movement_rail = rail
	camera.camera_rail = camera_rail
	camera.set_meta("psx_id", "room_camera")
	camera.preset = world.rail_preset
	room.add_child(camera)
	_marker(room, _point(rail, 14), PSXRailMarker.Kind.CHECKPOINT, "Checkpoint")
	_marker(room, _point(rail, 15.5), PSXRailMarker.Kind.SAVE, "Memory crystal")
	_marker(room, _point(rail, rail.length() - 1.1), PSXRailMarker.Kind.GOAL, "Stage clear")
	if index == 0:
		var platform := _box(ground, "SecretLedge", _point(rail, 21) + Vector3.UP * 0.55, Vector3(2.8, 1.1, 2.7), Color("aaa486"))
		var tangent := _tangent(rail, 21)
		platform.rotation.y = atan2(-tangent.z, tangent.x)
		_marker(room, _point(rail, 21) + Vector3.UP * 1.1, PSXRailMarker.Kind.SECRET, "Secret trail to the Skygarden")
	for at in [5.0, 7.0, 12.5, 18.0, rail.length() - 3]:
		_pickup(room, _point(rail, at) + Vector3.UP * 0.65, items.sky_coins, world.flag(entry.id, "coin_" + str(at)))
	for at in [4.0, minf(32.0, rail.length() - 5)]:
		var enemy := PSXRailEnemy.new()
		enemy.name = "Walker"
		enemy.rail = rail
		enemy.start_distance = at
		enemy.position = _point(rail, at) + Vector3.UP * 0.02
		enemy.collision_layer = 4
		enemy.collision_mask = 1
		enemy.safe_margin = 0.02
		enemy.defeated_flag = world.flag(entry.id, "enemy_" + str(at))
		room.add_child(enemy, true)
		_shape(enemy, Vector3(0.8, 0.8, 0.7), Vector3.UP * 0.4)
		_box(enemy, "Body", Vector3.UP * 0.4, Vector3(0.8, 0.8, 0.7), Color("cc8d78"), false)
		_box(enemy, "Face", Vector3(0, 0.58, 0.36), Vector3(0.5, 0.15, 0.02), Color("f0d0a5"), false)
	if index == 2: _pickup(room, _point(rail, 16) + Vector3.UP * 0.7, items.sky_relic, world.flag(entry.id, "relic"), true)
	return room
static func _curve(points: Array[Vector3]) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 0.08
	for index in points.size():
		var tangent := (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]) / 6.0
		curve.add_point(points[index], -tangent if index > 0 else Vector3.ZERO, tangent if index < points.size() - 1 else Vector3.ZERO)
	return curve
static func _point(rail: PSXGameplayRail3D, at: float) -> Vector3: return rail.curve.sample_baked(clampf(at, 0, rail.length()), true)
static func _tangent(rail: PSXGameplayRail3D, at: float) -> Vector3: return (_point(rail, at + 0.08) - _point(rail, at - 0.08)).normalized()
static func _spawn(room: Node3D, id: String, position: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = id.capitalize()
	marker.position = position
	marker.set_meta("psx_id", id)
	room.add_child(marker)
static func _shape(parent: Node3D, size: Vector3, offset := Vector3.ZERO) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = offset
	parent.add_child(collision)
static func _box(parent: Node3D, title: String, position: Vector3, size: Vector3, tint: Color, solid := true) -> Node3D:
	var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
	body.name = title
	body.position = position
	parent.add_child(body, true)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	visual.material_override = _material(tint)
	body.add_child(visual)
	if solid: _shape(body, size)
	return body
static func _material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1
	return material
static func _cone(parent: Node3D, position: Vector3, radius: float, height: float, tint: Color) -> void:
	var visual := MeshInstance3D.new()
	visual.position = position
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	visual.mesh = mesh
	visual.material_override = _material(tint)
	parent.add_child(visual)
static func _marker(parent: Node3D, position: Vector3, kind: int, caption: String) -> PSXRailMarker:
	var marker := PSXRailMarker.new()
	marker.name = caption.replace(" ", "")
	marker.position = position
	marker.kind = kind
	marker.caption = caption
	marker.collision_layer = 0
	marker.collision_mask = 2
	parent.add_child(marker, true)
	_shape(marker, Vector3(2.2, 2.0, 2.2), Vector3.UP)
	var color := Color("9be1d0") if kind in [PSXRailMarker.Kind.CAMP, PSXRailMarker.Kind.SAVE] else Color("dfc68f")
	if kind in [PSXRailMarker.Kind.ENTRANCE, PSXRailMarker.Kind.GOAL, PSXRailMarker.Kind.SECRET]:
		_box(marker, "LeftPost", Vector3(-0.95, 1.1, 0), Vector3(0.22, 2.2, 0.3), color, false)
		_box(marker, "RightPost", Vector3(0.95, 1.1, 0), Vector3(0.22, 2.2, 0.3), color, false)
		_box(marker, "Lintel", Vector3(0, 2.2, 0), Vector3(2.2, 0.3, 0.4), color, false)
	else:
		var crystal := _box(marker, "Crystal", Vector3.UP * 1.1, Vector3(0.55, 0.8, 0.55), color, false)
		crystal.rotation_degrees = Vector3(15, 45, 20)
		_box(marker, "Pedestal", Vector3.UP * 0.2, Vector3(0.8, 0.4, 0.8), Color("849aa4"), false)
	var label := Label3D.new()
	label.name = "Caption"
	label.text = caption if kind in [PSXRailMarker.Kind.ENTRANCE, PSXRailMarker.Kind.CAMP] else ("Secret exit" if kind == PSXRailMarker.Kind.SECRET else ("Save" if kind == PSXRailMarker.Kind.SAVE else ("Exit" if kind == PSXRailMarker.Kind.GOAL else "")))
	label.position.y = 2.7
	label.font_size = 32
	label.pixel_size = 0.035 if kind in [PSXRailMarker.Kind.ENTRANCE, PSXRailMarker.Kind.CAMP] else 0.018
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(label)
	return marker
static func _pickup(parent: Node3D, position: Vector3, item: PSXItem, key: StringName, presentation := false) -> void:
	var pickup := PSXRailPickup.new()
	pickup.name = "Relic" if presentation else "Coin"
	pickup.position = position
	pickup.item = item
	pickup.state_key = key
	pickup.presentation = presentation
	pickup.collision_layer = 0
	pickup.collision_mask = 2
	parent.add_child(pickup, true)
	_shape(pickup, Vector3(0.6, 0.8, 0.6))
	var coin := _box(pickup, "Visual", Vector3.ZERO, Vector3(0.3, 0.45, 0.15), Color("f0ce7f"), false)
	coin.rotation_degrees.y = 25
