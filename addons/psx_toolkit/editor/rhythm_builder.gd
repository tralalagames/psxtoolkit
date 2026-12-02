@tool
extends RefCounted
const BASE = preload("res://addons/psx_toolkit/editor/session_builder.gd")
static func generate(folder: String, overwrite := false) -> Dictionary:
	if DirAccess.dir_exists_absolute(folder) and not overwrite: return {"error":ERR_ALREADY_EXISTS}
	var profile := PSXRhythmProfile.new(); profile.maximum_health = 16; profile.controls = PSXSideControls.new(); profile.entry_scene = folder+"/pulse.tscn"
	var keys := [KEY_D,KEY_F,KEY_J,KEY_K,KEY_S,KEY_L,KEY_A,KEY_SEMICOLON]; var buttons := [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_A,JOY_BUTTON_B]
	for lane in 8: profile.controls.bindings.append(BASE.binding("rh_lane_%d" % lane,"Lane %d" % (lane+1),keys[lane],buttons[lane]))
	var error := BASE.configure(profile,folder,"rhythm",false); profile = load(folder+"/rhythm_profile.tres")
	for second in [false,true]:
		var id := "afterglow" if second else "pulse"; var chart := PSXRhythmChart.new(); chart.title = "AFTERGLOW" if second else "NEON PULSE"; chart.bpm = 132 if second else 120
		var audio := synthesize(chart.bpm,48); error |= ResourceSaver.save(audio,folder+"/"+id+"_audio.tres"); chart.audio = load(folder+"/"+id+"_audio.tres")
		for beat in range(4,44):
			var note := PSXRhythmNote.new(); note.beat = beat; note.lane = (beat*3+beat/4)%4; note.duration = 1 if beat%8==4 else 0; chart.notes.append(note)
			if second and beat%4==2:
				var extra := PSXRhythmNote.new(); extra.beat = beat+0.5; extra.lane = (note.lane+2)%4; chart.notes.append(extra)
		error |= ResourceSaver.save(chart,folder+"/"+id+"_chart.tres")
		var room := Node2D.new(); room.name = id.capitalize(); room.set_script(load("res://addons/psx_toolkit/primers/rhythm/stage.gd")); room.profile = profile; room.chart = load(folder+"/"+id+"_chart.tres"); room.title = chart.title; room.stage_id = id; room.score_item = load(folder+"/score.tres"); room.next_scene = "" if second else folder+"/afterglow.tscn"; room.add_child(load(folder+"/player.tscn").instantiate()); BASE.entry(room,false)
		var camera := Camera2D.new(); camera.name = "Camera2D"; camera.position = Vector2(213,120); camera.set_meta("psx_id","room_camera"); room.add_child(camera)
		error |= BASE.SAVE._save(room,folder+"/"+id+".tscn")
	return {"error":error,"entry":profile.entry_scene}
## Original synthesized demo music, generated locally; no third-party audio.
static func synthesize(bpm: float, beats: int) -> AudioStreamWAV:
	var rate := 16000; var duration := (beats+2)*60/bpm; var data := PackedByteArray(); data.resize(int(duration*rate)*2)
	var melody := [261.63,329.63,392.0,440.0,392.0,329.63,293.66,329.63]
	for sample in data.size()/2:
		var seconds := float(sample)/rate; var beat := seconds*bpm/60; var phase := fposmod(beat,1); var note: float = melody[int(beat)%melody.size()]
		var kick := sin(TAU*(65*seconds+3*exp(-phase*20)))*exp(-phase*16)*0.27
		var tone := (1.0 if sin(TAU*note*seconds)>0 else -1.0)*0.09*exp(-phase*4)
		var bass := sin(TAU*note*0.25*seconds)*0.1
		var fade := minf(1,minf(seconds*4,(duration-seconds)*3))
		data.encode_s16(sample*2,int(clampf((kick+tone+bass)*fade,-1,1)*32767))
	var stream := AudioStreamWAV.new(); stream.format = AudioStreamWAV.FORMAT_16_BITS; stream.mix_rate = rate; stream.data = data; return stream
