extends Node3D
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
@export var profile: PSXTacticsProfile
@export var board: PSXTacticsBoard
@export var title := "ASHEN CROSSING"
@export var battle_id := "crossing"
@export_file("*.tscn") var next_scene := ""
var hero: PSXTacticsPlayer
var units: Array[Dictionary] = []
var order: Array[int] = []
var active := -1
var round_number := 0
var moved := false
var acted := false
var started := false
var finished := false
var won := false
var ai_clock := 0.0
var cursor := Vector2i(1,4)
var mode := "move"
var selected_skill: PSXRPGSkill
var selected_item: StringName
var tiles := {}
var models: Array[Node3D] = []
var hud: CanvasLayer
var notice := "Prepare equipment, then Begin battle."
func _enter_tree() -> void: get_node("/root/PSX").saves.select_game(profile.save_profile)
func _ready() -> void:
	hero = $Player
	for y in board.depth:
		for x in board.width:
			var cell := Vector2i(x,y); var mesh := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(profile.tile_size * 0.96, 0.25 + board.height_at(cell) * profile.height_step, profile.tile_size * 0.96); mesh.mesh = box; mesh.position = world(cell) - Vector3.UP * box.size.y / 2; add_child(mesh)
			var material := StandardMaterial3D.new(); material.albedo_color = Color("444652") if cell in board.blocked else Color("727d78"); mesh.material_override = material; tiles[cell] = mesh
	for i in hero.party.members.size(): add_unit(hero.party.definition(i), board.party_cells[i] if i < board.party_cells.size() else Vector2i(i,board.depth-1), i)
	for i in mini(board.enemies.size(),board.enemy_cells.size()):
		if board.enemies[i] != null: add_unit(board.enemies[i], board.enemy_cells[i], -1)
	finished = get_node("/root/PSX").get_flag(clear_key()); won = finished
	hud = preload("res://addons/psx_toolkit/primers/tactics/hud.gd").new(); hud.name = "HUD"; add_child(hud)
	var bag := preload("res://addons/psx_toolkit/primers/tactics/inventory_ui.gd").new(); bag.actor = hero; bag.toggle_action = &"pf_inventory"; add_child(bag)
	refresh()
func clear_key() -> StringName: return StringName("tactics:" + battle_id + ":clear")
func world(cell: Vector2i) -> Vector3: return Vector3((cell.x - (board.width-1)*0.5)*profile.tile_size, board.height_at(cell)*profile.height_step, (cell.y-(board.depth-1)*0.5)*profile.tile_size)
func add_unit(definition: PSXRPGCharacter, cell: Vector2i, member: int) -> void:
	var stats := definition.stats(1) if member < 0 else hero.party.stats(member)
	units.append({"definition": definition, "cell": cell, "member": member, "hp": stats.hp if member < 0 else hero.party.members[member].hp, "mp": stats.mp if member < 0 else hero.party.members[member].mp, "guard": false})
	var model: Node3D = definition.model.instantiate() if definition.model != null else ART.character(definition); add_child(model); models.append(model)
func stats(index: int) -> Dictionary: return hero.party.stats(units[index].member) if units[index].member >= 0 else units[index].definition.stats(1)
func job(index: int) -> PSXTacticsJob: return profile.job(units[index].member) if units[index].member >= 0 else profile.enemy_job
func occupied(cell: Vector2i, except := -1) -> bool:
	for i in units.size():
		if i != except and units[i].hp > 0 and units[i].cell == cell: return true
	return false
func paths(index: int) -> Dictionary:
	var origin: Vector2i = units[index].cell; var result := {origin: [origin]}; var queue: Array[Vector2i] = [origin]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if result[cell].size() > job(index).movement: continue
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + direction
			if not board.inside(next) or next in board.blocked or result.has(next) or occupied(next,index) or abs(board.height_at(next)-board.height_at(cell)) > job(index).climb: continue
			result[next] = result[cell] + [next]; queue.append(next)
	return result
