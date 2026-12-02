class_name PSXRailMarker
extends Area3D
enum Kind { ENTRANCE, CAMP, CHECKPOINT, GOAL, SECRET, SAVE }
@export var kind: Kind = Kind.ENTRANCE
@export var node_id: StringName
@export var caption := "Stage entrance"
@export var chapter := "Chapter 1: Islands above the clouds"
var active := false
var pending := false
func _ready() -> void:
	add_to_group("rail_marker")
	body_entered.connect(_touch)
func _process(_delta: float) -> void:
	if kind != Kind.ENTRANCE: return
	var label := get_node_or_null("Caption") as Label3D
	if label != null:
		label.text = caption + ("" if available() else "\nLOCKED")
		label.modulate = Color("fff0bf") if available() else Color("b8c8d8")
func available() -> bool:
	var world: PSXStageWorld = get_tree().current_scene.world
	var entry := world.node(node_id)
	return kind != Kind.ENTRANCE or (entry != null and world.allowed(entry.required_flags, get_node("/root/PSX")))
func _touch(body: Node) -> void:
	if not body is PSXRailPlayer or body.dead: return
	var psx := get_node("/root/PSX")
	if psx.player_locked: return
	var room := get_tree().current_scene
	if kind in [Kind.ENTRANCE, Kind.CAMP]: psx.set_flag(room.world.flag(node_id, "discovered"), true)
	if kind == Kind.CHECKPOINT:
		body.checkpoint = global_position + Vector3.UP * 0.05
		active = true
		body.message.emit("Checkpoint lit")
	elif kind == Kind.GOAL and not pending:
		pending = true
		_complete(room.world, room.stage_id)
func _unhandled_input(event: InputEvent) -> void:
	if kind not in [Kind.ENTRANCE, Kind.CAMP, Kind.SECRET, Kind.SAVE]: return
	var psx := get_node("/root/PSX")
	if pending or psx.player_locked or event.is_echo(): return
	var trigger := event.is_action_pressed("pf_interact") or event.is_action_pressed("pf_up")
	if kind in [Kind.CAMP, Kind.ENTRANCE]: trigger = event.is_action_pressed("pf_interact") or event.is_action_pressed("pf_jump")
	if not trigger: return
	for body in get_overlapping_bodies():
		if body is PSXRailPlayer:
			activate(body)
			get_viewport().set_input_as_handled()
			return
func activate(body: PSXRailPlayer) -> bool:
	var psx := get_node("/root/PSX")
	if psx.player_locked or pending or body.dead: return false
	var room := get_tree().current_scene
	if not available(): body.message.emit("Clear the previous stage to open " + caption); return false
	match kind:
		Kind.CAMP, Kind.SAVE: return psx.saves.open_menu(body, chapter)
		Kind.ENTRANCE:
			pending = true
			_enter(room.world)
			return true
		Kind.SECRET:
			pending = true
			_complete(room.world, room.stage_id, true)
			return true
	return false
func _enter(world: PSXStageWorld) -> void:
	if not await get_node("/root/PSX").stages.enter(world, node_id): pending = false
func _complete(world: PSXStageWorld, id: StringName, secret := false) -> void:
	if not await get_node("/root/PSX").stages.complete(world, id, secret): pending = false
