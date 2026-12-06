extends SceneTree
## Headless check of the Player inside the real kitchen (game.tscn): 4-direction movement where the
## last pressed key wins, its animations, and carrying at most Player.MAX_HELD_ITEMS things.

const GAME_SCENE_PATH := "res://scenes/game.tscn"
const REQUIRED_ACTIONS := ["move_left", "move_right", "move_up", "move_down", "interact", "drop"]
## "left" art is optional: without it, facing left mirrors the "right" animations.
## Standing still always uses idle_down (the front), whatever the facing.
const REQUIRED_ANIMS := ["idle_down", "run_down", "run_right", "run_up"]

## Player / Plate are reached dynamically: a SceneTree script compiles before the autoloads exist.
const PLATE_SCRIPT_PATH := "res://scripts/items/plate.gd"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all_tests")


func _fail(msg: String) -> void:
	_failures.append(msg)
	printerr("FAIL: " + msg)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _step_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _run_all_tests() -> void:
	for action in REQUIRED_ACTIONS:
		_assert(InputMap.has_action(action), "Missing InputMap action: %s" % action)

	root.get_node("GameState").tutorial_pending = false
	var game := (load(GAME_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	paused = false  # the "new recipes" card or other overlays may pause the shift

	var player := game.get_node_or_null("Player") as CharacterBody2D
	_assert(player != null, "Player missing from game.tscn")
	if player == null:
		_finish()
		return
	_assert(
		player.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING,
		"Player motion_mode should be MOTION_MODE_FLOATING for top-down movement"
	)
	var sprite := player.get_node_or_null("Sprite") as AnimatedSprite2D
	_assert(sprite != null and sprite.sprite_frames != null, "Player Sprite (AnimatedSprite2D) missing")
	if sprite != null and sprite.sprite_frames != null:
		for anim_name in REQUIRED_ANIMS:
			_assert(sprite.sprite_frames.has_animation(anim_name), "Missing animation '%s'" % anim_name)

	# Walk right.
	var start_pos := player.global_position
	Input.action_press("move_right")
	await _step_physics(12)
	_assert(player.global_position.x - start_pos.x > 5.0, "Player did not move right")
	_assert(sprite.animation == &"run_right", "Expected run_right, got %s" % sprite.animation)
	_assert(not sprite.flip_h, "Expected flip_h=false when moving right")
	Input.action_release("move_right")
	await _step_physics(4)

	# Walk left: run_left when the art has it, otherwise run_right mirrored.
	start_pos = player.global_position
	Input.action_press("move_left")
	await _step_physics(6)
	_assert(player.global_position.x < start_pos.x - 2.0, "Player did not move left")
	if sprite.sprite_frames.has_animation(&"run_left"):
		_assert(sprite.animation == &"run_left" and not sprite.flip_h, "Expected run_left, got %s" % sprite.animation)
	else:
		_assert(sprite.animation == &"run_right" and sprite.flip_h, "Expected mirrored run_right when moving left")

	# No diagonals: pressing up while left is held moves straight up (last key wins).
	Input.action_press("move_up")
	await _step_physics(2)
	var up_start := player.global_position
	await _step_physics(6)
	_assert(player.global_position.y < up_start.y - 2.0, "Player did not move up")
	_assert(absf(player.global_position.x - up_start.x) < 0.5, "Player moved diagonally (x changed)")
	_assert(sprite.animation == &"run_up", "Expected run_up, got %s" % sprite.animation)
	Input.action_release("move_up")
	Input.action_release("move_left")

	# Stop: the sprite turns to the front, but facing (which station E uses) stays up.
	await _step_physics(4)
	_assert(player.velocity.length() < 0.1, "Player did not stop (vel=%s)" % str(player.velocity))
	_assert(sprite.animation == &"idle_down" and not sprite.flip_h, "Expected idle_down after stopping, got %s" % sprite.animation)
	_assert(player.facing == Vector2.UP, "facing should stay UP after stopping, got %s" % str(player.facing))

	# Carry limit: one more than the maximum is refused.
	var max_held: int = player.get_script().get_script_constant_map()["MAX_HELD_ITEMS"]
	for _i in range(max_held + 1):
		var plate: Node = load(PLATE_SCRIPT_PATH).new()
		game.add_child(plate)
		if player.can_hold_more():
			player.hold(plate)
		else:
			plate.queue_free()
	_assert(player.held_items.size() == max_held,
			"Expected %d held items, got %d" % [max_held, player.held_items.size()])
	_assert(not player.can_hold_more(), "can_hold_more() should be false with full hands")

	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("PASS: test_player_movement.gd")
		quit(0)
	else:
		printerr("FAILED (%d): test_player_movement.gd" % _failures.size())
		quit(1)
