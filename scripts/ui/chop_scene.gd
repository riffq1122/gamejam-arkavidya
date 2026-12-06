class_name ChopScene
extends StationMinigame
## Full-screen cutting overlay (potong), opened like the recipe book but the kitchen keeps running behind it.
## Rules and result are the same as the ALTERNATE pop-up (StationMinigame); only the look is bigger:
## a cutting board, the ingredient, a knife that swings on every cut, and a cut line per press.

## How long "Rapi!" / "Berantakan..." stays up before the overlay closes.
const RESULT_TIME: float = 0.8
const KEY_ON: Color = Color(1.0, 0.85, 0.35)
const KEY_OFF: Color = Color(1.0, 1.0, 1.0, 0.3)
const LINE_COLOR: Color = Color(0.3, 0.17, 0.08, 0.9)
const LINE_WIDTH: float = 6.0
## How far the knife drops into the food on a cut.
const KNIFE_DROP: float = 110.0
## Food this many times taller than wide (wortel, timun) is laid down on the board.
const LIE_DOWN_RATIO: float = 1.5

var _knife_rest_y: float = 0.0

@onready var food: TextureRect = %Food
@onready var cuts: Control = %Cuts
@onready var knife: Control = %Knife
@onready var key_a: Label = %KeyA
@onready var key_d: Label = %KeyD
@onready var result_label: Label = %Result
@onready var warning_label: Label = %Warning


func _ready() -> void:
	_knife_rest_y = knife.position.y


## Full-screen, so unlike the pop-up it must not shrink itself to its minimum size.
func setup(new_mode: Mode) -> void:
	mode = new_mode
	title_label.text = TEXTS[mode][0]
	visible = false


## Icons have empty transparent space around the food: it is cropped off so the food itself fills the space
## on the board (and the cut lines land on it). Long food lies down, so the cuts go across it.
func show_item(item: Item) -> void:
	food.texture = item.data.icon
	var image: Image = item.data.icon.get_image()
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	var used: Rect2i = image.get_used_rect()
	if used.size == Vector2i.ZERO:
		return
	image = image.get_region(used)
	if image.get_height() > image.get_width() * LIE_DOWN_RATIO:
		image.rotate_90(CLOCKWISE)
	food.texture = ImageTexture.create_from_image(image)


func start() -> void:
	super.start()
	result_label.visible = false
	_update_keys()


func _process(delta: float) -> void:
	super._process(delta)
	if active:
		warning_label.visible = _stove_warning()


func _cut(action: StringName) -> void:
	var mistake: bool = action == _last_action
	super._cut(action)
	# One line per cut, spread evenly across the drawn picture (not the whole box, since the
	# picture keeps its aspect ratio); a wrong-order cut is crooked and red.
	var picture: Rect2 = _picture_rect()
	var x: float = picture.position.x + picture.size.x * float(cuts.get_child_count() + 1) / float(Balance.CHOP_CUTS + 1)
	var line: ColorRect = ColorRect.new()
	line.color = MISTAKE_COLOR if mistake else LINE_COLOR
	line.size = Vector2(LINE_WIDTH, picture.size.y * 0.9)
	line.position = Vector2(x - LINE_WIDTH / 2.0, picture.position.y + picture.size.y * 0.05)
	line.pivot_offset = line.size / 2.0
	if mistake:
		line.rotation = deg_to_rad(randf_range(-20.0, 20.0))
		_wobble(food)
	cuts.add_child(line)
	_swing_knife(food.position.x + x)
	_update_keys()


func _complete() -> void:
	active = false
	var quality: Item.PrepQuality = _quality()
	var neat: bool = quality == Item.PrepQuality.PERFECT
	result_label.text = "Rapi!" if neat else "Berantakan..."
	result_label.modulate = KEY_ON if neat else MISTAKE_COLOR
	result_label.visible = true
	await get_tree().create_timer(RESULT_TIME).timeout
	finished.emit(quality)


func _swing_knife(target_x: float) -> void:
	knife.position.x = target_x - knife.size.x / 2.0
	var tween: Tween = create_tween()
	tween.tween_property(knife, "position:y", _knife_rest_y + KNIFE_DROP, 0.05)
	tween.tween_property(knife, "position:y", _knife_rest_y, 0.1)


## Where the (cropped) picture is drawn inside the Food box.
func _picture_rect() -> Rect2:
	if food.texture == null:
		return Rect2(Vector2.ZERO, food.size)
	var tex_size: Vector2 = food.texture.get_size()
	var fit: float = minf(food.size.x / tex_size.x, food.size.y / tex_size.y)
	return Rect2((food.size - tex_size * fit) / 2.0, tex_size * fit)


func _wobble(node: Control) -> void:
	var start_x: float = node.position.x
	var tween: Tween = create_tween()
	tween.tween_property(node, "position:x", start_x + 14.0, 0.04)
	tween.tween_property(node, "position:x", start_x - 10.0, 0.06)
	tween.tween_property(node, "position:x", start_x, 0.05)


## Lights up the key to press next (both before the first cut).
func _update_keys() -> void:
	key_a.modulate = KEY_OFF if _last_action == &"move_left" else KEY_ON
	key_d.modulate = KEY_OFF if _last_action == &"move_right" else KEY_ON


func _stove_warning() -> bool:
	for station: Node in get_tree().get_nodes_in_group(&"cooking_stations"):
		if (station as CookingStation).is_warning():
			return true
	return false
