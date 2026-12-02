extends Node2D
@export var profile: PSXRhythmProfile
@export var chart: PSXRhythmChart
@export var title := "NEON PULSE"
@export var stage_id := "pulse"
@export var score_item: PSXItem
@export_file("*.tscn") var next_scene := ""
var hero: PSXSessionPlayer
var audio: AudioStreamPlayer
var hud: CanvasLayer
var started := false
var finished := false
var won := false
var clock := 0.0
var score := 0
var combo := 0
var best_combo := 0
var judged := 0
var states: Array[int] = [] # pending, holding, completed, missed
var held := {}
var judgement := ""
var judgement_left := 0.0
func _enter_tree() -> void: get_node("/root/PSX").saves.select_game(profile.save_profile)
func _ready() -> void:
	hero = $Player; states.resize(chart.notes.size()); states.fill(0)
	audio = AudioStreamPlayer.new(); audio.stream = chart.audio; audio.finished.connect(song_ended); add_child(audio)
	hud = preload("res://addons/psx_toolkit/primers/session/hud.gd").new(); hud.name = "HUD"; add_child(hud)
	if get_node("/root/PSX").get_flag(StringName("session:"+stage_id+":clear")):
		finished = true; won = true; var record: Dictionary = get_node("/root/PSX").game_state.get("sessions",{}).get(stage_id,{"score":0,"combo":0}); score = int(record.score); best_combo = int(record.combo); hud.show_result(true)
func begin() -> bool:
	if started or finished: return false
	var error := chart.validate()
	if not error.is_empty(): judgement = error; queue_redraw(); return false
	if profile.perfect_window > profile.good_window or profile.good_window > profile.hit_window: judgement = "Timing windows must increase."; return false
	started = true; clock = 0; audio.play(); return true
func can_save() -> bool: return not started or finished
func song_time() -> float: return maxf(0,audio.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())
func _process(delta: float) -> void:
	if not started or finished: return
	audio.stream_paused = get_node("/root/PSX").player_locked
	if audio.stream_paused: return
	clock = maxf(clock,song_time()); advance(clock + profile.input_offset_ms/1000.0)
	judgement_left = maxf(0,judgement_left-delta)
	if judgement_left == 0: judgement = ""
	queue_redraw()
func advance(at: float) -> void:
	for i in chart.notes.size():
		if finished: return
		var note := chart.notes[i]; var start := chart.seconds(note.beat); var end := chart.seconds(note.beat+note.duration)
		if states[i] == 0 and at > start+profile.hit_window: miss(i)
		elif states[i] == 1 and not held.get(note.lane,false): miss(i)
		elif states[i] == 1 and at >= end-profile.perfect_window:
			states[i] = 2; score += 250; judgement = "HOLD COMPLETE"; judgement_left = 0.6
func press(lane: int, at: float) -> String:
	if not started or finished or get_node("/root/PSX").player_locked or held.get(lane,false): return ""
	held[lane] = true
	var closest := profile.hit_window+0.00001; var selected := -1
	for i in chart.notes.size():
		var note := chart.notes[i]; var difference := absf(at-chart.seconds(note.beat))
		if note.lane == lane and states[i] == 0 and difference <= profile.hit_window and difference < closest: closest = difference; selected = i
	if selected < 0: return ""
	states[selected] = 1 if chart.notes[selected].duration > 0 else 2
	var points := 1000 if closest <= profile.perfect_window else (600 if closest <= profile.good_window else 300)
	score += points; judged += 1; combo += 1; best_combo = maxi(best_combo,combo)
	judgement = "PERFECT" if points == 1000 else ("GOOD" if points == 600 else "LATE / EARLY"); judgement_left = 0.7; queue_redraw(); return judgement
func release(lane: int, at: float) -> void:
	held[lane] = false
	if get_node("/root/PSX").player_locked: return
	for i in chart.notes.size():
		if chart.notes[i].lane == lane and states[i] == 1:
			if at < chart.seconds(chart.notes[i].beat+chart.notes[i].duration)-profile.good_window: miss(i)
			else: states[i] = 2; score += 250
