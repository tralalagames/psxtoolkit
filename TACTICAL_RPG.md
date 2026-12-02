# 3D Tactical RPG primer

Choose **PSX Toolkit → New game → 3D Tactical RPG**. Select a cleared board or the playable Ashen Crossing / Ashen Citadel campaign. Both battles use real 3D tiles and characters with an isometric camera at 426×240. Open `examples/tactics/crossing.tscn` and press F6 to try the sample without changing your project's main scene.

## Playing

Prepare party equipment with **Tab / Back**, select the party member with **U/O / LB/RB**, then begin the battle with **Enter, Space or A/Cross**. Units take turns in speed order. Each turn allows one move and one action, in either order; end the turn when finished.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Move grid cursor | WASD / arrows | Left stick / D-pad |
| Confirm destination or target | Space / Enter | A / Cross |
| Select move | U | LB / L1 |
| Select attack | J | X / Square |
| Cycle learned skills | I | Y / Triangle |
| Cycle available consumables | L | B / Circle |
| Guard and end turn | Shift | RT / R2 |
| End turn | O | RB / R1 |
| Load / pause through save menu | Escape | Start |

Mouse users can select commands and click tiles. Blue tiles show reachable destinations, red tiles mark valid action targets, and gold marks the cursor. The HUD shows the active unit, upcoming turns, target health, predicted effect and MP cost. Required MP and consumables are spent only when an action succeeds. Guard reduces incoming damage until the unit's next turn.

Win the crossing to gain party experience and gold, save, then continue to the citadel's guardian battle. Equipped RPG gear contributes to stats, and learned skills follow character levels. Saves are checkpoints before or after battles; mid-battle saves are blocked. Defeat offers retry with a rested party or loading a checkpoint.

## Authoring

Select the room root and expand **Board**. `PSXTacticsBoard` contains dimensions, row-major elevations, blocked cells, party/enemy starting cells, enemy character resources, objective and rewards. Coordinates are zero-based `(column, row)`. Supported objectives are defeating every enemy or reaching a specified walkable tile. Starting positions must be distinct and walkable. A tool-only board preview updates in Godot's 3D view: green tiles mark party starts, rose tiles mark enemy starts, dark tiles are blocked.

**Game → Edit party / jobs / tactical rules** opens `tactics_profile.tres`. Its party, items, skills, equipment, leveling rules, inventory layout and transition are shared RPG resources. Job resources define movement allowance, climb height, melee/ranged reach, skill reach and elevation damage bonus. Jobs are assigned by party index, with a separate enemy job. Unit character resources can use custom model scenes.

**PlayerManager** exposes party definitions, starting HP/MP and starting inventory. **Items** uses RPG weapon/armor bonuses and healing, mana and revival consumables. The existing visual inventory assigns gear to individual party members. Inventory changes are available outside combat; battle item use goes through the turn/action system.

Each scene needs a unique `battle_id`. **Add room** creates a cleared board with an independent ID. Set `next_scene` to chain battles. Keep the Player, shared manager, entry marker and camera. Generated content includes the underlying RPG resources and templates used to build this primer; its playable campaign starts at `crossing.tscn`.

## Customization and scope

Party/equipment/skills use `PSXRPGParty`, `PSXRPGInventory`, `PSXRPGSkill` and `PSXRPGRules`. Grid movement, turn handling, targeting, enemy decisions and objectives live in the separate tactical board controller; extend it to replace those decisions. The HUD and editor preview are independent scripts. Movement uses uniform-cost cardinal paths, blocked cells and elevation limits. Ranged targeting checks blocked grid cells.

This is a single-player tactical battle foundation with original placeholder models. It does not include a campaign overworld, recruitment, a job-unlock UI, animation-driven attacks, facing/back attacks or mid-battle suspension. Camera and model scenes remain ordinary editable Godot nodes.

Validation: `tests/tactics_check.gd` plays both battles through victory and checks movement budgets, targeting, mana/items, rewards and saves. `tests/new_genres_restart.gd` writes then reloads in a fresh process with `-- --read`. Setup and native editor tests cover the wizard and shared settings.
