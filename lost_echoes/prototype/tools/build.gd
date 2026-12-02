extends SceneTree
## Deterministic art/scene build. Does not overwrite the earlier Lost Echoes starter.
const ROOT := "res://lost_echoes/prototype/"
const SCRIPTS := ROOT + "scripts/"
var rng := RandomNumberGenerator.new()
var materials: Array[StandardMaterial3D] = []
var earth: StandardMaterial3D
var bark: StandardMaterial3D
var foliage: Array[StandardMaterial3D] = []
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	if "--art" in OS.get_cmdline_user_args():
		_art(); quit(); return
	rng.seed = 43890
	_materials()
	var profile := _resources()
	var scene := _courtyard(profile)
	_owners(scene, scene)
	var packed := PackedScene.new()
	var err := packed.pack(scene)
	if err == OK: err = ResourceSaver.save(packed, ROOT + "courtyard.tscn")
	print("Lost Echoes courtyard build: ", error_string(err))
	scene.free(); quit(0 if err == OK else 1)
func _art() -> void:
	var source := Image.load_from_file(ROOT + "art/source/materials.png")
	var side := source.get_width() / 2
	for i in 4:
		var tile := source.get_region(Rect2i((i % 2) * side, (i / 2) * side, side, side))
		tile.resize(128, 128, Image.INTERPOLATE_NEAREST)
		tile.save_png(ROOT + "art/" + ["paving", "wall", "bark", "earth"][i] + ".png")
	for i in 8:
		var tile := source.get_region(Rect2i((i % 4) * side / 4 + 3, (i / 4) * side / 4 + 3, side / 4 - 6, side / 4 - 6))
		tile.resize(32, 32, Image.INTERPOLATE_NEAREST); tile.save_png(ROOT + "art/stone%d.png" % i)
	var leaves := Image.load_from_file(ROOT + "art/source/foliage.png")
	var leaf_side := leaves.get_width() / 2
	for i in 4:
		var tile := leaves.get_region(Rect2i((i % 2) * leaf_side, (i / 2) * leaf_side, leaf_side, leaf_side))
		tile.resize(128, 128, Image.INTERPOLATE_NEAREST); tile.save_png(ROOT + "art/leaves%d.png" % i)
	var hero := Image.load_from_file(ROOT + "art/source/hero.png")
	hero.resize(256, 256, Image.INTERPOLATE_NEAREST); hero.save_png(ROOT + "art/hero.png")
	var attack := Image.load_from_file(ROOT + "art/source/hero-attack.png")
	attack.resize(256, 256, Image.INTERPOLATE_NEAREST); attack.save_png(ROOT + "art/hero-attack.png")
	var dash_error := preload("res://lost_echoes/prototype/tools/prepare_dash.gd").bake()
	assert(dash_error == OK)
	var jump_error := preload("res://lost_echoes/prototype/tools/prepare_jump.gd").bake()
	assert(jump_error == OK)
	print("Lost Echoes art: 64px sprite cells, 32-128px materials, 128px foliage.")
func _mat(texture: String, color := Color.WHITE) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(ROOT + "art/" + texture + ".png")
	mat.albedo_color = color; mat.roughness = 1.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return mat
func _materials() -> void:
	for i in 8: materials.append(_mat("stone%d" % i, Color("dce3dc").lightened(float(i % 3) * 0.035)))
	earth = _mat("earth", Color("80935b")); earth.uv1_scale = Vector3(12, 12, 12); bark = _mat("bark", Color("a0a285"))
	for i in 4:
		var mat := _mat("leaves%d" % i)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; mat.alpha_scissor_threshold = 0.45
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("d0e2ce"); foliage.append(mat)
func _save(resource: Resource, file: String) -> Resource:
	var err := ResourceSaver.save(resource, ROOT + file)
	assert(err == OK, file)
	return load(ROOT + file)
