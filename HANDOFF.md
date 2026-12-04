# PSX Toolkit / Lost Echoes handoff

Updated December 2, 2026. Start here when continuing on the laptop.

## Template playtest and concept-art follow-up

**Night Signal is ready for the fourth playtest.** Open [the tram depot](examples/stealth_shooter/depot.tscn) and press F6. The **Third-Person Stealth Shooter** wizard card creates a blank room or the full depot example. Open the shutter at the teal relay, recover the signal reel, then extract at the tram. Try crouching behind the luggage for a ghost run, or focus and fire to engage the patrol drones. C/B toggles crouch, RMB/LT focuses, LMB/RT fires and E/X interacts.

**Bellwind Isle.** Open [the isle](examples/roam_platformer/isle.tscn) and press F6. The **Free-Roaming 3D Platformer** wizard card offers a blank meadow or the example. Find two wind bells, return to the mill and keep exploring for the third. The capture net and meadow sprite are optional.

**F5 opens the [Demo Disc](examples/demo_disc/launcher.tscn).** All 21 playable genres use their wizard artwork. The four recent examples lead the selection and Lost Echoes appears as a bonus prototype. Left/Right or the D-pad browses, Enter/A plays, and F1 or holding Start for one second returns to the selected cover.

**Copper Meridian** is playable from [the sortie](examples/vector_shmup/sortie.tscn). Its chase reticle acquires nearby targets, leads moving enemies, and signals when the flagship is shielded.

**Final Broadcast** opens at the [public lift](examples/action_rpg/headquarters/vestibule.tscn) from F5. Explore the three [headquarters rooms](design/glass-ward/headquarters/README.md), meet Keiko’s former partner, and use the shutter winch. The stairs open onto a [two-hostile forecourt fight](examples/action_rpg/headquarters/forecourt.tscn). The marked relay passage continues to the [Glass Ward combat example](examples/action_rpg/relay.tscn), which the Cinematic Action RPG wizard can still generate independently.

Keiko uses the supplied [Tripo mesh, rig and animation source](<design/glass-ward/keiko-tripo/Keiko Tripo.blend>) in both chapters. Preview the [current walk](design/glass-ward/keiko-tripo/walk.gif), [run](design/glass-ward/keiko-tripo/run.gif) and [lobby close-up](design/glass-ward/headquarters/keiko-lobby.png). The previous [Rigify character](<design/glass-ward/Keiko Matsura.blend>) remains available as an earlier study. See the [game brief](design/glass-ward/game-brief.md) for the setting.

**For the full Glass Ward location, revisit the [full-resolution Glass Ward concept art](design/glass-ward/containment-concept.png) and build that shot as an actual playable 3D scene.** Use the low, oblique view across the reflective tile floor, the glowing specimen behind turquoise glass, the amber rail lights, and the jacketed investigator facing a crystalline creature. The current two-room example is the combat playtest. The original image is archived separately from the smaller wizard card.

## Current focus

The project contains the PSX Toolkit editor plugin, shared runtime, genre primers, and the active **Lost Echoes** game prototype. Lost Echoes follows a swordswoman who finds echoes of the past and uses them to change the present. Its visual direction is low-poly 3D scenery with low-resolution textures and four-direction 2D character sprites.

The Lost Echoes entry scene is [lost_echoes/prototype/courtyard.tscn](lost_echoes/prototype/courtyard.tscn), the Remembering Court. The editor workspace still selects this prototype for authoring. The earlier `lost_echoes/start_room.tscn` remains intact. Some older toolkit guides describe F5 opening the workshop; for this snapshot, open `examples/timeline/workshop.tscn` and use F6 to run the workshop instead.

The most recent completed feature is the four-phase jump animation, usable from standing, walking and running. No further gameplay feature has been selected yet; the immediate next step is verifying this snapshot on the laptop.

## Open on the laptop

