extends SceneTree
var psx: Node
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func frames(n: int) -> void:
	for i in n: await physics_frame
func check(ok: bool,label: String) -> void:
	checks+=1
	if ok: print("PASS: ",label)
	else: failures+=1; push_error("FAIL: "+label)
func run() -> void:
	psx=root.get_node("PSX"); psx.saves.storage_root="user://session-genres/"+str(Time.get_ticks_usec())
	for dimension in ["2d","3d"]:
		change_scene_to_file("res://examples/rail_shooter_"+dimension+"/route.tscn"); await scene_changed; await frames(3)
		var stage: Node=current_scene; stage.set_process(false); stage.targets.clear(); var hero: PSXSessionPlayer=stage.hero
		check(psx.saves.save_slot(1,hero,"Ready").ok,dimension+" rail checkpoint saves")
		check(stage.begin(),dimension+" rail stage begins"); stage.hud.panel.hide()
		check(not psx.saves.save_slot(2,hero,"Active").ok,dimension+" active rail stage rejects checkpoint saves")
		var target:=PSXRailTarget.new(); target.location=Vector3(0.5,0.45,10); target.hit_points=2; target.lifetime=100; target.attack_delay=1
		stage.spawn_target(target,99); await frames(3); stage.aim=stage.screen_position(stage.live[0])
		check(stage.fire() and stage.live[0].hp==1 and stage.magazine==5,dimension+" aimed shot hits target and spends ammunition")
		check(not stage.fire(),dimension+" fire rate prevents repeated instant shots")
		stage.fire_left=0; stage.fire(); check(stage.score==100 and stage.combo==1,dimension+" target defeat grants score and combo")
		check(stage.reload() and not stage.fire(),dimension+" reload blocks firing"); stage._process(1.1); check(stage.magazine==6,dimension+" reload completes on its timer")
		var civilian:=PSXRailTarget.new(); civilian.civilian=true; civilian.location=Vector3(0.4,0.45,10); civilian.lifetime=100; stage.spawn_target(civilian,100); await frames(3); stage.aim=stage.screen_position(stage.live[-1]); stage.fire_left=0; hero.health.invulnerability=0; var hp:=hero.health.current; stage.fire()
		check(stage.score==0 and hero.health.current==hp-1,dimension+" civilian hit penalizes score and life")
		stage.spawn_target(target,101); await frames(2); stage.live[-1].attack_at=stage.elapsed+0.1; hp=hero.health.current; hero.health.invulnerability=0; Input.action_press("rs_cover"); stage._process(0.2)
		check(stage.cover and hero.health.current==hp and not stage.fire(),dimension+" cover blocks hostile fire and player firing"); Input.action_release("rs_cover")
		stage.profile.mode=1; stage.live[-1].danger=stage.ship; stage.live[-1].attack_at=stage.elapsed+0.3; Input.action_press("rs_right"); stage._process(0.4); Input.action_release("rs_right")
		check(hero.health.current==hp and stage.ship.x>240,dimension+" rail flight dodges a telegraphed attack")
		var start: Vector3=stage.route_position; stage.elapsed=15; stage.update_route(); check(stage.route_position.distance_to(start)>1,dimension+" camera route advances through its authored path")
		stage.hud.toggle_pause(); var time: float=stage.elapsed; stage._process(1); check(stage.elapsed==time and not stage.fire(),dimension+" pause freezes route and combat"); stage.hud.toggle_pause()
		stage.score=450; stage.best_combo=4; stage.finish(true); check(psx.saves.save_slot(2,hero,"Route clear").ok,dimension+" completed rail stage saves records")
		var loaded: Dictionary=await psx.saves.load_slot(2); await frames(2); stage=current_scene
		check(loaded.ok and stage.finished and stage.won and stage.score==450,dimension+" load restores result and Continue menu")
		stage.retry(); check(not stage.finished and not stage.started and stage.magazine==6,dimension+" replay resets the run while retaining records")
		stage.begin(); stage.score=400; stage.finish(true); check(stage.hero.inventory.count(&"score")==450,dimension+" replay cannot farm duplicate best-score rewards")
		await psx.enter_adventure_room(stage.next_scene,stage.profile.transition); await frames(2); check(current_scene.name=="Tower",dimension+" next rail stage uses shared transition")
	change_scene_to_file("res://examples/rhythm/pulse.tscn"); await scene_changed; await frames(3)
	var stage: Node=current_scene; stage.set_process(false)
	check(stage.chart.validate().is_empty() and stage.chart.audio.get_length()>20,"Original rhythm song and chart validate")
	check(stage.begin(),"Rhythm stage starts real audio playback"); stage.audio.stream_paused=true; stage.hud.panel.hide()
	var note: PSXRhythmNote=stage.chart.notes[0]; var at: float=stage.chart.seconds(note.beat)
	check(stage.press(note.lane,at)=="PERFECT" and stage.score==1000,"Exact beat earns perfect timing judgment")
	check(stage.press(note.lane,at)=="","Held input cannot hit the same note twice")
	stage.advance(stage.chart.seconds(note.beat+note.duration)); stage.release(note.lane,stage.chart.seconds(note.beat+note.duration)); check(stage.score==1250 and stage.states[0]==2,"Holding through the tail grants the hold bonus once")
	note=stage.chart.notes[1]; at=stage.chart.seconds(note.beat); check(stage.press(note.lane,at+0.07)=="GOOD","Timing window distinguishes a good hit"); stage.release(note.lane,at+0.07)
	note=stage.chart.notes[2]; at=stage.chart.seconds(note.beat); check(stage.press(note.lane,at+0.13)=="LATE / EARLY","Outer timing window awards a weaker judgment"); stage.release(note.lane,at+0.13)
	var hp: int=stage.hero.health.current; stage.advance(stage.chart.seconds(stage.chart.notes[3].beat)+0.2); check(stage.combo==0 and stage.hero.health.current==hp-1,"Miss breaks the combo and reduces life")
	stage.retry(); stage.set_process(false); stage.begin(); stage.audio.stream_paused=true; note=stage.chart.notes[0]; at=stage.chart.seconds(note.beat); stage.press(note.lane,at); stage.release(note.lane,at+0.1); check(stage.states[0]==3,"Releasing a hold early marks it missed")
	stage.hud.toggle_pause(); var score: int=stage.score; check(stage.press(1,4)=="" and stage.score==score,"Paused rhythm input cannot score"); stage.hud.toggle_pause()
	stage.retry(); stage.set_process(false); stage.begin(); stage.audio.stream_paused=true
	for n in stage.chart.notes:
		var time: float=stage.chart.seconds(n.beat); stage.press(n.lane,time)
		if n.duration>0: stage.advance(stage.chart.seconds(n.beat+n.duration))
		stage.release(n.lane,stage.chart.seconds(n.beat+n.duration))
	stage.song_ended(); check(stage.finished and stage.won and stage.grade()=="S" and stage.accuracy()==1,"Perfect chart playthrough earns an S rank")
	check(psx.saves.save_slot(1,stage.hero,"Pulse mastered").ok,"Rhythm result uses shared save slots")
	var loaded: Dictionary=await psx.saves.load_slot(1); await frames(2); stage=current_scene; check(loaded.ok and stage.finished and stage.score>40000,"Loading rhythm save restores best score and result screen")
	await psx.enter_adventure_room(stage.next_scene,stage.profile.transition); await frames(2); check(current_scene.name=="Afterglow" and current_scene.chart.validate().is_empty(),"Second rhythm song has its own valid chart")
	current_scene.queue_free(); await process_frame
	print("Session genre checks: %d passed, %d failed" % [checks-failures,failures]); quit(0 if failures==0 else 1)

