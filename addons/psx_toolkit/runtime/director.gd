extends Node
## Public extension points: play(), set_flag(), find_target(), and event_requested.
## This autoload survives room changes. No room node owns an executing sequence.

signal sequence_started(sequence: PSXSequence)
signal sequence_finished(sequence: PSXSequence, succeeded: bool)
signal step_started(index: int, step: PSXStep)
signal event_requested(event_name: StringName, payload: Dictionary)
signal flag_changed(flag_name: StringName, value: bool)
signal dialogue_changed(text: String)
signal segment_started(index: int, segment: PSXSegment)
signal clip_started(clip: PSXClip)
signal camera_handoff()
signal inventory_changed(item_id: StringName, quantity: int)
signal item_granted(item: PSXItem, quantity: int)
signal item_presentation_started(item: PSXItem)
signal item_presentation_finished(item: PSXItem)
signal timeline_tick(segment_index: int, time: float)
const TIMELINE_RUNNER = preload("res://addons/psx_toolkit/runtime/timeline_runner.gd")
var current_segment: int = -1
var timeline_time: float = 0.0

var flags: Dictionary = {}
var running: bool = false
var player_locked: bool = false
var last_error: String = ""
var current_step: int = -1
var _cancelled: bool = false
var _dialogue_accepted: bool = false
var _panel: PanelContainer
var _text: Label
var transitions: CanvasLayer
var inventory: Dictionary = {}
var item_catalog: Dictionary = {}
var equipment_slots: Dictionary = {}
var ability_order: Array[StringName] = []
var granted_awards: Dictionary = {}
## Optional genre state, isolated per save profile and serialized with the bag.
var game_state: Dictionary = {}
var item_presentation: PSXItemPresentation
var _item_layer: CanvasLayer
var _item_busy := false
var saves: Node
var stages: Node
var rpg: Node

func _enter_tree() -> void:
	saves = preload("res://addons/psx_toolkit/runtime/save_service.gd").new()
	saves.director = self
	add_child(saves)
	stages = preload("res://addons/psx_toolkit/runtime/stage_flow.gd").new()
	add_child(stages)
	rpg = preload("res://addons/psx_toolkit/primers/turn_based_rpg/service.gd").new()
	add_child(rpg)

func _ready() -> void:
	transitions = preload("res://addons/psx_toolkit/runtime/screen_transition.gd").new()
	add_child(transitions)
	_item_layer = CanvasLayer.new()
	_item_layer.layer = 150
	add_child(_item_layer)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 8
	_panel.offset_right = -8
	_panel.offset_top = -88
	_panel.offset_bottom = -8
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dialogue_style := StyleBoxFlat.new()
	dialogue_style.bg_color = Color(0.045, 0.06, 0.09, 0.97)
	dialogue_style.border_color = Color("9e916e")
	dialogue_style.set_border_width_all(1)
	dialogue_style.content_margin_left = 6
	dialogue_style.content_margin_right = 6
	dialogue_style.content_margin_top = 5
	dialogue_style.content_margin_bottom = 5
	_panel.add_theme_stylebox_override("panel", dialogue_style)
	layer.add_child(_panel)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 10)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_text)
	_panel.hide()

func _unhandled_input(event: InputEvent) -> void:
	if _item_busy and event.is_action_pressed("ui_accept"):
		if item_presentation != null and not event.is_echo(): item_presentation.accept()
		get_viewport().set_input_as_handled()
		return
	if _panel.visible and event.is_action_pressed("ui_accept") and not event.is_echo():
		_dialogue_accepted = true
		get_viewport().set_input_as_handled()

func set_flag(key: StringName, value: bool) -> void:
	flags[key] = value
	flag_changed.emit(key, value)

func get_flag(key: StringName) -> bool:
	return bool(flags.get(key, false))

func find_target(id: StringName) -> Node:
	if id == &"" or get_tree().current_scene == null:
		return null
	var matches: Array[Node] = []
	_collect_targets(get_tree().current_scene, id, matches)
	if matches.size() != 1:
		return null
	return matches[0]

func _collect_targets(node: Node, id: StringName, matches: Array[Node]) -> void:
	if StringName(node.get_meta("psx_id", "")) == id:
		matches.append(node)
	for child in node.get_children():
		_collect_targets(child, id, matches)

func cancel() -> void:
	_cancelled = true

