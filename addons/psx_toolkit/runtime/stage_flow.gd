extends Node
## A persistent scene handoff shared by stage-based and exploration worlds.
var busy := false
func enter(world: PSXStageWorld, id: StringName, spawn: StringName = &"entry", map_selection: StringName = &"") -> bool:
	var psx := get_parent()
	if busy or psx.running or psx.player_locked or psx.transitions.busy or psx.saves.menu.is_open: return false
	var entry := world.node(id)
	if entry == null or not world.allowed(entry.required_flags, psx): return false
	var room := get_tree().current_scene
	if world.exploration and room != null and room.get("world") == world and room.get("stage_id") != null and room.stage_id != id:
		if not world.connection_open(room.stage_id, id, psx): return false
	var path := world.map_scene if entry.save_point else entry.scene_path
	if not ResourceLoader.exists(path, "PackedScene"): return false
	busy = true
	psx.saves.capture_room()
	var same_game: bool = psx.saves.profile.game_id == world.save_profile.game_id
	psx.saves.select_game(world.save_profile)
	world.select(map_selection if map_selection != &"" else id, psx)
	var actor := get_tree().get_first_node_in_group("psx_player")
	var hp := int(actor.health.current) if actor != null and actor.get("health") != null and same_game else -1
	var maximum := int(actor.health.maximum) if hp > 0 else -1
	psx._cancelled = false
	psx.player_locked = true
	var transition := PSXTransition.new()
	transition.duration = 0.3
	var success: bool = await psx.transition_room(path, spawn, transition, Callable(), func():
		var incoming := get_tree().get_first_node_in_group("psx_player")
		if incoming != null and incoming.get("health") != null and hp > 0:
			incoming.health.maximum = maximum
			incoming.health.current = mini(hp, maximum)
		psx.saves.restore_room()
	)
	psx.player_locked = false
	busy = false
	return success
func return_to_map(world: PSXStageWorld) -> bool:
	var psx := get_parent()
	if world.exploration: return false
	var current := world.selected(psx)
	# Keep the completed stage selected on return; the camp scene hosts the map.
	return await enter(world, world.start, &"", current)
func complete(world: PSXStageWorld, id: StringName, secret := false) -> bool:
	var psx := get_parent()
	if busy or psx.player_locked: return false
	psx.set_flag(world.flag(id, "secret" if secret else "clear"), true)
	return await return_to_map(world)
