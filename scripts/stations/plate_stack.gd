@tool
class_name PlateStack
extends Station
## Endless stack of clean plates. Empty hands take a plate; an empty plate can be put back.


func can_interact(player: Player) -> bool:
	var held: Holdable = player.held_item
	return (held is Plate and (held as Plate).is_empty()) or player.can_hold_more()


func interact(player: Player) -> void:
	var held: Holdable = player.held_item
	if held is Plate and (held as Plate).is_empty():
		player.release_item().queue_free()
	else:
		player.hold(Plate.new())
