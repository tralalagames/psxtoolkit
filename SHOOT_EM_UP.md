# Shoot 'em Up primer

Choose **PSX Toolkit → New game → Shoot 'em Up**. Select horizontal or vertical scrolling and whether to include the example stages. Inventory UI is optional and defaults off. PlayerManager exposes maximum/starting health, movement speed, lives, focus multiplier and starting items. The default canvas is 426×240.

To try the bundled example without changing the project's main scene, open `examples/shmup/channel.tscn` and press F6, or launch it from `examples/timeline/workshop.tscn`.

## Controls

| Action | Keyboard | Controller |
| --- | --- | --- |
| Move | WASD / arrows | Left stick / D-pad |
| Fire continuously | Hold J | Hold X / Square |
| Bomb | I | Y / Triangle |
| Focus / slower movement | Shift | RT / R2 |
| Pause / load | Escape | Start |
| Optional inventory | Tab | Back / Select |
| Save in a cleared starter room | E / Enter | LB / L1 |

Edit `content/controls.tres` to remap inputs. Captions in the sample HUD are default-control examples and can be edited in the HUD/stage script.

## Sample and authoring

Star Channel and Star Citadel each contain four scheduled waves, ending in a boss. Destroy early enemies for power chips; collecting them raises the weapon from one shot to two and then three. Bombs consume a shared inventory item, clear hostile bullets, damage enemies and briefly protect the ship. Losing a ship spends a life and reduces power. Bosses change to faster ring attacks below half health.

Select the stage root and edit its **Waves** array. Each `PSXShmupWave` resource defines start time, count, spacing, health, movement speed, bullet speed, pattern, firing interval, score, boss status and power drops. Saved wave resources are independent for each generated game. An optional **Enemy scene** can replace the default: inherit the default enemy script, retaining its `definition`, `key`, `lane` and `receive_hit` contract. A child named `Visual` suppresses its placeholder drawing.

**Game → Edit ship / combat rules** opens the profile for orientation, background scroll speed, projectile speed, bomb damage and default firing rules. Weapon items created in **Items** supply damage and firing interval. Add sprites beneath the player's `Visual` node to replace its placeholder ship. Room `next_scene` selects the next stage; give every authored stage a distinct `stage_id`. **Add room** assigns an independent stage ID and entry marker.

## Saves and replacement boundaries

The stage-clear menu offers Save progress and Continue. Active waves cannot be saved; saves preserve health, score, lives, power level, bombs, equipment, defeated-enemy flags and cleared stages. Loading a cleared stage restores its Continue menu. Retry restores lives and power defaults while retaining earned inventory/score and defeated-enemy flags, so repeat kills cannot duplicate rewards. Cleared starter rooms can save immediately.

Player health, inventory, equipment and input remain child components. Enemy, projectile, pickup and stage scripts are separate. Transitions use the existing transition resource; entry/camera/hero identifiers support the shared room and cutscene systems.

This foundation is a single-player fixed-screen arena with a scrolling background. It does not yet include authored scrolling terrain, terrain collision, branching stage maps, local co-op or an in-editor bullet-pattern graph. Advanced patterns can extend the enemy script.

Validation: `tests/arcade_check.gd`, `tests/setup_check.gd`, `tests/arcade_dungeon_restart.gd` (write, then a fresh process with `-- --read`), and `tests/run_workspace_checks.ps1`.
