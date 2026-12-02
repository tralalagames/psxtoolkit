# Editor workspace — 0.14

Open **PSX Toolkit** alongside Godot's 2D, 3D, Script and Game workspaces. If upgrading while Godot is open, disable/re-enable the plugin or reopen the editor so its controls rebuild.

## Layout and navigation

The left navigation groups Project, Content and Systems. Irrelevant genre tools stay hidden. The header's expand/restore icon toggles Godot's distraction-free mode, giving the preview and timeline more space. Inspector and native-node editing actions reveal the docks when needed.

The shared visual implementation is `addons/psx_toolkit/editor/ui.gd`: editor-scaled dimensions, graphite panels, mint selection/primary actions, SVG icons, labelled major actions, keyboard-focus outlines and tooltips. The icon family is in `editor/art/icons/`; the illustrated genre atlas is in `editor/art/genre-atlas.png`. The original concept and exact art prompt remain in `design/editor-concepts-v1/`.

## New-game flow

1. **Choose a primer:** 17 illustrated cards, 2D/3D filtering and a contextual feature summary.
2. **Make it yours:** name/folder, relevant camera and battle presentation choices, supported attack modes, inventory and example-content options.
3. **Review & create:** generated systems and destination are shown before creation. The footer stays outside the scrolling content, including at compact dialog sizes.

The generator and all gameplay defaults are unchanged. Creating a game still sets its F5 entry scene and the 426 × 240 display preset. The cards contain original illustrative art, not screenshots of the generated rooms.

## Main pages

| Page | Authoring workflow |
| --- | --- |
| Overview | Continue the starting room, playtest, and jump to content or settings. |
| Rooms | Browse actual scenes in the game's folder, open them, or add a room from its template. Native scene-preview textures are shown when Godot has one; otherwise a cube identifies the scene. |
| Connected map | Move room footprints, edit position/dimensions, inspect or open a room, validate connections and save the world resource. Available for Metroidvania games. |
| Player | Genre-relevant health, movement, combat, camera and party settings; starting-item quantities/removal; a starting-state preview. These are the same settings used by PlayerManager. |
| Controls | Keyboard/controller bindings, a native input-capture dialog, and one-action item/ability button swapping when both actions exist. Advanced opens alternate key, mouse and axis settings in the Inspector. |
| Items | Search existing items, edit an icon and type-specific stats/effects, preview the selected item, save it, place a pickup or add it to starting inventory. |
| Inventory layout | Select layers, drag/nudge sections on the real inventory canvas, edit slot count/size/filter, fit the canvas or zoom, customize art, assign and save layouts. |
| Cutscenes | Visual room strip; camera/actor/dialogue/event/flag/item tools; preview above tracks; a dedicated clip inspector; transition popover; undoable room/clip edits. |
| Game systems | Genre-filtered shortcuts to the actual gameplay resources, cameras and native path tools. Systems remain replaceable resources. |
| Save points | Edit save-profile identity, slot count and currency/menu labels. Select save objects in the open room to edit their chapter and interaction properties. The slot card is explicitly sample data. |
| Beat chart | Song title, tempo, lane count, offset, snap and tap/hold creation; audio-resource waveform preview when available; real audio playback time and drag/undo editing. Available for rhythm games. |

## Saving, undo and previews

**Save toolkit changes** writes the shared player, controls and save-profile resources plus existing assigned map, inventory, sequence and chart resources. Invalid player/save settings report an error instead of saving. **Save item** remains explicit so an unfinished item draft is not silently created. New inventory layouts and sequences use their own Save action to choose a file. Save room scenes separately with Godot's Ctrl+S.

Player forms, remapping, button swaps, map editing, timeline operations and inventory layout edits use the existing EditorUndoRedoManager histories. Removing a cinematic room asks for confirmation; it only removes the segment and its clips, never the room scene.

Cinematic previews render the saved scene and safe visual transforms. Scrubbing never grants items, changes story flags or executes gameplay events. Item-give clips still pause for the runtime presentation and continue afterward. Gameplay transition/reset behavior is unchanged by the editor redesign.

## Verification

`tests/run_workspace_checks.ps1 -Capture` exercises the native plugin, all genre setup choices, compact wizard sizing, items, maps, visual navigation, player/resource changes, remapping, persistence, undo and beat-chart editing. It captures normal and expanded layouts in an isolated editor project. `tests/run_editor_checks.ps1` runs the cinematic/primer authoring regressions against the visual timeline implementation.

The visual subclasses preserve the original editor APIs and page indices; existing plugin resource dispatch continues to open the correct tool. Native Godot UI is used throughout, with no browser or HTML dependency.