func miss(index: int) -> void:
	if states[index] in [2,3]: return
	states[index] = 3; combo = 0; judgement = "MISS"; judgement_left = 0.7; hero.health.invulnerability = 0; hero.receive_hit(profile.miss_damage)
func song_ended() -> void:
	if not started or finished: return
	advance(chart.audio.get_length()+profile.hit_window)
	finish(not hero.dead)
func accuracy() -> float:
	var possible := 0
	for note in chart.notes: possible += 1250 if note.duration > 0 else 1000
	return float(score)/maxi(1,possible)
func grade() -> String: return "S" if accuracy() >= 0.95 else ("A" if accuracy() >= 0.85 else ("B" if accuracy() >= 0.7 else "C"))
func finish(success: bool) -> void:
	if finished: return
	finished = true; won = success; audio.stop()
	if success:
		var psx := get_node("/root/PSX")
		if not psx.game_state.has("sessions"): psx.game_state.sessions = {}
		var previous: Dictionary = psx.game_state.sessions.get(stage_id,{"score":0,"combo":0})
		hero.inventory.grant(score_item,maxi(0,score-int(previous.score))); psx.game_state.sessions[stage_id] = {"score":maxi(score,int(previous.score)),"combo":maxi(best_combo,int(previous.combo))}; psx.set_flag(StringName("session:"+stage_id+":clear"),true)
	judgement = "GRADE " + grade(); hud.show_result(success); queue_redraw()
func retry() -> void:
	get_node("/root/PSX").player_locked = false; audio.stop(); audio.stream_paused = false; started = false; finished = false; won = false; clock = 0; score = 0; combo = 0; best_combo = 0; judged = 0; states.fill(0); held.clear(); judgement = ""; hero.dead = false; hero.health.current = hero.health.maximum; hero.health.invulnerability = 0; hud.show_ready(); queue_redraw()
func status_text() -> String: return "%s  LIFE %d/%d  SCORE %d\nCOMBO %d / BEST %d  %s" % [title,hero.health.current,hero.health.maximum,score,combo,best_combo,judgement]
func hint_text() -> String: return "D F J K / D-pad L D U R  |  Hold long notes  |  Esc/Start: pause"
func _input(event: InputEvent) -> void:
	if not started or finished or event.is_echo(): return
	if get_node("/root/PSX").player_locked:
		for lane in chart.lanes:
			if event.is_action_released(StringName("rh_lane_%d" % lane)): held[lane] = false
		return
	for lane in chart.lanes:
		var action := StringName("rh_lane_%d" % lane)
		if event.is_action_pressed(action): press(lane,song_time()+profile.input_offset_ms/1000.0); get_viewport().set_input_as_handled()
		elif event.is_action_released(action): release(lane,song_time()+profile.input_offset_ms/1000.0); get_viewport().set_input_as_handled()
func _draw() -> void:
	draw_rect(Rect2(0,0,426,240),Color("151d32"))
	var width := 260.0/chart.lanes
	for lane in chart.lanes:
		var x := 83+lane*width
		draw_rect(Rect2(x,42,width-2,170),Color("27334d") if not held.get(lane,false) else Color("4c6680"))
		draw_rect(Rect2(x+4,184,width-10,5),Color("dfcba0"))
	for i in chart.notes.size():
		if i >= states.size() or states[i] in [2,3]: continue
		var note := chart.notes[i]; var y := 186-(chart.seconds(note.beat)-clock)*profile.note_speed
		var end_y := y-note.duration*60/chart.bpm*profile.note_speed
		if y < 40 or end_y > 212: continue
		var x := 83+note.lane*width+6
		if note.duration > 0: draw_rect(Rect2(x+width*0.2,maxf(42,end_y),width*0.4,maxf(0,minf(y,186)-maxf(42,end_y))),Color("638c9a"))
		if states[i] == 0 and y <= 212: draw_rect(Rect2(x,y-4,width-14,8),Color("9edecf"))
