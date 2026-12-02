# Inventory Designer

Open **PSX Toolkit → Game → Design inventory** or click a `PSXInventoryLayout` resource. The **Inventory** tab in the main workspace designs the same screen used at runtime. The default canvas is **426 x 240**, with integer-scaled game rendering.

## Design a layout

1. Choose **Categorized**, **Single grid**, or **Equipment + bag**, then **New layout**. Open an existing `.tres` to edit it instead. New layouts remain unsaved until Save.
2. Select a section in the list or canvas. Drag it to place it; Snap controls the pixel grid. Arrow keys nudge one pixel; Shift nudges eight. Escape cancels an active drag.
3. Set its **Section type**, inventory filter, number of visible slots, columns, slot pixel size and gap. For non-grid panels, set width/height. Positions and sizes are expressed in game pixels, independent of editor zoom.
4. Add, duplicate or remove sections. Moves, field edits, structure changes and assignment support Godot undo/redo. Overlap is allowed for layered designs; later sections draw above earlier ones. Save reports any section extending beyond the canvas.
5. Adjust colors in the panel. **Theme / advanced** opens the layout Inspector for a background image and optional `StyleBoxTexture`/`StyleBoxFlat` panel or slot art. **Section advanced / art** provides portrait textures and equipment-slot lists. After direct Inspector changes, click Refresh to update the preview.
6. Save the layout. Select the player's **Inventory** component in the Scene tree, then **Assign to selected Inventory** and save the player scene. The generated primer already points every room's shared player prefab at its `inventory_layout.tres`; editing that resource updates all those rooms.

The designer uses sample data and never equips, grants or consumes gameplay items. Zoom affects only the editor display. Canvas size remains configurable for other games; changing it does not automatically move existing sections or change project display settings. The toolkit's display preset applies the project resolution separately.

## Section types

| Section | Configuration |
| --- | --- |
| Grid | All items, consumables/key items, consumables, keys, currency, weapons, armor, abilities, or combined gear; slot count/columns/cell pixels/gap |
| Details | Selected icon, display name, description, and available attack/defense/healing stats |
| Equipment | A grid of named slots; default weapon, armor, item, ability. The small letters identify those slots |
| Counter | Item ID and count, useful for currency, ammo or keys |
| Portrait | Optional texture in a movable/resizable panel |

Slot count is the number of **visible slots per page**, not a gameplay storage limit. Overflow gets previous/next page buttons, so owned items cannot disappear when a designer reduces the grid. The runtime handles keyboard/gamepad focus and mouse selection. Equipping a consumable selects it without spending it. The ability slot remains independent of the quick-item slot.

The example uses a full-screen categorized layout: weapon/armor grid, item grid, ability grid, selected-item panel, currency counter and equipped slots. Icons and textures are replaceable. This version positions inventory **sections** by dragging in the editor; it does not implement runtime drag-and-drop item sorting, rotated multi-cell packing, weight/capacity rules or item disposal.

## Optional and replaceable

The visual layer is not an autoload and is not required by other toolkit features. In the adventure primer, turn off **Inventory → Show Inventory** to omit it. A custom game can instantiate `PSXInventoryView` only when needed.

`PSXInventoryView` accepts a layout and a provider exposing `catalog()`, `count(id)` and `equipped(slot)`. It emits `equip_requested(item, slot)` and `selection_changed(item)`; the host decides what those mean. The adventure wrapper connects equip requests to `PSXAdventureInventory`, pauses gameplay while the screen is open, and restores the previous input lock on close. This separates UI geometry from storage, combat and equipment rules.

Counts, catalog and loadout persist across rooms and can be written to disk through the adventure save-point system; see [SAVES.md](SAVES.md). Layout resources save UI design, while save slots store gameplay progress separately.

For a rendered authoring screenshot, run `tests/run_editor_checks.ps1 -Capture`. It uses an isolated fixture and saves `.godot/editor-check-project/inventory-designer.png`. Running the script without `-Capture` performs the editor regression checks.

