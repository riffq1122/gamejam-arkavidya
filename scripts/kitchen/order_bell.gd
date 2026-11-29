extends Node2D
## Interactive service bell on the counter below CashierWindow.

signal bell_rung

@onready var interaction_area: Area2D = $InteractionArea
@onready var bell_visual: Node2D = $BellVisual


func ring_bell() -> void:
	bell_rung.emit()
	if bell_visual:
		var tween := create_tween()
		tween.tween_property(bell_visual, "scale", Vector2(1.16, 0.86), 0.05)
		tween.tween_property(bell_visual, "scale", Vector2.ONE, 0.1)
