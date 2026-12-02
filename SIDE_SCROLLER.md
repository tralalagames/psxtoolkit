# Platformer, Run and Gun, and Metroidvania primers

Version 0.6 adds three starting choices built from a shared 2D side-scrolling player. **Platformer** and **Run and Gun** share stage-map progression. **Metroidvania** uses connected rooms and exploration progression. Combat is configured independently of that choice: a stage-based game can use a sword, and a metroidvania can use guns.

All examples use the toolkit's 426 × 240 viewport and original placeholder geometry. These are editable starter scenes, not complete recreations of commercial games.

## Play or generate

Press **F5** and choose **Play Platformer**, **Play Run and Gun**, or **Play Metroidvania**. The save-game selector on the right chooses which game's slots to load. Each example has an independent save profile and independent session state.

Use **PSX Toolkit → New game** and choose Platformer, Run and Gun, or Metroidvania. Choose a cleared starting room or include the playable example. Each creates an independent folder, preserves existing work and sets F5 to its starting scene. See [GETTING_STARTED.md](GETTING_STARTED.md).

**Edit world / genre preset** opens the active world's resource. Expand **Preset** to configure combat and movement, or **Nodes / Routes** to edit progression. **Edit primer controls** opens the active player's input profile. The existing **Inventory Designer** also works with these players' `Inventory` components.

| Starter | Default combat | Progression | Optional UI defaults |
| --- | --- | --- | --- |
| Platformer / Skyseed Trail | Jump on enemies and bounce | Camp, three main stages, bonus branch opened by a secret exit | Inventory and mini-map hidden |
| Run and Gun / Copperline Patrol | Hold-to-fire carbine, eight-direction aiming, spread-weapon pickup | Same stage-map foundation; stages use shooting enemies | Inventory and mini-map hidden |
| Metroidvania / The Hollow Archive | Sword plus a separately equipped projectile ability; collectible firearm | Three connected rooms, contiguous discovered-room map, double-jump gate and dash upgrade | Inventory and full map on demand |

## Controls

Bindings live in each primer's **`controls.tres`**, using the logical `pf_*` actions. Edit the binding's Key, Alternate Key, Button, or Axis fields and restart the playtest. Gameplay control profiles are independent of the adventure primer's bindings.

| Action | Keyboard | Default controller |
| --- | --- | --- |
| Move / aim | WASD or arrows | D-pad / left stick |
| Jump / enter selected stage | Space or K | A / Cross |
| Run | Shift | Right trigger |
| Primary attack | J | X / Square |
| Equipped projectile ability | I | Y / Triangle |
| Equipped healing item | L | B / Circle |
| Cycle ability | U / O | LB / RB |
| Dash, after obtaining boots | H | Left-stick click |
| Inventory, when enabled | Tab | View / Select; Start for Metroidvania |
| Map / return-to-stage-map menu | M | Start / Menu; Select / Back for Metroidvania |
| Interact with a save crystal | E / Enter or Up | D-pad Up |

Stage-map movement follows available neighboring routes. Stand on Camp and press jump/confirm to save or load. In the map menu during a stage, select **Return to stage map** to leave without claiming a clear. Menu navigation uses the shared `ui_*` bindings.

Jump height depends on how long jump is held. The motor includes an editable coyote window and landing input buffer. **Wing Charm** grants one extra jump before landing. **Dash Boots** enables a separate dash input without replacing the equipped projectile ability.

## Customize and mix systems

Every generated primer includes:

- **`preset.tres`:** independent Stomp, Melee and Shooting switches; inventory/mini-map visibility; walk/run speed, acceleration, gravity, jump strength/cut, coyote/buffer windows, upgrade item IDs and starting maximum health.
- **`player.tscn`:** separately replaceable InputSource, Movement, Combat, Inventory, Equipment and Health components. Extend the appropriate component class, replace the node/script, and keep its exported reference on the player. Gameplay coordinates remain ordinary `CharacterBody2D` physics.
- **Item resources:** `PSXSideWeapon` extends the existing weapon resource with Sword/Gun mode, cooldown, projectile speed, projectile count, spread and tint. Weapons equip through the same visual inventory. `PSXSideProjectileAction` supplies independent ability projectiles, ammo-cost support and cooldowns. The sample Moon Bolt has no ammo cost.
- **`inventory_layout.tres`:** the same editable layout format used by the action-adventure primer. Inventory storage exists even when its screen is hidden. Turn on Show Inventory in the preset to expose it.
- **`world.tres`:** stable world/node IDs, authored scene paths, map positions, routes, requirements, preset and save profile.
- **`save_profile.tres`:** game identity, slot count, currency and slot-browser title.

To give the classic platformer a sword, enable Melee, add its `trail_sword.tres` to **Player → Inventory → Starting Items**, and add the matching starting quantity. Enable Shooting and grant/equip `trail_gun.tres` for gun combat. To mix all three attack styles, enable all three switches; primary uses the currently equipped weapon, while landing on a stompable enemy still bounces. Starter items are granted once per starter key, so use a fresh run/save when testing changed starter lists.

