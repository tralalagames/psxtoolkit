extends Node2D
var item: PSXItem
func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked: return
	var hero: PSXShmupPlayer = get_tree().get_first_node_in_group("psx_player")
	position += (Vector2.DOWN if hero.profile.vertical else Vector2.LEFT) * 20 * delta
	if position.distance_to(hero.position) < 16:
		hero.state().power = mini(2, int(hero.state().power) + 1); hero.inventory.grant(item); hero.message.emit("Shot power increased"); queue_free()
	if not Rect2(-30, -30, 486, 300).has_point(position): queue_free()
func _draw() -> void:
	draw_rect(Rect2(-6, -6, 12, 12), Color("7fdbb4")); draw_circle(Vector2.ZERO, 3, Color("fff0ba"))
