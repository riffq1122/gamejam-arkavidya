@tool
class_name OrderBoardStation
extends Station
## Interactable trigger in front of the wall OrderBoard: facing it shows "E" and pressing interact
## opens OrderBoardPopup with the active orders and the ingredients needed to make each one.

@export var hit_size: Vector2 = Vector2(432.0, 36.0):
	set(value):
		hit_size = value
		_refresh()

## Optional path to the OrderBoard visual node on the wall so it highlights when targeted.
@export var board_path: NodePath
## Path to the OrderBoardPopup node in HUD.
@export var popup_path: NodePath

var _board: Control = null
var _popup: OrderBoardPopup = null


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		if not board_path.is_empty():
			_board = get_node_or_null(board_path) as Control
		if not popup_path.is_empty():
			_popup = get_node_or_null(popup_path) as OrderBoardPopup


func can_interact(_player: Player) -> bool:
	return _popup != null


func interact(player: Player) -> void:
	if _popup != null:
		_popup.open(player)


func set_highlighted(highlighted: bool) -> void:
	super.set_highlighted(highlighted)
	if _board != null:
		_board.modulate = HIGHLIGHT_COLOR if highlighted else Color.WHITE


func _refresh() -> void:
	super._refresh()
	if not is_node_ready():
		return
	_drawn_size = hit_size
	(collision.shape as RectangleShape2D).size = hit_size
	label.position = Vector2(-label.size.x / 2.0, -label.size.y - 8.0)
	key_hint.position = Vector2(-key_hint.size.x / 2.0, -hit_size.y / 2.0 - key_hint.size.y - 12.0)
