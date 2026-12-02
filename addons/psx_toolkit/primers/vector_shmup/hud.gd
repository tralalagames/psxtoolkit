extends "res://addons/psx_toolkit/primers/session/hud.gd"

var sight: Control
var center_dot: ColorRect

func _ready() -> void:
	super._ready()
	var strip := ColorRect.new()
	strip.color = Color("142536dc")
	strip.size = Vector2(426, 22)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	move_child(strip, 0)
	var lower := strip.duplicate() as ColorRect
	lower.position.y = 219
	add_child(lower)
	move_child(lower, 0)
	sight = Control.new()
	sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sight)
	move_child(sight, 0)
	for rect in [Rect2(-7,-3,1,6), Rect2(6,-3,1,6), Rect2(-2,-5,4,1), Rect2(-2,4,4,1)]:
		var tick := ColorRect.new()
		tick.position = rect.position
		tick.size = rect.size
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sight.add_child(tick)
	center_dot = ColorRect.new()
	center_dot.position = Vector2(-1, -1)
	center_dot.size = Vector2(2, 2)
	center_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sight.add_child(center_dot)

func _process(delta: float) -> void:
	super._process(delta)
	sight.visible = stage.started and not stage.finished and not paused and stage.leg.view == PSXFlightLeg.View.CHASE and stage.leg_time >= stage.leg.blend_seconds
	if not sight.visible: return
	sight.position = stage.sight_pixel
	var target: Node3D = stage.chase_target
	var acquired := is_instance_valid(target) and not target.is_queued_for_deletion()
	center_dot.visible = acquired and target.exposed
	sight.modulate = Color("a7ffed")
	if acquired: sight.modulate = Color("81ff55") if target.exposed else Color("ffba55")
