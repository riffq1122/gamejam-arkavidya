class_name RecipeIngredient
extends Resource
## One line of a recipe: which ingredient, in which state (e.g. wortel BOILED).

@export var ingredient: IngredientData
@export var state: Item.State = Item.State.RAW
