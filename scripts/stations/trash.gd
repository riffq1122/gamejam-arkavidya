@tool
class_name Trash
extends Station
## Throws away the held food. A held plate is emptied but kept.


func can_interact(player: Player) -> bool:
	var held: Holdable = player.held_item
	if held is Plate:
		return not (held as Plate).is_empty()
	return held != null


func interact(player: Player) -> void:
	AudioManager.play_sfx(&"trash")
	if player.held_item is Plate:
		(player.held_item as Plate).clear()
	else:
		player.release_item().queue_free()
