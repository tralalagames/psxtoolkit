# Product direction

Build a room-based authoring toolkit inside Godot for small 2D, 3D, and mixed-presentation games. Creators should configure most common interactions visually while retaining full access to Godot scenes, resources, shaders, scripts, and signals. Genre presets must be examples of composition, never hardcoded game logic that every project inherits.

## Tactics, rail shooting and rhythm — implemented in 0.13

- 3D tactical battles with configurable boards, elevation/blocking, movement previews, speed-based turns, jobs, ranged/melee/skill/item targeting, guard, objectives and two playable battles. Existing RPG party, gear, skills, leveling and saves are reused.
- 2D/3D rail shooters with native camera paths, target resources, cover and flight/dodge variants, civilians, bosses, magazines/reloads and best-score persistence. Two sample stages per dimension.
- Rhythm with original synthesized audio, tap/hold charts, audio-clock judgments, manual timing offset, grades and two songs. Main-workspace Beat Chart editor supports note placement/dragging/removal, hold duration, tempo, lane count, audio selection, preview, validation and undo.
- Wizard, relevant PlayerManager fields, genre-aware items, workshop entries, shared checkpoint saves/transitions, fresh-process save tests and native editor tests. These remain single-player primers; campaign overworlds, branching rails, advanced rhythm note types and multiplayer are future extensions.

## Arcade and dungeon primers — implemented in 0.12

- 2D shoot 'em up with horizontal/vertical presets, resource-authored waves, aimed/fan/ring projectiles, power drops, bombs, lives, score and two boss stages.
- 2D belt-scrolling beat 'em up with lane-aware melee, three-hit combos, jump kicks, grabs/throws and collateral damage, health-cost specials, breakable pickups and gated encounters across two stages.
- Free-moving 3D first-person dungeon crawler with melee/stamina, directional blocking, spells/mana, experience/levels, key/secret/boss progression and a two-room return quest.
- All three integrated into the setup wizard, relevant PlayerManager settings, item designer, workshop launcher, shared inventory/equipment, transitions and save slots. Save state verified in fresh processes. Cleared rooms and example content use separate game folders.
- Single-player placeholder art and basic AI; scrolling terrain/obstacles, co-op brawling, grid-based dungeon movement and party dungeon combat remain extensions.

## First-person shooter — implemented in 0.11

- First-person camera, mouse/right-stick aim, camera-relative movement, sprint, jump and zoom; screen-relative mouse sensitivity remains consistent under viewport scaling.
- Semi-automatic and automatic hitscan weapons, per-weapon magazines, timed reloads and weapon cycling. Existing health, armor, inventory, item designer, enemies, room transitions and save slots are reused.
- Two-room outpost/reactor sample with ammo, medkits, armor, key-card access, guardian and return objective. Partial magazines and reserves persist across rooms and saves.
- Wizard/game workspace integration, FPS PlayerManager settings and editable resources/components. Basic geometry and placeholder art; animation, audio, multiplayer and advanced FPS movement remain extensions.

## Game authoring workspace — implemented in 0.10

- Main PSX Toolkit editor workspace with first-start genre wizard, independent game folders, cleared room or playable examples, and genre-specific actions.
- Shared PlayerManager Inspector settings for health, movement, jump height, starting inventory and RPG party defaults.
- Item library with icon picker, type-specific stats/effects, starting-inventory integration and undoable pickup placement. Advanced behaviors remain editable resources.
- Metroidvania room footprints arranged on a draggable grid, adjacent door openings, persistent room discovery and a Select/Back full-screen map with no HUD minimap.
- Existing inventory designer and cutscene editor live in the workspace. Travel doors/routes still require scene/resource authoring; no automatic room stitching or level painting is included.

## 3D action primers — implemented in 0.9

- Survival horror: two real 3D rooms, fixed camera regions with seam retention, movement intent across camera cuts, stationary fixed-view and shoulder-view aim/fire, pitch/reticle/muzzle obstruction, limited item stacks and shared storage.
- Third-person action-adventure: separate movement/aim sticks, moving buster fire, focus view, jumping, collision-aware follow camera, currency upgrade, linked plaza/ruin quest, ranged enemies and a guardian objective.
- Both compose existing inventory/equipment/health, puzzle flags, scene transitions and multi-slot saves; generated resources, models, controls and components remain editable independently.
- Editor shortcuts, playable workshop entries, rendered captures, integration/playthrough tests and fresh-process save checks. See SURVIVAL_HORROR.md and ACTION_3D.md for contracts and current limits.

