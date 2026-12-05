@tool
class_name Counter
extends Station
## Plain counter top: put down / pick up an item or a plate.
## With a plate involved, food moves onto the plate instead:
##   plate in hand + food here  -> food goes onto the plate in hand
##   food in hand  + plate here -> food goes onto the plate here


func can_interact(player: Player) -> bool:
	var held: Holdable = player.held_item
	if item == null:
		return held != null
	if _can_scoop(player) or (item is Plate and Plate.accepts(held)):
		return true
	return player.can_hold_more()


func interact(player: Player) -> void:
	var held: Holdable = player.held_item
	if item == null:
		place_item(player.release_item())
	elif _can_scoop(player):
		_scoop(player)
	elif item is Plate and Plate.accepts(held):
		(item as Plate).add_item(player.release_item() as Item)
	else:
		player.hold(take_item())
