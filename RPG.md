# Turn-based RPG primers

Version 0.8 adds **2D and 3D Turn-Based RPG** starters. They share party progression, inventory, equipment, commands, damage rules, enemy AI, rewards and save slots. Battle formation and camera presentation are separate resources. The 3D field uses real geometry and free movement with a scene-authored camera spline.

## Play and generate

Press **F5 → Play 2D Turn-Based RPG** or **Play 3D Turn-Based RPG**. To create your own independent copy, use **PSX Toolkit → Create 2D/3D Turn-Based RPG primer**. Creation opens the new field scene and preserves previously generated folders. F6 runs the open scene directly.

Both starters contain **Starwell Hamlet** and **Starwell Sanctum**, a three-member party, several field encounters, a boss, healing/rest points and save crystals. Everything renders at the toolkit's 426×240 default. The artwork is original placeholder geometry; replace it with your own sprites, models and animation rigs.

## Battle presentations

| Preset | 2D | 3D |
| --- | --- | --- |
| Side formation | Party on one side, enemies opposite; Final Fantasy-style composition | Both sides represented by models, with approaches and action camera shots |
| Enemy front | Enemies face the player; party represented by the status panel, as in Dragon Quest-style battles | Enemies face the camera; party models are hidden at rest and can appear in attack shots |
| Visible party | Frontal enemies with the party visible in the foreground, as requested for the Lufia-style view | Rear view of party models facing the enemy formation, with action shots |
| Mobile arena | — | Characters take curved approaches around their targets, attack and return, with stronger camera movement |

The hamlet's visible encounter markers demonstrate each preset. Their **Encounter → Layout** assignment overrides the profile's default. Clear that assignment to inherit the profile layout. Changing presentation does not change damage, MP, items, turns or rewards.

The mobile arena uses choreographed movement during turns. It is not a tactical positioning system: running around an enemy does not alter attack range or cover. All 3D presets can enable or disable **Moving Camera**, tune **Camera Position / Focus / Closeup**, and adjust **Action Seconds**. Formation coordinates can be overridden using the layout's party/enemy position arrays.

## Controls and walkthrough

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Explore | WASD / arrows | D-pad / left stick |
| Run | Shift | RT / R2 |
| Interact / enter encounter | E / Enter / Space | A / Cross |
| Party menu | M | Start |
| Inventory | Tab | Select / Back |
| Change inventory's party member | U / O | LB/RB / L1/R1 |
| Equip selected inventory item | Enter | A / Cross |
| Unequip selected weapon/armor | J | X / Square |
| Use equipped quick item | L | B / Circle |
| Battle/menu navigation | Arrows | D-pad |
| Confirm / back | Enter / Escape | A / B |

**Edit primer controls** opens `controls.tres` for field actions, quick items and inventory context controls. Native menu navigation uses Godot's `ui_*` actions in Project Settings → Input Map. Help text describes the default bindings.

Explore the hamlet and interact with an encounter. Choose a command for each living party member, then the round resolves in speed order. **Attack**, **Magic**, **Items**, **Guard**, **Escape** and **Undo** are supported. Guard protects for the whole round. Magic spends MP when the action resolves. Queued items reserve their quantity so two members cannot promise the same last potion. If a target falls before a command resolves, a compatible living target is selected; actions with no valid target are skipped without spending resources.

After a win, the result panel shows XP, gold, loot, levels and newly learned spells. The first field victory unlocks the Warden encounter in the Sanctum. Use a rest crystal to recover HP/MP, then enter the Sanctum through its field marker. The boss cannot be escaped; defeating it grants a **Starwell Seal**, a **Sunblade**, and the story-completion flag.

**M / Start** shows member levels, XP needed for the next level, HP/MP and combat stats. Its Magic buttons cast learned healing/revival spells on party members. **Tab** opens the existing visual inventory, including directly from the party menu. Select a member with U/O or the shoulders before equipping. Use J/X on their selected equipped weapon or armor to clear the slot before transferring that copy to another member. Equipment never duplicates: assigning one item to two members requires owning two copies. The quick consumable slot is shared; field use targets the currently selected inventory member.

Defeat restores the party at the current room's entrance/checkpoint without granting victory rewards. Escape keeps injuries and spent resources, grants no rewards, and leaves the encounter available. Victory removes non-repeatable encounters; set **Repeatable** on an encounter for battles that can be fought again.

## Author the 3D exploration camera

The player is a freely moving `CharacterBody3D`, separate from the camera paths. The floor, boundaries, columns, models and lighting are real 3D scene nodes.

1. Open the generated `hamlet.tscn` or `sanctum.tscn` in Godot's 3D workspace.
2. **Edit RPG exploration camera path** selects `CameraPath`. Drag its native Path3D points and handles to choose camera locations around the environment.
3. `CameraGuide` is a ground-level reference curve. The player's nearest position along this guide maps to progress along the camera path. It does not constrain player movement.
4. `CameraRig` references the player and both paths. Adjust FOV, Smoothing and Focus Height in the Inspector. The camera looks toward the party leader.
5. Run F6 and walk across the whole room to check framing. Keep the guide free of self-intersections and place camera points where walls and scenery will not obscure the player.

Camera updates freeze while a battle, menu or cutscene owns the view. Loading or recovering from defeat snaps the field camera under transition cover. Room changes use the same persistent director as the other primers. The 3D player and field camera expose `hero` and `room_camera` target IDs for timeline authoring.

## Configure and replace systems

Use **Edit RPG party / rules / presentation** to inspect the active field's `rpg_profile.tres`.