func play(sequence: PSXSequence) -> bool:
	if running or _item_busy or transitions.busy or sequence == null:
		return false
	running = true
	_cancelled = false
	last_error = ""
	player_locked = sequence.lock_player
	sequence_started.emit(sequence)
	var succeeded := true
	if not sequence.segments.is_empty():
		var runner := TIMELINE_RUNNER.new()
		runner.director = self
		succeeded = await runner.run(sequence.duplicate(true))
	# Snapshot the list: editing a resource must not mutate an active iteration.
	var steps := sequence.steps.duplicate()
	for index in steps.size():
		if not succeeded:
			break
		current_step = index
		var step: PSXStep = steps[index]
		if _cancelled or step == null:
			succeeded = false
			break
		step_started.emit(index, step)
		if not await _execute(step):
			succeeded = false
			break
	_panel.hide()
	dialogue_changed.emit("")
	player_locked = false
	running = false
	current_step = -1
	current_segment = -1
	sequence_finished.emit(sequence, succeeded)
	return succeeded

func _fail(message: String) -> bool:
	var context := "Room %d" % (current_segment + 1) if current_segment >= 0 else ("Step %d" % (current_step + 1) if current_step >= 0 else "Sequence")
	last_error = context + ": " + message
	push_warning("PSX Toolkit: " + last_error)
	return false

func _wait(seconds: float) -> bool:
	var elapsed := 0.0
	while elapsed < seconds:
		await get_tree().process_frame
		if _cancelled:
			return false
		elapsed += get_process_delta_time()
	return not _cancelled

func _execute(step: PSXStep) -> bool:
	match step.kind:
		PSXStep.Kind.WAIT:
			return await _wait(step.duration)
		PSXStep.Kind.DIALOGUE:
			_dialogue_accepted = false
			_text.text = step.text + "\n\n[Enter / Space] Continue"
			_panel.show()
			dialogue_changed.emit(step.text)
			while not _dialogue_accepted and not _cancelled:
				await get_tree().process_frame
			_panel.hide()
			dialogue_changed.emit("")
			return not _cancelled
		PSXStep.Kind.CAMERA:
			var camera := find_target(step.target_id)
			if camera is Camera3D:
				camera.make_current()
			elif camera is Camera2D:
				camera.enabled = true
				camera.make_current()
			else:
				return _fail("Camera target missing, ambiguous, or wrong type: " + step.target_id)
			return await _wait(step.duration)
		PSXStep.Kind.ANIMATION:
			var player := find_target(step.target_id) as AnimationPlayer
			if player == null or not player.has_animation(step.animation_name):
				return _fail("Animation target or clip missing: " + step.target_id)
			if player.get_animation(step.animation_name).loop_mode != Animation.LOOP_NONE:
				return _fail("A blocking animation step requires a non-looping clip.")
			player.play(step.animation_name)
			player.advance(0)
			var elapsed := 0.0
			while is_instance_valid(player) and player.is_playing():
				await get_tree().process_frame
				elapsed += get_process_delta_time()
				if _cancelled or elapsed > step.timeout:
					if is_instance_valid(player):
						player.stop()
					return _fail("Animation cancelled or timed out.")
			return is_instance_valid(player) and not _cancelled
		PSXStep.Kind.CHANGE_ROOM:
			var profile := PSXTransition.new()
			profile.duration = step.duration
			return await transition_room(step.room_path, step.spawn_id, profile)
		PSXStep.Kind.SET_FLAG:
			if step.flag_name == &"":
				return _fail("Flag name is empty.")
			set_flag(step.flag_name, step.flag_value)
		PSXStep.Kind.EVENT:
			if step.event_name == &"":
				return _fail("Event name is empty.")
			event_requested.emit(step.event_name, step.payload.duplicate(true))
		PSXStep.Kind.WAIT_FOR_FLAG:
			if step.flag_name == &"":
				return _fail("Flag name is empty.")
			var elapsed := 0.0
			while get_flag(step.flag_name) != step.flag_value:
				await get_tree().process_frame
				elapsed += get_process_delta_time()
				if _cancelled or elapsed > step.timeout:
					return _fail("Flag wait cancelled or timed out: " + step.flag_name)
	return not _cancelled

## A transition is atomic: cancellation completes its cover/reveal, then stops playback.
func transition_view(profile: PSXTransition, at_cover: Callable) -> bool:
	if transitions.busy: return _fail("Another transition is already running.")
	await transitions.cover(profile)
	if at_cover.is_valid(): at_cover.call()
	await transitions.reveal(profile)
	return not _cancelled

