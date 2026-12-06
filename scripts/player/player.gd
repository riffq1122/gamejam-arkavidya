class_name Player
extends CharacterBody2D
## Player chef: 4-direction movement (no diagonals), idle/run animations,
## and interaction with the station in front of them.
## G drops the held item on the floor; E with empty hands picks the nearest one back up
## (an "E" badge shows over it when E would do that).
## When two direction keys are held, the one pressed LAST wins.

## Walking speed in pixels per second.
@export var speed: float = 600

## 420 awal nya

## Direction the player is looking at; the station in that direction is the interaction target.
var facing: Vector2 = Vector2.DOWN
## Items or plates currently carried (up to MAX_HELD_ITEMS), bottom to top; the top one is used first.
var held_items: Array[Holdable] = []
## The active (top) item or plate in the player's hands, or null when empty.
var held_item: Holdable:
	get:
		return null if held_items.is_empty() else held_items.back()
## While true the player stands still and ignores input (e.g. a picker or minigame is open).
var input_locked: bool = false

## Direction actions currently held, oldest first; the last one is the active direction.
var _held_dirs: Array[StringName] = []
var _target: Station = null
## Floor item that E would pick up now, or null.
var _floor_target: Holdable = null
var _floor_hint: Label
var _carry_label: Label
var _shadow: Node2D
var _was_locked: bool = false
var _feet_size: Vector2
var _probe_size: Vector2
var _hold_position: Vector2
var _step_left: float = 0.0
## Seconds of sliding left (wet floor, Panduan.md 7.7).
var _slide_left: float = 0.0

## Maximum items the chef can carry at once.
const MAX_HELD_ITEMS: int = 2
## Target on-screen height for the chef sprite (works cleanly for high-res illustrated sprites).
const TARGET_CHAR_HEIGHT: float = 195.0
## Vertical spacing between stacked held items above the head.
const HELD_STACK_STEP: float = 42.0
## How far in front of the feet a dropped item lands, and how close one must be to pick it up.
const DROP_DISTANCE: float = 40.0
const PICKUP_RANGE: float = 110.0
## How far above a floor item's centre its "E" badge floats.
const FLOOR_HINT_LIFT: float = 30.0
const KEY_HINT_SCENE: PackedScene = preload("res://scenes/ui/key_hint.tscn")
## Seconds between footstep sounds while walking.
const STEP_INTERVAL: float = 0.28

const DIRECTIONS: Dictionary = {
	&"move_left": Vector2.LEFT,
	&"move_right": Vector2.RIGHT,
	&"move_up": Vector2.UP,
	&"move_down": Vector2.DOWN,
}

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var collision: CollisionShape2D = $Collision
@onready var interact_area: Area2D = $InteractArea
@onready var probe: CollisionShape2D = $InteractArea/Probe


func _ready() -> void:
	# Size everything from the art so a new character sprite needs no code change.
	var tex_size: Vector2 = sprite.sprite_frames.get_frame_texture(&"idle_down", 0).get_size()
	var char_scale: float = TARGET_CHAR_HEIGHT / tex_size.y
	var frame_size: Vector2 = tex_size * char_scale
	sprite.scale = Vector2.ONE * char_scale
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.position = Vector2(0.0, -frame_size.y / 2.0)  # node origin = the player's feet
	# Collide only with a small box at the feet, so the head can overlap things behind.
	_feet_size = Vector2(frame_size.x * 0.48, frame_size.y * 0.17)
	(collision.shape as RectangleShape2D).size = _feet_size
	collision.position = Vector2(0.0, -_feet_size.y / 2.0)
	# Small probe box just past the feet in the facing direction finds the target station.
	_probe_size = Vector2.ONE * 8.0 * Art.SCALE
	(probe.shape as RectangleShape2D).size = _probe_size
	# Held items float above the head (stacked up to MAX_HELD_ITEMS).
	_hold_position = Vector2(0.0, -frame_size.y - 16.0)
	_carry_label = Label.new()
	_carry_label.visible = false
	_carry_label.z_index = 20
	_carry_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_carry_label.add_theme_font_size_override(&"font_size", 16)
	_carry_label.add_theme_constant_override(&"outline_size", 5)
	_carry_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	add_child(_carry_label)
	_floor_hint = KEY_HINT_SCENE.instantiate()
	_floor_hint.top_level = true  # placed in world coordinates over the item, not relative to the player
	add_child(_floor_hint)
	_add_shadow()
	_update_animation(false)


