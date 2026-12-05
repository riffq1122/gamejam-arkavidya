@tool
class_name PourStation
extends CookingStation
## Minuman: E with empty hands opens a picker, the chosen drink then pours by itself with a meter
## [ Kurang | Pas | Tumpah ]. Lift it out with E (or scoop it onto a held plate) like goreng/rebus.

const PICKER_PATH: String = "res://scenes/ui/ingredient_picker.tscn"

## Drinks available here, in picker order.
@export var drinks: Array[IngredientData] = []

var _picker: IngredientPicker = null
var _player: Player = null


## Name tag lists what can be taken here.
func _label_detail() -> String:
	var names: PackedStringArray = []
	for entry: IngredientData in drinks:
		if entry != null:
			names.append(entry.display_name)
	return ", ".join(names)


func can_interact(player: Player) -> bool:
	if item != null:
		return player.can_hold_more() or _can_scoop(player)
	return player.can_hold_more() and not drinks.is_empty() and _picker == null


func interact(player: Player) -> void:
	if item != null:
		if _can_scoop(player):
			_scoop(player)
		else:
			player.hold(take_item())
		return
	_player = player
	player.input_locked = true
	_picker = (load(PICKER_PATH) as PackedScene).instantiate()
	add_child(_picker)
	_picker.open(drinks, Vector2(0.0, -_drawn_size.y / 2.0 - 8.0))
	_picker.chosen.connect(_on_chosen)
	_picker.cancelled.connect(_close_picker)


func _on_chosen(drink: IngredientData) -> void:
	_close_picker()
	_place_food(Item.create(drink))
	AudioManager.play_sfx(&"pour")
	_update_cooking()
	meter.visible = true


func _close_picker() -> void:
	_picker.queue_free()
	_picker = null
	_player.input_locked = false
