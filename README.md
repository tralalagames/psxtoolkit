# PSX Toolkit — prototype 0.14

**Continuing on another machine?** Read [HANDOFF.md](HANDOFF.md) for the current Lost Echoes snapshot, laptop setup and verification. Press **F5** for the illustrated [Demo Disc](examples/demo_disc/launcher.tscn). Browse with Left/Right or the D-pad and press Enter or A to play. You can also click a cover and **Play demo**. F1 or holding Start for a second returns to that cover. Each launch starts a fresh run, and each game's save slots persist. Lost Echoes is the bonus entry.

A room-based Godot toolkit for original games inspired by the PlayStation era. The intended audience is creators who want minimal scripting, with editable scenes, replaceable components, and custom behavior when needed.

This is a working foundation, not the finished game-making toolkit. It was tested with the locally installed **Godot 4.7.2**, using the Compatibility renderer. Godot 4.6+ is the intended API baseline; other versions have not been validated.

## Create a game in the PSX Toolkit workspace

**Night Signal playtest.** Open [the tram depot](examples/stealth_shooter/depot.tscn) and press F6. Use the teal relay, recover the amber signal reel and board the last tram at Platform 4. The dispatch report awards a ghost run for reaching the tram without raising an alarm. Patrols show their scan areas on the floor. Crouching slows detection, luggage breaks sight, and firing the pulse caster draws nearby drones' attention.

Move with WASD or the left stick, look with the mouse or right stick, toggle crouch with C or B, and interact with E or X. Hold RMB or LT to focus. The reticle turns green when it acquires a drone. Fire with LMB or RT. Escape or Start pauses. The terminal near the entrance saves the mission. In **New Game**, choose **Third-Person Stealth Shooter** and enable example content for this mission. Edit patrol routes, scan angles and detection times on the drones under **Mission**, and crouch speed and focus assist on the stealth profile.

**Bellwind Isle playtest.** Open [the isle](examples/roam_platformer/isle.tscn) and press F6. Find two of the three wind bells and ring them at the mill. Jump up the west terraces, glide from the bluff to the northern garden, or ride the timber ferry east. You can keep exploring after the sails start. Spin through seed crates and try to net the patrolling meadow sprite for a bonus.

Choose **New game → Free-Roaming 3D Platformer** for a blank meadow or an editable example. **Enable creature capture** controls the net and sprite encounter. Move relative to the camera with WASD or the left stick. Orbit with the mouse or right stick. Press Space / A to jump, press again for an air jump, and hold during descent to glide. Shift / L3 runs, J / X spins, F / Y swings the net, E / B interacts, and V / RB recenters the camera. Save at the trail lantern beside the starting point.

Select **PlayerManager** for speed, jump height and gravity, or **Edit jumps, glide and field actions** to enable individual moves, adjust glide speed and change tool reach. The example's **Course** node contains its routes. Each field object has an item, quantity and persistent collection flag. Give each new pickup a unique flag. Set **Bells Required** on **MillBell** and edit **Travel** and **Crossing Seconds** on **Ferry** to tune the course.

**Copper Meridian playtest.** Open [the sortie](examples/vector_shmup/sortie.tscn), press F6, and choose **Start**. Fly alongside the convoy, climb above the switchyard batteries, then aim through the chase reticle at the flagship's lit core. Fly with WASD, arrows, or the left stick. Hold J or X to fire, tap K or Y for a defensive pulse, and pause with Escape or Start. The cyan gate on the final approach repairs two hull points.

In chase view, the cyan reticle turns green and gains a center dot when it acquires a vulnerable enemy. Fire while green to lead that target at its current depth. Amber marks the flagship's active shield. **Chase Snap Pixels** in the flight profile sets the near-miss margin, which defaults to five pixels at the native resolution.

Choose **New game → Perspective-Shifting 3D Shmup** and enable **Include the playable example adventure** for your own sortie. On the stage root, edit the **Legs** array to change the order, view, blend time, duration, formations, repair gate and flagship encounter. The flight profile controls handling, scroll speed, cannon timing, pulse recharge and flagship health. Save from the ready or results screen.

