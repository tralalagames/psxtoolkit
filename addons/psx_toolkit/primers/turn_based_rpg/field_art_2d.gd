@tool
extends Node2D
@export var ruins := false
func _draw() -> void:
	draw_rect(Rect2(0, 0, 426, 240), Color("354b52"))
	for y in range(28, 208, 12):
		for x in range(12, 414, 12):
			var color := Color("596d69") if ruins else Color("547861")
			if (x / 12 + y / 12) % 2 == 0: color = color.lightened(0.035)
			draw_rect(Rect2(x, y, 12, 12), color)
	draw_rect(Rect2(20, 146, 386, 40), Color("a59878"))
	draw_rect(Rect2(199, 45, 28, 141), Color("a59878"))
	for x in [80, 210, 340]: draw_rect(Rect2(x - 22, 61, 44, 40), Color("88977c"))
	for x in range(30, 410, 23):
		for y in [40, 196]:
			draw_rect(Rect2(x, y, 3, 3), Color("cfbd85"))
	if ruins:
		draw_rect(Rect2(166, 58, 92, 62), Color("8c8c7c"))
		draw_rect(Rect2(179, 70, 66, 42), Color("607a80"))
