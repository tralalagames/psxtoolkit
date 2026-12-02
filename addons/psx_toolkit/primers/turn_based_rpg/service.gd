extends Node
signal battle_started(model: PSXRPGBattle)
signal battle_finished(outcome: String)
var battle: PSXRPGBattle
var ui: CanvasLayer
var actor: Node
var busy := false
func enter(profile: PSXRPGProfile, path := "") -> bool:
	var psx := get_parent()
	if busy or psx.player_locked or psx.running or psx._item_busy or psx.saves.busy or psx.transitions.busy or not profile.validate().is_empty(): return false
	var destination := path if not path.is_empty() else profile.entry_scene
	if not ResourceLoader.exists(destination, "PackedScene"): return false
	psx.saves.capture_room()
	psx.saves.select_game(profile.save_profile)
	psx.player_locked = true
	var transition := PSXTransition.new()
	transition.duration = 0.35
	var success: bool = await psx.transition_room(destination, &"entry", transition, Callable(), func(): psx.saves.restore_room())
	psx.player_locked = false
	return success
func start(owner_actor: Node, encounter: PSXRPGEncounter) -> bool:
	var psx := get_parent()
	if busy or psx.player_locked or psx.running or psx.saves.busy or psx.transitions.busy or encounter == null or encounter.enemies.is_empty(): return false
	if encounter.enemies.size() > 4 or encounter.enemies.has(null): return false
	if not encounter.repeatable and psx.get_flag(encounter.defeated_flag()): return false
	for key in encounter.required_flags:
		if not psx.get_flag(key): return false
	if owner_actor.health.current <= 0: return false
	var candidate: Node = owner_actor.profile.battle_scene.instantiate() if owner_actor.profile.battle_scene != null else PSXRPGBattle.new()
	if not candidate is PSXRPGBattle:
		candidate.free()
		owner_actor.message.emit("Battle Scene must have a PSXRPGBattle root.")
		return false
	busy = true
	actor = owner_actor
	actor.prepare_save_menu()
	psx.player_locked = true
	var transition: PSXTransition = encounter.transition if encounter.transition != null else actor.profile.transition
	await psx.transitions.cover(transition)
	battle = candidate
	add_child(battle)
	battle.setup(actor, encounter)
	ui = preload("res://addons/psx_toolkit/primers/turn_based_rpg/battle_ui.gd").new()
	ui.service = self
	ui.model = battle
	add_child(ui)
	await get_tree().process_frame
	await psx.transitions.reveal(transition)
	ui.ready_for_input = true
	ui.refresh()
	battle_started.emit(battle)
	return true
func finish() -> bool:
	if battle == null or battle.phase != PSXRPGBattle.Phase.RESULT or not ui.ready_for_input: return false
	ui.ready_for_input = false
	var result := battle.outcome
	var psx := get_parent()
	var transition := PSXTransition.new()
	transition.duration = 0.4
	await psx.transitions.cover(transition)
	if result == "defeat":
		actor.party.rest()
		actor.global_position = actor.checkpoint
		actor.after_spawn()
	actor.party.sync_health()
	ui.free()
	ui = null
	battle.free()
	battle = null
	await psx.transitions.reveal(transition)
	actor.release_required = true
	psx.player_locked = false
	busy = false
	battle_finished.emit(result)
	return true

## Release a live encounter when leaving the game after its current fade.
func leave_battle() -> void:
	if is_instance_valid(ui): ui.queue_free()
	if is_instance_valid(battle): battle.queue_free()
	ui = null
	battle = null
	actor = null
	busy = false
