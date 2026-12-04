@tool
class_name Station
extends StaticBody2D
## Base for every kitchen station: placeholder sprite, solid collision box,
## an optional item lying on top, and the interaction API the player calls.
## Subclasses (Counter, IngredientSource, Trash, ...) override can_interact() and interact().

const HIGHLIGHT_COLOR: Color = Color(1.35, 1.35, 1.2)
## Closest the name tag may come to the screen edge (design pixels).
const LABEL_MARGIN: float = 8.0

## Station art. Drawn at Art.SCALE; the collision box always matches the drawn size,
## so swapping in final art of any size needs no code change.
@export var texture: Texture2D:
	set(value):
		texture = value
		_refresh()

## Station name, shown as a tag only while the player faces the station (always in the editor).
## Leave empty for no tag.
@export var label_text: String = "":
	set(value):
		label_text = value
		_refresh()

## The item or plate lying on this station, or null.
var item: Holdable = null

var _drawn_size: Vector2 = Vector2(48, 48)

@onready var sprite: Sprite2D = $Sprite
@onready var collision: CollisionShape2D = $Collision
@onready var label: Label = $Label
## Small "E" badge above the station, shown while the player can use it.
@onready var key_hint: Label = $KeyHint


func _ready() -> void:
	_refresh()


## True when pressing interact here would do something for this player (drives the highlight).
func can_interact(_player: Player) -> bool:
	return false


## Called when the player presses interact while facing this station.
func interact(_player: Player) -> void:
	pass


func set_highlighted(highlighted: bool) -> void:
	sprite.modulate = HIGHLIGHT_COLOR if highlighted else Color.WHITE
	key_hint.visible = highlighted


## Shows the name tag while this is the station in front of the player.
func set_targeted(targeted: bool) -> void:
	label.visible = targeted and label.text != ""
	if label.visible:
		# Keep wide tags (e.g. the fridge's contents) inside the screen.
		var screen_width: float = get_viewport_rect().size.x
		var left: float = clampf(global_position.x - label.size.x / 2.0, LABEL_MARGIN,
				screen_width - LABEL_MARGIN - label.size.x)
		label.position.x = left - global_position.x


## Second line of the name tag (e.g. what a crate holds). Subclasses override it.
func _label_detail() -> String:
	return ""


func place_item(new_item: Holdable) -> void:
	item = new_item
	# Rest the item on the top quarter of the station (the counter top).
	new_item.move_to(self, Vector2(0.0, -_drawn_size.y * 0.25))
	AudioManager.play_sfx(&"place")


## Removes the item from this station's slot and returns it (still in the tree until moved).
func take_item() -> Holdable:
	var taken: Holdable = item
	item = null
	return taken


## True when the food here may be taken now. Stations still working on it override this.
func _food_is_ready() -> bool:
	return item is Item


## Shared plate rule: a player carrying a plate can scoop ready food from this station onto it.
func _can_scoop(player: Player) -> bool:
	return player.held_item is Plate and _food_is_ready() and Plate.accepts(item)


func _scoop(player: Player) -> void:
	(player.held_item as Plate).add_item(take_item() as Item)


func _refresh() -> void:
	# Setters also run while the scene is loading, before child nodes exist.
	if not is_node_ready():
		return

	sprite.texture = texture
	sprite.scale = Vector2.ONE * Art.SCALE
	_drawn_size = Vector2(48, 48)
	if texture != null:
		_drawn_size = texture.get_size() * Art.SCALE
	(collision.shape as RectangleShape2D).size = _drawn_size

	var detail: String = _label_detail()
	label.text = label_text if detail == "" or label_text == "" else label_text + "
" + detail
	# Keep the tag up if the player is facing this station while its text changes.
	label.visible = (Engine.is_editor_hint() or label.visible) and label.text != ""
	label.reset_size()
	# Tag sits on the bottom of the station, inside its art, so it never leaves the room.
	label.position = Vector2(-label.size.x / 2.0, _drawn_size.y / 2.0 - label.size.y - 4.0)
	if label.visible and not Engine.is_editor_hint():
		set_targeted(true)
	# "E" badge centred just above the station's top edge.
	key_hint.position = Vector2(-key_hint.size.x / 2.0, -_drawn_size.y / 2.0 - key_hint.size.y - 6.0)
