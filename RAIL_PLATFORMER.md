# 3D platformer primer

The 0.7 primer plays as a side-scroller through a low-poly 3D environment. A movement spline defines the horizontal route; a separate camera spline wraps around it. Jumping, ground collision, gaps and raised platforms use real 3D physics. The world map supports free movement on both ground axes.

## Play or create

- **F5 → Play 3D Platformer** opens **Cloudbound Isles** at 426×240.
- **PSX Toolkit → Create 3D Platformer primer** generates an independent folder under `res://primers/platformer_3d`, opens its world map, and preserves previously generated folders.
- **F6** runs the open map or stage directly. Each scene selects its own inventory/save profile.
- **F5 → 3D Platformer saves → Load saved game** resumes a disk save.

The demo has a free-roaming island, **Windway Ruins**, **Spiral Observatory**, and the optional **Hidden Skygarden**. All artwork is original placeholder Godot geometry.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move on map | WASD / arrows | D-pad / left stick |
| Move along stage | A/D / left/right | D-pad / left stick horizontal |
| Jump in stage | Space / K | A / Cross |
| Run | Shift | RT / R2 |
| Enter stage / save at map camp | E / Enter / Space | A / Cross |
| Save or use secret exit in stage | E / Enter / Up | D-pad / stick up |
| Primary attack, if enabled | J | X / Square |
| Selected ability, if enabled | I | Y / Triangle |
| Equipped consumable | L | B / Circle |
| Cycle abilities | U / O | LB/RB / L1/R1 |
| Inventory | Tab | Select / Back |
| Stage menu / return to map | M | Start |

**Edit primer controls** opens the active player's `controls.tres`. Each binding exposes primary/alternate keys, button, axis and direction. Swap the Item and Ability buttons there to exchange B/Y. Modules consume named actions, so rebinding does not require changing movement or combat scripts. Default on-screen help describes the starter bindings; revise it when designing a different control scheme.

## Walkthrough

Walk to the northwest Windway entrance and interact. Run and jump across the gaps; descending onto a walker defeats it and bounces the player. The first crystal activates a respawn checkpoint on contact; the next crystal opens the multi-slot save browser when interacted with.

Jump onto the raised platform marked **Secret exit** and interact to unlock the Skygarden. Continuing to the end instead records the normal stage clear and unlocks Spiral Observatory. Both exits return to the map near Windway's entrance, with independent completion flags. The observatory demonstrates a broad U-turn: the camera rotates around the route while rightward input keeps moving forward on screen. The Skygarden contains a collectible key relic with the shared item-acquisition presentation.

## Edit the route and camera visually

1. Open `windway.tscn` or `spiral.tscn` in the generated folder.
2. Use **Edit 3D movement path** to select `MovementRail`. Godot's native Path3D toolbar and handles let you add/move points and adjust tangents.
3. Keep movement points and their handles at local **Y=0**, with rail scale **1** and no X/Z tilt. Use platforms of different heights and the jump controller for vertical play. Avoid self-crossing routes: progress is determined by the nearest point on the curve.
4. Move, duplicate or replace nodes under `Platforms` to match the new route. The curve constrains movement; it does **not** generate or move terrain, enemies, collectibles or exits after creation. Leave physical gaps where jumping is required.
5. Use **Edit 3D camera path** to select `CameraRail`. Its points may move in all three dimensions. Keep the camera on the same side of the route if rightward input should remain screen-right.
6. `CameraRig` references both paths and the Player. Edit the shared `preset.tres` for FOV, smoothing, look-ahead, focus height and how much the camera follows jumps. F6 previews the result.

Camera position samples normalized progress on its own curve; the look target follows the movement curve. Different curve lengths and tight bends can change framing, so preview the whole route after editing. Camera motion freezes during modal cutscenes/transitions, and respawn/load snaps happen under transition cover. The player and camera expose `hero` and `room_camera` target IDs for timeline authoring.

## Customize systems

