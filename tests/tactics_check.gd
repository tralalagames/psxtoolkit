extends SceneTree
var psx: Node
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func frames(n: int) -> void:
	for i in n: await physics_frame
func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: print("PASS: ",label)
	else: failures += 1; push_error("FAIL: "+label)
func run() -> void:
	psx = root.get_node("PSX"); psx.saves.storage_root = "user://tactics-check/"+str(Time.get_ticks_usec())
	change_scene_to_file("res://examples/tactics/crossing.tscn"); await scene_changed; await frames(3)
	var stage: Node = current_scene; var hero: PSXTacticsPlayer = stage.hero; stage.set_process(false)
	check(stage.board.validate().is_empty() and hero.party.members.size()==3 and stage.units.size()==6,"Tactical battle composes a three-member RPG party and three enemies")
	check(psx.saves.save_slot(1,hero,"Before crossing").ok,"Tactical preparation screen supports shared save slots")
	check(stage.begin() and stage.active==2,"Fastest unit acts first")
	check(not psx.saves.save_slot(2,hero,"During battle").ok,"Unfinished tactical battle blocks checkpoint saves")
	var reachable: Dictionary = stage.paths(0)
	check(not reachable.has(Vector2i(3,3)) and not reachable.has(stage.units[1].cell),"Movement pathfinder avoids walls and occupied cells")
	stage.active=0; stage.moved=false; var origin: Vector2i = stage.units[0].cell
	check(stage.move_to(Vector2i(2,4)) and not stage.move_to(origin),"Each unit may move once per turn")
	stage.units[0].cell=Vector2i(4,1); stage.units[3].cell=Vector2i(5,1); stage.acted=false
	var before: int = stage.units[3].hp
	check(stage.act(3,stage.profile.attack) and stage.units[3].hp<before and not stage.act(3,stage.profile.attack),"Melee damages an adjacent enemy and consumes the action")
	stage.board.elevations[1*stage.board.width+5]=4; check(not stage.can_target(0,3,stage.profile.attack),"Climb restriction blocks melee across a high ledge"); stage.board.elevations[1*stage.board.width+5]=1
	stage.active=1; stage.units[1].cell=Vector2i(4,2); stage.acted=false; var spell: PSXRPGSkill=hero.party.skills(1)[0]; var mp: int=stage.units[1].mp
	check(stage.act(3,spell) and stage.units[1].mp==mp-spell.mp_cost,"Tactical skill uses RPG damage rules and spends party mana")
	stage.acted=false; stage.units[1].mp=0; check(not stage.act(4,spell),"Insufficient mana prevents casting")
	stage.units[1].mp=mp; stage.units[1].hp=10; var tonic: PSXItem=load("res://examples/tactics/tonic.tres"); var count:=hero.inventory.count(tonic.id)
	check(stage.act(1,tonic.behavior,tonic.id) and stage.units[1].hp>10 and hero.inventory.count(tonic.id)==count-1,"Targeted item heals a party unit and consumes one shared item")
	var restored: Dictionary=await psx.saves.load_slot(1); await frames(3); stage=current_scene; hero=stage.hero; stage.set_process(false)
	check(restored.ok and not stage.started and hero.inventory.count(&"tonic")==count,"Loading preparation restores party and inventory")
	stage.begin(); play_battle(stage)
	check(stage.finished and stage.won,"Complete crossing battle wins using movement, melee, skills and enemy turns")
	check(psx.get_flag(stage.clear_key()) and hero.party.members[0].level>1 and hero.inventory.count(&"rpg_gold")==65,"Victory grants experience, levels and currency once")
	var gold:=hero.inventory.count(&"rpg_gold"); stage.resolve_end(); check(hero.inventory.count(&"rpg_gold")==gold,"Rechecking victory cannot duplicate rewards")
	check(psx.saves.save_slot(2,hero,"Crossing secure").ok,"Completed tactical battle saves progression")
	await psx.enter_adventure_room(stage.next_scene,stage.profile.transition); await frames(3); stage=current_scene; stage.set_process(false); hero=stage.hero
	check(current_scene.name=="Citadel" and hero.party.members[0].level>1,"Next 3D board keeps party levels and gear")
	hero.party.rest(); stage.begin(); play_battle(stage)
	check(stage.finished and stage.won,"Citadel boss battle is playable to victory")
	var board: PSXTacticsBoard=stage.board.duplicate(true); board.enemy_cells[0]=board.party_cells[0]; check(not board.validate().is_empty(),"Board validation detects overlapping spawns")
	current_scene.queue_free(); await process_frame
	print("Tactics checks: %d passed, %d failed" % [checks-failures,failures]); quit(0 if failures==0 else 1)
func play_battle(stage: Node) -> void:
	for turn in 160:
		if stage.finished: return
		var active: int=stage.active
		if stage.units[active].member<0: stage.ai_turn(); stage.next_turn(); continue
		var enemies: Array[int]=[]
		for i in stage.units.size():
			if stage.units[i].member<0 and stage.units[i].hp>0: enemies.append(i)
		if enemies.is_empty(): stage.resolve_end(); return
		enemies.sort_custom(func(a,b): return stage.distance(stage.units[active].cell,stage.units[a].cell)<stage.distance(stage.units[active].cell,stage.units[b].cell))
		var target: int=enemies[0]; var best: Vector2i=stage.units[active].cell
		for cell in stage.paths(active):
			if stage.distance(cell,stage.units[target].cell)<stage.distance(best,stage.units[target].cell): best=cell
		stage.move_to(best)
		if stage.finished: return
		var skills: Array[PSXRPGSkill]=stage.hero.party.skills(stage.units[active].member)
		for skill in skills:
			if skill.effect==PSXRPGSkill.Effect.DAMAGE and stage.act(target,skill): break
		if not stage.acted: stage.act(target,stage.profile.attack)
		stage.next_turn()
