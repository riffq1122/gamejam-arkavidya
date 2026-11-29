extends SceneTree
## Headless verification test for the Cooking Burn placeholder kitchen scene and HUD.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const PLACEHOLDER_NOTE_PATH := "res://assets/placeholder/PLACEHOLDER_NOTE.md"
const REQUIRED_STATIONS := [
	"BoardPesanan",
	"CashierWindow",
	"OrderBell",
	"ServingCounter",
	"StationKompor",
	"StationPotong",
	"StationCuci",
	"StationMinuman",
	"StationBahan",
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
	_assert(
		FileAccess.file_exists(PLACEHOLDER_NOTE_PATH),
		"Missing placeholder note at %s" % PLACEHOLDER_NOTE_PATH
	)

	var packed := load(MAIN_SCENE_PATH) as PackedScene
	_assert(packed != null, "Failed to load %s" % MAIN_SCENE_PATH)
	if packed == null:
		_finish()
		return

	var main_instance := packed.instantiate()
	_assert(main_instance != null, "Failed to instantiate %s" % MAIN_SCENE_PATH)
	if main_instance == null:
		_finish()
		return

	root.add_child(main_instance)
	await process_frame
	await process_frame

	_verify_kitchen_room(main_instance)
	await _verify_hud(main_instance)

	_finish()


func _verify_kitchen_room(main_instance: Node) -> void:
	var kitchen := main_instance.get_node_or_null("KitchenRoom")
	_assert(kitchen != null, "KitchenRoom node missing from Main")
	if kitchen == null:
		return

	var stations_root := kitchen.get_node_or_null("Stations")
	_assert(stations_root != null, "KitchenRoom/Stations node missing")
	if stations_root == null:
		return

	var canvas_rect := Rect2(Vector2.ZERO, Vector2(640.0, 360.0))
	for station_name in REQUIRED_STATIONS:
		var station := stations_root.get_node_or_null(station_name) as Node2D
		_assert(station != null, "Missing required kitchen station: %s" % station_name)
		if station == null:
			continue

		var pos := station.global_position
		_assert(
			pos.x >= 0.0 and pos.x <= 640.0 and pos.y >= 0.0 and pos.y <= 360.0,
			"%s global_position %s outside 0..640 x 0..360" % [station_name, str(pos)]
		)

		for child in station.get_children():
			if child is Sprite2D:
				var spr := child as Sprite2D
				if not spr.visible:
					continue
				var sz := spr.get_rect().size * spr.global_scale
				var top_left := spr.global_position + (spr.get_rect().position * spr.global_scale)
				var spr_rect := Rect2(top_left, sz)
				_assert(
					canvas_rect.encloses(spr_rect),
					"%s/%s sprite rect %s outside 640x360" % [station_name, spr.name, str(spr_rect)]
				)

	var order_bell := stations_root.get_node_or_null("OrderBell")
	if order_bell != null:
		_assert(order_bell.has_method("ring_bell"), "OrderBell missing ring_bell() method")
		_assert(order_bell.has_signal("bell_rung"), "OrderBell missing bell_rung signal")
		if order_bell.has_method("ring_bell") and order_bell.has_signal("bell_rung"):
			var bell_state := {"rung": false}
			order_bell.bell_rung.connect(func() -> void: bell_state["rung"] = true)
			order_bell.ring_bell()
			_assert(bell_state["rung"], "OrderBell.ring_bell() did not emit bell_rung")


func _verify_hud(main_instance: Node) -> void:
	var hud := main_instance.get_node_or_null("KitchenHUD")
	_assert(hud != null, "KitchenHUD node missing from Main")
	if hud == null:
		return

	_assert(hud.has_method("set_rating"), "KitchenHUD missing set_rating() method")
	var pause_btn := hud.find_child("PauseButton", true, false) as Button
	var recipe_btn := hud.find_child("RecipeButton", true, false) as Button
	var audio_btn := hud.find_child("AudioButton", true, false) as Button
	_assert(pause_btn != null, "KitchenHUD missing PauseButton")
	_assert(recipe_btn != null, "KitchenHUD missing RecipeButton")
	_assert(audio_btn != null, "KitchenHUD missing AudioButton")

	if hud.has_method("set_rating"):
		hud.set_rating(3.5, 5.0)
		var rating_lbl := hud.find_child("RatingLabel", true, false) as Label
		if rating_lbl != null:
			_assert(rating_lbl.text == "3.5", "RatingLabel expected '3.5', got '%s'" % rating_lbl.text)
		hud.set_rating(4.5, 5.0)

	for vp_size in [Vector2i(640, 360), Vector2i(854, 360)]:
		root.size = vp_size
		await process_frame
		await process_frame

		var focus_owner := root.gui_get_focus_owner()
		_assert(
			focus_owner != null,
			"Viewport %s has no gui_get_focus_owner()" % str(vp_size)
		)

		var screen_rect := Rect2(Vector2.ZERO, Vector2(vp_size))
		var controls: Array[Control] = []
		_collect_controls(hud, controls)
		for ctrl in controls:
			if not ctrl.is_visible_in_tree():
				continue
			var rect := ctrl.get_global_rect()
			_assert(
				screen_rect.encloses(rect),
				"Control '%s' rect %s escapes viewport %s" % [ctrl.name, str(rect), str(vp_size)]
			)


func _collect_controls(node: Node, out: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control:
			out.append(child as Control)
		_collect_controls(child, out)


func _finish() -> void:
	if _failures.is_empty():
		print("PASS: All kitchen scene & HUD verification checks passed.")
		quit(0)
	else:
		printerr("FAILED with %d error(s)." % _failures.size())
		quit(1)
