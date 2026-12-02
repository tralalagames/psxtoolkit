extends Node2D
@export var title := "Mossbound Shrine"
@export_multiline var objective := "Explore the shrine."
@export var victory_sequence: PSXSequence
@export var save_profile: PSXSaveProfile
var hero: PSXAdventurePlayer
var hud: Label
var hint: Label
var notice := ""
var notice_left := 0.0
var victory_started := false
func _enter_tree() -> void:
	if save_profile != null: get_node("/root/PSX").saves.select_game(save_profile)
func _ready() -> void:
	var director := get_node_or_null("/root/PSX")
	if director != null:
		if save_profile != null: director.saves.profile = save_profile
		director.saves.restore_room()
	hero = get_node("Player")
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var top := ColorRect.new()
	top.color = Color("141e26")
	top.size = Vector2(426, 29)
	layer.add_child(top)
	hud = Label.new()
	hud.position = Vector2(7, 3)
	hud.add_theme_font_size_override("font_size", 9)
	hud.add_theme_constant_override("line_spacing", 0)
	layer.add_child(hud)
	var bottom := ColorRect.new()
	bottom.position = Vector2(0, 205)
	bottom.size = Vector2(426, 35)
	bottom.color = Color("141e26")
	layer.add_child(bottom)
	hint = Label.new()
	hint.position = Vector2(7, 207)
	hint.size = Vector2(412, 31)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 9)
	layer.add_child(hint)
	hero.message.connect(show_message)
	if hero.inventory.enabled and hero.inventory.show_inventory:
		var inventory_ui := preload("res://addons/psx_toolkit/primers/action_adventure/inventory_ui.gd").new()
		inventory_ui.actor = hero
		add_child(inventory_ui)
	show_message(objective)
func show_message(text: String) -> void:
	notice = text
	notice_left = 5.0
func _process(delta: float) -> void:
	if hero == null or hero.health == null: return
	notice_left = maxf(0, notice_left - delta)
	var mode := "WALK"
	if hero.movement.running: mode = "RUN"
	if hero.movement.height > 0: mode = "JUMP"
	if hero.movement.tackle_left > 0: mode = "TACKLE"
	var ability: PSXItem = hero.inventory.equipped(&"ability")
	hud.text = title.to_upper() + "\nHP %d/%d  HERBS %d  %s" % [hero.health.current, hero.health.maximum, hero.inventory.count(&"herb"), mode]
	if ability != null: hud.text += "  " + ability.display_name
	var boss: Node = get_tree().get_first_node_in_group("adv_boss")
	if boss != null and not boss.dead:
		hud.text += "   WARDEN %d/%d" % [boss.health.current, boss.health.maximum]
	if notice_left > 0: hint.text = notice
	elif is_instance_valid(hero.interaction.carried): hint.text = hero.input_source.hint(&"adv_primary") + ": Throw   " + hero.input_source.hint(&"adv_jump") + ": Jump"
	elif is_instance_valid(hero.interaction.target): hint.text = hero.input_source.hint(&"adv_primary") + ": " + hero.interaction.target.prompt
	else: hint.text = "Item " + hero.input_source.hint(&"adv_item") + "   Ability " + hero.input_source.hint(&"adv_ability") + "\n" + hero.input_source.hint(&"adv_previous") + " / " + hero.input_source.hint(&"adv_next") + ": cycle   Tab: inventory"
	var director := get_node_or_null("/root/PSX")
	if director != null and victory_sequence != null and director.get_flag(&"adventure_boss_defeated") and not director.get_flag(&"adventure_complete") and not director.player_locked and not victory_started:
		victory_started = true
		_play_victory.call_deferred()
func _play_victory() -> void:
	var director := get_node("/root/PSX")
	await director.play(victory_sequence)
	show_message("Shrine restored! Your primer is ready to customize.")
