# Inventory and Items

## Current implementation

- Runtime inventory: `res://features/inventory/inventory_component.gd`.
- Equipment: `res://features/inventory/equipment_component.gd`.
- Item definitions: `res://data/items/*.tres`, registered through `ItemDatabase` in `res://core/utils/item_database.gd`.
- The HUD/inventory interface is under `res://features/ui/`; the player opens it with **I**. Items can stack, be equipped, or used according to their definition and inventory rules.
- Pickups, chests, shops, and crafting interact with the existing inventory. Player inventory and equipment are saved.
- Health and stamina potions are distinct item/effect types in the project. Inspect their current definitions and effect handling before changing them.

## Safe extension rules

Reuse existing item IDs and data definitions. Check stacking, capacity, acquisition sources, and save behavior before adding an item. Do not make a second inventory, invent a new stat API, or consume crafting materials before a craft succeeds. World pickups should leave the scene when successfully collected and remain when inventory rules reject the item.