1. Clone/download the complete repository, including the source and runtime artwork. Open its root `project.godot`; `lost_echoes/prototype` is not a separate Godot project.
2. Use **Godot 4.7.2 standard**, the version tested on the desktop. The project uses GDScript and the Compatibility renderer. Other Godot versions have not been validated for this snapshot.
3. Let the editor finish its first asset import and script scan. Keep the **PSX Toolkit** plugin enabled and the `PSX` autoload installed; both are configured in `project.godot`.
4. Press **F5** for the demo disc and select **Lost Echoes**, or open the courtyard scene and press F6. The PSX Toolkit workspace can open `lost_echoes/prototype/game.tres`.
5. Run the verification commands below using the laptop's Godot executable path.

The viewport is **426 × 240**, displayed at integer scale (1278 × 720 by default). **2× MSAA** softens 3D geometry; textures retain nearest filtering. The elevated orthographic camera faces north toward the entrance. Keep this cardinal composition: the heroine has no diagonal sprite views.

## Controls and behavior to preserve

| Action | Keyboard / mouse | Controller |
| --- | --- | --- |
| Move | WASD / arrows | Left stick / D-pad |
| Dash | Hold Shift with a direction | Hold left-stick button with movement |
| Sword / nearby context interaction | J / left mouse | X / Square |
| Explicit interaction | E / Enter | X / Square near an object |
| Jump | Space | A / Cross |
| Equipped item | L | B / Circle |
| Equipped ability | I | Y / Triangle |
| Cycle abilities | U / O | LB / RB |
| Inventory | Tab | Back / Select |
| Pause | Escape | Start |
| Toggle HUD for screenshots | F2 | — |

Bindings are editable in [controls.tres](lost_echoes/prototype/content/controls.tres). HUD hints currently show the default keyboard bindings rather than deriving text from remaps.

- **Walking:** speed 2.8. Travel can be diagonal, but the displayed facing and sword aim resolve to four cardinal directions.
- **Sword:** four frames per facing, 0.44 seconds total. The character remains stationary throughout wind-up, strike, follow-through and recovery. Damage occurs on the strike frame; movement, turning and jumping cannot interrupt an attack.
- **Dash:** planted Start (0.18 seconds), looping Dash (0.08 seconds/frame), then skid Stop (0.28 seconds). Run speed is **8.8**, already doubled from the earlier version. Direction/facing lock at wind-up and remain committed through the stop. No attacking while starting, running or stopping; rejected held attacks do not queue a swing afterward. The north start/loop artwork was corrected to a centered rear view without diagonal lean.
- **Jump:** Start (0.12 seconds), looping Up (0.05 seconds/frame) while rising, Down (0.06 seconds/frame, then hold the last pose) from the apex, and Land (0.16 seconds) on actual ground contact. Height is 0.75 and gravity is 18.0. Standing jumps rise vertically; walking/running jumps capture horizontal speed and heading, then brake during landing. Running jumps preserve the committed run direction. Holding Jump does not automatically bounce after landing. Sword/context interactions cannot interrupt the jump.
- Jumping into a ceiling switches to Down. Walking off a ledge selects Down. The shadow stays on the ground beneath the airborne character. Pause/inventory freeze and resume the jump; death and save-load clear transient jump state.

## Files to work in

All paths below are relative to the repository root.

