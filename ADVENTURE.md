# 2D action-adventure primer

The 0.5 primer is an original, editable action-adventure foundation inspired by the requested control vocabulary. It runs at 426 x 240 widescreen and uses placeholder pixel art; it is not a recreation of Alundra's characters, rooms, or full gameplay systems.

## Play or generate

Press F5 and choose **Play 2D action-adventure primer**, or run `examples/adventure/courtyard.tscn` with F6. To start your own, choose **PSX Toolkit → Create 2D action-adventure primer**. The editor creates a new folder, opens the courtyard, and never overwrites an existing primer. It does not change your project's main scene; set the generated courtyard as your main scene when ready.

Each generated folder contains three rooms, `player.tscn`, `sentinel.tscn`, `warden.tscn`, `controls.tres`, `inventory_layout.tres`, `save_profile.tres`, item resources and a victory sequence. Runtime and editor scripts remain in `addons/psx_toolkit`; copy that addon with the generated scenes when moving to another project. Scenes instantiate the player/enemy prefabs, so changing the prefab updates every room that uses it.

## Controls

| Action | Keyboard | Xbox / PlayStation position |
| --- | --- | --- |
| Walk | WASD; arrows also work | D-pad or left stick |
| Run | Double-tap a direction | Double-tap D-pad/stick direction |
| Jump | K or Space | A / Cross |
| Primary | J | X / Square |
| Tackle while running | J, K, Space or L | X, A or B / Square, Cross or Circle |
| Use equipped consumable | L | B / Circle |
| Use selected ability | I | Y / Triangle |
| Previous/next ability | U / O | LB / RB or L1 / R1 |
| Inventory | Tab | View / Select |

Primary throws a carried object first; otherwise, while running it tackles. At rest it activates the nearest usable object in front of the player, or attacks if there is none. A normal attack starts immediately. Keep holding primary to build charge, then release for a stronger strike when the charge meter is full. A pickup/interaction does not begin an attack charge. While running, the jump/item buttons tackle instead of jumping/consuming. The ability button remains independent of tackle. Toggle `Tackle On Any Action` on the player to change that routing policy.

The runtime uses logical `adv_*` actions. **PSX Toolkit → Edit primer controls** opens the active room's `InputSource.profile`, or the latest generated primer's `controls.tres`. Expand a named binding and change **Key**, **Alternate Key**, **Button**, **Axis**, or **Axis Direction**. To swap B and Y, set **Use equipped consumable → Button = Y**, and **Use selected ability / bow → Button = B**, then save the resource. The profile validates missing actions and conflicting inputs. It is applied when the player enters a room; restart a playtest after editing. Duplicate the resource and assign it to `player.tscn → InputSource → Profile` for a separate scheme. Action IDs should remain stable.

