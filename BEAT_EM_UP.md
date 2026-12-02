# Beat 'em Up primer

Choose **PSX Toolkit → New game → Beat 'em Up** for a cleared belt-scrolling room or the two-stage Neon Docks / Iron Foundry example. Run `examples/brawler/docks.tscn` with F6 to try the example without changing the project's main scene. It is also in the workshop launcher.

## Controls

| Action | Keyboard | Controller |
| --- | --- | --- |
| Walk in the lane | WASD / arrows | Left stick / D-pad |
| Run | Shift | RT / R2 |
| Attack / throw held enemy | J | X / Square |
| Jump | Space / K | A / Cross |
| Grab | I | Y / Triangle |
| Crowd special | H | B / Circle |
| Use equipped item | L | RB / R1 |
| Save at starting terminal | E / Enter | LB / L1 |
| Inventory | Tab | Back / Select |
| Pause / load | Escape | Start |

Remap bindings in `content/controls.tres`. The sample HUD's captions are editable default-control hints.

## Combat and stages

Attacks must line up with the target's ground lane. Three quick attacks form a combo with a stronger third strike; attacking while airborne performs a jump kick. Grab a nearby ordinary enemy, then attack to throw it. A surviving thrown enemy can collide with and damage other enemies. Bosses cannot be grabbed. The crowd special costs health, knocks back nearby targets and gives brief protection; it cannot spend the player's last health points.

Each sample stage has two encounters that close the route until their enemies are defeated. A crate before the first encounter gives food. Walk to the far right after clearing both encounters to finish the stage. The Foundry's final encounter includes a boss. Food is equipped/used through the existing inventory and equipment modules.

Select **PlayerManager** for health, movement, jump height, gravity and starting items. **Game → Edit brawler combat rules** exposes lane tolerance, attack interval, combo timing/bonus, grab range, throw damage and special cost/damage. Weapon items in **Items** supply attack damage and reach in pixels; armor and healing consumables reuse existing behaviors.

The room root exposes width and next scene. Encounter nodes expose start/end gates and their persistent completion flag. Their enemy children expose health, damage, speed, boss status, reward and a unique defeated flag. Breakable props expose their reward and collection flag. Use unique IDs when duplicating encounters or props so their saved progress stays independent. The room's stage ID identifies its completion record.

Place custom art beneath the player's `Visual`. For enemies, add a `Visual` child to suppress placeholder drawing. The feet remain on the ground plane while player visual height simulates jumping. The combat, health, input, inventory and equipment modules remain separate and replaceable; custom combat modules should preserve the methods used by the player (`attack`, `grab`, `special`, `tick`, `cancel_action`) and `held` state.

## Saves and limits

Use the terminal at the starting edge or the stage-clear Save progress button. Active encounters and airborne/dead states block saving. Saves retain player health/equipment/inventory, defeated enemies, broken props, encounter flags and stage progress. Retry reloads the stage while retaining earned progress. Room changes use the existing transition resource and entry marker.

This is a single-player 2D belt-scrolling foundation with simple enemy pursuit and placeholder art. Local co-op, character selection, animation-driven hit windows, dedicated boss move sets and complex vertical platforms are future extensions. Stage geometry and default lane bounds are straightforward scripts rather than a level-painting tool.

Validation: `tests/arcade_check.gd`, `tests/setup_check.gd`, `tests/arcade_dungeon_restart.gd` (write/read in separate processes), and `tests/run_workspace_checks.ps1`.