| File or folder | Responsibility |
| --- | --- |
| `addons/psx_toolkit/` | Shared plugin, resources, runtime and genre components |
| `lost_echoes/prototype/courtyard.tscn` | Authored 3D room, geometry, camera, player and interactions |
| `lost_echoes/prototype/game.tres` | Selected game definition and entry scene |
| `lost_echoes/prototype/player_settings.tres` | PlayerManager health, speeds, jump height/gravity, starting inventory |
| `lost_echoes/prototype/content/` | Action profile, controls, inventory layout, save profile and transition |
| `lost_echoes/prototype/scripts/hero.gd` | Custom movement/input, sprite selection, collision and ground shadow; extends the toolkit action player |
| `lost_echoes/prototype/scripts/sword.gd` | Stationary sword animation, strike timing and damage |
| `lost_echoes/prototype/scripts/dash.gd` | Dash state machine and braking |
| `lost_echoes/prototype/scripts/jump.gd` | Jump state machine, captured momentum and phase/frame selection |
| `lost_echoes/prototype/scripts/camera.gd` | Fixed courtyard camera behavior |
| `lost_echoes/prototype/scripts/room.gd` | Echo discovery, persistent puzzle progress and room setup |
| `lost_echoes/prototype/scripts/echo_ability.gd` | Replaceable equipped Echo Sight behavior |
| `lost_echoes/prototype/scripts/hud.gd` | Health, interaction/help text, pause and photo display |
| `lost_echoes/prototype/items/` | Sword, healing consumable and Echo Sight definitions |
| `lost_echoes/prototype/tools/` | Art converters, scene generator, gameplay checks and captures |
| `lost_echoes/prototype/captures/` | In-engine previews at native and 3× resolution |

Select **PlayerManager** to tune shared gameplay settings. Select **Player → Dash / Jump** to change animation timings and textures. Sword timing is **Player/Combat → Swing Seconds**. Preserve the shared inventory, equipment, health and save adapters when changing the controller. For the custom melee weapon, use **Inspect resource**; the generic action-primer gun form does not author its melee behavior.

## Artwork and rebuilding

The heroine uses camera-facing `Sprite3D` atlases: **256 × 256**, arranged as 4 × 4 cells of **64 × 64**. Rows are **north, east, south, west**; columns are animation frames. Runtime files include walking, attack, three dash sheets, and four jump sheets.

Keep both `lost_echoes/prototype/art/` and `art/source/` in version control. Full-size source PNGs and exact generation prompts are saved in the project; they do not require the desktop's Codex image cache. The `.gdignore` inside `art/source/` prevents unnecessary Godot imports, but is not a Git ignore rule. Preserve it and the source files. New image generation is not required to run the game.

The source reference for character variants is `art/source/hero.png`. Prompts are in `art/prompts.txt`, `attack-prompt.txt`, `dash-prompts.txt`, `dash-north-correction-prompt.txt`, and `jump-prompts.txt`. `prepare_attack.gd`, `prepare_dash.gd`, and `prepare_jump.gd` convert the respective artwork without rebuilding the room. The dash converter replaces only the north start/loop rows from the correction sheet and registers their feet.

**Do not run `lost_echoes/prototype/tools/build.gd` merely to open or test the project.** It regenerates the courtyard and its resources, replacing manual edits. The checked-in scene/resources and runtime PNGs are sufficient. If intentionally rebuilding, first preserve authored edits and follow the prototype README's art/import/build order.

## Verification

Latest completed desktop gameplay run: **115 passing checks**, ending with `Lost Echoes checks: PASS`. A clean export of the committed project was also imported without the desktop cache and passed all 115 checks during handoff preparation. These are Lost Echoes checks, not a fresh test of every toolkit primer. Rendered captures were also inspected for the new jump poses and HUD.

The gameplay suite covers spawning, movement, directional attacks, dash commitment, all four jump phases/facings, standing/walking/running jumps, held-input protection, ceiling collision, pause/inventory behavior, ground shadow, healing, echo rewards, the doorway puzzle, stair traversal, and save/load persistence.

