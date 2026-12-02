# Rail / Light-Gun Shooter primers

Choose **PSX Toolkit → New game → 2D Rail / Light-Gun Shooter** or **3D Rail / Light-Gun Shooter**, then select **Light-gun / cover** or **Rail flight / dodge**. Each dimension has two editable sample stages, Neon Route and Sky Tower. Run `examples/rail_shooter_2d/route.tscn` or `examples/rail_shooter_3d/route.tscn` with F6, or launch them from the workshop.

The 2D preset uses a scrolling backdrop and screen targets driven by a Path2D. The 3D preset moves a real Camera3D along a Path3D through modeled environments and ray-tests targets against geometry. Flight mode adds a movable craft and telegraphed danger zones; light-gun mode uses cover.

## Controls and play

| Action | Keyboard / mouse | Controller |
| --- | --- | --- |
| Aim reticle | Mouse / arrow keys | Right stick |
| Fire | Left mouse / J | RT / R2 |
| Reload | R | X / Square |
| Cover in light-gun mode | Right mouse / Q | LT / L2 |
| Move craft in flight mode | WASD | Left stick |
| Pause | Escape | Start |

Start from the ready menu. Destroy hostile targets, avoid green civilian targets, and reload between attacks. Cover prevents incoming damage but also prevents firing. In flight mode, move away from the marked impact circle before it resolves. Missed shots reset the score combo; hitting a civilian penalizes score and health. Boss targets must be destroyed to finish a stage.

Remap controls in `content/controls.tres`. The runtime accepts mouse and controller input; dedicated light-gun hardware calibration/device integration is not provided. A device exposing normal mouse input may be usable through its own driver.

## Routes, encounters and visuals

**Game → Select camera path** selects the native Path2D/Path3D for editing with Godot's curve handles. Stage duration determines how quickly the full route is traversed. The 3D camera follows the path's forward direction. Author curves that keep spawned targets ahead of the camera and clear of solid scenery.

Select the stage root and edit its **Targets** array. Each `PSXRailTarget` defines:

- Spawn time and lifetime; normalized screen X/Y plus spawn depth in 3D.
- Hit points, score, attack delay and repeated attack interval.
- Civilian or boss behavior; bosses remain until defeated.
- Optional 2D texture or custom 3D model scene. The default 3D hit volume is a sphere.

**Edit rail shooter rules** opens mode, duration, damage, magazine size, reload time, firing interval, reticle speed, craft speed and dodge radius. **PlayerManager** exposes starting/maximum health, reticle speed and starting items. The shared item library supports keys and currency here; weapon behavior is configured through the rail profile. Combat inventory menus and unsupported physical pickup placement are hidden.

The 3D `FlightCraft` and environment are editable native nodes. Replace the 2D view script or its target textures for a different presentation. Runtime encounter logic, presentation, player health/save adapter and HUD are separate. Set a unique `stage_id` and `next_scene` when adding stages.

## Checkpoints and limits

Save from the ready or successful result menu. Active runs cannot be saved. Records retain best score and best combo per stage; only an improvement adds to the shared score currency, preventing replay farming. Loading a completed stage restores its result and Continue actions. Replay starts a fresh run while keeping records. Shared transitions cover stage changes.

These are single-player primers with placeholder art and authored timed targets. Route branching, multiple weapon loadouts, destructible scenery, cinematic target animations and physical light-gun calibration remain extensions. The cover model and flight danger zones are deliberately simple and replaceable.

Validation: `tests/session_genres_check.gd` covers both dimensions, aiming, ammunition, cover, dodging, pause, transitions and save/replay behavior. `tests/new_genres_restart.gd` verifies fresh-process records. Native editor tests verify that generated scenes retain all authored targets.
