# Visual cutscene timeline

The 0.4 timeline coordinates camera motion, character motion, dialogue, events, flags, and item awards. A sequence contains ordered room segments; each segment contains parallel tracks. The persistent director loads the next room and continues the same sequence.

## Try the four-room example

Open `project.godot` and press **F5**. The menu offers:

- **All four rooms:** archive → observatory → gallery → vault. Two 2D rooms followed by two 3D rooms, in one continuous sequence.
- **Two 2D rooms:** the archive and observatory as a standalone cutscene.
- **Two 3D rooms:** the gallery and vault as a standalone cutscene.

Use Enter/Space to continue dialogue. Motion continues during the dialogue's visible interval; if you have not acknowledged it by the clip's end, the timeline clock holds there. Once the sequence ends, the camera returns to its gameplay pose and player control resumes.

Open `examples/timeline/four_rooms.tres` in the FileSystem panel. **PSX Toolkit → Cutscenes** displays the room picker, preview, tracks and clip controls in the main workspace. Maximize Godot for more room.

Example resources are in `examples/timeline/`: `four_rooms.tres`, `two_rooms_2d.tres`, and `two_rooms_3d.tres`. They are independent saved resources. Editing the complete tour does not automatically update the separate pair resources.

## Arrange clips

1. Select a room in the room picker.
2. Pick Camera Motion, Character Motion, Dialogue, Event, or Flag and click **+ Clip at playhead**.
3. Drag a clip horizontally to change its start time. Drag its right edge to resize it. Timing snaps to 0.1 seconds; numeric Start/Length fields are also available.
4. Select a clip to edit it below the tracks. The **Advanced** button opens all fields in the Inspector.
5. Drag the ruler or empty track space to scrub. **Play preview** plays forward and continues through the remaining room segments; **Rewind** returns to the current room's beginning.
6. Use **Save** to save the sequence as a `.tres`. Scene poses and nodes are saved separately through Godot's usual scene Save command.

Camera clips share a camera track. Each character target has its own track. Dialogue has one track. Events and flags are instant markers on the last track; hover a marker to see its name and timing. Camera and character tracks can overlap each other. Two clips controlling the same target, two camera clips, or two dialogue clips cannot overlap; **Validate** reports conflicts before runtime playback.

Clip creation/removal, duplication, retiming, property edits, captured poses, and room reordering support Godot's editor undo/redo. Duplicate makes a separate clip resource, so editing it does not change the original.

## Move a camera or character visually

1. Select the room segment, then click **Open room**.
2. Add/select a motion clip. Choose a named target from its dropdown, then click **Select target**. New generated rooms already expose `hero` and their cameras.
3. For a new actor or camera, select its node in the scene tree and click **Use selected node**. The toolkit assigns a unique `psx_id` metadata string if needed. Save the room and click **Reload preview** so the saved preview includes the new node/ID.
4. Position and rotate the node with Godot's native 2D/3D gizmos. Click **Capture start**.
5. Move/rotate it to the destination. For cameras, adjust Camera2D Zoom or Camera3D FOV if desired. Click **Capture end**.
6. Choose Linear, Smooth, Ease In, or Ease Out interpolation, then scrub the clip to inspect the result.

**Place at start/end** puts the real scene target at that captured pose as an undoable scene edit. Capture itself only copies the pose; it does not reposition the scene node. Save the scene if you changed its authored state. For movement with several stops, place consecutive clips with matching endpoint/start poses. Poses are relative to each target's parent, so keep that hierarchy stable.

Character motion is authored transform interpolation, not collision-aware pathfinding. Controlled character nodes temporarily stop processing for the segment, then recover their previous processing mode. Walk cycles, skeletal animation blending, spline handles, and automatic obstacle avoidance are not included in this version. Camera2D rotation respects the node's Ignore Rotation setting.

## Dialogue

Select a Dialogue clip and edit its text in the panel. Click outside the text field to commit the edit. Length sets the visible interval in sequence time. With **Hold all tracks at the end…** enabled, the timeline waits for Enter/Space at the endpoint; without it, dialogue ends automatically. Acknowledging early does not shorten the authored interval.

Movement and all timeline scheduling pause together during a dialogue hold. Previously dispatched room animations or other external systems remain independent of the timeline clock.

## Events without custom scripting

Add a **PSXEventReceiver** node to a room using Godot's Add Node dialog. In its Inspector:

1. Set **Event Name** to match the timeline Event clip.
2. Choose a response: **Play Animation**, **Show Target**, **Hide Target**, **Set Flag**, or **Signal Only**.
3. Assign the target node and animation name when relevant.

The examples use receivers to open a door via AnimationPlayer and reveal a star map/relic. Show/Hide affects visuals only; for a gameplay door, animate collision state too or provide a custom receiver. A Flag clip writes a shared boolean directly. Custom systems can listen to `PSX.event_requested` or the receiver's `activated` signal; event payload dictionaries are available in the clip's Advanced Inspector.

## Continue into another room

Click **+ Room**, then **Choose scene…**. The room picker shows the sequence order; **Earlier/Later** reorders it. **Room settings** opens the segment resource, including:

- **Title** and **Room Path**.
- **Spawn ID:** a uniquely named Marker2D/Marker3D; blank disables spawn placement.
- **Gameplay Camera ID:** camera activated after the segment; controlled cameras also regain their original transform, zoom, and FOV.
- **Transition:** entry effect and total effect duration. The timeline panel offers Fade to black, Dissolve, and Crack and fall. Shard density and random seed are in the resource Inspector.
- **Exit Transition:** effect used when the final segment hands control back to gameplay; defaults to a fade.
- **Fade Duration:** fallback duration when a transition resource is unassigned, preserving older sequences.
- **Minimum Duration:** optional time after the last clip. The actual segment length is the larger of this value and the final clip endpoint.

