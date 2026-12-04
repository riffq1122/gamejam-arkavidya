extends Node2D
## Root of game.tscn: starts the shift (or the tutorial) once every child (board, HUD, stations) is ready.

const TUTORIAL_SCENE: PackedScene = preload("res://scenes/ui/tutorial.tscn")
const NEW_RECIPES_SCENE: PackedScene = preload("res://scenes/ui/new_recipes_card.tscn")


func _ready() -> void:
	get_viewport().canvas_transform = Transform2D.IDENTITY # in case a screen shake was cut off by a reload
	AudioManager.play_music(&"kitchen")
	if GameState.tutorial_pending:
		GameState.start_tutorial()
		var tutorial: Tutorial = TUTORIAL_SCENE.instantiate()
		tutorial.game = self
		$HUD.add_child(tutorial)
		Juice.banner(self, "Tutorial")
		return
	GameState.start_shift()
	Juice.banner(self, GameState.current_day().display_name + " - Mulai!")
	var new_dishes: Array[DishData] = NewRecipesCard.new_dishes(GameState.day_index)
	if not new_dishes.is_empty():
		var card: NewRecipesCard = NEW_RECIPES_SCENE.instantiate()
		$HUD.add_child(card)
		card.open(new_dishes) # pauses the shift (and the banner) until it is closed