func distance(a: Vector2i, b: Vector2i) -> int: return absi(a.x-b.x)+absi(a.y-b.y)
func can_target(source: int, target: int, skill: PSXRPGSkill) -> bool:
	if source < 0 or target < 0 or target >= units.size() or source >= units.size() or units[source].hp <= 0: return false
	var ally: bool = (units[source].member >= 0) == (units[target].member >= 0)
	if skill.target == PSXRPGSkill.Target.SELF and source != target: return false
	if skill.effect == PSXRPGSkill.Effect.DAMAGE and (ally or units[target].hp <= 0): return false
	if skill.effect != PSXRPGSkill.Effect.DAMAGE and not ally: return false
	if skill.effect == PSXRPGSkill.Effect.REVIVE:
		if units[target].hp > 0 or occupied(units[target].cell, target): return false
	elif units[target].hp <= 0: return false
	var reach: int = job(source).attack_range if skill == profile.attack else job(source).skill_range
	if distance(units[source].cell,units[target].cell) > reach: return false
	# Raised walls obstruct straight shots; melee also respects climb height.
	if skill == profile.attack and reach == 1 and abs(board.height_at(units[source].cell)-board.height_at(units[target].cell)) > job(source).climb: return false
	var from: Vector2 = Vector2(units[source].cell); var to: Vector2 = Vector2(units[target].cell)
	var steps := maxi(absi(int(to.x-from.x)), absi(int(to.y-from.y))) * 4
	for step in range(1,steps):
		var cell := Vector2i(from.lerp(to, float(step)/steps).round())
		if cell in board.blocked: return false
	return true
func begin() -> bool:
	if started or finished: return false
	if not profile.validate().is_empty(): notice = "; ".join(profile.validate()); refresh(); return false
	if not board.validate().is_empty(): notice = board.validate(); refresh(); return false
	if hero.party.members.all(func(member): return member.hp <= 0): return false
	for i in units.size():
		if units[i].member >= 0: units[i].hp = hero.party.members[units[i].member].hp; units[i].mp = hero.party.members[units[i].member].mp
	started = true; next_turn(); return true
func next_turn() -> void:
	if resolve_end(): return
	if order.is_empty():
		round_number += 1
		for i in units.size():
			if units[i].hp > 0: order.append(i)
		order.sort_custom(func(a,b): return stats(a).speed > stats(b).speed if stats(a).speed != stats(b).speed else a < b)
	active = order.pop_front()
	if units[active].hp <= 0: next_turn(); return
	units[active].guard = false; moved = false; acted = false; cursor = units[active].cell; mode = "move"; selected_skill = null; selected_item = &""; ai_clock = profile.turn_delay; notice = units[active].definition.title + "'s turn"; refresh()
func player_turn() -> bool: return started and not finished and active >= 0 and units[active].member >= 0 and not get_node("/root/PSX").player_locked
func move_to(cell: Vector2i) -> bool:
	if active < 0 or moved or finished or get_node("/root/PSX").player_locked: return false
	var reachable := paths(active)
	if not reachable.has(cell): return false
	units[active].cell = cell; moved = true; cursor = cell; refresh(); resolve_end(); return true
func act(target: int, skill: PSXRPGSkill, item_id: StringName = &"") -> bool:
	if active < 0 or acted or finished or get_node("/root/PSX").player_locked or skill == null or not can_target(active,target,skill): return false
	if item_id != &"":
		var item: PSXItem = hero.inventory.catalog().get(item_id)
		if item == null or item.behavior != skill or not hero.inventory.consume(item_id): return false
	else:
		if units[active].mp < skill.mp_cost: return false
		units[active].mp -= skill.mp_cost
	var targets: Array[int] = [target]
	if skill.target in [PSXRPGSkill.Target.ALL_ALLIES, PSXRPGSkill.Target.ALL_ENEMIES]:
		targets.clear()
		for i in units.size():
			if can_target(active,i,skill): targets.append(i)
	for index in targets:
		var amount := profile.rules.amount(stats(active),stats(index),skill,units[index].guard,units[index].definition.weakness)
		if skill.effect == PSXRPGSkill.Effect.DAMAGE:
			if board.height_at(units[active].cell) > board.height_at(units[index].cell): amount += job(active).height_advantage_bonus
			units[index].hp = maxi(0,int(units[index].hp)-amount)
		elif skill.effect in [PSXRPGSkill.Effect.HEAL, PSXRPGSkill.Effect.REVIVE]: units[index].hp = mini(stats(index).hp,int(units[index].hp)+amount)
		elif skill.effect == PSXRPGSkill.Effect.RESTORE_MP: units[index].mp = mini(stats(index).mp,int(units[index].mp)+amount)
		elif skill.effect == PSXRPGSkill.Effect.GUARD: units[index].guard = true
	acted = true; notice = skill.title + " / " + units[target].definition.title; sync_party(); refresh(); resolve_end(); return true
