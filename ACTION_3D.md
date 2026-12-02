# Third-person 3D Action-Adventure primer

Run **F5 → Play 3D Action-Adventure** (scroll down), or use **PSX Toolkit → Create 3D Action-Adventure primer** for independent scenes/resources. The sample, **Beacon Plaza / Signal Ruins**, is a small 3D exploration-and-combat adventure with freely controlled movement and aim, platform traversal, item progression and a return quest.

## Controls

| Action | Controller | Keyboard / mouse |
| --- | --- | --- |
| Move / strafe | Left stick / D-pad | WASD / arrows |
| Aim / orbit camera | Right stick | Mouse |
| Fire while moving | R2 | J / left mouse |
| Focus aim (closer view, movement stays enabled) | Hold L2 | Q / right mouse |
| Jump | A / Cross | Space / K |
| Run | Hold L3 | Shift |
| Interact | X / Square | E / Enter |
| Use repair pack | B / Circle | L |
| Recenter camera behind facing | Y / Triangle | V |
| Inventory | Select / View | Tab |
| Pause / release mouse | Start / Options | Escape |

The left stick changes movement without changing camera aim. The right stick changes yaw/pitch without translating the player. Firing and focused aiming permit movement, strafing and jumping. The buster starts with unlimited energy; weapon resources can instead require shared inventory ammunition. The mouse is captured during play, released for menus, and recaptured on resume.

## Play the sample

1. Explore the plaza. Jump up the three west platforms to reach the relay cell. Every ledge is reachable using normal movement/jump inputs.
2. Collect energy shards. The workshop offers a stronger buster for 20 shards; the purchase grants and equips it once. Defeat or avoid the scout.
3. Install the cell in the relay near the northern exit. This unlocks the connected signal ruin.
4. In the ruin, dodge visible enemy bolts, use pillars as cover, and defeat the guardian. Recover the ancient core.
5. Return to the plaza and use the core terminal to restore the beacon.
6. Save at the explorer-log terminals. Slots show chapter, room, life/max life, shards and key items; they retain gear, stored items, quest flags and enemy state.

## Customize

Open `action_profile.tres` with **Edit 3D action movement / camera / combat**. Set speed, run multiplier, jump speed, gravity, focused movement multiplier, follow/focus distance, camera height, smoothing, sensitivity, pitch limits, starting gear, health and inventory rules. The `Cameras` node uses a separate `PSXAction3DCamera`; it retracts against walls and checks the smoothed position for obstruction. Replace it without rewriting the combat or save service.

Set profile `Menu Scene` / `Menu Caption` to your own title screen for the pause/defeat return button. The sample points to the workshop; a generated game in another project leaves this unset if no workshop exists.

The starter profile extends the common 3D action configuration used by survival horror. The third-person player and combat components override its stationary-aim policy. Both use the same health/equipment services, limited-bag adapter, storage, item resources, hitscan/reticle logic, puzzle interactions, transition service and versioned save slots. Each generated game has its own save ID and state. The action starter has a larger 24-type bag; change its capacity/stack limits and visual layout independently if your game needs another inventory style.

Weapons are ordinary `PSXItem` equipment with `PSXHorrorWeapon` behaviors: damage, range, rate, automatic fire, tracer color and optional ammo ID. `buster.tres` and `buster_mk2.tres` are examples. Replace `Player/Combat` with a subclass to implement charged shots, projectile weapons, lock-on or other attacks. The supplied player uses direct reticle aim without lock-on or aim assist.

`explorer.tscn` and `sentry.tscn` are editable original geometry. Rooms use native meshes, bodies and collision shapes. The scout uses the contact-enemy mode; sentries and the guardian launch moving ray-swept bolts. Ranged enemies expose attack interval, damage, detection distance, projectile speed and an optional projectile scene. A custom projectile root implements `direction`, `speed`, `damage`, and `source`; preserve collision/movement behavior in its script.

Puzzle/door/pickup nodes share the interaction contract described in [SURVIVAL_HORROR.md](SURVIVAL_HORROR.md). The upgrade interaction adds editable `currency` and `price`. Connect interaction `completed(actor)` signals or replace scripts for additional quests and puzzles. Use stable IDs and node paths for save progress. Use **Inventory Designer**, **Edit primer controls**, and `save_profile.tres` for the existing toolkit systems.

This is a playable genre starter with placeholder art and simple enemy behavior. The buster is hitscan, while enemy bolts travel and can be dodged. Skeletal animation, audio, navigation meshes, lock-on, complex boss phases and a weapon-upgrade tree are not included. They can be added through the component/resource boundaries above.

## Verification

`tests/action_3d_check.gd` exercises independent movement/aim, moving fire, focus movement, jumping onto all three platforms, camera-wall collision, currency purchases, puzzles, boss return progression, menus, projectile damage and save/load. Run with a display to verify actual mouse capture; headless mode verifies the remaining behavior. `tests/capture_action_3d.gd` captures both rooms, focus view, inventory and the workshop. Fresh-process save checks are shared with the horror primer in `tests/action_saves_restart.gd`.
