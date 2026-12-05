@tool
class_name Counter
extends Station
## Plain counter top: put down / pick up an item or a plate.
## With a plate involved, food moves onto the plate instead:
##   plate in hand + food here  -> food goes onto the plate in hand
##   food in hand  + plate here -> food goes onto the plate here


func can_interact(player: Player) -> bool:
	var held: Holdable = player.held_item
	if held == null:
		return item != null
	if item == null:
		return true
	return _can_scoop(player) or (item is Plate and Plate.accepts(held))


func interact(player: Player) -> void:
	var held: Holdable = player.held_item
	if held == null:
		player.hold(take_item())
	elif item == null:
		place_item(player.release_item())
	elif _can_scoop(player):
		_scoop(player)
	elif item is Plate and Plate.accepts(held):
		(item as Plate).add_item(player.release_item() as Item)
