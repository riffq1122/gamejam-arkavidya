extends CharacterBody2D
class_name Player
## Top-down 8-directional basic player movement controller with placeholder animations.

@export var walk_speed: float = 115.0
@export var sprint_speed: float = 185.0
@export var acceleration: float = 1050.0
@export var friction: float = 1250.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var facing_direction: Vector2 = Vector2.DOWN


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_update_animation(Vector2.ZERO, false)


func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var is_sprinting := Input.is_action_pressed("sprint") and input_vector != Vector2.ZERO
	var target_speed := sprint_speed if is_sprinting else walk_speed

	if input_vector != Vector2.ZERO:
		facing_direction = input_vector.normalized()
		velocity = velocity.move_toward(input_vector * target_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	_update_animation(input_vector, is_sprinting)


func _update_animation(input_vector: Vector2, is_sprinting: bool) -> void:
	if animated_sprite == null:
		return

	var state := "idle"
	if input_vector != Vector2.ZERO:
		state = "run" if is_sprinting else "walk"

	var sector := wrapi(int(round(facing_direction.angle() / (PI / 4.0))), 0, 8)
	var dir_suffix := "down"
	var flip_h := false

	match sector:
		0:
			dir_suffix = "right"
			flip_h = false
		1:
			dir_suffix = "down_right"
			flip_h = false
		2:
			dir_suffix = "down"
			flip_h = false
		3:
			dir_suffix = "down_right"
			flip_h = true
		4:
			dir_suffix = "right"
			flip_h = true
		5:
			dir_suffix = "up_right"
			flip_h = true
		6:
			dir_suffix = "up"
			flip_h = false
		7:
			dir_suffix = "up_right"
			flip_h = false

	animated_sprite.flip_h = flip_h
	var anim_name := "%s_%s" % [state, dir_suffix]
	if animated_sprite.sprite_frames and animated_sprite.sprite_frames.has_animation(anim_name):
		if animated_sprite.animation != anim_name or not animated_sprite.is_playing():
			animated_sprite.play(anim_name)