func _physics_process(delta: float) -> void:
	if input_locked:
		_floor_hint.visible = false
		_held_dirs.clear()
		_update_animation(false)
		_was_locked = true
		return
	if _was_locked:
		# The key that closed a pop-up/minigame must not also move the player or interact again.
		# Keys still held after this frame are not "just pressed", so they stay ignored until re-pressed.
		_was_locked = false
		return

	_update_held_dirs()
	var direction: Vector2 = Vector2.ZERO
	if not _held_dirs.is_empty():
		direction = DIRECTIONS[_held_dirs.back()]
		facing = direction

	if _on_puddle():
		_slide_left = Balance.SLIDE_AFTER
	if _slide_left > 0.0:
		_slide_left -= delta
		# Wet floor: the speed follows the keys slowly, so the player glides on and steers late (no falling).
		velocity = velocity.lerp(direction * speed, minf(Balance.SLIDE_GRIP * delta, 1.0))
	else:
		velocity = direction * speed
	move_and_slide()
	_update_animation(direction != Vector2.ZERO)
	_update_footsteps(direction != Vector2.ZERO, delta)
	_update_target()

	if Input.is_action_just_pressed(&"interact"):
		if _target != null and _target.can_interact(self):
			_target.set_highlighted(false)  # hide the "E" badge while a pop-up/minigame is open
			_target.interact(self)
		elif _floor_target != null:
			_floor_target.remove_from_group(&"floor_items")
			hold(_floor_target)
	elif Input.is_action_just_pressed(&"drop") and held_item != null:
		_drop()


## True when the chef still has room to carry another item.
func can_hold_more() -> bool:
	return held_items.size() < MAX_HELD_ITEMS


## Puts an item or plate in the player's hands (on top of the carried stack).
func hold(item: Holdable) -> void:
	if not can_hold_more():
		return
	held_items.append(item)
	item.move_to(self, _hold_position)
	_layout_held_items()
	AudioManager.play_sfx(&"pickup")


## Takes the top item out of the player's hands and returns it (still in the tree until moved or freed).
func release_item() -> Holdable:
	if held_items.is_empty():
		return null
	var released: Holdable = held_items.pop_back()
	released.scale = Vector2.ONE
	released.z_index = 0
	_layout_held_items()
	return released


## Arranges all carried items in a neat vertical stack above the chef's head; the top item is active.
func _layout_held_items() -> void:
	var count: int = held_items.size()
	for i: int in count:
		var carried: Holdable = held_items[i]
		carried.position = _hold_position + Vector2(0.0, -i * HELD_STACK_STEP)
		var is_top: bool = i == count - 1
		carried.scale = Vector2.ONE if is_top else Vector2(0.84, 0.84)
		carried.z_index = 5 + i
	_carry_label.visible = count > 1
	if _carry_label.visible:
		_carry_label.text = "%d / %d" % [count, MAX_HELD_ITEMS]
		_carry_label.reset_size()
		_carry_label.position = _hold_position + Vector2(-_carry_label.size.x / 2.0, -count * HELD_STACK_STEP - 14.0)


## Sets the held item down on the floor just in front of the feet.
func _drop() -> void:
	var item: Holdable = release_item()
	# In front when that spot is free floor. Facing a station (it would look placed on it) or facing up
	# (hidden behind the body): drop at the feet, drawn over the player so it stays visible.
	var in_front: bool = _target == null and facing != Vector2.UP
	# At the feet the item is lifted by half its size so it rests on the floor, not on the station's edge.
	var floor_position: Vector2 = global_position + (facing * DROP_DISTANCE if in_front else Vector2.UP * DROP_DISTANCE / 2.0)
	item.move_to(get_parent(), get_parent().to_local(floor_position))
	get_parent().move_child(item, get_index() if in_front else get_index() + 1)
	item.add_to_group(&"floor_items")
	AudioManager.play_sfx(&"place")
	var tint: Color = _spill_color(item)
	if tint.a > 0.0 and randf() < Balance.SPILL_CHANCE:
		Puddle.spill(get_parent(), floor_position, tint, item.get_index())


## Drinks and soups can splash a little when set on the floor: the puddle colour, or transparent for other food.
func _spill_color(dropped: Holdable) -> Color:
	if dropped is Item and (dropped as Item).data.is_drink:
		return Puddle.DRINK_COLOR
	var plate: Plate = dropped as Plate
	if plate != null and plate.dish != null and plate.dish.cooked_in_pot:
		return plate.dish.soup_color
	return Color.TRANSPARENT