## Shared by timelines and future battle/room flows. Initial poses belong in on_loaded.
func transition_room(path: String, spawn_id: StringName = &"entry", profile: PSXTransition = null, on_covered: Callable = Callable(), on_loaded: Callable = Callable()) -> bool:
	if transitions.busy: return _fail("Another transition is already running.")
	if not ResourceLoader.exists(path, "PackedScene"): return _fail("Room does not exist: " + path)
	if profile == null: profile = PSXTransition.new()
	await transitions.cover(profile)
	if _cancelled:
		await transitions.reveal(profile)
		return false
	if on_covered.is_valid(): on_covered.call()
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		await transitions.reveal(profile)
		return _fail("Cannot load room: " + error_string(error))
	await get_tree().scene_changed
	var spawned := _spawn(spawn_id)
	if on_loaded.is_valid(): on_loaded.call()
	await transitions.reveal(profile)
	return spawned and not _cancelled

func _spawn(spawn_id: StringName) -> bool:
	if spawn_id == &"": return true
	var spawn := find_target(spawn_id)
	var actor := get_tree().get_first_node_in_group("psx_player")
	if spawn is Node2D and actor is Node2D:
		actor.global_transform = spawn.global_transform
	elif spawn is Node3D and actor is Node3D:
		actor.global_transform = spawn.global_transform
	else:
		return _fail("Spawn/player missing or dimensions do not match.")
	if actor.get("checkpoint") != null: actor.checkpoint = actor.global_position
	if actor.has_method("after_spawn"): actor.after_spawn()
	return true

func item_count(id: StringName) -> int:
	return int(inventory.get(id, 0))

## The parent timeline awaits this modal sequence; its clock and poses stay frozen.
func give_item(item: PSXItem, quantity: int = 1, grant_key: StringName = &"", presentation_scene: PackedScene = null) -> bool:
	if _item_busy: return _fail("An item presentation is already running.")
	if not running: _cancelled = false
	if item == null or item.id == &"" or quantity <= 0:
		return _fail("An item award needs an item ID and positive quantity.")
	if grant_key != &"" and granted_awards.has(grant_key): return true
	if not can_grant_item(item, quantity): return false
	var instance: Node = presentation_scene.instantiate() if presentation_scene != null else PSXItemPresentation.new()
	if not instance is PSXItemPresentation:
		instance.free()
		return _fail("Item presentation scene must have a PSXItemPresentation root.")
	item_presentation = instance
	_item_busy = true
	var was_locked := player_locked
	player_locked = true
	var dialogue_visible := _panel.visible
	_panel.hide()
	_item_layer.add_child(item_presentation)
	grant_item(item, quantity)
	if grant_key != &"": granted_awards[grant_key] = true
	item_granted.emit(item, quantity)
	await item_presentation.present(item, quantity)
	item_presentation_started.emit(item)
	while not item_presentation.accepted and not _cancelled:
		await get_tree().process_frame
	await item_presentation.dismiss()
	item_presentation.queue_free()
	item_presentation = null
	_item_busy = false
	_panel.visible = dialogue_visible and not _cancelled
	player_locked = was_locked
	item_presentation_finished.emit(item)
	return not _cancelled

func grant_item(item: PSXItem, quantity: int = 1) -> bool:
	if item == null or item.id == &"" or quantity <= 0: return false
	if not can_grant_item(item, quantity): return false
	item_catalog[item.id] = item
	inventory[item.id] = item_count(item.id) + quantity
	inventory_changed.emit(item.id, item_count(item.id))
	return true

func can_grant_item(item: PSXItem, quantity: int) -> bool:
	var actor := get_tree().get_first_node_in_group("psx_player")
	if actor != null and actor.get("inventory") != null and actor.inventory.has_method("can_accept"):
		return actor.inventory.can_accept(item, quantity)
	return true

func consume_item(id: StringName, quantity: int = 1) -> bool:
	if quantity <= 0 or item_count(id) < quantity: return false
	inventory[id] = item_count(id) - quantity
	inventory_changed.emit(id, item_count(id))
	return true

func enter_adventure_room(path: String, profile: PSXTransition = null) -> bool:
	if running or transitions.busy or _item_busy or saves.busy or saves.menu.is_open: return false
	_cancelled = false
	var previous_lock := player_locked
	var player := get_tree().get_first_node_in_group("psx_player")
	var previous_health := int(player.health.current) if player != null and player.get("health") != null else -1
	var previous_maximum := int(player.health.maximum) if previous_health > 0 else -1
	saves.capture_room()
	player_locked = true
	var success := await transition_room(path, &"entry", profile, Callable(), func():
		var incoming := get_tree().get_first_node_in_group("psx_player")
		if incoming != null and incoming.get("health") != null and previous_health > 0:
			incoming.health.maximum = previous_maximum
			incoming.health.current = mini(previous_health, incoming.health.maximum)
		saves.restore_room()
	)
	player_locked = previous_lock
	return success
