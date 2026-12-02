extends Control
var model: PSXRPGBattle
var actors: Array[Node2D] = []
var homes: Array[Vector2] = []
var tween: Tween
func setup(battle: PSXRPGBattle) -> void:
	model = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(426, 144)
	for index in model.units.size():
		var unit: Dictionary = model.units[index]
		var actor := Node2D.new()
		actor.set_script(preload("res://addons/psx_toolkit/primers/turn_based_rpg/actor_2d.gd"))
		actor.definition = unit.definition
		actor.rear = not unit.enemy and model.layout.formation == PSXRPGBattleLayout.Formation.REAR_PARTY
		actor.position = model.layout.point(index - model.party.members.size() if unit.enemy else index, unit.enemy, model.encounter.enemies.size() if unit.enemy else model.party.members.size())
		actor.scale = Vector2.ONE * (1.7 if unit.enemy and model.layout.formation != PSXRPGBattleLayout.Formation.SIDE else 1.2)
		add_child(actor)
		actors.append(actor)
		homes.append(actor.position)
	refresh()
func _draw() -> void:
	draw_rect(Rect2(0, 0, 426, 144), Color("466e72"))
	draw_rect(Rect2(0, 70, 426, 74), Color("63836d"))
	for x in range(0, 426, 28):
		draw_rect(Rect2(x, 31 + posmod(x, 3) * 6, 20, 55), Color("39565d"))
		draw_rect(Rect2(x + 3, 22 + posmod(x, 3) * 6, 14, 12), Color("8d9e81"))
	for x in range(0, 426, 42): draw_line(Vector2(x, 144), Vector2(213 + (x - 213) * 0.3, 70), Color("718f77"), 1)
func refresh() -> void:
	for index in actors.size():
		var hidden_party: bool = model.layout.formation == PSXRPGBattleLayout.Formation.FRONT and not model.units[index].enemy
		actors[index].visible = not hidden_party and model.alive(index)
func play_action(event: Dictionary) -> void:
	if tween != null and tween.is_running(): tween.kill()
	for index in actors.size(): actors[index].position = homes[index]
	var source: int = event.source
	var target: int = event.targets[0]
	var skill: PSXRPGSkill = event.skill
	var duration := model.layout.action_seconds
	tween = create_tween()
	if actors[source].visible:
		var destination := homes[source].lerp(homes[target], 0.55) if skill.melee_motion and skill.effect == PSXRPGSkill.Effect.DAMAGE else homes[source] + Vector2(0, -5)
		tween.tween_property(actors[source], "position", destination, duration * 0.25)
	else: tween.tween_interval(duration * 0.25)
	tween.tween_callback(func():
		for index in event.targets:
			actors[index].modulate = skill.tint
			var number := Label.new()
			number.position = homes[index] + Vector2(-10, -40)
			number.text = str(event.amounts[event.targets.find(index)]) if skill.effect != PSXRPGSkill.Effect.GUARD else "Guard"
			number.add_theme_font_size_override("font_size", 12)
			number.add_theme_color_override("font_color", skill.tint)
			add_child(number)
			var float_up := number.create_tween()
			float_up.tween_property(number, "position:y", number.position.y - 12, duration * 0.5)
			float_up.tween_callback(number.queue_free)
	)
	tween.tween_interval(duration * 0.2)
	tween.tween_property(actors[source], "position", homes[source], duration * 0.3)
	tween.tween_callback(func():
		for actor in actors: actor.modulate = Color.WHITE
		refresh()
	)