## True while the feet (this node's origin) are on a puddle.
func _on_puddle() -> bool:
	for puddle: Node in get_tree().get_nodes_in_group(&"puddles"):
		if (puddle as Puddle).contains(global_position):
			return true
	return false


func _nearest_floor_item() -> Holdable:
	var best: Holdable = null
	var best_distance: float = PICKUP_RANGE * PICKUP_RANGE
	for node: Node in get_tree().get_nodes_in_group(&"floor_items"):
		var distance: float = (node as Holdable).global_position.distance_squared_to(interact_area.global_position)
		if distance < best_distance:
			best = node as Holdable
			best_distance = distance
	return best


## A step sound right when walking starts, then every STEP_INTERVAL.
func _update_footsteps(moving: bool, delta: float) -> void:
	if not moving:
		_step_left = 0.0
		return
	_step_left -= delta
	if _step_left <= 0.0:
		AudioManager.play_sfx(&"step", 0.1)
		_step_left = STEP_INTERVAL


func _update_held_dirs() -> void:
	for action: StringName in DIRECTIONS:
		if Input.is_action_just_pressed(action):
			_held_dirs.erase(action)
			_held_dirs.append(action)
		elif not Input.is_action_pressed(action):
			_held_dirs.erase(action)


func _update_target() -> void:
	# Move the probe in front of the feet in the facing direction.
	var feet_center: Vector2 = Vector2(0.0, -_feet_size.y / 2.0)
	interact_area.position = feet_center + facing * (_feet_size + _probe_size) / 2.0

	# Pick the closest station the probe touches. A direct shape query is used instead of
	# Area2D.get_overlapping_bodies(), which did not report the StaticBody2D stations.
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = probe.shape
	query.transform = probe.global_transform
	query.exclude = [get_rid()]
	var best: Station = null
	var best_distance: float = INF
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		var body: Object = hit.collider
		if body is Station:
			var distance: float = (body as Station).global_position.distance_squared_to(interact_area.global_position)
			if distance < best_distance:
				best = body as Station
				best_distance = distance

	if best != _target:
		if _target != null:
			_target.set_highlighted(false)
			_target.set_targeted(false)
		if best != null:
			best.set_targeted(true)
	_target = best
	var station_usable: bool = _target != null and _target.can_interact(self)
	if _target != null:
		_target.set_highlighted(station_usable)

	# E uses the station first, so the floor is only offered when the station would do nothing.
	_floor_target = _nearest_floor_item() if can_hold_more() and not station_usable else null
	_floor_hint.visible = _floor_target != null
	if _floor_target != null:
		_floor_hint.global_position = _floor_target.global_position \
				+ Vector2(-_floor_hint.size.x / 2.0, -FLOOR_HINT_LIFT - _floor_hint.size.y)


func _update_animation(moving: bool) -> void:
	# Standing still always shows the front (idle_down); facing still decides which station E uses.
	if not moving:
		sprite.flip_h = false
		if sprite.animation != &"idle_down" or not sprite.is_playing():
			sprite.play(&"idle_down")
		return
	var prefix: String = "run_"
	var dir_name: String = "right"
	var use_flip: bool = false
	if facing == Vector2.UP:
		dir_name = "up"
	elif facing == Vector2.DOWN:
		dir_name = "down"
	elif facing == Vector2.LEFT:
		if sprite.sprite_frames.has_animation(StringName(prefix + "left")):
			dir_name = "left"
		else:
			dir_name = "right"
			use_flip = true
	sprite.flip_h = use_flip

	var anim: StringName = StringName(prefix + dir_name)
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)


## Soft oval contact shadow under the feet so the chef feels grounded on the tiled floor.
func _add_shadow() -> void:
	_shadow = Node2D.new()
	_shadow.name = &"Shadow"
	_shadow.position = Vector2(0.0, -4.0)
	_shadow.draw.connect(_draw_shadow)
	add_child(_shadow)
	move_child(_shadow, 0)


func _draw_shadow() -> void:
	var rx: float = _feet_size.x * 0.68
	var ry: float = _feet_size.y * 0.56
	var points: PackedVector2Array = PackedVector2Array()
	var segments: int = 20
	for i: int in segments:
		var angle: float = TAU * i / segments
		points.append(Vector2(cos(angle) * rx, sin(angle) * ry))
	_shadow.draw_colored_polygon(points, Color(0.0, 0.0, 0.0, 0.28))
