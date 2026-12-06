extends Node2D
## Root of game.tscn: starts the run (or the tutorial) once every child (board, HUD, stations) is ready,
## and shows the day transition between the days of the endless run.

const TUTORIAL_SCENE: PackedScene = preload("res://scenes/ui/tutorial.tscn")
const NEW_RECIPES_SCENE: PackedScene = preload("res://scenes/ui/new_recipes_card.tscn")
const DAY_TRANSITION_SCENE: PackedScene = preload("res://scenes/ui/day_transition.tscn")
## Test keys (editor / debug builds only): F9 = a Pawang Harimau ticket, F10 = a Kode Biru ticket.
const DEBUG_CUSTOMERS: Dictionary = {
	KEY_F9: "res://data/customers/pejabat.tres",
	KEY_F10: "res://data/customers/food_vlogger.tres",
}


func _ready() -> void:
	get_viewport().canvas_transform = Transform2D.IDENTITY # in case a screen shake was cut off by a reload
	_update_music()
	OrderManager.order_added.connect(_update_music.unbind(1))
	OrderManager.order_removed.connect(_update_music.unbind(1))
	if GameState.tutorial_pending:
		GameState.start_tutorial()
		var tutorial: Tutorial = TUTORIAL_SCENE.instantiate()
		tutorial.game = self
		$HUD.add_child(tutorial)
		Juice.banner(self, "Tutorial")
		return
	GameState.start_shift()
	GameState.day_started.connect(_on_day_started)
	Juice.banner(self, GameState.current_day().display_name + " - Mulai!")
	_show_new_recipes()


## The clock ran out: the day transition (paused summary of the day that ended, then the next day's name).
func _on_day_started() -> void:
	var transition: DayTransition = DAY_TRANSITION_SCENE.instantiate()
	$HUD.add_child(transition)
	transition.finished.connect(_on_transition_finished)
	transition.open()


func _on_transition_finished() -> void:
	if not _show_new_recipes():
		# Deferred: unpausing now would let the E that closed the screen reach a station.
		get_tree().set_deferred(&"paused", false)


## The "new recipes" card when today's menu has dishes the day before did not; it pauses until closed.
## Returns false when there is nothing new.
func _show_new_recipes() -> bool:
	var new_dishes: Array[DishData] = NewRecipesCard.new_dishes(GameState.day_index)
	if new_dishes.is_empty():
		return false
	var card: NewRecipesCard = NEW_RECIPES_SCENE.instantiate()
	$HUD.add_child(card)
	card.open(new_dishes)
	return true


## "rusuh" while a special customer's (pejabat / food vlogger) ticket is on the board, "flute2" otherwise.
func _update_music() -> void:
	var special: bool = OrderManager.orders.any(func(order: Order) -> bool: return not order.customer.hide_badge)
	AudioManager.play_music(&"rusuh" if special else &"flute2")


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or not DEBUG_CUSTOMERS.has(key.keycode) or not OS.is_debug_build():
		return
	if OrderManager.running and OrderManager.orders.size() < Balance.MAX_ORDERS:
		OrderManager.spawn_order(load(DEBUG_CUSTOMERS[key.keycode]))
	get_viewport().set_input_as_handled()