func _resources() -> PSXAction3DProfile:
	var sword := PSXItem.new(); sword.id = &"le_sword"; sword.display_name = "Wayfarer's sword"; sword.category = PSXItem.Category.EQUIPMENT; sword.equipment_kind = PSXItem.EquipmentKind.WEAPON
	sword.description = "A familiar weight. Cut back the thornbound memories."; sword.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/sword.svg")
	var blade := PSXAdventureWeapon.new(); blade.damage = 1; blade.reach = 1.85; blade.charged_reach = 2.4; sword.behavior = blade
	sword = _save(sword, "items/wayfarer_sword.tres")
	var herb := PSXItem.new(); herb.id = &"le_moonleaf"; herb.display_name = "Moonleaf"; herb.category = PSXItem.Category.CONSUMABLE; herb.description = "Restores four life. A little green against the dark."; herb.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/herb.svg")
	var heal := PSXAdventureHealAction.new(); heal.item_id = herb.id; heal.healing = 4; heal.title = herb.display_name; herb.behavior = heal
	herb = _save(herb, "items/moonleaf.tres")
	var echo := PSXItem.new(); echo.id = &"le_echo_sight"; echo.display_name = "Echo Sight"; echo.category = PSXItem.Category.EQUIPMENT; echo.equipment_kind = PSXItem.EquipmentKind.ABILITY
	echo.description = "Find what the world remembers. A promise in the past can open a path in the present."; echo.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/spark.svg")
	echo.behavior = load(SCRIPTS + "echo_ability.gd").new(); echo.behavior.item_id = echo.id; echo.behavior.title = echo.display_name
	_save(echo, "items/echo_sight.tres")
	var controls: PSXSideControls = load("res://addons/psx_toolkit/primers/survival_horror/controls.gd").create()
	for binding in controls.bindings:
		if binding.action == &"sh_fire": binding.axis = JOY_AXIS_INVALID; binding.button = JOY_BUTTON_X; binding.title = "Sword / context interaction"
		if binding.action == &"sh_interact": binding.button = JOY_BUTTON_INVALID
		if binding.action == &"sh_view": binding.key = KEY_NONE; binding.button = JOY_BUTTON_INVALID; binding.title = "Unused camera mode"
	for row in [["sh_jump", "Jump", KEY_SPACE, JOY_BUTTON_A], ["sh_pause", "Pause", KEY_ESCAPE, JOY_BUTTON_START], ["le_echo", "Use equipped ability", KEY_I, JOY_BUTTON_Y], ["le_previous", "Previous ability", KEY_U, JOY_BUTTON_LEFT_SHOULDER], ["le_next", "Next ability", KEY_O, JOY_BUTTON_RIGHT_SHOULDER], ["le_photo", "Hide HUD / photo", KEY_F2, JOY_BUTTON_INVALID]]:
		var binding := PSXAdventureBinding.new(); binding.action = row[0]; binding.title = row[1]; binding.key = row[2]; binding.button = row[3]; controls.bindings.append(binding)
	for index in range(controls.bindings.size() - 1, -1, -1):
		if controls.bindings[index].action in [&"sh_aim", &"sh_view", &"sh_look_left", &"sh_look_right", &"sh_look_up", &"sh_look_down"]: controls.bindings.remove_at(index)
	controls = _save(controls, "content/controls.tres")
	var save := PSXSaveProfile.new(); save.game_id = "lost_echoes_courtyard_v1"; save.menu_title = "REMEMBER THIS MOMENT"; save.currency_title = "Relics"; save.currency_id = &"le_relics"
	save = _save(save, "content/save_profile.tres")
	var layout := PSXInventoryLayout.create(PSXInventoryLayout.Preset.CATEGORIZED); layout.title = "LOST ECHOES / SATCHEL"
	for section in layout.sections:
		if section.title == "COINS": section.title = "RELICS"; section.counter_item = &"le_relics"
	layout = _save(layout, "content/inventory_layout.tres")
	var settings := PSXPlayerSettings.new(); settings.genre = "action_3d"; settings.maximum_health = 12; settings.starting_health = 12; settings.walk_speed = 2.8; settings.run_speed = 8.8; settings.jump_height = 0.75; settings.gravity = 18; settings.inventory_capacity = 24
	settings.starting_items.assign([sword, herb]); settings.starting_quantities.assign([1, 3]); settings = _save(settings, "player_settings.tres")
	var transition := PSXTransition.new(); transition.duration = 0.65; transition = _save(transition, "content/transition.tres")
	var profile := PSXAction3DProfile.new(); profile.maximum_health = 12; profile.walk_speed = 2.8; profile.run_multiplier = settings.run_speed / settings.walk_speed; profile.gravity = 18; profile.jump_speed = 5.2; profile.inventory_capacity = 24; profile.stack_limits = {"le_moonleaf": 9}
	profile.controls = controls; profile.save_profile = save; profile.inventory_layout = layout; profile.transition = transition; profile.starting_items = settings.starting_items; profile.starting_quantities = settings.starting_quantities; profile.entry_scene = ROOT + "courtyard.tscn"
	profile = _save(profile, "content/action_profile.tres")
	var game := PSXGameDefinition.new(); game.title = "Lost Echoes"; game.genre = "action_3d"; game.folder = ROOT.trim_suffix("/"); game.content_folder = ROOT + "content"; game.entry_scene = profile.entry_scene; game.player_settings = settings; game.options = {"inventory": true, "examples": false}
	_save(game, "game.tres")
	return profile