**Final Broadcast playtest.** F5 starts the demo disc. Choose Final Broadcast to play the three-room headquarters opening and continue into Glass Ward. For a direct combat playtest, open [the relay gallery](examples/action_rpg/relay.tscn) and press F6. Restore the amber relay, enter the north airlock, and clear two containment waves. Hold J or the right trigger to fire while moving. When CMD is full, press Q or Y to pause and choose Arc Burst or Mend. Use up/down to select and E or A to confirm. Transmit the sample at the gold console to finish. To create your own copy, choose **New game → Cinematic Action RPG** and enable **Include the playable example adventure**. The generated ward profile controls charge speed, burst damage and radius, and healing.

Enable the plugin, then use **PSX Toolkit** beside Godot's **2D / 3D / Script / Game** views. The first-start wizard selects a genre, relevant attack/camera options, optional inventory, and a cleared starting room or playable example adventure. It creates a separate game folder and makes its entry scene playable with F5 at **426×240**.

Use **Player** or select **PlayerManager** in a generated room to configure health, movement, jump height and starting inventory. **Items** creates items with icons and type-specific stats/effects, adds them to starting inventory, and places pickups. **Connected map** arranges Metroidvania room footprints on a connected grid; players reveal rooms by exploring and open the full map with Select/Back.

See [GETTING_STARTED.md](GETTING_STARTED.md) for the wizard, item designer, shared player settings and customization. Existing example scenes remain available with F6; creating a game changes the project's F5 starting scene.

## Visual editor workspace — new in 0.14

The approved editor concepts are now native Godot controls: a shared graphite/mint theme, grouped navigation, 56 vector icons with tooltips, a three-step setup wizard with illustrated cards for all 17 genres, and dedicated Player, Controls, Rooms, Game Systems and Save Points pages. An expand/restore button gives the canvases more room; native Inspector actions reveal the Godot docks again.

Cutscenes place the camera preview above the timeline, with a room strip, cube-plus/minus actions, a transition popover and a separate clip inspector. Items have search and a live item-card preview. Inventory keeps its draggable canvas and contextual section inspector, with automatic fit and explicit zoom. The connected-map and beat-chart editors use the same canvas/inspector layout.

Player, control bindings and save configuration edit real shared resources with undo/redo. Room cards use Godot scene previews when available. The wizard artwork illustrates genres; it does not replace a game's assets. See [EDITOR.md](EDITOR.md) for the workflow, save behavior and implementation details.

## Tactical RPG, rail shooters and rhythm — added in 0.13

The wizard now includes **3D Tactical RPG**, **2D Rail / Light-Gun Shooter**, **3D Rail / Light-Gun Shooter** and **Rhythm Game**. Each provides independent editable content and two playable battles, stages or songs. They are also available from the workshop launcher and can be tried directly with F6.

- [Tactical RPG](TACTICAL_RPG.md): real 3D grid boards, movement/elevation limits, speed-ordered turns, attacks, skills, items, guard, jobs and existing RPG party/equipment/leveling.
- [Rail / Light-Gun Shooters](RAIL_SHOOTER.md): 2D/3D camera routes, timed targets, cover or flight/dodge mode, civilians, bosses, reloads and score records.
- [Rhythm](RHYTHM.md): original demo songs, taps/holds, audio-driven timing, calibration offset, grades and a visual **Beat Chart** editor with drag editing, preview and undo.

All integrate with PlayerManager, remappable controls, shared transitions and checkpoint save slots at 426×240. The samples use original placeholder art and remain single-player foundations.

## Shoot 'em up, beat 'em up and dungeon crawler primers

Choose **PSX Toolkit → New game** and select **Shoot 'em Up**, **Beat 'em Up**, or **First-Person Dungeon Crawler**. Each can create a cleared starting room or an independent two-stage/two-room playable sample at 426×240. The workshop also includes all three.

- **Shoot 'em Up:** horizontal/vertical movement, authored waves, aimed/fan/ring bullet patterns, power upgrades, bombs, lives, score and bosses. [SHOOT_EM_UP.md](SHOOT_EM_UP.md)
- **Beat 'em Up:** belt-scrolling lanes, jump kicks, three-hit combos, grabs/throws, health-cost specials, breakable supplies, gated encounters and a boss. [BEAT_EM_UP.md](BEAT_EM_UP.md)
- **First-Person Dungeon Crawler:** free 3D exploration, stamina-based melee, directional blocking, equipped spells, mana, experience/levels, keys, a secret wall, armor, a boss and memory shrines. [DUNGEON_CRAWLER.md](DUNGEON_CRAWLER.md)

