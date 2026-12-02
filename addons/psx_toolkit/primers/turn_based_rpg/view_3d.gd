extends Control
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
var model: PSXRPGBattle
var viewport: SubViewport
var arena: Node3D
var camera: Camera3D
var actors: Array[Node3D] = []
var homes: Array[Vector3] = []
var tween: Tween
var shot_blend := 0.0
var shot_position := Vector3.ZERO
var shot_focus := Vector3.ZERO
func setup(battle: PSXRPGBattle) -> void:
	model = battle
	size = Vector2(426, 144)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var container := SubViewportContainer.new()
	container.size = size
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	viewport = SubViewport.new()
	viewport.size = Vector2i(426, 144)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	arena = model.layout.arena_scene.instantiate() if model.layout.arena_scene != null else Node3D.new()
	viewport.add_child(arena)
	camera = Camera3D.new()
	camera.fov = 48
	arena.add_child(camera)
	for index in model.units.size():
		var unit: Dictionary = model.units[index]
		var actor := ART.character(unit.definition)
		actor.position = model.layout.point_3d(index - model.party.members.size() if unit.enemy else index, unit.enemy, model.encounter.enemies.size() if unit.enemy else model.party.members.size())
		actor.rotation.y = -PI / 2 if unit.enemy else PI / 2
		if model.layout.formation != PSXRPGBattleLayout.Formation.SIDE: actor.rotation.y = 0 if unit.enemy else PI
		arena.add_child(actor)
		actors.append(actor)
		homes.append(actor.position)
	refresh()
	_process(0)
func _process(_delta: float) -> void:
	if camera == null: return
	camera.position = model.layout.camera_position.lerp(shot_position, shot_blend)
	var focus := model.layout.camera_focus.lerp(shot_focus, shot_blend)
	if camera.position.distance_squared_to(focus) > 0.01: camera.look_at(focus, Vector3.UP)
func refresh() -> void:
	for index in actors.size():
		actors[index].visible = model.alive(index) and (model.units[index].enemy or model.layout.formation != PSXRPGBattleLayout.Formation.FRONT)
func play_action(event: Dictionary) -> void:
	if tween != null and tween.is_running(): tween.kill()
	for index in actors.size(): actors[index].position = homes[index]
	var source: int = event.source
	var target: int = event.targets[0]
	var skill: PSXRPGSkill = event.skill
	var duration := model.layout.action_seconds
	var active := actors[source]
	active.show()
	var approach := homes[source]
	if skill.effect == PSXRPGSkill.Effect.DAMAGE and skill.melee_motion:
		var offset := (homes[source] - homes[target]).normalized()
		if model.layout.mobile_arena: offset = offset.rotated(Vector3.UP, 0.55 if source % 2 == 0 else -0.55)
		approach = homes[target] + offset * 1.4
	elif source != target: approach = homes[source].move_toward(homes[target], 0.6)
	if homes[target].distance_squared_to(homes[source]) > 0.01: active.look_at(homes[target] + active.global_position - active.position, Vector3.UP, true)
	shot_focus = (approach + homes[target]) * 0.5 + Vector3.UP * 0.9
	shot_position = shot_focus + (model.layout.camera_position - model.layout.camera_focus).normalized() * 7
	tween = create_tween()
	tween.set_parallel(true)
	if model.layout.mobile_arena and approach.distance_to(homes[source]) > 1:
		var start := homes[source]
		var end := approach
		var bend := (start + end) * 0.5 + (end - start).normalized().cross(Vector3.UP) * 1.8
		tween.tween_method(func(t): active.position = start.lerp(bend, t).lerp(bend.lerp(end, t), t), 0.0, 1.0, duration * 0.25)
	else: tween.tween_property(active, "position", approach, duration * 0.25).set_trans(Tween.TRANS_SINE)
	if model.layout.moving_camera: tween.tween_property(self, "shot_blend", model.layout.camera_closeup, duration * 0.25)
	tween.chain().tween_callback(func(): _impact(event))
	tween.chain().tween_interval(duration * 0.16)
	tween.chain().set_parallel(true)
	tween.tween_property(active, "position", homes[source], duration * 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "shot_blend", 0.0, duration * 0.35)
	tween.chain().tween_callback(refresh)
func _impact(event: Dictionary) -> void:
	for index in event.targets:
		var target := actors[index]
		var flash := ART.box(arena, "Impact", target.position + Vector3.UP, Vector3(0.2, 1.5, 0.2), event.skill.tint)
		var burst := flash.create_tween()
		burst.tween_property(flash, "scale", Vector3(6, 0.1, 6), model.layout.action_seconds * 0.3)
		burst.tween_callback(flash.queue_free)
		var label := Label3D.new()
		label.position = target.position + Vector3.UP * 2.3
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 32
		label.pixel_size = 0.025
		label.text = str(event.amounts[event.targets.find(index)]) if event.skill.effect != PSXRPGSkill.Effect.GUARD else "Guard"
		label.modulate = event.skill.tint
		arena.add_child(label)
		var float_up := label.create_tween()
		float_up.tween_property(label, "position:y", label.position.y + 0.5, model.layout.action_seconds * 0.4)
		float_up.tween_callback(label.queue_free)