func _box(parent: Node, name: String, at: Vector3, size: Vector3, material: Material, collision := false) -> Node3D:
	var node: Node3D = StaticBody3D.new() if collision else Node3D.new()
	node.name = name; node.position = at; parent.add_child(node)
	var mesh := MeshInstance3D.new(); var shape := BoxMesh.new(); shape.size = size; mesh.mesh = shape; mesh.material_override = material; node.add_child(mesh)
	if collision: _shape(node, size)
	return node
func _shape(parent: Node3D, size: Vector3, at := Vector3.ZERO) -> void:
	var collider := CollisionShape3D.new(); collider.name = "Shape"; var shape := BoxShape3D.new(); shape.size = size; collider.shape = shape; collider.position = at; parent.add_child(collider)
func _stone(parent: Node, name: String, at: Vector3, size: Vector3, collision := false) -> Node3D:
	return _box(parent, name, at, size, materials[rng.randi_range(0, 7)], collision)
func _card(parent: Node, at: Vector3, size: Vector2, index: int, rotation := Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new(); mesh.name = "Foliage"; var quad := QuadMesh.new(); quad.size = size; mesh.mesh = quad; mesh.material_override = foliage[index]; mesh.position = at; mesh.rotation_degrees = rotation; mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mesh); return mesh
func _branch(parent: Node, from: Vector3, to: Vector3, radius: float) -> void:
	var mesh := MeshInstance3D.new(); var cylinder := CylinderMesh.new(); cylinder.top_radius = radius * 0.58; cylinder.bottom_radius = radius; cylinder.height = from.distance_to(to); cylinder.radial_segments = 5; cylinder.rings = 1; mesh.mesh = cylinder; mesh.material_override = bark; parent.add_child(mesh)
	mesh.position = (from + to) * 0.5
	var up := (to - from).normalized(); var right := up.cross(Vector3.FORWARD).normalized(); mesh.basis = Basis(right, up, right.cross(up)).orthonormalized()
func _tree(parent: Node, at: Vector3, height: float, width: float) -> void:
	var tree := Node3D.new(); tree.name = "AncientOak"; tree.position = at; parent.add_child(tree)
	_branch(tree, Vector3.ZERO, Vector3(0.2, height, 0), 0.4)
	for i in 5:
		var angle := float(i) * TAU / 5.0
		var end := Vector3(cos(angle) * width * 0.38, height - 0.5 + rng.randf_range(-0.4, 0.7), sin(angle) * width * 0.35)
		_branch(tree, Vector3(0.1, height * 0.6, 0), end, 0.14)
		_card(tree, end, Vector2(width * 0.82, width * 0.65), i % 2, Vector3(-24, 27, rng.randf_range(-18, 18)))
	var trunk := StaticBody3D.new(); tree.add_child(trunk); _shape(trunk, Vector3(0.7, 2.5, 0.7), Vector3.UP * 1.25)
func _pillar(parent: Node, at: Vector3, height: float, broken := false) -> void:
	var column := Node3D.new(); column.name = "BrokenPillar" if broken else "Pillar"; column.position = at; parent.add_child(column)
	_stone(column, "Foot", Vector3(0, 0.16, 0), Vector3(1.2, 0.32, 1.2), true)
	var segments := int(height / 0.55)
	for i in segments:
		var stone := _stone(column, "Shaft", Vector3(rng.randf_range(-0.025, 0.025), 0.55 + i * 0.55, 0), Vector3(0.91, 0.53, 0.93), true)
		stone.rotation.y = rng.randf_range(-0.015, 0.015)
	_stone(column, "Capital", Vector3(0, 0.4 + segments * 0.55, 0), Vector3(1.2, 0.3, 1.2), true)
	if broken:
		for x in [-0.32, 0.25]: _stone(column, "ChippedCrown", Vector3(x, 0.62 + segments * 0.55, 0.05), Vector3(0.42, 0.22 + rng.randf() * 0.14, 0.85))
	_card(column, Vector3(0.2, height * 0.45, 0.49), Vector2(0.8, height * 0.8), 2)