All use the shared inventory, equipment, transition and save services. PlayerManager, controls, item definitions and genre rules remain editable. These are single-player foundations with original placeholder art; arcade saves are checkpoints between encounters/stages.

## First-person shooter primer

Choose **PSX Toolkit → New game → First-Person Shooter**. Start with a cleared room or include **Relay Outpost**, a two-room sample with mouse/right-stick look, strafing, sprinting, jumping, zoom, pistol/rifle combat, magazines/reloads, pickups, armor, a key-card door, guardian fight, inventory and save terminals. PlayerManager exposes movement, health, FOV and look sensitivity; the item designer exposes weapon damage, ammo ID, magazine size and reload time.

Run `examples/fps/outpost.tscn` with F6 to try it without changing your game's main scene. It is also available as **Play First-Person Shooter** in the workshop. See [FPS.md](FPS.md) for controls, customization and the sample walkthrough.

## Try the survival horror and third-person action primers

Press **F5**, scroll the primer list, and choose **Play Survival Horror** or **Play 3D Action-Adventure**. Survival horror has fixed camera zones, stationary L2/R2 combat, a switchable shoulder reticle view, an eight-slot case, storage, key/fuse puzzles, enemies and save recorders. Third-person action has independent left-stick movement/right-stick aim, moving buster combat, jumps, a collision-aware follow camera, a currency upgrade, a connected ruin and a guardian return quest.

Use **PSX Toolkit → New game** and include the playable example for independent editable scenes/resources. Both reuse inventory, equipment, health, interactions, transitions and saves. See [SURVIVAL_HORROR.md](SURVIVAL_HORROR.md) and [ACTION_3D.md](ACTION_3D.md) for controls, walkthroughs, customization and current limits.

## Try the turn-based RPG primers

Press **F5 → Play 2D Turn-Based RPG** or **Play 3D Turn-Based RPG**. Both have a three-member party, commands/magic/items, individual equipment, leveling, field encounters, a boss and shared save slots. The 2D starter demonstrates opposing sides, enemy-front and visible-party formations. The 3D starter includes those formations plus a mobile arena, with character approaches and moving attack cameras. Its exploration scenes use real 3D environments, free movement and independent camera splines.

Use **PSX Toolkit → New game** to generate independent 2D or 3D RPG scenes and resources. The Game tab exposes party/battle rules and the 3D exploration camera spline. See [RPG.md](RPG.md) for controls, walkthrough, replacement contracts and current limits.

## Try the 3D platformer

Press **F5 → Play 3D Platformer** to explore **Cloudbound Isles**: a free-roaming 3D map, two main stages and a secret bonus stage. Side-scrolling movement follows a curved 3D path while a separate camera spline rotates around the environment. The starter includes jumping, stomping, optional sword/gun/ability combat, inventory, checkpoints, secret unlocks and shared save slots.

Use **PSX Toolkit → Create 3D Platformer primer** for independent editable scenes/resources. Open a stage and select **Edit 3D movement path** or **Edit 3D camera path** to work with Godot's native path handles. See [RAIL_PLATFORMER.md](RAIL_PLATFORMER.md) for controls, walkthrough, customization and authoring limits.

## Try the side-scrolling primers

Press **F5** and choose **Platformer**, **Run and Gun**, or **Metroidvania**. The first two share a branching stage-map foundation; Metroidvania uses connected rooms with ability-gated exploration. All three share configurable movement, stomp/melee/projectile combat, optional inventory and an exploration map, and save slots. Use **PSX Toolkit → New game** and include the playable example for independent editable scenes/resources. See [SIDE_SCROLLER.md](SIDE_SCROLLER.md) for controls, configuration, walkthroughs and current limits.

## Try the action-adventure primer

