extends Node3D

enum Kind { SEED, BELL, CACHE, SPRITE }
@export var kind := Kind.SEED
@export var item: PSXItem
@export var quantity := 1
@export var collected_flag: StringName
## Sprite waypoints are offsets from its authored starting point.
@export var patrol := PackedVector3Array()
var home := Vector3.ZERO
var waypoint := 0
var clock := 0.0

func _ready() -> void:
	add_to_group("bw_field_object")
	home = position
	var actor := get_tree().get_first_node_in_group("psx_player")
	visible = not get_node("/root/PSX").get_flag(collected_flag)
	if kind == Kind.SPRITE and actor != null: visible = visible and actor.rules.capture_enabled

func _physics_process(delta: float) -> void:
	var psx := get_node("/root/PSX")
	if not visible or psx.player_locked: return
	var actor := get_tree().get_first_node_in_group("psx_player") as CharacterBody3D
	if actor == null or actor.dead: return
	clock += delta
	var distance := global_position.distance_to(actor.global_position)
	if kind == Kind.SPRITE:
		if not actor.rules.capture_enabled:
			hide()
			return
		if not patrol.is_empty():
			var goal := home + patrol[waypoint]
			var travel := goal - position
			position = position.move_toward(goal, delta * (4.4 if distance < 4.5 else 1.45))
			if travel.length_squared() > 0.001: rotation.y = atan2(travel.x, travel.z)
			if position.is_equal_approx(goal): waypoint = (waypoint + 1) % patrol.size()
		$Model.position.y = 0.13 * absf(sin(clock * 7))
	elif kind != Kind.CACHE:
		$Model.rotation.y += delta * 1.8
		$Model.position.y = sin(clock * 3.6) * 0.09
		if global_position.distance_to(actor.global_position + Vector3.UP * 0.7) <= 1.05: collect(actor)

func use_tool(actor: Node, net: bool) -> void:
	if (kind == Kind.SPRITE and net and actor.rules.capture_enabled) or (kind == Kind.CACHE and not net):
		collect(actor)

func collect(actor: Node) -> void:
	var psx := get_node("/root/PSX")
	if not visible or psx.player_locked or psx.get_flag(collected_flag): return
	if not actor.inventory.grant(item, quantity): return
	psx.set_flag(collected_flag, true)
	actor.chime.pitch_scale = 0.8 if kind == Kind.BELL else 1.2
	if actor.chime.stream != null: actor.chime.play()
	hide()
	match kind:
		Kind.BELL: actor.message.emit("Wind bell found!  Return two to the mill.")
		Kind.SPRITE: actor.message.emit("Meadow sprite rescued!")
		Kind.CACHE: actor.message.emit("Seed cache   +%d" % quantity)
