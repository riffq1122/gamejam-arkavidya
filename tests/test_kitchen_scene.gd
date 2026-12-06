extends SceneTree
## Headless check of the real kitchen (game.tscn): every station is there and on screen, the
## Papan Pesanan opens its pop-up, and the HUD fits the screen at 16:9 and on a wider window (aspect = expand).

const GAME_SCENE_PATH := "res://scenes/game.tscn"
const PLACEHOLDER_NOTE_PATH := "res://assets/placeholder/PLACEHOLDER_NOTE.md"
const DESIGN_SIZE := Vector2(1920.0, 1080.0)
## Real window size (project window override) and a wider 21:9 one.
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1680, 720)]
const REQUIRED_STATIONS := [
	"Goreng", "Rebus", "Potong", "Mashing", "TempatSampah", "MejaSaji", "PapanPesanan",
	"Counter1", "Counter2", "Kulkas", "Minuman", "Piring", "RakBahan", "PetiBahan",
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


func _run_all_tests() -> void:
	_assert(FileAccess.file_exists(PLACEHOLDER_NOTE_PATH), "Missing placeholder note at %s" % PLACEHOLDER_NOTE_PATH)

	root.get_node("GameState").tutorial_pending = false
	var game := (load(GAME_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	paused = false  # the "new recipes" card or other overlays may pause the shift

	_verify_stations(game)
	_verify_order_board(game)
	await _verify_hud(game)
	_finish()


func _verify_stations(game: Node) -> void:
	var stations := game.get_node_or_null("Stations")
	_assert(stations != null, "Stations node missing from game.tscn")
	if stations == null:
		return
	var screen := Rect2(Vector2.ZERO, DESIGN_SIZE)
	for station_name in REQUIRED_STATIONS:
		var station := stations.get_node_or_null(station_name) as Node2D
		_assert(station != null, "Missing station: %s" % station_name)
		if station == null:
			continue
		_assert(screen.has_point(station.global_position),
				"%s at %s is off screen" % [station_name, str(station.global_position)])
		var sprite := station.get_node_or_null("Sprite") as Sprite2D
		if sprite != null and sprite.visible and sprite.texture != null:
			var size := sprite.get_rect().size * sprite.global_scale
			var rect := Rect2(sprite.global_position + sprite.get_rect().position * sprite.global_scale, size)
			_assert(screen.encloses(rect), "%s sprite rect %s leaves the screen" % [station_name, str(rect)])


func _verify_order_board(game: Node) -> void:
	var board := game.get_node_or_null("Stations/PapanPesanan")
	var player := game.get_node_or_null("Player")
	var popup := game.get_node_or_null("HUD/OrderBoardPopup")
	_assert(popup != null, "HUD/OrderBoardPopup missing")
	if board == null or player == null or popup == null:
		return
	_assert(board.can_interact(player), "Papan Pesanan should be usable")
	board.interact(player)
	_assert(popup.get_node("%Overlay").visible and paused, "Papan Pesanan should open its pop-up and pause")
	popup.close()
	_assert(not popup.get_node("%Overlay").visible and not paused, "Closing the pop-up should unpause")


func _verify_hud(game: Node) -> void:
	var hud := game.get_node_or_null("HUD")
	_assert(hud != null, "HUD missing from game.tscn")
	if hud == null:
		return
	_assert(hud.find_child("PauseButton", true, false) is Button, "HUD missing PauseButton")
	var controls: Array[Control] = []
	_collect_controls(hud, controls)
	for window_size in WINDOW_SIZES:
		root.size = window_size
		await process_frame
		await process_frame
		var screen := root.get_visible_rect()
		for ctrl in controls:
			if ctrl.is_visible_in_tree():
				var rect := ctrl.get_global_rect()
				_assert(screen.encloses(rect.grow(-0.5)),
						"Window %s: control '%s' rect %s leaves the screen %s" % [window_size, ctrl.name, rect, screen])


func _collect_controls(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			out.append(child as Control)
		_collect_controls(child, out)


func _finish() -> void:
	if _failures.is_empty():
		print("PASS: test_kitchen_scene.gd")
		quit(0)
	else:
		printerr("FAILED (%d): test_kitchen_scene.gd" % _failures.size())
		quit(1)
