class_name ModifierData
extends Resource
## One boss request for a dish (Panduan.md 7.1), e.g. Soup: wortel jadi timun.
## Each one is a .tres file in res://data/modifiers/. The "boss version" of an order is
## the dish's base recipe with this change applied.

enum Type {
	SUBSTITUTE, ## swap from_ingredient for to_ingredient (the state stays the same)
	ADD, ## add to_ingredient in add_state
	DONENESS, ## from_ingredient must be cooked to required_doneness (e.g. gosong)
}
enum Weirdness { NORMAL, WEIRD, CHAOS }

## Ticket text colour per weirdness, so the player sees how strange the request is.
const WEIRDNESS_COLORS: Dictionary = {
	Weirdness.NORMAL: Color(0.45, 0.4, 0.05),
	Weirdness.WEIRD: Color(0.85, 0.4, 0.05),
	Weirdness.CHAOS: Color(0.8, 0.1, 0.35),
}
const DONENESS_WORDS: Dictionary = {
	Item.Doneness.UNDERCOOKED: "setengah matang",
	Item.Doneness.COOKED: "matang",
	Item.Doneness.PERFECT: "pas",
	Item.Doneness.BURNT: "gosong",
}

@export var id: StringName
@export var dish: DishData
@export var type: Type = Type.SUBSTITUTE
## The ingredient being replaced (SUBSTITUTE) or that needs a special doneness (DONENESS).
@export var from_ingredient: IngredientData
## The ingredient that goes in instead (SUBSTITUTE) or is added (ADD).
@export var to_ingredient: IngredientData
## State of the added ingredient (ADD only).
@export var add_state: Item.State = Item.State.RAW
## DONENESS only.
@export var required_doneness: Item.Doneness = Item.Doneness.BURNT
@export var weirdness: Weirdness = Weirdness.NORMAL
## Finished-dish picture of the boss version, shown on the plate. Empty = the dish's own icon.
@export var icon: Texture2D
## What the boss says in the speech bubble.
@export_multiline var boss_line: String


## True if the plate holds exactly the boss version of the dish.
func matches(items: Array[Item]) -> bool:
	if DishData.count_items(items) != recipe_counts():
		return false
	if type == Type.DONENESS:
		for food: Item in items:
			if food.data.id == from_ingredient.id and food.doneness != required_doneness:
				return false
	return true


## Short text for the ticket, e.g. "Wortel jadi Timun".
func describe() -> String:
	match type:
		Type.SUBSTITUTE:
			return "%s jadi %s" % [from_ingredient.display_name, to_ingredient.display_name]
		Type.ADD:
			return "+ %s" % to_ingredient.display_name
		_:
			return "%s %s" % [from_ingredient.display_name, DONENESS_WORDS.get(required_doneness, "")]


## Base recipe with this request applied, as a multiset like DishData.count_items().
func recipe_counts() -> Dictionary:
	var counts: Dictionary = {}
	var replaced: bool = false
	for entry: RecipeIngredient in dish.base_recipe:
		var ingredient_id: StringName = entry.ingredient.id
		if type == Type.SUBSTITUTE and not replaced and ingredient_id == from_ingredient.id:
			ingredient_id = to_ingredient.id
			replaced = true
		DishData.add_count(counts, ingredient_id, entry.state)
	if type == Type.ADD:
		DishData.add_count(counts, to_ingredient.id, add_state)
	return counts