## Architecture

| Layer | Responsibility | Replacement boundary |
| --- | --- | --- |
| Project | Room registry, persistent game state, saves, input profiles | Resources and service interfaces |
| Room | Scene, exits, spawn points, named actors/cameras, local state | Ordinary Godot scenes |
| Presentation | Pixel resolution, materials, camera style, 2D layers, background plates | Profiles, shaders, native nodes |
| Gameplay | Interaction, inventory, health, combat, puzzle conditions, encounters | Optional scene components and resources |
| Sequencing | Dialogue, camera choreography, animations, audio, room barriers, events | Versioned action resources and custom handlers |
| Authoring | Room map, inspectors, timeline, palette, validation, previews | Editor-only plugin code |

2D and 3D share meaning (interact, take damage, acquire item, enter room), not physics implementations. Keep native CharacterBody2D/3D and Area2D/3D where appropriate. Actors bind to stable room-scoped identifiers so cutscenes do not depend on a specific prefab's internal node hierarchy.

The runtime must ship independently of editor tools. Definitions must not store mutable runtime progress. An executing sequence belongs to the persistent director, allowing its original room to be destroyed safely.

## First foundation — implemented

- Editor dock that generates editable 2D/3D rooms and sets retro display presets.
- Sequential command resource editor with add/reorder/remove, Inspector fields, explicit saving, and structural undo.
- Persistent sequence director: dialogue, camera cuts, native animation playback, fades/room changes, flags, events, and condition waits.
- Inspector-configured Area triggers with interaction, condition, and once-only behavior.
- Replaceable player controllers and a retro material.
- A playable cross-room demo with automated integration checks.

This proves the lifecycle and replacement boundaries. It is not yet the complete low-code authoring experience.

## Cutscene handoff and rewards — implemented in 0.3

Camera ownership is released only behind transition coverage, including the final gameplay handoff. Incoming first poses are prepared before reveal. Shared transition resources provide fade, dissolve, and crack-and-fall effects. Give-item timeline markers pause/resume the parent timeline and support editable animated presentation scenes, inventory counts, and unique award IDs. Inventory presentation and save persistence were added in 0.4 and 0.5.

## Action-adventure primer and inventory designer — implemented in 0.4

A 426 x 240 starter now generates independent player/enemy/room scenes, controls profiles, item definitions and a shared inventory layout. Movement, combat, interactions, inventory, equipment and health are replaceable components. Item categories cover key items, consumables, currency and equipment; equipment slots separate weapon, armor, quick item and ability. The example connects a carry/throw puzzle to a two-phase boss and the existing cutscene director.

Inventory layouts are resources with draggable filtered grids, details, equipped slots, counters and optional portraits. The editor and runtime share the renderer. Slot counts are paged presentation capacity, not storage limits. Shops, weight/grid-packing rules, drag-to-reorder bag contents, full character animation and broader encounter behaviors remain future work.

## Save points and persistence — implemented in 0.5

The 2D adventure primer now has interactable Memory Shrines, a configurable multi-slot save/load menu, chapter/room/key-item/health/currency summaries, disk persistence, schema validation and previous-file backups. Inventory, loadout, rewards, story/puzzle/boss flags and placed puzzle objects restore before the transition reveals the room. The workshop can load a saved adventure after restarting. See `SAVES.md`. Save migrations, cloud sync and adapters for other player types remain extensions.

## Side-scrolling primers — implemented in 0.6

Platformer and Run and Gun share stage-map progression with normal/secret exits and checkpoints. Metroidvania uses connected rooms, visited-room mapping and item-gated exploration. They share configurable movement, stomp/sword/projectile combat, inventory, health and save adapters. Three independent generators and examples demonstrate those defaults. See `SIDE_SCROLLER.md`.

## 3D platformer — implemented in 0.7

A native CharacterBody3D motor constrains horizontal movement to a Path3D while retaining physical jumping and collision. An independent camera path follows stage progress around bends. The free-roaming 3D map discovers and unlocks entrances to two main stages and a secret bonus stage. Stomp and optional melee/projectile combat share inventory, equipment and health; version-2 saves support 3D vectors while still reading version-1 2D saves. The editor generates independent scenes and exposes native movement/camera path selection. See `RAIL_PLATFORMER.md`. Rail branches, moving-platform carry, advanced animation, camera obstruction handling and 3D mini-map authoring remain future work.

## Turn-based RPG primers — implemented in 0.8