func _courtyard(profile: PSXAction3DProfile) -> Node3D:
	var room := Node3D.new(); room.name = "RememberingCourt"; room.set_script(load(SCRIPTS + "room.gd")); room.horror_profile = profile; room.echo_item = load(ROOT + "items/echo_sight.tres")
	var world := WorldEnvironment.new(); world.name = "WorldEnvironment"; world.environment = Environment.new(); world.environment.background_mode = Environment.BG_COLOR; world.environment.background_color = Color("313f35"); world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; world.environment.ambient_light_color = Color("9eaeaf"); world.environment.ambient_light_energy = 0.57; world.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR; room.add_child(world)
	var sun := DirectionalLight3D.new(); sun.name = "LateMorningSun"; sun.rotation_degrees = Vector3(-54, -38, 0); sun.light_color = Color("fff8e9"); sun.light_energy = 1.15; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 55; sun.shadow_bias = 0.03; room.add_child(sun)
	var geometry := Node3D.new(); geometry.name = "CourtyardGeometry"; room.add_child(geometry)
	_box(geometry, "ForestFloor", Vector3(0, -0.25, 0), Vector3(34, 0.4, 30), earth, true)
	# Individually placed stones provide actual relief and irregular joints.
	for x in range(-5, 6):
		for z in range(-5, 8):
			if (abs(x) > 3 and rng.randf() < 0.3) or (z > 5 and rng.randf() < 0.18): continue
			var paver := _stone(geometry, "Paving", Vector3(x * 1.05 + rng.randf_range(-0.04, 0.04), -0.015, z * 0.99), Vector3(rng.randf_range(0.94, 1.01), 0.13, rng.randf_range(0.89, 0.96)))
			paver.rotation.y = rng.randf_range(-0.035, 0.035)
	# Main sanctuary wall. Doorway is a real opening with depth.
	for row in 13:
		for col in 13:
			var x := (col - 6) * 1.04
			var y := 0.32 + row * 0.61
			if absf(x) < 1.45 and y > 1.4 and y < 5.2: continue
			_stone(geometry, "SanctuaryAshlar", Vector3(x, y, -7.1 + rng.randf_range(-0.045, 0.045)), Vector3(1.015, 0.59, 1.35), true)
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color("101d1a"); dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_box(geometry, "SanctuaryDarkness", Vector3(0, 3.05, -9.1), Vector3(2.95, 3.45, 0.1), dark, true)
	_stone(geometry, "InnerFloor", Vector3(0, 0.78, -7.3), Vector3(3.0, 1.56, 2.6), true)
	for x in [-1.66, 1.66]:
		for row in 7: _stone(geometry, "DoorJamb", Vector3(x, 1.65 + row * 0.53, -6.27), Vector3(0.48, 0.51, 0.65), true)
	_stone(geometry, "DoorLintel", Vector3(0, 5.35, -6.3), Vector3(3.85, 0.55, 0.75), true)
	for x in [-5.3, -3.45, 3.45, 5.3]: _pillar(geometry, Vector3(x, 0, -6.1), 6.4)
	# An understated carved emblem over the entrance.
	_stone(geometry, "EmblemPlaque", Vector3(0, 6.55, -6.27), Vector3(1.4, 1.6, 0.35))
	var emblem := _stone(geometry, "EchoDiamond", Vector3(0, 6.55, -5.99), Vector3(0.62, 0.62, 0.13)); emblem.rotation.z = PI / 4
	# Five broad shallow steps plus smooth invisible walking ramp.
	for step in 5:
		for x in 8:
			_stone(geometry, "StairTread", Vector3((x - 3.5) * 0.78, 0.16 + step * 0.3, -2.0 - step * 0.71), Vector3(0.76, 0.32, 0.73))
	var ramp := StaticBody3D.new(); ramp.name = "StairWalkingRamp"; geometry.add_child(ramp)
	var shape := CollisionShape3D.new(); var wedge := ConvexPolygonShape3D.new(); wedge.points = PackedVector3Array([Vector3(-3.2, -0.08, -1.6), Vector3(3.2, -0.08, -1.6), Vector3(-3.2, -0.08, -6.5), Vector3(3.2, -0.08, -6.5), Vector3(-3.2, 1.61, -5.5), Vector3(3.2, 1.61, -5.5), Vector3(-3.2, 1.61, -6.5), Vector3(3.2, 1.61, -6.5)]); shape.shape = wedge; ramp.add_child(shape)
	_stone(geometry, "Landing", Vector3(0, 0.77, -5.8), Vector3(6.4, 1.54, 1.1))
	for side in [-1, 1]:
		for step in 5:
			_stone(geometry, "StairButtress", Vector3(side * 3.55, 0.3 + step * 0.31, -2.0 - step * 0.73), Vector3(0.8, 0.65, 0.8), true)
	_pillar(geometry, Vector3(-4.15, 0, -0.1), 3.4, true)
	_pillar(geometry, Vector3(-4.6, 0, 5.6), 1.5, true)
	_pillar(geometry, Vector3(5.4, 0, 3.6), 1.1, true)
	# Frame the shot with foliage instead of placing it over the player or door.
	for data in [[Vector3(-7.0, 0, 0), 5.5, 5.0], [Vector3(-7.2, 0, -5.5), 7.4, 5.8], [Vector3(7.3, 0, -5.0), 6.1, 5.3], [Vector3(8.0, 0, 4.8), 3.3, 4.0], [Vector3(-7.8, 0, 7), 2.5, 4.3]]: _tree(geometry, data[0], data[1], data[2])
	for i in 55:
		var x := rng.randf_range(-7.5, 7.5); var z := rng.randf_range(-5.0, 8.0)
		if absf(x) < 3.2 and z < 3.5: continue
		_card(geometry, Vector3(x, rng.randf_range(0.16, 0.3), z), Vector2(rng.randf_range(0.7, 1.5), 0.7), 3, Vector3(-15, 27, 0))
	for x in [-5.3, -2.7, 2.9, 5.6]: _card(geometry, Vector3(x, 5.1, -5.62), Vector2(2.0, 4.2), 2)
	for i in 17:
		var x := rng.randf_range(-6.5, 6.5); var z := rng.randf_range(-0.5, 6.8)
		if absf(x) < 3.5: continue
		var rubble := _stone(geometry, "FallenMasonry", Vector3(x, 0.16, z), Vector3(0.5, 0.4, 0.65), true); rubble.rotation.y = rng.randf_range(-1.0, 1.0)
	# Invisible perimeter keeps the visual test contained.
	for x in [-8.3, 8.3]:
		var edge := StaticBody3D.new(); geometry.add_child(edge); edge.position = Vector3(x, 2, 0); _shape(edge, Vector3(0.2, 4, 24))
	var edge := StaticBody3D.new(); geometry.add_child(edge); edge.position = Vector3(0, 2, 8.3); _shape(edge, Vector3(17, 4, 0.2))
	var camera := Camera3D.new(); camera.name = "CourtyardCamera"; camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 11.6; camera.near = 0.1; camera.far = 80
	camera.position = Vector3(0, 16.4, 18.5); camera.rotation = Basis.looking_at(Vector3(0, 3.0, -1.1) - camera.position).get_euler(); camera.current = true; camera.set_meta("psx_id", "room_camera"); room.add_child(camera)
	var cameras: PSXAction3DCamera = load(SCRIPTS + "camera.gd").new(); cameras.name = "Cameras"; cameras.fallback = camera; cameras.shoulder = camera; room.add_child(cameras)
	var manager := PSXPlayerManager.new(); manager.name = "PlayerManager"; manager.settings = load(ROOT + "player_settings.tres"); room.add_child(manager)
	var hero := _hero(profile); hero.position = Vector3(-0.5, 0.16, 1.3); room.add_child(hero)
	var entry := Marker3D.new(); entry.name = "Entry"; entry.position = hero.position; entry.set_meta("psx_id", "entry"); room.add_child(entry)
	_interactions(room)
	return room
