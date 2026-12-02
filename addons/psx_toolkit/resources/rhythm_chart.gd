@tool
class_name PSXRhythmChart
extends Resource
@export var title := "Neon Pulse"
@export var audio: AudioStream
@export_range(30, 300, 0.1) var bpm := 120.0
@export_range(2, 8) var lanes := 4
@export var beat_offset_seconds := 0.0
@export var notes: Array[PSXRhythmNote] = []
func seconds(beat: float) -> float: return beat_offset_seconds + beat * 60.0 / bpm
func validate() -> String:
	if audio == null or audio.get_length() <= 0: return "Assign a finite audio track."
	if bpm < 30 or bpm > 300 or lanes < 2 or lanes > 8: return "Choose 30-300 BPM and 2-8 lanes."
	for i in notes.size():
		var note := notes[i]
		if note == null or note.lane < 0 or note.lane >= lanes or note.beat < 0 or note.duration < 0 or seconds(note.beat) < 0 or seconds(note.beat+note.duration)+0.2 > audio.get_length(): return "Notes must fit the song and lane count."
		for j in range(i):
			var other := notes[j]
			if other.lane == note.lane and note.beat <= other.beat+other.duration and other.beat <= note.beat+note.duration: return "Notes in the same lane must not overlap."
	return ""
