class_name DishData
extends Resource
## One dish (Soup, Ramen, ...). Each one is a .tres file in res://data/dishes/.
## Matching uses ingredient id + state only; quality (doneness, prep) only changes the rating later.

@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
## The original "back to basics" recipe.
@export var base_recipe: Array[RecipeIngredient] = []
## A soup cooked whole in the Rebus pot: every ingredient goes in, then a plate takes it all (Panduan.md 6.2.4).
@export var cooked_in_pot: bool = false
## Colour the pot water turns into while this soup cooks (placeholder until there is soup art).
@export var soup_color: Color = Color(0.9, 0.65, 0.3)


## True if the plate holds exactly the base recipe (same ingredients and states, nothing extra).
func matches(items: Array[Item]) -> bool:
	return recipe_counts() == count_items(items)


## The base recipe as a multiset, like count_items().
func recipe_counts() -> Dictionary:
	var wanted: Dictionary = {}
	for entry: RecipeIngredient in base_recipe:
		add_count(wanted, entry.ingredient.id, entry.state)
	return wanted


## A drink-only "dish" (Es Teh, ...): every recipe line is a drink.
func is_drink() -> bool:
	return not base_recipe.is_empty() and base_recipe.all(
			func(entry: RecipeIngredient) -> bool: return entry.ingredient.is_drink)


## The plate's food as a multiset {"id:STATE": count}, so the order of the items doesn't matter.
static func count_items(items: Array[Item]) -> Dictionary:
	var served: Dictionary = {}
	for food: Item in items:
		add_count(served, food.data.id, food.state)
	return served


## Counts one (ingredient, state) pair in a multiset dictionary.
static func add_count(counts: Dictionary, ingredient_id: StringName, state: Item.State) -> void:
	var key: String = "%s:%s" % [ingredient_id, Item.State.keys()[state]]
	counts[key] = counts.get(key, 0) + 1
