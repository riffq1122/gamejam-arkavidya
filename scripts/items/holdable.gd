class_name Holdable
extends Node2D
## Anything the player can carry and set down on a station: an Item (ingredient) or a Plate.


## Re-parents this node (to a station, the player or a plate) and puts it at local_position there.
func move_to(new_parent: Node, local_position: Vector2) -> void:
	if get_parent() != null:
		get_parent().remove_child(self)
	new_parent.add_child(self)
	position = local_position
