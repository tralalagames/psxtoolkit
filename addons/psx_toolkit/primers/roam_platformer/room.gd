extends "res://addons/psx_toolkit/primers/survival_horror/room.gd"

@export var fall_height := -9.0

func _ready() -> void:
	var hud := preload("res://addons/psx_toolkit/primers/roam_platformer/hud.gd").new()
	hud.name = "HUD"
	hud.actor = $Player
	add_child(hud)
	if $Player.inventory.show_inventory:
		var bag := preload("res://addons/psx_toolkit/primers/survival_horror/inventory_ui.gd").new()
		bag.actor = $Player
		bag.toggle_action = &"sh_inventory"
		add_child(bag)
	$Player.after_spawn()
	var mill := get_node_or_null("Course/MillBell")
	if mill != null: mill.completed.connect(func(_actor): hud.finish())

func _physics_process(delta: float) -> void:
	var blades := get_node_or_null("Course/Mill/Sails") as Node3D
	if blades != null and not get_node("/root/PSX").player_locked:
		var active: bool = get_node("/root/PSX").get_flag($Course/MillBell.completion_flag)
		blades.rotation.z += delta * (1.6 if active else 0.12)