func sync_party() -> void:
	for unit in units:
		if unit.member >= 0: hero.party.members[unit.member].hp = unit.hp; hero.party.members[unit.member].mp = unit.mp
	hero.party.sync_health()
func resolve_end() -> bool:
	if not started or finished: return finished
	var allies := units.filter(func(u): return u.member >= 0 and u.hp > 0)
	var enemies := units.filter(func(u): return u.member < 0 and u.hp > 0)
	won = enemies.is_empty() or (board.objective == 1 and allies.any(func(u): return u.cell == board.objective_cell))
	if not won and not allies.is_empty(): return false
	finished = true; sync_party()
	if won and not get_node("/root/PSX").get_flag(clear_key()):
		get_node("/root/PSX").set_flag(clear_key(),true); hero.party.grant_xp(board.reward_xp); hero.inventory.grant(profile.currency,board.reward_gold)
	notice = "VICTORY / Rewards awarded" if won else "DEFEAT / Retry or load a checkpoint"; refresh(); return true
func _process(delta: float) -> void:
	if not started or finished or get_node("/root/PSX").player_locked or units[active].member >= 0: return
	ai_clock -= delta
	if ai_clock > 0: return
	ai_turn(); next_turn()
func ai_turn() -> void:
	var targets: Array[int] = []
	for i in units.size():
		if units[i].member >= 0 and units[i].hp > 0: targets.append(i)
	if targets.is_empty(): return
	targets.sort_custom(func(a,b): return distance(units[active].cell,units[a].cell) < distance(units[active].cell,units[b].cell))
	var target := targets[0]; var best: Vector2i = units[active].cell
	for cell in paths(active):
		if distance(cell,units[target].cell) < distance(best,units[target].cell): best = cell
	move_to(best)
	if not act(target,profile.attack): units[active].guard = true
func refresh() -> void:
	for i in models.size(): models[i].position = world(units[i].cell); models[i].visible = units[i].hp > 0 and not (finished and won and units[i].member < 0)
	var reachable := paths(active) if player_turn() and not moved and mode == "move" else {}
	for cell in tiles:
		var color := Color("444652") if cell in board.blocked else (Color("647969") if (cell.x+cell.y)%2==0 else Color("77877a"))
		if reachable.has(cell): color = Color("4087a5")
		if mode == "target" and selected_skill != null and player_turn():
			for i in units.size():
				if units[i].cell == cell and can_target(active,i,selected_skill): color = Color("b67366")
		if board.objective == 1 and cell == board.objective_cell: color = Color("b89d53")
		if cell == cursor: color = Color("e4d99a")
		tiles[cell].material_override.albedo_color = color
	if hud != null: hud.refresh()
func confirm_cell() -> void:
	if not player_turn(): return
	if mode == "move": move_to(cursor)
	elif selected_skill != null:
		for i in units.size():
			if units[i].cell == cursor and act(i,selected_skill,selected_item): break
func _unhandled_input(event: InputEvent) -> void:
	if not player_turn() or event.is_echo(): return
	for row in [["pf_left",Vector2i.LEFT],["pf_right",Vector2i.RIGHT],["pf_up",Vector2i.UP],["pf_down",Vector2i.DOWN]]:
		if event.is_action_pressed(row[0]): cursor = (cursor + row[1]).clamp(Vector2i.ZERO,Vector2i(board.width-1,board.depth-1)); refresh(); get_viewport().set_input_as_handled(); return
	if event.is_action_pressed("pf_jump") or event.is_action_pressed("pf_interact"): confirm_cell(); get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var nearest := 26.0; var camera := get_viewport().get_camera_3d()
		for cell in tiles:
			var d := camera.unproject_position(world(cell)).distance_to(event.position)
			if d < nearest: nearest = d; cursor = cell
		if nearest < 26: confirm_cell(); refresh()
func retry() -> void:
	hero.party.rest(); get_tree().reload_current_scene()
