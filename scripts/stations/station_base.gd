@tool
class_name Station
extends StaticBody2D
## Base for every kitchen station: placeholder sprite, solid collision box,
## an optional item lying on top, and the interaction API the player calls.
## Subclasses (Counter, IngredientSource, Trash, ...) override can_interact() and interact().

const HIGHLIGHT_COLOR: Color = Color(1.35, 1.35, 1.2)
## Closest the name tag may come to the screen edge (design pixels).
const LABEL_MARGIN: float = 8.0
const SHADOW_SHADER: Shader = preload("res://shaders/furniture_shadow.gdshader")

## Station art. Drawn at art_scale (or Art.SCALE when art_scale <= 0); the collision box always
## matches the drawn size, so swapping in final art of any size needs no code change.
@export var texture: Texture2D:
	set(value):
		texture = value
		_refresh()

## Custom scale for high-res illustrated station art (0 = use Art.SCALE).
@export var art_scale: float = 0.0:
	set(value):
		art_scale = value
		_refresh()

## Draws a soft grounded drop shadow beneath the station so furniture has depth on the floor.
@export var cast_shadow: bool = true:
	set(value):
		cast_shadow = value
		_update_shadow()

@export var shadow_offset: Vector2 = Vector2(10.0, 14.0):
	set(value):
		shadow_offset = value
		_update_shadow()

## Blur softness of the furniture drop shadow in pixels.
@export_range(0.0, 48.0, 1.0) var shadow_blur: float = 18.0:
	set(value):
		shadow_blur = value
		_update_shadow()

## Overall opacity multiplier of the furniture drop shadow.
@export_range(0.0, 1.0, 0.05) var shadow_opacity: float = 1.0:
	set(value):
		shadow_opacity = value
		_update_shadow()

## Station name, shown as a tag only while the player faces the station (always in the editor).
## Leave empty for no tag.
@export var label_text: String = "":
	set(value):
		label_text = value
		_refresh()

## The item or plate lying on this station, or null.
var item: Holdable = null

var _drawn_size: Vector2 = Vector2(48, 48)
var _shadow: Node2D = null
var _cast_shadow: ColorRect = null
var _contact_shadow: ColorRect = null

@onready var sprite: Sprite2D = $Sprite
@onready var collision: CollisionShape2D = $Collision
@onready var label: Label = $Label
## Small "E" badge above the station, shown while the player can use it.
@onready var key_hint: Label = $KeyHint


func _ready() -> void:
	_setup_shadow()
	_refresh()


func _setup_shadow() -> void:
	if _shadow != null:
		return
	_shadow = Node2D.new()
	_shadow.name = &"DropShadow"
	_shadow.z_index = -1
	_shadow.visible = cast_shadow
	add_child(_shadow)
	move_child(_shadow, 0)

	_cast_shadow = _make_shadow_layer(&"CastShadow")
	_shadow.add_child(_cast_shadow)
	_contact_shadow = _make_shadow_layer(&"ContactShadow")
	_shadow.add_child(_contact_shadow)


func _make_shadow_layer(layer_name: StringName) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.name = layer_name
	rect.color = Color.WHITE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADOW_SHADER
	rect.material = mat
	return rect


func _update_shadow() -> void:
	if _shadow == null:
		return
	var show_shadow: bool = cast_shadow and texture != null and shadow_opacity > 0.0
	_shadow.visible = show_shadow
	if not show_shadow:
		return

	var base_tex: Texture2D = texture
	var region_uv: Vector4 = Vector4(0.0, 0.0, 1.0, 1.0)
	if texture is AtlasTexture:
		var atlas_tex: AtlasTexture = texture as AtlasTexture
		if atlas_tex.atlas != null:
			base_tex = atlas_tex.atlas
			var atlas_size: Vector2 = base_tex.get_size()
			if atlas_size.x > 0.0 and atlas_size.y > 0.0:
				var r: Rect2 = atlas_tex.region
				region_uv = Vector4(
					r.position.x / atlas_size.x,
					r.position.y / atlas_size.y,
					r.end.x / atlas_size.x,
					r.end.y / atlas_size.y
				)

	# 1. Wide soft directional cast shadow.
	_apply_shadow_layer(
		_cast_shadow,
		base_tex,
		region_uv,
		shadow_offset,
		maxf(shadow_blur, 0.0),
		Color(0.02, 0.02, 0.06, 0.28 * shadow_opacity)
	)

	# 2. Tighter grounded contact shadow right beneath the furniture base.
	var contact_offset: Vector2 = Vector2(shadow_offset.x * 0.25, maxf(shadow_offset.y * 0.35, 4.0))
	_apply_shadow_layer(
		_contact_shadow,
		base_tex,
		region_uv,
		contact_offset,
		maxf(shadow_blur * 0.45, 3.0),
		Color(0.01, 0.01, 0.03, 0.24 * shadow_opacity)
	)


func _apply_shadow_layer(
	rect: ColorRect,
	base_tex: Texture2D,
	region_uv: Vector4,
	offset: Vector2,
	blur_px: float,
	col: Color
) -> void:
	if rect == null:
		return
	var pad: float = ceilf(blur_px * 1.75) + 4.0
	rect.position = -_drawn_size * 0.5 - Vector2(pad, pad) + offset
	rect.size = _drawn_size + Vector2(pad * 2.0, pad * 2.0)
	var mat: ShaderMaterial = rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter(&"source_tex", base_tex)
		mat.set_shader_parameter(&"region_uv", region_uv)
		mat.set_shader_parameter(&"furniture_size", _drawn_size)
		mat.set_shader_parameter(&"pad_px", pad)
		mat.set_shader_parameter(&"blur_radius", blur_px)
		mat.set_shader_parameter(&"shadow_color", col)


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
	var s: float = art_scale if art_scale > 0.0 else Art.SCALE
	sprite.scale = Vector2.ONE * s
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if art_scale > 0.0 else CanvasItem.			TEXTURE_FILTER_PARENT_NODE
	_drawn_size = Vector2(48, 48)
	if texture != null:
		_drawn_size = texture.get_size() * s
	(collision.shape as RectangleShape2D).size = _drawn_size
	_update_shadow()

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
