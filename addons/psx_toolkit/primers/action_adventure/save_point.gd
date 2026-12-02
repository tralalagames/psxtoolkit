@tool
class_name PSXAdventureSavePoint
extends Node2D
@export var prompt := "Remember / save journey"
@export var chapter := "Chapter 1: Unlocked memories"
@export var completed_flag: StringName = &"adventure_complete"
@export var completed_chapter := "Chapter 1: Shrine restored"
@export var tint := Color("8ddacb")

func _ready() -> void:
	if not Engine.is_editor_hint(): add_to_group("adv_interactable")
	queue_redraw()
func can_interact(actor: Node) -> bool:
	var director := get_node_or_null("/root/PSX")
	return director != null and not director.player_locked and not actor.dead
func interact(actor: Node) -> void:
	var director := get_node("/root/PSX")
	var description := completed_chapter if completed_flag != &"" and director.get_flag(completed_flag) else chapter
	director.saves.open_menu(actor, description)
func _draw() -> void:
	draw_ellipse_base()
	draw_rect(Rect2(-9, -5, 18, 6), Color("6f8293"))
	draw_rect(Rect2(-6, -9, 12, 5), Color("b9c4b2"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -28), Vector2(7, -19), Vector2(0, -10), Vector2(-7, -19)]), tint)
	draw_line(Vector2(0, -28), Vector2(0, -10), tint.lightened(0.5))
	draw_line(Vector2(-6, -19), Vector2(0, -15), tint.darkened(0.2))
func draw_ellipse_base() -> void:
	draw_circle(Vector2(0, -1), 11, Color(0.05, 0.12, 0.17, 0.5))