| Definition or node | What to change |
| --- | --- |
| `preset.tres` / World → Rail Preset | Walking/running speed, acceleration, gravity, jump height/cut, jump buffer, coyote time, health, camera settings and optional attacks/inventory |
| `player.tscn` → Visual | Replace the coat/head/boots geometry with your model or sprite-in-3D rig |
| Player → InputSource, Movement, Combat | Replace input, route motor or combat components independently |
| Player → Health, Inventory, Equipment | Shared components used by the existing primers, with 3D-compatible owner contracts |
| Item `.tres` resources | Names, icons, categories, equipment slots and behavior resources |
| `inventory_layout.tres` | Visual inventory layout; open it in the Inventory Designer |
| `world.tres` → Nodes | Stage scenes, titles, unlock requirements and stable IDs |
| Map entrance / stage marker nodes | Placement, caption, target stage, checkpoint/save/goal/secret behavior and save chapter |
| `save_profile.tres` | Game ID, currency, slot count and menu title |

The default combat mode is stomp. Enable **Melee** to use the Sky Blade, or **Shooting** for the Cloud Carbine and Star Bolt ability. Equip weapons through the inventory. These systems can coexist or be disabled independently. Sword swings have simple visual feedback; shots ray-test real 3D walls and enemies. Projectiles travel in a straight line along the firing direction, so they do not automatically follow a bending route.

3D weapon reach and projectile speed use world units. The sample 3D items have appropriate values; pixel-based values from 2D weapon resources need retuning. Consumables, currency, key items, weapon/armor slots, quick items and ability cycling use the existing shared item system. Disable **Show Inventory** to omit the inventory screen.

The map's `position_3d` values seed generated entrance/spawn placement. When relocating an entrance in an existing map scene, update its marker, plaza, corresponding node position and entry marker if moving the camp. The free-roaming map gates stage access through each node's required flags; it does not constrain walking to the 2D world's route lines.

## Saves and extension boundaries

Memory crystals use the existing multi-slot browser with chapter, room, current/max HP, money, key items and played time. Version-2 saves carry an explicit 3D position and facing. Version-1 2D saves remain readable. The service validates player dimensions and stage-rail compatibility before replacing live state. Stable item/scene/flag IDs preserve inventory, equipped weapon/ability, collected items, defeated enemies, discoveries, normal/secret clears and hidden-stage unlocks across restarts. A loaded position becomes the new respawn checkpoint.

Movement uses `CharacterBody3D`; triggers and pickups use `Area3D`. Player collision layer is 2, terrain is 1, enemies are 4. Replacement components extend `PSXAdventureModule`, implement `setup(owner_actor)` and `tick(delta, frame)`, and honor `enabled`/`cancel_action()`. `PSX.stages` owns scene transitions, and `PSX.saves` owns storage. Use shared PSX flags for custom puzzles or boss outcomes.

This is a starter with one movement rail per stage. Branch switching, loops/self-intersections, dynamic platform carry, wall jumps, ladders, full animation sets, camera-occlusion avoidance, 3D mini-map generation and a dedicated 3D boss prefab remain extensions. The map, movement, camera and combat can be replaced without changing the inventory/save services.

## Validation

```text
godot --headless --path . --script tests/rail_check.gd
godot --headless --path . --script tests/rail_playthrough.gd
godot --headless --path . --script tests/rail_restart.gd
godot --headless --path . --script tests/rail_restart.gd -- --read
godot --path . --script tests/capture_rail.gd
```

The checks exercise map collision/discovery, stage gates, physical traversal of all three stages, jumping and backtracking, a rotating camera, attacks, checkpoints, secret exits, save menus, equipment/progress persistence and loading in a fresh process. Rendered captures go to `tests/artifacts/rail/`. The isolated editor harness verifies primer generation, controls, world resources and native path selection. Existing 2D and cutscene regressions remain in place.

`tests/build_rail_demo.gd` regenerates and **overwrites the bundled 3D example**. Use the editor's Create button for a new game that preserves your previous edits.
