@tool
extends RefCounted
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
static func controls() -> PSXSideControls:
	var controls := PSXSideControls.create()
	for binding in controls.bindings:
		if binding.action == &"pf_map": binding.button = JOY_BUTTON_INVALID
		if binding.action == &"pf_interact": binding.button = JOY_BUTTON_LEFT_SHOULDER
	var pause := PSXAdventureBinding.new(); pause.action = &"pf_pause"; pause.title = "Pause"; pause.key = KEY_ESCAPE; pause.button = JOY_BUTTON_START; controls.bindings.append(pause)
	return controls
static func configure(profile: PSXArcadeProfile, folder: String, id: String, items: Array[PSXItem], quantities: Array[int], inventory := true) -> int:
	var error := ResourceSaver.save(controls(), folder + "/controls.tres"); profile.controls = load(folder + "/controls.tres")
	profile.controls.bindings.assign(profile.controls.bindings.filter(func(binding): return binding.action not in [&"pf_map", &"pf_dash", &"pf_previous", &"pf_next"] and (id != "shmup" or binding.action != &"pf_jump")))
	for binding in profile.controls.bindings:
		if binding.action == &"pf_ability": binding.title = "Bomb" if id == "shmup" else "Grab"
		if binding.action == &"pf_run" and id == "shmup": binding.title = "Focus movement"
	error |= ResourceSaver.save(profile.controls, profile.controls.resource_path)
	var layout := PSXInventoryLayout.create(PSXInventoryLayout.Preset.GRID); layout.title = "FIELD PACK"
	error |= ResourceSaver.save(layout, folder + "/inventory_layout.tres"); profile.inventory_layout = load(folder + "/inventory_layout.tres")
	var save := PSXSaveProfile.new(); save.game_id = id + "_" + folder.sha256_text().left(12); save.currency_id = &"score" if id == "shmup" else &"coins"; save.currency_title = "Score" if id == "shmup" else "Coins"
	error |= ResourceSaver.save(save, folder + "/save_profile.tres"); profile.save_profile = load(folder + "/save_profile.tres")
	var transition := PSXTransition.new(); transition.duration = 0.35
	error |= ResourceSaver.save(transition, folder + "/transition.tres"); profile.transition = load(folder + "/transition.tres")
	profile.starting_items = items; profile.starting_quantities = quantities
	if ResourceLoader.exists("res://examples/timeline/workshop.tscn"): profile.menu_scene = "res://examples/timeline/workshop.tscn"
	error |= ResourceSaver.save(profile, folder + "/" + id + "_profile.tres")
	var player: PSXArcadePlayer = preload("res://addons/psx_toolkit/primers/shmup/player.gd").new() if id == "shmup" else preload("res://addons/psx_toolkit/primers/brawler/player.gd").new()
	player.name = "Player"; player.profile = load(folder + "/" + id + "_profile.tres"); player.set_meta("psx_id", "hero"); player.collision_layer = 2; player.collision_mask = 1
	player.health = PSXAdventureHealth.new(); player.inventory = PSXAdventureInventory.new(); player.inventory.show_inventory = inventory; player.inventory.layout = profile.inventory_layout; player.inventory.starting_items = items; player.inventory.starting_quantities = quantities; player.inventory.starter_grant_key = StringName(id + ":starter:" + save.game_id)
	player.equipment = PSXAdventureEquipment.new(); player.input_source = PSXSideInput.new(); player.input_source.profile = profile.controls
	for row in [["Health", player.health], ["Inventory", player.inventory], ["Equipment", player.equipment], ["InputSource", player.input_source]]: row[1].name = row[0]; player.add_child(row[1])
	player.visual = Node2D.new(); player.visual.name = "Visual"; player.add_child(player.visual)
	if id == "brawler":
		player.combat = preload("res://addons/psx_toolkit/primers/brawler/combat.gd").new(); player.combat.name = "Combat"; player.add_child(player.combat)
		var shape := CollisionShape2D.new(); var box := RectangleShape2D.new(); box.size = Vector2(14, 8); shape.shape = box; player.add_child(shape)
	error |= SAVE._save(player, folder + "/player.tscn")
	return error
static func item(folder: String, id: String, title: String, category: int, icon: String, behavior: Resource = null, kind := 0) -> PSXItem:
	var value := PSXItem.new(); value.id = StringName(id); value.display_name = title; value.category = category; value.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/" + icon + ".svg"); value.behavior = behavior; value.equipment_kind = kind
	ResourceSaver.save(value, folder + "/" + id + ".tres"); return load(folder + "/" + id + ".tres")
