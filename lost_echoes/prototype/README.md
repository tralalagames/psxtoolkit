# Lost Echoes — The Remembering Court

A playable visual prototype built with PSX Toolkit in Godot. A blue-cloaked swordswoman discovers memories that can change the present. This first room reconstructs the reference's elevated view, broad temple steps, dark doorway, broken columns and framing foliage with actual 3D geometry.

The camera now faces straight north toward the entrance, with an elevated three-quarter pitch. Screen up leads directly to the temple. Movement can still travel diagonally, but the heroine's artwork and sword aim use four cardinal facings; ties keep the previous axis to avoid flickering.

## Play

Open the parent `psx-toolkit/project.godot` and press **F5**. Or open `courtyard.tscn` and press **F6**. The earlier `lost_echoes/start_room.tscn` and its resources are preserved. The former F5 scene was `res://games/crawl/content/vestibule.tscn`.

The PSX Toolkit workspace can open `res://lost_echoes/prototype/game.tres`. Player, controls, inventory, items and save settings use the existing toolkit resources. The generated courtyard nodes are editable in Godot's 3D view.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Move | WASD / arrows | Left stick / D-pad |
| Dash (hold with direction) | Shift | Hold left stick button |
| Sword / nearby interaction | J / left mouse | X / Square |
| Interact explicitly | E / Enter | X / Square near an object |
| Jump | Space | A / Cross |
| Equipped item | L | B / Circle |
| Equipped ability | I | Y / Triangle |
| Cycle abilities | U / O | LB / RB |
| Inventory | Tab | Back / Select |
| Pause | Escape | Start |
| Hide/show HUD for comparison | F2 | — |

The bindings live in `content/controls.tres`; the HUD hints currently use the default bindings.

Sword attacks are grounded and stationary: four frames per direction play wind-up, strike, follow-through and recovery over 0.44 seconds. Movement, turning and jumping stay locked until recovery ends. Damage lands on the strike frame, once per swing. Change `Player/Combat → Swing Seconds` to tune the pace. Pausing freezes the animation; opening inventory cancels an unfinished swing safely.

Dash has three animated states in all four directions:

- **Start:** a planted 0.18-second wind-up. Hold a direction and Shift / left stick button to begin. Releasing early cancels it.
- **Dash:** a continuous four-frame sprint loop using the configured run speed (8.8 by default). It lasts while both inputs are held. Travel direction and facing are locked at wind-up; sideways and reverse input cannot steer the committed run.
- **Stop:** release the run button or all movement input to brake over 0.28 seconds, feet braced in the skid poses. Facing and momentum retain the committed direction until stopping. Finish the skid before choosing a new heading.

The **Player → Dash** inspector group exposes start/stop durations, loop frame timing, speed multiplier and all three textures. Base speed remains **PlayerManager → Run Speed**. Sword attacks are blocked throughout wind-up, running and skid-stop; rejected presses do not queue an attack. Press attack again after stopping. Jumping transfers the current dash momentum into the jump; inventory/save menus and death cancel the dash. Pause freezes it. Walls stop it without repeatedly winding up into the obstruction. Dash state is transient and is cleared on save-load.

Jump works from standing, walking or running with four animated phases in all four directions:

- **Start:** a 0.12-second anticipation and push-off.
- **Up:** a four-frame loop while vertical speed is positive.
- **Down:** begins at the apex (or when hitting a ceiling), then holds the landing-ready pose during longer falls.
- **Land:** begins on actual ground contact and recovers over 0.16 seconds.

Press **Space / A / Cross** once per jump. Standing jumps go straight up; moving jumps carry their takeoff speed and heading through the air. Running jumps retain the committed run direction and 8.8 speed. Landing brakes the remaining horizontal momentum, then restores normal control. Attacks and nearby interactions cannot interrupt the sequence; holding Jump does not cause automatic repeated jumps. Walking off a ledge also selects the falling animation. Pause and inventory freeze the current phase and resume it after closing. Death and save-load clear transient jump state. The shadow tracks the ground below the heroine.

Tune height and gravity through **PlayerManager**. The **Player → Jump** inspector group exposes anticipation/landing durations, ascent/descent frame timings and all four replaceable sprite sheets. `scripts/jump.gd` owns the state machine; `scripts/hero.gd` retains collision and input handling.

## Try the little story

1. Approach the pale echo beside the broken pillar on the left and interact. It grants and equips **Echo Sight** through the shared inventory.
2. Stand near the steps and use the equipped ability. A promise in the past removes the seal from the present doorway.
3. Walk up the stairs into the sanctuary to finish this short prototype.
4. On the right, use the sword on the thorn growths. The crystal on its stone pedestal opens the existing three-slot save/load menu.

Saving preserves room/position, current and maximum life, inventory, equipment, the acquired ability, opened doorway and cleared thorns. The prototype has a separate save namespace from the other primers. Automated checks use isolated test storage.

## How the style is made