From the repository root in PowerShell, set the executable to its actual laptop location:

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path . --editor --import --quit
& ./lost_echoes/prototype/tools/verify.ps1 -Godot $godot
```

Optional rendered previews (requires a working display/GPU):

```powershell
& ./lost_echoes/prototype/tools/verify.ps1 -Godot $godot -Capture
```

The verifier's default executable path belongs to the desktop; always supply `-Godot` on a different machine. It isolates APPDATA/LOCALAPPDATA under `.godot/lost-echoes-test-profile`, uses `.godot/lost-echoes-check-saves` for test slots, restores the environment afterward, and writes `.godot/lost-echoes-verify.log`. It fails on script errors, failed assertions, nonzero exit, or a missing final PASS marker. Captures include courtyard/gameplay, attacks, dash phases, jump phases, inventory and save menu.

Avoid using `build_*.gd` scripts as test runners; many regenerate sample content. Broader toolkit regression scripts live in `tests/`; use the appropriate subsystem guides when modifying shared code.

Manual smoke check: walk, attack in four directions, dash and try to redirect/attack, then jump from rest/walking/running. Pause or open inventory in midair and resume. Acquire Echo Sight from the pale echo on the left, use it by the stairs to restore the doorway, cut the thorns on the right, and save/load at the crystal shrine. Reaching the sanctuary completes this short prototype.

## Moving between machines

- Transfer the **whole project**, including the addon, scenes/resources, runtime PNGs, source PNGs, `.gdignore` files, `.uid` files, import sidecars, documentation and tools. Moving only `lost_echoes/` omits required toolkit dependencies.
- `.gitignore` excludes `.godot/`, `*.log` and `tests/artifacts/`. The laptop rebuilds its own import cache; do not copy the desktop's `.godot` cache into the checkout.
- Actual playthrough saves are separate from the repository, under Godot's `user://saves/lost_echoes_courtyard_v1`. Use Godot's **Open User Data Folder** to locate and copy that folder separately if you want the desktop's save slots. A clean laptop starts with fresh progress. Automated test saves are disposable.
- The original screenshot attachment lived outside this project. It is not needed to run the scene; the saved captures and source art document the current interpretation.

Repository: https://github.com/tralalagames/psxtoolkit.git, branch **main**. The remote was empty when this handoff was prepared; the existing desktop project was initialized as the initial repository snapshot, including the toolkit, Lost Echoes, art and this document. Check `git status`, branch and remote before continuing on another machine.

## Toolkit context and remaining scope

**Agreed direction:** completing a full game is the milestone for proving the toolkit's usefulness and readiness; the current prototypes are intermediate evidence. **The proving game is not selected.** It may be Lost Echoes, a rhythm game, or a rail shooter. Do not assume Lost Echoes must become the full validation game or start a different game without discussing scope with the user. Defer splitting the toolkit and Lost Echoes into separate projects/repositories until the toolkit is in a good place and its usefulness has been proven through a complete game. During development, keep reusable authoring/runtime systems in the addon and game-specific content/behaviors in their game folders. Promote features into the toolkit when actual game-building needs demonstrate their reusable shape. Do not start a separation/migration as the next task without discussing it with the user.

The toolkit is intended for minimal-scripting, customizable, room-based games. Existing systems include visual cutscenes across rooms, transitions, item awards during cutscenes, inventory design, item authoring, remappable controls, player settings and multi-slot saves. The main editor workspace uses icon navigation, illustrated genre cards and dedicated authoring pages.

Existing primers cover 2D action-adventure; platformer/run-and-gun/Metroidvania; 3D path-based side-scrolling platformer; 2D/3D turn-based RPG; survival horror; third-person action; FPS; shoot 'em up; beat 'em up; dungeon crawler; 3D tactical RPG; 2D/3D rail shooters; and rhythm. These are customizable foundations, not complete commercial games. See the root genre Markdown guides and [EDITOR.md](EDITOR.md).

Lost Echoes currently has one playable courtyard, one echo ability, destructible thorns and a doorway puzzle. It does not yet have an enemy/boss encounter, hurt animations or eight-direction art. Future rooms, enemies, abilities and story work remain to be selected with the user. Keep the established north-facing composition and movement/combat commitments unless the user requests changes.

Further detail: [Lost Echoes README](lost_echoes/prototype/README.md), [Getting started](GETTING_STARTED.md), [Inventory](INVENTORY.md), [Saves](SAVES.md), and [Timeline](TIMELINE.md).
