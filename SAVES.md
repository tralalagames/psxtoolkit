# Save points and save slots

The adventure primer includes an interactable **Memory Shrine** in each room, near the entrance. Stand below its crystal, face it, and use your normal primary/interact control (J or X/Square by default). The full-screen 426 × 240 menu offers **Save** and **Load** tabs. Choose a slot with the keyboard arrows or D-pad and confirm with Enter/A/Cross; click also works. Escape/B/Circle cancels. The game world pauses while the menu is open.

Press F5 → **Adventure saves → Load saved game** to resume after restarting the game. This opens the same slot browser without requiring a player or save-point interaction first. Occupied slots require overwrite confirmation. Loading also asks before replacing unsaved progress. Confirmation initially focuses Cancel.

Each card shows its slot number, chapter description, room, played time, saved date/time in UTC, health bar with current/maximum HP, currency count, and owned key items. Multiple key items appear as icons; a +N marker indicates overflow, and the card tooltip lists all their names. Empty and unreadable slots have distinct states. Three cards fit on one page; more configured slots use page arrows.

## Configure without scripting

- **`save_profile.tres`:** set Game ID, Slot Count (1–12), Currency ID/Title and Menu Title. Assign the same profile to every room of a game. A generated primer gets its own profile and Game ID, so separate generated games do not share files by accident. Keep that ID stable once players have saves.
- **`MemoryShrine` node:** edit Chapter (default “Chapter 1: Unlocked memories”), Completed Flag and Completed Chapter. The example switches the description after `adventure_complete`. Duplicate/move this node to add another save point. It has no collision, so players can reach it from any clear direction.
- Add a **`PSXAdventureSavePoint`** node through Godot's Add Node dialog to author another shrine. Its drawn crystal is a placeholder; replace the drawing script or provide your own interactable calling the same service to use custom art.
- Menu input uses Godot's `ui_accept`, `ui_cancel`, `ui_up/down/left/right` actions. Existing gamepad mappings are retained; conventional A/B/D-pad bindings are supplied when absent. Change those actions in Project Settings → Input Map to customize menu controls independently of combat controls.

For generated games with a separate title screen, assign `PSX.saves.profile` to that game's `save_profile.tres` before opening its load browser. The bundled workshop selects the profile for the chosen game. `PSX.saves.select_game(profile)` also isolates in-memory state when switching games. Loading an existing save never grants starter items a second time.

## What persists

| State | Stored representation |
| --- | --- |
| Inventory | Stable item IDs, quantities, and authored item resource paths |
| Equipment | Weapon, armor, quick item, selected ability, and ability-cycle order |
| Health | Current and maximum HP, including upgraded capacity |
| Room/player | Scene path, standing position and facing; loaded position becomes the respawn checkpoint |
| Puzzle/story progress | Boolean PSX flags: levers, opened chests, latched gates, defeated enemies/bosses and completed story events |
| One-time rewards | Granted award IDs, including cutscene Give Item awards |
| Physical puzzle objects | Per-room pot positions; pressure plates recompute from restored weights |
| Slot summary | Chapter, room title, timestamp and active play time |

Room object snapshots are captured when saving and on ordinary adventure room transitions. Returning to a room restores them. Save loading applies flags and inventory **before** the incoming room's `_ready`, so defeated bosses and exhausted chests initialize correctly. Health, position and puzzle objects are restored under the transition's black cover. A completed boss victory cutscene does not replay on load.

Saving is unavailable during dialogue, item presentations, transitions, death or jumping. Save-point interaction already follows the player's grounded, facing, range and line-of-sight rules. Carried objects must be put down. Transient combat state (projectiles, attack animations, enemy partial health and ability cooldowns) is recreated; this is a checkpoint save, not a frame-perfect combat snapshot. The action-adventure, side-scrolling 2D and rail-platformer 3D players provide save adapters; other player implementations need an adapter. See [SIDE_SCROLLER.md](SIDE_SCROLLER.md) and [RAIL_PLATFORMER.md](RAIL_PLATFORMER.md).

## Files and recovery

Files live at **`user://saves/<game_id>/slot_01.json`** etc., outside the project assets. Use Godot's **Project → Open User Data Folder** to locate that directory. Copying the project itself does not copy player saves. Headless tests use a separate test profile and `user://psx-save-tests/`; they do not write to normal game slots.

The version-2 JSON envelope (with continued support for version-1 2D saves) contains a payload and SHA-256 checksum to detect accidental damage. The service validates types, ranges, schema version, game identity, equipment assignments and resource availability before applying state. It writes a temporary file, verifies it, rotates the previous valid primary to `.bak`, then promotes the temporary file. File-system failures are reported in the menu. If a primary is missing or damaged and its backup is valid, the browser labels it **BACKUP** and loads that older revision. A backup may contain less progress. This is recovery support, not a guarantee against every hardware or power failure.

Version 2 supports explicit 2D/3D player dimensions. Loading checks that dimensions match the room player; 3D stage adapters also reject positions incompatible with an edited movement rail. Keep item IDs, resource paths, room scene paths and saved object node paths stable. Changed/missing definitions are reported when loading. Schema migrations, renamed-resource remapping, cloud synchronization, encryption, slot deletion and multiple player characters are not implemented.

## Extension boundary

The RPG primers also save party members through optional version-2 `game_state.rpg.members`: individual HP/MP, levels, XP and equipment. Slot health summarizes the whole party. The service isolates this state per game profile and restores it before the incoming field initializes; RPG adapters validate member IDs, progression and equipment ownership. Existing version-1 and version-2 saves without genre state remain readable. Mid-battle saves are disabled. See [RPG.md](RPG.md).

`PSX.saves` is a separate runtime child service, with `open_menu(actor, chapter, load_only)`, `save_slot(slot, actor, chapter, overwrite)`, `inspect_slot(slot)`, and asynchronous `load_slot(slot)`. Operations return dictionaries with `ok` and an optional `error`. Slots are numbered from 1. The service emits `saved(slot)` and `loaded(slot)` signals. The UI owns confirmation; direct save calls must explicitly set `overwrite = true` for an occupied slot.

Custom puzzle objects can join **`psx_save_state`** and implement `capture_save_state() -> Dictionary` and `restore_save_state(state: Dictionary) -> void`. Return JSON-compatible values: dictionaries, arrays, strings, numbers, booleans and null. Convert vectors to numeric arrays. The key is the object's node path relative to the room root. Restore methods should be deterministic and avoid granting rewards. For simple persistent conditions, use unique `PSX.set_flag()` keys instead.

## Checks

Run with your Godot console binary from the project root:

```powershell
godot --headless --path . --script tests/save_check.gd
godot --headless --path . --script tests/save_check.gd -- --write-session
godot --headless --path . --script tests/save_check.gd -- --read-session
godot --path . --script tests/capture_saves.gd
```

The last two headless invocations verify disk persistence across separate game processes. The rendered capture writes save-point, slot-browser, overwrite-confirmation and title-screen images to `tests/artifacts/saves/`. Existing adventure, inventory, timeline and editor regression checks also remain relevant.