The default is now **426 x 240 widescreen**, displayed at integer scale. Press **F5 → Play 2D action-adventure primer** for the three-room **Mossbound Shrine** example. It includes movement/jump/run/tackle, normal and charged attacks, context interactions, carrying/throwing, item categories, separate item and ability slots, ability cycling, a pot/lever/key puzzle, and a configurable two-phase boss.

Use **PSX Toolkit → Create 2D action-adventure primer** for an independent set of editable scenes/resources under `res://primers/adventure` (subsequent runs get new folders). **Edit primer controls** opens the shared bindings resource. **Inventory Designer** opens the visual inventory authoring panel. See [ADVENTURE.md](ADVENTURE.md) for controls, item/equipment definitions, component contracts, and a walkthrough; see [INVENTORY.md](INVENTORY.md) for designing layouts.

Interact with the **Memory Shrine** crystal near each room's entrance to save or load. Three slots are provided by default, with chapter/room, health bar and HP maximum, money, key items and played time. **F5 → Adventure saves → Load saved game** resumes from disk after restarting. Overwrites and loads require confirmation; previous-file backups support recovery. Configure `save_profile.tres` and each shrine's chapter properties; see [SAVES.md](SAVES.md).

## Try the cutscene workshop

1. Import `project.godot` in Godot and open the project.
2. Open [the cutscene workshop](examples/timeline/workshop.tscn) and press **F6**. Choose all four rooms, the 2D pair, or the 3D pair.
3. Advance dialogue with **Enter or Space**. The timeline coordinates two characters, camera motion, dialogue, event responses, and an item award.
4. The complete tour visits the **archive → observatory (2D) → gallery → vault (3D)** with fade, dissolve, and crack-and-fall transitions. The vault awards an item, then resumes the cutscene. Camera resets happen under cover before player controls return.
5. Open `examples/timeline/four_rooms.tres` in the FileSystem panel to edit it. Maximize Godot for a comfortable timeline workspace.

The original 0.1 examples remain at `examples/adventure_room.tscn` and `examples/gallery_room.tscn` and can be run with F6.

The placeholder art is deliberately editable Godot geometry. No commercial game assets are included.

## Build with the addon

Copy `addons/psx_toolkit` into another Godot project and enable **PSX Toolkit** under **Project Settings → Plugins**. The plugin registers the `PSX` runtime autoload. The name must not already belong to another autoload.

The **PSX Toolkit → New game** wizard creates editable scenes and resources in a new folder without overwriting existing work. **Add room from game template** preserves the game's player, manager and camera setup; author its doors and routes in the scenes/resources. The default display and timeline preview use 426×240. Projects can still choose a different viewport in Godot's Project Settings.

Disabling the editor plugin leaves the runtime autoload installed so authored games keep working. To uninstall completely, remove the `PSX` autoload after removing any scene/resource references to the addon, then delete the addon folder.

### Author a visual timeline

The **PSX Toolkit → Cutscenes** tab supports parallel camera, character, dialogue, event, and flag tracks inside ordered room segments. Drag clips to retime, resize their right edges, and scrub the ruler in an isolated preview. Select a target and capture start/end poses using Godot's native 2D/3D editor tools. Room transitions continue through the persistent director without scripting.

**[Follow the timeline authoring guide](TIMELINE.md)** for pose capture, camera settings, dialogue holds, event receivers, room transitions, and the four-room examples.

### Legacy command sequences

Open `examples/visit_gallery.tres` in the FileSystem panel to use the original command strip. Existing command-based sequences remain supported:

- Add, select, reorder, or remove commands. Structural changes support editor undo/redo.
- Select a command to edit its fields in the Inspector.
- Click **Save sequence** to save a `.tres` resource. Use **Refresh** to redraw captions/durations after Inspector edits.
- Add a Node with `runtime/sequence_trigger.gd` under an Area2D or Area3D and assign the resource. Generated rooms already contain this setup.

The legacy command editor is sequential. New sequences use the visual timeline described above. A resource containing both room segments and legacy steps plays its timeline first, followed by the legacy steps; this preserves once-only trigger completion flags.

