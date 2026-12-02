@tool
extends RefCounted
const SAVE = preload("res://addons/psx_toolkit/editor/adventure_builder.gd")
static func binding(action: String, title: String, key: Key, button: JoyButton = JOY_BUTTON_INVALID, axis: JoyAxis = JOY_AXIS_INVALID, direction := 1.0, mouse := MOUSE_BUTTON_NONE) -> PSXAdventureBinding:
	var value := PSXAdventureBinding.new(); value.action = StringName(action); value.title = title; value.key = key; value.button = button; value.axis = axis; value.axis_direction = direction; value.mouse_button = mouse; return value
static func configure(profile: PSXSessionProfile, folder: String, genre: String, use_3d: bool) -> int:
	var error := DirAccess.make_dir_recursive_absolute(folder)
	var save := PSXSaveProfile.new(); save.game_id = genre + "_" + folder.sha256_text().left(12); save.currency_id = &"score"; save.currency_title = "Score"; save.menu_title = "STAGE RECORDS"; error |= ResourceSaver.save(save,folder+"/save_profile.tres"); profile.save_profile = load(folder+"/save_profile.tres")
	profile.transition = PSXTransition.new(); profile.transition.duration = 0.4; error |= ResourceSaver.save(profile.transition,folder+"/transition.tres"); profile.transition = load(folder+"/transition.tres")
	profile.inventory_layout = PSXInventoryLayout.create(PSXInventoryLayout.Preset.GRID); error |= ResourceSaver.save(profile.inventory_layout,folder+"/inventory_layout.tres"); profile.inventory_layout = load(folder+"/inventory_layout.tres")
	profile.controls.bindings.append(binding("sx_pause","Pause",KEY_ESCAPE,JOY_BUTTON_START)); error |= ResourceSaver.save(profile.controls,folder+"/controls.tres"); profile.controls = load(folder+"/controls.tres")
	if ResourceLoader.exists("res://examples/timeline/workshop.tscn"): profile.menu_scene = "res://examples/timeline/workshop.tscn"
	var token := PSXItem.new(); token.id = &"stage_pass"; token.display_name = "Stage pass"; token.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/key.svg"); error |= ResourceSaver.save(token,folder+"/stage_pass.tres"); profile.starting_items.assign([load(folder+"/stage_pass.tres")]); profile.starting_quantities.assign([1])
	var score := PSXItem.new(); score.id = &"score"; score.display_name = "Score"; score.category = PSXItem.Category.CURRENCY; score.icon = load("res://addons/psx_toolkit/primers/action_adventure/art/coin.svg"); error |= ResourceSaver.save(score,folder+"/score.tres")
	error |= ResourceSaver.save(profile,folder+"/"+genre+"_profile.tres"); profile = load(folder+"/"+genre+"_profile.tres")
	var player: Node = Node3D.new() if use_3d else Node2D.new(); player.name = "Player"; player.set_script(load("res://addons/psx_toolkit/primers/session/player.gd")); player.profile = profile; player.set_meta("psx_id","hero")
	player.health = PSXAdventureHealth.new(); player.inventory = PSXAdventureInventory.new(); player.inventory.starting_items = profile.starting_items; player.inventory.starting_quantities = profile.starting_quantities; player.inventory.starter_grant_key = StringName("session:"+save.game_id); player.inventory.show_inventory = false; player.inventory.layout = profile.inventory_layout
	player.equipment = PSXAdventureEquipment.new(); player.input_source = PSXSideInput.new(); player.input_source.profile = profile.controls
	for row in [["Health",player.health],["Inventory",player.inventory],["Equipment",player.equipment],["InputSource",player.input_source]]: row[1].name = row[0]; player.add_child(row[1])
	error |= SAVE._save(player,folder+"/player.tscn"); return error
static func entry(room: Node, use_3d: bool) -> void:
	var marker: Node = Marker3D.new() if use_3d else Marker2D.new(); marker.name = "Entry"; marker.set_meta("psx_id","entry"); room.add_child(marker)
