extends SceneTree
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,label: String) -> void:
	if ok: print("PASS: ",label)
	else: failures+=1; push_error("FAIL: "+label)
func run() -> void:
	change_scene_to_file("res://examples/rhythm/pulse.tscn"); await scene_changed
	var stage: Node=current_scene; stage.hud.start(); await create_timer(0.4).timeout
	check(stage.audio.playing and stage.clock>0.15 and stage.clock<0.8,"Rhythm clock follows actual audio playback")
	stage.hud.toggle_pause(); await process_frame; await process_frame; var at: float=stage.clock; await create_timer(0.25).timeout
	check(stage.audio.stream_paused and stage.clock==at,"Pause freezes both audio and the note clock")
	stage.hud.toggle_pause(); await create_timer(0.2).timeout; check(not stage.audio.stream_paused and stage.clock>at+0.1,"Resume continues audio and chart together")
	var note: PSXRhythmNote=stage.chart.notes[0]; stage.profile.input_offset_ms=75
	while stage.song_time()<stage.chart.seconds(note.beat)-0.075: await process_frame
	var event:=InputEventAction.new(); event.action=StringName("rh_lane_%d" % note.lane); event.pressed=true; Input.parse_input_event(event); Input.flush_buffered_events(); await process_frame
	check(stage.score==1000,"Remappable lane input applies calibration offset against the audio clock")
	event.pressed=false; Input.parse_input_event(event); Input.flush_buffered_events()
	stage.audio.stop(); await create_timer(0.1).timeout; current_scene.queue_free(); await process_frame; await process_frame; print("Rhythm clock checks: ","PASS" if failures==0 else "FAIL"); quit(0 if failures==0 else 1)

