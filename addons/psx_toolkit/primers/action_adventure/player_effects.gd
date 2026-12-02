extends Node2D
func _draw() -> void:
	var actor := get_parent() as PSXAdventurePlayer
	if actor == null or actor.combat == null: return
	if actor.combat.swing_left > 0:
		var angle := actor.facing.angle()
		var radius := actor.combat.charged_reach if actor.combat.charged_swing else actor.combat.reach
		draw_arc(Vector2(0, -6), radius, angle - 0.9, angle + 0.9, 10, Color("fff0a0"), 3)
	if actor.combat.holding:
		var fill := clampf(actor.combat.charge / actor.combat.charge_seconds, 0, 1)
		draw_rect(Rect2(-10, -32, 20, 3), Color("222b3c"))
		draw_rect(Rect2(-10, -32, 20 * fill, 3), Color("f5d77f") if fill < 1 else Color("b3ffe1"))