func _hero(profile: PSXAction3DProfile) -> Node3D:
	var hero: PSXAction3DPlayer = load(SCRIPTS + "hero.gd").new(); hero.name = "Player"; hero.profile = profile; hero.collision_layer = 2; hero.collision_mask = 1; hero.floor_snap_length = 0.35; hero.floor_max_angle = deg_to_rad(48); hero.set_meta("psx_id", "hero")
	var shape := CollisionShape3D.new(); var capsule := CapsuleShape3D.new(); capsule.radius = 0.24; capsule.height = 1.25; shape.shape = capsule; shape.position.y = 0.63; hero.add_child(shape)
	hero.health = PSXAdventureHealth.new(); hero.inventory = PSXHorrorInventory.new(); hero.inventory.profile = profile; hero.inventory.layout = profile.inventory_layout; hero.inventory.starting_items = profile.starting_items; hero.inventory.starting_quantities = profile.starting_quantities; hero.inventory.starter_grant_key = &"le_courtyard:starter"
	hero.equipment = PSXAdventureEquipment.new(); hero.input_source = PSXSideInput.new(); hero.input_source.profile = profile.controls; hero.combat = load(SCRIPTS + "sword.gd").new()
	for row in [["Health", hero.health], ["Inventory", hero.inventory], ["Equipment", hero.equipment], ["InputSource", hero.input_source], ["Combat", hero.combat]]: row[1].name = row[0]; hero.add_child(row[1])
	hero.visual = Node3D.new(); hero.visual.name = "Visual"; hero.add_child(hero.visual)
	var sprite := Sprite3D.new(); sprite.name = "Sprite"; sprite.texture = load(ROOT + "art/hero.png"); sprite.hframes = 4; sprite.vframes = 4; sprite.pixel_size = 0.038; sprite.offset = Vector2(0, 30); sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED; sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; sprite.shaded = false; sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; sprite.alpha_scissor_threshold = 0.5; hero.visual.add_child(sprite)
	var shadow := MeshInstance3D.new(); var disk := CylinderMesh.new(); disk.top_radius = 0.38; disk.bottom_radius = 0.38; disk.height = 0.005; disk.radial_segments = 12; shadow.mesh = disk; shadow.position.y = 0.015
	var ink := StandardMaterial3D.new(); ink.albedo_color = Color(0.05, 0.09, 0.06, 0.42); ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; shadow.material_override = ink; hero.add_child(shadow)
	return hero
