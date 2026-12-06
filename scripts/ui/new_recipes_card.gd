class_name NewRecipesCard
extends Control
## "Resep baru!" card at the start of a day: the dishes on today's menu that were not on yesterday's,
## with their recipes. The shift is paused until the player closes it (E / Enter / button).

@onready var rows: VBoxContainer = %Rows
@onready var start_button: Button = %StartButton


func _ready() -> void:
	start_button.pressed.connect(close)


## Fills the card and pauses the game. Call after adding the card to the tree.
func open(dishes: Array[DishData]) -> void:
	for dish: DishData in dishes:
		rows.add_child(RecipeBook.entry(dish))
	get_tree().paused = true
	AudioManager.play_sfx(&"new_recipes")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	# Deferred: unpausing now would let the player read this same E press as "use the station".
	get_tree().set_deferred(&"paused", false)
	queue_free()


## Dishes on day_index's menu that the day before did not have; empty for the first day and for the endless
## days after the last file (they keep its menu).
static func new_dishes(day_index: int) -> Array[DishData]:
	var added: Array[DishData] = []
	if day_index == 0 or day_index >= GameState.days.size():
		return added
	var before: Array[StringName] = []
	for dish: DishData in OrderManager.menu_dishes(GameState.days[day_index - 1]):
		before.append(dish.id)
	for dish: DishData in OrderManager.menu_dishes(GameState.days[day_index]):
		if not before.has(dish.id):
			added.append(dish)
	return added