| Command | Inspector fields | Behavior |
| --- | --- | --- |
| Wait | Duration | Pause for a fixed time. |
| Dialogue | Text | Show text until Enter/Space. |
| Camera | Target ID, Duration | Cut to a camera and hold. |
| Animation | Target ID, Animation Name, Timeout | Play a non-looping AnimationPlayer clip and wait. |
| Change Room | Room Path, Spawn ID, Duration | Fade out, load a scene, position its player, fade in, continue the same sequence. Duration is total fade time; loading adds time. |
| Set Flag | Flag Name, Flag Value | Update session state shared across rooms. |
| Event | Event Name, Payload | Emit an extension event without waiting. |
| Wait For Flag | Flag Name, Flag Value, Timeout | Wait for a puzzle/encounter condition. |

Targets use the node's **Metadata → psx_id** field, a unique string within the current room. A Camera command targets a Camera2D/Camera3D; Animation targets an AnimationPlayer; Spawn ID identifies a Marker2D/Marker3D. Duplicate IDs are rejected as ambiguous. Generated room targets include `entry`, `room_camera` (2D), and `wide_camera`, `detail_camera`, `room_animation` (3D).

The trigger's Required Flag/Required Value fields gate activation. Once Flag marks successful completion, including when a sequence unloads the original trigger's room. Check Require Interaction for button activation, or disable it for activation on entry. Automatic triggers check conditions when the player enters; they do not automatically retry while the player remains inside.

### Replace and extend

Characters use CharacterBody2D/3D, sprites/meshes are ordinary children, collision uses native shapes, and cameras remain native cameras. Swap out their visuals or scripts freely. A replacement player joins the `psx_player` group and honors `PSX.player_locked` if it should stop during cutscenes. The fixed-camera room controller exposes Tank and Camera Relative movement; the 3D platformer supplies its own rail motor and free-map mode.

Runtime APIs and signals live in `addons/psx_toolkit/runtime/director.gd`:

```gdscript
# A custom puzzle or boss can publish its result:
PSX.set_flag(&"courtyard_boss_defeated", true)

# A custom system can react to a sequence Event command:
func _ready() -> void:
    PSX.event_requested.connect(_on_sequence_event)

func _on_sequence_event(event_name: StringName, payload: Dictionary) -> void:
    if event_name == &"start_boss":
        start_encounter(payload)
```

These are extension contracts, not an implemented boss framework. For a playable encounter sequence, disable Lock Player while waiting for gameplay, or finish the intro sequence and trigger a separate victory sequence later. The default locks the player for the entire sequence.

Only one sequence executes at a time. `PSX.cancel()` stops at the next frame boundary and restores controls/overlay state. Already applied flags/events and completed room changes are not rolled back. Flags persist across rooms; the adventure save service also writes them to disk with inventory, equipment, reward IDs and room progress. Saves are made at checkpoints, outside active cutscene playback.

### Retro presentation

The workshop uses a 426×240 viewport, integer scaling, nearest 2D filtering, and a material with optional vertex snapping, nearest texture sampling, and base-color quantization. These are stylistic approximations, not PS1 hardware emulation. There is no affine texture warping, full-screen dithering, or asset-budget enforcement yet. Texture resolution and model complexity are still controlled by the supplied assets.

The gallery is real-time 3D. A Resident Evil-style **pre-rendered background workflow**, including camera matching and foreground occlusion masks, is planned separately.

## Validation

Run from the project directory, replacing `godot` with your executable path:

```text
godot --headless --editor --path . --quit
godot --headless --path . --script tests/check.gd
```

The integration checks cover player movement/locking, concurrency rejection, dialogue input, 2D→3D→2D room changes, continued cutscene execution, animation, camera selection, flags, custom events, missing targets, timeouts, and cancellation. Expected negative-case warnings are printed near the end.

`tests/build_examples.gd` regenerates and **overwrites the bundled example scenes/resources**; use it only when intentionally rebuilding those examples. `tests/capture.gd` captures both rooms with a real rendering driver and exits. These helper scripts are not needed in a game export.

See [ROADMAP.md](ROADMAP.md) for the larger toolkit design and the next vertical slice.

Godot is MIT-licensed and can be used for commercial games without engine royalties. Include the required engine/third-party notices when distributing a game: [Godot license](https://godotengine.org/license/).



