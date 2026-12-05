@tool
class_name PlateStack
extends Station
## Endless stack of clean plates. Empty hands take a plate; an empty plate can be put back.


func can_interact(player: Player) -> bool:
	var held: Holdable = player.held_item
	return held == null or (held is Plate and (held as Plate).is_empty())


func interact(player: Player) -> void:
	if player.held_item == null:
		player.hold(Plate.new())
	else:
		player.release_item().queue_free()
