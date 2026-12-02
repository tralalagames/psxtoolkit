@tool
extends Node2D
@export var definition: PSXRPGCharacter
@export var rear := false
func _draw() -> void:
	if definition == null: return
	_ellipse(Vector2(0, 0), Vector2(10, 3), Color(0.03, 0.07, 0.12, 0.45))
	if definition.sprite != null:
		draw_texture_rect(definition.sprite, Rect2(-12, -28, 24, 28), false)
		return
	var color := definition.color
	if definition.monster:
		draw_rect(Rect2(-13, -18, 26, 15), color.darkened(0.25))
		draw_rect(Rect2(-10, -23, 20, 19), color)
		draw_rect(Rect2(-7, -26, 5, 7), color.lightened(0.25))
		draw_rect(Rect2(3, -26, 5, 7), color.lightened(0.25))
		for x in [-6, 4]: draw_rect(Rect2(x, -18, 3, 4), Color("f4e6b7"))
		draw_rect(Rect2(-3, -10, 6, 2), Color("263443"))
	else:
		for x in [-6, 2]: draw_rect(Rect2(x, -7, 4, 7), Color("263443"))
		draw_rect(Rect2(-7, -19, 14, 13), color.darkened(0.15))
		draw_rect(Rect2(-5, -20, 10, 10), color)
		draw_rect(Rect2(-5, -28, 10, 9), Color("ebc897") if not rear else Color("685560"))
		draw_rect(Rect2(-7, -30, 14, 4), color.lightened(0.25))
		if not rear:
			for x in [-3, 2]: draw_rect(Rect2(x, -25, 2, 2), Color("243646"))
		draw_rect(Rect2(-6, -18, 12, 3), Color("e6be75"))
func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 16: points.append(center + Vector2(cos(TAU * index / 16) * radii.x, sin(TAU * index / 16) * radii.y))
	draw_colored_polygon(points, color)
