# First-Person Dungeon Crawler primer

Choose **PSX Toolkit → New game → First-Person Dungeon Crawler**. This primer uses free movement through real 3D rooms, mouse/right-stick look, melee, spells and individual character progression. Select a cleared starting room or the two-room Sunken Vestibule / Dawn Crypt example. Run `examples/dungeon/vestibule.tscn` with F6 or use the workshop to try it without changing your existing main scene.

## Controls

| Action | Keyboard / mouse | Controller |
| --- | --- | --- |
| Move / strafe | WASD / arrows | Left stick |
| Look | Mouse | Right stick |
| Run | Shift | Left-stick click |
| Jump | Space | A / Cross |
| Melee | Left mouse / J | RT / R2 |
| Block | Right mouse / Q | LT / L2 |
| Cast equipped spell | I | Y / Triangle |
| Previous / next spell | U / O | LB / RB |
| Interact | E / Enter | X / Square |
| Use equipped consumable | L | B / Circle |
| Inventory | Tab | Back / Select |
| Pause / load | Escape | Start |

All inputs are in `content/controls.tres`. Inventory and pause release the mouse. The HUD's control hints are editable sample captions.

## Example walkthrough

Save at the memory shrine near the entry. Learn Frost Orb from the pickup near the right-hand columns. Inspect the cracked stone on the left to open a secret wall and collect chainmail. Defeat the sentinel, obtain the crypt key at the back, then use the crypt door.

In the crypt, collect the mana draught, defeat the knight and guardian, and recover the Dawn Relic. Return through the exit and activate the vestibule altar to complete the objective. Shrines use the existing save-slot menu with chapter, health, gold and key-item information.

Melee spends stamina and checks distance, aim cone and solid obstruction. Blocking reduces frontal damage while spending stamina; attacks from behind bypass it. Stamina regenerates after a delay when not blocking. Spells launch physical ray-tested projectiles, consume mana and have a cooldown. Enemies award experience once; thresholds increase with level, and leveling increases maximum health and mana. Armor, health tonics and mana draughts use shared inventory/equipment.

## Customize

Select **PlayerManager** for starting/maximum health, movement, jump height, inventory capacity, FOV, mouse/stick sensitivity, maximum mana/stamina and starting items. **Edit combat / camera settings** opens the profile for regeneration, blocking, experience thresholds and per-level increases.

The **Items** designer supports icons and these relevant types:

- Weapons: damage, reach, attack interval and stamina cost. Inspect their `PSXDungeonWeapon` behavior for aim cone.
- Abilities: spell damage, mana cost and cast interval. Inspect `PSXDungeonSpell` for projectile speed and tint.
- Consumables: restore health, increase maximum health or restore mana, with a configured amount.
- Armor, key items and currency use existing item categories. Slot/stack limits are configurable.

Advanced behavior properties survive basic edits in the item designer. Equip a weapon/armor/spell or consumable through the existing visual inventory. Edit its layout with the inventory designer.

Generated scenes are ordinary Godot scenes: replace room geometry and enemy models, the camera's `ViewWeapon` model, and interaction markers. Enemy nodes expose combat stats, experience reward and defeated flags. Puzzle/door/pickup markers expose required items/flags and completion flags. The sample sliding seal responds to `open_flag`. Give copied persistent objects distinct flags. Add rooms through the workspace to retain the manager, player, camera and shrine.

`PSXDungeonCombat` specializes the shared FPS combat contract; `PSXDungeonSpell` and `PSXDungeonRestore` implement the existing item-action interface. The controller, combat module, resources, enemy script and HUD remain separate. Custom spells can subclass the item-action interface; custom combat can extend the dungeon combat component.

## Saves and scope

Shared saves preserve room/player transform, health/max health, inventory/equipment, mana, stamina, level/experience, defeated enemies, puzzles and rewards. Saves require solid ground and a lowered weapon. State is validated before loading and survives a full process restart. Shared transitions cover room changes before resetting camera poses.

This is a single-character, free-moving action dungeon crawler with original placeholder art, basic melee/ranged enemies and simple sword swing/block presentation. Grid-stepped movement, party formations, turn-based dungeon combat, procedural dungeon generation, skill trees and advanced spell effects are not included.

Validation: `tests/dungeon_check.gd`, `tests/setup_check.gd`, `tests/arcade_dungeon_restart.gd` (write/read in separate processes), and `tests/run_workspace_checks.ps1`. Rendered examples are captured by `tests/capture_arcade_dungeon.gd`.
