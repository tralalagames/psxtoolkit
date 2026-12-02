extends Node3D

enum Mode { FREE, RELAY, CONTAINMENT }
@export var profile: PSXActionRPGProfile
@export var title := "Final Broadcast"
@export var mode := Mode.FREE
@export var relay_flag: StringName = &"glass_ward:relay"
@export var clear_flag: StringName = &"glass_ward:contained"
var wave := 0
var secured := false

var original_size: Vector2i
var original_stretch: Window.ContentScaleStretch

func _enter_tree() -> void:
	if profile.double_resolution:
		var window := get_window()
		original_size = window.content_scale_size
		original_stretch = window.content_scale_stretch
		window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		window.content_scale_size = Vector2i(852,480)
	get_node("/root/PSX").saves.select_game(profile.save_profile)

func _exit_tree() -> void:
	if profile.double_resolution:
		get_window().content_scale_size = original_size
		get_window().content_scale_stretch = original_stretch

func _ready() -> void:
	var hud := preload("res://addons/psx_toolkit/primers/action_rpg/hud.gd").new()
	hud.name = "HUD"
	hud.actor = $Player
	if profile.double_resolution: hud.scale = Vector2(2,2)
	add_child(hud)
	var bag := preload("res://addons/psx_toolkit/primers/survival_horror/inventory_ui.gd").new()
	bag.actor = $Player
	bag.toggle_action = &"sh_inventory"
	add_child(bag)
	$Player.after_spawn()
	if mode == Mode.CONTAINMENT:
		secured = get_node("/root/PSX").get_flag(clear_flag)
		if not secured: _advance_wave()

func battle_active() -> bool:
	return mode == Mode.CONTAINMENT and not secured

func _physics_process(_delta: float) -> void:
	if not battle_active() or $Player.dead or get_node("/root/PSX").player_locked: return
	for enemy in get_tree().get_nodes_in_group("sh_enemy"):
		if enemy.wave == wave and enemy.current > 0: return
	_advance_wave()

func _advance_wave() -> void:
	var next := 0
	for enemy in get_tree().get_nodes_in_group("sh_enemy"):
		if enemy.current > 0 and enemy.wave > wave and (next == 0 or enemy.wave < next): next = enemy.wave
	if next == 0:
		secured = true
		get_node("/root/PSX").set_flag(clear_flag, true)
		$Player.message.emit("Chamber secure  ·  transmit the sample at the gold console")
		return
	wave = next
	for enemy in get_tree().get_nodes_in_group("sh_enemy"):
		enemy.activate(enemy.wave == wave)
	if wave > 1: $Player.message.emit("Containment breach  ·  a spindle has hatched")

func objective_text() -> String:
	match mode:
		Mode.RELAY:
			return "Enter the north airlock" if get_node("/root/PSX").get_flag(relay_flag) else "Restore the amber relay"
		Mode.CONTAINMENT:
			return "Transmit at the gold console" if secured else "Contain the breach   /   Wave %02d" % wave
	return "Explore the room"