`PSXSideEnemy` exposes health, patrol speed, shooting, stompability and an optional persistent defeat flag. Its basic patrol/turret logic can be replaced. Player bullets collide with walls and enemies; hostile bullets collide with walls and the player. Sword hits are limited to once per target per swing and check walls. Player damage uses the existing health/invulnerability and armor components.

## Stage-based authoring

Each `PSXStageNode` defines ID, title, map position, scene path, Save Point, and required progress flags. `PSXStageRoute` connects two nodes and can require flags or an owned item. A route may remain hidden until unlocked. Edit node positions in the resource Inspector; the example world map draws them directly. A dedicated drag-to-edit world-map editor is not part of this version.

Default flags are namespaced as `world:<world_id>:<node_id>:clear` and `...:secret`. Normal and secret exits are independent, allowing a bonus route to unlock before the normal path is cleared. The `world.flag(id, suffix)` helper constructs keys for custom scripts. Required node flags also prevent direct entry into locked stages.

The level scenes contain ordinary floor/platform bodies, one-way ledges, a moving platform, enemy instances, currency pickups, a checkpoint, and goal areas. Move/duplicate them in Godot's 2D editor. `PSXSideMarker` supports Checkpoint, Goal, Secret Goal, Save, Door and Hazard. `PSXSidePickup` supports quantity, a unique once-only key, optional item-award presentation, and optional automatic equipment assignment.

In **Fernway / Copper Crossing**, the upper staircase leads to the secret flag. The far-right flag is the normal exit. The first opens the bonus branch; the second opens the next main stage. Run-jump the gaps, or use the moving platform. Checkpoints become the death-respawn location. Replaying a cleared stage is allowed; collected coins do not duplicate.

## Exploration authoring

The Metroidvania world has **Exploration** enabled. It uses the same stable node/route data for discovered-room display and route requirements, but it enters room scenes through doors rather than offering a stage-selection screen.

The example path is **Moon Atrium → Root Laboratory → back to Moon Atrium → high door to Sealed Archive**. The laboratory's Wing Charm grants double jump. The high door checks ownership of that item, and the high ledge also requires the physical double jump. The archive contains a tougher turret with a persistent defeat flag and the Dash Boots upgrade. Save crystals in the atrium and archive use the shared multi-slot menu.

Doors export Target ID and Spawn ID. Target IDs refer to world nodes; spawn IDs refer to marker `psx_id` metadata in the destination scene. Routes provide the authoritative connection requirements; a door may additionally require an item. Place arrival markers outside destination door trigger areas. Map discovery uses `world:<world_id>:<node_id>:visited`. Select/Back or M opens a full-screen map of contiguous room footprints, with shared-wall door openings, a gold player cell and rose save cells. No minimap stays on the HUD. Rooms are revealed on entry and persist through saves. In PSX Toolkit → Room Map, drag footprints or edit their grid sizes; this does not create travel doors or routes automatically. Discovery is per room, not tile-by-tile fog of war.

## Persistence and extension boundaries

The shared save service now accepts players implementing `save_block_reason()`, `prepare_save_menu()`, `capture_player_save()` and `restore_player_save(data)`, plus the existing Health/Inventory components. The action-adventure, side-scrolling and 3D rail players implement this contract. Existing version-1 adventure saves remain readable by the version-2 service.

Saves contain inventory, selected equipment/ability, health, room and position, checkpoint, collected-item flags, stage/secret clears, defeated persistent enemies, exploration flags and upgrades. Map saves restore the selected node. Different profiles keep separate files and in-memory sessions. `PSX.saves.select_game(profile)` selects the appropriate session before a player initializes. Loading is an explicit disk operation; switching the workshop's game selection does not automatically load a slot.

`PSX.stages` owns asynchronous stage/map/door transitions so the calling room can be unloaded. Both 2D progression styles and the **3D side-scroller with spline camera and free-roaming 3D world map** use it. The 3D primer arrived in 0.7; see [RAIL_PLATFORMER.md](RAIL_PLATFORMER.md). The save service now writes version 2 and continues to read version-1 2D saves.

## Validation and present limits

`tests/side_check.gd` covers map routes, secret/normal unlocks, movement, jump options, stomp/gun/sword attacks, inventory, exploration gates, upgrades, save/load and independent session state. `tests/side_playthrough.gd` exercises real traversal, platforms, the high door and wall blocking. `tests/capture_side.gd` renders the launcher and all three examples. The editor harness covers creation and Inspector access for all three presets. Existing adventure/save/cutscene checks are retained.

The starter art and encounters are intentionally small. Ladders, ledge grabbing, wall jumps, slopes tuned for production, crouching/prone shooting, character animation sets, combo trees, destructible terrain, a full metroidvania completion flow and custom map-art authoring remain extensions. Shared primitives are meant to be replaced as each game's design becomes specific.