- **426 × 240** rendering, nearest filtering and integer window scaling.
- **Light anti-aliasing:** 2× MSAA softens 3D geometry edges. Adjust it in Project Settings → Rendering → Anti Aliasing → Quality → MSAA 3D. Texture filtering stays nearest and the rendering resolution stays 426 × 240.
- **Real 3D:** individual paving stones, ashlar walls, stairs, columns, trunks, branches and collision. The fixed orthographic camera is an authored `Camera3D`, not a pre-rendered background.
- **2D heroine:** 64 × 64 sprite cells, four facings with four walk frames and four sword-attack frames per facing, camera-facing `Sprite3D`. Direction is selected relative to the camera. The translucent memory reuses the heroine's sprite.
- **Dash animation:** three additional 4 × 4 sheets, one each for start, looping sprint and skid-stop, using the same cell size and north/east/south/west row order.
- **Jump animation:** four more 4 × 4 sheets for start, ascent, descent and landing, with actual 3D physics supplying the elevation.
- **Low-resolution materials:** 32px stone variations and 128px wall, earth, bark and foliage textures. Leaves use alpha-clipped planes around low-poly trunks.
- **Lighting:** one warm shadow-casting sun and cool ambient fill. Move `CourtyardCamera` to alter the shot; edit `LateMorningSun` for lighting.
- **Movement:** visible stair geometry sits over a continuous collision ramp so the controller doesn't snag on individual steps.

The reference is an illustration, so this is a close playable interpretation of its materials, not a pixel-identical image. The composition has been revised for cardinal movement. The sprite set includes four directional walking and attack cycles; hurt and eight-direction animation art are not included. Sword animations have a procedural slash accent and destructible thorns rather than an enemy/boss encounter. There is one room and one unlockable ability.

## Customize and build further

`player_settings.tres` controls health, movement, jump height and starting inventory through **PlayerManager**. `items/wayfarer_sword.tres` contains the melee stats; `items/echo_sight.tres` uses the replaceable `echo_ability.gd` action. The gun-focused default action-primer item form does not author this custom melee behavior: use **Inspect resource** for its stats.

`scripts/hero.gd` replaces the primer movement/camera behavior while keeping its health, equipment, inventory and save adapters. `scripts/camera.gd` keeps the authored shot. `scripts/sword.gd`, `scripts/echo_ability.gd` and `scripts/room.gd` separate sword hits, equipped ability behavior and the room's story state.

Generated source art is preserved in `art/source/`. Runtime assets are in `art/`. The built-in image generation tool produced the heroine, material atlas and foliage atlas; exact prompts are recorded in `art/prompts.txt`. Game-resolution conversion uses Godot's image pipeline.

The matching attack sheet was also made with the built-in image generation tool using the original heroine as its reference. Its prompt is in `art/attack-prompt.txt`, source in `art/source/hero-attack.png`, and runtime atlas in `art/hero-attack.png`. `tools/prepare_attack.gd` converts only that atlas without rebuilding the room. Assign another sheet through `Player → Attack Texture`; it uses rows north/east/south/west and columns wind-up/strike/follow-through/recovery.

The three dash sheets were made with the same built-in image tool and heroine reference. Prompts are in `art/dash-prompts.txt`, full-size sources in `art/source/hero-dash-{start,loop,stop}.png`, and game-resolution sheets in `art/hero-dash-{start,loop,stop}.png`. `tools/prepare_dash.gd` converts just these sheets. `scripts/dash.gd` owns the three animation states and braking speed; the player retains collision and gravity handling.

North-facing wind-up and sprint poses use the centered rear-view correction in `art/source/hero-dash-north-correction.png` (built-in image tool; prompt in `art/dash-north-correction-prompt.txt`). The art preparation step registers its feet and replaces only the north row, preserving all other facing pixels and the stop sheet.

Jump sheets use the same built-in image tool and original heroine reference. Exact prompts are in `art/jump-prompts.txt`; source sheets are `art/source/hero-jump-{start,up,down,land}.png`, with 256 × 256 runtime counterparts in `art/`. Run `tools/prepare_jump.gd` to convert only these assets without rebuilding the courtyard. Runtime captures include `captures/jump-{start,up,down,land}.png` and 3× versions.

**Do not rerun the scene builder after hand-editing without saving a copy:** `tools/build.gd` deterministically replaces this prototype's scene, resources and item definitions. It never modifies the earlier Lost Echoes starter. To rebuild from source art, run the build command with `-- --art`, let Godot import the PNGs, then run it without `--art`.

```powershell
& $godot --headless --path . --script res://lost_echoes/prototype/tools/build.gd -- --art
& $godot --headless --path . --editor --import --quit
& $godot --headless --path . --script res://lost_echoes/prototype/tools/build.gd
```

Run the gameplay checks from the project root with `tools/check.gd` as a SceneTree script; `tools/capture.gd` takes actual rendered gameplay, inventory and save-menu screenshots. The supplied `tools/verify.ps1` isolates the Godot user profile, checks the process exit code and fails on script errors. Captures include native resolution and exact 3× nearest-neighbor versions.
