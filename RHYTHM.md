# Rhythm Game primer

Choose **PSX Toolkit → New game → Rhythm Game**. Include the playable example for two original synthesized songs, Neon Pulse and Afterglow, or start with a blank chart. Open `examples/rhythm/pulse.tscn` and press F6 to try the sample without changing the project's main scene.

The sample uses four scrolling lanes with tap and hold notes. Keyboard defaults are **D, F, J, K**; controller defaults are **D-pad left, down, up, right**. Pause with **Escape / Start**. Hold a long note through its tail. Early release or a missed note reduces life and breaks the combo. Timing produces Perfect, Good or Late/Early judgments; a successful song ends with a score and grade.

## Beat Chart editor

The **Beat Chart** tab appears for rhythm games. **Game → Edit current beat chart** selects the chart in the currently open song scene. Selecting a `PSXRhythmChart` resource also opens the editor.

1. Use **Choose audio** for an imported WAV, Ogg or MP3 track. Set BPM and lane count (2–8).
2. Choose beat snapping: whole, half, quarter or eighth beats.
3. Click the grid to place a note. The vertical ruler is measured in beats; columns are lanes.
4. Set **Hold beats** before placing a hold. Zero creates a tap.
5. Drag an existing note head to change its beat/lane. Right-click to remove it.
6. Preview the audio, then **Save chart**. Note edits, dragging and tempo/lane/audio changes support editor undo/redo.

The chart Inspector exposes title and `beat_offset_seconds` for aligning the beat grid with the song's first beat. Saved notes are ordinary `PSXRhythmNote` resources; their duration can also be edited directly. Validation rejects overlapping notes in a lane, invalid lanes and notes extending beyond the audio. A blank starter's chart is saved independently from the sample chart, as are charts created by **Add room**.

## Timing and customization

The play clock follows AudioStreamPlayer playback position, corrected for mixer timing and output latency. Pausing freezes both audio and chart time. Input is judged against that clock, independent of the visual scroll speed.

**PlayerManager** exposes starting/maximum life, note speed and `rhythm_offset_ms`. This is a manual calibration offset: positive values advance the judged input time relative to audio. **Edit rhythm timing** opens Perfect/Good/hit windows and miss damage. Windows must increase from Perfect to Good to hit. Choose an offset through playtesting on the intended audio/input setup; there is no automatic device calibration wizard.

Edit `content/controls.tres` to remap lane actions. Bindings for all eight lanes are supplied; the four-lane sample HUD is a replaceable script with default-control captions. You can rebind face buttons for controller chords. Note drawing, chart resources, scoring/timing logic, player state and menus are separate components.

The two demo tracks are generated locally from original synthesized tones by the builder and stored as audio resources. Replace them with your own tracks. The demo is a lane-chart foundation; phrase imitation, dancing characters, variable-tempo maps, mines, slides, multiplayer and automatic chart generation are not included.

## Results and saves

Ready/result menus use the existing multiple-slot save system. Save between songs rather than during playback. Successful results retain best score and combo per song; only score improvements add to the shared currency counter. Loading a cleared song restores its result menu and Continue option. Replay resets the current performance while preserving records. Assign unique `stage_id` values and `next_scene` links for additional songs.

Validation: `tests/session_genres_check.gd` checks timing boundaries, holds, misses, full-chart scoring and saved results. `tests/rhythm_clock_check.gd` verifies actual audio-clock progression, pause/resume and calibrated remappable input. Native editor checks exercise chart edits, undo, switching resources and saving. `tests/new_genres_restart.gd` verifies records after a full restart.
