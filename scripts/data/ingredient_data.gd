class_name IngredientData
extends Resource
## One raw ingredient (ayam, nasi, ...). Each one is a .tres file in res://data/ingredients/.

## Unique id used by recipes, e.g. &"wortel".
@export var id: StringName
## Name shown to the player.
@export var display_name: String
## Placeholder icon; replace the file to swap in final art.
@export var icon: Texture2D
## Optional icon shown once the ingredient is CHOPPED.
@export var chopped_icon: Texture2D
## Optional icons for the other states. Empty = the raw icon with a colour tint.
@export var fried_icon: Texture2D
@export var boiled_icon: Texture2D
@export var mashed_icon: Texture2D
## Optional icon when burnt. Empty = the state's icon darkened.
@export var burnt_icon: Texture2D
## States this ingredient can be turned into (RAW is always allowed).
## A station refuses an ingredient whose target state is not in this list.
@export var allowed_states: Array[Item.State] = []
## A drink poured at the Minuman station. Its meter zones read [ Kurang | Pas | Tumpah ].
@export var is_drink: bool = false

@export_group("Cooking (goreng/rebus/tuang)")
## Seconds on the stove until it reaches the "Matang" zone ("Pas" for a drink). Rebus multiplies this by Balance.
@export var cook_time_done: float = 6.0
## Seconds on the stove until it reaches the "Gosong" zone ("Tumpah" for a drink).
@export var cook_time_burnt: float = 14.0
