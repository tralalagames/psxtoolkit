# Build a game with PSX Toolkit

## First start

Version 0.14 uses illustrated genre cards followed by configuration and review steps. Main actions remain labelled; compact toolbar actions show their names on hover. The workspace's top-right expand icon hides/restores Godot's side docks. See [EDITOR.md](EDITOR.md) for the new navigation and visual editors.

Enable PSX Toolkit in **Project Settings → Plugins**. Its main workspace appears beside Godot's 2D, 3D, Script and Game views. The wizard opens when no game definition is selected; reopen it with **New game**.

Choose a title, genre and unused project folder. Relevant options include platformer stomp/melee/projectile attacks, the two horror combat cameras and RPG battle presentations. Inventory can be omitted where supported. The default creates a cleared base room with playable terrain, player, cameras, save support and PlayerManager. Check **Include the playable example adventure** for the complete primer instead. Existing example content remains in the content folder as reusable templates; cleared worlds do not expose the other demo stages.

Creation sets the project's main scene and 426×240 viewport. Press **F5** to run the game or **F6** for the open room. **Open game** selects an existing generated `game.tres` for authoring; it does not replace the project's F5 scene. Opening a generated room also selects its game context.

## PlayerManager

Click **PlayerManager** in the room tree, or use **Select PlayerManager** on the **Player** page, and expand **Player Settings** in the Inspector. Every generated room refers to the same `player_settings.tres`.

- Action games expose maximum/starting health and walk/run speed. Jumping games also expose jump height and gravity; 2D values use pixels, 3D values use metres. Jump impulse is calculated from height and gravity.
- Adventure exposes jump/run/tackle and melee toggles. Side-scrollers expose stomp/melee/shooting. Horror and third-person action expose inventory capacity.
- RPGs expose party character resources and optional starting HP/MP arrays in party order. Character resources define maximum HP/MP and level growth.
- Shoot 'em Up exposes lives and focus speed, with horizontal/vertical orientation selected in setup. Beat 'em Up exposes movement and jump height; its combat profile holds combos, grabs and specials. Dungeon Crawler adds mana, stamina and first-person camera settings.
- Tactical RPG exposes party and starting resources; its profile assigns jobs and grid rules. Rail shooters expose health and reticle speed; the wizard selects cover or flight. Rhythm exposes life, note speed and a timing-calibration offset, with a dedicated **Beat chart** page for song authoring.
- Starting Items and Starting Quantities are matching arrays. The item designer updates both together. Items/equipment are granted using the existing inventory system.

Save the scene/project or click **Save toolkit changes** to persist player settings. Starting health and starting items apply to a fresh game session. Loading a save preserves saved health, inventory, equipment and progress. Changes to starting defaults do not refill an existing save. The inventory continues to use its normal automatic starting equipment rules; equipment can also be changed in-game.

## Create items

Open **Items → New item**. Give the item a unique stable ID, display name and description, then select its type. Use **Choose icon** for an imported Texture2D asset; the preview shows what inventories can display. Icons are optional.

| Type | Designer fields and behavior |
| --- | --- |
| Key item | Inventory identity/icon; reference its ID in puzzle or door requirements. |
| Currency | Counted inventory item; reference its ID in costs and shops. |
| Weapon | Attack damage plus the selected game's melee/projectile, cooldown, charge or firearm settings. RPG weapons expose gear bonuses. |
| Armor | Defense; RPG armor also exposes magic/speed bonuses. |
| Consumable | Restore health and amount, or increase maximum health. RPGs instead support party-aware health restoration, mana restoration and revival. |
| Ability | An equipped projectile ability in adventure and side-scroller games, or a mana-cost spell in Dungeon Crawler. Other/custom abilities remain authored as resources. |

Horror and third-person action also expose maximum quantity per stack. **Save item** creates a resource in the game's `items` folder. Select an existing entry to edit it; IDs remain stable so saves and references continue to resolve. **Add / update starting inventory** sets its starting quantity. **Place pickup in room** creates a collision-backed pickup near the player; position it in Godot's native 2D/3D editor and save the scene. Placement supports undo/redo, collection persists through existing progress flags, and a full limited inventory leaves the pickup available.

**Inspect resource** opens all advanced properties, including behavior scripts. The simple form preserves advanced settings on supported behaviors, such as projectile spread, colors and costs. Items with a custom behavior should be edited through the Inspector; the form refuses to silently replace that behavior. Changing an item's type intentionally selects the behavior appropriate to its new type. Custom currencies are available to gameplay logic but do not automatically replace the primer's default currency in its HUD or shops.

Dungeon weapons expose reach and stamina cost; spells expose mana cost, and consumables can restore mana. Shoot 'em Up weapons expose projectile damage/fire interval, while Beat 'em Up weapons expose melee damage/reach. See [SHOOT_EM_UP.md](SHOOT_EM_UP.md), [BEAT_EM_UP.md](BEAT_EM_UP.md) and [DUNGEON_CRAWLER.md](DUNGEON_CRAWLER.md) for sample controls, authoring and save behavior.

## Connected Metroidvania maps

The **Connected map** page shows room footprints in grid cells. Drag a room to move it, or set X/Y/Width/Height. Shared walls display door openings for authored routes. The editor flags overlapping footprints and routes between rooms that do not touch. Move/resize operations support undo/redo; save with **Save map** or **Save toolkit changes**.

During gameplay there is no persistent minimap. **Select/Back** or **M** opens the full-screen room map and pauses player control. **Start** or **Tab** opens inventory. Blue cells are explored rooms, gold marks the player and rose marks save rooms. Exploration reveals whole rooms on entry, with discovery retained by the existing save system. This is not individual-cell fog of war.

**Add room from game template** creates an editable room and, for stage worlds, a node definition. Position its footprint, then author the travel doors, destination spawn markers, routes and unlock requirements. Moving map footprints does not move physical rooms or create doors. The 3D free-roaming stage map remains edited through its native Godot scene.

## Customize systems

The **Game systems** page shows the selected genre's camera/rail, party and world shortcuts. **Controls** and **Save points** have dedicated pages. **Inventory** and **Cutscenes** embed the existing visual designers. Controls remain editable binding resources; gameplay systems remain ordinary nodes, scripts and resources. Replace individual components while preserving the runtime contracts described in the corresponding primer guide.

The current wizard offers the cameras already implemented for each primer; it is not a generic camera-system converter. Existing hand-authored projects are not automatically migrated into generated game definitions. Their scenes/resources still run normally, and their inventory layouts and cutscene resources can be opened directly.