2D top-down and 3D free-exploration starters now share a party, speed-ordered command rounds, consumables, MP magic, per-member equipment, XP growth and level-gated spells. Battle views support opposing sides, enemy-front, visible-party formations and a mobile 3D arena with character/camera choreography. Real 3D fields use scene-authored camera splines independent of player movement. Existing inventory layouts, transitions and save slots carry the shared bag and new per-member state. Rules, enemy AI, battle controller and view have explicit replacement boundaries; the editor creates independent games. See `RPG.md`. Recruitment, shops, random encounters, status-effect systems, ATB and tactical movement remain future work.

## Next vertical slice — broader room and encounter authoring

The **0.2 cinematic milestone is implemented**: parallel motion/dialogue/event/flag tracks, draggable and resizable clips, native-gizmo start/end pose capture, isolated scrub preview, room reordering, validation, event receivers, and a continuous two-2D/two-3D room demonstration. See `TIMELINE.md`. The preview suppresses gameplay events and uses saved visuals; audio, curves, nested sequences, and branching remain future extensions.

Build one short, complete original game sequence: inspect a clue → solve a switch puzzle → unlock a door → cinematic transition → encounter intro → fight → victory cutscene → save → reload with progress intact.

That slice should deliver:

1. **Room browser and graph:** stable room IDs, exits, spawn pickers, previews, validation of broken links and duplicate IDs.
2. **Interaction and puzzle components:** prompts, inspect/take/use, switches, counters, ordered inputs, conditions, reusable action lists, and per-instance state keys.
3. **Inventory and save data:** item definitions separate from instances, schema versions, room state restoration, checkpoints, and explicit reset behavior.
4. **Encounter components:** damage/health, arena activation, spawn groups, phase conditions, attack-pattern slots, victory/failure outcomes. Combat behavior remains swappable.
5. **Cinematic timeline expansion:** audio tracks, curves/keyframes beyond two-pose motion, nested sequences, branches, skip rules, and stronger event preview support. The initial motion/dialogue/event timeline and room-transition barriers shipped in 0.2.

Use the slice to decide which operations need one-click authoring. Avoid accumulating disconnected feature panels before a creator can finish and customize this short game.

## Timeline model

Use a sequence of **room segments**, each containing parallel tracks. A room transition is a synchronization barrier: finish/cancel room-local work, fade/load, bind targets in the destination, then resume. Within a segment, clips can overlap; dialogue, gameplay conditions, and loading may suspend the sequence clock.

Godot AnimationPlayer already handles local keyframe interpolation, method/audio tracks, and animation preview. The toolkit should provide approachable camera/actor clip controls over that capability, while the director owns cross-room flow and state.

Preview must distinguish reversible visual changes from stateful operations. Scrubbing a camera should be safe; scrubbing past a reward, save, spawn, or encounter-start command must not repeatedly execute it. Add preview-only simulation, explicit event firing rules, and deterministic reset before enabling arbitrary timeline scrubbing.

Include authoring for nested sequences, branches, skip/cancel rules, actor possession, restoring gameplay cameras, and testing a sequence from a chosen room. A future custom action registry should allow extra action types without modifying the core enum; use stable type IDs and schema migrations when that API is introduced.

## Visual workflows

**2D adventure:** TileMapLayer room painting, atlas/spritesheet presets, animation/facing, foreground sorting, collision/navigation, transitions, interactable palettes, and optional height/jump rules.

**Real-time low-poly 3D:** model import/material profiles, texture/model budget hints, configurable vertex jitter, optional affine-looking interpolation, fog, palette/dither options, fixed/follow cameras, and camera-zone transitions that preserve movement intent.

**Pre-rendered 3D:** background plate plus matched camera, walkable collision proxy, foreground occlusion masks or depth proxy, per-camera actor lighting, and a shot-switching workflow. This is essential for the requested classic Resident Evil presentation and is not implemented in the first gallery demo.

Profiles should permit crisp sprites without 3D jitter, a clean low-poly look without dithering, or stronger PS1 artifacts. None of these effects should be compulsory.

## Customization principles

- Ship useful defaults as editable scenes/resources, including a small original asset pack eventually.
- Separate behavior from art, input, dialogue presentation, and camera rendering.
- Make puzzle rules, boss phases, and actions composable; avoid one fixed puzzle or boss template.
- Expose named signals and documented runtime contracts for custom scripts.
- Add resource schema migrations before sharing authored projects broadly.
- Validate broken room links, targets, loops, missing assets, and unsupported preview actions in the editor.
- Package runtime dependencies explicitly; avoid a monolithic director accumulating inventory, combat, audio, and save responsibilities.