Each segment starts its clock at zero. When all clips and dialogue/item holds finish, the director covers the outgoing shot, restores its cameras, loads the next scene, places its player, and binds its targets. The initial camera/actor poses are installed while covered, then the incoming shot appears and its timeline starts. Room nodes are recreated; flags and inventory remain. Repeating the same room in a later segment also reloads it.

Use **Validate** to check saved room paths, IDs, dimensions, camera types, missing event/flag names, and conflicting clip intervals. IDs must be unique within each room. The same `hero` ID can refer to a 2D player in one room and a different 3D player in another.

To trigger the sequence in your game, assign it to the existing SequenceTrigger under an Area2D/Area3D. No trigger script changes are required. Default sequences lock the player; for gameplay-driven sequences, configure Lock Player deliberately. Motion targets remain controlled by their tracks even when that option is off.

## Give an item, then continue

1. Choose **Give item** in the clip menu and add it at the playhead. Drag its marker in the **Items** lane to retime it.
2. Create or load a **PSXItem** in the resource picker. Set its stable **ID**, display name, description, and optional icon in the Inspector.
3. Set **Quantity**. Optionally set a unique **Award ID** (`grant_key`): repeating that award skips both the grant and presentation. Leave it blank for repeatable rewards.
4. Run the game. The timeline freezes at the marker, awards the item, shows the animated card, waits for Enter/Space, dismisses it, and resumes at the same timeline time. An item acknowledgement does not acknowledge any dialogue underneath it.

The vault demonstrates this with the Astral Key and a dialogue clip immediately afterward. Items can appear during a motion or dialogue clip; those tracks pause together. Room animations already started by events remain independent.

**Replace the presentation without scripting:** duplicate `examples/timeline/key_presentation.tscn`, edit its ordinary Controls and its `arrival`/`departure` AnimationPlayer tracks, then assign it to the clip's **Advanced → Presentation Scene**. Its root uses `PSXItemPresentation`; exported node references identify the name, description, icon, and AnimationPlayer. You can change layout, art, sounds, and local animation tracks. Intro/outro animations must be non-looping; their waits are bounded to 30 seconds. Leaving Presentation Scene empty uses the built-in card. Arbitrary nested room-changing cutscenes are not yet supported inside an award.

`PSX.item_count(item_id)` returns the current count. `item_granted`, `item_presentation_started`, and `item_presentation_finished` are integration signals. `PSX.give_item(item, quantity, grant_key, presentation_scene)` is awaitable for custom game flows. The item definition is immutable configuration; counts and award IDs live in `PSX.inventory` and `PSX.granted_awards`. These persist across rooms **in memory**, not across application restarts. A later save system must serialize them alongside flags.

Awards commit when the presentation starts. Cancelling afterward retains the item and its award ID, closes the presentation, and releases controls. Cancellation does not roll back story flags or other events either.

## Reuse transitions outside a cutscene

Use a `PSXTransition` resource with `PSX.transition_room(path, spawn_id, profile)` for room or future battle entry. `PSX.transition_view(profile, callback)` covers the current view, invokes the callback, and reveals it again. Await either API and honor player/input ownership in your caller. Transitions run one at a time; cancellation completes the current cover/reveal so the overlay cannot remain stuck.

Fade darkens the live final shot. Dissolve freezes the outgoing image and blends it over the destination; the frozen image covers the camera reset. Crack and fall freezes the shot into textured triangles, draws cracks, then drops/rotates the shards into black before revealing the destination. Both dimensions share the same screen effects. Headless tests use a black cover because no rendered image is available; rendered captures test the actual effects.

## Preview behavior and current limits

The preview instantiates saved room visuals into a separate viewport, removes scene scripts, and evaluates captured poses. It never writes editor scene transforms, runs gameplay scripts, dispatches events, or changes flags or inventory. Scrubbing backward resets the preview to the saved room state before evaluating the new time.

Consequently, event-triggered door animations/reveals are represented as preview markers; run the game to see their effects. Preview auto-advances dialogue and cuts between room segments without simulating runtime holds or transition/loading delays. Procedurally generated visuals that require scripts must be saved/baked into the scene to appear. After changing scene art, click **Reload preview**.

This version provides two-pose motion clips, not a full curve/keyframe editor. Audio tracks, nested sequences, branching, skip-to-end state rules, and save/resume mid-cutscene remain future work. Existing legacy command sequences still open in the original command editor.

## Checks

```text
godot --headless --editor --path . --quit
godot --headless --path . --script tests/check.gd
godot --headless --path . --script tests/timeline_check.gd
godot --headless --path . --script tests/transition_item_check.gd
```

On Windows, run `tests/run_editor_checks.ps1 -Godot <path-to-console-executable>` for editor operations including retiming/undo, room order, pose capture, target selection, and saving. It creates an isolated fixture under `.godot/editor-check-project` and leaves the workshop's scenes/resources untouched.

`tests/build_timeline_demo.gd` regenerates **and overwrites** the bundled four-room demo resources/scenes. Run it only when intentionally rebuilding those examples. `tests/capture_timeline.gd` runs the tour with automatic dialogue acknowledgement and writes rendered frames under `tests/artifacts/timeline/`.

`tests/capture_transitions.gd` captures the actual dissolve, cracks, falling shards, final camera handoff, and item presentation with the Compatibility renderer. Run without `--headless`; output is under `tests/artifacts/transitions/`.

