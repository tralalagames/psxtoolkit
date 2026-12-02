# First-person shooter primer

Version 0.11 adds a configurable FPS foundation and the original **Relay Outpost** example. It uses real 3D rooms rendered at the toolkit's 426×240 resolution.

## Start

Use **PSX Toolkit → New game → First-Person Shooter**. Leave the example checkbox off for a cleared room containing the FPS player, PlayerManager, first-person camera and save terminal. Enable **Include the playable example adventure** for the outpost/reactor sequence. The wizard creates independent editable resources in a new folder and sets F5 to its starting scene.

To try the supplied sample directly, open `examples/fps/outpost.tscn` and press F6, or select **Play First-Person Shooter** in the workshop. A plugin already running when the update was installed may need a project reopen to refresh its genre list.

## Default controls

| Action | Keyboard / mouse | Controller |
| --- | --- | --- |
| Move / strafe | WASD / arrows | Left stick / D-pad |
| Look | Mouse | Right stick |
| Sprint | Hold Shift | Hold left-stick click |
| Jump | Space | A / Cross |
| Fire | Left mouse / J | RT / R2 |
| Zoom | Right mouse / Q | LT / L2 |
| Reload | R | X / Square |
| Interact | E / Enter | Y / Triangle |
| Use equipped medkit | L | B / Circle |
| Previous / next weapon | U / O | LB / RB (L1 / R1) |
| Inventory | Tab | Select / Back |
| Pause | Escape | Start / Menu |

Edit `controls.tres` through the Game tab to swap bindings. Movement remains available while firing or zooming. Zoom slows movement using the profile's focused-speed multiplier. Inventory, save menus, pause and defeat release the mouse. Returning to play waits for held fire/interact/jump/reload inputs to be released before resuming.

## Two-room walkthrough

1. Start in the outpost with the service pistol, 64 total rounds and two medkits. Eight rounds are loaded into the pistol, leaving 56 in reserve. The terminal on your right saves your field log; the yellow supply box on your left contains 32 more rounds.
2. Collect the pulse rifle on the right. Equip it in inventory or cycle weapons. It has a 24-round magazine and automatic fire. Both weapons draw from the same reserve.
3. Defeat or evade the sentry. Collect the red access card at the far left end and use the red reactor access terminal at the back. The vest on the low cover near the left side can be equipped for damage reduction.
4. The reactor has another ammo supply and save terminal, a ranged guard and a guardian. Shoot the guardian to unlock the relay-core pickup near the back.
5. Take the core, return through the exit and use the outpost uplink near the original spawn. Completion, defeated enemies and collected items use the existing persistent flags.

Interactions select a nearby object in front of the camera and reject objects behind solid geometry. They use the same editable interaction nodes as the other 3D primers.

## Player and camera settings

Select **PlayerManager** in a wizard-generated room for maximum/starting health, walk/run speeds, jump height, gravity, inventory capacity, starting items, FOV, mouse sensitivity, controller look speed and inverted Y look. These are shared across that game's generated rooms. Starting defaults apply to new sessions; existing saves keep their recorded state.

**Game → Edit combat / camera settings** opens `fps_profile.tres` for eye height, zoom FOV, pitch limit, focused movement speed, view-weapon visibility and other advanced settings. Eye height should remain inside the player's collision shape. Jump height uses metres. Mouse sensitivity uses screen-relative motion, independently of viewport integer scaling.

The `Cameras` component and `EyeCamera` are separate from the player motor. Replace the meshes under **EyeCamera → ViewWeapon** for your game's weapon art, or disable the placeholder model. The default model is shared across weapons and does not include animation.

## Weapons and ammunition

The Items tab creates FPS weapons with icon, damage, fire interval, range, ammo item ID, automatic-fire toggle, magazine capacity and reload duration. **Inspect resource** exposes the underlying `PSXFPSWeapon`; the normal item-designer starting-inventory and pickup-placement workflows also work.

- Magazine size above zero enables per-weapon loaded ammunition and timed reloads. First equip fills a magazine from reserve. Reload transfers only the missing rounds when its timer finishes.
- Switching weapons or opening a menu cancels reload without spending ammunition. Each weapon keeps its own loaded count.
- Magazine size zero draws one round directly from shared inventory for every shot and does not require reloads.
- A blank ammo ID provides unlimited reserve. With a nonzero magazine size, reloads still apply.
- Ammo is an ordinary counted inventory item. Create it as a Key item, set its stack limit, and reference its stable ID from the weapon's ammo field. The sample uses `rounds` with a 240-round reserve cap.

Medkits and armor use the existing consumable and equipment behaviors. The inventory menu is optional in the wizard; quick-item use and weapon cycling still work when it is disabled.

## Saves and replaceable systems

The FPS uses the existing slot menu, save profiles, item catalog, room state, flags and transition service. Loaded rounds live in `PSX.game_state.fps.magazines`, keyed by stable weapon item ID; reserve rounds remain inventory counts. Both survive room transitions and full process restarts. Saves validate magazine capacities against the authored weapon resources. Altering item IDs or reducing capacities can invalidate older saves, as with the toolkit's existing inventory limits.

Runtime pieces are ordinary scripts: FPS player, camera, combat and HUD under `addons/psx_toolkit/primers/fps`. Combat reuses the health/damage contracts and inventory adapter; enemies reuse the third-person primer's ranged enemies and persistent defeated flags. Native meshes, collision, interaction nodes and resources remain editable. Weapon fire is hitscan; a replacement combat component can implement projectile weapons while retaining the inventory/save interfaces.

The current primer has placeholder art and basic collision movement. It does not yet include production animation/audio, recoil patterns, crouching/sliding, ladders, melee attacks, multiplayer or automatic navigation around obstacles. Tests cover movement, mouse/controller look, firing, cover, reload interruption, weapon cycling, menu ownership, the two-room objective, save/load and fresh-process ammo persistence.
