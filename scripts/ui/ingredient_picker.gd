class_name IngredientPicker
extends PanelContainer
## Small pop-up row of icons shown above a station: ingredients (IngredientSource, PourStation) via open(),
## or any list of choices (the Rebus pot's menu) via open_options().

signal chosen(ingredient: IngredientData)
## Index of the choice taken; fires for both kinds of list.
signal picked(index: int)
signal cancelled

const ICON_SIZE: float = 56.0
const DIMMED: Color = Color(1, 1, 1, 0.35)
const SCREEN_MARGIN: float = 8.0
## The pop-up never goes above this y, so the HUD top bar can't cover it.
## shortcut: matches HUD/TopBar height in game.tscn (94 px); update both if the bar changes.
const TOP_LIMIT: float = 94.0 + SCREEN_MARGIN

var _ingredients: Array[IngredientData] = []
var _names: PackedStringArray = []
var _index: int = 0

@onready var icons: HBoxContainer = %Icons
@onready var name_label: Label = %NameLabel


## Fills the picker and centres its bottom edge on bottom_center (local to the parent station).
func open(ingredients: Array[IngredientData], bottom_center: Vector2) -> void:
	_ingredients = ingredients
	var textures: Array[Texture2D] = []
	var names: PackedStringArray = []
	for ingredient: IngredientData in ingredients:
		textures.append(ingredient.icon)
		names.append(ingredient.display_name)
	open_options(textures, names, bottom_center)


## Same pop-up for any list of choices (one icon and one name each); answers with picked(index).
func open_options(textures: Array[Texture2D], names: PackedStringArray, bottom_center: Vector2) -> void:
	_names = names
	for texture: Texture2D in textures:
		var rect: TextureRect = TextureRect.new()
		rect.texture = texture
		rect.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icons.add_child(rect)
	_select(0)

	size = get_combined_minimum_size()
	position = bottom_center - Vector2(size.x / 2.0, size.y)
	# Keep the whole pop-up on screen (sources sit right next to the wall).
	var screen: Rect2 = get_viewport_rect()
	global_position.x = clampf(global_position.x, SCREEN_MARGIN, screen.size.x - size.x - SCREEN_MARGIN)
	global_position.y = maxf(global_position.y, TOP_LIMIT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"move_left"):
		_select(_index - 1)
	elif event.is_action_pressed(&"move_right"):
		_select(_index + 1)
	elif event.is_action_pressed(&"interact"):
		picked.emit(_index)
		if not _ingredients.is_empty():
			chosen.emit(_ingredients[_index])
	elif event.is_action_pressed(&"move_up") or event.is_action_pressed(&"move_down"):
		cancelled.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _select(index: int) -> void:
	_index = wrapi(index, 0, _names.size())
	for i: int in icons.get_child_count():
		(icons.get_child(i) as CanvasItem).modulate = Color.WHITE if i == _index else DIMMED
	name_label.text = "< %s >" % _names[_index]