Godot uses standardized positional gamepad mappings; the default west/south/east/north buttons correspond to X/A/B/Y on Xbox-style controllers. See the official [JoyButton constants](https://docs.godotengine.org/en/stable/classes/class_%40globalscope.html#enum-globalscope-joybutton). Tests inject keyboard, D-pad and stick events; hardware controller testing is still useful for feel and device-specific behavior.

## Inventory and equipment

Every item is a `PSXItem` resource with a stable ID, name, description, icon, category, equipment subtype and optional behavior resource. Categories are **Key Item**, **Consumable**, **Currency** and **Equipment**. Equipment subtypes are **Weapon**, **Armor** and **Ability**. IDs identify stacks; do not rename an ID after shipping save data without a migration.

| Slot | Accepted definition | Behavior |
| --- | --- | --- |
| Weapon | Equipment / Weapon + `PSXAdventureWeapon` | Normal/charged damage, reach and charge duration |
| Armor | Equipment / Armor + `PSXAdventureArmor` | Damage reduction, minimum one damage per hit |
| Item | Consumable + `PSXAdventureItemAction` | B/L use; default herb heals and spends one item only if useful |
| Ability | Equipment / Ability + `PSXAdventureItemAction` | Y/I use; selected ability cycles independently of the item slot |

The Bow is an ability with an arrow cost. Moon Spark is an ability with no consumable cost and a longer cooldown. `PSXAdventureProjectileAction` exposes damage, speed, tint, cost item ID, cost quantity and cooldown. Cycling away and back does not reset a running cooldown. Ammo is a consumable without a quick-use behavior, so it cannot occupy the Item slot. Currency is countable/spendable and cannot be equipped. Exhausted consumables remain selected so future pickups refill their quick slot.

Open the visual inventory, select an icon and press Enter/A (or click) to equip it. This never consumes a potion; its gameplay action does. Category filters, equipped indicators, descriptions and stats come from the definitions. See [INVENTORY.md](INVENTORY.md) to design this screen. Disable **Inventory → Show Inventory** to omit the menu for games that do not need one.

`PSXAdventureInventory` is the adapter for `count`, `grant`, `consume`, `award`, `equip`, `equipped`, `abilities` and `cycle_ability`. Replace/subclass it to use a different inventory service. The default adapter uses persistent PSX state: `inventory`, `item_catalog`, `equipment_slots`, `ability_order` and award IDs. They survive rooms in memory and are serialized by the save-point system; see [SAVES.md](SAVES.md). Story rewards and cutscene Give Item clips feed the same catalog/counts. Currency spending refuses insufficient balances. Starter items are granted once per `Starter Grant Key`.

## Walkthrough

1. **Courtyard:** practice walking, double-tap running, tackling and jumping over the low fence. Inspect the signs. Lift/throw the pot; fight the moss sentinel; collect herbs. The inventory also includes a Heavy Sword so equipment changes can be tested immediately.
2. **Moonwell:** pull the lever, leave a pot on the plate, and open the key chest. To throw onto the plate, face right with the player's feet roughly 72 pixels to its left (launch offset plus throw distance). Pot landing can be corrected by picking it up again. The gate requires all three conditions and latches open. Jump the pit or walk around it.
3. **Sanctuary:** avoid the Warden's marked charge and strike during its recovery. At half health its second phase adds faster charges and a ring of sparks; jumping avoids low projectiles. Defeating it unlocks the exit and starts the victory dialogue. Returning to the courtyard preserves inventory, equipment and story flags.

On defeat, the player fades back to the current room's entry checkpoint with restored health. Enemy damage already dealt remains until the room is reloaded. Room transitions preserve health and loadout; pots are dropped before leaving and room-local geometry is recreated and saved puzzle-object positions are restored. Interact with the Memory Shrine near each room entrance to save; F5 → Adventure saves → Load saved game resumes a disk save.

## Replace systems

Open `player.tscn`. Its root exports explicit node references to **InputSource**, **Movement**, **Combat**, **Interaction**, **Equipment**, **Inventory** and **Health**. Each has an Enabled flag. For custom logic, extend the appropriate component class, replace that node/script, and retain the reference. `setup(actor)`, `tick(delta, frame)` and `cancel_action()` form the common lifecycle. The controller routes intent; components implement it. Custom input providers extend `PSXAdventureInput.sample(delta)` and return the same movement/action dictionary.

Movement exports speed, jump impulse/gravity, double-tap timing on InputSource, tackle speed/duration/damage/cooldown and feature toggles. Jumping uses a separate height and a ground shadow; it does not move the floor coordinate upward. Physics layer 1 is solid walls, 2 actors, 3 low obstacles, and 4 carryable bodies. Jump height temporarily bypasses layer 3; layer 1 always blocks. This starter supports flat floors and low obstacles, not stacked height levels or climbable platforms.

Combat exposes ordinary/charged attacks and calls targets' `receive_hit(amount, source, kind)`; walls block melee. One swing/throw/tackle damages a given target once. Health owns invulnerability and death signals. Graphics sit below `Visual`, so sprites, animation and sounds can be replaced without changing hit rules. The supplied art has basic visual effects rather than a full directional animation set.

Interactables implement `can_interact(actor)`, `interact(actor)` and a `prompt` property, and join `adv_interactable`. Signs, levers, chests and carryables demonstrate the contract. Plates query `puzzle_weight()` on `adv_weight` members. Gates combine required flags and an optional inventory item; configure `Latch Open` and a unique solved-state key. Use unique state/award keys for copied puzzles. Other puzzle rules can replace these components or listen to their signals.

Enemies separate body, health and brain. `warden.tscn → Brain → Phases` is an ordered array of `PSXAdventureBossPhase` resources: edit health thresholds (descending), windup, dash, recovery, speed, contact damage and projectile pattern size/speed. Disable `Vulnerable Only In Recovery` for a different fight. Extend/replace `PSXAdventureEnemyBrain` for different attack patterns. Boss defeat writes its configured flag; the room routes that into a normal PSX cutscene resource.

## Checks and limits

`tests/adventure_check.gd` checks input mapping/remapping, movement/combat/interaction priorities, inventory costs and slot rules, component replacement, respawn, puzzle progression and boss/cutscene integration. `tests/inventory_check.gd` checks the visual menu and filters/paging. `tests/run_editor_checks.ps1` checks generation, Inspector access, designer drag/undo/save/assignment and existing timeline authoring. `tests/capture_adventure.gd` captures real rendered workshop, room, jump, inventory and boss frames.

Item durability/instances, shops, storage limits, multi-cell packing, full animation/navigation and additional boss patterns are not implemented in this primer. Counts/definitions, action resources, layout resources and component boundaries are intended to support those extensions. Generation scripts overwrite the bundled examples only when explicitly run with their test rebuild option.