| Resource / component | Configuration and replacement |
| --- | --- |
| `rpg_profile.tres` | Party roster, rules, default attack/guard, battle controller scene, default layout, transition, controls, starting bag and save profile |
| `character_*.tres` | Stable ID, name/role, starting stats, growth per level, learned skills, initial weapon/armor, elemental weakness, sprite and model references |
| `skill_*.tres` | MP cost, power, physical/magic calculation, element, effect, target type, learn level, effect color and melee/casting motion |
| `rules.tres` | XP thresholds, level cap, level-up recovery, guarding, weaknesses and escape chance; extend `PSXRPGRules` to override damage or initiative |
| `enemy_ai.tres` | Default targets the weakest ally and uses affordable offensive skills; extend `PSXRPGEnemyAI.choose(battle, unit)` for another policy |
| `encounter_*.tres` / `boss.tres` | Enemy roster, AI, required/victory flags, repeatability, escape permission, XP/gold/loot, layout and optional transition override |
| `layout_*.tres` | Formation, 2D/3D selection, positions, camera direction, action timing, arena scene and optional replacement view scene |
| `battle_arena.tscn` (3D) | Editable battle scenery, models and lighting; referenced by the 3D layouts |
| `model_*.tscn` (3D) | Replace the generated meshes/materials or assign another character model scene |
| Item `.tres` resources | Shared item identity, icon/category and behavior; `PSXRPGGear` adds attack/defense/magic/speed, `PSXRPGSkill` implements consumables |
| `inventory_layout.tres` | Existing Inventory Designer resource: filtered equipment, consumables, key items, details, gold and equipped slots |
| `player.tscn` | Replaceable native 2D/3D controller, Explorer, Party, Inventory, Health, Equipment and InputSource components |
| Field marker nodes | Encounter, save, rest and door behavior; move markers using Godot's normal scene tools |

Character definitions are immutable starting configuration. Runtime member dictionaries hold HP, MP, XP, level and equipment; changing the inspected character resource does not silently overwrite existing player progress. Start a fresh save/profile when changing roster identity or progression assumptions.

`PSXRPGSkill` supports single/all enemies, single/all allies, self and fallen-ally targets, with damage, healing, MP restoration, revival and guard effects. The default XP award goes to every party member, including fallen members; level-up recovery is configurable. Damage is deterministic in the starter. A custom rules resource can implement different formulas and turn ordering.

The optional **Battle Scene** must have a root extending `PSXRPGBattle`. Override its behavior while retaining the command/resolve/result interface and signals consumed by the UI. A layout's **Custom View** must be a `Control` implementing `setup(battle)`, `refresh()` and `play_action(event)`. Events contain source/target unit indexes, amounts and the skill resource. This allows replacing animation or presentation without modifying inventory or save code. For a completely different command UI, the separate `battle_ui.gd` is the presentation boundary.

## Inventory, saves and transitions

The RPG inventory extends the existing bag adapter. Currency, consumables, key items and equipment remain normal `PSXItem` resources. Per-member weapon/armor assignments live in party state; the shared quick item remains in the existing equipment slots. Counts, item presentation grants and the Inventory Designer use the existing services.

Save crystals open the existing multi-slot browser. Its summary shows chapter, room, combined current/max **party HP**, gold, key items and played time. Each slot also retains every member's HP, MP, XP, level and gear, plus the field position and encounter/boss/story flags. Learned skills are derived from the saved level and authored definitions. Both RPG versions have distinct game IDs and isolated in-memory sessions.

Version-2 saves now include optional `game_state`; RPG data lives in `game_state.rpg.members`. Version-1 and earlier version-2 non-RPG saves remain readable. Party validation rejects missing/changed member IDs, incompatible levels, invalid health/mana and equipment assignments exceeding owned quantities before loading changes live state. Keep resource paths and IDs stable after shipping saves.

Saving is disabled during battle. These are field checkpoint saves, not suspended mid-round battles. **F5 → 2D RPG saves / 3D RPG saves → Load saved game** resumes from disk. Current field cameras and actors stay in place under the battle overlay; fade, dissolve and shatter transitions control the handoff. Change `battle_transition.tres` or an encounter's transition override to select another effect.

## Starter boundaries and checks

The included encounters are visible/interactable, with one to four active party members and up to four enemies. Random encounter tables, runtime recruitment/bench management, shops, status-effect stacks, ATB, tactical movement/pathfinding, cinematic timelines per skill, skeletal animation sets and camera-obstruction avoidance remain extensions. The arena movements are presentation tweens; authored battle obstacles do not provide navigation or cover.

```text
godot --headless --path . --script tests/rpg_check.gd
godot --headless --path . --script tests/rpg_ui_check.gd
godot --headless --path . --script tests/rpg_restart.gd
godot --headless --path . --script tests/rpg_restart.gd -- --read
godot --path . --script tests/capture_rpg.gd
```

The RPG checks cover command legality/order, resources, equipment, target selection, revival, rewards, progression, defeat/escape, field movement/camera behavior, all 3D formations, custom battle controllers and save validation. UI checks exercise gamepad confirmation/back, actual encounter interaction, animated rounds, field magic, inventory context and save slots. Restart checks load both dimensions in a fresh process. The editor harness checks independent generation and Inspector/path access. Rendered screenshots are written to `tests/artifacts/rpg/`.

`tests/build_rpg_demos.gd` regenerates and **overwrites the bundled examples**. Use the editor's Create buttons for games whose edits should be preserved.
