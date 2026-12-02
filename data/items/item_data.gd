class_name ItemData
extends Resource
## Definition of one item type.
##
## A definition describes *what* an item is (name, kind, stats). How many the
## player owns lives in `InventoryComponent`. See AGENTS.md sections 4.5 and 4.6.

enum Kind {
	MISC,
	WEAPON,
	ARMOR,
	CONSUMABLE,
	TOOL,
}

enum EquipSlot {
	NONE,
	MAIN_HAND,
	BODY,
	TOOL,
	RANGED,
}

## Namespaced id, e.g. `item.iron_sword`. Never rename once content exists.
@export var id: StringName = &""
@export var display_name: String = ""
## Optional inventory artwork. Items without an icon still list by name only.
@export var icon: Texture2D = null
@export_multiline var description: String = ""
@export var kind: Kind = Kind.MISC
@export var stack_size: int = 1
@export var value: int = 0
@export var tags: PackedStringArray = []

@export_group("Equipment")
@export var equip_slot: EquipSlot = EquipSlot.NONE
@export var damage: float = 0.0
@export var armor: float = 0.0
## Extra metres of melee reach beyond the base 2.4 m. Spears use this.
@export var attack_reach: float = 0.0
## Multiplier on the stamina cost of one swing. Daggers are cheap, hammers are
## not; 1.0 is the untrained baseline.
@export var stamina_multiplier: float = 1.0

@export_group("Armour role")
## Metres per second added to every ground speed. Light outfits are positive,
## plate is negative. Movement is clamped so no outfit can stop the player.
@export var move_speed_bonus: float = 0.0
## Fraction of spore-bloom damage ignored, 0..1. Mycelium armour uses this.
@export_range(0.0, 1.0) var spore_resist: float = 0.0

@export_group("Ranged")
## Damage one shot deals. Melee `damage` is ignored for a ranged weapon.
@export var ranged_damage: float = 10.0
## Maximum travel distance; the projectile's lifetime is range / speed.
@export var ranged_range: float = 22.0
@export var ranged_cooldown: float = 0.9
@export var projectile_speed: float = 28.0
## Consumed per shot. Empty means the weapon fires without ammunition.
@export var ammo_item: StringName = &"item.arrow"
@export var ammo_amount: int = 1
## `arrow`, `bolt` or `spore`: the projectile's shape and colour.
@export var projectile_kind: StringName = &"arrow"
## Memory Bow: the impact briefly reveals hidden silk/root memories nearby.
@export var memory_shot: bool = false

@export_group("Consumable")
@export var restore_health: float = 0.0
@export var restore_stamina: float = 0.0
@export var restore_mana: float = 0.0
## Repairs torn silk. Silk is a containment cap, not a pool, so this is one of
## the few ways to mend it. See AGENTS.md and the Ledger notes.
@export var restore_silk: float = 0.0
## Adds anchor slots up to `StatsComponent.max_anchoring`. Teeth are the honest
## anchors; this field exists for the odd trinket that pretends to be one.
@export var grant_anchoring: int = 0
## Optional set id. A weapon and outfit with the same non-empty id grant the
## small set bonus in `EquipmentComponent`.
@export var set_id: StringName = &""
## Enchantment scroll: using it applies this enchantment to the matching
## equipped item. See `Enchantments`.
@export var enchant_id: StringName = &""


func is_equipment() -> bool:
	return equip_slot != EquipSlot.NONE


func is_consumable() -> bool:
	return kind == Kind.CONSUMABLE
