class_name RecipeDatabase
extends RefCounted
## Lookup from recipe id to its `RecipeData` definition.
##
## Mirrors `ItemDatabase`: explicit preloads so a renamed file fails loudly.
## Add new recipes here as well as in `data/recipes/`.

const RECIPES: Dictionary = {
	&"recipe.sporebread": preload("res://data/recipes/sporebread.tres"),
	&"recipe.health_potion": preload("res://data/recipes/health_potion.tres"),
	&"recipe.greater_health_potion": preload("res://data/recipes/greater_health_potion.tres"),
	&"recipe.stamina_potion": preload("res://data/recipes/stamina_potion.tres"),
	&"recipe.greater_stamina_potion": preload("res://data/recipes/greater_stamina_potion.tres"),
	&"recipe.hearth_silk_thread": preload("res://data/recipes/hearth_silk_thread.tres"),
	&"recipe.memory_honey": preload("res://data/recipes/memory_honey.tres"),
	&"recipe.axe": preload("res://data/recipes/axe.tres"),
	&"recipe.pickaxe": preload("res://data/recipes/pickaxe.tres"),
	&"recipe.iron_sword": preload("res://data/recipes/iron_sword.tres"),
	&"recipe.iron_dagger": preload("res://data/recipes/iron_dagger.tres"),
	&"recipe.memory_lantern": preload("res://data/recipes/memory_lantern.tres"),
	&"recipe.rootwick_lantern": preload("res://data/recipes/rootwick_lantern.tres"),
	&"recipe.silk_candle": preload("res://data/recipes/silk_candle.tres"),
	&"recipe.spindle_cloak": preload("res://data/recipes/spindle_cloak.tres"),
	&"recipe.crownwax_plate": preload("res://data/recipes/crownwax_plate.tres"),
	&"recipe.hollowglass_spear": preload("res://data/recipes/hollowglass_spear.tres"),
	&"recipe.iron_spear": preload("res://data/recipes/iron_spear.tres"),
	&"recipe.stonebreaker_hammer": preload("res://data/recipes/stonebreaker_hammer.tres"),
	&"recipe.iron_plate_armor": preload("res://data/recipes/iron_plate_armor.tres"),
	&"recipe.mossweave_outfit": preload("res://data/recipes/mossweave_outfit.tres"),
	&"recipe.marrow_silk_armor": preload("res://data/recipes/marrow_silk_armor.tres"),
	&"recipe.mycelium_armor": preload("res://data/recipes/mycelium_armor.tres"),
	&"recipe.bone_daggers": preload("res://data/recipes/bone_daggers.tres"),
	&"recipe.boneguard_armor": preload("res://data/recipes/boneguard_armor.tres"),
	&"recipe.marrow_awl": preload("res://data/recipes/marrow_awl.tres"),
	&"recipe.spore_sickle": preload("res://data/recipes/spore_sickle.tres"),
	&"recipe.myceliad_trowel": preload("res://data/recipes/myceliad_trowel.tres"),
	&"recipe.bone_bow": preload("res://data/recipes/bone_bow.tres"),
	&"recipe.bone_saw": preload("res://data/recipes/bone_saw.tres"),
}


static func get_recipe(id: StringName) -> RecipeData:
	return RECIPES.get(id) as RecipeData


static func all() -> Array[RecipeData]:
	var out: Array[RecipeData] = []
	for recipe in RECIPES.values():
		out.append(recipe as RecipeData)
	return out
