extends Control
var stage: Node
func _draw() -> void:
	if not stage is Node3D:
		draw_rect(Rect2(0,0,426,240),Color("152038"))
		for i in 14:
			var x := fposmod(i*50-stage.route_position.x*0.3,700)-100
			draw_rect(Rect2(x,55+(i%3)*13,36,130),Color("35435a")); draw_rect(Rect2(x+7,68+(i%3)*13,7,40),Color("8c9a83"))
		for target in stage.live:
			if target.hp <= 0: continue
			var at: Vector2 = stage.screen_position(target); var definition: PSXRailTarget = target.definition
			if definition.texture != null: draw_texture_rect(definition.texture,Rect2(at-Vector2(18,22),Vector2(36,44)),false)
			else: draw_circle(at,26 if definition.boss else 17,Color("79c2ae") if definition.civilian else Color("c4768b")); draw_rect(Rect2(at-Vector2(7,5),Vector2(14,10)),Color("f5d9a0"))
			draw_rect(Rect2(at+Vector2(-17,-24),Vector2(34*float(target.hp)/definition.hit_points,3)),Color("e6d294"))
	if stage.profile.mode == 1:
		if not stage is Node3D: draw_colored_polygon(PackedVector2Array([stage.ship+Vector2(0,-13),stage.ship+Vector2(-15,10),stage.ship+Vector2(15,10)]),Color("8acfe0"))
		for target in stage.live:
			if target.hp > 0 and not target.definition.civilian and target.attack_at-stage.elapsed < 1: draw_arc(target.danger,stage.profile.dodge_radius,0,TAU,24,Color("e29071"),2)
	if stage.cover: draw_rect(Rect2(0,120,426,120),Color("263342"))
	var tint := Color("f5dc96") if stage.shot_flash > 0 else Color("c1ebe9")
	draw_arc(stage.aim,8,0,TAU,16,tint,1); draw_line(stage.aim-Vector2(12,0),stage.aim+Vector2(12,0),tint); draw_line(stage.aim-Vector2(0,12),stage.aim+Vector2(0,12),tint)
