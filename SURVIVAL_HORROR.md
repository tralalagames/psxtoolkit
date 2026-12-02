# Survival Horror primer

Run **F5 → Play Survival Horror** (scroll the primer list), or use **PSX Toolkit → Create Survival Horror primer** to generate an independent editable game. The sample is two real 3D rooms at 426 × 240. It uses original placeholder geometry, fixed exploration cameras, stationary combat, inventory management, puzzles and save recorders.

## Controls

| Action | Controller | Keyboard / mouse |
| --- | --- | --- |
| Move | Left stick / D-pad | WASD / arrows |
| Run | Hold L3 | Shift |
| Aim; stop moving | Hold L2 | Q or right mouse |
| Fire while aiming | R2 | J or left mouse |
| Fixed-view aim direction | Left stick / D-pad | WASD / arrows |
| Shoulder aim yaw / pitch | Left stick (right stick also supported) | WASD / arrows or mouse |
| Switch fixed / shoulder combat view | Y / Triangle | V |
| Interact | A / Cross | E / Enter |
| Use equipped first aid | B / Circle | L |
| Inventory | Select / View | Tab |

The left stick becomes aiming input while L2 is held. Both combat views stop translation completely. Releasing aim restores the appropriate fixed camera. Shoulder mode adds a central reticle, pitch limits, camera obstruction checks, and a second ray from the muzzle: seeing a target around cover does not let the gun shoot through that cover.

Edit `controls.tres`, or select **Edit primer controls**. Each action has physical keys, an alternate key, gamepad button, axis/direction, and mouse button. These are named actions, not hardcoded button tests. Static HUD hints describe the supplied defaults; customize HUD text when changing your controls.

## Play the sample

1. Explore the entrance hall. The recorder near the entrance opens the existing three-slot save/load browser. The item box nearby stores items without destroying them.
2. Pick up the ceramic fuse on the west side and install it in the east power panel.
3. Find the ward key at the back west corner. After restoring power, use the key at the lock beside the ward door. The key is reusable; the fuse is consumed.
4. Aim and fire at the hall specimen, or avoid it. The pistol starts with 18 rounds. Three hits defeat the hall specimen. Use first aid when hurt.
5. Enter the research ward. Take extra rounds if the stack has room. The raised specimen demonstrates vertical shoulder aiming. Defeat the warden and recover the research archive.
6. Save in either room. Loading restores room, position, life, equipment, bag, stored items, solved puzzles, pickup flags and enemy health/position. Defeat offers the save browser or workshop; it does not silently restore health or progress.

## Authoring and replacement points

| What to change | Where |
| --- | --- |
| Starting items, health, speed, capacity, stack sizes, default combat view | `horror_profile.tres`, **Edit horror controls / inventory / combat** |
| Controls | `controls.tres`, **Edit primer controls** |
| Inventory placement, artwork, slot dimensions and sections | `inventory_layout.tres`, **Inventory Designer** |
| Fixed camera placement / FOV | `CameraZone1/FixedCamera`, `CameraZone2/FixedCamera` in each room |
| Camera regions and priority | Zone `Extent`, position and `Priority`; **Edit fixed camera zones** selects the first zone |
| Which zones belong to a room | `Cameras/Zones` array; assign a fallback camera |
| Shoulder offset, FOV, sensitivity, pitch limits | Profile fields |
| Damage, range, ammunition, fire rate, automatic fire | Pistol item's `PSXHorrorWeapon` behavior |
| Movement, aim policy, health, inventory, combat | Player script and its independently assigned components |
| Model and geometry | `survivor.tscn`, `specimen.tscn`, room meshes and collision shapes |
| Enemy aggression / speed / health / damage | Enemy exported fields or replace `enemy.gd` |
| Pickups, gates, puzzles, saves and storage | `PSXHorrorInteraction` nodes |
| Room transition style | `door_transition.tres`, using the existing transition resources |
| Save IDs, slot count, displayed currency | `save_profile.tres` |
| Your game's main menu destination / caption | Profile `Menu Scene` / `Menu Caption`; the return button is omitted if unset |

Camera zones are local boxes, not movement rails. Higher priority wins overlapping regions. An equal-priority seam has a small retention margin to avoid flicker. Held movement keeps its camera basis across a cut until the player releases or significantly changes the stick. Fixed cameras freeze during aiming, menus and cutscenes; room/load camera resets happen beneath transition cover.

The limited inventory is an adapter over the existing item catalog, equipment and save service. **Each owned item type takes one slot**, including weapons, ammunition and key items. A stack cannot exceed its configured limit and does not spill into another slot. Grants are all-or-nothing. Inventory layout display slots and gameplay capacity are separate settings: set both when changing the size of your case. Storage accepts whole stacks, withdraws as much as fits in one stack, and is persisted in the game's optional save extension. Stored equipment is unequipped. No discard action can accidentally destroy a quest item.

Shared direct grants and cutscene item awards consult the inventory's optional `can_accept(item, quantity)` method. A full bag rejects the award without consuming its once-only key. Arrange room capacity or storage access before a mandatory cutscene reward; automatic overflow-to-storage is not implemented.

Interaction nodes expose `Required Item`, `Consume Item`, `Required Flags`, `Completion Flag`, caption, failure text, success text and destination. Connect `completed(actor)` for custom behavior. Use stable unique completion/defeat flags and stable scene node paths for persistent objects. The `psx_save_state` capture/restore contract is shared with earlier primers. Save files remain version 2 JSON with backups, checksums and validation; existing games do not gain inventory restrictions.

The sample combat uses hitscan shots and contact enemies. Models have basic facing and tracer feedback; skeletal animation, sound, reload magazines, combination recipes, advanced pathfinding and a graphical puzzle-logic editor are extension points, not completed features. Movement, combat, camera and inventory components can be subclassed or replaced while preserving their small contracts.

## Verification

Run Godot with `--headless --path . --script tests/horror_check.gd`. It covers controls, stationary aim, both shot paths, cover, vertical targets, capacity, storage, puzzle and boss gates, room changes, menus, defeat and save/load. `tests/capture_horror.gd` runs with a renderer for visual captures. `tests/action_saves_restart.gd -- write` followed by the same script without `write` checks persistence across separate processes for both 3D action primers. Use a test user-data profile for automated saves.