func _interactions(room: Node3D) -> void:
	var echo: PSXHorrorInteraction = load(SCRIPTS + "echo.gd").new(); echo.name = "Memory"; echo.position = Vector3(-2.7, 0, 0.8); echo.caption = "Listen to the echo"; echo.show_world_label = false; room.add_child(echo)
	var memory := Sprite3D.new(); memory.name = "EchoMemory"; memory.position = Vector3(-2.7, 0.18, 0.8); memory.texture = load(ROOT + "art/hero.png"); memory.hframes = 4; memory.vframes = 4; memory.frame = 8; memory.offset.y = 30; memory.pixel_size = 0.031; memory.billboard = BaseMaterial3D.BILLBOARD_ENABLED; memory.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; memory.modulate = Color(0.45, 1.0, 0.87, 0.35); room.add_child(memory)
	var glow := StandardMaterial3D.new(); glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow.albedo_color = Color(0.38, 0.83, 0.72, 0.32); glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var seal_material := glow.duplicate() as StandardMaterial3D; seal_material.albedo_color = Color(0.06, 0.12, 0.1, 0.16)
	var seal := _box(room, "Seal", Vector3(0, 3.0, -6.0), Vector3(2.75, 2.9, 0.15), seal_material, true); seal.name = "Seal"
	var restored := _stone(room, "RestoredLintel", Vector3(0, 5.0, -5.95), Vector3(2.8, 0.12, 0.2)); restored.name = "RestoredLintel"; restored.visible = false
	var save := PSXHorrorInteraction.new(); save.name = "MemoryShrine"; save.position = Vector3(3.8, 0, 3.6); save.kind = PSXHorrorInteraction.Kind.SAVE; save.caption = "Save at the memory stone"; save.chapter = "Chapter 1: A promise in stone"; save.show_world_label = false; room.add_child(save)
	_stone(save, "Pedestal", Vector3(0, 0.35, 0), Vector3(0.85, 0.7, 0.8), true)
	var crystal := _box(save, "MemoryCrystal", Vector3(0, 0.97, 0), Vector3(0.28, 0.62, 0.28), glow); crystal.rotation_degrees = Vector3(0, 45, 25)
	for i in 3:
		var bramble := StaticBody3D.new(); bramble.name = "Thornbound%d" % i; bramble.set_script(load(SCRIPTS + "bramble.gd")); bramble.progress_flag = StringName("lost_echoes:bramble_%d" % i); bramble.position = Vector3(4.5, 0, 0.6 - i * 0.9); room.add_child(bramble); _shape(bramble, Vector3(0.7, 0.85, 0.7), Vector3.UP * 0.4)
		_card(bramble, Vector3.UP * 0.5, Vector2(1.2, 1.1), 3, Vector3(0, 27, 0))
		for branch in 3: _branch(bramble, Vector3((branch - 1) * 0.2, 0.0, 0), Vector3((branch - 1) * 0.35, 0.9, 0.1), 0.07)
func _owners(node: Node, owner: Node) -> void:
	for child in node.get_children(): child.owner = owner; _owners(child, owner)
