@tool
class_name IngredientSource
extends Station
## Shelf / crate / fridge that hands out raw ingredients.
## Interact opens a small picker above the station: A/D choose, E takes, W/S closes.
## The player can't move while the picker is open; kitchen timers keep running.

const PICKER_PATH: String = "res://scenes/ui/ingredient_picker.tscn"

## Ingredients available here, in picker order.
@export var ingredients: Array[IngredientData] = []

var _picker: IngredientPicker = null
var _player: Player = null


## Name tag lists what can be taken here.
func _label_detail() -> String:
	var names: PackedStringArray = []
	for entry: IngredientData in ingredients:
		if entry != null:
			names.append(entry.display_name)
	return ", ".join(names)


func can_interact(player: Player) -> bool:
	return player.held_item == null and not ingredients.is_empty() and _picker == null


func interact(player: Player) -> void:
	_player = player
	player.input_locked = true
	_picker = (load(PICKER_PATH) as PackedScene).instantiate()
	add_child(_picker)
	_picker.open(ingredients, Vector2(0.0, -_drawn_size.y / 2.0 - 8.0))
	_picker.chosen.connect(_on_chosen)
	_picker.cancelled.connect(_close_picker)


func _on_chosen(ingredient: IngredientData) -> void:
	var player: Player = _player
	_close_picker()
	player.hold(Item.create(ingredient))


func _close_picker() -> void:
	_picker.queue_free()
	_picker = null
	_player.input_locked = false
	_player = null
