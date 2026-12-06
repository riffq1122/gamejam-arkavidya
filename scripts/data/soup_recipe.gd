class_name SoupRecipe
extends RefCounted
## One soup the Rebus pot can make (Panduan.md 6.2.4): a pot dish's base recipe or one of its boss versions.
## The pot compares its contents with these to say what is still missing.

var dish: DishData
## True for a boss version (e.g. Soup with timun instead of wortel).
var boss: bool
## {"id:STATE": count}, like DishData.count_items().
var counts: Dictionary
## Ingredient display names by id (String), for the "kurang ..." text.
var _names: Dictionary = {}


func _init(for_dish: DishData, modifier: ModifierData = null) -> void:
	dish = for_dish
	boss = modifier != null
	counts = modifier.recipe_counts() if boss else dish.recipe_counts()
	for entry: RecipeIngredient in dish.base_recipe:
		_names[String(entry.ingredient.id)] = entry.ingredient.display_name
	if boss and modifier.to_ingredient != null:
		_names[String(modifier.to_ingredient.id)] = modifier.to_ingredient.display_name


## Every soup in the game (cookable from Hari 1, even before it is ordered), each base recipe followed by its
## boss versions.
static func all_soups() -> Array[SoupRecipe]:
	var recipes: Array[SoupRecipe] = []
	for dish: DishData in OrderManager.dishes:
		if not dish.cooked_in_pot:
			continue
		recipes.append(SoupRecipe.new(dish))
		for modifier: ModifierData in OrderManager.modifiers:
			# A doneness request uses the base recipe's ingredients, so it adds no new soup.
			if modifier.dish.id == dish.id and modifier.type != ModifierData.Type.DONENESS:
				recipes.append(SoupRecipe.new(dish, modifier))
	return recipes


## True if the pot (a multiset) holds nothing this soup doesn't need.
func fits(pot: Dictionary) -> bool:
	for key: String in pot:
		if pot[key] > counts.get(key, 0):
			return false
	return true


## What this soup still needs, e.g. ["Wortel", "Kol (potong dulu)"].
func missing(pot: Dictionary) -> PackedStringArray:
	var names: PackedStringArray = []
	for key: String in counts:
		for i: int in counts[key] - pot.get(key, 0):
			names.append(_describe(key))
	return names


func title() -> String:
	return dish.display_name + (" (bos)" if boss else "")


## "kol:CHOPPED" -> "Kol (potong dulu)"; boiled ingredients go in raw, so they need no note.
func _describe(key: String) -> String:
	var parts: PackedStringArray = key.split(":")
	var ingredient: String = _names.get(parts[0], parts[0])
	return ingredient + " (potong dulu)" if parts[1] == "CHOPPED" else ingredient
