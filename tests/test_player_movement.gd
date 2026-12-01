extends SceneTree
## Headless verification test for basic 8-directional top-down Player movement and animations.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"
const REQUIRED_ACTIONS := ["move_left", "move_right", "move_up", "move_down", "sprint"]
const REQUIRED_ANIMS := [
	"idle_down", "idle_down_right", "idle_right", "idle_up_right", "idle_up",
	"walk_down", "walk_down_right", "walk_right", "walk_up_right", "walk_up",
	"run_down", "run_down_right", "run_right", "run_up_right", "run_up",
]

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

	# 1. Verify Player is integrated in Main/KitchenRoom/Stations
	var main_packed := load(MAIN_SCENE_PATH) as PackedScene
	_assert(main_packed != null, "Failed to load %s" % MAIN_SCENE_PATH)
	if main_packed != null:
		var main_inst := main_packed.instantiate()
		root.add_child(main_inst)
		await process_frame
		var main_player := main_inst.get_node_or_null("KitchenRoom/Stations/Player") as CharacterBody2D
		_assert(main_player != null, "Player missing at KitchenRoom/Stations/Player in main.tscn")
		main_inst.queue_free()
		await process_frame

	# 2. Standalone movement & animation tests
	var player_packed := load(PLAYER_SCENE_PATH) as PackedScene
	_assert(player_packed != null, "Failed to load %s" % PLAYER_SCENE_PATH)
	if player_packed == null:
		_finish()
		return

	var player := player_packed.instantiate() as CharacterBody2D
	_assert(player != null, "Player root must be CharacterBody2D")
	if player == null:
		_finish()
		return

	player.position = Vector2(320, 240)
	root.add_child(player)
	await _step_physics(2)

	_assert(
		player.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING,
		"Player motion_mode should be MOTION_MODE_FLOATING for top-down movement"
	)

	var sprite := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_assert(sprite != null, "AnimatedSprite2D child missing from Player")
	if sprite != null and sprite.sprite_frames != null:
		for anim_name in REQUIRED_ANIMS:
			_assert(
				sprite.sprite_frames.has_animation(anim_name),
				"Missing animation '%s' on Player AnimatedSprite2D" % anim_name
			)

	# Test walk right
	var start_pos := player.global_position
	Input.action_press("move_right")
	await _step_physics(12)
	var walk_right_dx := player.global_position.x - start_pos.x
	_assert(walk_right_dx > 5.0, "Player did not move right (dx=%.2f)" % walk_right_dx)
	if sprite != null:
		_assert(sprite.animation == &"walk_right", "Expected walk_right, got %s" % sprite.animation)
		_assert(not sprite.flip_h, "Expected flip_h=false when moving right")
	Input.action_release("move_right")
	await _step_physics(10)

	# Test sprint right moves farther than walk right in same tick count
	var sprint_start := player.global_position
	Input.action_press("move_right")
	Input.action_press("sprint")
	await _step_physics(12)
	var sprint_right_dx := player.global_position.x - sprint_start.x
	_assert(
		sprint_right_dx > walk_right_dx,
		"Sprint dx (%.2f) should exceed walk dx (%.2f)" % [sprint_right_dx, walk_right_dx]
	)
	if sprite != null:
		_assert(sprite.animation == &"run_right", "Expected run_right, got %s" % sprite.animation)
	Input.action_release("sprint")
	Input.action_release("move_right")
	await _step_physics(12)

	# Test diagonal up-left (flip_h = true, anim = walk_up_right)
	var diag_start := player.global_position
	Input.action_press("move_left")
	Input.action_press("move_up")
	await _step_physics(10)
	_assert(player.global_position.x < diag_start.x - 2.0, "Player did not move left diagonally")
	_assert(player.global_position.y < diag_start.y - 2.0, "Player did not move up diagonally")
	if sprite != null:
		_assert(sprite.animation == &"walk_up_right", "Expected walk_up_right for up-left, got %s" % sprite.animation)
		_assert(sprite.flip_h, "Expected flip_h=true when moving up-left")
	Input.action_release("move_left")
	Input.action_release("move_up")

	# Test stop & idle
	await _step_physics(15)
	_assert(player.velocity.length() < 0.1, "Player did not stop after releasing input (vel=%s)" % str(player.velocity))
	if sprite != null:
		_assert(sprite.animation == &"idle_up_right", "Expected idle_up_right after stopping, got %s" % sprite.animation)

	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("PASS: test_player_movement.gd")
		quit(0)
	else:
		printerr("FAILED (%d): test_player_movement.gd" % _failures.size())
		quit(1)
